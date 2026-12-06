import Foundation

extension OnlineCatalogClient {
    private func creditRows(_ query: String) async throws -> [[String: String]] {
        var url = URLComponents(string: "https://query.wikidata.org/sparql")!
        url.queryItems = [.init(name: "format", value: "json"), .init(name: "query", value: query)]
        let response = try await json(url.url!)
        guard let results = response["results"] as? [String: Any],
              let rows = results["bindings"] as? [[String: [String: String]]] else {
            throw CatalogError("演员资料暂不可用。")
        }
        return rows.map { $0.mapValues { $0["value"] ?? "" } }
    }

    private static func nameKey(_ text: String) -> String {
        let simplified = text.applyingTransform(StringTransform("Traditional-Simplified"), reverse: false) ?? text
        return MovieRatings.normalizedTitle(simplified.folding(options: [.diacriticInsensitive, .widthInsensitive], locale: Locale(identifier: "en_US_POSIX")))
    }

    private static func wikiID(_ text: String?) -> String? {
        guard let text, text.range(of: #"^Q[1-9][0-9]{0,15}$"#, options: .regularExpression) != nil else { return nil }
        return text
    }

    private func filmLookup(_ media: MediaItem) async throws -> String? {
        var identifiers: [String] = []
        if let id = media.ProviderIds?["Douban"], Self.isDoubanID(id) { identifiers.append("{ ?film wdt:P4529 \"\(id)\" }") }
        if let id = media.ProviderIds?["Imdb"], Self.isIMDbID(id) { identifiers.append("{ ?film wdt:P345 \"\(id)\" }") }
        if !identifiers.isEmpty { return identifiers.joined(separator: " UNION ") }
        guard let year = media.ProductionYear, (1850...2200).contains(year), !media.Name.isEmpty else { return nil }
        let language = media.Name.range(of: #"\p{Han}"#, options: .regularExpression) == nil ? "en" : "zh"
        var search = URLComponents(string: "https://www.wikidata.org/w/api.php")!
        search.queryItems = [.init(name: "action", value: "wbsearchentities"), .init(name: "format", value: "json"),
                             .init(name: "language", value: language), .init(name: "uselang", value: language),
                             .init(name: "limit", value: "25"), .init(name: "search", value: media.Name)]
        let object = try await json(search.url!)
        guard let hits = object["search"] as? [[String: Any]] else { throw CatalogError("影片资料暂不可用。") }
        let title = Self.nameKey(media.Name)
        let candidates = hits.compactMap { hit -> String? in
            let match = hit["match"] as? [String: Any]
            guard let id = Self.wikiID(hit["id"] as? String),
                  [hit["label"], match?["text"]].compactMap({ $0 as? String }).contains(where: { Self.nameKey($0) == title }) else { return nil }
            return "wd:" + id
        }
        guard !candidates.isEmpty else { return nil }
        // Bind the search results first. A full scan of multilingual labels can time out.
        return """
            VALUES ?film { \(candidates.joined(separator: " ")) }
            ?film wdt:P577 ?date . FILTER(YEAR(?date) = \(year))
            FILTER EXISTS { ?film wdt:P31/wdt:P279* wd:Q11424 }
            """
    }

    public func onlineActors(for entry: OnlineItem) async throws -> [MovieActor] {
        let media = entry.media
        guard let lookup = try await filmLookup(media) else { return media.actors }
        let rows = try await creditRows("""
            SELECT ?film ?person ?personLabel ?en WHERE {
              { SELECT DISTINCT ?film WHERE { \(lookup) } LIMIT 2 }
              OPTIONAL { ?film wdt:P161 ?person .
                OPTIONAL { ?person rdfs:label ?en FILTER(LANG(?en)="en") }
              }
              SERVICE wikibase:label { bd:serviceParam wikibase:language "zh-hans,zh-cn,zh,en". }
            } ORDER BY ?person
            """)
        guard Set(rows.compactMap { $0["film"] }).count == 1 else { return media.actors }
        let directory = rows.compactMap { row -> (actor: MovieActor, names: Set<String>)? in
            guard let id = Self.wikiID(row["person"]?.split(separator: "/").last.map(String.init)),
                  let name = row["personLabel"], !name.isEmpty, name != id else { return nil }
            let names = [name, row["en"]].compactMap { $0 }
            return (MovieActor(name: name, id: id, alternateNames: names), Set(names.map(Self.nameKey)))
        }
        var known = Set<String>()
        var actors = media.actors.compactMap { actor -> MovieActor? in
            let key = Self.nameKey(actor.name)
            let matches = directory.filter { $0.names.contains(key) }
            guard matches.count == 1 else { return actor }
            guard known.insert(matches[0].actor.id).inserted else { return nil }
            return MovieActor(name: actor.name, id: matches[0].actor.Id, alternateNames: matches[0].actor.alternateNames)
        }
        actors += directory.compactMap { known.insert($0.actor.id).inserted ? $0.actor : nil }
        return actors
    }

    public func actorMovies(_ actor: MovieActor, for entry: OnlineItem, source: OnlineSource, start: Int,
                            categories: [OnlineCategory] = []) async throws -> CastMoviePage<OnlineItem> {
        guard entry.sourceID == source.id else { throw CatalogError("影片与当前媒体源不符。") }
        var selected = actor
        if Self.wikiID(selected.Id) == nil {
            let cast = try await onlineActors(for: entry)
            selected = cast.first { $0.name == actor.name } ?? actor
        }
        guard let id = Self.wikiID(selected.Id) else {
            return CastMoviePage([], next: nil, notice: "外部资料尚未确认这位演员的身份，目前只能确认当前影片。")
        }
        let limit = 6
        let rows = try await creditRows("""
            SELECT ?film ?filmLabel ?en ?original ?year ?imdb ?douban WHERE {
              { SELECT ?film ?score (MIN(YEAR(?date)) AS ?year) WHERE {
                  ?film wdt:P161 wd:\(id) ; wikibase:sitelinks ?score .
                  FILTER EXISTS { ?film wdt:P31/wdt:P279* wd:Q11424 }
                  OPTIONAL { ?film wdt:P577 ?date }
                } GROUP BY ?film ?score ORDER BY DESC(?score) ?film LIMIT \(limit + 1) OFFSET \(max(0, start)) }
              OPTIONAL { ?film rdfs:label ?en FILTER(LANG(?en)="en") }
              OPTIONAL { ?film wdt:P1476 ?original }
              OPTIONAL { ?film wdt:P345 ?imdb } OPTIONAL { ?film wdt:P4529 ?douban }
              SERVICE wikibase:label { bd:serviceParam wikibase:language "zh-hans,zh-cn,zh,en". }
            } ORDER BY DESC(?score) ?film
            """)
        var seen = Set<String>()
        let candidates = rows.filter { row in row["film"].map { seen.insert($0).inserted } ?? false }
        var found: [OnlineItem] = []
        for row in candidates.prefix(limit) {
            try Task.checkCancellation()
            found += try await confirmedVersions(of: row, actor: selected, source: source, categories: categories)
        }
        return CastMoviePage(found, next: candidates.count > limit ? start + limit : nil)
    }

    private func confirmedVersions(of row: [String: String], actor: MovieActor, source: OnlineSource,
                                   categories: [OnlineCategory]) async throws -> [OnlineItem] {
        let titles = source.kind == .archive ? [row["en"], row["original"], row["filmLabel"]] : [row["filmLabel"], row["original"], row["en"]]
        let names = titles.compactMap { $0 }.filter { !$0.isEmpty && Self.wikiID($0) == nil }
        let ids = ["Imdb": row["imdb"], "Douban": row["douban"]].compactMapValues { $0 }
        var searched = Set<String>()
        var verified: [[String]: Bool] = [:]
        for name in names where searched.insert(name).inserted {
            var matches: [OnlineItem] = []
            // shortcut: inspect two pages per title; expand when a source offers exact external-ID lookup.
            for number in 1...2 {
                try Task.checkCancellation()
                let page = try await page(source: source, search: name, page: number, categories: categories, includeCast: true)
                for var item in page.items where item.media.Type == "Movie" {
                    var match = Self.creditMatch(item.media, names: names, year: row["year"].flatMap(Int.init), ids: ids, actor: actor)
                    if match == .needsCast {
                        let key = [item.media.Name, item.media.ProviderIds?["Imdb"] ?? "", item.media.ProviderIds?["Douban"] ?? ""]
                        if verified[key] == nil {
                            verified[key] = false
                            if let lookup = try await filmLookup(item.media) {
                                let entities = try await creditRows("SELECT DISTINCT ?film WHERE { \(lookup) } LIMIT 2")
                                verified[key] = entities.count == 1 && entities[0]["film"] == row["film"]
                            }
                        }
                        if verified[key] == true { match = .confirmed }
                    }
                    if match == .confirmed {
                        var providerIDs = item.media.ProviderIds ?? [:]
                        providerIDs["Wikidata"] = Self.wikiID(row["film"]?.split(separator: "/").last.map(String.init))
                        item.media.ProviderIds = providerIDs
                        matches.append(item)
                    }
                }
                if !page.hasMore { break }
            }
            if !matches.isEmpty { return matches }
        }
        return []
    }

    enum CreditMatch { case confirmed, needsCast, rejected }

    static func creditMatch(_ media: MediaItem, names: [String], year: Int?, ids: [String: String], actor: MovieActor) -> CreditMatch {
        guard media.Type == "Movie" else { return .rejected }
        let shared = ids.compactMap { key, value in media.ProviderIds?[key].map { $0 == value } }
        if !shared.isEmpty { return shared.contains(false) ? .rejected : .confirmed }
        let title = media.Name.replacingOccurrences(of: #"\s*[（(](普通话版?|国语版?|粤语版?|粤|国|中字)[）)]$"#, with: "", options: .regularExpression)
        guard let year, media.ProductionYear == year, names.map(nameKey).contains(nameKey(title)) else { return .rejected }
        if media.actors.isEmpty { return .needsCast }
        let people = Set(([actor.name] + (actor.alternateNames ?? [])).map(nameKey))
        return media.actors.contains { people.contains(nameKey($0.name)) } ? .confirmed : .rejected
    }
}

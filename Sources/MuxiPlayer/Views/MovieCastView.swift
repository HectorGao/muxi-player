import SwiftUI
import MuxiCore

struct MovieCastView: View {
    let actors: [MovieActor]
    let select: (MovieActor) -> Void
    @ViewState private var expanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("演员").font(.headline)
                if actors.count > 4 {
                    Button("全部 \(actors.count) 位") { expanded = true }
                        .popover(isPresented: $expanded) {
                            ScrollView {
                                LazyVGrid(columns: [GridItem(.adaptive(minimum: 120))], alignment: .leading) {
                                    ForEach(actors) { actor in actorButton(actor) }
                                }.padding()
                            }.frame(width: 420, height: 230)
                        }
                }
            }
            if actors.isEmpty { Text("暂无演员资料").font(.caption).foregroundStyle(.secondary) }
            else {
                ViewThatFits(in: .horizontal) {
                    HStack { ForEach(actors.prefix(4)) { actor in actorButton(actor) } }
                    ScrollView(.horizontal) { HStack { ForEach(actors.prefix(4)) { actor in actorButton(actor) } } }
                }
            }
        }
    }

    private func actorButton(_ actor: MovieActor) -> some View {
        Button(actor.name) {
            expanded = false
            select(actor)
        }.lineLimit(1).help([actor.name, actor.Role].compactMap { $0 }.joined(separator: " · "))
    }
}

private enum CastRoute<Film: Hashable>: Hashable {
    case actor(Film, MovieActor)
    case film(Film)
}

struct MovieDetailNavigation<Film: Hashable & Identifiable, Detail: View>: View {
    let root: Film
    let source: String
    let partial: Bool
    let media: (Film) -> MediaItem
    let page: (Film, MovieActor, Int) async throws -> CastMoviePage<Film>
    @ViewBuilder let detail: (Film, @escaping (Film, MovieActor) -> Void) -> Detail
    @ViewState private var path: [CastRoute<Film>] = []

    @ViewBuilder var body: some View {
        if media(root).Type == "Movie" {
            NavigationStack(path: $path) {
                ScrollView { filmDetail(root) }
                    .navigationDestination(for: CastRoute<Film>.self) { route in
                        switch route {
                        case let .actor(film, actor):
                            ActorMoviesView(film: film, actor: actor, source: source, partial: partial, media: media,
                                            load: { try await page(film, actor, $0) }, open: { path.append(.film($0)) })
                        case let .film(film): ScrollView { filmDetail(film) }
                        }
                    }
            }.frame(width: 750, height: 540)
        } else {
            filmDetail(root)
        }
    }

    private func filmDetail(_ film: Film) -> some View {
        detail(film) { entry, actor in path.append(.actor(entry, actor)) }
    }
}

private struct ActorMoviesView<Film: Hashable & Identifiable>: View {
    let film: Film
    let actor: MovieActor
    let source: String
    let partial: Bool
    let media: (Film) -> MediaItem
    let load: (Int) async throws -> CastMoviePage<Film>
    let open: (Film) -> Void
    @ViewState private var films: [Film] = []
    @ViewState private var request: Int? = 0
    @ViewState private var next: Int?
    @ViewState private var notice: String?
    @ViewState private var error: String?

    private var groups: [[Film]] {
        var seen = Set<Film.ID>(), indexes: [String: Int] = [:], groups: [[Film]] = []
        for film in [film] + films where seen.insert(film.id).inserted {
            let item = media(film)
            var key = item.id
            if partial {
                if let id = item.ProviderIds?["Douban"] { key = "douban/" + id }
                else if let id = item.ProviderIds?["Imdb"] { key = "imdb/" + id }
                else if let id = item.ProviderIds?["Wikidata"] { key = "wikidata/" + id }
            }
            if let index = indexes[key] { groups[index].append(film) }
            else { indexes[key] = groups.count; groups.append([film]) }
        }
        return groups
    }

    var body: some View {
        let groups = groups
        VStack(alignment: .leading, spacing: 12) {
            Text(actor.name).font(.title.weight(.semibold))
            Text("\(source) · \(partial ? "本源已确认的作品" : "本源参演电影") · 已载入 \(groups.count) 部")
                .foregroundStyle(.secondary)
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(groups, id: \.first?.id) { group in
                        if let first = group.first {
                            HStack {
                                Button { open(first) } label: {
                                    HStack {
                                        Text(media(first).Name)
                                        Spacer()
                                        if let year = media(first).ProductionYear { Text(String(year)).foregroundStyle(.secondary) }
                                        Image(systemName: "chevron.right")
                                    }.contentShape(Rectangle())
                                }.buttonStyle(.plain)
                                if group.count > 1 {
                                    Menu("\(group.count) 个版本") {
                                        ForEach(Array(group.enumerated()), id: \.element.id) { index, variant in
                                            Button("\(index + 1) · \(media(variant).Name)") { open(variant) }
                                        }
                                    }.fixedSize()
                                }
                            }.padding(.vertical, 8)
                            Divider()
                        }
                    }
                }
            }
            if let notice { Text(notice).font(.caption).foregroundStyle(.secondary) }
            if let error { Text(error).font(.caption).foregroundStyle(.secondary) }
            if request != nil { ProgressView(partial ? "正在当前源核对片目…" : "正在查询…").controlSize(.small) }
            else if let next {
                Button(error != nil ? "重试" : partial ? "核对更多作品" : "加载更多") { request = next }
            }
        }.padding(24).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .task(id: request) {
                guard let offset = request else { return }
                do {
                    let page = try await load(offset)
                    try Task.checkCancellation()
                    films += page.films; next = page.next; notice = page.notice; error = nil
                } catch {
                    guard !Task.isCancelled else { return }
                    self.error = "查询未完成。\(error is CatalogError ? error.localizedDescription : EmbyError.message(error))"
                    next = offset
                }
                request = nil
            }
    }
}

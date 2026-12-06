import SwiftUI
import MuxiCore

struct OnlineSelection: Identifiable {
    let entry: OnlineItem
    let source: OnlineSource
    var id: String { entry.id }
}

struct OnlineLibraryView: View {
    @Bindable var store: OnlineLibraryStore
    let source: OnlineSource
    let selection: String
    let search: String
    let revision: Int
    let open: (OnlineItem, OnlineSource) -> Void
    var body: some View {
        ScrollView {
            OnlineLibrarySection(store: store, source: source, selection: selection, search: search, revision: revision, open: open)
                .padding(28)
        }
    }
}

struct OnlineLibrarySection: View {
    @Bindable var store: OnlineLibraryStore
    let source: OnlineSource
    let selection: String
    let search: String
    let revision: Int
    let open: (OnlineItem, OnlineSource) -> Void
    var browse: (() -> Void)? = nil
    @ViewState private var lastRevision = 0
    @ViewState private var filter = LibraryFilter()
    @ViewState private var prepared: [MediaItem] = []
    @ViewState private var ratingNotice = ""
    @ViewState private var preparing = false
    @ViewState private var ratingRevision = 0
    private var scope: OnlineCatalogScope { OnlineCatalogScope(selection: selection) }
    private var state: OnlineLibraryStore.State { store.state(source, search: search, scope: scope) }
    private var countLabel: String {
        "已载入 \(state.items.count) 项 / " + (state.totalIsExact ? "源站\(scope.label)共 \(state.total) 项" : "源站总数待确认") +
        (search.isEmpty ? "" : "（当前搜索）")
    }
    private var rawItems: [OnlineItem] {
        var items = selection == "favorites" ? store.favorites.filter { $0.sourceID == source.id } : state.items
        if !search.isEmpty, selection == "favorites" { items = items.filter { $0.media.Name.localizedStandardContains(search) } }
        if selection == "series" { items = items.filter { $0.media.Type == "Series" } }
        if selection == "movies" { items = items.filter { $0.media.Type == "Movie" } }
        return items
    }
    private var items: [OnlineItem] {
        let rows = Dictionary(rawItems.map { ($0.media.id, $0) }, uniquingKeysWith: { first, _ in first })
        let values = prepared.isEmpty ? rawItems.map(\.media) : prepared
        let result = filter.apply(to: values).compactMap { media -> OnlineItem? in
            guard var row = rows[media.id] else { return nil }
            row.media = media
            return row
        }
        return browse == nil ? result : Array(result.prefix(12))
    }

    var body: some View {
        LazyVStack(alignment: .leading, spacing: 18) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(source.name).font(.title2.weight(.semibold))
                    Text(source.kind == .archive ? "公开影视档案 · 直接播放" : "第三方社区源 · 苹果 CMS").font(.caption).foregroundStyle(.secondary)
                    if state.checkedAt != nil, selection != "favorites" { Text(countLabel).font(.caption).foregroundStyle(.secondary) }
                }
                Spacer()
                if let browse { Button("查看全部", action: browse) }
                if state.fromCache { Text("本机缓存").font(.caption).foregroundStyle(.secondary) }
                if state.loading { ProgressView().controlSize(.small) }
                if selection != "favorites", state.error == nil {
                    Button("检查更新") { Task { await store.load(source, search: search, scope: scope, force: true) } }.disabled(state.loading)
                }
            }
            if browse == nil, selection != "home" || !search.isEmpty {
                MovieRatingControls(filter: $filter)
                Text("排序与榜单筛选应用于本机已载入的 \(rawItems.count) 项，可搜索片名或加载更多扩大范围。")
                    .font(.caption).foregroundStyle(.secondary)
                if preparing { ProgressView("正在整理评分与榜单…").controlSize(.small) }
                if !ratingNotice.isEmpty { Text(ratingNotice).font(.caption).foregroundStyle(.secondary) }
            }
            if let error = state.error, selection != "favorites" {
                HStack {
                    Label(error, systemImage: "exclamationmark.triangle").font(.caption).foregroundStyle(.secondary)
                    Spacer()
                    Button("重试") { Task { await store.load(source, search: search, scope: scope, force: true) } }.disabled(state.loading)
                }
            }
            if items.isEmpty, !state.loading, state.error == nil { Text(filter.chart != nil ? "已载入内容中没有匹配的榜单影片，可搜索片名或加载更多。" : selection == "favorites" ? "喜欢的影片会保存在这里。" : "这个源暂时没有匹配的影片。").font(.callout).foregroundStyle(.secondary) }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 145, maximum: 185), spacing: 20)], alignment: .leading, spacing: 24) {
                ForEach(items) { item in
                    VStack(alignment: .leading, spacing: 8) {
                        Button { open(item, source) } label: {
                            PosterView(item: item.media, client: nil).aspectRatio(2 / 3, contentMode: .fit)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .overlay(alignment: .bottomLeading) {
                                    RatingBadge(item: item.media, fallbackLabel: "片源").padding(5)
                                        .background(.black.opacity(0.72), in: RoundedRectangle(cornerRadius: 5)).padding(7)
                                }
                        }.buttonStyle(.plain).accessibilityLabel(item.media.Name)
                            .overlay(alignment: .topTrailing) {
                                Button { store.toggleFavorite(item) } label: {
                                    Image(systemName: store.isFavorite(item) ? "heart.fill" : "heart")
                                        .foregroundStyle(.white).padding(8).background(.black.opacity(0.65), in: Circle())
                                }.buttonStyle(.plain).padding(7).help(store.isFavorite(item) ? "取消收藏" : "收藏到本机")
                            }
                        Button { open(item, source) } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(item.media.Name).font(.callout.weight(.medium)).lineLimit(1)
                                Text(item.media.subtitle).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                            }.frame(maxWidth: .infinity, alignment: .leading)
                        }.buttonStyle(.plain)
                    }.help(item.media.Name)
                }
            }
            if browse == nil, selection != "favorites", state.hasMore {
                HStack {
                    if state.loading { ProgressView().controlSize(.small) }
                    Text(state.error == nil ? "向下滚动，自动载入更多" : "重试后继续载入").font(.caption).foregroundStyle(.secondary)
                }.frame(maxWidth: .infinity).padding(.vertical, 8)
                    .task(id: "\(source.id)|\(scope.rawValue)|\(search)|\(state.page)|\(state.error ?? "")") {
                        if state.error == nil { await store.load(source, search: search, scope: scope, more: true) }
                    }
            }
            if let date = state.checkedAt, selection != "favorites" {
                Text("同步于 " + date.formatted(date: .omitted, time: .shortened))
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .task(id: "\(source.id)|\(source.enabled)|\(search)|\(revision)|\(selection)") {
            guard selection != "favorites" else { return }
            do {
                if !search.isEmpty { try await Task.sleep(for: .milliseconds(300)) }
                try Task.checkCancellation()
                let force = revision != lastRevision
                lastRevision = revision
                await store.load(source, search: search, scope: scope, force: force)
            } catch { }
        }
        .onReceive(NotificationCenter.default.publisher(for: .muxiMovieRatingsUpdated)) { _ in
            if filter.sort.usesExternalRatings || filter.chart != nil { ratingRevision += 1 }
        }
        .task(id: [AnyHashable(rawItems), AnyHashable(filter), AnyHashable(ratingRevision)]) {
            prepared = []; ratingNotice = ""
            guard filter.sort.usesExternalRatings || filter.chart != nil else { preparing = false; return }
            preparing = true
            do {
                if ratingRevision > 0 { try await Task.sleep(for: .seconds(1)) }
                let result = await MovieRatings.shared.enriched(rawItems.map(\.media), chart: filter.chart, sort: filter.sort)
                try Task.checkCancellation()
                prepared = result.items; ratingNotice = result.notice; preparing = false
            } catch { if !Task.isCancelled { preparing = false } }
        }
    }
}

struct MovieRatingControls: View {
    @Binding var filter: LibraryFilter
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Picker("排序", selection: $filter.sort) {
                ForEach(LibrarySort.allCases, id: \.self) { Text($0.label).tag($0) }
            }.frame(width: 270)
            FilterOptionsRow(title: "榜单", selected: $filter.chart, options: MovieChartKind.allCases.map { ($0.label, $0) })
        }
    }
}

struct OnlineDetailView: View {
    let selected: OnlineSelection
    @Bindable var store: OnlineLibraryStore
    let resume: OnlineResume?
    let showActor: (OnlineItem, MovieActor) -> Void
    let close: () -> Void
    let play: (Int, Int) -> Void
    @ViewState private var fresh: OnlineItem?
    @ViewState private var actors: [MovieActor] = []
    @ViewState private var creditError: String?
    @ViewState private var creditAttempt = 0
    @ViewState private var completedCreditAttempt: Int?
    @ViewState private var routes: [OnlineRoute] = []
    @ViewState private var route = 0
    @ViewState private var episode = 0
    @ViewState private var loading = true
    @ViewState private var error: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack { Text(selected.source.name).font(.caption).foregroundStyle(.secondary); Spacer(); Button("关闭", action: close).keyboardShortcut(.cancelAction) }
            HStack(alignment: .top, spacing: 26) {
                PosterView(item: selected.entry.media, client: nil).frame(width: 180, height: 270).clipShape(RoundedRectangle(cornerRadius: 12))
                VStack(alignment: .leading, spacing: 16) {
                    Text(selected.entry.media.Name).font(.title2.weight(.semibold))
                    Text(selected.entry.media.subtitle).foregroundStyle(.secondary)
                    RatingBadge(item: selected.entry.media, fallbackLabel: "片源", compact: false)
                    if selected.entry.media.Type == "Movie" {
                        if actors.isEmpty && completedCreditAttempt != creditAttempt { ProgressView("正在读取演员…").controlSize(.small) }
                        else { MovieCastView(actors: actors) { showActor(fresh ?? selected.entry, $0) } }
                        if let creditError {
                            HStack { Text(creditError).font(.caption); Button("重试演员资料") { creditAttempt += 1 } }
                        }
                    }
                    ScrollView { Text(selected.entry.media.Overview ?? "暂无简介").lineSpacing(4).frame(maxWidth: .infinity, alignment: .leading) }.frame(maxHeight: 100)
                    if loading { ProgressView("正在读取线路与分集…") }
                    if !routes.isEmpty {
                        Picker("线路／文件", selection: Binding(get: { route }, set: { route = $0; episode = 0 })) {
                            ForEach(routes.indices, id: \.self) { Text(routes[$0].name).tag($0) }
                        }
                    }
                    HStack {
                        Button { play(route, episode) } label: { Label("播放", systemImage: "play.fill") }
                            .buttonStyle(.borderedProminent).disabled(loading || routes.isEmpty).keyboardShortcut(.defaultAction)
                        Button(store.isFavorite(selected.entry) ? "取消收藏" : "收藏") { store.toggleFavorite(selected.entry) }
                    }
                }.frame(maxWidth: .infinity, alignment: .leading)
            }
            if routes.indices.contains(route), routes[route].episodes.count > 1 {
                ScrollView {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 115), spacing: 8)], spacing: 8) {
                        ForEach(routes[route].episodes.indices, id: \.self) { index in
                            Button(routes[route].episodes[index].name) { episode = index }
                                .tint(episode == index ? Theme.accent : nil)
                                .buttonStyle(.bordered).lineLimit(1)
                        }
                    }
                }.frame(maxHeight: 160)
            }
            if let error { Text(error).font(.caption).foregroundStyle(.secondary) }
            Text("libmpv 本机播放 · 音轨与字幕在播放后自动识别 · 收藏与进度保存在本机")
                .font(.caption).foregroundStyle(.secondary)
        }.padding(26).frame(width: 750)
            .task {
                guard loading else { return }
                do {
                    let detail = try await OnlineCatalogClient().details(for: selected.entry, source: selected.source)
                    try Task.checkCancellation()
                    routes = detail.routes; fresh = detail.entry; actors = detail.entry.media.actors
                    if routes.isEmpty { error = "这个源暂未提供可播放的线路。" }
                    if let resume, resume.entry.id == selected.entry.id,
                       let routeIndex = routes.firstIndex(where: { $0.name == resume.routeName }) {
                        route = routeIndex
                        episode = routes[routeIndex].episodes.firstIndex { $0.name == resume.episodeName } ?? 0
                    }
                } catch {
                    guard !Task.isCancelled else { return }
                    fresh = selected.entry; actors = selected.entry.media.actors
                    self.error = "这个源暂未提供可播放的线路，请稍后重试。"
                }
                loading = false
            }
            .task(id: [AnyHashable(fresh?.id), AnyHashable(creditAttempt)]) {
                guard let fresh, fresh.media.Type == "Movie", completedCreditAttempt != creditAttempt else { return }
                do {
                    let cast = try await OnlineCatalogClient().onlineActors(for: fresh)
                    try Task.checkCancellation()
                    actors = cast; creditError = nil
                } catch {
                    guard !Task.isCancelled else { return }
                    creditError = "Wikidata 演员资料暂不可用。"
                }
                completedCreditAttempt = creditAttempt
            }
    }
}

import SwiftUI
import SwiftData
import os

/// Local-only diagnostics of the Explore lists (Console.app / `log stream`, subsystem com.jagermesh.roampass, category explore).
/// Says which rebuild point fired and why; never place names or visits, only counts and the names of the changed inputs.
///
/// Temporary: it stays in Release builds only until the Explore list jump is confirmed fixed; then default the switch off or remove it
/// (docs/architecture.md). Switch: UserDefaults / launch argument `-exploreLog NO` (default on). All state is main-actor; events are
/// logged as `.notice` (visible on a device without enabling Info logging); there is no per-frame logging.
@MainActor
enum ExploreLog {
    nonisolated static let logger = Logger(subsystem: "com.jagermesh.roampass", category: "explore")
    static let enabled: Bool = UserDefaults.standard.object(forKey: "exploreLog") as? Bool ?? true
    /// Row counts of the lists on screen, kept by the list views from `onChange`: "popular" (visible set), "category", "more".
    static var rows: [String: Int] = [:]
    private static var lastJump = Date.distantPast
    private static var lastMark = Date.distantPast

    /// The last event line and when it was written: a jump line says what happened just before it.
    private static var lastEvent = ""
    private static var lastEventAt = Date.distantPast
    /// The height of the scrolled content at the last report (a change right before a jump says the rows were re-measured).
    static var contentHeight: CGFloat = 0

    static func note(_ text: String) {
        guard enabled else { return }
        if !text.hasPrefix("scroll offset") { lastEvent = text; lastEventAt = Date() }
        logger.notice("\(text, privacy: .public)")
    }

    private static func context() -> String {
        let age = Int(Date().timeIntervalSince(lastEventAt) * 1000)
        return "last event \"\(lastEvent)\" \(age) ms ago; content height \(Int(contentHeight)); \(rowsLine())"
    }

    static func rowsLine() -> String {
        "rows popular=\(rows["popular"] ?? -1) category=\(rows["category"] ?? -1) more=\(rows["more"] ?? -1)"
    }

    /// The offset the list shows now, and the offset at the last mark (nil outside the 1 s that follow a mark).
    static var currentOffset: CGFloat = 0
    static var markOffset: CGFloat?

    /// Called when a place is marked from a list: remembers where the list was.
    static func noteMark() { lastMark = Date(); markOffset = currentOffset }

    /// True within one second after a mark.
    static var justMarked: Bool { Date().timeIntervalSince(lastMark) < 1 }

    /// Reports an offset change. Returns the offset to restore when the list jumped right after a mark and the content height changed
    /// too (the card that was marked changed size and SwiftUI re-estimated the lazy rows: the owner saw the list move by about 1500 pt),
    /// else nil. A fling moves the offset by several hundred points between two reports and leaves the content height alone, so a fast
    /// scroll right after a mark is not undone. Away from a mark only a very large step is logged.
    static func offsetChanged(from old: CGFloat, to new: CGFloat, contentHeight height: CGFloat) -> CGFloat? {
        let heightBefore = contentHeight
        contentHeight = height
        currentOffset = new
        let sinceMark = Date().timeIntervalSince(lastMark)
        if sinceMark < 1, let base = markOffset, abs(new - old) > 400, abs(new - base) > 400, abs(height - heightBefore) > 1 {
            note("scroll offset jumped \(Int(old)) -> \(Int(new)) after a mark; restored to \(Int(base)); content height \(Int(heightBefore)) -> \(Int(height)); \(context())")
            return base
        }
        if sinceMark >= 1 { markOffset = nil }
        // One report is one frame: a fling moves the offset by well under 150 pt between two, so a step over 400 pt is a jump.
        guard old >= 0, new >= 0, abs(new - old) > 400, Date().timeIntervalSince(lastJump) > 0.3 else { return nil }
        lastJump = Date()
        note("scroll offset jumped \(Int(old)) -> \(Int(new)) (no mark); content height \(Int(heightBefore)) -> \(Int(height)); \(context())")
        return nil
    }
}

/// Watches the scroll offset of the Explore list and puts it back when a mark makes it jump (iOS 18 and later; earlier systems
/// only lose the restore).
private struct ScrollJumpLog: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 18.0, *) { content.modifier(ScrollAnchor()) } else { content }
    }
}

private struct ScrollReport: Equatable { let offset: CGFloat; let height: CGFloat }

@available(iOS 18.0, *)
private struct ScrollAnchor: ViewModifier {
    @State private var position = ScrollPosition()
    @State private var resetTask: Task<Void, Never>?

    func body(content: Content) -> some View {
        content
            .scrollPosition($position)
            .onScrollGeometryChange(for: ScrollReport.self, of: {
                ScrollReport(offset: $0.contentOffset.y + $0.contentInsets.top, height: $0.contentSize.height)
            }) { old, new in
                if let base = ExploreLog.offsetChanged(from: old.offset, to: new.offset, contentHeight: new.height) {
                    var transaction = Transaction(); transaction.disablesAnimations = true
                    withTransaction(transaction) { position.scrollTo(y: base) }
                    // Forget the target afterwards, so it is never applied a second time by a later layout pass.
                    resetTask?.cancel()
                    resetTask = Task { @MainActor in
                        try? await Task.sleep(for: .milliseconds(400))
                        if !Task.isCancelled { position = ScrollPosition() }
                    }
                }
            }
    }
}

struct SearchView: View {
    let catalog: Catalog
    @Environment(AppSettings.self) private var settings
    @Query private var entities: [VisitEntity]
    @State private var query = ""
    /// The category filter chosen with a plate (nil = none). It survives scope changes and tab switches; it is cleared when
    /// the category stops being listed.
    @State private var selectedGroups: Set<PlaceGroup> = []
    /// What the places list was computed for; suggestions stay pinned while the user marks places (see `refreshToken`).
    private struct FilterKey: Hashable { let groups: Set<PlaceGroup>; let scope: Scope; let home: String; let interests: Set<Interest>
        let hiddenBase: Set<PlaceGroup>; let refresh: Int; let umbrellas: Set<String> }
    @State private var filtered: (key: FilterKey, suggestions: [Place])?
    /// Group filter over the results of a non-empty query (nil = all groups).
    @State private var queryKind: PlaceGroup?
    @State private var path = NavigationPath()
    /// Explore's map mode. The map is created the first time it is opened and then kept (camera included).
    @State private var mapMode = false
    /// A place page is pushed on the map's stack: the floating header buttons and chips step aside.
    @State private var mapDetailShown = false
    @State private var mapLoaded = false
    @Environment(AppRouter.self) private var router
    @Environment(\.openSettings) private var openSettings
    @State private var summary: (id: SummaryID, value: ProgressSummary, suggestions: [Place])?
    /// Compact rows (several places on the first screen) by default; the toggle switches to the large cards.
    @AppStorage("explore.listCompact.v2") private var listCompact = false
    /// The map's chip groups (worldwide, see `worldwideGroups`), refreshed when the enabled groups change.
    @State private var mapGroups: [PlaceGroup] = []
    /// Suggested places stay as they are while the user marks some of them (so a mistaken tap can be undone); they are
    /// recomputed when the scope, groups or interests change, or when the screen disappears and comes back.
    @State private var suggestionsStale = false
    @State private var refreshToken = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var showingCheckIn = false

    /// What the category rows were computed for (country selection and visit fingerprint).
    private struct SummaryID: Hashable { let scope: Scope; let home: String; let keys: Set<VisitKey>; let interests: Set<Interest>
        let hiddenBase: Set<PlaceGroup> }
    @State private var found: (request: PlaceQuery, groups: Set<PlaceGroup>, places: [Place])?

    private func target(home: String) -> (scope: Scope, home: String) { settings.scopeTarget(in: catalog) }

    var body: some View {
        let home = settings.homeCountry(in: catalog)
        let visits = resolvedVisits(entities, catalog: catalog)
        let t = target(home: home)
        let summaryID = SummaryID(scope: t.scope, home: t.home, keys: Set(visits.values.map(\.key)), interests: settings.interests,
                              hiddenBase: settings.hiddenBase)
        let visitList = Array(visits.values)
        let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
        // A non-empty query searches every group of the selected country; the chips then filter those results by group.
        // A typed query searches inside the selected category (every place of it, the same set the category list shows), or everything when none is selected.
        let request = PlaceQuery(scope: t.scope, home: t.home, group: selectedGroups.count == 1 ? selectedGroups.first : nil, interests: settings.interests,
                                hiddenBase: settings.hiddenBase, text: text, visitedUmbrellas: seenUmbrellas, featuredOnly: false)
        ZStack {
        NavigationStack(path: $path) {
            Group {
            ScrollView {
                VStack(alignment: .leading, spacing: ScopeLayout.spacing) {
                    HStack(spacing: 10) {
                        searchField
                        ScopeSwitcher(catalog: catalog, compact: true)
                    }
                    if text.isEmpty && settings.enabledGroups.isEmpty { noCategories } else if text.isEmpty { categories(t: t, id: summaryID, visits: visits) .transition(.opacity) }
                    if !text.isEmpty, selectedGroups.isEmpty, let found, found.request.text == text, !found.places.isEmpty {
                        queryChips(found.places).transition(.opacity)
                    }
                    // The empty screen is only the category rows; results appear once the user types.
                    if text.isEmpty {
                        EmptyView()
                    } else if let found {
                        let stale = found.request != request || found.groups != selectedGroups
                        if stale { ProgressView().frame(maxWidth: .infinity) }
                        if shown(found, text: text).isEmpty && !stale {
                            EmptyStateView(title: "No places found",
                                           message: request.text.isEmpty ? "Nothing in this category yet." : "Try another spelling or pick another country.",
                                           systemImage: "magnifyingglass")
                        }
                        PagedPlaceGrid(places: shown(found, text: text), visits: visits, catalog: catalog)
                            .opacity(stale ? 0.5 : 1)
                    } else {
                        LoadingRow()
                    }
                }
                .screenContentPadding()
            }
            .scrollDismissesKeyboard(.immediately)
            .modifier(ScrollJumpLog())
            .onAppear { ExploreLog.note("explore root appeared; \(ExploreLog.rowsLine())") }
            .onDisappear { ExploreLog.note("explore root disappeared") }
            .onChange(of: visits.count) { old, new in ExploreLog.note("visits count \(old) -> \(new); \(ExploreLog.rowsLine())") }
            .background(Theme.canvas)
            .screenHeader("Explore", trailing: AnyView(HStack(spacing: 12) { checkInButton; mapToggle }))
            .toolbar(.hidden, for: .navigationBar)
            .task(id: request) {
                guard !text.isEmpty else { return }
                ExploreLog.note("search task fired (query length \(text.count))")
                let groups = selectedGroups
                if let found, found.request == request, found.groups == groups { ExploreLog.note("search task skipped: unchanged"); return }  // back from a place page: same results
                if groups.count > 1 {
                    // The union of the selected categories: per-group results merged and deduplicated, most popular first.
                    try? await Task.sleep(for: .milliseconds(250))
                    if Task.isCancelled { return }
                    let (catalog, q) = (catalog, request)
                    let (merged, mergedPicks) = await Task.detached(priority: .userInitiated) { () -> ([Place], [String: GenericArtChoice]) in
                        var seen = Set<String>(), all: [Place] = []
                        for g in groups {
                            for p in catalog.places(in: q.scope, homeCountry: q.home, group: g, query: q.text, featuredOnly: false,
                                                    interests: q.interests, hiddenBase: q.hiddenBase,
                                                    visitedIDs: q.visitedUmbrellas) where seen.insert(p.id).inserted { all.append(p) }
                        }
                        let sorted = all.sorted { $0.popularity != $1.popularity ? $0.popularity > $1.popularity : $0.id < $1.id }
                        return (sorted, BundledPlaceArt.computeListPicks(sorted))
                    }.value
                    if !Task.isCancelled { BundledPlaceArt.publishListPicks(mergedPicks, owner: "search"); found = (request, groups, merged) }
                } else if let result = await PlaceQuery.run(request, catalog: catalog), !Task.isCancelled {
                    // Neighbouring generic pictures differ (final order); published only now that the result is really shown.
                    let picks = await Task.detached(priority: .userInitiated) { BundledPlaceArt.computeListPicks(result) }.value
                    if !Task.isCancelled {
                        BundledPlaceArt.publishListPicks(picks, owner: "search")
                        found = (request, groups, result)
                    }
                }
            }
            .onChange(of: text) { _, _ in queryKind = nil }
            // A ring asks for a category: back to the Explore root, clear the search, select that category.
            .onChange(of: router.pendingGroup?.group) { _, _ in openPendingGroup() }
            .onChange(of: selectedGroups) { _, now in
                ExploreLog.note("category selection changed (\(now.count))")
                let text = now.isEmpty ? "No category selected" : now.count == 1 ? "1 category selected" : "\(now.count) categories selected"
                UIAccessibility.post(notification: .announcement, argument: text)
            }
            .onAppear { openPendingGroup() }
            // Tapping the Explore tab item again while the map is shown goes back to the list (the same change as the list button).
            .onChange(of: router.exploreRetapTick) { _, _ in if mapMode { mapMode = false } }
            .task(id: settings.enabledGroups.map(\.rawValue).sorted().joined(separator: ",")) { mapGroups = worldwideGroups() }
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: text.isEmpty)
            // The lists are a snapshot: visited places stay in their rows (the mark updates in place) and nothing is rebuilt when a place
            // page is opened and closed or the tab is left and re-entered. The snapshot is rebuilt by pull-to-refresh, a change of
            // category / country / interests, or the search (which replaces the lists while it is used).
            .refreshable {
                suggestionsStale = true
                refreshToken += 1
                try? await Task.sleep(for: .milliseconds(700))
            }
            .task(id: "\(summaryID.hashValue)|\(refreshToken)") {
                ExploreLog.note("summary task fired (visits \(visitList.count), refresh \(refreshToken))")
                let catalog = catalog
                let previous = summary
                let keepSuggestions = !suggestionsStale && previous.map {
                    $0.id.scope == summaryID.scope && $0.id.home == summaryID.home && $0.id.interests == summaryID.interests
                        && $0.id.hiddenBase == summaryID.hiddenBase
                } == true
                if keepSuggestions { ExploreLog.note("suggestions kept") } else {
                    var why: [String] = []
                    if suggestionsStale { why.append("refresh") }
                    if let p = previous {
                        if p.id.scope != summaryID.scope { why.append("scope") }
                        if p.id.home != summaryID.home { why.append("home") }
                        if p.id.interests != summaryID.interests { why.append("interests") }
                        if p.id.hiddenBase != summaryID.hiddenBase { why.append("hiddenBase") }
                    } else { why.append("first") }
                    let reasons = why.joined(separator: ",")
                    ExploreLog.note("suggestions rebuilt: \(reasons)")
                }
                let (value, suggested, suggestedPicks) = await Task.detached(priority: .userInitiated) { () -> (ProgressSummary, [Place], [String: GenericArtChoice]) in
                    let value = Progress.summary(catalog: catalog, visits: visitList, scope: summaryID.scope, homeCountry: summaryID.home,
                                              interests: summaryID.interests, hiddenBase: summaryID.hiddenBase)
                    // Popular (featured) places not yet visited, for the selected country.
                    let top = catalog.popular(in: summaryID.scope, homeCountry: summaryID.home, kind: nil, limit: Self.suggestionPool,
                                              excluding: Set(visitList.map(\.placeID)), interests: summaryID.interests,
                                              hiddenBase: summaryID.hiddenBase, visitedIDs: Set(visitList.map(\.placeID)))
                    let spread = ArtSpread.spread(top, key: BundledPlaceArt.genericGroup(for:))
                    return (value, spread, BundledPlaceArt.computeListPicks(spread))
                }.value
                if !Task.isCancelled {
                    if !keepSuggestions { BundledPlaceArt.publishListPicks(suggestedPicks, owner: "popular") }
                    summary = (summaryID, value, keepSuggestions ? (previous?.suggestions ?? suggested) : suggested)
                    suggestionsStale = false
                    let listed = Set(value.groups.filter { $0.isListed && settings.enabledGroups.contains($0.group) }.map(\.group))
                    if !selectedGroups.isSubset(of: listed) { selectedGroups.formIntersection(listed) }
                }
            }
            // The places of the selected category: the pinned suggestions and the whole category by popularity.
            .task(id: filterKey(t)) {
                guard let key = filterKey(t) else { filtered = nil; return }
                ExploreLog.note("category task fired")
                // Back from a place page the task runs again; the list for this key is already pinned (see `refreshToken`), keep it.
                if filtered?.key == key { ExploreLog.note("category task skipped: unchanged"); return }
                if let old = filtered?.key {
                    var why: [String] = []
                    if old.groups != key.groups { why.append("groups") }
                    if old.scope != key.scope { why.append("scope") }
                    if old.home != key.home { why.append("home") }
                    if old.interests != key.interests { why.append("interests") }
                    if old.hiddenBase != key.hiddenBase { why.append("hiddenBase") }
                    if old.refresh != key.refresh { why.append("refresh") }
                    let reasons = why.joined(separator: ",")
                    ExploreLog.note("category list rebuilt: \(reasons)")
                }
                let catalog = catalog
                let owned = Set(visitList.map(\.placeID))
                // Every unvisited place of the category: the featured ones first, then all the others (`Catalog.categoryPlaces`, cached
                // order); pinned until the screen is refreshed. The list below is windowed, so thousands of places are never all built
                // at once. Same-looking generic pictures are spread locally (`ArtSpread`), deterministic by the order.
                let (result, resultPicks) = await Task.detached(priority: .userInitiated) { () -> ([Place], [String: GenericArtChoice]) in
                    // The union overload also serves one group: popularity order, featured first (the order the list always had).
                    let all = catalog.categoryPlaces(in: key.scope, homeCountry: key.home, groups: key.groups, interests: key.interests,
                                                     hiddenBase: key.hiddenBase, visitedIDs: key.umbrellas)
                    let spread = ArtSpread.spread(all.filter { !owned.contains($0.id) }, key: BundledPlaceArt.genericGroup(for:))
                    return (spread, BundledPlaceArt.computeListPicks(spread))
                }.value
                if !Task.isCancelled { BundledPlaceArt.publishListPicks(resultPicks, owner: "category"); filtered = (key, result) }
            }
            }
            .navigationDestination(for: Place.self) { PlaceDetailView(place: $0, catalog: catalog) }
        }
        .accessibilityHidden(mapMode)
        if mapLoaded {
            // The map fills the screen; the Explore header buttons (same spot and size as in search mode) float on top.
            ZStack(alignment: .top) {
                MapTabView(catalog: catalog, groups: selectedGroups, detailShown: $mapDetailShown)
                // The chip row sits where the search field sits in list mode: header row, then the same gap.
                VStack(spacing: ScreenTitle.bottomPadding + ScreenTitle.contentTop) {
                    HStack(spacing: 12) {
                        Spacer()
                        checkInButton
                        mapToggle
                    }
                    .padding(.horizontal, ScreenTitle.horizontalPadding)
                    // The same chips and selection as the list, over the map under the header buttons.
                    // The map is not filtered by country: its chips come from every place it can show, worldwide.
                    if !settings.enabledGroups.isEmpty, !mapGroups.isEmpty {
                        chipRow(mapGroups, onMap: true).padding(.horizontal, ScreenTitle.horizontalPadding)
                    }
                }
                .padding(.top, ScreenTitle.topPadding)
                .opacity(mapDetailShown ? 0 : 1).allowsHitTesting(!mapDetailShown).accessibilityHidden(mapDetailShown)
            }
                .opacity(mapMode ? 1 : 0)
                .allowsHitTesting(mapMode)
                .accessibilityHidden(!mapMode)
        }
        }
        .sheet(isPresented: $showingCheckIn) { CheckInSheet(catalog: catalog).environment(router) }
    }

    private var checkInButton: some View {
        CircleIconButton(systemImage: "location.viewfinder", label: "Check in here", onMap: mapMode) { showingCheckIn = true }
    }

    /// The one map/search toggle: same place in both modes, only the icon changes.
    private var mapToggle: some View {
        CircleIconButton(systemImage: mapMode ? "list.bullet" : "map", label: mapMode ? "Back to search" : "Show map",
                         title: mapMode ? "List" : "Map", onMap: mapMode) {
            if mapMode { mapMode = false } else { mapLoaded = true; mapMode = true }
        }
    }

    private func openPendingGroup() {
        guard let request = router.pendingGroup else { return }
        router.pendingGroup = nil
        query = ""
        mapMode = false
        // The Explore root takes over the ring's scope, so the root rows and the pushed list agree.
        settings.setScope(request.scope == .global ? .worldwide : (request.home == settings.homeCountry(in: catalog) ? .home : .country(request.home)),
                          catalog: catalog)
        path = NavigationPath()
        selectedGroups = [request.group]
    }

    /// The same category list apart from the refresh token: the old list stays on screen until the new one arrives (no collapse).
    private static func sameList(_ a: FilterKey, _ b: FilterKey) -> Bool {
        a.groups == b.groups && a.scope == b.scope && a.home == b.home && a.interests == b.interests && a.hiddenBase == b.hiddenBase && a.umbrellas == b.umbrellas
    }

    /// The series umbrellas the user has a visit on: only those are listed (Core hides every other umbrella).
    private var seenUmbrellas: Set<String> { catalog.hasUmbrellas ? catalog.visitedUmbrellaIDs(entities.map(\.placeID)) : [] }

    private func filterKey(_ t: (scope: Scope, home: String)) -> FilterKey? {
        selectedGroups.isEmpty ? nil : FilterKey(groups: selectedGroups, scope: t.scope, home: t.home, interests: settings.interests,
                                                 hiddenBase: settings.hiddenBase, refresh: refreshToken, umbrellas: seenUmbrellas)
    }

    /// Category chips (single-select filters) and the list below them.
    @ViewBuilder
    private func categories(t: (scope: Scope, home: String), id: SummaryID, visits: [String: Visit]) -> some View {
        if let summary, summary.id.scope == id.scope, summary.id.home == id.home {
            chipRow(listedGroups ?? [], onMap: false)
            placesSection(summary: summary, visits: visits, t: t)
                .opacity(summary.id == id ? 1 : 0.5)
        }
    }

    /// The chips of the map: every enabled group with more than one place anywhere (the map shows places worldwide), in group order.
    /// Computed once per change of the enabled groups, not per render.
    private func worldwideGroups() -> [PlaceGroup] {
        let (enabled, hidden) = (settings.interests, settings.hiddenBase)
        var counts: [PlaceGroup: Int] = [:]
        for p in catalog.places where !p.retired && !p.umbrella {
            for g in p.groups(enabled: enabled, hiddenBase: hidden) { counts[g, default: 0] += 1 }
        }
        return PlaceGroup.allCases.filter { settings.enabledGroups.contains($0) && (counts[$0] ?? 0) > 1 }
    }

    /// One scrolling row: a chip per listed group. Tapping a chip selects it; tapping it again clears it.
    private var listedGroups: [PlaceGroup]? {
        summary.map { $0.value.groups.filter { $0.isListed && settings.enabledGroups.contains($0.group) }.map(\.group) }
    }

    private func chipRow(_ groups: [PlaceGroup], onMap: Bool) -> some View {
        CategoryChipRow(groups: groups, selection: $selectedGroups, onMap: onMap)
    }

    /// "Suggested places" with the compact / large toggle. A selected category lists all its unvisited places by popularity.
    @ViewBuilder
    private func placesSection(summary: (id: SummaryID, value: ProgressSummary, suggestions: [Place]),
                               visits: [String: Visit], t: (scope: Scope, home: String)) -> some View {
        let group: Bool? = selectedGroups.isEmpty ? nil : true
        let ready = filtered.flatMap { f in filterKey(t).map { Self.sameList($0, f.key) } == true ? f : nil }
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Text("Popular places").font(.title3.bold()).foregroundStyle(Theme.ink).accessibilityAddTraits(.isHeader)
                Spacer()
                Button { listCompact.toggle() } label: {
                    Image(systemName: listCompact ? "rectangle.grid.1x2" : "list.bullet")
                        .font(.system(size: 16, weight: .semibold)).foregroundStyle(Theme.accent)
                        .frame(width: 44, height: 44).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(listCompact ? "Show large cards" : "Show compact list")
            }
            if group != nil && ready == nil {
                LoadingRow()
            } else if group != nil {
                let places = ready?.suggestions ?? []
                if places.isEmpty {
                    EmptyStateView(title: "You have visited every place here", message: "Pick another category or country for more.",
                                   systemImage: "checkmark.seal")
                } else { PagedPlaceGrid(places: places, visits: visits, catalog: catalog, compact: listCompact) }
            } else if summary.suggestions.isEmpty {
                Text("Nothing to suggest here yet. Switch to Worldwide or search for a place.").font(.subheadline).foregroundStyle(Theme.slate)
            } else {
                let shownSuggestions = Self.visibleSuggestions(summary.suggestions, visited: Set(visits.keys))
                suggestedList(shownSuggestions, visits: visits)
            }
            if group == nil {
                MorePlacesSection(catalog: catalog, scope: t.scope, home: t.home, interests: summary.id.interests,
                                  hiddenBase: summary.id.hiddenBase, pool: summary.suggestions, refresh: refreshToken,
                                  visits: visits, compact: listCompact)
            }
        }
        // Row counts for the diagnostics log, recorded here and not while the body is evaluated.
        .onChange(of: ready?.suggestions.count, initial: true) { _, n in ExploreLog.rows["category"] = n ?? -1 }
        .onChange(of: visits.count, initial: true) { _, _ in
            ExploreLog.rows["popular"] = Self.visibleSuggestions(summary.suggestions, visited: Set(visits.keys)).count
        }
    }

    /// How many popular unvisited places are fetched; the list shows the first `suggestionCount` unvisited ones.
    private static let suggestionPool = 40
    private static let suggestionCount = 6

    /// The pool places in popularity order up to the sixth unvisited one. A place marked since the pool was fetched stays in
    /// its position (with its Visited state, so a mistaken tap can be undone) and the next popular place is pulled in at the end:
    /// always six unvisited places while the pool lasts.
    static func visibleSuggestions(_ pool: [Place], visited: Set<String>) -> [Place] {
        var shown: [Place] = [], unvisited = 0
        for p in pool {
            shown.append(p)
            if !visited.contains(p.id) {
                unvisited += 1
                if unvisited == suggestionCount { break }
            }
        }
        return shown
    }

    @ViewBuilder
    private func suggestedList(_ places: [Place], visits: [String: Visit]) -> some View {
        if listCompact { PagedPlaceGrid(places: places, visits: visits, catalog: catalog, compact: true) }
        else { PlaceList(places: places, visits: visits, catalog: catalog) }
    }

    /// Every group is switched off: nothing to browse until at least one is turned on in Settings.
    private var noCategories: some View {
        EmptyStateView(title: "No categories selected", message: "Choose what to explore in Settings.",
                       systemImage: "slider.horizontal.3", actionTitle: "Open Settings") {
            router.settingsScrollsToInterests = true; openSettings()
        }
    }

    private var searchField: some View {
        PlaceSearchField(text: $query, prompt: selectedGroups.count == 1 ? "Search \(selectedGroups.first!.title.lowercased())" : selectedGroups.count > 1 ? "Search selected categories" : "Search places")
    }

    /// The found places narrowed to the chosen group (only for a non-empty query).
    private func shown(_ found: (request: PlaceQuery, groups: Set<PlaceGroup>, places: [Place]), text: String) -> [Place] {
        guard !text.isEmpty, let queryKind, found.request.text == text else { return found.places }
        return found.places.filter {
            let gs = $0.groups(enabled: settings.interests, hiddenBase: settings.hiddenBase)
            return (gs.isEmpty ? [$0.group] : gs).contains(queryKind)
        }
    }

    /// Group chips for a non-empty query: "All" first, then each group present in the results with its count.
    private func queryChips(_ places: [Place]) -> some View {
        var perKind: [PlaceGroup: Int] = [:]
        let (enabled, hidden) = (settings.interests, settings.hiddenBase)
        // A place counts in every group it belongs to; one outside all shown groups (found by search) keeps its own group.
        for p in places {
            let gs = p.groups(enabled: enabled, hiddenBase: hidden)
            for g in gs.isEmpty ? [p.group] : gs { perKind[g, default: 0] += 1 }
        }
        let present = PlaceGroup.allCases.filter { perKind[$0] != nil }
        let active = queryKind.flatMap { perKind[$0] != nil ? $0 : nil }
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack {
                chip("All \(places.count.formatted())", tint: Theme.ocean, selected: active == nil) { queryKind = nil }
                ForEach(present, id: \.self) { k in
                    chip("\(k.title) \((perKind[k] ?? 0).formatted())", tint: Theme.color(for: k), selected: active == k) { queryKind = k }
                }
            }
        }
    }
    private func chip(_ title: String, tint: Color, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(Theme.rounded(.subheadline, weight: .bold))
                .padding(.horizontal, 14).padding(.vertical, 7)
                .foregroundStyle(selected ? Color.white : Theme.ink)
                .background(selected ? Theme.actionFill : tint.opacity(0.13), in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}



/// "More places": everything the Suggested list does not show, for the current scope, loaded in pages of 40 as the user
/// scrolls. The excluded set (Suggested ids and visited places) is fixed when the list starts, so marking a place from the
/// list does not move the rows under the finger; the place leaves the list the next time it is rebuilt (scope, interests,
/// refresh token or Suggested pool change, or the screen coming back).
private struct MorePlacesSection: View {
    let catalog: Catalog
    let scope: Scope
    let home: String
    let interests: Set<Interest>
    let hiddenBase: Set<PlaceGroup>
    let pool: [Place]
    let refresh: Int
    let visits: [String: Visit]
    let compact: Bool

    private struct Key: Hashable {
        let scope: Scope; let home: String; let interests: Set<Interest>; let hiddenBase: Set<PlaceGroup>
        let refresh: Int; let pool: [String]; let umbrellas: Set<String>
    }
    @State private var places: [Place] = []
    @State private var excluded: Set<String> = []
    @State private var done = false
    @State private var loading = false
    /// Rows taken from Core so far (the paging offset), independent of any de-duplication of the shown list.
    @State private var consumed = 0
    @State private var started: Key?
    @State private var replacing = false
    private static let pageSize = 40

    private var key: Key {
        Key(scope: scope, home: home, interests: interests, hiddenBase: hiddenBase, refresh: refresh, pool: pool.map(\.id),
            umbrellas: catalog.hasUmbrellas ? catalog.visitedUmbrellaIDs(visits.keys) : [])
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if !places.isEmpty {
                Text("More places").font(.title3.bold()).foregroundStyle(Theme.ink)
                    .accessibilityAddTraits(.isHeader).padding(.top, 8)
                LazyVStack(alignment: .leading, spacing: compact ? 12 : 16) {
                    ForEach(places) { place in
                        Group {
                            if compact { CompactPlaceRow(place: place, visit: visits[place.id], catalog: catalog) }
                            else { ListedPlaceCard(place: place, visits: visits, catalog: catalog).frame(maxWidth: .infinity) }
                        }
                        .onAppear { if place.id == places.last?.id { Task { await loadNext() } } }
                    }
                }
                if loading { ProgressView().frame(maxWidth: .infinity).accessibilityLabel("Loading") }
            }
        }
        // `.task` starts again every time the screen reappears (coming back from a place page). The same key means the same list: keep it
        // as it is (visited places stay in their rows, loaded pages stay loaded) instead of rebuilding it from the first page.
        .task(id: key) {
            ExploreLog.note("more places task fired")
            if started == key, !replacing { ExploreLog.note("more places task skipped: unchanged"); return }
            await restart()
        }
        .onChange(of: places.count, initial: true) { _, n in ExploreLog.rows["more"] = n }
        .onAppear { ExploreLog.note("more places appeared") }
        .onDisappear { ExploreLog.note("more places disappeared") }
    }

    private func restart() async {
        let k = key
        // The whole Suggested pool, not only the visible rows: marking a suggestion pulls the next pool place into Suggested.
        // The shown rows stay until the first new page arrives (replacing = true), so a refresh never collapses the list.
        if let old = started {
            var why: [String] = []
            if old.scope != k.scope { why.append("scope") }
            if old.home != k.home { why.append("home") }
            if old.interests != k.interests { why.append("interests") }
            if old.hiddenBase != k.hiddenBase { why.append("hiddenBase") }
            if old.refresh != k.refresh { why.append("refresh") }
            if old.pool != k.pool { why.append("pool") }
            let reasons = why.joined(separator: ",")
            ExploreLog.note("more places rebuilt: \(reasons) rows=\(places.count)")
        }
        replacing = true; done = false; loading = false; consumed = 0
        excluded = Set(pool.map(\.id)).union(visits.keys)
        started = k
        await loadNext()
    }

    private func loadNext() async {
        guard !loading, !done, let k = started else { return }
        loading = true
        let (catalog, excluded, offset) = (catalog, excluded, consumed)
        // Same-looking generic pictures are spread inside the page; the first slot also avoids the last picture already shown.
        let previous = replacing ? nil : places.last.flatMap(BundledPlaceArt.genericGroup(for:))
        let previousPlace = replacing ? nil : places.last
        let page = await Task.detached(priority: .userInitiated) {
            catalog.restOfPlaces(in: k.scope, homeCountry: k.home, kind: nil, interests: k.interests, hiddenBase: k.hiddenBase,
                                 excluding: excluded, offset: offset, limit: Self.pageSize, visitedIDs: k.umbrellas)
        }.value
        let spreadPage = ArtSpread.spread(page, after: previous, key: BundledPlaceArt.genericGroup(for:))
        let pagePicks = await Task.detached(priority: .userInitiated) { BundledPlaceArt.computeListPicks(spreadPage, after: previousPlace) }.value
        guard started == k, !Task.isCancelled else { loading = false; return }
        BundledPlaceArt.publishListPicks(pagePicks, owner: "more")
        consumed += page.count
        if replacing { replacing = false; places = [] }
        let have = Set(places.map(\.id))
        places += spreadPage.filter { !have.contains($0.id) }
        ExploreLog.note("more places page appended: rows \(places.count), page \(page.count)")
        if page.count < Self.pageSize { done = true }
        loading = false
    }
}

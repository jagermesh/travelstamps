import SwiftUI
import SwiftData

struct SearchView: View {
    let catalog: Catalog
    @Environment(AppSettings.self) private var settings
    @Query private var entities: [VisitEntity]
    @State private var query = ""
    @State private var kind: PlaceGroup?
    /// True once the user picked a chip (including All); until then the first group is selected.
    @State private var kindChosen = false
    /// Group filter over the results of a non-empty query (nil = all groups).
    @State private var queryKind: PlaceGroup?
    @State private var groups: [PlaceGroup]?
    @State private var counts: [PlaceGroup: Int] = [:]
    @State private var path = NavigationPath()
    /// Explore's map mode. The map is created the first time it is opened and then kept (camera included).
    @State private var mapMode = false
    @State private var mapLoaded = false
    @Environment(AppRouter.self) private var router
    @Environment(\.openSettings) private var openSettings
    @State private var summary: (id: SummaryID, value: ProgressSummary, suggestions: [Place])?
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
    @State private var found: (request: PlaceQuery, places: [Place])?

    private func target(home: String) -> (scope: Scope, home: String) { settings.scopeTarget(in: catalog) }

    var body: some View {
        let home = settings.homeCountry(in: catalog)
        let visits = resolvedVisits(entities)
        let t = target(home: home)
        let summaryID = SummaryID(scope: t.scope, home: t.home, keys: Set(visits.values.map(\.key)), interests: settings.interests,
                              hiddenBase: settings.hiddenBase)
        let visitList = Array(visits.values)
        let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
        // A non-empty query searches every group of the selected country; the chips then filter those results by group.
        let request = PlaceQuery(scope: t.scope, home: t.home, group: text.isEmpty ? kind : nil, interests: settings.interests, hiddenBase: settings.hiddenBase, text: text,
                                featuredOnly: text.isEmpty)
        ZStack {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: ScopeLayout.spacing) {
                    searchField
                    ScopeSwitcher(catalog: catalog)
                    if text.isEmpty && settings.enabledGroups.isEmpty { noCategories } else if text.isEmpty { categories(t: t, id: summaryID, visits: visits) .transition(.opacity) }
                    if !text.isEmpty, let found, found.request.text == text, !found.places.isEmpty {
                        queryChips(found.places).transition(.opacity)
                    }
                    // The empty screen is only the category rows; results appear once the user types.
                    if text.isEmpty {
                        EmptyView()
                    } else if let found, groups != nil {
                        let stale = found.request != request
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
                .padding(.horizontal, ScreenTitle.horizontalPadding).padding(.top, 4).padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Theme.canvas)
            .screenHeader("Explore", trailing: AnyView(HStack(spacing: 12) { checkInButton; mapToggle }))
            .toolbar(.hidden, for: .navigationBar)
            // The groups available for the chosen country; the first one is selected until the user chooses.
            .task(id: "\(t.scope.rawValue)|\(t.home)|\(settings.enabledGroups.map(\.rawValue).sorted())") {
                let (scope, code, interests, hiddenBase) = (t.scope, t.home, settings.interests, settings.hiddenBase)
                let catalog = catalog
                // Counts use the public `places` filter per group (cached per selection by this task id).
                let (present, perKind) = await Task.detached(priority: .userInitiated) { () -> ([PlaceGroup], [PlaceGroup: Int]) in
                    var counts: [PlaceGroup: Int] = [:]
                    for k in PlaceGroup.groups(enabling: interests, hiddenBase: hiddenBase) {
                        let n = catalog.featuredCount(in: scope, homeCountry: code, group: k, interests: interests, hiddenBase: hiddenBase)
                        if n > 0 { counts[k] = n }
                    }
                    return (PlaceGroup.groups(enabling: interests, hiddenBase: hiddenBase).filter { counts[$0] != nil }, counts)
                }.value
                if Task.isCancelled { return }
                counts = perKind
                groups = present
                if !kindChosen || (kind != nil && !present.contains(kind!)) { kind = present.first }
            }
            .task(id: request) {
                guard groups != nil else { return }
                if let result = await PlaceQuery.run(request, catalog: catalog) { found = (request, result) }
            }
            .onChange(of: text) { _, _ in queryKind = nil }
            // A Journey ring asks for a group: back to the Explore root, clear the search, push that group's list.
            .onChange(of: router.pendingGroup?.group) { _, _ in openPendingGroup() }
            .onAppear { openPendingGroup() }
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: text.isEmpty)
            .onDisappear { if summary != nil { suggestionsStale = true } }
            .onAppear { if suggestionsStale { refreshToken += 1 } }
            .task(id: "\(summaryID.hashValue)|\(refreshToken)") {
                let catalog = catalog
                let previous = summary
                let keepSuggestions = !suggestionsStale && previous.map {
                    $0.id.scope == summaryID.scope && $0.id.home == summaryID.home && $0.id.interests == summaryID.interests
                        && $0.id.hiddenBase == summaryID.hiddenBase
                } == true
                let (value, suggested) = await Task.detached(priority: .userInitiated) { () -> (ProgressSummary, [Place]) in
                    let value = Progress.summary(catalog: catalog, visits: visitList, scope: summaryID.scope, homeCountry: summaryID.home,
                                              interests: summaryID.interests, hiddenBase: summaryID.hiddenBase)
                    // Popular (featured) places not yet visited, for the selected country.
                    let top = catalog.popular(in: summaryID.scope, homeCountry: summaryID.home, kind: nil, limit: 6,
                                              excluding: Set(visitList.map(\.placeID)), interests: summaryID.interests,
                                              hiddenBase: summaryID.hiddenBase)
                    return (value, top)
                }.value
                if !Task.isCancelled {
                    summary = (summaryID, value, keepSuggestions ? (previous?.suggestions ?? suggested) : suggested)
                    suggestionsStale = false
                }
            }
            .navigationDestination(for: GroupRoute.self) { GroupListView(catalog: catalog, route: $0).id($0) }
            .navigationDestination(for: Place.self) { PlaceDetailView(place: $0, catalog: catalog) }
        }
        .accessibilityHidden(mapMode)
        if mapLoaded {
            // The map fills the screen; the Explore header buttons (same spot and size as in search mode) float on top.
            ZStack(alignment: .top) {
                MapTabView(catalog: catalog)
                HStack(spacing: 12) {
                    Spacer()
                    checkInButton
                    mapToggle
                    SettingsButton()
                }
                .padding(.horizontal, ScreenTitle.horizontalPadding)
                .padding(.top, 8)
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
        CircleIconButton(systemImage: mapMode ? "list.bullet" : "map", label: mapMode ? "Back to search" : "Show map") {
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
        var fresh = NavigationPath()
        fresh.append(GroupRoute(group: request.group, scope: request.scope, home: request.home))
        path = fresh
    }

    /// One row per group: featured-only progress (Progress.summary), opens the full group list.
    @ViewBuilder
    private func categories(t: (scope: Scope, home: String), id: SummaryID, visits: [String: Visit]) -> some View {
        if let summary, summary.id.scope == id.scope, summary.id.home == id.home {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Explore by category").font(.title3.bold()).foregroundStyle(Theme.ink)
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    // Only while some group is off: opens Settings, where the groups are switched on.
                    if settings.enabledGroups.count < PlaceGroup.allCases.count {
                        Button { router.settingsScrollsToInterests = true; openSettings() } label: {
                            Label("Customize", systemImage: "slider.horizontal.3").font(.subheadline.weight(.medium))
                                .frame(minHeight: 44)
                        }
                        .buttonStyle(.plain).foregroundStyle(Theme.accent)
                        .accessibilityHint("Opens Settings to add more categories")
                    }
                }
                let listed = summary.value.groups.filter { $0.isListed && settings.enabledGroups.contains($0.group) }
                if listed.isEmpty {
                    EmptyView()
                } else if listed.count > 5 && !dynamicTypeSize.isAccessibilitySize {
                    categoryGrid(listed, t: t)
                } else {
                    VStack(spacing: 0) {
                        ForEach(listed, id: \.group) { progress in
                            categoryRow(progress, t: t)
                            if progress.group != listed.last?.group {
                                Divider().overlay(Theme.line).padding(.leading, 68)
                            }
                        }
                    }
                    .background(Theme.surface, in: RoundedRectangle(cornerRadius: 18))
                }
            }
            .opacity(summary.id == id ? 1 : 0.5)
            if !summary.suggestions.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Suggested places").font(.title3.bold()).foregroundStyle(Theme.ink)
                        .accessibilityAddTraits(.isHeader)
                    PlaceList(places: summary.suggestions, visits: visits, catalog: catalog)
                }
                .opacity(summary.id == id ? 1 : 0.5)
            }
        }
    }

    /// Every group is switched off: nothing to browse until at least one is turned on in Settings.
    private var noCategories: some View {
        EmptyStateView(title: "No categories selected", message: "Choose what to explore in Settings.",
                       systemImage: "slider.horizontal.3", actionTitle: "Open Settings") {
            router.settingsScrollsToInterests = true; openSettings()
        }
    }

    /// More than five groups: two columns of compact plates (equal heights per row, an odd last plate stays left).
    private func categoryGrid(_ groups: [GroupProgress], t: (scope: Scope, home: String)) -> some View {
        let rows = stride(from: 0, to: groups.count, by: 2).map { Array(groups[$0..<min($0 + 2, groups.count)]) }
        return Grid(horizontalSpacing: ScopeLayout.spacing, verticalSpacing: ScopeLayout.spacing) {
            ForEach(rows, id: \.first?.group) { row in
                GridRow {
                    ForEach(row, id: \.group) { categoryPlate($0, t: t).gridCellColumns(1) }
                    if row.count == 1 { Color.clear.frame(height: 0) }
                }
            }
        }
    }

    private func categoryPlate(_ progress: GroupProgress, t: (scope: Scope, home: String)) -> some View {
        NavigationLink(value: GroupRoute(group: progress.group, scope: t.scope, home: t.home)) {
            VStack(alignment: .leading, spacing: 8) {
                GroupEmblem(group: progress.group)
                Text(progress.group.title)
                    .font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink)
                    .lineLimit(3).multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                ProgressBar(value: Double(progress.visited), total: Double(progress.total),
                            tint: Theme.color(for: progress.group))
                Text("\(progress.visited) of \(progress.total) visited")
                    .font(.caption).foregroundStyle(Theme.slate).lineLimit(2)
            }
            .padding(12)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(progress.group.title), \(progress.visited) of \(progress.total) visited")
    }

    private func categoryRow(_ progress: GroupProgress, t: (scope: Scope, home: String)) -> some View {
        NavigationLink(value: GroupRoute(group: progress.group, scope: t.scope, home: t.home)) {
            HStack(spacing: 12) {
                GroupEmblem(group: progress.group)
                VStack(alignment: .leading, spacing: 6) {
                    Text(progress.group.title)
                        .font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink)
                    ProgressBar(value: Double(progress.visited), total: Double(progress.total),
                                tint: Theme.color(for: progress.group))
                    Text("\(progress.visited) of \(progress.total) visited")
                        .font(.caption).foregroundStyle(Theme.slate)
                }
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold)).foregroundStyle(Theme.slate)
                    .accessibilityHidden(true)
            }
            .padding(14).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }

    private var searchField: some View {
        PlaceSearchField(text: $query, prompt: "Search places, states, countries")
    }

    /// The found places narrowed to the chosen group (only for a non-empty query).
    private func shown(_ found: (request: PlaceQuery, places: [Place]), text: String) -> [Place] {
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

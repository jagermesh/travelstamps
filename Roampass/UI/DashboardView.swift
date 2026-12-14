import SwiftUI
import SwiftData

/// Navigation value for the full category directory.
struct GroupRoute: Hashable {
    let group: PlaceGroup
    /// The scope and country the list shows: exactly what the row or ring that opened it was counting.
    let scope: Scope
    let home: String
}

struct DashboardView: View {
    let catalog: Catalog
    /// Switches to the Explore tab.
    var openExplore: () -> Void = {}
    @Environment(AppSettings.self) private var settings
    @Query private var entities: [VisitEntity]
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var snapshot: DashboardSnapshot?
    /// Local filter over the visited list; not persisted.
    @State private var visitedQuery = ""
    /// Ids matching `visitedQuery` (computed off the main thread, debounced); nil while the query is empty.
    @State private var visitedMatches: Set<String>?
    @AppStorage("journey.visitedCompact") private var compact = false

    var body: some View {
        let home = settings.homeCountry(in: catalog)
        let visits = resolvedVisits(entities)
        let target = settings.scopeTarget(in: catalog)
        let scope = target.scope
        let input = DashboardSnapshot.Input(scope: scope, home: target.home, keys: Set(visits.values.map(\.key)),
                                            interests: settings.interests, hiddenBase: settings.hiddenBase)

        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 22) {
                    PersistenceWarning(mode: settings.persistence)
                    // Same spacing as Explore (`ScopeLayout`); the page's own 22 pt rhythm resumes below the content gap.
                    VStack(spacing: ScopeLayout.spacing) {
                        PlaceSearchField(text: $visitedQuery, prompt: "Search visited places")
                        ScopeSwitcher(catalog: catalog)
                    }
                    .padding(.bottom, ScopeLayout.spacing - 22)
                    if let snapshot, snapshot.input.scope == scope, snapshot.input.home == target.home {
                        // Same scope: when only the visits changed the old content stays, dimmed, until the new one is ready.
                        let stale = snapshot.input != input
                        content(snapshot, home: home)
                            .opacity(stale ? 0.5 : 1)
                            .overlay(alignment: .top) { if stale { ProgressView().padding(.top, 8) } }
                    } else {
                        LoadingRow()
                    }
                    NavigationLink { ProPreviewView() } label: { proBanner }.buttonStyle(.plain)
                }
                .padding(.horizontal, ScreenTitle.horizontalPadding).padding(.top, 4).padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Theme.canvas)
            .screenHeader("Roampass")
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Place.self) { PlaceDetailView(place: $0, catalog: catalog) }
            .navigationDestination(for: GroupRoute.self) { GroupListView(catalog: catalog, route: $0).id($0) }
        }
        // Live filter of the visited list: 150 ms debounce, matching done off the main thread.
        .task(id: "\(visitedQuery)|\(snapshot?.visited.count ?? 0)|\(snapshot?.visited.first?.id ?? "")") {
            let query = visitedQuery.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !query.isEmpty, let places = snapshot?.visited else { visitedMatches = nil; return }
            try? await Task.sleep(for: .milliseconds(150))
            if Task.isCancelled { return }
            let catalog = catalog
            let ids = await Task.detached(priority: .userInitiated) { () -> Set<String> in
                let needle = Catalog.fold(query)
                var out = Set<String>()
                for p in places {
                    let hay = [p.name] + p.countryCodes.map { catalog.profile(for: $0)?.name ?? $0 } + p.allRegions
                    if hay.contains(where: { Catalog.fold($0).contains(needle) }) { out.insert(p.id) }
                }
                return out
            }.value
            if !Task.isCancelled { visitedMatches = ids }
        }
        // Recomputed once per change of scope, home country or visit fingerprint.
        .task(id: input) {
            let catalog = catalog
            let list = Array(visits.values)
            let result = await Task.detached(priority: .userInitiated) {
                DashboardSnapshot.compute(input, visits: list, catalog: catalog)
            }.value
            if !Task.isCancelled { snapshot = result }
        }
    }

    @ViewBuilder
    private func content(_ snap: DashboardSnapshot, home: String) -> some View {
        summaryCard(snap.summary, countries: snap.countries, continents: snap.continents)
        if snap.inScopeIsEmpty {
            EmptyStateView(title: "No places here yet", message: "Switch to Worldwide to explore more places.")
        } else {
            if !snap.visited.isEmpty {
                let query = visitedQuery.trimmingCharacters(in: .whitespacesAndNewlines)
                let visibleVisited = query.isEmpty ? snap.visited
                    : snap.visited.filter { visitedMatches?.contains($0.id) ?? false }
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        sectionTitle("Visited places")
                        Spacer()
                        Button { compact.toggle() } label: {
                            Image(systemName: compact ? "rectangle.grid.1x2" : "list.bullet")
                                .font(.system(size: 16, weight: .semibold)).foregroundStyle(Theme.accent)
                                .frame(width: 44, height: 44).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(compact ? "Show large cards" : "Show compact list")
                    }
                    if !query.isEmpty && visibleVisited.isEmpty && visitedMatches != nil {
                        EmptyStateView(title: "No visited places match", message: "Try another spelling.", systemImage: "magnifyingglass")
                    } else if settings.scopeChoice == .worldwide {
                        CountryGroupedVisited(places: visibleVisited, visits: snap.visitedVisits, catalog: catalog, home: home, compact: compact)
                    } else {
                        PagedPlaceGrid(places: visibleVisited, visits: snap.visitedVisits, catalog: catalog, compact: compact)
                    }
                }
            } else {
                EmptyStateView(title: "Nothing here yet",
                               message: "Open Explore and mark the places you have visited.",
                               systemImage: "safari", actionTitle: "Open Explore", action: openExplore)
                // Suggestions only while nothing is visited yet.
                if !snap.suggestions.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        sectionTitle("Suggested next")
                        PlaceList(places: snap.suggestions, visits: [:], catalog: catalog)
                    }
                }
            }
        }
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title).font(.title3.bold()).foregroundStyle(Theme.ink)
            .accessibilityAddTraits(.isHeader)
    }

    private func summaryCard(_ summary: ProgressSummary, countries: Int, continents: Int) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            if dynamicTypeSize < .accessibility1 {
                HStack(spacing: 0) {
                    stat(summary.visited, "Places")
                    Divider().frame(height: 44)
                    stat(countries, "Countries")
                    Divider().frame(height: 44)
                    stat(continents, "Continents", accessibility: "\(continents) continents visited")
                }
            } else {
                VStack(spacing: 10) {
                    stat(summary.visited, "Places")
                    stat(countries, "Countries")
                    stat(continents, "Continents", accessibility: "\(continents) continents visited")
                }
            }
            ProgressBar(value: Double(summary.visited), total: Double(summary.total), tint: Theme.accent)
            Text("\(summary.visited) of \(summary.total) places explored")
                .font(.caption).foregroundStyle(Theme.slate)
            if summary.extraVisited > 0 {
                Text("+\(summary.extraVisited) more places outside the main list")
                    .font(.caption2).foregroundStyle(Theme.slate)
            }
        }
        .padding(16)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 18))
    }

    private func stat(_ value: Int, _ title: String, accessibility: String? = nil) -> some View {
        VStack(spacing: 3) {
            Text(value.formatted()).font(.title.bold()).monospacedDigit().foregroundStyle(Theme.accent)
            Text(title).font(.footnote).foregroundStyle(Theme.slate)
                .lineLimit(1).minimumScaleFactor(0.85)
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibility ?? "\(value.formatted()) \(title)")
    }

    private var proBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: "sparkles").foregroundStyle(Theme.accent)
            VStack(alignment: .leading, spacing: 2) {
                Text("Roampass Pro").font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink)
                Text("See what is coming").font(.caption).foregroundStyle(Theme.slate)
            }
            Spacer()
            Image(systemName: "chevron.right").foregroundStyle(Theme.slate).font(.footnote)
        }
        .padding(14)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16))
        .accessibilityElement(children: .combine)
        .accessibilityHint("Opens the Roampass Pro preview")
    }
}

struct ProgressBar: View {
    let value: Double
    let total: Double
    let tint: Color

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.line)
                if total > 0 && value > 0 {
                    Capsule().fill(tint).frame(width: geo.size.width * min(1, value / total))
                }
            }
        }
        .frame(height: 5)
        .accessibilityHidden(true)
    }
}

/// Whole group as a lazy grid, searchable with the same catalog filter (debounced, filtered off the main thread).
struct GroupListView: View {
    let catalog: Catalog
    let route: GroupRoute
    @Environment(AppSettings.self) private var settings
    @Query private var entities: [VisitEntity]
    @State private var query = ""
    @State private var found: (request: PlaceQuery, places: [Place])?

    var body: some View {
        let visits = resolvedVisits(entities)
        let request = PlaceQuery(scope: route.scope, home: route.home, group: route.group, interests: settings.interests, hiddenBase: settings.hiddenBase, text: query.trimmingCharacters(in: .whitespacesAndNewlines),
                                featuredOnly: true)
        ScrollView {
            // The same field and metrics as Explore and Journey: page margins, `ScopeLayout.spacing` below.
            VStack(alignment: .leading, spacing: ScopeLayout.spacing) {
                PlaceSearchField(text: $query, prompt: "Search this group")
                if let found {
                    let stale = found.request != request
                    if stale { ProgressView().frame(maxWidth: .infinity) }
                    if found.places.isEmpty && !stale {
                        EmptyStateView(title: "No places found", message: "Try another spelling.", systemImage: "magnifyingglass")
                    }
                    PagedPlaceGrid(places: found.places, visits: visits, catalog: catalog)
                        .opacity(stale ? 0.5 : 1)
                } else {
                    LoadingRow()
                }
            }
            .padding(.horizontal, ScreenTitle.horizontalPadding).padding(.top, 4).padding(.bottom, 24)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Theme.canvas)
        .navigationTitle(route.group.longTitle)
        .navigationBarTitleDisplayMode(.inline)
        .task(id: request) {
            if let result = await PlaceQuery.run(request, catalog: catalog) { found = (request, result) }
        }
    }
}

/// Worldwide "Visited places": one lazy section per country, a place under its first country code (the passport rule).
/// `places` arrive newest visit first, so first appearance orders the sections by most recent visit and keeps the
/// within-section order (visit date descending, same tie-break as the flat list).
private struct CountryGroupedVisited: View {
    let places: [Place]
    let visits: [String: Visit]
    let catalog: Catalog
    let home: String
    var compact = false

    private struct Group: Identifiable { let code: String; let places: [Place]; var id: String { code } }

    private var groups: [Group] {
        var order: [String] = [], byCode: [String: [Place]] = [:]
        for p in places {
            let code = p.primaryCountry(home: home) ?? "ZZ"
            if byCode[code] == nil { order.append(code) }
            byCode[code, default: []].append(p)
        }
        return order.map { Group(code: $0, places: byCode[$0] ?? []) }
    }

    var body: some View {
        LazyVStack(alignment: .leading, spacing: 18) {
            ForEach(groups) { group in
                VStack(alignment: .leading, spacing: 10) {
                    let name = catalog.profile(for: group.code)?.name ?? group.code
                    Text("\(Flag.emoji(group.code)) \(name) \u{00B7} \(group.places.count)")
                        .font(.caption.weight(.semibold)).textCase(.uppercase).tracking(0.6)
                        .foregroundStyle(Theme.slate)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityLabel("\(name), \(group.places.count) places")
                    PagedPlaceGrid(places: group.places, visits: visits, catalog: catalog, compact: compact)
                }
            }
        }
    }
}

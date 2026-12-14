import SwiftUI
import SwiftData

/// Navigation value for the full category directory.
struct GroupRoute: Hashable { let kind: PlaceKind }

struct DashboardView: View {
    let catalog: Catalog
    /// Switches to the Explore tab.
    var openExplore: () -> Void = {}
    @Environment(AppSettings.self) private var settings
    @AppStorage(AppSettings.scopeKey) private var scope: Scope = .home
    @Query private var entities: [VisitEntity]
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var snapshot: DashboardSnapshot?

    var body: some View {
        let home = settings.homeCountry(in: catalog)
        let visits = resolvedVisits(entities)
        let input = DashboardSnapshot.Input(scope: scope, home: home, keys: Set(visits.values.map(\.key)))

        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 22) {
                    PersistenceWarning(mode: settings.persistence)
                    ScopeSwitcher(catalog: catalog)
                    if let snapshot, snapshot.input.scope == scope, snapshot.input.home == home {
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
            .background(Theme.canvas)
            .screenHeader("Trailstamp")
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Place.self) { PlaceDetailView(place: $0, catalog: catalog) }
            .navigationDestination(for: GroupRoute.self) { GroupListView(catalog: catalog, kind: $0.kind) }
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
        summaryCard(snap.summary, countries: snap.countries, thisYear: snap.thisYear)
        if snap.inScopeIsEmpty {
            EmptyStateView(title: "No places here yet", message: "Switch to Worldwide to explore more places.")
        } else {
            if !snap.visited.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    sectionTitle("Visited places")
                    if scope == .global {
                        CountryGroupedVisited(places: snap.visited, visits: snap.visitedVisits, catalog: catalog)
                    } else {
                        PagedPlaceGrid(places: snap.visited, visits: snap.visitedVisits, catalog: catalog)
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

    private func summaryCard(_ summary: ProgressSummary, countries: Int, thisYear: Int) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            if dynamicTypeSize < .accessibility1 {
                HStack(spacing: 0) {
                    stat(summary.visited, "Places")
                    Divider().frame(height: 44)
                    stat(countries, "Countries")
                    Divider().frame(height: 44)
                    stat(thisYear, "This year")
                }
            } else {
                VStack(spacing: 10) {
                    stat(summary.visited, "Places")
                    stat(countries, "Countries")
                    stat(thisYear, "This year")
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

    private func stat(_ value: Int, _ title: String) -> some View {
        VStack(spacing: 3) {
            Text(value.formatted()).font(.title.bold()).monospacedDigit().foregroundStyle(Theme.accent)
            Text(title).font(.footnote).foregroundStyle(Theme.slate)
                .lineLimit(1).minimumScaleFactor(0.85)
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    private var proBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: "sparkles").foregroundStyle(Theme.accent)
            VStack(alignment: .leading, spacing: 2) {
                Text("Trailstamp Pro").font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink)
                Text("See what is coming").font(.caption).foregroundStyle(Theme.slate)
            }
            Spacer()
            Image(systemName: "chevron.right").foregroundStyle(Theme.slate).font(.footnote)
        }
        .padding(14)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16))
        .accessibilityElement(children: .combine)
        .accessibilityHint("Opens the Trailstamp Pro preview")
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
    let kind: PlaceKind
    @Environment(AppSettings.self) private var settings
    @AppStorage(AppSettings.scopeKey) private var scope: Scope = .home
    @Query private var entities: [VisitEntity]
    @State private var query = ""
    @State private var found: (request: PlaceQuery, places: [Place])?

    var body: some View {
        let home = settings.homeCountry(in: catalog)
        let visits = resolvedVisits(entities)
        let request = PlaceQuery(scope: scope, home: home, kind: kind, text: query.trimmingCharacters(in: .whitespacesAndNewlines),
                                featuredOnly: true)
        ScrollView {
            if let found {
                let stale = found.request != request
                VStack(spacing: 0) {
                    if stale { ProgressView().padding(.top, 8) }
                    if found.places.isEmpty && !stale {
                        EmptyStateView(title: "No places found", message: "Try another spelling.", systemImage: "magnifyingglass")
                    }
                    PagedPlaceGrid(places: found.places, visits: visits, catalog: catalog).padding()
                        .opacity(stale ? 0.5 : 1)
                }
            } else {
                LoadingRow()
            }
        }
        .background(Theme.canvas)
        .navigationTitle(catalog.label(for: kind, homeCountry: home, scope: scope))
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $query, prompt: "Search this group")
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

    private struct Group: Identifiable { let code: String; let places: [Place]; var id: String { code } }

    private var groups: [Group] {
        var order: [String] = [], byCode: [String: [Place]] = [:]
        for p in places {
            let code = p.countryCodes.first ?? "ZZ"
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
                    PagedPlaceGrid(places: group.places, visits: visits, catalog: catalog)
                }
            }
        }
    }
}

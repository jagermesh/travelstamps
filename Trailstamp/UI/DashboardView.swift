import SwiftUI
import SwiftData

/// Navigation value for the "See all" screen of one group.
struct GroupRoute: Hashable { let kind: PlaceKind }

struct DashboardView: View {
    let catalog: Catalog
    static let previewCount = 4
    static let suggestionCount = 6

    @Environment(AppSettings.self) private var settings
    @AppStorage(AppSettings.scopeKey) private var scope: Scope = .home
    @Query private var entities: [VisitEntity]
    /// Visited IDs captured when the screen appears or the scope changes, so the order does not
    /// jump around while the user marks places.
    @State private var orderSnapshot: Set<String> = []

    private struct GroupSection: Identifiable {
        let kind: PlaceKind
        let label: String
        let preview: [Place]
        let total: Int
        let progress: KindProgress?
        var id: PlaceKind { kind }
    }

    var body: some View {
        let home = settings.homeCountry(in: catalog)
        let visits = resolvedVisits(entities)
        let summary = Progress.summary(catalog: catalog, visits: Array(visits.values), scope: scope, homeCountry: home)
        let inScope = catalog.places(in: scope, homeCountry: home, kind: nil, query: "")
        let byKind = Dictionary(grouping: inScope, by: \.kind)
        let sections: [GroupSection] = PlaceKind.allCases.compactMap { kind in
            guard let places = byKind[kind], !places.isEmpty else { return nil }
            let ordered = places.filter { orderSnapshot.contains($0.id) } + places.filter { !orderSnapshot.contains($0.id) }
            return GroupSection(kind: kind, label: catalog.label(for: kind, homeCountry: home, scope: scope),
                                preview: Array(ordered.prefix(Self.previewCount)), total: places.count,
                                progress: summary.kinds.first { $0.kind == kind })
        }
        let suggestions = suggested(from: inScope, home: home)
        let countries = Set(visits.values.compactMap { catalog.place(id: $0.placeID)?.countryCodes.first }).count
        let year = Calendar.current.component(.year, from: Date())
        let thisYear = visits.values.filter { catalog.place(id: $0.placeID) != nil }.filter { $0.visitedAt.map { Calendar.current.component(.year, from: $0) == year } ?? false }.count
        let hasUnknown = visits.keys.contains { catalog.place(id: $0) == nil || catalog.place(id: $0)?.retired == true }
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 24) {
                    PersistenceWarning(mode: settings.persistence)
                    HeroCard(catalog: catalog, summary: summary, countries: countries, stampsThisYear: thisYear)
                    if sections.isEmpty {
                        EmptyStateView(title: "No places here yet", message: "Switch to Global to see every place.")
                    }
                    ForEach(sections) { section in
                        groupView(section, visits: visits)
                    }
                    if !suggestions.isEmpty { suggestedView(suggestions, visits: visits) }
                    if hasUnknown {
                        Text("Some visits are for places that are not in this version of the catalog. Find them in Settings under Other visits.")
                            .font(Theme.rounded(.footnote)).foregroundStyle(Theme.slate)
                    }
                    NavigationLink { ProPreviewView() } label: { proBanner }.buttonStyle(.plain)
                }
                .padding()
            }
            .background(Theme.canvas)
            .navigationTitle("Trailstamp")
            .navigationDestination(for: Place.self) { PlaceDetailView(place: $0, catalog: catalog) }
            .navigationDestination(for: GroupRoute.self) { GroupListView(catalog: catalog, kind: $0.kind) }
            .onAppear { snapshot() }
            .onChange(of: scope) { _, _ in snapshot() }
            .onChange(of: settings.storedHome) { _, _ in snapshot() }
        }
    }

    private func snapshot() { orderSnapshot = Set(resolvedVisits(entities).keys) }

    /// Six unvisited places, stable for a given day and scope.
    private func suggested(from inScope: [Place], home: String) -> [Place] {
        var candidates = inScope.filter { !orderSnapshot.contains($0.id) }
        guard !candidates.isEmpty else { return [] }
        let c = Calendar.current.dateComponents([.year, .month, .day], from: Date())
        var rng = SeededRandom("\(c.year ?? 0)-\(c.month ?? 0)-\(c.day ?? 0)|\(scope.rawValue)|\(home)")
        var picked: [Place] = []
        for _ in 0..<min(Self.suggestionCount, candidates.count) {
            let index = min(Int(rng.next() * Double(candidates.count)), candidates.count - 1)
            picked.append(candidates.remove(at: index))
        }
        return picked
    }

    private func groupView(_ section: GroupSection, visits: [String: Visit]) -> some View {
        let tint = Theme.color(for: section.kind)
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                GroupEmblem(kind: section.kind)
                VStack(alignment: .leading, spacing: 2) {
                    Text(section.label).font(Theme.rounded(.headline, weight: .bold)).foregroundStyle(Theme.ink).lineLimit(2)
                        .accessibilityAddTraits(.isHeader)
                    if let p = section.progress {
                        Text("\(p.visited) of \(p.total)").font(Theme.rounded(.caption)).foregroundStyle(Theme.slate)
                    }
                }
                Spacer()
                NavigationLink(value: GroupRoute(kind: section.kind)) {
                    HStack(spacing: 4) {
                        Text("See all").font(Theme.rounded(.subheadline, weight: .semibold))
                        Image(systemName: "chevron.right").font(.footnote)
                    }
                    .foregroundStyle(Theme.ink)
                    .padding(.horizontal, 12).padding(.vertical, 6)
                    .background(tint.opacity(0.18), in: Capsule())
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                }
                .accessibilityLabel("See all \(section.total) in \(section.label)")
            }
            if let p = section.progress {
                ProgressBar(value: Double(p.visited), total: Double(max(p.total, 1)), tint: tint)
            }
            PlaceGrid(places: section.preview, visits: visits, catalog: catalog)
        }
    }

    private func suggestedView(_ places: [Place], visits: [String: Visit]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Suggested next").font(Theme.rounded(.headline, weight: .bold)).foregroundStyle(Theme.ink)
                .accessibilityAddTraits(.isHeader)
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(alignment: .top, spacing: 12) {
                    ForEach(places) { place in
                        PlaceCard(place: place, catalog: catalog, visit: visits[place.id]).frame(width: 170)
                    }
                }
                .padding(.vertical, 6)
            }
        }
    }

    private var proBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: "sparkles")
            Text("Trailstamp Pro").font(Theme.rounded(.subheadline, weight: .bold))
            Text("See what is coming").font(Theme.rounded(.footnote))
            Spacer()
            Image(systemName: "chevron.right")
        }
        .foregroundStyle(Theme.onBright)
        .padding(12)
        .background(LinearGradient(colors: [Theme.sun, Theme.mint], startPoint: .leading, endPoint: .trailing),
                    in: RoundedRectangle(cornerRadius: 16, style: .continuous))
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
                Capsule().fill(tint.opacity(0.18))
                Capsule().fill(tint).frame(width: max(geo.size.height, geo.size.width * value / max(total, 1)))
            }
        }
        .frame(height: 10)
        .accessibilityHidden(true)
    }
}

/// Hero: gradient card with the progress ring, three stat chips and the shared scope switcher.
struct HeroCard: View {
    let catalog: Catalog
    let summary: ProgressSummary
    let countries: Int
    let stampsThisYear: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = 0.0
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var fraction: Double { summary.total == 0 ? 0 : Double(summary.visited) / Double(summary.total) }

    var body: some View {
        VStack(spacing: 18) {
            ScopeSwitcher(catalog: catalog, onGradient: true)
            ZStack {
                Circle().stroke(.white.opacity(0.25), lineWidth: 16)
                Circle().trim(from: 0, to: shown)
                    .stroke(.white, style: StrokeStyle(lineWidth: 16, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 0) {
                    Text("\(summary.visited)").font(.system(size: 54, weight: .heavy, design: .rounded))
                        .minimumScaleFactor(0.5).lineLimit(1)
                    Text("of \(summary.total) places").font(Theme.rounded(.footnote, weight: .semibold)).opacity(0.95)
                }
                .padding(28)
                .dynamicTypeSize(...DynamicTypeSize.xLarge)
            }
            .frame(width: 190, height: 190)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(summary.visited) of \(summary.total) places visited")
            let layout = dynamicTypeSize >= .accessibility1 ? AnyLayout(VStackLayout(spacing: 8)) : AnyLayout(HStackLayout(spacing: 8))
            layout {
                chip("\(summary.visited)", "Places")
                chip("\(countries)", "Countries")
                chip("\(stampsThisYear)", "Stamps this year")
            }
        }
        .foregroundStyle(.white)
        .padding(20)
        .frame(maxWidth: .infinity)
        .background {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(LinearGradient(colors: [Theme.heroStart, Theme.heroEnd], startPoint: .topLeading, endPoint: .bottomTrailing))
        }
        .onAppear { animate() }
        .onChange(of: fraction) { _, _ in animate() }
    }

    private func animate() {
        if reduceMotion { shown = fraction } else { withAnimation(.easeOut(duration: 1.0)) { shown = fraction } }
    }

    private func chip(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(Theme.rounded(.title3, weight: .bold))
            Text(label).font(Theme.rounded(.caption2, weight: .semibold)).lineLimit(2).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 8)
        .background(.white.opacity(0.2), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// Whole group as a grid, searchable with the same catalog filter.
struct GroupListView: View {
    let catalog: Catalog
    let kind: PlaceKind
    @Environment(AppSettings.self) private var settings
    @AppStorage(AppSettings.scopeKey) private var scope: Scope = .home
    @Query private var entities: [VisitEntity]
    @State private var query = ""

    var body: some View {
        let home = settings.homeCountry(in: catalog)
        let visits = resolvedVisits(entities)
        let places = catalog.places(in: scope, homeCountry: home, kind: kind, query: query)
        ScrollView {
            if places.isEmpty {
                EmptyStateView(title: "No places found", message: "Try another spelling.", systemImage: "magnifyingglass")
            }
            PlaceGrid(places: places, visits: visits, catalog: catalog).padding()
        }
        .background(Theme.canvas)
        .navigationTitle(catalog.label(for: kind, homeCountry: home, scope: scope))
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $query, prompt: "Search this group")
    }
}

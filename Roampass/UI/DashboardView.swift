import SwiftUI
import SwiftData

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
    /// Category filter over the visits (union); only groups with a visited place in the scope are offered.
    @State private var selectedGroups: Set<PlaceGroup> = []

    var body: some View {
        let home = settings.homeCountry(in: catalog)
        let visits = resolvedVisits(entities, catalog: catalog)
        let target = settings.scopeTarget(in: catalog)
        let scope = target.scope
        let input = DashboardSnapshot.Input(scope: scope, home: target.home, keys: Set(visits.values.map(\.key)),
                                            interests: settings.interests, hiddenBase: settings.hiddenBase)

        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 14, pinnedViews: .sectionHeaders) {
                    PersistenceWarning(mode: settings.persistence)
                    if !visits.isEmpty { searchRow }
                    ScopeSwitcher(catalog: catalog)
                    if let snapshot, snapshot.input.scope == scope, snapshot.input.home == target.home {
                        // Same scope: when only the visits changed the old content stays, dimmed, until the new one is ready.
                        let stale = snapshot.input != input
                        content(snapshot, hasVisitsElsewhere: !visits.isEmpty, stale: stale)
                    } else {
                        LoadingRow()
                    }
                }
                .padding(.horizontal, ScreenTitle.horizontalPadding).padding(.top, ScreenTitle.contentTop).padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Theme.canvas)
            .screenHeader("Visited places", trailing: AnyView(
                CircleIconButton(systemImage: compact ? "rectangle.grid.1x2" : "list.bullet", label: compact ? "Large cards" : "Compact list") {
                    compact.toggle()
                }))
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Place.self) { PlaceDetailView(place: $0, catalog: catalog) }
        }
        .onChange(of: snapshot?.groupsPresent) { _, present in
            // Groups that stop qualifying (another scope, a removed visit) drop out of the selection.
            if let present, !selectedGroups.isSubset(of: present) { selectedGroups.formIntersection(present) }
        }
        // Live filter of the visited list: 150 ms debounce, matching done off the main thread.
        .task(id: "\(visitedQuery)|\(snapshot?.places ?? 0)|\(snapshot?.months.first?.places.first?.id ?? "")") {
            let query = visitedQuery.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !query.isEmpty, let months = snapshot?.months else { visitedMatches = nil; return }
            try? await Task.sleep(for: .milliseconds(150))
            if Task.isCancelled { return }
            let catalog = catalog
            let ids = await Task.detached(priority: .userInitiated) { () -> Set<String> in
                let needle = Catalog.fold(query)
                var out = Set<String>()
                for p in months.flatMap(\.places) {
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

    /// The timeline: three numbers, search with the view toggle, then the visits under sticky month headers.
    @ViewBuilder
    private func content(_ snap: DashboardSnapshot, hasVisitsElsewhere: Bool, stale: Bool) -> some View {
        if snap.places == 0 {
            EmptyStateView(title: hasVisitsElsewhere ? "Nothing visited here yet" : "Nothing marked yet",
                           message: "Places you mark as visited appear here, newest first.",
                           systemImage: "safari", actionTitle: "Find places", action: openExplore)
        } else {
            summaryStrip(snap)
            if snap.groupsPresent.count >= 2 {
                CategoryChipRow(groups: snap.groupsPresent, selection: $selectedGroups)
            }
            let query = visitedQuery.trimmingCharacters(in: .whitespacesAndNewlines)
            let all = Set(Interest.allCases)
            let wanted = selectedGroups
            let sections: [JourneyMonth] = (query.isEmpty && wanted.isEmpty) ? snap.months : snap.months.compactMap { m in
                let kept = m.places.filter { p in
                    (query.isEmpty || (visitedMatches?.contains(p.id) ?? false))
                        && (wanted.isEmpty || !wanted.isDisjoint(with: p.groups(enabled: all, hiddenBase: [])))
                }
                return kept.isEmpty ? nil : JourneyMonth(id: m.id, title: m.title, places: kept)
            }
            if sections.isEmpty && (!wanted.isEmpty || (!query.isEmpty && visitedMatches != nil)) {
                Text("No visits match").font(.subheadline).foregroundStyle(Theme.slate)
                    .frame(maxWidth: .infinity).padding(.vertical, 24)
            } else {
                ForEach(sections) { month in
                    Section {
                        ForEach(month.places) { place in
                            Group {
                                if compact { CompactPlaceRow(place: place, visit: snap.visitedVisits[place.id], catalog: catalog) }
                                else { ListedPlaceCard(place: place, visits: snap.visitedVisits, catalog: catalog) }
                            }
                            .opacity(stale ? 0.5 : 1)
                        }
                    } header: {
                        Text(month.title).font(.footnote.weight(.semibold)).textCase(.uppercase).tracking(0.6)
                            .foregroundStyle(Theme.slate)
                            .frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 8)
                            .background(Theme.canvas)
                            .accessibilityAddTraits(.isHeader)
                    }
                }
            }
        }
    }

    /// The search field, at the very top under the header.
    private var searchRow: some View {
        PlaceSearchField(text: $visitedQuery, prompt: searchPrompt)
    }

    private var searchPrompt: String {
        selectedGroups.count == 1 ? "Search \(selectedGroups.first!.title.lowercased())"
            : selectedGroups.count > 1 ? "Search selected categories" : "Search visited places"
    }

    /// The three numbers in one card with the single "N of M places explored" bar, as before.
    private func summaryStrip(_ snap: DashboardSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            if dynamicTypeSize < .accessibility1 {
                HStack(spacing: 0) {
                    stat(snap.places, "Places", accessibility: "\(snap.places.formatted()) \(snap.places == 1 ? "place" : "places") visited")
                    Divider().frame(height: 44)
                    stat(snap.countries, "Countries", accessibility: "\(snap.countries.formatted()) \(snap.countries == 1 ? "country" : "countries") visited")
                    Divider().frame(height: 44)
                    stat(snap.continents, "Continents", accessibility: "\(snap.continents.formatted()) \(snap.continents == 1 ? "continent" : "continents") visited")
                }
            } else {
                VStack(spacing: 10) {
                    stat(snap.places, "Places", accessibility: "\(snap.places.formatted()) \(snap.places == 1 ? "place" : "places") visited")
                    stat(snap.countries, "Countries", accessibility: "\(snap.countries.formatted()) \(snap.countries == 1 ? "country" : "countries") visited")
                    stat(snap.continents, "Continents", accessibility: "\(snap.continents.formatted()) \(snap.continents == 1 ? "continent" : "continents") visited")
                }
            }
            ProgressBar(value: Double(snap.summary.visited), total: Double(snap.summary.total), tint: Theme.accent)
            Text("\(snap.summary.visited) of \(snap.summary.total) places explored")
                .font(.caption).foregroundStyle(Theme.slate)
            if snap.summary.extraVisited > 0 {
                Text("+\(snap.summary.extraVisited) more \(snap.summary.extraVisited == 1 ? "place" : "places") outside the main list")
                    .font(.caption2).foregroundStyle(Theme.slate)
            }
        }
        .padding(16)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 18))
    }

    private func stat(_ value: Int, _ title: String, accessibility: String) -> some View {
        VStack(spacing: 3) {
            Text(value.formatted()).font(.title.bold()).monospacedDigit().foregroundStyle(Theme.accent)
            Text(title).font(.footnote).foregroundStyle(Theme.slate)
                .lineLimit(1).minimumScaleFactor(0.85)
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibility)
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

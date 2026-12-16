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
    /// Page of the summary card; always starts at the first and is never remembered.
    @State private var pageID: Int? = 0
    @AppStorage("progress.segment.v2") private var awardsSegment = "Awards"
    @Environment(AppRouter.self) private var router
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .body) private var pagerScale: CGFloat = 1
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
                LazyVStack(alignment: .leading, spacing: ScreenMetrics.sectionSpacing, pinnedViews: .sectionHeaders) {
                    PersistenceWarning(mode: settings.persistence)
                    // With a search row the scope is a round button to its right; without visits it keeps the wide row.
                    if !visits.isEmpty {
                        HStack(spacing: 10) {
                            searchRow
                            ScopeSwitcher(catalog: catalog, compact: true)
                        }
                    } else {
                        ScopeSwitcher(catalog: catalog)
                    }
                    if let snapshot, snapshot.input.scope == scope, snapshot.input.home == target.home {
                        // Same scope: when only the visits changed the old content stays, dimmed, until the new one is ready.
                        let stale = snapshot.input != input
                        content(snapshot, hasVisitsElsewhere: !visits.isEmpty, stale: stale)
                    } else {
                        LoadingRow()
                    }
                }
                .screenContentPadding()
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

    /// The summary card: a small pager (Summary, Top interests, Latest awards), always starting on the first page, remembering nothing.
    /// A tap opens Awards & Progress; a horizontal swipe (or, for VoiceOver, an adjustable swipe) changes the page.
    private func summaryStrip(_ snap: DashboardSnapshot) -> some View {
        let pageTitles = ["Achievements", "Top interests", "Latest awards"]
        let tops = topInterests(snap)
        return VStack(spacing: 8) {
            // Native paging: the pages follow the finger and snap; a tap anywhere opens Awards & Progress.
            ScrollView(.horizontal) {
                HStack(spacing: 0) {
                    summaryPageContent(snap).id(0).containerRelativeFrame(.horizontal)
                    interestsPage(tops).id(1).containerRelativeFrame(.horizontal)
                    awardsPage(snap.latestAwards).id(2).containerRelativeFrame(.horizontal)
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.paging)
            .scrollPosition(id: $pageID)
            .scrollIndicators(.hidden)
            .frame(height: pagerHeight)
            HStack(spacing: 7) {
                ForEach(0..<3, id: \.self) { i in
                    Circle().fill(i == summaryPage ? Theme.accent : Theme.line).frame(width: 7, height: 7)
                }
            }
            .accessibilityHidden(true)
        }
        .padding(16)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: ScreenMetrics.cardRadius))
        .contentShape(RoundedRectangle(cornerRadius: ScreenMetrics.cardRadius))
        .onTapGesture { openAwards() }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(pageTitles[summaryPage])
        .accessibilityValue(spokenPage(snap, tops))
        .accessibilityHint("Opens Awards and Progress. Swipe up or down to change the view.")
        .accessibilityAddTraits(.isButton)
        .accessibilityAdjustableAction { direction in changePage(direction == .increment ? 1 : -1) }
    }

    /// Every visited place counts: visited places outside the featured list join both the visited and the total figure, so the bar
    /// never passes 100%.
    private func explored(_ snap: DashboardSnapshot) -> (visited: Int, total: Int) {
        (snap.summary.visited + snap.summary.extraVisited, snap.summary.total + snap.summary.extraVisited)
    }

    private var summaryPage: Int { pageID ?? 0 }

    /// The tallest page at the default text size: the awards page (title 16 + 10 + medal 56 + 4 + two title lines 28 + 4 + date 12 = 130 pt);
    /// the other two pages measure about 124 pt. Scales with Dynamic Type (up to 1.6x), a fixed 330 pt for the accessibility sizes.
    private var pagerHeight: CGFloat { dynamicTypeSize >= .accessibility1 ? 330 : 132 * min(1.6, max(1, pagerScale)) }

    private func changePage(_ delta: Int) {
        let next = min(2, max(0, summaryPage + delta))
        guard next != summaryPage else { return }
        withAnimation(reduceMotion ? nil : .spring(duration: 0.35)) { pageID = next }
    }

    private func openAwards() {
        awardsSegment = "Awards"
        router.tab = .awards
    }

    private func topInterests(_ snap: DashboardSnapshot) -> [GroupProgress] {
        Array(snap.summary.groups.filter { $0.group.interest != nil && $0.visited > 0 }
            .sorted { $0.visited != $1.visited ? $0.visited > $1.visited : $0.group.title < $1.group.title }.prefix(3))
    }

    private func spokenPage(_ snap: DashboardSnapshot, _ tops: [GroupProgress]) -> String {
        switch summaryPage {
        case 0:
            return "\(snap.places) \(snap.places == 1 ? "place" : "places"), \(snap.countries) \(snap.countries == 1 ? "country" : "countries"), \(snap.continents) \(snap.continents == 1 ? "continent" : "continents"). \(explored(snap).visited) of \(explored(snap).total) places explored."
        case 1:
            return tops.isEmpty ? "Visit a place to see your interests here"
                : tops.map { "\($0.group.title), \($0.visited) of \($0.total) \($0.total == 1 ? "place" : "places") visited" }.joined(separator: ". ")
        default:
            return snap.latestAwards.isEmpty ? "No awards yet"
                : snap.latestAwards.map { "\($0.title), \(Self.awardDate($0))" }.joined(separator: ". ")
        }
    }

    private static func awardDate(_ a: Award) -> String {
        a.earnedAt.map { $0.formatted(date: .abbreviated, time: .omitted) } ?? ""
    }

    private func interestsPage(_ tops: [GroupProgress]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Top interests").font(.footnote.weight(.semibold)).foregroundStyle(Theme.slate)
            if tops.isEmpty {
                Text("Visit a place to see your interests here").font(.subheadline).foregroundStyle(Theme.slate)
                    .multilineTextAlignment(.center).frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                HStack(alignment: .top, spacing: 8) {
                    ForEach(tops, id: \.group) { p in
                        let tint = Theme.color(for: p.group)
                        let fraction = p.total > 0 ? min(1, max(p.visited > 0 ? 0.04 : 0, Double(p.visited) / Double(p.total))) : 0
                        VStack(spacing: 4) {
                            ZStack {
                                Circle().fill(tint.opacity(0.14))
                                Circle().strokeBorder(tint.opacity(0.22), lineWidth: 3)
                                Circle().inset(by: 1.5).trim(from: 0, to: fraction).stroke(tint, style: StrokeStyle(lineWidth: 3))
                                    .rotationEffect(.degrees(-90))
                                SymbolIcon(p.group.symbol).font(.system(size: 22, weight: .semibold)).foregroundStyle(tint)
                            }
                            .frame(width: 60, height: 60)
                            Text(p.group.title).font(.caption.weight(.semibold)).foregroundStyle(Theme.ink)
                                .lineLimit(1).minimumScaleFactor(0.7)
                            Text("\(p.visited.formatted()) of \(p.total.formatted())").font(.caption2).foregroundStyle(Theme.slate)
                                .monospacedDigit().lineLimit(1).minimumScaleFactor(0.8)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func awardsPage(_ awards: [Award]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Latest awards").font(.footnote.weight(.semibold)).foregroundStyle(Theme.slate)
            if awards.isEmpty {
                Text("No awards yet").font(.subheadline).foregroundStyle(Theme.slate)
                    .multilineTextAlignment(.center).frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                HStack(alignment: .top, spacing: 6) {
                    ForEach(awards) { a in
                        VStack(spacing: 4) {
                            MedalArt(award: a, size: 56)
                            Text(a.title).font(.caption2.weight(.semibold)).foregroundStyle(Theme.ink)
                                .multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.8)
                            Text(Self.awardDate(a)).font(.system(size: 10)).foregroundStyle(Theme.slate).lineLimit(1).minimumScaleFactor(0.8)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    /// The three numbers with the single "N of M places explored" bar (page one of the summary card).
    private func summaryPageContent(_ snap: DashboardSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Achievements").font(.footnote.weight(.semibold)).foregroundStyle(Theme.slate)
            if dynamicTypeSize < .accessibility1 {
                HStack(spacing: 0) {
                    stat(snap.places, "Places", accessibility: "")
                    Divider().frame(height: 44)
                    stat(snap.countries, "Countries", accessibility: "")
                    Divider().frame(height: 44)
                    stat(snap.continents, "Continents", accessibility: "")
                }
            } else {
                VStack(spacing: 10) {
                    stat(snap.places, "Places", accessibility: "")
                    stat(snap.countries, "Countries", accessibility: "")
                    stat(snap.continents, "Continents", accessibility: "")
                }
            }
            ProgressBar(value: Double(explored(snap).visited), total: Double(explored(snap).total), tint: Theme.accent)
            Text("\(explored(snap).visited) of \(explored(snap).total) places explored")
                .font(.caption).foregroundStyle(Theme.slate)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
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

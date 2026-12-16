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
    /// The traveler rank of every visit worldwide (derived, never stored); nil until the first computation.
    @State private var rank: TravelerRank?
    @State private var showingRankLevels = false
    @ScaledMetric(relativeTo: .caption2) private var dotsLineHeight: CGFloat = 16
    @ScaledMetric(relativeTo: .title3) private var emblemSize: CGFloat = 92
    /// Page of the summary card; always starts at the first and is never remembered.
    @State private var pageID: Int? = 0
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
            .scrollDismissesKeyboard(.immediately)
            .background(Theme.canvas)
            .screenHeader("Visited places", trailing: AnyView(
                CircleIconButton(systemImage: compact ? "rectangle.grid.1x2" : "list.bullet", label: compact ? "Large cards" : "Compact list") {
                    compact.toggle()
                }))
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Place.self) { PlaceDetailView(place: $0, catalog: catalog) }
        }
        .sheet(isPresented: $showingRankLevels) { if let rank { RankLevelsSheet(rank: rank) } }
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
            let rankHome = home
            let result = await Task.detached(priority: .userInitiated) {
                (DashboardSnapshot.compute(input, visits: list, catalog: catalog),
                 TravelerRank.compute(visits: list, catalog: catalog, homeCountry: rankHome))
            }.value
            if !Task.isCancelled { snapshot = result.0; rank = result.1 }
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
                Text("No visited places match").font(.subheadline).foregroundStyle(Theme.slate)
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

    /// The summary card: a small pager (Rank, Summary, Top interests, Latest badges), always starting on the first page, remembering nothing.
    /// A tap opens Progress; a horizontal swipe (or, for VoiceOver, an adjustable swipe) changes the page.
    private func summaryStrip(_ snap: DashboardSnapshot) -> some View {
        let pageTitles = ["Rank", "Summary", "Top interests", "Latest badges"]
        let tops = topInterests(snap)
        return VStack(spacing: 6) {
            // Native paging: the pages follow the finger and snap; a tap anywhere opens Awards & Progress.
            ScrollView(.horizontal) {
                HStack(spacing: 0) {
                    rankPage.id(0).containerRelativeFrame(.horizontal)
                    summaryPageContent(snap).id(1).containerRelativeFrame(.horizontal)
                    interestsPage(tops).id(2).containerRelativeFrame(.horizontal)
                    awardsPage(snap.latestAwards).id(3).containerRelativeFrame(.horizontal)
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.paging)
            .scrollPosition(id: $pageID)
            .scrollIndicators(.hidden)
            .frame(height: pagerHeight)
            // The page dots, tight under the content; the captions of the two list pages sit at the right end of this line.
            ZStack {
                HStack(spacing: 7) {
                    ForEach(0..<4, id: \.self) { i in
                        Circle().fill(i == summaryPage ? Theme.accent : Theme.line).frame(width: 7, height: 7)
                    }
                }
                if summaryPage >= 2 {
                    Text(pageTitles[summaryPage]).font(.caption2).foregroundStyle(Theme.slate).lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
            }
            // One fixed height on every page (the caption only appears on two of them), so the card never changes height.
            .frame(height: dotsLineHeight)
            .accessibilityHidden(true)
        }
        .padding(.horizontal, 16).padding(.top, 14).padding(.bottom, 10)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: ScreenMetrics.cardRadius))
        .contentShape(RoundedRectangle(cornerRadius: ScreenMetrics.cardRadius))
        .onTapGesture { if summaryPage == 0, rank != nil { showingRankLevels = true } else { openAwards() } }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(pageTitles[summaryPage]), page \(summaryPage + 1) of \(pageTitles.count)")
        .accessibilityValue(spokenPage(snap, tops))
        .accessibilityHint(summaryPage == 0 ? "Shows the levels. Swipe up or down to change the view." : "Opens Progress. Swipe up or down to change the view.")
        .accessibilityAddTraits(.isButton)
        .accessibilityAdjustableAction { direction in changePage(direction == .increment ? 1 : -1) }
        .accessibilityAction(named: "Show levels") { if rank != nil { showingRankLevels = true } }
    }

    /// Every visited place counts: visited places outside the featured list join both the visited and the total figure, so the bar
    /// never passes 100%.
    private func explored(_ snap: DashboardSnapshot) -> (visited: Int, total: Int) {
        (snap.summary.visited + snap.summary.extraVisited, snap.summary.total + snap.summary.extraVisited)
    }

    private var summaryPage: Int { pageID ?? 0 }

    /// The tallest page at the default text size: Top interests (ring 60 + title 16 + count 13 + gaps 8 = about 97 pt) and Latest badges (about 100 pt) are the tallest, none is shrunk; the
    /// other pages measure 76 to 84 pt and sit centred in the same height. One value for every page, so the card never changes height. Scales with Dynamic Type (up to 1.6x), a fixed 330 pt for the accessibility sizes.
    private var pagerHeight: CGFloat { dynamicTypeSize >= .accessibility1 ? 330 : 108 * min(1.6, max(1, pagerScale)) }

    private func changePage(_ delta: Int) {
        let next = min(3, max(0, summaryPage + delta))
        guard next != summaryPage else { return }
        withAnimation(reduceMotion ? nil : .spring(duration: 0.35)) { pageID = next }
    }

    private func openAwards() {
        router.showsAwardsSegment = true
        router.tab = .awards
    }

    private func topInterests(_ snap: DashboardSnapshot) -> [GroupProgress] {
        Array(snap.summary.groups.filter { $0.group.interest != nil && $0.visited > 0 }
            .sorted { $0.visited != $1.visited ? $0.visited > $1.visited : $0.group.title < $1.group.title }.prefix(3))
    }

    private var rankSpoken: String {
        guard let rank else { return "Rank not ready yet" }
        let next = rank.nextLevel.flatMap { n in rank.pointsToNext.map { ", \($0) to \(n.name)" } } ?? ""
        return "\(rank.level.name), \(rank.points) points\(next)"
    }

    private func spokenPage(_ snap: DashboardSnapshot, _ tops: [GroupProgress]) -> String {
        switch summaryPage {
        case 0:
            return rankSpoken
        case 1:
            return "\(snap.places) \(snap.places == 1 ? "place" : "places"), \(snap.countries) \(snap.countries == 1 ? "country" : "countries"), \(snap.continents) \(snap.continents == 1 ? "continent" : "continents"). \(explored(snap).visited) of \(explored(snap).total) places explored."
        case 2:
            return tops.isEmpty ? "Visit a place to see your interests here"
                : tops.map { "\($0.group.title), \($0.visited) of \($0.total) \($0.total == 1 ? "place" : "places") visited" }.joined(separator: ". ")
        default:
            return snap.latestAwards.isEmpty ? "No badges yet"
                : snap.latestAwards.map { "\($0.title), \(Self.awardDate($0))" }.joined(separator: ". ")
        }
    }

    private static func awardDate(_ a: Award) -> String {
        a.earnedAt.map { $0.formatted(date: .abbreviated, time: .omitted) } ?? ""
    }

    private func interestsPage(_ tops: [GroupProgress]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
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
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
    }

    private func awardsPage(_ awards: [Award]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            if awards.isEmpty {
                Text("No badges yet").font(.subheadline).foregroundStyle(Theme.slate)
                    .multilineTextAlignment(.center).frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                HStack(alignment: .top, spacing: 6) {
                    ForEach(awards) { a in
                        VStack(spacing: 4) {
                            MedalArt(award: a, size: 52)
                            Text(a.title).font(.caption2.weight(.semibold)).foregroundStyle(Theme.ink)
                                .multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.8)
                            Text(Self.awardDate(a)).font(.system(size: 10)).foregroundStyle(Theme.slate).lineLimit(1).minimumScaleFactor(0.8)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
    }

    /// The three numbers with the single "N of M places explored" bar (page one of the summary card).
    private func summaryPageContent(_ snap: DashboardSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Spacer(minLength: 0)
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
            Spacer(minLength: 8)
            ProgressBar(value: Double(explored(snap).visited), total: Double(explored(snap).total), tint: Theme.accent)
            Text("\(explored(snap).visited) of \(explored(snap).total) places explored")
                .font(.footnote).foregroundStyle(Theme.slate).padding(.top, 6)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
    }

    /// The first page of the summary card: the traveler rank (emblem, "Level · N points", "N to Next"; no bar). A tap opens the levels.
    private var rankPage: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let rank {
                HStack(spacing: 18) {
                    RankEmblem(level: rank.level.index, size: emblemSize)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("\(rank.level.name) \u{00B7} \(rank.points.formatted()) points")
                            .font(.title3.weight(.bold)).foregroundStyle(Theme.ink)
                        if let next = rank.nextLevel, let left = rank.pointsToNext {
                            Text("\(left.formatted()) to \(next.name)").font(.body).foregroundStyle(Theme.slate)
                        }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
                .frame(maxHeight: .infinity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .onTapGesture { if rank != nil { showingRankLevels = true } }
    }

    private func stat(_ value: Int, _ title: String, accessibility: String) -> some View {
        VStack(spacing: 3) {
            Text(value.formatted()).font(.largeTitle.bold()).monospacedDigit().foregroundStyle(Theme.accent)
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

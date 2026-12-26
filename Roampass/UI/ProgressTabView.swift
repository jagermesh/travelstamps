import SwiftUI
import SwiftData

/// The Progress tab (screen title "Progress"): segments Badges (the badges and collections; the default), Places (scope switcher and category rings), Stamps (the visa stamps of every
/// visited place) and Activity (the journal).
struct ProgressTabView: View {
    /// The one sheet for every badge detail on this screen (see `BadgeDetailPresenter`).
    @State private var badgeDetails = BadgeDetailPresenter()
    let catalog: Catalog
    let openExplore: () -> Void
    @Environment(AppSettings.self) private var settings
    @Environment(TipLedger.self) private var tipLedger
    @Environment(CompletionLedger.self) private var completionLedger
    @Environment(AppRouter.self) private var router
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Query private var entities: [VisitEntity]
    @State private var snapshot: AwardsSnapshot?
    @State private var stamps: [StampSection]?
    @State private var shareModels: ShareCardModels?
    /// A badge offered first in the share window (opened from a badge sheet).
    @State private var shareBadgeRequest: BadgeShareRequest?
    private enum Segment: String, CaseIterable { case awards = "Badges", progress = "Places", stamps = "Stamps", activity = "Activity" }
    @State private var segment: Segment = .awards

    private struct StampKey: Hashable { let keys: Set<VisitKey>; let home: String }

    var body: some View {
        let home = settings.homeCountry(in: catalog)
        let visits = resolvedVisits(entities, catalog: catalog)
        let target = settings.scopeTarget(in: catalog)
        let input = AwardsSnapshot.Input(scope: target.scope, home: home, progressHome: target.home, keys: Set(visits.values.map(\.key)), citiesLayer: settings.enabledCategories.contains(.regionalCities), tips: tipLedger.tips, remembered: completionLedger.items)
        let onPaper = segment == .stamps
        NavigationStack {
            ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: ScreenMetrics.sectionSpacing) {
                    PersistenceWarning(mode: settings.persistence)
                    if dynamicTypeSize >= .accessibility1 { picker.pickerStyle(.menu) } else { picker.pickerStyle(.segmented) }
                    switch segment {
                    case .awards:
                        if let snapshot { AwardsContent(snapshot: snapshot, catalog: catalog, proxy: proxy) } else { LoadingRow() }
                    case .progress:
                        ScopeSwitcher(catalog: catalog)
                        if let snapshot {
                            progressContent(snapshot, hasVisits: !visits.isEmpty)
                            ProgressCollectionsContent(snapshot: snapshot, catalog: catalog, proxy: proxy)
                        } else { LoadingRow() }
                    case .stamps:
                        stampsContent(visits: visits, home: home)
                    case .activity:
                        if let snapshot { journalContent(snapshot) } else { LoadingRow() }
                    }
                }
                .opacity(segment != .stamps && snapshot.map({ $0.input != input }) == true ? 0.6 : 1)
                .screenContentPadding()
            }
            // Each segment starts at the top.
            .id(segment)
            // Stamps: the passport paper fills the whole screen (under the status bar, the header and the tab bar).
            .background { if onPaper { PassportPaper(tone: .cream).ignoresSafeArea() } else { Theme.canvas.ignoresSafeArea() } }
            .screenHeader("Progress", trailing: AnyView(shareButton(snapshot: snapshot, visits: visits, home: home)), plain: onPaper)
            // On the paper the whole screen (title, picker, text) uses the light palette; the other segments follow the theme.
            .environment(\.colorScheme, onPaper ? .light : colorScheme)
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Place.self) { PlaceDetailView(place: $0, catalog: catalog) }
            .onChange(of: router.showsAwardsSegment, initial: true) { _, wanted in
                if wanted { segment = .awards; router.showsAwardsSegment = false }
            }
            // A tapped "Badge earned" notice opens the Awards segment of this tab, where the badges live.
            .onChange(of: router.focusedAward?.id, initial: true) { _, _ in
                if let award = router.focusedAward { segment = (award.series == .collection || award.series == .interest) ? .progress : .awards }
            }
            }
        }
        .badgeDetailHost(badgeDetails)
        .environment(\.shareBadge) { request in
            // The badge sheet closes first; the share window (the one of the share button, with the badge card first) opens after it left.
            guard let snapshot else { return }
            let models = ShareCardModels(snapshot: snapshot, visits: visits, catalog: catalog, home: home)
            badgeDetails.current = nil
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(600))
                shareBadgeRequest = request
                shareModels = models
            }
        }
        .sheet(item: Binding(get: { shareModels.map { ShareSheetItem(models: $0) } }, set: { if $0 == nil { shareModels = nil; shareBadgeRequest = nil } })) {
            ShareScreen(models: $0.models, badge: shareBadgeRequest).appearanceChoice()
        }
        .task(id: input) {
            let catalog = catalog
            let list = Array(visits.values)
            let result = await Task.detached(priority: .userInitiated) {
                AwardsSnapshot.compute(input, visits: list, catalog: catalog)
            }.value
            if !Task.isCancelled { snapshot = result }
        }
        // The stamp sections are rebuilt off the main thread when the visits (or a visit date) change.
        .task(id: StampKey(keys: input.keys, home: home)) {
            let catalog = catalog
            let list = Array(visits.values)
            let result = await Task.detached(priority: .userInitiated) {
                StampSection.build(visits: list, catalog: catalog, home: home)
            }.value
            if !Task.isCancelled { stamps = result }
        }
    }

    /// Opens the share carousel; disabled while there is no card to share (no visits yet).
    private func shareButton(snapshot: AwardsSnapshot?, visits: [String: Visit], home: String) -> some View {
        let models = snapshot.map { ShareCardModels(snapshot: $0, visits: visits, catalog: catalog, home: home) }
        let enabled = models.map { !$0.kinds.isEmpty } ?? false
        return Button { shareModels = models } label: {
            Image(systemName: "square.and.arrow.up").font(.system(size: 18, weight: .semibold))
                .foregroundStyle(enabled ? Theme.ink : Theme.slate.opacity(0.5)).frame(width: 44, height: 44)
        }
        .disabled(!enabled)
        .accessibilityLabel("Share")
        .accessibilityHint(enabled ? "Shares a card with your travels" : "Visit a place to share a card")
    }

    private var picker: some View {
        Picker("Progress section", selection: $segment) {
            ForEach(Segment.allCases, id: \.self) { Text($0.rawValue).tag($0) }
        }
    }

    // MARK: Progress

    @ViewBuilder
    private func progressContent(_ snap: AwardsSnapshot, hasVisits: Bool) -> some View {
        // Rings only for groups with a visited place in the scope (and more than one place there).
        let rings = snap.groups.filter { $0.isListed && $0.visited >= 1 }
        if rings.isEmpty {
            TabEmptyState(title: hasVisits && snap.input.scope != .global ? "Nothing visited here yet" : "No progress yet",
                          text: "Mark places as visited and your categories fill up here.", symbol: "chart.pie")
        } else {
            RingGrid(columns: dynamicTypeSize >= .accessibility1 ? 2 : 3, spacing: 14) {
                ForEach(rings, id: \.group) { progress in
                    Button { router.openInExplore(progress.group, scope: snap.input.scope, home: snap.input.progressHome) } label: {
                        RingCell(progress: progress)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(progress.group.title), \(progress.visited) of \(progress.total) visited")
                    .accessibilityHint("Opens in Explore")
                }
            }
            .padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: ScreenMetrics.cardRadius))
        }
    }

    // MARK: Activity

    @ViewBuilder
    private func journalContent(_ snap: AwardsSnapshot) -> some View {
        if snap.months.isEmpty {
            TabEmptyState(title: "No activity yet", text: "Visits, new countries and badges show up here, newest first.",
                          symbol: "clock.arrow.circlepath")
        } else {
            LazyVStack(alignment: .leading, spacing: 0) {
                ForEach(snap.months) { month in
                    Text(month.title).font(.footnote.weight(.semibold)).textCase(.uppercase).tracking(0.6)
                        .foregroundStyle(Theme.slate).padding(.top, 12).padding(.bottom, 4)
                        .accessibilityAddTraits(.isHeader)
                    ForEach(month.events) { JournalRow(event: $0, catalog: catalog) }
                }
            }
            .padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: ScreenMetrics.cardRadius))
        }
    }

    // MARK: Stamps

    @ViewBuilder
    private func stampsContent(visits: [String: Visit], home: String) -> some View {
        // The stamps always sit on the light (cream) paper, in both appearances.
        let tone: PassportPaperTone = .cream
        if let stamps {
            if stamps.isEmpty {
                TabEmptyState(title: "No stamps yet", text: "Places you mark as visited get a stamp here.", symbol: "seal",
                              actionTitle: "Find places", action: openExplore)
            } else {
                let side = sizeClass == .regular && dynamicTypeSize < .accessibility1 ? VisaStamp.largeSize : VisaStamp.standardSize
                LazyVStack(alignment: .leading, spacing: ScreenMetrics.sectionSpacing) {
                    ForEach(stamps) { section in
                        Text("\(Flag.emoji(section.code)) \(section.name)")
                            .font(.title3.weight(.bold)).foregroundStyle(tone.ink.opacity(0.8))
                            .padding(.top, 10)
                            .accessibilityAddTraits(.isHeader)
                            .accessibilityLabel(section.name)
                        // A loose, overlapping scatter instead of a grid, after the welcome tour's "Collect stamps" page: the cells stay in a
                        // lazy grid, but each stamp is pulled toward the middle (neighbours overlap about 12% of the diameter sideways),
                        // nudged, scaled and rotated from a stable hash of its place id (nothing stored), rows overlap vertically, the right
                        // column hangs lower and the newest stamp of a country lies on top. Grid order (newest first) is the VoiceOver order.
                        let columns = dynamicTypeSize >= .accessibility1 ? 1 : 2
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: columns), spacing: -StampScatter.rowOverlap) {
                            ForEach(Array(section.places.enumerated()), id: \.element.id) { index, place in
                                if let visit = visits[place.id] {
                                    let jitter = StampScatter.jitter(placeID: place.id, index: index, columns: columns)
                                    stamp(place, visit: visit, code: section.code, name: section.name, side: side)
                                        .scaleEffect(jitter.scale)
                                        .visualEffect { content, proxy in
                                            content.offset(x: jitter.dx + StampScatter.pull(cellWidth: proxy.size.width, side: side, index: index, columns: columns),
                                                           y: jitter.dy)
                                        }
                                        .zIndex(Double(section.places.count - index))
                                }
                            }
                        }
                        .padding(.horizontal, 6).padding(.bottom, StampScatter.drop + 16)
                    }
                }
            }
        } else {
            LoadingRow()
        }
    }

    private func stamp(_ place: Place, visit: Visit, code: String, name: String, side: CGFloat) -> some View {
        // A shared place (e.g. Niagara Falls) lists regions of several countries; they do not map to this section's country.
        let region = place.countryCodes.count == 1 ? place.allRegions.first : nil
        return NavigationLink(value: place) {
            VisaStamp(placeName: place.name, region: region, country: name, date: visit.visitedAt,
                      symbol: .forPlace(place), ink: .forCountry(code),
                      rotation: VisaStamp.rotation(for: place.id, seed: visit.stampSeed), size: side)
                .frame(maxWidth: .infinity)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(visit.visitedAt.map { "\(place.name), visited on \($0.formatted(date: .long, time: .omitted))" }
                            ?? "\(place.name), visited, date unknown")
        .accessibilityAddTraits(.isButton)
    }
}

/// The deterministic scatter of a stamp on the passport sheet (the look of the welcome tour's "Collect stamps" page): a nudge, a scale and a
/// vertical drop from a stable hash of the place id, so the layout is the same on every launch and nothing is stored.
enum StampScatter {
    /// How much each row overlaps the one above (pt).
    static let rowOverlap: CGFloat = 22
    /// How far the right column hangs below the left one (pt); in one column every second stamp leans sideways instead.
    static let drop: CGFloat = 28
    /// Centre distance of two neighbours as a share of the stamp side (the tour uses about 0.875: 12% overlap).
    static let spacing: CGFloat = 0.875

    static func jitter(placeID: String, index: Int, columns: Int) -> (dx: CGFloat, dy: CGFloat, scale: CGFloat) {
        let h = stableHash(placeID, salt: 0x57A3)
        let dx = CGFloat(Int(h % 29) - 14)
        let hang: CGFloat = columns == 2 && index % 2 == 1 ? drop : 0
        let dy = CGFloat(Int((h >> 8) % 17) - 8) + hang
        let scale = 0.95 + CGFloat((h >> 16) % 12) / 100
        return (dx, dy, scale)
    }

    /// The sideways pull toward the middle that brings neighbouring centres to `spacing` x side (never outward); in one column every
    /// second stamp leans left or right.
    static func pull(cellWidth: CGFloat, side: CGFloat, index: Int, columns: Int) -> CGFloat {
        if columns == 1 { return index % 2 == 0 ? -20 : 20 }
        let inward = max(0, (cellWidth - spacing * side) / 2)
        return index % 2 == 0 ? inward : -inward
    }
}

/// The stamps of one country on the long sheet.
struct StampSection: Identifiable, Sendable {
    let code: String
    let name: String
    let places: [Place]
    var id: String { code }

    /// Every visited, non-retired place under its primary country. Countries by their most recent dated visit first
    /// (countries with only undated visits last, then by code); within a country newest first, undated last.
    static func build(visits: [Visit], catalog: Catalog, home: String) -> [StampSection] {
        var date: [String: Date?] = [:]
        for v in visits {
            guard let p = catalog.place(id: v.placeID), !p.retired else { continue }
            if let existing = date[v.placeID] {
                // Duplicate visits: the latest dated one counts as the stamp's date.
                if let d = v.visitedAt, existing.map({ d > $0 }) ?? true { date[v.placeID] = .some(d) }
            } else { date[v.placeID] = .some(v.visitedAt) }
        }
        var byCountry: [String: [(Place, Date?)]] = [:]
        for (id, d) in date {
            guard let p = catalog.place(id: id) else { continue }
            byCountry[p.primaryCountry(home: home) ?? "ZZ", default: []].append((p, d))
        }
        func newer(_ a: (Place, Date?), _ b: (Place, Date?)) -> Bool {
            switch (a.1, b.1) {
            case let (x?, y?): return x == y ? a.0.id < b.0.id : x > y
            case (_?, nil): return true
            case (nil, _?): return false
            case (nil, nil): return a.0.id < b.0.id
            }
        }
        let sections = byCountry.map { code, items -> (String, [(Place, Date?)], Date?) in
            let sorted = items.sorted(by: newer)
            return (code, sorted, sorted.first?.1)
        }
        return sections.sorted { a, b in
            switch (a.2, b.2) {
            case let (x?, y?): return x == y ? a.0 < b.0 : x > y
            case (_?, nil): return true
            case (nil, _?): return false
            case (nil, nil): return a.0 < b.0
            }
        }.map { StampSection(code: $0.0, name: catalog.profile(for: $0.0)?.name ?? $0.0, places: $0.1.map(\.0)) }
    }
}

/// Identifiable wrapper so the share carousel can be a `sheet(item:)`.
private struct ShareSheetItem: Identifiable {
    /// Constant: a new id on every body evaluation of the presenting view (any UserDefaults write re-evaluates it) would dismiss and
    /// present the sheet again, so the whole share window would blink.
    let id = "share"

    let models: ShareCardModels
}

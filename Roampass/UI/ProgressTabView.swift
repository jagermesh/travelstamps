import SwiftUI
import SwiftData

/// The Progress tab: category rings, the visa stamps of every visited place, and the activity journal.
struct ProgressTabView: View {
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
    private enum Segment: String, CaseIterable { case progress = "Progress", stamps = "Stamps", activity = "Activity" }
    @AppStorage("progress.segment.v1") private var segment: Segment = .progress

    private struct StampKey: Hashable { let keys: Set<VisitKey>; let home: String }

    var body: some View {
        let home = settings.homeCountry(in: catalog)
        let visits = resolvedVisits(entities, catalog: catalog)
        let target = settings.scopeTarget(in: catalog)
        let input = AwardsSnapshot.Input(scope: target.scope, home: home, progressHome: target.home, keys: Set(visits.values.map(\.key)), interests: settings.interests, tips: tipLedger.tips, remembered: completionLedger.items)
        let onPaper = segment == .stamps
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    PersistenceWarning(mode: settings.persistence)
                    if dynamicTypeSize >= .accessibility1 { picker.pickerStyle(.menu) } else { picker.pickerStyle(.segmented) }
                    switch segment {
                    case .progress:
                        ScopeSwitcher(catalog: catalog)
                        if let snapshot { progressContent(snapshot, hasVisits: !visits.isEmpty) } else { LoadingRow() }
                    case .stamps:
                        stampsContent(visits: visits, home: home)
                    case .activity:
                        if let snapshot { journalContent(snapshot) } else { LoadingRow() }
                    }
                }
                .opacity(segment != .stamps && snapshot.map({ $0.input != input }) == true ? 0.6 : 1)
                .padding(.horizontal, ScreenTitle.horizontalPadding).padding(.top, ScreenTitle.contentTop).padding(.bottom, 24)
            }
            // Each segment starts at the top.
            .id(segment)
            // Stamps: the passport paper fills the whole screen (under the status bar, the header and the tab bar).
            .background { if onPaper { PassportPaper().ignoresSafeArea() } else { Theme.canvas.ignoresSafeArea() } }
            .screenHeader("Progress", plain: onPaper)
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Place.self) { PlaceDetailView(place: $0, catalog: catalog) }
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
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 18))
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
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 18))
        }
    }

    // MARK: Stamps

    @ViewBuilder
    private func stampsContent(visits: [String: Visit], home: String) -> some View {
        let tone: PassportPaperTone = colorScheme == .dark ? .midnightBlue : .cream
        if let stamps {
            if stamps.isEmpty {
                TabEmptyState(title: "No stamps yet", text: "Places you mark as visited get a stamp here.", symbol: "seal",
                              actionTitle: "Find places", action: openExplore)
            } else {
                let side = sizeClass == .regular && dynamicTypeSize < .accessibility1 ? VisaStamp.largeSize : VisaStamp.standardSize
                LazyVStack(alignment: .leading, spacing: 14) {
                    ForEach(stamps) { section in
                        Text("\(Flag.emoji(section.code)) \(section.name)")
                            .font(.title3.weight(.bold)).foregroundStyle(tone.ink.opacity(0.8))
                            .padding(.top, 10)
                            .accessibilityAddTraits(.isHeader)
                            .accessibilityLabel(section.name)
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: dynamicTypeSize >= .accessibility1 ? 1 : 2),
                                  spacing: 8) {
                            ForEach(section.places) { place in
                                if let visit = visits[place.id] { stamp(place, visit: visit, code: section.code, name: section.name, side: side) }
                            }
                        }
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

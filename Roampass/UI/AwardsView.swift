import SwiftUI
import SwiftData

/// A centred empty state shared by the Awards and Progress tabs: quiet symbol, title and text in the middle of the screen.
struct TabEmptyState: View {
    let title: String
    let text: String
    let symbol: String
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        EmptyStateView(title: title, message: text, systemImage: symbol, actionTitle: actionTitle, action: action)
            .frame(maxWidth: .infinity)
            .containerRelativeFrame(.vertical, alignment: .center) { height, _ in height * 0.55 }
    }
}

/// The Awards segment of the Awards & Progress tab: the badge grid and the Archived card. Computed from the visits by the caller's
/// `AwardsSnapshot`.
struct AwardsContent: View {
    let snapshot: AwardsSnapshot
    let catalog: Catalog
    let proxy: ScrollViewProxy
    @Environment(AppRouter.self) private var router
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: ScreenMetrics.sectionSpacing) {
            medalsCard(snapshot)
        }
        .onChange(of: router.focusedAward?.id, initial: true) { _, _ in focusAward() }
    }

    /// A tap on a "Badge earned" notice for a main badge: scroll to it. (Collection and interest badges live in the Progress
    /// segment, `ProgressCollectionsContent` handles them.) Waits for the first snapshot; the detail sheet is not opened.
    private func focusAward() {
        guard let award = router.focusedAward, award.series != .collection, award.series != .interest else { return }
        router.focusedAward = nil
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(350))
            withAnimation { proxy.scrollTo(award.id, anchor: .top) }
        }
    }

    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 6, alignment: .top), count: dynamicTypeSize >= .accessibility1 ? 2 : 3)
    }

    /// One flat grid: earned medals first (series order, date order within a series), the dashed next medals last.
    /// Only series with at least one earned badge appear.
    private func medalsCard(_ snap: AwardsSnapshot) -> some View {
        // Category medals live in the Progress segment's collapsible sections, never in the grid or the archive.
        let shown = snap.awards.filter { !$0.earned.isEmpty && $0.series != .interest }
        let medals = shown.flatMap(\.current) + shown.compactMap(\.next)
        let archived = Awards.archived(in: shown)
        return Group {
            if medals.isEmpty {
                // No visits yet: nothing to list here.
                TabEmptyState(title: "No badges yet", text: "Mark places as visited and your badges appear here.", symbol: "rosette")
            } else {
                VStack(alignment: .leading, spacing: 14) {
                    LazyVGrid(columns: columns, spacing: 16) {
                        ForEach(medals) { MedalCell(award: $0).id($0.id) }
                    }
                }
                .padding(.horizontal, 10).padding(.vertical, 16).frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: ScreenMetrics.cardRadius))
                if !archived.isEmpty {
                    // Medals superseded by a higher one of the same series, newest first. Nothing is removed: the Activity
                    // list still shows every medal.
                    VStack(alignment: .leading, spacing: 14) {
                        Text("Archived").font(.title3.bold()).foregroundStyle(Theme.ink).accessibilityAddTraits(.isHeader)
                        LazyVGrid(columns: columns, spacing: 16) {
                            ForEach(archived) { MedalCell(award: $0) }
                        }
                    }
                    .padding(16).frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.surface, in: RoundedRectangle(cornerRadius: ScreenMetrics.cardRadius))
                }
            }
        }
    }
}

/// The collections (countries, US states, Canada, Australia) and the interest sections: the lower part of the Progress segment.
struct ProgressCollectionsContent: View {
    let snapshot: AwardsSnapshot
    let catalog: Catalog
    let proxy: ScrollViewProxy
    @Environment(AppRouter.self) private var router
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    /// The collection outlines, decoded once off the main thread when the content first appears.
    @State private var geometry: OutlineGeometry?
    /// The user's own open/close choices, kept on this device only (UserDefaults.standard, never iCloud or the key-value mirror).
    /// Stored as the list of open section ids ("collection.<raw>", "interest.<raw>"); a section not in the list is closed.
    static let expandedKey = "progress.expanded.v1"
    @State private var openIDs: Set<String> = Set(UserDefaults.standard.stringArray(forKey: ProgressCollectionsContent.expandedKey) ?? [])

    /// Sections a "Badge earned" notice opened in this session only: a notice must never be saved as the user's own choice.
    @State private var noticeOpened: Set<String> = []

    private func setOpen(_ id: String, _ open: Bool) {
        noticeOpened.remove(id)
        if open { openIDs.insert(id) } else { openIDs.remove(id) }
        UserDefaults.standard.set(openIDs.sorted(), forKey: Self.expandedKey)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: ScreenMetrics.sectionSpacing) {
            collectionsCard(snapshot)
            interestsCard(snapshot)
        }
        .onChange(of: router.focusedAward?.id, initial: true) { _, _ in focusAward() }
        .task {
            if geometry == nil { geometry = await Task.detached(priority: .utility) { OutlineGeometry.shared }.value }
        }
    }

    /// A tap on a "Badge earned" notice for a collection or interest badge: expand its section and scroll to it.
    private func focusAward() {
        guard let award = router.focusedAward, award.series == .collection || award.series == .interest else { return }
        router.focusedAward = nil
        let target: String
        if award.series == .interest, let (i, _) = award.interestParts {
            noticeOpened.insert("interest.\(i.rawValue)")
            target = "interest.\(i.rawValue)"
        } else if let (c, _) = award.collectionParts {
            noticeOpened.insert("collection.\(c.rawValue)")
            target = "collection.\(c.rawValue)"
        } else {
            target = award.id
        }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(350))
            withAnimation { proxy.scrollTo(target, anchor: .top) }
        }
    }

    /// The 18 award categories as collapsible sections: most visited first, then by title. Like the ladders, they ignore the
    /// groups switched on in Settings; an interest without places in the catalog has no series and is not listed.
    private func interestsCard(_ snap: AwardsSnapshot) -> some View {
        let totals = snap.interestTotals
        let rows: [(series: AwardSeriesResult, interest: Category, visited: Int, total: Int)] = snap.awards.compactMap { r in
            guard r.series == .interest, let i = r.interest, let total = totals[i], total > 0 else { return nil }
            let done = r.earned.contains { $0.isCompletion }
            return (r, i, done ? total : (r.next?.progress.current ?? 0), total)
        }.sorted { a, b in
            a.visited != b.visited ? a.visited > b.visited : a.interest.title.localizedStandardCompare(b.interest.title) == .orderedAscending
        }
        return VStack(spacing: 0) {
            ForEach(Array(rows.enumerated()), id: \.element.interest) { index, row in
                if index > 0 { Divider().padding(.horizontal, 16) }
                InterestSection(series: row.series, interest: row.interest, visited: row.visited, total: row.total, columns: columns,
                                isExpanded: noticeOpened.contains("interest.\(row.interest.rawValue)") || openIDs.contains("interest.\(row.interest.rawValue)")) { open in
                    setOpen("interest.\(row.interest.rawValue)", open)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: ScreenMetrics.cardRadius))
    }

    private func collectionsCard(_ snap: AwardsSnapshot, afterEmpty: Bool = false) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(snap.collections.enumerated()), id: \.element.collection) { index, col in
                if index > 0 { Divider().padding(.horizontal, 16) }
                CollectionSection(collection: col, geometry: geometry, columns: columns,
                                  isExpanded: noticeOpened.contains("collection.\(col.collection.rawValue)") || openIDs.contains("collection.\(col.collection.rawValue)")) { open in
                    setOpen("collection.\(col.collection.rawValue)", open)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: ScreenMetrics.cardRadius))
    }

    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 6, alignment: .top), count: dynamicTypeSize >= .accessibility1 ? 2 : 3)
    }

}

// MARK: Medals

func dateText(_ date: Date) -> String {
    let sameYear = Calendar.current.isDate(date, equalTo: Date(), toGranularity: .year)
    return date.formatted(sameYear ? .dateTime.month(.abbreviated).day() : .dateTime.month(.abbreviated).day().year())
}

/// The badge drawing shared by the grid, the detail sheet and the notices. Earned: the series colour in a ring whose rim shows the
/// level within the series (levels 1-2 a thin single ring, 3-4 a double ring, 5 and up a thicker double ring). Locked: a dashed
/// ring. A completion medal is drawn by `CompletionSeal` instead. In an illustrated badge style (Settings) every medal is drawn by
/// `IllustratedBadge` with the Classic drawing below as the fallback.
struct MedalArt: View {
    let award: Award
    let size: CGFloat
    @Environment(\.badgeStyle) private var badgeStyle

    var body: some View {
        if let face = BadgeFaces.face(for: award, style: badgeStyle) {
            // An illustrated style: the face picture with the rim, the series tint and the threshold plaque drawn on top.
            IllustratedBadge(key: face, style: badgeStyle, earned: award.earnedAt != nil, tint: award.tint, rim: BadgeArt.rim(for: award),
                             plaque: BadgeArt.plaque(for: award), size: size)
        } else if award.isCompletion {
            CompletionSeal(earned: award.earnedAt != nil, size: size)
        } else {
            ring
        }
    }

    private var ring: some View {
        let tint = award.tint
        let earned = award.earnedAt != nil
        return ZStack {
            if earned {
                Circle().fill(tint.opacity(0.16))
                let level = award.level
                if level >= 3 {
                    let outer = level >= 5 ? max(3.5, size / 11) : max(3, size / 14)
                    let inner = max(1.5, size / 34)
                    Circle().strokeBorder(tint, lineWidth: outer)
                    Circle().inset(by: outer + max(1.5, size / 40)).strokeBorder(tint.opacity(0.7), lineWidth: inner)
                } else {
                    Circle().strokeBorder(tint, lineWidth: max(2.5, size / 16))
                }
            } else {
                Circle().strokeBorder(Theme.line, style: StrokeStyle(lineWidth: max(3, size / 18), dash: [4, 4]))
            }
            SymbolIcon(award.symbol)
                .font(.system(size: size * 0.38, weight: .semibold))
                .foregroundStyle(earned ? tint : Theme.slate.opacity(0.7))
        }
        .frame(width: size, height: size)
    }
}

/// Shows every badge detail (a ladder badge, a collection item) in ONE sheet owned by the Progress screen, one at a time. Each cell used to
/// own its own sheet; opening the next badge while the previous sheet was still dismissing (a tap on the dimmed area, then a badge) presented
/// the new sheet without its medium detent, so it covered the whole screen. A request that arrives while a sheet is up or leaving waits for
/// `onDismiss` and is presented right after.
@MainActor @Observable
final class BadgeDetailPresenter {
    struct Request: Identifiable {
        let id: String
        let content: AnyView
    }
    var current: Request?
    private var pending: Request?
    private var busy = false

    func show(id: String, @ViewBuilder _ content: () -> some View) {
        let request = Request(id: id, content: AnyView(content()))
        if busy { pending = request } else { busy = true; current = request }
    }

    func didDismiss() {
        guard pending != nil else { busy = false; return }
        // `busy` stays true across the run-loop turn, so a `show` arriving meanwhile only replaces `pending` (the latest request wins)
        // and is presented by this same turn.
        DispatchQueue.main.async { [self] in
            if let next = pending { pending = nil; current = next } else { busy = false }
        }
    }
}

extension View {
    /// The one badge-detail sheet of a screen; `MedalCell` and the collection items present through it (see `BadgeDetailPresenter`).
    func badgeDetailHost(_ presenter: BadgeDetailPresenter) -> some View {
        @Bindable var presenter = presenter
        return environment(presenter)
            .sheet(item: $presenter.current, onDismiss: { presenter.didDismiss() }) { request in
                request.content.presentationDetents([.fraction(0.8), .large]).presentationDragIndicator(.visible)
            }
    }
}

struct MedalCell: View {
    let award: Award
    @Environment(BadgeDetailPresenter.self) private var presenter: BadgeDetailPresenter?
    @State private var showingDetail = false
    @ScaledMetric(relativeTo: .body) private var scaledSize: CGFloat = 88
    /// The medal fills most of its 3-column cell (about 105 pt); it grows with Dynamic Type only up to 104 pt (2 columns from accessibility sizes).
    private var size: CGFloat { min(scaledSize, 104) }

    var body: some View {
        let earned = award.earnedAt != nil
        let detail = award.earnedAt.map(dateText) ?? "\(award.progress.current) of \(award.progress.target)"
        Button { if let presenter { presenter.show(id: award.id) { AwardDetailSheet(award: award) } } else { showingDetail = true } } label: {
            VStack(spacing: 6) {
                MedalArt(award: award, size: size)
                Text(award.title).font(.footnote.weight(.medium)).foregroundStyle(earned ? Theme.ink : Theme.slate)
                    .multilineTextAlignment(.center).lineLimit(nil).fixedSize(horizontal: false, vertical: true)
                Text(detail).font(.caption).foregroundStyle(Theme.slate).monospacedDigit()
            }
            .frame(maxWidth: .infinity).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(earned ? "\(award.title) badge, earned \(detail)" : "\(award.title) badge, \(detail)")
        .accessibilityHint("Double tap for details")
        .accessibilityAddTraits(.isButton)
        .sheet(isPresented: $showingDetail) { AwardDetailSheet(award: award).presentationDetents([.fraction(0.8), .large]).presentationDragIndicator(.visible) }
    }
}

/// The one badge detail for every ladder badge: large art, title, status line and what the badge means.
struct AwardDetailSheet: View {
    let award: Award

    var body: some View {
        let status = award.earnedAt.map { "Earned \($0.formatted(date: .long, time: .omitted))" }
            ?? "\(award.progress.current) of \(award.progress.target)"
        BadgeDetailContent(title: award.title, status: status, meaning: award.meaning, shareable: award.earnedAt != nil) { MedalArt(award: award, size: $0) }
    }
}

/// One earned badge to offer first in the Progress share window (title, status line and a medal drawer).
struct BadgeShareRequest {
    let title: String
    let status: String
    let art: (CGFloat) -> AnyView
}

private struct ShareBadgeKey: EnvironmentKey { static let defaultValue: ((BadgeShareRequest) -> Void)? = nil }

extension EnvironmentValues {
    /// Set by the Progress screen: opens its share window with the badge as the first card (it closes the badge sheet first).
    var shareBadge: ((BadgeShareRequest) -> Void)? {
        get { self[ShareBadgeKey.self] }
        set { self[ShareBadgeKey.self] = newValue }
    }
}

/// The layout shared by every badge detail sheet; `art` draws the medal at the given size (up to 270 pt). An earned badge can be shared.
struct BadgeDetailContent<Art: View>: View {
    let title: String
    let status: String
    let meaning: String
    var shareable = false
    @ViewBuilder let art: (CGFloat) -> Art
    @ScaledMetric(relativeTo: .largeTitle) private var size: CGFloat = 180
    @Environment(\.shareBadge) private var shareBadge

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                art(min(size, 270)).accessibilityHidden(true).padding(.top, 8)
                Text(title).font(Theme.rounded(.title2, weight: .bold)).foregroundStyle(Theme.ink).multilineTextAlignment(.center)
                    .accessibilityAddTraits(.isHeader)
                Text(status).font(Theme.rounded(.subheadline, weight: .semibold)).foregroundStyle(Theme.slate).monospacedDigit()
                Text(meaning).font(Theme.rounded(.body)).foregroundStyle(Theme.ink).multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                if shareable, shareBadge != nil {
                    Button { shareBadge?(BadgeShareRequest(title: title, status: status, art: { AnyView(art($0)) })) } label: {
                        Label("Share", systemImage: "square.and.arrow.up").font(Theme.rounded(.body, weight: .semibold))
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.bordered).tint(Theme.accent).padding(.top, 8)
                    .accessibilityHint("Shares an image of this badge")
                }
            }
            .frame(maxWidth: .infinity).padding(ScreenTitle.horizontalPadding).padding(.top, 8)
            .accessibilityElement(children: shareable ? .contain : .combine)
        }
        .background(Theme.canvas)
    }
}

extension Category {
    /// Singular and plural noun for badge titles and explanations.
    var nouns: (single: String, plural: String) {
        let single: String, plural: String
        switch self {
        case .nationalParks: (single, plural) = ("national park", "national parks")   // no interest badges: kept for completeness
        case .stateAndRegionalParks: (single, plural) = ("state or regional park", "state and regional parks")
        case .natureReserves: (single, plural) = ("nature reserve", "nature reserves")
        case .historicSites: (single, plural) = ("historic site", "historic sites")
        case .landmarks: (single, plural) = ("landmark", "landmarks")
        case .lighthouses: (single, plural) = ("lighthouse", "lighthouses")
        case .castles: (single, plural) = ("castle", "castles")
        case .mountains: (single, plural) = ("mountain", "mountains")
        case .diveSites: (single, plural) = ("dive site", "dive sites")
        case .caves: (single, plural) = ("cave", "caves")
        case .capitals: (single, plural) = ("capital", "capitals")
        case .cities: (single, plural) = ("iconic city", "iconic cities")
        case .beaches: (single, plural) = ("beach", "beaches")
        case .skiResorts: (single, plural) = ("ski resort", "ski resorts")
        case .sacredPlaces: (single, plural) = ("sacred place", "sacred places")
        case .airports: (single, plural) = ("airport", "airports")
        case .entertainmentParks: (single, plural) = ("entertainment park", "entertainment parks")
        case .zoosAndGardens: (single, plural) = ("zoo or garden", "zoos and gardens")
        case .museums: (single, plural) = ("museum", "museums")
        case .lakes: (single, plural) = ("lake", "lakes")
        case .waterfalls: (single, plural) = ("waterfall", "waterfalls")
        case .unesco: (single, plural) = ("UNESCO site", "UNESCO sites")
        case .filmLocations: (single, plural) = ("film location", "film locations")
        case .regionalCities: (single, plural) = ("city", "cities")   // no badges: kept for completeness
        }
        return (single, plural)
    }
}

extension Award {
    /// What the badge means, in plain words; one place for every badge's explanation.
    var meaning: String {
        switch series {
        case .places: return suffix == "1" ? "Mark your first place as visited." : "Visit \(suffix) places."
        case .checkIns: return suffix == "1" ? "Check in at your first place." : "Check in at \(suffix) places."
        case .countries: return suffix == "all" ? "Visit every country in the catalog." : "Visit places in \(suffix) different countries."
        case .continents:
            switch suffix {
            case "all": return "Visit all six continents."
            case "next": return "Visit a place on a continent you have not been to yet."
            default: return "Visit a place in \(continentName ?? "a new continent")."
            }
        case .curiosity: return "Visit at least one place in every category."
        case .interest:
            guard let (i, n) = interestParts else { return "Keep visiting places to earn this badge." }
            guard let n else { return "Visit every \(i.nouns.single) in the catalog." }
            return n == 1 ? "Visit your first \(i.nouns.single)." : "Visit \(n) \(i.nouns.plural)."
        case .firsts: return suffix == "worldHeritage" ? "Visit your first UNESCO World Heritage site." : "Visit your \(title.lowercased())."
        case .collection:
            guard let (c, key) = collectionParts else { return "Keep visiting places to earn this badge." }
            if key != "all" { return "Visit a place in \(title)." }
            switch c {
            case .us: return "Visit every US state."
            case .canada: return "Visit every Canadian province and territory."
            case .australia: return "Visit every Australian state and territory."
            default: return "Visit every country in \(c.title)."
            }
        case .supporter: return "A thank-you for supporting Roampass. It unlocks nothing; it just says thanks."
        }
    }

    /// The series an award id belongs to (for journal rows, which carry only the id).
    static func series(forID id: String) -> AwardSeries {
        let prefix = String(id.prefix { $0 != "." })
        return prefix == "checkins" ? .checkIns : (AwardSeries(rawValue: prefix) ?? .places)
    }

    private var suffix: String { String(id.drop(while: { $0 != "." }).dropFirst()) }
    /// For "collection.<collection>.<key>": the collection and the item key ("all" for the completion).
    var collectionParts: (collection: CollectionID, key: String)? {
        let parts = id.split(separator: ".")
        guard series == .collection, parts.count == 3, let c = CollectionID(rawValue: String(parts[1])) else { return nil }
        return (c, String(parts[2]))
    }

    /// "Europe" for "continents.europe"; nil for the other continent medals.
    private var continentName: String? {
        switch suffix {
        case "africa": return "Africa"
        case "asia": return "Asia"
        case "europe": return "Europe"
        case "northAmerica": return "North America"
        case "oceania": return "Oceania"
        case "southAmerica": return "South America"
        default: return nil
        }
    }

    var title: String {
        switch series {
        case .places: return suffix == "1" ? "First place" : "\(suffix) places"
        case .checkIns: return suffix == "1" ? "First check-in" : "\(suffix) check-ins"
        case .countries: return suffix == "all" ? "All countries" : "\(suffix) countries"
        case .continents:
            switch suffix {
            case "all": return "All continents"
            case "next": return "Next continent"
            default: return continentName.map { "First visit to \($0)" } ?? "Next continent"
            }
        case .curiosity: return "Every category"
        case .interest:
            guard let (i, n) = interestParts else { return "Badge" }
            let (single, plural) = i.nouns
            guard let n else { return "All \(plural)" }
            return n == 1 ? "First \(single)" : "\(n) \(plural)"
        case .collection:
            guard let (c, key) = collectionParts else { return "Badge" }
            return key == "all" ? c.completionTitle : (Awards.collectionItemName(c, key: key) ?? key.uppercased())
        case .supporter: return "Trail Companion"
        case .firsts:
            // The medal id "firsts.worldHeritage" is kept: it is earned by a visit to a UNESCO-tagged place.
            if suffix == "worldHeritage" { return "First UNESCO site" }
            switch Category(rawValue: suffix) {
            case .nationalParks: return "First national park"
            case .stateAndRegionalParks: return "First state or regional park"
            case .natureReserves: return "First nature reserve"
            case .historicSites: return "First historic site"
            case .landmarks, .none: return "First landmark"
            case .lighthouses, .castles, .mountains, .diveSites, .caves, .capitals, .cities, .beaches, .skiResorts, .sacredPlaces, .airports,
                 .entertainmentParks, .zoosAndGardens, .museums, .lakes, .waterfalls, .unesco, .filmLocations, .regionalCities: return "First landmark"
            }
        }
    }

    var tint: Color {
        switch series {
        case .places, .checkIns: return Theme.awardPlaces
        case .countries: return Theme.awardCountries
        case .continents: return Theme.awardContinents
        case .curiosity: return Theme.ocean
        case .interest: return interestParts.map { Theme.color(for: $0.interest) } ?? Theme.accent
        case .firsts: return (suffix == "worldHeritage" ? Category.unesco : Category(rawValue: suffix)).map(Theme.color(for:)) ?? Theme.accent
        case .collection: return collectionParts?.collection.tint ?? Theme.accent
        case .supporter: return Theme.violet
        }
    }

    var symbol: String {
        switch series {
        case .places:
            let n = Int(suffix) ?? 1
            return n == 1 ? "mappin" : n <= 10 ? "mappin.and.ellipse" : n <= 100 ? "star.fill" : "trophy.fill"
        case .checkIns: return "location.fill"
        case .countries: return "flag.fill"
        case .continents: return "globe.europe.africa"
        case .curiosity: return "sparkle.magnifyingglass"
        case .interest: return interestParts?.interest.symbol ?? "medal"
        case .firsts: return (suffix == "worldHeritage" ? Category.unesco : Category(rawValue: suffix))?.symbol ?? "mappin.and.ellipse"
        case .collection: return collectionParts?.collection.regionCountry != nil ? "map.fill" : "globe.europe.africa"
        // The Trail Companion emblem: a filled heart in violet, drawn by the shared `MedalArt` like every badge.
        case .supporter: return "heart.fill"
        }
    }
}

// MARK: Activity

struct JournalRow: View {
    let event: ActivityEvent
    let catalog: Catalog

    var body: some View {
        switch event.kind {
        case .visited(let id):
            if let place = catalog.place(id: id) {
                NavigationLink(value: place) {
                    row(icon: "checkmark", tint: Theme.accent, text: "Visited \(place.name)")
                }
                .buttonStyle(.plain)
            }
        case .checkedIn(let id):
            if let place = catalog.place(id: id) {
                NavigationLink(value: place) {
                    row(icon: "location.fill", tint: Theme.slate, text: "Checked in at \(place.name)")
                }
                .buttonStyle(.plain)
            }
        case .tip:
            let tier = event.tierID.flatMap { id in TipJarService.tiers.first { $0.id == id }?.name }
            row(icon: "heart.fill", tint: Theme.violet, text: tier.map { "You left a tip: \($0)" } ?? "You left a tip")
        case .newCountry(let code):
            let name = catalog.profile(for: code)?.name ?? code
            row(icon: "globe", tint: Theme.awardCountries, text: "New country: \(Flag.emoji(code)) \(name)")
        case .award(let id):
            let medal = Award(id: id, series: Award.series(forID: id),
                              earnedAt: event.date, progress: .init(current: 1, target: 1))
            row(icon: medal.symbol, tint: medal.tint, text: "Badge: \(medal.title)")
        }
    }

    private func row(icon: String, tint: Color, text: String) -> some View {
        HStack(spacing: 12) {
            SymbolIcon(icon).font(.system(size: 14, weight: .semibold)).foregroundStyle(tint)
                .frame(width: 32, height: 32).background(tint.opacity(0.14), in: Circle())
            Text(text).font(.subheadline).foregroundStyle(Theme.ink).frame(maxWidth: .infinity, alignment: .leading)
            Text(dateText(event.date)).font(.caption).foregroundStyle(Theme.slate)
        }
        .padding(.vertical, 6).frame(minHeight: 44).contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

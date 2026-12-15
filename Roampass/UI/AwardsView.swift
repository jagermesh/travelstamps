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

/// Awards tab: the badges, computed from the visits.
struct AwardsView: View {
    let catalog: Catalog
    @Environment(AppSettings.self) private var settings
    @Environment(TipLedger.self) private var tipLedger
    @Environment(CompletionLedger.self) private var completionLedger
    @Query private var entities: [VisitEntity]
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var snapshot: AwardsSnapshot?

    var body: some View {
        let home = settings.homeCountry(in: catalog)
        let visits = resolvedVisits(entities, catalog: catalog)
        let target = settings.scopeTarget(in: catalog)
        let input = AwardsSnapshot.Input(scope: target.scope, home: home, progressHome: target.home, keys: Set(visits.values.map(\.key)), tips: tipLedger.tips, remembered: completionLedger.items)
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if let snapshot {
                        medalsCard(snapshot)
                    } else {
                        LoadingRow()
                    }
                }
                .opacity(snapshot.map { $0.input == input } ?? true ? 1 : 0.6)
                .padding(.horizontal, ScreenTitle.horizontalPadding).padding(.top, ScreenTitle.contentTop).padding(.bottom, 24)
            }
            .background(Theme.canvas)
            .screenHeader("Awards")
            .toolbar(.hidden, for: .navigationBar)
        }
        .task(id: input) {
            let catalog = catalog
            let list = Array(visits.values)
            let result = await Task.detached(priority: .userInitiated) {
                AwardsSnapshot.compute(input, visits: list, catalog: catalog)
            }.value
            if !Task.isCancelled { snapshot = result }
        }
    }

    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 12, alignment: .top), count: dynamicTypeSize >= .accessibility1 ? 2 : 3)
    }

    /// One flat grid: earned medals first (series order, date order within a series), the dashed next medals last.
    /// Only series with at least one earned badge appear.
    private func medalsCard(_ snap: AwardsSnapshot) -> some View {
        let shown = snap.awards.filter { !$0.earned.isEmpty }
        let medals = shown.flatMap(\.earned) + shown.compactMap(\.next)
        return Group {
            if medals.isEmpty {
                TabEmptyState(title: "No badges yet",
                              text: "Mark a place as visited to earn your first badge.\n\nCollect badges for national parks, heritage sites, castles, lighthouses, mountains, caves, beaches, airports and more.",
                              symbol: "rosette")
            } else {
                VStack(alignment: .leading, spacing: 14) {
                    LazyVGrid(columns: columns, spacing: 16) {
                        ForEach(medals) { MedalCell(award: $0) }
                    }
                }
                .padding(16).frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: 18))
            }
        }
    }
}

// MARK: Medals

func dateText(_ date: Date) -> String {
    let sameYear = Calendar.current.isDate(date, equalTo: Date(), toGranularity: .year)
    return date.formatted(sameYear ? .dateTime.month(.abbreviated).day() : .dateTime.month(.abbreviated).day().year())
}

/// The badge drawing shared by the grid, the detail sheet and the notices. Earned: the series colour in a ring whose rim shows the
/// level within the series (levels 1-2 a thin single ring, 3-4 a double ring, 5 and up a thicker double ring); an earned
/// completion medal wears a gold double rim instead. Locked: a dashed ring.
struct MedalArt: View {
    let award: Award
    let size: CGFloat

    var body: some View {
        let tint = award.tint
        let earned = award.earnedAt != nil
        ZStack {
            if earned {
                Circle().fill(tint.opacity(0.16))
                if award.isCompletion {
                    let outer = max(3, size / 12), inner = max(1.5, size / 34)
                    Circle().strokeBorder(Theme.passportFoil, lineWidth: outer)
                    Circle().inset(by: outer + max(1.5, size / 40)).strokeBorder(Theme.passportFoilShade, lineWidth: inner)
                } else {
                    let level = award.level
                    if level >= 3 {
                        let outer = level >= 5 ? max(3.5, size / 11) : max(3, size / 14)
                        let inner = max(1.5, size / 34)
                        Circle().strokeBorder(tint, lineWidth: outer)
                        Circle().inset(by: outer + max(1.5, size / 40)).strokeBorder(tint.opacity(0.7), lineWidth: inner)
                    } else {
                        Circle().strokeBorder(tint, lineWidth: max(2.5, size / 16))
                    }
                }
            } else {
                Circle().strokeBorder(Theme.line, style: StrokeStyle(lineWidth: max(3, size / 18), dash: [4, 4]))
            }
            Image(systemName: award.symbol)
                .font(.system(size: size * 0.38, weight: .semibold))
                .foregroundStyle(earned ? tint : Theme.slate.opacity(0.7))
        }
        .frame(width: size, height: size)
    }
}

private struct MedalCell: View {
    let award: Award
    @State private var showingDetail = false
    @ScaledMetric(relativeTo: .body) private var scaledSize: CGFloat = 56
    /// The ring grows with Dynamic Type only up to 80 pt so the grid stays compact.
    private var size: CGFloat { min(scaledSize, 80) }

    var body: some View {
        let earned = award.earnedAt != nil
        let detail = award.earnedAt.map(dateText) ?? "\(award.progress.current) of \(award.progress.target)"
        Button { showingDetail = true } label: {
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
        .sheet(isPresented: $showingDetail) { AwardDetailSheet(award: award).presentationDetents([.medium]).presentationDragIndicator(.visible) }
    }
}

/// The one badge detail for every badge: large art, title, status line and what the badge means.
private struct AwardDetailSheet: View {
    let award: Award
    @ScaledMetric(relativeTo: .largeTitle) private var size: CGFloat = 120

    var body: some View {
        let status = award.earnedAt.map { "Earned \($0.formatted(date: .long, time: .omitted))" }
            ?? "\(award.progress.current) of \(award.progress.target)"
        ScrollView {
            VStack(spacing: 12) {
                MedalArt(award: award, size: min(size, 180)).accessibilityHidden(true).padding(.top, 8)
                Text(award.title).font(Theme.rounded(.title2, weight: .bold)).foregroundStyle(Theme.ink).multilineTextAlignment(.center)
                    .accessibilityAddTraits(.isHeader)
                Text(status).font(Theme.rounded(.subheadline, weight: .semibold)).foregroundStyle(Theme.slate).monospacedDigit()
                Text(award.meaning).font(Theme.rounded(.body)).foregroundStyle(Theme.ink).multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity).padding(ScreenTitle.horizontalPadding).padding(.top, 8)
            .accessibilityElement(children: .combine)
        }
        .background(Theme.canvas)
    }
}

extension Interest {
    /// Singular and plural noun for badge titles and explanations.
    var nouns: (single: String, plural: String) {
        let single: String, plural: String
        switch self {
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
        case .unesco: (single, plural) = ("UNESCO site", "UNESCO sites")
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
            default: return "Visit a place in \(title)."
            }
        case .curiosity: return "Visit at least one place in every category."
        case .interest:
            guard let (i, n) = interestParts else { return "Keep visiting places to earn this badge." }
            guard let n else { return "Visit every \(i.nouns.single) in the catalog." }
            return n == 1 ? "Visit your first \(i.nouns.single)." : "Visit \(n) \(i.nouns.plural)."
        case .firsts: return "Visit your \(title.lowercased())."
        case .supporter: return "A thank-you for supporting Roampass. It unlocks nothing; it just says thanks."
        }
    }

    /// The series an award id belongs to (for journal rows, which carry only the id).
    static func series(forID id: String) -> AwardSeries {
        let prefix = String(id.prefix { $0 != "." })
        return prefix == "checkins" ? .checkIns : (AwardSeries(rawValue: prefix) ?? .places)
    }

    /// Position of the medal in its series' thresholds, starting at 1; 1 for medals without thresholds.
    var level: Int {
        let thresholds: [Int]
        switch series {
        case .places: thresholds = Awards.placeThresholds
        case .checkIns: thresholds = Awards.checkInThresholds
        case .countries: thresholds = Awards.countryThresholds
        case .interest: thresholds = Awards.interestThresholds
        case .continents, .firsts, .curiosity, .supporter: return 1
        }
        let n = series == .interest ? interestParts?.count : Int(suffix)
        return n.flatMap { thresholds.firstIndex(of: $0) }.map { $0 + 1 } ?? 1
    }

    private var suffix: String { String(id.drop(while: { $0 != "." }).dropFirst()) }
    /// For "interest.<name>.<n>" and "interest.<name>.all": the interest and the threshold (nil for "all").
    private var interestParts: (interest: Interest, count: Int?)? {
        let parts = id.split(separator: ".")
        guard series == .interest, parts.count == 3, let i = Interest(rawValue: String(parts[1])) else { return nil }
        if parts[2] == "all" { return (i, nil) }
        return Int(parts[2]).map { (i, $0) }
    }

    var title: String {
        switch series {
        case .places: return suffix == "1" ? "First place" : "\(suffix) places"
        case .checkIns: return suffix == "1" ? "First check-in" : "\(suffix) check-ins"
        case .countries: return suffix == "all" ? "All countries" : "\(suffix) countries"
        case .continents:
            switch suffix {
            case "africa": return "Africa"
            case "asia": return "Asia"
            case "europe": return "Europe"
            case "northAmerica": return "North America"
            case "oceania": return "Oceania"
            case "southAmerica": return "South America"
            case "all": return "All continents"
            default: return "Next continent"
            }
        case .curiosity: return "Curiosity"
        case .interest:
            guard let (i, n) = interestParts else { return "Badge" }
            let (single, plural) = i.nouns
            guard let n else { return "All \(plural)" }
            return n == 1 ? "First \(single)" : "\(n) \(plural)"
        case .supporter: return "Trail Companion"
        case .firsts:
            // The medal id "firsts.worldHeritage" is kept: it is earned by a visit to a UNESCO-tagged place.
            if suffix == "worldHeritage" { return "First heritage site" }
            switch PlaceGroup(rawValue: suffix) {
            case .nationalParks: return "First national park"
            case .stateAndRegionalParks: return "First state or regional park"
            case .natureReserves: return "First nature reserve"
            case .historicSites: return "First historic site"
            case .landmarks, .none: return "First landmark"
            case .lighthouses, .castles, .mountains, .diveSites, .caves, .capitals, .cities, .beaches, .skiResorts, .sacredPlaces, .airports,
                 .entertainmentParks, .zoosAndGardens, .museums, .lakes, .unesco, .regionalCities: return "First landmark"
            }
        }
    }

    var tint: Color {
        switch series {
        case .places, .checkIns: return Theme.awardPlaces
        case .countries: return Theme.awardCountries
        case .continents: return Theme.awardContinents
        case .curiosity: return Theme.ocean
        case .interest: return interestParts.map { Theme.color(for: $0.interest.group) } ?? Theme.accent
        case .firsts: return (suffix == "worldHeritage" ? PlaceGroup.unesco : PlaceGroup(rawValue: suffix)).map(Theme.color(for:)) ?? Theme.accent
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
        case .interest: return interestParts?.interest.group.symbol ?? "medal"
        case .firsts: return (suffix == "worldHeritage" ? PlaceGroup.unesco : PlaceGroup(rawValue: suffix))?.symbol ?? "mappin.and.ellipse"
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
            Image(systemName: icon).font(.system(size: 14, weight: .semibold)).foregroundStyle(tint)
                .frame(width: 32, height: 32).background(tint.opacity(0.14), in: Circle())
            Text(text).font(.subheadline).foregroundStyle(Theme.ink).frame(maxWidth: .infinity, alignment: .leading)
            Text(dateText(event.date)).font(.caption).foregroundStyle(Theme.slate)
        }
        .padding(.vertical, 6).frame(minHeight: 44).contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

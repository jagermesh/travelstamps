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
    @Query private var entities: [VisitEntity]
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var snapshot: AwardsSnapshot?

    var body: some View {
        let home = settings.homeCountry(in: catalog)
        let visits = resolvedVisits(entities)
        let target = settings.scopeTarget(in: catalog)
        let input = AwardsSnapshot.Input(scope: target.scope, home: home, progressHome: target.home, keys: Set(visits.values.map(\.key)))
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if let snapshot {
                        medalsCard(snapshot).accessibilityHint("Includes all countries")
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

private struct MedalCell: View {
    let award: Award
    @ScaledMetric(relativeTo: .body) private var scaledSize: CGFloat = 56
    /// The ring grows with Dynamic Type only up to 80 pt so the grid stays compact.
    private var size: CGFloat { min(scaledSize, 80) }

    var body: some View {
        let tint = award.tint
        let earned = award.earnedAt != nil
        let detail = award.earnedAt.map(dateText) ?? "\(award.progress.current) of \(award.progress.target)"
        VStack(spacing: 6) {
            ZStack {
                if earned {
                    Circle().fill(tint.opacity(0.16))
                    Circle().strokeBorder(tint, lineWidth: 4)
                } else {
                    Circle().strokeBorder(Theme.line, style: StrokeStyle(lineWidth: 3, dash: [4, 4]))
                }
                Image(systemName: award.symbol)
                    .font(.system(size: size * 0.38, weight: .semibold))
                    .foregroundStyle(earned ? tint : Theme.slate.opacity(0.7))
            }
            .frame(width: size, height: size)
            Text(award.title).font(.footnote.weight(.medium)).foregroundStyle(earned ? Theme.ink : Theme.slate)
                .multilineTextAlignment(.center).lineLimit(nil).fixedSize(horizontal: false, vertical: true)
            Text(detail).font(.caption).foregroundStyle(Theme.slate).monospacedDigit()
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(earned ? "\(award.title) badge, earned \(detail)" : "\(award.title) badge, \(detail)")
    }
}

extension Award {
    private var suffix: String { String(id.drop(while: { $0 != "." }).dropFirst()) }
    /// For "interest.<name>.<n>": the interest and the threshold.
    private var interestParts: (interest: Interest, count: Int)? {
        let parts = id.split(separator: ".")
        guard series == .interest, parts.count == 3, let i = Interest(rawValue: String(parts[1])), let n = Int(parts[2]) else { return nil }
        return (i, n)
    }

    var title: String {
        switch series {
        case .places: return suffix == "1" ? "First place" : "\(suffix) places"
        case .countries: return "\(suffix) countries"
        case .continents:
            switch suffix {
            case "africa": return "Africa"
            case "asia": return "Asia"
            case "europe": return "Europe"
            case "northAmerica": return "North America"
            case "oceania": return "Oceania"
            case "southAmerica": return "South America"
            default: return "Next continent"
            }
        case .interest:
            guard let (i, n) = interestParts else { return "Badge" }
            let single: String, plural: String
            switch i {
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
            }
            return n == 1 ? "First \(single)" : "\(n) \(plural)"
        case .firsts:
            switch PlaceGroup(rawValue: suffix) {
            case .nationalParks: return "First national park"
            case .stateAndRegionalParks: return "First state or regional park"
            case .natureReserves: return "First nature reserve"
            case .worldHeritage: return "First heritage site"
            case .historicSites: return "First historic site"
            case .landmarks, .none: return "First landmark"
            case .lighthouses, .castles, .mountains, .diveSites, .caves, .capitals, .cities, .beaches, .skiResorts, .sacredPlaces, .airports,
                 .entertainmentParks, .zoosAndGardens: return "First landmark"
            }
        }
    }

    var tint: Color {
        switch series {
        case .places: return Theme.awardPlaces
        case .countries: return Theme.awardCountries
        case .continents: return Theme.awardContinents
        case .interest: return interestParts.map { Theme.color(for: $0.interest.group) } ?? Theme.accent
        case .firsts: return PlaceGroup(rawValue: suffix).map(Theme.color(for:)) ?? Theme.accent
        }
    }

    var symbol: String {
        switch series {
        case .places:
            let n = Int(suffix) ?? 1
            return n == 1 ? "mappin" : n <= 10 ? "mappin.and.ellipse" : n <= 100 ? "star.fill" : "trophy.fill"
        case .countries: return "flag.fill"
        case .continents: return "globe.europe.africa"
        case .interest: return interestParts?.interest.group.symbol ?? "medal"
        case .firsts: return PlaceGroup(rawValue: suffix)?.symbol ?? "mappin.and.ellipse"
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
        case .newCountry(let code):
            let name = catalog.profile(for: code)?.name ?? code
            row(icon: "globe", tint: Theme.awardCountries, text: "New country: \(Flag.emoji(code)) \(name)")
        case .award(let id):
            let medal = Award(id: id, series: AwardSeries(rawValue: String(id.prefix { $0 != "." })) ?? .places,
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

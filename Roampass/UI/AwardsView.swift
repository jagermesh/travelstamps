import SwiftUI
import SwiftData

/// Awards tab: an Awards / Progress / Activity switch over one card each. Everything is computed from the visits.
struct AwardsView: View {
    let catalog: Catalog
    @Environment(AppSettings.self) private var settings
    @Environment(AppRouter.self) private var router
    @Query private var entities: [VisitEntity]
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var snapshot: AwardsSnapshot?
    private enum Segment: String, CaseIterable { case awards = "Badges", progress = "Progress", activity = "Activity" }
    // New key: older stored values (Progress / Medals / Awards) are dropped, so everyone starts on the Badges segment.
    @AppStorage("awards.segment.v3") private var segment: Segment = .awards

    var body: some View {
        let home = settings.homeCountry(in: catalog)
        let visits = resolvedVisits(entities)
        let target = settings.scopeTarget(in: catalog)
        let input = AwardsSnapshot.Input(scope: target.scope, home: home, progressHome: target.home, keys: Set(visits.values.map(\.key)))
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if dynamicTypeSize >= .accessibility1 {
                        segmentPicker.pickerStyle(.menu)
                    } else {
                        segmentPicker.pickerStyle(.segmented)
                    }
                    // The only segment that follows the scope; medals and activity always cover all countries.
                    if segment == .progress { ScopeSwitcher(catalog: catalog) }
                    if let snapshot {
                        switch segment {
                        case .progress: progressCard(snapshot, home: home, hasVisits: !visits.isEmpty)
                        case .awards: medalsCard(snapshot).accessibilityHint("Includes all countries")
                        case .activity: journalCard(snapshot).accessibilityHint("Includes all countries")
                        }
                    } else {
                        LoadingRow()
                    }
                }
                .opacity(snapshot.map { $0.input == input } ?? true ? 1 : 0.6)
                .padding(.horizontal, ScreenTitle.horizontalPadding).padding(.top, 4).padding(.bottom, 24)
            }
            // Each segment starts at the top.
            .id(segment)
            .background(Theme.canvas)
            .screenHeader("Awards & Progress")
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
    }

    // MARK: Cards

    /// A boxed section; the segment control above it already names it.
    private func card<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 14) { content() }
            .padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 18))
    }

    /// The one empty state of all three segments: centred in the available height, quiet colours.
    private func emptyState(_ title: String, _ text: String, symbol: String) -> some View {
        EmptyStateView(title: title, message: text, systemImage: symbol)
            .frame(maxWidth: .infinity)
            .containerRelativeFrame(.vertical, alignment: .center) { height, _ in height * 0.55 }
    }

    private var segmentPicker: some View {
        Picker("Awards section", selection: $segment) {
            ForEach(Segment.allCases, id: \.self) { Text($0.rawValue).tag($0) }
        }
    }

    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 12, alignment: .top), count: dynamicTypeSize >= .accessibility1 ? 2 : 3)
    }

    /// One flat grid: earned medals first (series order, date order within a series), the dashed next medals last.
    private func medalsCard(_ snap: AwardsSnapshot) -> some View {
        // Only series with at least one earned badge appear: their badges, then the single dashed next one.
        let shown = snap.awards.filter { !$0.earned.isEmpty }
        let medals = shown.flatMap(\.earned) + shown.compactMap(\.next)
        return Group {
            if medals.isEmpty {
                emptyState("No badges yet", "Mark a place as visited to earn your first badge.\n\nCollect badges for national parks, heritage sites, castles, lighthouses, mountains, caves, beaches, airports and more.", symbol: "rosette")
            } else {
                card {
                    LazyVGrid(columns: columns, spacing: 16) {
                        ForEach(medals) { MedalCell(award: $0) }
                    }
                }
            }
        }
    }

    private func progressCard(_ snap: AwardsSnapshot, home: String, hasVisits: Bool) -> some View {
        let rings = snap.groups.filter { $0.isListed && $0.visited >= 1 }
        return Group {
            if rings.isEmpty {
                emptyState(hasVisits && snap.input.scope != .global ? "Nothing visited here yet" : "No progress yet",
                           "Mark places as visited and your categories fill up here.", symbol: "chart.pie")
            } else {
                card { RingGrid(columns: dynamicTypeSize >= .accessibility1 ? 2 : 3, spacing: 14) {
                    ForEach(rings, id: \.group) { progress in
                        Button { router.openInExplore(progress.group, scope: snap.input.scope, home: snap.input.progressHome) } label: {
                            RingCell(progress: progress)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("\(progress.group.title), \(progress.visited) of \(progress.total) visited")
                        .accessibilityHint("Opens in Explore")
                    }
                } }
            }
        }
    }

    private func journalCard(_ snap: AwardsSnapshot) -> some View {
        Group {
            if snap.months.isEmpty {
                emptyState("No activity yet", "Visits, new countries and badges show up here, newest first.", symbol: "clock.arrow.circlepath")
            } else {
                card { LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(snap.months) { month in
                        Text(month.title).font(.footnote.weight(.semibold)).textCase(.uppercase).tracking(0.6)
                            .foregroundStyle(Theme.slate).padding(.top, 12).padding(.bottom, 4)
                            .accessibilityAddTraits(.isHeader)
                        ForEach(month.events) { JournalRow(event: $0, catalog: catalog) }
                    }
                } }
            }
        }
    }
}

// MARK: Medals

private func dateText(_ date: Date) -> String {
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

private struct JournalRow: View {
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
            if event.checkedIn {
                Image(systemName: "location.fill").font(.caption).foregroundStyle(Theme.slate).accessibilityLabel("checked in")
            }
            Text(dateText(event.date)).font(.caption).foregroundStyle(Theme.slate)
        }
        .padding(.vertical, 6).frame(minHeight: 44).contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

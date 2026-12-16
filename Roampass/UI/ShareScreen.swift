import SwiftUI

/// What the share carousel shows for one visited-places state, built from the Awards snapshot and the visits. Light cards only.
struct ShareCardModels {
    let kinds: [ShareCardKind]
    let interests: ShareCardInterests?
    let medals: ShareCardMedals?
    let countries: ShareCardCountries
    let regions: [ShareRegion: ShareCardRegions]
    let counts: ShareCaptionCounts
    let regionCounts: [ShareRegion: (visited: Int, total: Int)]

    init(snapshot: AwardsSnapshot, visits: [String: Visit], catalog: Catalog, home: String) {
        let g = OutlineGeometry.shared
        var places = 0
        var countryCodes = Set<String>()
        var byCountry: [String: Int] = [:]
        for v in visits.values {
            guard let p = catalog.place(id: v.placeID), !p.retired else { continue }
            places += 1
            if let c = p.primaryCountry(home: home) { countryCodes.insert(c.uppercased()) }
            for c in Set(p.countryCodes.map { $0.uppercased() }) { byCountry[c, default: 0] += 1 }
        }

        // Interest rings: the groups of the award interests (not the five base groups).
        let rings = snapshot.groups.filter { $0.group.interest != nil }.map {
            ShareRingInput(id: $0.group.rawValue, title: $0.group.title, visited: $0.visited, total: $0.total)
        }
        let ringSel = ShareCards.interestRings(rings, limit: ShareCards.maxStoryRings)  // the Feed art view shows the first 8 of these

        // Earned awards: every series plus the collection medals.
        var earned: [Award] = snapshot.awards.flatMap(\.earned)
        earned += snapshot.collections.flatMap(\.earned)
        let byID = Dictionary(earned.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        let medalInputs = earned.map { ShareMedalInput(id: $0.id, level: $0.level, isCompletion: $0.isCompletion, earnedDate: $0.earnedAt) }
        let medalSel = ShareCards.medals(medalInputs)

        kinds = ShareCards.available(interestGroups: rings, earnedAwards: medalInputs, visitedCountries: countryCodes.count,
                                     visitsByCountry: byCountry, totalVisits: places)

        interests = ringSel.map { sel in
            ShareCardInterests(places: places, countries: countryCodes.count, rings: sel.map { r in
                let group = PlaceGroup(rawValue: r.id)
                return ShareCardInterestRing(id: r.id, title: r.title, symbol: group?.symbol ?? "mappin",
                                             tint: group.map(Theme.color(for:)) ?? Theme.accent, visited: r.visited, total: r.total)
            })
        }
        medals = medalSel.map { sel in
            ShareCardMedals(earnedCount: sel.earnedCount, places: places, countries: countryCodes.count, medals: sel.medals.compactMap { m in
                guard let a = byID[m.id] else { return nil }
                var outline: OutlineShape?
                if a.series == .collection, !a.isCompletion, let (c, key) = a.collectionParts,
                   let item = snapshot.collections.first(where: { $0.collection == c })?.items.first(where: { $0.key == key }) {
                    outline = c.itemShape(item, g)
                }
                return ShareCardMedal(id: a.id, title: a.title, symbol: a.symbol, tint: a.tint, level: a.level,
                                      isCompletion: a.isCompletion, outline: outline)
            })
        }

        // Continents of the visited countries.
        let visitedContinents = Set(countryCodes.compactMap { Continent.of(countryCode: $0) })
        let names: [(Continent, String, Color)] = [
            (.europe, "Europe", Theme.collectionEurope), (.northAmerica, "North America", Theme.collectionNorthAmerica),
            (.asia, "Asia", Theme.collectionAsia), (.africa, "Africa", Theme.collectionAfrica),
            (.southAmerica, "South America", Theme.collectionSouthAmerica), (.oceania, "Oceania", Theme.collectionOceania),
        ]
        countries = ShareCardCountries(countries: countryCodes.count, countriesTotal: UNMembers.codes.count, continents: names.map {
            ShareCardContinent(id: $0.0.rawValue, title: $0.1, outline: g?.continent($0.0.rawValue), tint: $0.2,
                               visited: visitedContinents.contains($0.0))
        })

        var regionCards: [ShareRegion: ShareCardRegions] = [:]
        var regionCounts: [ShareRegion: (Int, Int)] = [:]
        for region in ShareRegion.allCases {
            if region.isContinentAtlas {
                // A continent atlas: every catalog country of the continent is a tile (also those without an outline), sorted by name
                // for drawing; the counts come from the same tiles, so the caption matches the card.
                guard let atlas = ShareCards.continentAtlas(region, catalogCountryCodes: catalog.countries.map(\.countryCode), visitsByCountry: byCountry)
                else { continue }
                let names = Dictionary(catalog.countries.map { ($0.countryCode.uppercased(), $0.name) }, uniquingKeysWith: { a, _ in a })
                let tiles = atlas.tiles.map { ShareCardCountryTile(code: $0.code, name: names[$0.code] ?? $0.code, visited: $0.visited) }
                    .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
                regionCards[region] = .europe(countries: tiles, geometry: g)
                regionCounts[region] = (atlas.visited, atlas.total)
                continue
            }
            let id: CollectionID = region == .usStates ? .us : region == .canada ? .canada : .australia
            guard let col = snapshot.collections.first(where: { $0.collection == id }) else { continue }
            let title = region == .usStates ? "United States" : region == .canada ? "Canada" : "Australia"
            let unit = region == .usStates ? "states" : region == .canada ? "Canadian provinces and territories" : "Australian states and territories"
            regionCards[region] = ShareCardRegions(title: title, unit: unit, tint: id.tint, visited: col.visited, total: col.total,
                                                   regions: col.items.map { ShareCardRegion(id: $0.name, outline: id.itemShape($0, g), visited: $0.earnedAt != nil) })
            regionCounts[region] = (col.visited, col.total)
        }
        regions = regionCards
        self.regionCounts = regionCounts
        counts = ShareCaptionCounts(places: places, countries: countryCodes.count, badges: medalSel?.earnedCount ?? 0,
                                    interests: rings.filter { $0.visited > 0 }.count)
    }

    func caption(_ kind: ShareCardKind) -> String {
        var c = counts
        if case .regions(let r) = kind, let rc = regionCounts[r] { c.regionVisited = rc.visited; c.regionTotal = rc.total }
        return ShareCaption.text(kind: kind, counts: c, appStoreURL: AppInfo.appStoreURL)
    }

    @ViewBuilder func card(_ kind: ShareCardKind, format: ShareCardFormat = .feed4x5) -> some View {
        switch kind {
        case .interests: if let interests { ShareCardInterestsView(data: interests, style: .light, format: format) }
        case .medals: if let medals { ShareCardMedalsView(data: medals, style: .light, format: format) }
        case .countries: ShareCardCountriesView(data: countries, style: .light, format: format)
        case .regions(let r): if let d = regions[r] { ShareCardRegionsView(data: d, style: .light, format: format) }
        }
    }
}

extension ShareCardFormat {
    /// AppStorage key of the chosen format, shared by every share screen.
    static let storageKey = "share.format.v1"
    var storedValue: String { self == .story9x16 ? "story" : "feed" }
    init(storedValue: String?) { self = storedValue == "story" ? .story9x16 : .feed4x5 }
    var title: String { self == .story9x16 ? "Story 9:16" : "Feed 4:5" }
}

/// The warm closing line above the bottom controls of every share screen.
struct ShareInviteLine: View {
    var body: some View {
        Text("Share your adventures, and tell a friend about this beautiful app!")
            .font(Theme.rounded(.subheadline, weight: .medium)).foregroundStyle(Theme.slate)
            .multilineTextAlignment(.center).lineLimit(3).fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity).padding(.horizontal, ScreenTitle.horizontalPadding)
    }
}

/// The two-segment "Feed 4:5 | Story 9:16" control.
struct ShareFormatPicker: View {
    @Binding var storedFormat: String
    var body: some View {
        Picker("Format", selection: $storedFormat) {
            ForEach(ShareCardFormat.allCases, id: \.self) { Text($0.title).tag($0.storedValue) }
        }
        .pickerStyle(.segmented)
        .accessibilityHint("Chooses the card shape: feed post or story")
    }
}

/// The Share sheet of Awards & Progress: a swipeable carousel of the available cards and a Share button that renders the shown card
/// at 1080 x 1350 px (scale 1) and shares it with its caption. Local only: no network, no analytics.
struct ShareScreen: View {
    let models: ShareCardModels
    @Environment(\.dismiss) private var dismiss
    @State private var pageID: Int? = 0
    private var page: Int { pageID ?? 0 }
    @AppStorage(ShareCardFormat.storageKey) private var storedFormat = ShareCardFormat.feed4x5.storedValue
    private var format: ShareCardFormat { ShareCardFormat(storedValue: storedFormat) }
    @State private var image: UIImage?
    /// A render for the chosen card and format is running; the previous image stays until it is ready.
    @State private var rendering = false

    private var kind: ShareCardKind? { models.kinds.indices.contains(page) ? models.kinds[page] : nil }

    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                // A native paging ScrollView with a box of fixed height (the space left above the controls): the container never changes
                // size when the format changes, only the card inside it is fitted to the box, so there is no frame without a card.
                GeometryReader { geo in
                    let boxHeight = max(200, geo.size.height - 28)
                    VStack(spacing: 10) {
                        ScrollView(.horizontal) {
                            LazyHStack(spacing: 0) {
                                ForEach(Array(models.kinds.enumerated()), id: \.offset) { i, k in
                                    GeometryReader { box in
                                        let size = format.size
                                        let scale = min(box.size.width / size.width, box.size.height / size.height)
                                        models.card(k, format: format)
                                            .frame(width: size.width, height: size.height)
                                            .scaleEffect(scale, anchor: .topLeading)
                                            .frame(width: size.width * scale, height: size.height * scale, alignment: .topLeading)
                                            .clipShape(RoundedRectangle(cornerRadius: 12))
                                            .shadow(color: .black.opacity(0.18), radius: 8, y: 3)
                                            .frame(width: box.size.width, height: box.size.height)
                                    }
                                    .padding(.horizontal, 24)
                                    .frame(height: boxHeight)
                                    .containerRelativeFrame(.horizontal)
                                    .id(i)
                                    .accessibilityElement(children: .ignore)
                                    .accessibilityLabel(Self.label(k))
                                }
                            }
                            .scrollTargetLayout()
                        }
                        .scrollTargetBehavior(.paging)
                        .scrollPosition(id: $pageID)
                        .scrollIndicators(.hidden)
                        if models.kinds.count > 1 {
                            HStack(spacing: 7) {
                                ForEach(0..<models.kinds.count, id: \.self) { i in
                                    Circle().fill(i == page ? Theme.accent : Theme.line).frame(width: 7, height: 7)
                                }
                            }
                            .accessibilityHidden(true)
                        }
                    }
                    .frame(width: geo.size.width, height: geo.size.height, alignment: .center)
                    .animation(.easeInOut(duration: 0.25), value: storedFormat)
                }

                ShareInviteLine()
                ShareFormatPicker(storedFormat: $storedFormat).padding(.horizontal, ScreenTitle.horizontalPadding)
                if let kind, let image {
                    Button { SharePresenter.present(PlaceShareItems(image: image, caption: models.caption(kind), title: "Roampass")) } label: {
                        Label("Share", systemImage: "square.and.arrow.up").placeAction(.primary)
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, ScreenTitle.horizontalPadding)
                    .disabled(rendering).opacity(rendering ? 0.6 : 1)
                } else {
                    Label("Preparing card", systemImage: "square.and.arrow.up").placeAction(.primary).opacity(0.5).padding(.horizontal, ScreenTitle.horizontalPadding)
                }
            }
            .padding(.bottom, ScreenTitle.bottomPadding)
            .background(Theme.canvas)
            .navigationTitle("Share").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
            .task(id: "\(page)|\(storedFormat)") {
                // Let the new preview lay out first: the render below runs on the main actor and must never delay the swap.
                try? await Task.sleep(for: .milliseconds(60))
                guard !Task.isCancelled else { return }
                render()
            }
        }
    }

    private static func label(_ kind: ShareCardKind) -> String {
        switch kind {
        case .interests: "Interests card"
        case .medals: "Badges card"
        case .countries: "Countries card"
        case .regions(let r): r == .usStates ? "US states card" : r == .canada ? "Canada card" : r == .australia ? "Australia card" : "Europe card"
        }
    }

    /// 1080 x 1350 (feed) or 1080 x 1920 (story) px, scale 1, PNG image, rendered locally.
    private func render() {
        guard let kind else { image = nil; return }
        rendering = true
        defer { rendering = false }
        let renderer = ImageRenderer(content: models.card(kind, format: format)
            .frame(width: format.size.width, height: format.size.height)
            .environment(\.colorScheme, .light))
        renderer.scale = 1
        renderer.proposedSize = ProposedViewSize(format.size)
        guard let data = renderer.uiImage?.pngData() else { return }
        image = UIImage(data: data)
    }
}

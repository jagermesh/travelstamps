import SwiftUI

/// The welcome tour shown once on the first launch (and again from Settings > Welcome tour): five swipeable pages, each with a small
/// picture built from the app's own views and one short sentence. It asks for nothing: no subscription, no permission, no account.
/// "Seen" is a plain local flag in `UserDefaults.standard` (never mirrored to iCloud, see `Onboarding.seenKey`).
enum Onboarding {
    static let seenKey = "onboarding.seen.v1"

    /// True when the tour should open by itself at launch: not seen yet, and never in a demo / screenshot run.
    /// DEBUG: `-RoampassShowOnboarding YES` forces it (also in a demo run).
    static func shouldAutoShow() -> Bool {
        #if DEBUG
        if UserDefaults.standard.bool(forKey: "RoampassShowOnboarding") { return true }
        if DemoData.isRequested { return false }
        #endif
        return !UserDefaults.standard.bool(forKey: seenKey)
    }

    static func markSeen() { UserDefaults.standard.set(true, forKey: seenKey) }
}

/// Real featured places with bundled art for the pictures of the tour (the same ones on every page that shows places).
private enum OnboardingPlaces {
    static func pick(_ catalog: Catalog, count: Int = 3) -> [Place] {
        catalog.popular(in: .global, homeCountry: "US", kind: nil, limit: 24, excluding: [])
            .filter { BundledPlaceArt.url(for: $0) != nil }
            .prefix(count).map { $0 }
    }

    static func location(_ place: Place, catalog: Catalog) -> String {
        let country = place.countryCodes.first.flatMap { catalog.profile(for: $0)?.name }
        return [place.region, country].compactMap { $0 }.joined(separator: ", ")
    }

    /// The place picture as a bitmap (decoded off the main thread, 900 px) for the share cards.
    static func image(_ place: Place) async -> UIImage? {
        guard let url = BundledPlaceArt.url(for: place) else { return nil }
        return await Task.detached(priority: .userInitiated) { () -> UIImage? in
            guard let src = CGImageSourceCreateWithURL(url as CFURL, nil),
                  let cg = CGImageSourceCreateThumbnailAtIndex(src, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true,
                                                                       kCGImageSourceThumbnailMaxPixelSize: 900,
                                                                       kCGImageSourceCreateThumbnailWithTransform: true] as CFDictionary)
            else { return nil }
            return UIImage(cgImage: cg)
        }.value
    }
}

struct OnboardingView: View {
    let catalog: Catalog
    let onFinish: () -> Void
    @State private var page = 0
    @State private var places: [Place] = []
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var scheme
    /// Height reserved under the picture for the title and the sentence; grows with Dynamic Type so the picture gives way.
    @ScaledMetric(relativeTo: .body) private var textReserve: CGFloat = 124

    private struct Page: Identifiable {
        let id: Int
        let title: String
        let text: String
    }

    private static let pages: [Page] = [
        Page(id: 0, title: "Explore places worldwide", text: "Search parks, landmarks and film locations anywhere."),
        Page(id: 1, title: "See them on the map", text: "Category icons and clusters show where to go, and your visited places stand out."),
        Page(id: 2, title: "Collect stamps", text: "Every place you mark gets its own round stamp."),
        Page(id: 3, title: "Earn badges, fill the rings", text: "Badges and a ring for every category show your progress."),
        Page(id: 4, title: "Share with friends", text: "Turn your journey into cards to send to friends.")
    ]

    /// The clear gap between the header row (wordmark, Skip) and the picture panel.
    private static let topGap: CGFloat = 22

    private var isLast: Bool { page == Self.pages.count - 1 }

    var body: some View {
        VStack(spacing: 0) {
            // Branded header: the Roampass wordmark as the share cards carry it, Skip at the right.
            ZStack {
                Image(scheme == .dark ? "WordmarkCream" : "WordmarkDark").resizable().scaledToFit()
                    .frame(width: 126, height: 126 * 365 / 1200).accessibilityHidden(true)
                HStack {
                    Spacer()
                    Button("Skip") { onFinish() }
                        .font(Theme.rounded(.body, weight: .semibold)).foregroundStyle(Theme.accent)
                        .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                        .accessibilityHint("Closes the welcome tour")
                }
            }
            .padding(.horizontal, ScreenTitle.horizontalPadding)

            GeometryReader { geo in
                TabView(selection: $page) {
                    ForEach(Self.pages) { p in
                        ScrollView {
                            VStack(spacing: 14) {
                                picture(p.id)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: max(240, geo.size.height - Self.topGap - textReserve - 14))
                                    .background(Theme.surface, in: RoundedRectangle(cornerRadius: ScreenMetrics.cardRadius, style: .continuous))
                                    .overlay(RoundedRectangle(cornerRadius: ScreenMetrics.cardRadius, style: .continuous).strokeBorder(Theme.line, lineWidth: 0.5))
                                    .clipShape(RoundedRectangle(cornerRadius: ScreenMetrics.cardRadius, style: .continuous))
                                    .accessibilityHidden(true)
                                VStack(spacing: 6) {
                                    Text(p.title).font(Theme.rounded(.title2, weight: .bold)).foregroundStyle(Theme.ink)
                                        .accessibilityAddTraits(.isHeader)
                                    Text(p.text).font(Theme.rounded(.body)).foregroundStyle(Theme.slate)
                                }
                                .multilineTextAlignment(.center)
                                .fixedSize(horizontal: false, vertical: true)
                                .accessibilityElement(children: .combine)
                            }
                            .padding(.horizontal, 16).padding(.top, Self.topGap).padding(.bottom, 8)
                            .frame(maxWidth: .infinity, minHeight: geo.size.height, alignment: .top)
                        }
                        .scrollBounceBehavior(.basedOnSize)
                        .tag(p.id)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
            }

            VStack(spacing: 14) {
                HStack(spacing: 8) {
                    ForEach(Self.pages) { p in
                        Circle().fill(p.id == page ? Theme.accent : Theme.line).frame(width: 8, height: 8)
                    }
                }
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: page)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Page \(page + 1) of \(Self.pages.count)")
                .accessibilityAdjustableAction { direction in
                    switch direction {
                    case .increment: page = min(page + 1, Self.pages.count - 1)
                    case .decrement: page = max(page - 1, 0)
                    @unknown default: break
                    }
                }
                // Reserves its height on every page so nothing jumps; only the last page shows it.
                Button(action: onFinish) {
                    Text("Get started").font(Theme.rounded(.headline)).foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(Theme.buttonBlue, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
                .opacity(isLast ? 1 : 0).allowsHitTesting(isLast).accessibilityHidden(!isLast)
            }
            .padding(.horizontal, ScreenTitle.horizontalPadding).padding(.top, 8).padding(.bottom, 16)
        }
        .background(Theme.canvas.ignoresSafeArea())
        .onAppear { if places.isEmpty { places = OnboardingPlaces.pick(catalog) } }
    }

    @ViewBuilder private func picture(_ index: Int) -> some View {
        switch index {
        case 0: OnboardingExplorePicture(places: places, catalog: catalog)
        case 1: OnboardingMapPicture()
        case 2: OnboardingStampsPicture()
        case 3: OnboardingBadgesPicture()
        default: OnboardingSharePicture(places: places, catalog: catalog)
        }
    }
}

// MARK: pictures (static compositions of the app's own views; no live map, no screenshots)

/// Draws `content` at its nominal size and scales it uniformly to fit the frame with a margin (never clipped, never distorted).
private struct FitScaled<Content: View>: View {
    let nominal: CGSize
    var margin: CGFloat = 8
    @ViewBuilder let content: Content
    var body: some View {
        GeometryReader { geo in
            let scale = min(2, max(0.1, min((geo.size.width - 2 * margin) / nominal.width, (geo.size.height - 2 * margin) / nominal.height)))
            content
                .frame(width: nominal.width, height: nominal.height)
                .scaleEffect(scale)
                .position(x: geo.size.width / 2, y: geo.size.height / 2)
        }
    }
}

private struct OnboardingExplorePicture: View {
    let places: [Place]
    let catalog: Catalog
    private static let chips: [PlaceGroup] = [.nationalParks, .landmarks, .filmLocations]

    var body: some View {
        FitScaled(nominal: CGSize(width: 340, height: 470), margin: 18) {
            VStack(spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass").foregroundStyle(Theme.slate)
                    Text("Search places").foregroundStyle(Theme.slate)
                    Spacer()
                }
                .font(.subheadline).lineLimit(1)
                .padding(.horizontal, 12).frame(height: 40)
                .background(Theme.canvas, in: RoundedRectangle(cornerRadius: ScreenMetrics.controlRadius, style: .continuous))
                HStack(spacing: 6) {
                    ForEach(Self.chips, id: \.self) { g in
                        HStack(spacing: 4) {
                            SymbolIcon(g.symbol).font(.system(size: 12, weight: .semibold)).foregroundStyle(Theme.color(for: g))
                            Text(g.title).font(.caption.weight(.semibold)).foregroundStyle(Theme.ink).lineLimit(1)
                        }
                        .padding(.horizontal, 9).frame(height: 30)
                        .background(Theme.canvas, in: Capsule())
                    }
                    Spacer(minLength: 0)
                }
                ForEach(places) { place in
                    HStack(spacing: 12) {
                        PlaceArtwork(place: place, visit: nil, style: .card)
                            .frame(width: 132, height: 104)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        VStack(alignment: .leading, spacing: 4) {
                            Text(place.name).font(.subheadline.weight(.bold)).foregroundStyle(Theme.ink).lineLimit(3)
                            Text(OnboardingPlaces.location(place, catalog: catalog)).font(.caption).foregroundStyle(Theme.slate).lineLimit(2)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(8)
                    .background(Theme.canvas, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
            }
        }
    }
}

private struct OnboardingMapPicture: View {
    @Environment(\.colorScheme) private var scheme
    private struct Pin { let x: CGFloat; let y: CGFloat; let kind: Kind }
    private enum Kind { case category(PlaceGroup), cluster(String), visited }
    private static let pins: [Pin] = [
        Pin(x: 0.16, y: 0.30, kind: .category(.lighthouses)), Pin(x: 0.40, y: 0.22, kind: .cluster("12")),
        Pin(x: 0.72, y: 0.28, kind: .category(.filmLocations)), Pin(x: 0.88, y: 0.18, kind: .category(.castles)),
        Pin(x: 0.12, y: 0.55, kind: .cluster("5")), Pin(x: 0.30, y: 0.68, kind: .category(.mountains)),
        Pin(x: 0.52, y: 0.48, kind: .visited), Pin(x: 0.66, y: 0.58, kind: .category(.nationalParks)),
        Pin(x: 0.86, y: 0.50, kind: .cluster("24")), Pin(x: 0.44, y: 0.82, kind: .visited),
        Pin(x: 0.76, y: 0.78, kind: .category(.landmarks)), Pin(x: 0.20, y: 0.86, kind: .category(.lighthouses)),
        Pin(x: 0.62, y: 0.92, kind: .visited), Pin(x: 0.92, y: 0.88, kind: .category(.castles)),
        Pin(x: 0.34, y: 0.42, kind: .visited), Pin(x: 0.58, y: 0.14, kind: .category(.mountains))
    ]

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            ZStack {
                Theme.canvas
                // Muted water, coast and roads stand in for the map.
                Path { p in
                    p.move(to: CGPoint(x: 0, y: h * 0.74)); p.addCurve(to: CGPoint(x: w, y: h * 0.40), control1: CGPoint(x: w * 0.3, y: h * 0.52), control2: CGPoint(x: w * 0.6, y: h * 0.84))
                    p.move(to: CGPoint(x: w * 0.22, y: 0)); p.addCurve(to: CGPoint(x: w * 0.58, y: h), control1: CGPoint(x: w * 0.08, y: h * 0.42), control2: CGPoint(x: w * 0.66, y: h * 0.52))
                    p.move(to: CGPoint(x: 0, y: h * 0.2)); p.addCurve(to: CGPoint(x: w, y: h * 0.7), control1: CGPoint(x: w * 0.4, y: h * 0.1), control2: CGPoint(x: w * 0.7, y: h * 0.6))
                }
                .stroke(Theme.line, lineWidth: 7)
                Ellipse().fill(Theme.line.opacity(0.55)).frame(width: w * 0.42, height: h * 0.2).position(x: w * 0.8, y: h * 0.9)
                ForEach(Array(Self.pins.enumerated()), id: \.offset) { _, pin in
                    Image(uiImage: image(pin.kind)).position(x: w * pin.x, y: h * pin.y)
                }
                // The same chip row as the real map.
                VStack {
                    HStack(spacing: 6) {
                        ForEach([PlaceGroup.nationalParks, .castles, .filmLocations], id: \.self) { g in
                            HStack(spacing: 4) {
                                SymbolIcon(g.symbol).font(.system(size: 12, weight: .semibold)).foregroundStyle(Theme.color(for: g))
                                Text(g.title).font(.caption.weight(.semibold)).foregroundStyle(Theme.ink).lineLimit(1)
                            }
                            .padding(.horizontal, 9).frame(height: 30)
                            .background(.regularMaterial, in: Capsule())
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(10)
                    Spacer()
                }
            }
        }
    }

    private func image(_ kind: Kind) -> UIImage {
        switch kind {
        case .category(let g): return MarkerImages.category(group: g, selected: false, scheme: scheme)
        case .cluster(let t): return MarkerImages.bubble(text: t, visited: false, scheme: scheme)
        case .visited: return MarkerImages.pin(visited: true, selected: false, scheme: scheme)
        }
    }
}

private struct OnboardingStampsPicture: View {
    private static let date = Date(timeIntervalSince1970: 1_718_000_000)
    private struct Item { let name: String; let region: String?; let country: String; let symbol: VisaStampSymbol; let ink: PassportInk
        let x: CGFloat; let y: CGFloat; let angle: Double; let days: Double }
    private static let items: [Item] = [
        Item(name: "Blue Ridge", region: "Virginia", country: "United States", symbol: .mountain, ink: .blue, x: 98, y: 96, angle: -9, days: 0),
        Item(name: "Old Harbor", region: "Maine", country: "United States", symbol: .lighthouse, ink: .violet, x: 242, y: 126, angle: 7, days: 40),
        Item(name: "Castle Hill", region: "Wales", country: "United Kingdom", symbol: .castle, ink: .graphite, x: 112, y: 250, angle: 4, days: 90),
        Item(name: "Eiffel Tower", region: "Paris", country: "France", symbol: .eiffel, ink: .blue, x: 244, y: 282, angle: -6, days: 140),
        Item(name: "Opera House", region: "Sydney", country: "Australia", symbol: .sydneyOpera, ink: .violet, x: 92, y: 392, angle: -4, days: 200),
        Item(name: "Taj Mahal", region: "Agra", country: "India", symbol: .tajMahal, ink: .graphite, x: 236, y: 420, angle: 10, days: 260)
    ]

    var body: some View {
        ZStack {
            Theme.passportCream
            FitScaled(nominal: CGSize(width: 340, height: 516), margin: 14) {
                ZStack {
                    ForEach(Array(Self.items.enumerated()), id: \.offset) { _, it in
                        VisaStamp(placeName: it.name, region: it.region, country: it.country,
                                  date: Self.date.addingTimeInterval(it.days * 86_400), symbol: it.symbol, ink: it.ink,
                                  rotation: .degrees(it.angle), size: 160)
                            .position(x: it.x, y: it.y)
                    }
                }
            }
        }
        // A fixed light paper: the stamps keep their light-mode rendering in both appearances.
        .environment(\.colorScheme, .light)
    }
}

private struct OnboardingBadgesPicture: View {
    private static let earned = Date(timeIntervalSince1970: 1_718_000_000)
    private static let medals: [Award] = [
        Award(id: "places.1", series: .places, earnedAt: earned, progress: .init(current: 1, target: 1)),
        Award(id: "places.10", series: .places, earnedAt: earned, progress: .init(current: 10, target: 10)),
        Award(id: "countries.5", series: .countries, earnedAt: earned, progress: .init(current: 5, target: 5)),
        Award(id: "checkins.1", series: .checkIns, earnedAt: earned, progress: .init(current: 1, target: 1)),
        Award(id: "places.25", series: .places, earnedAt: nil, progress: .init(current: 12, target: 25)),
        Award(id: "countries.10", series: .countries, earnedAt: nil, progress: .init(current: 5, target: 10)),
        Award(id: "continents.europe", series: .continents, earnedAt: earned, progress: .init(current: 1, target: 1)),
        Award(id: "checkins.10", series: .checkIns, earnedAt: nil, progress: .init(current: 4, target: 10)),
        Award(id: "places.50", series: .places, earnedAt: nil, progress: .init(current: 12, target: 50))
    ]
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 8, alignment: .top), count: 3)

    var body: some View {
        FitScaled(nominal: CGSize(width: 330, height: 480), margin: 18) {
            VStack(spacing: 18) {
                LazyVGrid(columns: columns, spacing: 8) {
                    RingCell(progress: GroupProgress(group: .lighthouses, visited: 4, total: 10), small: true)
                    RingCell(progress: GroupProgress(group: .castles, visited: 7, total: 10), small: true)
                    RingCell(progress: GroupProgress(group: .mountains, visited: 2, total: 10), small: true)
                }
                Divider()
                LazyVGrid(columns: columns, spacing: 16) {
                    ForEach(Self.medals) { a in
                        VStack(spacing: 4) {
                            MedalArt(award: a, size: 64)
                            Text(a.title).font(.caption.weight(.semibold)).foregroundStyle(a.earnedAt == nil ? Theme.slate : Theme.ink)
                                .multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.8)
                        }
                        .frame(maxWidth: .infinity, alignment: .top)
                    }
                }
            }
        }
    }
}

private struct OnboardingSharePicture: View {
    let places: [Place]
    let catalog: Catalog
    @State private var images: [String: UIImage] = [:]

    var body: some View {
        // Real place share cards (picture, name, location, wordmark) scaled down and overlapped; the cards render light in both modes.
        FitScaled(nominal: CGSize(width: 340, height: 440), margin: 18) {
            ZStack {
                ForEach(Array(places.enumerated()), id: \.element.id) { i, place in
                    card(place)
                        .rotationEffect(.degrees(i == 0 ? 0 : (i == 1 ? -9 : 9)))
                        .offset(x: i == 0 ? 0 : (i == 1 ? -62 : 62), y: i == 0 ? 6 : (i == 1 ? 26 : 38))
                        .zIndex(i == 0 ? 3 : Double(2 - i))
                        .shadow(color: .black.opacity(0.28), radius: 6, y: 3)
                }
            }
        }
        .task(id: places.map(\.id)) {
            for p in places where images[p.id] == nil {
                if let img = await OnboardingPlaces.image(p) { images[p.id] = img }
            }
        }
    }

    private func card(_ place: Place) -> some View {
        let scale: CGFloat = 0.255
        let model = PlaceShareCard(name: place.name, location: OnboardingPlaces.location(place, catalog: catalog), summary: nil, textCredit: nil,
                                   interests: place.groups(enabled: Set(Interest.allCases), hiddenBase: []).prefix(6).map {
                                       PlaceShareInterest(id: $0.rawValue, title: $0.title, symbol: $0.symbol, tint: Theme.color(for: $0))
                                   },
                                   facts: [place.typeLabel], picture: images[place.id], fallbackTint: Theme.color(for: place.group))
        return PlaceShareCardView(card: model, visited: false)
            .frame(width: 1080, height: 1350)
            .scaleEffect(scale)
            .frame(width: 1080 * scale, height: 1350 * scale)
    }
}

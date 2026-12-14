import SwiftUI
import SwiftData

/// The Passport tab: a closed cover that opens into pages of visa stamps, one country per page group.
/// It lists every visited place, whatever its featured flag or the selected scope.
struct PassportView: View {
    let catalog: Catalog
    @Environment(AppSettings.self) private var settings
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Query private var entities: [VisitEntity]

    @State private var book: PassportBook?
    @State private var currentPage: String?

    var body: some View {
        let visits = resolvedVisits(entities)
        let keys = Set(visits.values.map(\.key))
        NavigationStack {
            VStack(spacing: 12) {
                PersistenceWarning(mode: settings.persistence)
                if let book {
                    // A full six-stamp page can be taller than the usable height on a small phone.
                    ScrollView(.vertical) {
                        bookContent(book, visits: visits)
                            .padding(.bottom, 10)
                    }
                } else {
                    LoadingRow()
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, ScreenTitle.horizontalPadding).padding(.top, 4).padding(.bottom, 12)
            .background(Theme.canvas)
            .screenHeader("My Passport")
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Place.self) { PlaceDetailView(place: $0, catalog: catalog) }
        }
        // Pages are rebuilt off-main whenever the set of visits (or a visit date) changes.
        .task(id: keys) {
            let catalog = catalog
            let list = Array(visits.values)
            let result = await Task.detached(priority: .userInitiated) {
                PassportPages.build(visits: list, catalog: catalog)
            }.value
            if !Task.isCancelled { book = result }
        }
    }

    @ViewBuilder
    private func bookContent(_ book: PassportBook, visits: [String: Visit]) -> some View {
        if !book.isUnlocked {
            // Locked: one empty page with the hint; a cover would only add a tap in front of an empty page.
            PassportLockedPage(remaining: book.remainingToUnlock)
                .frame(maxWidth: 520).padding(.top, 4)
                .frame(maxWidth: .infinity)
        } else {
            pager(book, visits: visits)
        }
    }

    private func pager(_ book: PassportBook, visits: [String: Visit]) -> some View {
        let pages = book.pages
        let current = pages.firstIndex { $0.id == currentPage } ?? 0
        return VStack(spacing: 12) {
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 0) {
                    ForEach(Array(pages.enumerated()), id: \.element.id) { index, page in
                        PassportPageView(page: page, number: index + 1, total: pages.count, catalog: catalog, visits: visits)
                            .padding(.horizontal, 4)
                            .containerRelativeFrame(.horizontal)
                            .id(page.id)
                            .scrollTransition(axis: .horizontal) { content, phase in
                                content
                                    .rotation3DEffect(.degrees(reduceMotion ? 0 : phase.value * -38), axis: (0, 1, 0),
                                                      anchor: phase.value > 0 ? .leading : .trailing, perspective: 0.45)
                                    .opacity(reduceMotion ? 1 : 1 - abs(phase.value) * 0.35)
                            }
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.paging)
            .scrollPosition(id: $currentPage)
            .frame(maxWidth: 520)
            .fixedSize(horizontal: false, vertical: true)
            pageIndicator(current: current, total: pages.count)
        }
        .onAppear { if currentPage == nil { currentPage = pages.first?.id } }
    }

    @ViewBuilder
    private func pageIndicator(current: Int, total: Int) -> some View {
        if total <= 7 {
            HStack(spacing: 7) {
                ForEach(0..<total, id: \.self) { i in
                    Circle().fill(i == current ? Theme.accent : Theme.line).frame(width: 7, height: 7)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Page \(current + 1) of \(total)")
        } else {
            Text("\(current + 1) / \(total)")
                .font(.footnote.monospacedDigit()).foregroundStyle(Theme.slate)
                .accessibilityLabel("Page \(current + 1) of \(total)")
        }
    }
}

/// Shared page chrome: paper, soft edge and shadow, tall enough for three rows of round impressions.
private struct PassportSheet<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        PassportPaper()
            .aspectRatio(5.0 / 8.0, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay { content }
            .shadow(color: .black.opacity(0.18), radius: 8, y: 3)
    }
}

private struct PassportPageView: View {
    let page: PassportPage
    let number: Int
    let total: Int
    let catalog: Catalog
    let visits: [String: Visit]
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let tone: PassportPaperTone = colorScheme == .dark ? .midnightBlue : .cream
        let places = page.placeIDs.compactMap { id in catalog.place(id: id).flatMap { p in visits[id].map { (p, $0) } } }
        PassportSheet {
            VStack(spacing: 6) {
                header(tone: tone)
                GeometryReader { geo in
                    slots(places, size: geo.size)
                }
            }
            .padding(.horizontal, 12).padding(.top, 16).padding(.bottom, 12)
        }
    }

    private func header(tone: PassportPaperTone) -> some View {
        let name = catalog.profile(for: page.countryCode)?.name ?? page.countryCode
        let suffix = page.countInCountry > 1 ? " \(page.indexInCountry)/\(page.countInCountry)" : ""
        let title = Text("\(Flag.emoji(page.countryCode)) \(name)\(suffix)")
        let counter = Text("Page \(number) of \(total)")
        // At large Dynamic Type the counter moves under the country instead of squeezing its name.
        return ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline) {
                title.lineLimit(1).accessibilityAddTraits(.isHeader)
                Spacer(minLength: 8)
                counter.lineLimit(1)
            }
            VStack(alignment: .leading, spacing: 2) {
                title.lineLimit(2).accessibilityAddTraits(.isHeader)
                counter.lineLimit(1)
            }
        }
        .font(.caption.weight(.medium))
        .foregroundStyle(tone.ink.opacity(0.7))
    }

    private func stampSide(slotWidth: CGFloat, slotHeight: CGFloat) -> CGFloat {
        let available = max(0, min(slotWidth, slotHeight) - 2)
        // Larger two-column pages take the 200 pt variant; narrow pages use 160 pt,
        // with proportional fitting only when necessary to keep all six stamps visible.
        return available >= VisaStamp.largeSize ? VisaStamp.largeSize : min(available, VisaStamp.standardSize)
    }

    private func slots(_ places: [(Place, Visit)], size: CGSize) -> some View {
        let slotW = size.width / 2, slotH = size.height / 3
        return ZStack(alignment: .topLeading) {
            ForEach(Array(places.enumerated()), id: \.element.0.id) { index, item in
                let (place, visit) = item
                let row = index / 2, col = index % 2
                let country = catalog.profile(for: page.countryCode)?.name ?? page.countryCode
                // A shared place (e.g. Niagara Falls) lists regions of several countries; they do not map to this page's country.
                let region = place.countryCodes.count == 1 ? place.allRegions.first : nil
                let side = stampSide(slotWidth: slotW, slotHeight: slotH)
                // Deterministic placement variation uses only the available margin.
                let hash = stableHash(place.id, salt: 23)
                let shiftX = (Double(hash % 9) - 4) / 4 * min(max(0, (slotW - side) / 2), 5)
                let shiftY = (Double((hash >> 8) % 9) - 4) / 4 * min(max(0, (slotH - side) / 2), 4)
                NavigationLink(value: place) {
                    VisaStamp(placeName: place.name, region: region, country: country, date: visit.visitedAt,
                              symbol: .forBiome(place.biome, subtype: place.subtype),
                              ink: .forCountry(page.countryCode),
                              rotation: VisaStamp.rotation(for: place.id, seed: visit.stampSeed), size: side)
                        .offset(x: shiftX, y: shiftY)
                        .frame(width: slotW, height: slotH)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(visit.visitedAt.map { "\(place.name), visited on \($0.formatted(date: .long, time: .omitted))" }
                                    ?? "\(place.name), visited, date unknown")
                .accessibilityAddTraits(.isButton)
                .offset(x: CGFloat(col) * slotW, y: CGFloat(row) * slotH)
            }
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading)
    }
}

/// Locked passport: an empty page with six ghost slots and the hint.
private struct PassportLockedPage: View {
    let remaining: Int
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let tone: PassportPaperTone = colorScheme == .dark ? .midnightBlue : .cream
        PassportSheet {
            VStack(spacing: 14) {
                GeometryReader { geo in
                    let slotW = geo.size.width / 2, slotH = geo.size.height / 3
                    ForEach(0..<6, id: \.self) { i in
                        let side = min(slotW, slotH) * 0.8
                        Circle()
                            .strokeBorder(tone.ink.opacity(0.28), style: StrokeStyle(lineWidth: 1.5, dash: [5, 5]))
                            .frame(width: side, height: side)
                            .frame(width: slotW, height: slotH)
                            .offset(x: CGFloat(i % 2) * slotW, y: CGFloat(i / 2) * slotH)
                    }
                }
                Text("Your passport fills up as you visit places. Mark \(remaining) more \(remaining == 1 ? "place" : "places") to start collecting stamps.")
                    .font(.subheadline).multilineTextAlignment(.center)
                    .foregroundStyle(tone.ink.opacity(0.85))
                    .padding(.horizontal, 8)
            }
            .padding(20)
        }
        .accessibilityElement(children: .combine)
    }
}

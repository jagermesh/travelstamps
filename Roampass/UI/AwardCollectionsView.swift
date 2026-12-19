import SwiftUI

extension CollectionID {
    var title: String {
        switch self {
        case .us: return "US States"
        case .canada: return "Canada"
        case .australia: return "Australia"
        case .europe: return "Europe"
        case .asia: return "Asia"
        case .africa: return "Africa"
        case .northAmerica: return "North America"
        case .southAmerica: return "South America"
        case .oceania: return "Oceania"
        }
    }

    var completionTitle: String {
        switch self {
        case .us: return "All US States Visited"
        case .canada: return "All Canada Provinces and Territories"
        case .australia: return "All Australia States and Territories"
        default: return "All \(title) Countries"
        }
    }

    /// What the items are, for the accessibility summary ("12 of 50 states visited").
    var itemNoun: String {
        switch self {
        case .us: return "states"
        case .canada: return "provinces and territories"
        case .australia: return "states and territories"
        default: return "countries"
        }
    }

    var tint: Color {
        switch self {
        case .us: return Theme.collectionUS
        case .canada: return Theme.collectionCanada
        case .australia: return Theme.collectionAustralia
        case .europe: return Theme.collectionEurope
        case .asia: return Theme.collectionAsia
        case .africa: return Theme.collectionAfrica
        case .northAmerica: return Theme.collectionNorthAmerica
        case .southAmerica: return Theme.collectionSouthAmerica
        case .oceania: return Theme.collectionOceania
        }
    }

    /// The outline of the whole collection: the country for the region collections, the continent for the others.
    func headerShape(_ g: OutlineGeometry?) -> OutlineShape? {
        guard let g else { return nil }
        if let code = regionCountry { return g.country(code) }
        return continent.flatMap { g.continent($0.rawValue) }
    }

    /// The outline of one item.
    func itemShape(_ item: CollectionItem, _ g: OutlineGeometry?) -> OutlineShape? {
        guard let g else { return nil }
        if let code = regionCountry { return g.subdivision(country: code, region: item.name) }
        return g.country(item.key)
    }
}

/// One collapsible collection of the Progress tab. Built lazily: the item grid exists only while expanded.
struct CollectionSection: View {
    let collection: AwardCollection
    let geometry: OutlineGeometry?
    let columns: [GridItem]
    let isExpanded: Bool
    let setExpanded: (Bool) -> Void

    var body: some View {
        let id = collection.collection
        let progress = collection.total == 0 ? 0 : Double(collection.visited) / Double(collection.total)
        let done = collection.completion.earnedAt != nil
        VStack(spacing: 0) {
            Color.clear.frame(height: 0).id("collection.\(id.rawValue)")
            Button { withAnimation(.easeInOut(duration: 0.2)) { setExpanded(!isExpanded) } } label: {
                HStack(spacing: 12) {
                    CollectionHeaderOutline(shape: id.headerShape(geometry), progress: progress, tint: id.tint)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(id.title).font(.headline).foregroundStyle(Theme.ink)
                        Text("\(collection.visited) of \(collection.total)").font(.caption).foregroundStyle(Theme.slate).monospacedDigit()
                        ProgressView(value: progress).tint(id.tint).scaleEffect(x: 1, y: 0.6, anchor: .center)
                    }
                    if done { BadgeSeal(earned: true, size: 28) }
                    Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Theme.slate)
                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
                }
                .padding(16).frame(minHeight: 44).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(id.title), \(collection.visited) of \(collection.total) \(id.itemNoun) visited, \(isExpanded ? "expanded" : "collapsed")")
            .accessibilityAddTraits(.isButton)
            if isExpanded {
                LazyVGrid(columns: columns, spacing: 16) {
                    MedalCell(award: collection.completion)
                    ForEach(collection.items, id: \.key) { CollectionItemCell(item: $0, collection: id, geometry: geometry) }
                }
                .padding(.horizontal, 10).padding(.bottom, 16)
            }
        }
    }
}

private struct CollectionItemCell: View {
    let item: CollectionItem
    let collection: CollectionID
    let geometry: OutlineGeometry?
    @Environment(BadgeDetailPresenter.self) private var presenter: BadgeDetailPresenter?
    @State private var showingDetail = false
    @ScaledMetric(relativeTo: .body) private var scaledSize: CGFloat = 88
    /// The same size as the main badge medals (`MedalCell`), so the "All ..." medal and the items match.
    private var size: CGFloat { min(scaledSize, 104) }

    private func detail(shape: OutlineShape?, earned: Bool) -> some View {
        BadgeDetailContent(title: item.name,
                           status: earned ? "Visited \(item.earnedAt!.formatted(date: .long, time: .omitted))" : "Not visited yet",
                           meaning: "Visit a place in \(item.name).", shareable: earned) {
            StyledOutlineMedal(shape: shape, earned: earned, tint: collection.tint, size: $0)
        }
    }

    var body: some View {
        let earned = item.earnedAt != nil
        let status = item.earnedAt.map { "Visited \(dateText($0))" } ?? "Not visited yet"
        let shape = collection.itemShape(item, geometry)
        Button { if let presenter { presenter.show(id: "\(collection.rawValue).\(item.key)") { detail(shape: shape, earned: earned) } } else { showingDetail = true } } label: {
            VStack(spacing: 6) {
                StyledOutlineMedal(shape: shape, earned: earned, tint: collection.tint, size: size)
                Text(item.name).font(.footnote.weight(.medium)).foregroundStyle(earned ? Theme.ink : Theme.slate)
                    .multilineTextAlignment(.center).lineLimit(nil).fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(item.name), \(status.lowercased())")
        .accessibilityHint("Double tap for details")
        .accessibilityAddTraits(.isButton)
        .sheet(isPresented: $showingDetail) {
            detail(shape: shape, earned: earned)
            .presentationDetents([.fraction(0.8), .large]).presentationDragIndicator(.visible)
        }
    }
}

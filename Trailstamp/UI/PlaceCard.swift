import SwiftUI

/// Artwork-forward cards use the same complete illustration whether visited or not.
struct PlaceCard: View {
    let place: Place
    /// Precomputed country names, so the card does no catalog lookups in `body`.
    let country: String
    let visit: Visit?

    var body: some View {
        NavigationLink(value: place) {
            VStack(alignment: .leading, spacing: 0) {
                PlaceArtwork(place: place, visit: visit, style: .card)
                    .aspectRatio(16.0 / 9.0, contentMode: .fit)
                VStack(alignment: .leading, spacing: 5) {
                    Text(place.typeLabel.uppercased())
                        .font(.caption2.weight(.bold)).tracking(0.8)
                        .foregroundStyle(place.typeColor)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(place.name)
                        .font(.title2.bold())
                        .foregroundStyle(Theme.ink)
                        
                        .fixedSize(horizontal: false, vertical: true)
                    Text(country)
                        .font(.caption).foregroundStyle(Theme.slate)
                        .lineLimit(1).truncationMode(.tail)
                        .fixedSize(horizontal: false, vertical: true)
                    if let visit {
                        Text(visit.visitedAt.map { $0.formatted(.dateTime.month(.abbreviated).year()) } ?? "Date unknown")
                            .font(.caption2).foregroundStyle(Theme.slate)
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 20))
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .overlay { RoundedRectangle(cornerRadius: 20).strokeBorder(Theme.line, lineWidth: 0.7) }
            .contentShape(RoundedRectangle(cornerRadius: 20))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
        .accessibilityAddTraits(.isButton)
    }

    private var accessibilityText: String {
        let location = country
        guard let visit else { return "\(place.name), \(location), not visited yet" }
        if let d = visit.visitedAt { return "\(place.name), \(location), visited \(d.formatted(.dateTime.month(.wide).year()))" }
        return "\(place.name), \(location), visited, date unknown"
    }
}

/// Every place card occupies the full available content width at every size class.
struct PlaceList: View {
    let places: [Place]
    let visits: [String: Visit]
    let catalog: Catalog

    var body: some View {
        LazyVStack(alignment: .leading, spacing: 16) {
            ForEach(places) { place in
                PlaceCard(place: place, country: place.locationLine(in: catalog), visit: visits[place.id])
                    .frame(maxWidth: .infinity)
            }
        }
    }
}

/// Small category emblem used in the Home directory, never as a substitute for place art.
struct GroupEmblem: View {
    let kind: PlaceKind
    private var biome: Biome {
        switch kind {
        case .national: return .mountain
        case .regional: return .forest
        case .protected: return .lake
        case .landmark: return .monument
        }
    }

    var body: some View {
        BiomeGlyph(biome: biome, color: Theme.color(for: kind))
            .padding(8).frame(width: 40, height: 40)
            .background(Theme.color(for: kind).opacity(0.13), in: RoundedRectangle(cornerRadius: 12))
    }
}

/// A postcard is independent of the collected stamp. No dimming or "Not yet" badge.
struct PlaceArtwork: View {
    enum Style { case card, hero }
    let place: Place
    let visit: Visit?
    let style: Style
    @Environment(\.displayScale) private var displayScale
    @State private var warmedKey = ""

    var body: some View {
        // Every place image goes through `BundledPlaceArt`. The bitmap is decoded off the main thread first;
        // until it is cached a plain placeholder shows, so `body` only ever does cache hits.
        GeometryReader { geo in
            let key = "\(place.id)|\(BundledPlaceArt.maxPixels(area: geo.size, displayScale: displayScale))"
            Group {
                if warmedKey == key || BundledPlaceArt.isReady(place, area: geo.size, displayScale: displayScale) {
                    StickerScene(place: place)
                } else {
                    Theme.line
                }
            }
            .task(id: key) {
                guard warmedKey != key else { return }
                await BundledPlaceArt.warm(place, area: geo.size, displayScale: displayScale)
                warmedKey = key
            }
        }
            .overlay(alignment: .topTrailing) {
                if visit != nil && style == .card {
                    Label("Visited", systemImage: "checkmark")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(Theme.paper)
                        .padding(.horizontal, 9).padding(.vertical, 6)
                        .background(Theme.artEvergreen, in: Capsule())
                        .padding(10)
                        .accessibilityHidden(true)
                }
            }
    }
}

/// Simple wrapping row for chips.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        arrange(proposal.width ?? 320, subviews).size
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (i, f) in arrange(bounds.width, subviews).frames.enumerated() {
            subviews[i].place(at: CGPoint(x: bounds.minX + f.minX, y: bounds.minY + f.minY), proposal: ProposedViewSize(f.size))
        }
    }
    private func arrange(_ width: CGFloat, _ subviews: Subviews) -> (frames: [CGRect], size: CGSize) {
        var frames: [CGRect] = [], x: CGFloat = 0, y: CGFloat = 0, rowH: CGFloat = 0, maxW: CGFloat = 0
        for v in subviews {
            let sz = v.sizeThatFits(ProposedViewSize(width: width, height: nil))
            if x > 0 && x + sz.width > width { x = 0; y += rowH + spacing; rowH = 0 }
            frames.append(CGRect(origin: CGPoint(x: x, y: y), size: sz))
            x += sz.width + spacing; rowH = max(rowH, sz.height); maxW = max(maxW, x - spacing)
        }
        return (frames, CGSize(width: maxW, height: y + rowH))
    }
}


// Match corresponding text rows across a grid or shelf. Accessible text sizes can expand.
extension View {
    @ViewBuilder func reservedCardLines(_ lines: Int, compact: Bool) -> some View {
        if compact {
            self.lineLimit(lines, reservesSpace: true)
        } else {
            self.lineLimit(nil)
        }
    }
}

import SwiftUI

/// The one place card used on Dashboard, Search and group screens: wide artwork, name, caption.
/// Visited places carry their real stamp on the artwork; others are slightly muted with a "Not yet" tag.
struct PlaceCard: View {
    let place: Place
    let catalog: Catalog
    let visit: Visit?

    private var accessibilityText: String {
        guard let visit else { return "\(place.name), \(place.countryNames(in: catalog)), not visited yet" }
        if let d = visit.visitedAt { return "\(place.name), visited \(d.formatted(.dateTime.month(.wide).year()))" }
        return "\(place.name), visited, date unknown"
    }

    private var caption: String {
        let flag = place.countryCodes.first.map(Flag.emoji) ?? ""
        let sub = place.subtype.replacingOccurrences(of: "_", with: " ").capitalized
        let names = place.countryNames(in: catalog)
        return [flag + " " + names, sub].filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }.joined(separator: " · ")
    }

    var body: some View {
        NavigationLink(value: place) {
            VStack(alignment: .leading, spacing: 8) {
                artwork
                VStack(alignment: .leading, spacing: 2) {
                    Text(place.name)
                        .font(Theme.rounded(.subheadline, weight: .semibold)).foregroundStyle(Theme.ink)
                        .lineLimit(2, reservesSpace: true).multilineTextAlignment(.leading)
                    Text(caption)
                        .font(Theme.rounded(.caption)).foregroundStyle(Theme.slate)
                        .lineLimit(2, reservesSpace: true).multilineTextAlignment(.leading)
                }
                .padding(.horizontal, 4).padding(.bottom, 4)
            }
            .padding(8)
            .frame(maxWidth: .infinity, alignment: .topLeading)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .shadow(color: Theme.ink.opacity(0.08), radius: 6, y: 2)
            .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
        .accessibilityAddTraits(.isButton)
    }

    private var artwork: some View { PlaceArtwork(place: place, visit: visit, style: .card) }
}

/// Two flexible columns (three on wide screens), 12 pt spacing.
struct PlaceGrid: View {
    let places: [Place]
    let visits: [String: Visit]
    let catalog: Catalog
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let count = dynamicTypeSize >= .accessibility3 ? 1 : (sizeClass == .regular ? 3 : 2)
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12, alignment: .top), count: count), spacing: 12) {
            ForEach(places) { place in
                PlaceCard(place: place, catalog: catalog, visit: visits[place.id])
            }
        }
    }
}

/// Small emblem built from our own biome glyphs, one per group.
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
        BiomeGlyph(biome: biome, color: .white).padding(6)
            .frame(width: 34, height: 34)
            .background(Theme.color(for: kind), in: Circle())
    }
}


/// Artwork scene plus the real stamp for visited places. Used at two sizes: grid card and detail hero.
struct PlaceArtwork: View {
    enum Style { case card, hero }
    let place: Place
    let visit: Visit?
    let style: Style
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var stampScale = 1.0
    @State private var stampOpacity = 1.0

    private var tint: Color { Theme.color(for: place.kind) }
    private var hero: Bool { style == .hero }

    @ViewBuilder var body: some View {
        if hero { content } else { content.aspectRatio(4 / 3, contentMode: .fit) }
    }

    private var content: some View {
        GeometryReader { geo in
            ZStack(alignment: hero ? .bottomLeading : .topLeading) {
                StickerScene(place: place)
                    .saturation(visit != nil || hero ? 1 : 0.75)
                    .opacity(visit != nil || hero ? 1 : 0.85)
                    .clipShape(RoundedRectangle(cornerRadius: hero ? 0 : 14, style: .continuous))
                if !hero {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(Theme.snow.opacity(0.9), lineWidth: 2.5)
                }
                if visit == nil {
                    if !hero {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(tint, style: StrokeStyle(lineWidth: 2, dash: [6, 4]))
                    }
                    Text("Not yet")
                        .font(.system(size: hero ? 13 : 11, weight: .bold, design: .rounded))
                        .foregroundStyle(hero ? Theme.ink : Color.white)
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(hero ? Theme.surface : tint, in: Capsule()).padding(hero ? 16 : 8)
                }
            }
            .overlay(alignment: .bottomTrailing) {
                if let visit {
                    let side = hero ? min(190, geo.size.width * 0.5) : geo.size.width * 0.48
                    StampView(place: place, visit: visit)
                        .frame(width: side, height: side)
                        .background(Circle().fill(Theme.surface.opacity(0.95)).padding(-6))
                        .shadow(color: .black.opacity(0.2), radius: 3, y: 1)
                        .scaleEffect(stampScale).opacity(stampOpacity)
                        .offset(x: hero ? -16 : 8, y: hero ? side * 0.3 : 10)
                }
            }
        }
        .onChange(of: visit?.id) { old, new in
            guard hero, old == nil, new != nil, !reduceMotion else { return }
            stampScale = 1.4; stampOpacity = 0
            withAnimation(.spring(response: 0.28, dampingFraction: 0.55)) { stampScale = 1; stampOpacity = 1 }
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

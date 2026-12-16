import SwiftUI

/// Art as a full-bleed background under the card scrim; shared by the map card and the Journey compact card.
struct PlateBackground: View {
    let place: Place

    var body: some View {
        ZStack {
            PlaceArtwork(place: place, visit: nil, style: .card)
            PlateScrim()
        }
    }
}

/// The bottom-anchored scrim of every plate (place cards and tip cards); see `PlateText` for the text colours.
struct PlateScrim: View {
    /// Anchor the veil at the bottom-right corner (diagonal) instead of the bottom edge (tip cards, text in the corner).
    var trailing = false
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        // The top third stays clear so the picture reads. Dark: a navy veil with ink text. Light: a darker navy band
        // anchored at the bottom with white text (a pale veil fogs the art and leaves the text low in contrast).
        LinearGradient(stops: scheme == .dark
                       ? [.init(color: .clear, location: 0.0), .init(color: .clear, location: 0.25),
                          .init(color: Theme.cardScrim.opacity(0.5), location: 0.5), .init(color: Theme.cardScrim.opacity(0.8), location: 1)]
                       : [.init(color: .clear, location: 0.0), .init(color: .clear, location: 0.3),
                          .init(color: Theme.ink.opacity(0.62), location: 0.58), .init(color: Theme.ink.opacity(0.9), location: 1)],
                       startPoint: trailing ? .topLeading : .top, endPoint: trailing ? .bottomTrailing : .bottom)
    }
}

/// Title colour on `PlateScrim`: ink on the dark veil, white on the light-mode band.
extension ColorScheme {
    var plateTitleColor: Color { self == .dark ? Theme.ink : .white }
    var plateShadow: Color { self == .dark ? Theme.cardScrim.opacity(0.9) : Theme.ink.opacity(0.6) }
}

/// Group label with its coloured dot, place name and a location line; shared by the map card and the compact card.
struct PlateText: View {
    let place: Place
    let subtitle: String
    var nameLines = 2
    var subtitleLines = 2
    /// A quiet "checked in" marker after the subtitle.
    var checkedIn = false
    @Environment(\.colorScheme) private var scheme

    /// Light cards sit on a dark bottom band (white text); dark cards keep ink text on the navy veil.
    private var titleColor: Color { scheme == .dark ? Theme.ink : .white }
    private var subtitleColor: Color { scheme == .dark ? Theme.slate : Color.white.opacity(0.92) }
    private var textShadow: Color { scheme == .dark ? Theme.cardScrim.opacity(0.9) : Theme.ink.opacity(0.6) }

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 6) {
                Text(place.typeLabel.uppercased())
                    .font(.caption2.weight(.bold)).tracking(0.8).foregroundStyle(Theme.ink)
                    .lineLimit(1)
                    // The label sits on the card scrim token so busy artwork never shows through it.
                    .padding(.horizontal, 6).padding(.vertical, 2)
                    .background(Theme.cardScrim.opacity(0.85), in: Capsule())
            }
            Text(place.name).font(Theme.rounded(.headline, weight: .semibold)).foregroundStyle(titleColor)
                .lineLimit(nameLines).multilineTextAlignment(.leading)
                .shadow(color: textShadow, radius: 3)
            (checkedIn ? Text(subtitle) + Text("  ") + Text(Image(systemName: "location.fill")) : Text(subtitle))
                .font(.footnote).foregroundStyle(subtitleColor)
                .lineLimit(subtitleLines).multilineTextAlignment(.leading)
                .shadow(color: textShadow, radius: 3)
        }
    }
}

/// The place card of the map, as one component: art and scrim background, group label, name, "region, country" and the
/// visit line, the Visited / Mark chip at the top right and, right after marking, the fresh stamp. Width follows the
/// container. Used by the map (bottom card) and by the Journey compact list.
struct PlaceMapCard: View {
    let place: Place
    let visit: Visit?
    let catalog: Catalog
    let home: String
    /// True while the just-marked stamp is shown instead of the chip (map only).
    var stamped = false
    let onMark: () -> Void
    let onRemove: () -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var subtitle: String {
        let location = place.locationLine(in: catalog, home: home)
        guard let visit else { return location }
        let when = visit.visitedAt.map { $0.formatted(date: .abbreviated, time: .omitted) } ?? "date unknown"
        return "\(location)\nVisited \u{00B7} \(when)"
    }

    var body: some View {
        HStack(alignment: .bottom, spacing: 10) {
            NavigationLink(value: place) {
                PlateText(place: place, subtitle: subtitle, nameLines: dynamicTypeSize.isAccessibilitySize ? 3 : (stamped ? 3 : 2),
                          subtitleLines: 2)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(visit.map { v in
                "\(place.name), " + (v.visitedAt.map { "Visited on \($0.formatted(date: .long, time: .omitted))" } ?? "Visited, date unknown")
                    + (v.checkedInAt != nil ? ", checked in" : "")
            } ?? place.name)
            .accessibilityHint("Opens the place page")
        }
        .padding(.trailing, stamped ? 80 : 0)  // keep text clear of the fresh stamp
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 132, alignment: .bottomLeading)
        // A cap only at accessibility sizes; nil keeps the card at its content height.
        .frame(maxHeight: dynamicTypeSize.isAccessibilitySize ? 250 : nil, alignment: .bottomLeading)
        .background { PlateBackground(place: place) }
        .overlay {
            ZStack(alignment: .bottomTrailing) {
                if stamped, let visit {
                    MarkedStamp(place: place, visit: visit, catalog: catalog, size: 84)
                        .padding(.trailing, 10).padding(.bottom, 6)
                        .transition(.opacity)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
        }
        .overlay(alignment: .topTrailing) {
            if !stamped {
                VisitChip(placeName: place.name, visited: visit != nil, checkedIn: visit?.checkedInAt != nil, onMark: onMark, onRemove: onRemove)
                    .id(place.id)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: ScreenMetrics.cardRadius, style: .continuous))
        .shadow(color: .black.opacity(0.25), radius: 8, y: 3)
    }
}

/// Journey compact mode: the very same card as the map's, in the list at full width. The chip removes the visit after
/// its own Yes / No prompt; the context menu keeps the removal confirmation.
struct CompactPlaceRow: View {
    let place: Place
    let visit: Visit?
    let catalog: Catalog
    @Environment(AppSettings.self) private var settings
    @Environment(VisitStore.self) private var store
    @Environment(MarkMoment.self) private var moment: MarkMoment?
    @State private var confirmingRemove = false
    @State private var lastMark = Date.distantPast

    var body: some View {
        PlaceMapCard(place: place, visit: visit, catalog: catalog, home: settings.homeCountry(in: catalog),
                     onMark: {
                        let now = Date()
                        guard now.timeIntervalSince(lastMark) > 0.8 else { return }
                        lastMark = now
                        ListMarking.mark(place, catalog: catalog, home: settings.homeCountry(in: catalog), store: store, moment: moment)
                     }, onRemove: { store.unmark(placeID: place.id) })
#if REVIEW_TOOLS
            .overlay(alignment: .topTrailing) { ReviewFlagGlyph(place: place, catalog: catalog) }
#endif
            .confirmationDialog("Remove visit?", isPresented: $confirmingRemove, titleVisibility: .visible) {
                Button("Remove \(place.name) from visited", role: .destructive) { store.unmark(placeID: place.id) }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Remove \(place.name) from visited?")
            }
            .contextMenu {
                if visit != nil {
                    Button(role: .destructive) { confirmingRemove = true } label: {
                        Label("Remove from visited", systemImage: "trash")
                    }
                }
            }
    }
}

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
    /// A row of a long lazy list: one fixed height (scaled with the text size) whatever the name and location lengths, so the
    /// lazy stack's height estimates are exact and the list cannot shift when rows are built, marked or measured.
    var listRow = false
    let onMark: () -> Void
    let onRemove: () -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.colorScheme) private var scheme
    @ScaledMetric(relativeTo: .headline) private var listRowHeight: CGFloat = 138

    private var subtitle: String { place.locationLine(in: catalog, home: home) }

    /// The visit date, shown in the bottom-right corner while no stamp is drawn (the stamp carries the date itself).
    private var dateText: String? {
        guard let visit, !stamped else { return nil }
        return visit.visitedAt.map { $0.formatted(.dateTime.month(.abbreviated).year()) } ?? "Date unknown"
    }

    var body: some View {
        HStack(alignment: .bottom, spacing: 10) {
            NavigationLink(value: place) {
                PlateText(place: place, subtitle: subtitle, nameLines: dynamicTypeSize.isAccessibilitySize ? 3 : (stamped ? 3 : 2),
                          subtitleLines: 2)
                    // The visit date sits in the bottom-right corner (see the overlay below): keep the last line clear of it.
                    .padding(.trailing, visit != nil && !stamped ? 64 : 0)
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
        .frame(height: listRow && !dynamicTypeSize.isAccessibilitySize ? listRowHeight : nil, alignment: .bottomLeading)
        .rowHeightProbe(listRow ? "compact" : nil)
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
        .overlay(alignment: .bottomTrailing) {
            if let dateText {
                Text(dateText).font(.footnote).lineLimit(1).minimumScaleFactor(0.8)
                    .foregroundStyle(scheme == .dark ? Theme.slate : Color.white.opacity(0.92))
                    .shadow(color: scheme == .dark ? Theme.cardScrim.opacity(0.9) : Theme.ink.opacity(0.6), radius: 3)
                    .padding(.trailing, 14).padding(.bottom, 14)
                    .accessibilityHidden(true)
            }
        }
        .overlay(alignment: .topTrailing) {
            if !stamped {
                VisitChip(placeName: place.name, visited: visit != nil, checkedIn: visit?.checkedInAt != nil, onMark: onMark, onRemove: onRemove)
                    .id(place.id)
            }
        }
        .overlay(alignment: .topLeading) { GenericPictureIndicator(place: place) }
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
        PlaceMapCard(place: place, visit: visit, catalog: catalog, home: settings.displayHome(for: place, in: catalog), listRow: true,
                     onMark: {
                        let now = Date()
                        guard now.timeIntervalSince(lastMark) > 0.8 else { return }
                        lastMark = now
                        ListMarking.mark(place, catalog: catalog, home: settings.homeCountry(in: catalog), store: store, moment: moment)
                     }, onRemove: { store.unmark(placeID: place.id) })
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

extension View {
    /// DEBUG only: logs when two rows of the same kind in a lazy list measure differently (the lazy stack's estimate would be wrong).
    @ViewBuilder func rowHeightProbe(_ kind: String?) -> some View {
        #if DEBUG
        if let kind {
            background(GeometryReader { geo in
                Color.clear.onAppear { RowHeightProbe.report(kind, geo.size.height) }
            })
        } else { self }
        #else
        self
        #endif
    }
}

#if DEBUG
@MainActor enum RowHeightProbe {
    private static var first: [String: CGFloat] = [:]
    static func report(_ kind: String, _ height: CGFloat) {
        guard let base = first[kind] else { first[kind] = height; ExploreLog.note("row height \(kind) = \(Int(height))"); return }
        if abs(base - height) > 0.5 { ExploreLog.note("ROW HEIGHT MISMATCH \(kind): \(height) vs \(base)") }
    }
}
#endif

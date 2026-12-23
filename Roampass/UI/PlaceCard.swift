import SwiftUI

/// Artwork-forward cards use the same complete illustration whether visited or not.
struct PlaceCard: View {
    let place: Place
    /// Precomputed country names, so the card does no catalog lookups in `body`.
    let country: String
    let visit: Visit?
    /// The primary country (code and name) for the visit stamp drawn over the illustration; nil draws no stamp.
    var stampCountry: (code: String, name: String)? = nil
    /// Marks the place from the listing (unvisited cards only). Nil hides the button.
    var onMark: (() -> Void)? = nil
    /// Removes the visit (visited cards only).
    var onRemove: (() -> Void)? = nil

    /// Set the moment the button is tapped: swallows a quick second tap in the corner so it can neither navigate nor toggle.
    @State private var swallowTaps = false
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        ZStack(alignment: .topTrailing) {
            link
            if let onMark, let onRemove {
                VisitChip(placeName: place.name, visited: visit != nil, checkedIn: visit?.checkedInAt != nil, onMark: {
                    guard !swallowTaps else { return }
                    swallowTaps = true
                    onMark()
                    Task { try? await Task.sleep(for: .milliseconds(900)); swallowTaps = false }
                }, onRemove: onRemove)
                .id(place.id)  // a reshuffled list must not carry a pending prompt to another place
            }
            if swallowTaps {
                Color.clear.frame(width: 120, height: 48).contentShape(Rectangle()).onTapGesture {}
                    .accessibilityHidden(true)
            }
        }
        .overlay(alignment: .topLeading) { GenericPictureIndicator(place: place) }
    }

    private var link: some View {
        NavigationLink(value: place) {
            VStack(alignment: .leading, spacing: 0) {
                PlaceArtwork(place: place, visit: visit, style: .card)
                    .aspectRatio(16.0 / 9.0, contentMode: .fit)
                    .overlay(alignment: .bottomLeading) { if !place.films.isEmpty { filmTitles } }
                HStack(alignment: .bottom, spacing: 8) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(place.typeLabel.uppercased())
                            .font(.caption2.weight(.bold)).tracking(0.8)
                            .foregroundStyle(place.typeColor)
                            .lineLimit(1)   // a wrapped label would make the card taller than its neighbours (and after a mark, when the stamp narrows it)
                            .fixedSize(horizontal: false, vertical: true)
                        // One line each (the title shrinks a little before it truncates), so every card has the same height
                        // at a given text size; the lazy list's height estimates are then exact. Accessibility sizes wrap instead.
                        Text(place.name)
                            .font(.title2.bold())
                            .foregroundStyle(Theme.ink)
                            .lineLimit(dynamicTypeSize.isAccessibilitySize ? 3 : 1).minimumScaleFactor(0.7).truncationMode(.tail)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(country)
                            .font(.caption).foregroundStyle(Theme.slate)
                            .lineLimit(1).truncationMode(.tail)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    // Keep the text clear of the stamp, which hangs over the corner (see `visitStamp`).
                    .padding(.trailing, visit != nil && stampCountry != nil ? Self.stampSize - 10 : 0)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: ScreenMetrics.cardRadius))
            // The stamp hangs over the bottom right corner (over the caption padding and the picture's lower edge): it adds no height.
            .overlay(alignment: .bottomTrailing) { visitStamp.padding(.trailing, 6).padding(.bottom, 4) }
            .clipShape(RoundedRectangle(cornerRadius: ScreenMetrics.cardRadius))
            .overlay { RoundedRectangle(cornerRadius: ScreenMetrics.cardRadius).strokeBorder(Theme.line, lineWidth: 0.7) }
            .contentShape(RoundedRectangle(cornerRadius: ScreenMetrics.cardRadius))
            .rowHeightProbe(dynamicTypeSize.isAccessibilitySize ? nil : "card")
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
        .accessibilityAddTraits(.isButton)
    }

    /// The film titles shot here as ONE line (a capsule over the picture's bottom left, never in the caption, so films do not change
    /// the card height) behind a small video-camera icon: "Title, Title, Title +N more". Absent without films. Each title carries
    /// its release year when known (`Place.filmLabels()`).
    private var filmTitles: some View {
        Text("\(Image(systemName: PlaceGroup.filmLocations.symbol)) \(filmLine)")
            .font(.caption2.weight(.semibold)).foregroundStyle(Theme.ink).lineLimit(1).truncationMode(.tail)
            .padding(.horizontal, 8).padding(.vertical, 4)
            .background(Theme.cardScrim.opacity(0.85), in: Capsule())
            .padding(.leading, 10).padding(.bottom, 8)
            .padding(.trailing, 60)
            .accessibilityHidden(true)
    }

    private var filmLine: String {
        let labels = place.filmLabels()
        let shown = Array(labels.prefix(3))
        let more = labels.count - shown.count
        return shown.joined(separator: ", ") + (more > 0 ? " +\(more) more" : "")
    }

    /// The visit stamp (the one of the Stamps tab), an overlay hung over the bottom right corner of the card (it adds no height). The
    /// caption text is padded clear of it (`stampSize - 10` on the right). It takes no taps and is hidden from VoiceOver (the card
    /// announces the visit).
    @ViewBuilder private var visitStamp: some View {
        if let visit, stampCountry == nil, let date = visit.visitedAt {
            // No stamp is drawn (the place has no primary country): the date takes the stamp's corner instead.
            Text(date.formatted(.dateTime.month(.abbreviated).year()))
                .font(.caption2).foregroundStyle(Theme.slate).lineLimit(1).accessibilityHidden(true)
        } else if let visit, let stampCountry {
            VisaStamp(placeName: place.name, region: place.countryCodes.count == 1 ? place.allRegions.first : nil,
                      country: stampCountry.name, date: visit.visitedAt, symbol: .forPlace(place),
                      ink: .forCountry(stampCountry.code),
                      rotation: VisaStamp.rotation(for: place.id, seed: visit.stampSeed), size: Self.stampSize)
                .shadow(color: .black.opacity(0.12), radius: 2, x: 0, y: 1)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }

    /// 112 pt, hung over the card's bottom right corner (an overlay, 6 pt from the right edge, 4 pt from the bottom): about as tall as the caption area, so marking adds no height.
    private static let stampSize: CGFloat = 112

    private var accessibilityText: String {
        let location = country
        let films = place.films.isEmpty ? "" : ", film locations: " + filmLine
        guard let visit else { return "\(place.name), \(location)\(films), not visited yet" }
        let checked = visit.checkedInAt != nil ? ", checked in" : ""
        if let d = visit.visitedAt { return "\(place.name), \(location), visited \(d.formatted(.dateTime.month(.wide).year()))\(checked)" }
        return "\(place.name), \(location), visited, date unknown\(checked)"
    }
}

/// A listing card wired to the visit store: its Mark button marks the place (date today) and fires milestone banners.
struct ListedPlaceCard: View {
    let place: Place
    let visits: [String: Visit]
    let catalog: Catalog
    @Environment(VisitStore.self) private var store
    @Environment(AppSettings.self) private var settings
    @Environment(MarkMoment.self) private var moment: MarkMoment?
    @State private var lastMark = Date.distantPast

    /// The country for the visit stamp (code and name), only for a visited place: the same one the location line names
    /// (`displayHome`), so the stamp and the line agree. Display only; stats, passport pages and share cards keep Home.
    private var stampCountry: (code: String, name: String)? {
        guard visits[place.id] != nil, let code = place.primaryCountry(home: settings.displayHome(for: place, in: catalog)) else { return nil }
        return (code, catalog.profile(for: code)?.name ?? code)
    }

    var body: some View {
        PlaceCard(place: place, country: place.locationLine(in: catalog, home: settings.displayHome(for: place, in: catalog)), visit: visits[place.id],
                  stampCountry: stampCountry) {
            // Guards a double delivery of the same confirmation; the chip is keyed by place, so a list that swaps in
            // another card cannot carry this prompt over to it.
            let now = Date()
            guard now.timeIntervalSince(lastMark) > 0.8 else { return }
            lastMark = now
            ExploreLog.note("mark started via inline yes; \(ExploreLog.rowsLine())")
            ListMarking.mark(place, catalog: catalog, home: settings.homeCountry(in: catalog), store: store, moment: moment)
            ExploreLog.note("mark finished; \(ExploreLog.rowsLine())")
            if ExploreLog.enabled { Task { try? await Task.sleep(for: .seconds(1)); ExploreLog.note("1 s after mark; \(ExploreLog.rowsLine())") } }
        } onRemove: {
            store.unmark(placeID: place.id)
        }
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
                ListedPlaceCard(place: place, visits: visits, catalog: catalog)
                    .frame(maxWidth: .infinity)
            }
        }
    }
}

/// The quiet "Checked in" marker (`location.fill`) shown over the art of every card whose visit has a check-in time.
/// Readable over any picture: it sits on the card scrim token.
struct CheckedInMarker: View {
    var body: some View {
        Label("Checked in", systemImage: "location.fill")
            .font(.caption2.weight(.bold)).foregroundStyle(Theme.ink)
            .padding(.horizontal, 8).padding(.vertical, 4)
            .background(Theme.cardScrim.opacity(0.85), in: Capsule())
            .accessibilityHidden(true)  // the card's own label says "checked in"
    }
}

/// A postcard is independent of the collected stamp. No dimming or "Not yet" badge.
struct PlaceArtwork: View {
    enum Style { case card, hero }
    let place: Place
    let visit: Visit?
    let style: Style
    /// A specific picture (a page of the seasonal gallery); nil = the one chosen for the place.
    var pictureURL: URL?
    @Environment(\.displayScale) private var displayScale
    @State private var warmedKey = ""

    var body: some View {
        // Every place image goes through `BundledPlaceArt`. The bitmap is decoded off the main thread first;
        // until it is cached a plain placeholder shows, so `body` only ever does cache hits.
        GeometryReader { geo in
            let key = "\(place.id)|\((pictureURL ?? BundledPlaceArt.url(for: place))?.lastPathComponent ?? "")|\(BundledPlaceArt.maxPixels(area: geo.size, displayScale: displayScale))"
            Group {
                if warmedKey == key || (pictureURL.map { BundledPlaceArt.isReady(url: $0, area: geo.size, displayScale: displayScale) }
                                        ?? BundledPlaceArt.isReady(place, area: geo.size, displayScale: displayScale)) {
                    if let pictureURL {
                        Canvas { ctx, size in
                            var clipped = ctx
                            clipped.clip(to: Path(CGRect(origin: .zero, size: size)))
                            _ = BundledPlaceArt.draw(url: pictureURL, context: clipped, area: CGRect(origin: .zero, size: size),
                                                     displayScale: displayScale)
                        }
                        .accessibilityHidden(true)
                    } else {
                        StickerScene(place: place)
                    }
                } else {
                    Theme.line
                }
            }
            .task(id: key) {
                guard warmedKey != key else { return }
                if let pictureURL { await BundledPlaceArt.warm(url: pictureURL, area: geo.size, displayScale: displayScale) }
                else { await BundledPlaceArt.warm(place, area: geo.size, displayScale: displayScale) }
                warmedKey = key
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
            if x > 0 && x + sz.width > width + 0.5 { x = 0; y += rowH + spacing; rowH = 0 }
            frames.append(CGRect(origin: CGPoint(x: x, y: y), size: sz))
            x += sz.width + spacing; rowH = max(rowH, sz.height); maxW = max(maxW, x - spacing)
        }
        return (frames, CGSize(width: maxW, height: y + rowH))
    }
}


/// Which `VisitChip` is showing its inline confirmation. Only one at a time: opening another collapses the previous.
@MainActor @Observable
final class MarkConfirmCenter {
    static let shared = MarkConfirmCenter()
    var activeID: UUID?
}

/// The top-right chip of art (listing cards and the Map card), the one place a visit is marked or removed from a card.
/// Unvisited: a blur "Mark as visited" capsule. Visited: the solid blue `VisitedBadge`. Tapping either morphs it in place into
/// an inline "Yes | No" prompt (dark blue to mark, muted red to remove); only "Yes" acts. "No", a 4 s timeout (longer with VoiceOver, Switch Control or accessibility text sizes), scrolling away or
/// leaving the screen collapse it with no change.
struct VisitChip: View {
    let placeName: String
    let visited: Bool
    /// A check-in capsule sits immediately left of the Visited chip (always the full capsule, on the same row).
    var checkedIn = false
    /// Runs only after "Yes" on the blue prompt.
    let onMark: () -> Void
    /// Runs only after "Yes" on the red prompt.
    let onRemove: () -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var id = UUID()
    @State private var startY: CGFloat?

    private let center = MarkConfirmCenter.shared
    private let icon = Image(systemName: "mappin.and.ellipse")
    private var confirming: Bool { center.activeID == id }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            if confirming { prompt } else if visited {
                HStack(spacing: 0) {
                    if checkedIn { CheckedInChip() }
                    visitedBadge
                }
            } else { markCapsule }
        }
        .padding(visited && !confirming ? EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 2)
                                        : EdgeInsets(top: 6, leading: 0, bottom: 0, trailing: 6))
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: confirming)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: visited)
        .onDisappear { if confirming { center.activeID = nil } }
        .onChange(of: visited) { _, _ in if confirming { center.activeID = nil } }
        .task(id: confirming) {
            guard confirming else { return }
            let text = visited ? "Remove \(placeName) from visited? Yes or No" : "Mark \(placeName) as visited? Yes or No"
            UIAccessibility.post(notification: .announcement, argument: text)
            // Longer for people who need more time: assistive technology or accessibility text sizes.
            let assistive = UIAccessibility.isVoiceOverRunning || UIAccessibility.isSwitchControlRunning
            let seconds: Double = assistive ? 15 : (dynamicTypeSize.isAccessibilitySize ? 12 : 8)
            try? await Task.sleep(for: .seconds(seconds))
            if !Task.isCancelled, confirming { center.activeID = nil }
        }
    }

    private var chipTransition: AnyTransition {
        reduceMotion ? .opacity : .scale(scale: 0.9, anchor: .topTrailing).combined(with: .opacity)
    }

    private var markCapsule: some View {
        Button { center.activeID = id } label: {
            ViewThatFits(in: .horizontal) {
                if !dynamicTypeSize.isAccessibilitySize {
                    HStack(spacing: 6) {
                        icon.font(.system(size: 13, weight: .medium))
                        Text("Mark as visited").font(.footnote.weight(.semibold)).lineLimit(1)
                    }
                    .padding(.horizontal, 12).frame(height: 36)
                    .modifier(BlurChrome(shape: Capsule(), tint: nil))
                }
                icon.font(.system(size: 16, weight: .medium))
                    .frame(width: 36, height: 36)
                    .modifier(BlurChrome(shape: Circle(), tint: nil))
            }
            .foregroundStyle(.white)
            .frame(minHeight: 44)  // 44 pt hit area
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Mark \(placeName) as visited")
        .transition(chipTransition)
    }

    private var visitedBadge: some View {
        Button { center.activeID = id } label: {
            VisitedBadge(padded: false)
                .padding(.vertical, 10).padding(.horizontal, 8)  // 44 pt hit height
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(placeName), visited")
        .accessibilityHint("Double tap to remove")
        .transition(chipTransition)
    }

    private func choice(_ title: String, label: String, confirm: Bool) -> some View {
        Button {
            center.activeID = nil
            if confirm { visited ? onRemove() : onMark() }
        } label: {
            Text(title).font(.footnote.weight(.bold))
                .frame(minWidth: 44, minHeight: 36)
                .contentShape(Rectangle().inset(by: -4))  // 44 pt hit height
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    private var prompt: some View {
        let long = visited ? "Remove visit?" : "Mark as visited?"
        let short = visited ? "Remove?" : "Mark?"
        let tint: Color = visited ? Theme.dangerFill : Theme.actionFill.opacity(0.9)
        let yes = choice("Yes", label: visited ? "Yes, remove \(placeName) from visited" : "Yes, mark \(placeName) as visited", confirm: true)
        let no = choice("No", label: "No", confirm: false)
        return ViewThatFits(in: .horizontal) {
            if !dynamicTypeSize.isAccessibilitySize {
                HStack(spacing: 2) {
                    Text(long).font(.footnote.weight(.semibold)).lineLimit(1).padding(.leading, 12).padding(.trailing, 4)
                    yes; no
                }
                .frame(height: 36).modifier(BlurChrome(shape: Capsule(), tint: tint, solid: visited))
                HStack(spacing: 2) {
                    Text(short).font(.footnote.weight(.semibold)).lineLimit(1).padding(.leading, 12).padding(.trailing, 4)
                    yes; no
                }
                .frame(height: 36).modifier(BlurChrome(shape: Capsule(), tint: tint, solid: visited))
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(long).font(.footnote.weight(.semibold)).padding(.horizontal, 12).padding(.top, 8)
                HStack(spacing: 4) { yes; no }.padding(.horizontal, 6).padding(.bottom, 4)
            }
            .modifier(BlurChrome(shape: RoundedRectangle(cornerRadius: ScreenMetrics.cardRadius, style: .continuous), tint: tint, solid: visited))
        }
        .foregroundStyle(.white)
        .frame(maxWidth: 300, minHeight: 44, alignment: .trailing)
        .accessibilityElement(children: .contain)
        .transition(chipTransition)
        // Scrolling the list moves the card: collapse without changing anything.
        .background {
            GeometryReader { geo in
                let y = geo.frame(in: .global).minY
                Color.clear
                    .onAppear { startY = y }
                    .onChange(of: y) { _, new in
                        if let startY, abs(new - startY) > 8, confirming { center.activeID = nil }
                    }
            }
        }
    }
}

/// Frosted (or, with Reduce Transparency, solid) chrome with the thin white outline and soft shadow.
private struct BlurChrome<S: InsettableShape>: ViewModifier {
    let shape: S
    /// Prompt tint: dark blue to mark, muted red to remove (red only ever means removal). Nil = plain frosted glass.
    var tint: Color?
    /// Solid fill (the red prompt must stay legible on any art).
    var solid = false
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    func body(content: Content) -> some View {
        content
            .background {
                if solid, let tint { shape.fill(tint) }
                else if reduceTransparency { shape.fill(tint.map { _ in Theme.actionFill } ?? Color(white: 0.18)) }
                else {
                    shape.fill(.ultraThinMaterial)
                    if tint == nil { shape.fill(Theme.chipScrim) }
                    if let tint { shape.fill(tint) }
                }
            }
            .overlay(shape.strokeBorder(.white.opacity(reduceTransparency ? 0.5 : 0.25), lineWidth: 1))
            .shadow(color: .black.opacity(0.3), radius: 3, y: 1)
    }
}

/// The "Checked in" capsule of the Visited chip family (same frosted chrome, same height and row): `location.fill` +
/// "Checked in", always the full capsule. Decorative: the card's label says "checked in".
struct CheckedInChip: View {
    var body: some View {
        Label("Checked in", systemImage: "location.fill").font(.caption2.weight(.semibold)).lineLimit(1)
            .foregroundStyle(.white)
            .padding(.horizontal, 9).padding(.vertical, 6).modifier(BlurChrome(shape: Capsule(), tint: nil))
            .accessibilityHidden(true)
    }
}

/// The "Visited" capsule drawn in the top-right corner of place cards and the Map card.
struct VisitedBadge: View {
    /// False when the badge sits inside a button that supplies its own insets.
    var padded = true
    var body: some View {
        Label("Visited", systemImage: "checkmark")
            .font(.caption2.weight(.semibold))
            .foregroundStyle(.white)  // sits on art in both themes
            .padding(.horizontal, 9).padding(.vertical, 6)
            .background(Theme.actionFill.opacity(0.96), in: Capsule())  // dark blue (#1F4E8C)
            .overlay(Capsule().strokeBorder(.white.opacity(0.35), lineWidth: 1))  // separates it from dark placeholders
            .padding(padded ? 10 : 0)
            .accessibilityHidden(true)
    }
}

/// The one "Mark as visited" path of list cards and compact rows: milestone banner, haptic and the VoiceOver announcement.
enum ListMarking {
    @MainActor
    static func mark(_ place: Place, catalog: Catalog, home: String, store: VisitStore, moment: MarkMoment?, checkedIn: Bool = false) {
        let before = store.visitedPlaceIDs()  // lists such as Suggested places carry no visits of their own
        ExploreLog.noteMark()
        let spoken = checkedIn ? "Checked in at \(place.name)" : "Marked as visited"
        if let moment {
            // The moment speaks once: this text, then any notices.
            moment.mark(place, visitedBefore: before, catalog: catalog, home: home, store: store, stamp: false, checkedIn: checkedIn,
                        announceCheckIn: false, spoken: spoken)
        } else {
            if checkedIn { store.checkIn(placeID: place.id) } else { store.markVisited(placeID: place.id) }
            UIAccessibility.post(notification: .announcement, argument: spoken)
        }
    }
}

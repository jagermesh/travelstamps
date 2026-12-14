import SwiftUI
import UIKit

/// The "marked as visited" moment, shared by the place page and the Map card: a passport stamp
/// presses onto the picture and short milestone captions appear for a few seconds.
/// One milestone banner.
struct MilestoneBanner: Identifiable, Equatable {
    let id = UUID()
    let icon: String
    let tint: Color
    let title: String
    let subtitle: String
    /// Set for an award notice (title "Badge earned", the line below is the badge name); nil for a milestone notice.
    var award: Award? = nil
}

@MainActor @Observable
final class MarkMoment {

    /// Place whose stamp is shown. Cleared when the visit is removed or the owning screen goes away.
    private(set) var stampedPlaceID: String?
    private(set) var banners: [MilestoneBanner] = []
    private var task: Task<Void, Never>?
    private var awardsTask: Task<Void, Never>?
    /// The earned award ids after the last mark, for the visited ids then: the next mark starts from them.
    private var lastEarned: (state: AwardState, earned: Set<String>)?

    /// What the awards depend on: the visited places and the places with a check-in.
    struct AwardState: Equatable, Sendable { var visited: Set<String>; var checkedIn: Set<String> }
    /// True while a finger is on a notice: the dismiss timer pauses.
    private var touching = false
    func setTouching(_ value: Bool) { touching = value }

    /// Marks the place and starts the moment. `visitedBefore` must be the visited ids from before this call,
    /// so the new place is not counted in its own milestones.
    func mark(_ place: Place, visitedBefore: Set<String>, catalog: Catalog, home: String, store: VisitStore, stamp: Bool = true,
              checkedIn: Bool = false, announceCheckIn: Bool = true) {
        let isNew = !visitedBefore.contains(place.id)
        let checkedBefore = store.checkedInPlaceIDs()
        let milestones = VisitMilestones.after(marking: place.id, visitedBefore: visitedBefore, catalog: catalog, homeCountry: home)
        if checkedIn { store.checkIn(placeID: place.id) } else { store.markVisited(placeID: place.id) }
        guard isNew || checkedIn else { return }
        var lines: [MilestoneBanner] = []
        if checkedIn && announceCheckIn {
            lines.append(.init(icon: "location.fill", tint: Theme.bannerBlue, title: "Checked in",
                               subtitle: isNew ? "\(place.name) \u{00B7} added to your passport" : place.name))
        }
        if isNew {
            if stamp { stampedPlaceID = place.id }
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }
        // Badges earned by this very action (a new visit, or a first check-in of a visited place), compared by award id
        // before and after (dates do not change ids). The diff runs off the main thread; the notices appear as soon as it
        // is ready (a few milliseconds).
        let addsCheckIn = checkedIn && !checkedBefore.contains(place.id)
        guard isNew || addsCheckIn else { show(lines); return }
        let key = AwardState(visited: visitedBefore, checkedIn: checkedBefore)
        let cached = lastEarned.flatMap { $0.state == key ? $0.earned : nil }
        awardsTask?.cancel()
        awardsTask = Task { [weak self] in
            let diff = await Task.detached(priority: .userInitiated) {
                Self.diff(before: key, adding: place.id, checkIn: checkedIn, catalog: catalog, home: home, knownBefore: cached)
            }.value
            guard !Task.isCancelled, let self else { return }
            var after = key
            after.visited.insert(place.id)
            if checkedIn { after.checkedIn.insert(place.id) }
            self.lastEarned = (after, diff.earnedAfter)
            let short = isNew ? Self.banners(for: milestones, catalog: catalog, dropPlaceCount: diff.awards.contains { $0.series == .places }) : []
            // Short notices first (check-in, country, stamp, count), then the medal cards; never more than three in one action.
            self.show(Array((lines + short + diff.awards.map(Self.awardBanner)).prefix(3)))
        }
    }

    /// A quiet one-line message in the banner style (no stamp, no milestones).
    func say(icon: String, title: String, subtitle: String) {
        show([.init(icon: icon, tint: Theme.bannerBlue, title: title, subtitle: subtitle)])
    }

    /// An award notice (the medal card): the badge, its title and what it means.
    func announce(award: Award) { show([Self.awardBanner(award)]) }

    static func awardBanner(_ award: Award) -> MilestoneBanner {
        .init(icon: award.symbol, tint: award.tint, title: "Badge earned", subtitle: award.title, award: award)
    }

    /// Award ids in `after` that are not in `before`, in series order and highest threshold first within a series; at most two.
    /// Pure: the whole diff logic of the live award notices.
    nonisolated static func newlyEarned(before: Set<String>, after: [AwardSeriesResult], limit: Int = 2) -> [Award] {
        var fresh: [Award] = []
        for series in after {
            fresh += series.earned.filter { !before.contains($0.id) }.reversed()
        }
        return Array(fresh.prefix(limit))
    }

    /// The awards that marking (or checking in at) `placeID` earns on top of `before`, and the earned ids after. Awards depend on
    /// the visited and checked-in places only (dates move an earned date, never an id), so the sets are built from ids.
    /// `knownBefore` skips the first pass.
    nonisolated static func diff(before: AwardState, adding placeID: String, checkIn: Bool, catalog: Catalog, home: String,
                                 knownBefore: Set<String>? = nil) -> (awards: [Award], earnedAfter: Set<String>) {
        func results(_ state: AwardState) -> [AwardSeriesResult] {
            let now = Date()
            let visits = state.visited.map {
                Visit(id: UUID(), placeID: $0, visitedAt: now, note: "", inscription: "", stampSeed: 0, createdAt: now, updatedAt: now,
                      checkedInAt: state.checkedIn.contains($0) ? now : nil)
            }
            return Awards.compute(visits: visits, catalog: catalog, homeCountry: home)
        }
        var next = before
        next.visited.insert(placeID)
        if checkIn { next.checkedIn.insert(placeID) }
        let beforeIDs = knownBefore ?? Set(results(before).flatMap(\.earned).map(\.id))
        let after = results(next)
        return (newlyEarned(before: beforeIDs, after: after), Set(after.flatMap(\.earned).map(\.id)))
    }

    nonisolated static func newAwards(before visitedBefore: Set<String>, adding placeID: String, catalog: Catalog, home: String) -> [Award] {
        diff(before: AwardState(visited: visitedBefore, checkedIn: []), adding: placeID, checkIn: false, catalog: catalog, home: home).awards
    }

    /// The visit was removed: the stamp fades out (the owner animates on this change) and banners go.
    func unmarked() {
        task?.cancel(); awardsTask?.cancel()
        stampedPlaceID = nil
        banners = []
    }

    /// The stamp moment is over (another place was selected); the card shows only the Visited badge again.
    func endStamp() { stampedPlaceID = nil }

    /// Dismisses the notice on screen; the next one in the queue follows.
    func dismissBanners() {
        guard !banners.isEmpty else { return }
        withAnimation(.easeIn(duration: 0.25)) { banners = [] }
    }

    /// Leaving the screen cancels everything pending.
    func cancel() {
        task?.cancel(); awardsTask?.cancel()
        banners = []
        stampedPlaceID = nil
    }

    /// Notices show one at a time, in the order given, each for 5 seconds (medals included). The timer pauses while the
    /// notice is touched and never runs out with VoiceOver on (the user dismisses it); a dismissal moves on to the next.
    private func show(_ lines: [MilestoneBanner]) {
        task?.cancel()
        withAnimation(.easeIn(duration: 0.2)) { banners = [] }
        guard !lines.isEmpty else { return }
        UIAccessibility.post(notification: .announcement,
                             argument: lines.map { "\($0.title). \($0.subtitle)" }.joined(separator: ". "))
        task = Task { [weak self] in
            // A very short pause lets a previous notice leave first.
            try? await Task.sleep(for: .milliseconds(30))
            for line in lines {
                guard !Task.isCancelled, let self else { return }
                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { self.banners = [line] }
                var elapsed = 0.0
                while elapsed < Self.noticeDuration {
                    try? await Task.sleep(for: .milliseconds(100))
                    guard !Task.isCancelled else { return }
                    if self.banners.isEmpty { break }          // dismissed by the user
                    if self.touching { continue }
                    if UIAccessibility.isVoiceOverRunning { elapsed = 0; continue }
                    elapsed += 0.1
                }
                if !self.banners.isEmpty { withAnimation(.easeIn(duration: 0.3)) { self.banners = [] } }
                try? await Task.sleep(for: .milliseconds(150))
            }
        }
    }

    /// How long one notice stays, in seconds.
    static let noticeDuration = 5.0

    /// New country first, then first stamp, then the place count; at most two are shown.
    static func banners(for milestones: [VisitMilestone], catalog: Catalog, dropPlaceCount: Bool = false) -> [MilestoneBanner] {
        let gold = Theme.bannerGold
        let blue = Theme.bannerBlue
        var lines: [MilestoneBanner] = []
        for m in milestones {
            if case let .newCountry(code, ordinal) = m {
                lines.append(.init(icon: "flag.fill", tint: blue, title: "New country!",
                                   subtitle: "\(catalog.profile(for: code)?.name ?? code) \u{00B7} country #\(ordinal)"))
            }
        }
        for m in milestones {
            switch m {
            case .firstStampEver:
                lines.append(.init(icon: "mappin", tint: gold, title: "Your first stamp!", subtitle: "Welcome to your passport"))
            case .placeCount where dropPlaceCount: break
            case let .placeCount(n):
                lines.append(.init(icon: "mappin", tint: gold, title: "\(n) places visited", subtitle: "Keep exploring"))
            case .newCountry: break
            }
        }
        return Array(lines.prefix(2))
    }
}

/// Notices that drop in from the top edge, one at a time: a soft card for short milestones, a medal card for awards.
/// Tap or swipe up dismisses.
struct MilestoneBanners: View {
    let moment: MarkMoment
    var edge: Edge = .top
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(spacing: 8) {
            ForEach(moment.banners) { banner in
                card(banner)
                    .shadow(color: scheme == .dark ? .black.opacity(0.45) : Theme.ink.opacity(0.16), radius: 18, y: 6)
                    // Announced on appearance; reachable (to dismiss) only when VoiceOver is running.
                    .accessibilityHidden(!UIAccessibility.isVoiceOverRunning)
                    .accessibilityElement(children: .combine)
                    .accessibilityHint("Double tap to dismiss")
                    .accessibilityAddTraits(.isButton)
                    .transition(reduceMotion ? .opacity : .move(edge: edge).combined(with: .opacity))
            }
        }
        .padding(.horizontal, 14).padding(.top, 6).padding(.bottom, 8)
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
        .allowsHitTesting(!moment.banners.isEmpty)
        .onTapGesture { moment.dismissBanners() }
        .simultaneousGesture(DragGesture(minimumDistance: 0)
            .onChanged { _ in moment.setTouching(true) }
            .onEnded { value in
                moment.setTouching(false)
                if value.translation.height < -8 { moment.dismissBanners() }
            })
    }

    /// The one notice for every kind (frosted glass): a 40 pt circle at the left with a tinted fill holding the symbol (the
    /// badge symbol in its series tint for awards, mappin / flag.fill / location.fill in the accent colour for milestones),
    /// then a bold title and one secondary line, each on one line. One fixed height for all kinds, so the queue never jumps;
    /// at accessibility sizes every kind grows the same way (text wraps, the card gets taller). No border.
    private func card(_ b: MilestoneBanner) -> some View {
        let large = dynamicTypeSize >= .accessibility1
        let tint = b.award != nil ? b.tint : Theme.accent
        return HStack(spacing: 12) {
            Image(systemName: b.icon)
                .font(.system(size: 17, weight: .semibold)).foregroundStyle(tint)
                .frame(width: 40, height: 40).background(tint.opacity(0.2), in: Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(b.title).font(.system(size: 15, weight: .bold)).foregroundStyle(Theme.ink)
                Text(b.subtitle).font(.system(size: 13)).foregroundStyle(Theme.slate)
            }
            .lineLimit(large ? nil : 1)
            .fixedSize(horizontal: false, vertical: large)
            .dynamicTypeSize(...DynamicTypeSize.accessibility2)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
        .frame(maxWidth: .infinity, minHeight: Self.cardHeight, maxHeight: large ? nil : Self.cardHeight, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private static let cardHeight: CGFloat = 60
}

/// A real passport stamp (same look as the Passport pages) pressing onto a picture.
struct MarkedStamp: View {
    let place: Place
    let visit: Visit
    let catalog: Catalog
    var size: CGFloat = 160
    @Environment(AppSettings.self) private var settings

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var landed = false
    @State private var ring = false

    var body: some View {
        let code = place.primaryCountry(home: settings.homeCountry(in: catalog)) ?? ""
        let ink = PassportInk.forCountry(code)
        ZStack {
            if !reduceMotion {
                Circle()
                    .strokeBorder(ink.color(dark: false).opacity(0.35), lineWidth: 3)
                    .frame(width: size * 0.8, height: size * 0.8)
                    .scaleEffect(ring ? 1.5 : 0.7)
                    .opacity(ring ? 0 : 0.8)
            }
            VisaStamp(placeName: place.name,
                      region: place.countryCodes.count == 1 ? place.allRegions.first : nil,
                      country: catalog.profile(for: code)?.name ?? code,
                      date: visit.visitedAt,
                      symbol: .forPlace(place),
                      ink: ink,
                      rotation: VisaStamp.rotation(for: place.id, seed: visit.stampSeed),
                      size: size)
                .background(Circle().fill(Theme.paper.opacity(0.9)).padding(size * 0.04))
                .environment(\.colorScheme, .light)
                .scaleEffect(reduceMotion || landed ? 1 : 1.8)
                .rotationEffect(reduceMotion || landed ? .zero : .degrees(-20))
                .opacity(landed ? 0.92 : 0)
        }
        .frame(width: size, height: size)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear {
            if reduceMotion {
                withAnimation(.easeIn(duration: 0.2)) { landed = true }
            } else {
                withAnimation(.spring(response: 0.45, dampingFraction: 0.55)) { landed = true }
                withAnimation(.easeOut(duration: 0.7)) { ring = true }
            }
        }
    }
}

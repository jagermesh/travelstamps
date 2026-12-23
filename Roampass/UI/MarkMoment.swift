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
    /// Set for a level-up notice (title "New rank"): the traveler level index; the notice shows its emblem instead of the symbol circle.
    var rankLevel: Int? = nil
}

@MainActor @Observable
final class MarkMoment {

    /// Place whose stamp is shown. Cleared when the visit is removed or the owning screen goes away.
    private(set) var stampedPlaceID: String?
    private(set) var banners: [MilestoneBanner] = []
    private var task: Task<Void, Never>?
    private var queue: [MilestoneBanner] = []
    private var awardsTask: Task<Void, Never>?
    /// The award state a running diff will end in; the next mark builds on it.
    private var inFlightAfter: AwardState?
    /// The earned award ids after the last mark, for the visited ids then: the next mark starts from them.
    private var lastEarned: (state: AwardState, remembered: [RememberedCompletion], earned: Set<String>)?
    /// The remembered completion medals (set once by the app); an award restored from memory is never announced.
    static var completions: CompletionLedger?

    /// What the awards depend on: the visited places and the places with a check-in.
    struct AwardState: Equatable, Sendable { var visited: Set<String>; var checkedIn: Set<String> }
    /// True while a finger is on a notice: the dismiss timer pauses.
    private var touching = false
    func setTouching(_ value: Bool) { touching = value }

    /// Marks the place and starts the moment. `visitedBefore` must be the visited ids from before this call,
    /// so the new place is not counted in its own milestones.
    func mark(_ place: Place, visitedBefore: Set<String>, catalog: Catalog, home: String, store: VisitStore, stamp: Bool = true,
              checkedIn: Bool = false, announceCheckIn: Bool = true, spoken: String? = nil) {
        let isNew = !visitedBefore.contains(place.id)
        let checkedBefore = store.checkedInPlaceIDs()
        let milestones = VisitMilestones.after(marking: place.id, visitedBefore: visitedBefore, catalog: catalog, homeCountry: home)
        if checkedIn { store.checkIn(placeID: place.id) } else { store.markVisited(placeID: place.id) }
        guard isNew || checkedIn else { speak(spoken, []); return }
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
        guard isNew || addsCheckIn else { speak(spoken, lines); show(lines); return }
        var after = AwardState(visited: visitedBefore, checkedIn: checkedBefore)
        after.visited.insert(place.id)
        if checkedIn { after.checkedIn.insert(place.id) }
        // A second mark that arrives while the first diff is still running waits for it and builds on its result, so the
        // first mark's medals are never lost or announced twice.
        let previous = awardsTask
        let inFlight = inFlightAfter
        inFlightAfter = after
        awardsTask = Task { [weak self] in
            await previous?.value
            guard !Task.isCancelled, let self else { return }
            var key = AwardState(visited: visitedBefore, checkedIn: checkedBefore)
            if let inFlight { key.visited.formUnion(inFlight.visited); key.checkedIn.formUnion(inFlight.checkedIn) }
            let remembered = Self.completions?.items ?? []
            let cached = self.lastEarned.flatMap { $0.state == key && $0.remembered == remembered ? $0.earned : nil }
            let diff = await Task.detached(priority: .userInitiated) {
                Self.diff(before: key, adding: place.id, checkIn: checkedIn, catalog: catalog, home: home, knownBefore: cached,
                          remembered: remembered)
            }.value
            guard !Task.isCancelled else { return }
            var done = key
            done.visited.insert(place.id)
            if checkedIn { done.checkedIn.insert(place.id) }
            self.lastEarned = (done, remembered, diff.earnedAfter)
            // Completion medals this action earned are remembered for good (the ledger ignores a demo run).
            Self.completions?.remember(diff.newlyCompleted)
            if self.inFlightAfter == after { self.inFlightAfter = nil }
            // Medals first (at most three, never dropped for a short notice), the remaining slots go to the short notices
            // (check-in, country, stamp, count); shown short notices first, then the medal cards.
            let medals = diff.awards.prefix(3)
            let short = isNew ? Self.banners(for: milestones, catalog: catalog,
                                             dropPlaceCount: medals.contains { $0.series == .places },
                                             dropFirstStamp: medals.contains { $0.id == "places.1" }) : []
            let rank = diff.levelUp.map(Self.rankBanner)
            let lines = Array((lines + short).prefix(max(0, 3 - medals.count - (rank == nil ? 0 : 1))))
            let all = lines + medals.map(Self.awardBanner) + (rank.map { [$0] } ?? [])
            self.speak(spoken, all)
            self.show(all)
        }
    }

    /// A quiet one-line message in the banner style (no stamp, no milestones).
    func say(icon: String, title: String, subtitle: String) {
        speak(nil, [.init(icon: icon, tint: Theme.bannerBlue, title: title, subtitle: subtitle)])
        show([.init(icon: icon, tint: Theme.bannerBlue, title: title, subtitle: subtitle)])
    }

    /// An award notice (the medal card): the badge, its title and what it means.
    func announce(award: Award) {
        speak(nil, [Self.awardBanner(award)])
        show([Self.awardBanner(award)])
    }

    /// The level-up notice: "New rank" and the level name; the card draws the level's emblem.
    static func rankBanner(_ level: TravelerLevel) -> MilestoneBanner {
        .init(icon: "", tint: Theme.ocean, title: "New rank", subtitle: level.name, rankLevel: level.index)
    }

    static func awardBanner(_ award: Award) -> MilestoneBanner {
        .init(icon: award.symbol, tint: award.tint, title: "Badge earned", subtitle: award.title, award: award)
    }

    /// Award ids in `after` that are not in `before`, in series order and highest threshold first within a series; at most three.
    /// Pure: the whole diff logic of the live award notices.
    nonisolated static func newlyEarned(before: Set<String>, after: [AwardSeriesResult], limit: Int = 3) -> [Award] {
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
                                 knownBefore: Set<String>? = nil, remembered: [RememberedCompletion] = [])
        -> (awards: [Award], earnedAfter: Set<String>, newlyCompleted: [RememberedCompletion], levelUp: TravelerLevel?) {
        func visits(_ state: AwardState) -> [Visit] {
            let now = Date()
            return state.visited.map {
                Visit(id: UUID(), placeID: $0, visitedAt: now, note: "", inscription: "", stampSeed: 0, createdAt: now, updatedAt: now,
                      checkedInAt: state.checkedIn.contains($0) ? now : nil)
            }
        }
        var next = before
        next.visited.insert(placeID)
        if checkIn { next.checkedIn.insert(placeID) }
        let beforeIDs = knownBefore ?? Awards.earnedMedalIDs(visits: visits(before), catalog: catalog, homeCountry: home, remembered: remembered)
        let nextVisits = visits(next)
        let dated = Awards.datedVisits(nextVisits, catalog: catalog, homeCountry: home)
        let after = Awards.compute(dated: dated, catalog: catalog, homeCountry: home, remembered: remembered)
        let collections = Awards.collections(dated: dated, remembered: remembered).flatMap(\.earned)
        let known = Set(remembered.map(\.id))
        let fresh = (after.flatMap(\.earned) + collections).filter { $0.isCompletion && !known.contains($0.id) }
            .compactMap { a in a.earnedAt.map { RememberedCompletion(id: a.id, date: $0) } }
        // Ladder medals first, then collection completions, then collection items (a cross-border place can earn several).
        var awards = newlyEarned(before: beforeIDs, after: after, limit: .max)
        awards += collections.filter { $0.isCompletion && !beforeIDs.contains($0.id) }
        awards += collections.filter { !$0.isCompletion && !beforeIDs.contains($0.id) }
        let ids = Set(after.flatMap(\.earned).map(\.id)).union(collections.map(\.id))
        // The traveler rank before and after this very action (derived from the visits, nothing stored).
        let rankBefore = TravelerRank.compute(visits: visits(before), catalog: catalog, homeCountry: home).points
        let rankAfter = TravelerRank.compute(visits: nextVisits, catalog: catalog, homeCountry: home).points
        return (Array(awards.prefix(3)), ids, fresh, TravelerRank.levelUp(fromPoints: rankBefore, toPoints: rankAfter))
    }

    nonisolated static func newAwards(before visitedBefore: Set<String>, adding placeID: String, catalog: Catalog, home: String) -> [Award] {
        diff(before: AwardState(visited: visitedBefore, checkedIn: []), adding: placeID, checkIn: false, catalog: catalog, home: home).awards
    }

    /// The visit was removed: the stamp fades out (the owner animates on this change) and banners go.
    func unmarked() {
        reset()
        stampedPlaceID = nil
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
        reset()
        stampedPlaceID = nil
    }

    private func reset() {
        task?.cancel(); awardsTask?.cancel()
        task = nil; awardsTask = nil; inFlightAfter = nil
        queue = []
        touching = false
        banners = []
    }

    /// VoiceOver: one announcement per action, the caller's text first ("Marked as visited") then the notices.
    private func speak(_ spoken: String?, _ lines: [MilestoneBanner]) {
        let text = ([spoken].compactMap { $0 } + lines.map { "\($0.title). \($0.subtitle)" }).joined(separator: ". ")
        if !text.isEmpty { UIAccessibility.post(notification: .announcement, argument: text) }
    }

    /// Notices show one at a time, in order, each for 5 seconds (medals included). Lines from a later action queue behind
    /// the ones still waiting. The timer pauses while the notice is touched and never runs out with VoiceOver on (the user
    /// dismisses it); a dismissal moves on to the next.
    private func show(_ lines: [MilestoneBanner]) {
        guard !lines.isEmpty else { return }
        queue.append(contentsOf: lines)
        guard task == nil else { return }
        task = Task { [weak self] in
            // A very short pause lets a previous notice leave first.
            try? await Task.sleep(for: .milliseconds(30))
            while let self, !Task.isCancelled, !self.queue.isEmpty {
                let line = self.queue.removeFirst()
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
            if !Task.isCancelled { self?.task = nil }
        }
    }

    /// How long one notice stays, in seconds.
    static let noticeDuration = 5.0

    /// New country first, then first stamp, then the place count; at most two are shown.
    static func banners(for milestones: [VisitMilestone], catalog: Catalog, dropPlaceCount: Bool = false, dropFirstStamp: Bool = false) -> [MilestoneBanner] {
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
            case .firstStampEver where dropFirstStamp: break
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

/// Hosts the notices of the screens inside the tab bar ONCE, at the root, above the tab content, the pushed screens and their round
/// buttons (a notice shown inside a pushed screen would sit below the navigation bar buttons). Screens register their own
/// `MarkMoment` with `hostedMilestoneBanners`; separately presented screens (sheets) keep `milestoneBanners`.
@MainActor @Observable
final class BannerCenter {
    private(set) var moments: [MarkMoment] = []
    func add(_ moment: MarkMoment) { if !moments.contains(where: { $0 === moment }) { moments.append(moment) } }
    func remove(_ moment: MarkMoment) { moments.removeAll { $0 === moment } }
}

/// The root host of the `BannerCenter`: a transparent window above the app window (so above tab content, pushed screens and their
/// navigation bars, round buttons, sheets and full-screen covers). Only a visible notice takes touches, everything else passes
/// through to the app. Notices are never part of any screen's content flow.
@MainActor
enum BannerWindowHost {
    private final class PassthroughWindow: UIWindow {
        override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
            let hit = super.hitTest(point, with: event)
            return hit === rootViewController?.view ? nil : hit
        }
    }
    private static var window: UIWindow?
    private static var boundCenter: ObjectIdentifier?
    private static var boundRouter: ObjectIdentifier?

    /// The scene the notices are shown in: the active one, else an inactive foreground one.
    private static func targetScene() -> UIWindowScene? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        return scenes.first { $0.activationState == .foregroundActive } ?? scenes.first { $0.activationState == .foregroundInactive }
    }

    /// Installs the window, or rebinds it when the center or router changed, or when its scene went away (a reconnected scene).
    static func install(center: BannerCenter, router: AppRouter, settings: AppSettings) {
        if let w = window, w.windowScene != nil,
           boundCenter == ObjectIdentifier(center), boundRouter == ObjectIdentifier(router) { return }
        guard let scene = targetScene() else { return }
        window?.isHidden = true
        let host = UIHostingController(rootView: BannerCenterOverlay(center: center).environment(router).environment(center).environment(settings).appearanceChoice())
        host.view.backgroundColor = .clear
        let w = PassthroughWindow(windowScene: scene)
        w.windowLevel = .normal + 10
        w.backgroundColor = .clear
        w.rootViewController = host
        w.isHidden = false
        window = w
        boundCenter = ObjectIdentifier(center)
        boundRouter = ObjectIdentifier(router)
    }
}

/// The notices of every registered `MarkMoment`, stacked at the top.
struct BannerCenterOverlay: View {
    let center: BannerCenter
    /// The notices live in their own window, outside the app's view tree, so the badge style (the "New rank" emblem) is passed on here.
    @Environment(AppSettings.self) private var settings: AppSettings?
    var body: some View {
        ZStack(alignment: .top) {
            ForEach(Array(center.moments.enumerated()), id: \.offset) { _, moment in
                MilestoneBanners(moment: moment)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .environment(\.badgeStyle, settings?.badgeStyle ?? BadgeStyle.default)
        .zIndex(1000)
    }
}

private struct HostedBanners: ViewModifier {
    let moment: MarkMoment
    @Environment(BannerCenter.self) private var center: BannerCenter?
    func body(content: Content) -> some View {
        if let center {
            content.onAppear {
                center.add(moment)
                #if DEBUG
                if UserDefaults.standard.bool(forKey: "RoampassNoticeDemo") {
                    Task { try? await Task.sleep(for: .seconds(1)); moment.say(icon: "checkmark", title: "Notice demo", subtitle: "Shown by this screen's host") }
                }
                #endif
            }.onDisappear { center.remove(moment) }
        } else {
            content.milestoneBanners(moment)
        }
    }
}

extension View {
    /// The notices of `moment` are shown by the root host above every screen and button (see `BannerCenter`).
    func hostedMilestoneBanners(_ moment: MarkMoment) -> some View { modifier(HostedBanners(moment: moment)) }
}

extension View {
    /// The one place every screen shows milestone notices: a top overlay below the status bar, above all of the screen's content
    /// (hero buttons included), not scrolling with the page. Sheets and screens that are presented separately apply it themselves.
    func milestoneBanners(_ moment: MarkMoment, topInset: CGFloat = 0) -> some View {
        overlay(alignment: .top) {
            MilestoneBanners(moment: moment).padding(.top, topInset).zIndex(1000)
                .accessibilitySortPriority(1000)
        }
    }
}

/// Notices that drop in from the top edge, one at a time: a soft card for short milestones, a medal card for awards.
/// Tap or swipe up dismisses.
struct MilestoneBanners: View {
    let moment: MarkMoment
    var edge: Edge = .top
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var scheme
    @Environment(AppRouter.self) private var router: AppRouter?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    /// How far the finger has pulled the notice up (never down): the card follows it, then leaves or springs back.
    @State private var dragY: CGFloat = 0
    @State private var dismissing = false
    /// True while a finger is on a notice (pauses the dismiss timer); a GestureState, so a cancelled touch clears it by itself.
    @GestureState private var pressing = false
    @GestureState private var swiping = false
    /// Card height and icon circle follow Dynamic Type (60 and 40 pt at the default size).
    @ScaledMetric(relativeTo: .body) private var cardHeight: CGFloat = 60
    @ScaledMetric(relativeTo: .body) private var iconSize: CGFloat = 40

    var body: some View {
        VStack(spacing: 8) {
            ForEach(moment.banners) { banner in
                card(banner)
                    .shadow(color: scheme == .dark ? .black.opacity(0.45) : Theme.ink.opacity(0.16), radius: 18, y: 6)
                    // Announced on appearance; reachable (to dismiss) only when VoiceOver is running.
                    .accessibilityHidden(!UIAccessibility.isVoiceOverRunning)
                    .accessibilityElement(children: .combine)
                    .accessibilityHint(banner.award != nil && router != nil ? "Opens Progress" : "Double tap to dismiss")
                    .accessibilityAddTraits(.isButton)
                    .accessibilityAction(named: "Dismiss") { moment.dismissBanners() }
                    // A badge notice opens Awards on that badge; every other notice just dismisses. A swipe up never navigates.
                    .onTapGesture {
                        if let award = banner.award, let router { router.showAward(award) }
                        moment.dismissBanners()
                    }
                    .offset(y: dragY)
                    // Swipe up (the system notice feel): the card follows the finger and leaves past a short pull or a flick; a
                    // shorter pull springs back. Tap still dismisses (a drag needs 8 pt first). One mechanism for every screen.
                    // The global space matters: the card itself moves with the finger (`offset` above), so a local translation
                    // would shrink back toward zero while dragging and the swipe would never reach the dismiss threshold.
                    .gesture(DragGesture(minimumDistance: 8, coordinateSpace: .global)
                        .updating($swiping) { _, state, _ in state = true }
                        .onChanged { value in dragY = min(0, value.translation.height) }
                        .onEnded { value in
                            if value.translation.height < -24 || value.predictedEndTranslation.height < -80 {
                                dismissing = true
                                moment.dismissBanners()
                            }
                        })
                    // Touch-down pauses the dismiss timer; this gesture never dismisses and never takes the tap or the swipe.
                    .simultaneousGesture(DragGesture(minimumDistance: 0, coordinateSpace: .global).updating($pressing) { _, state, _ in state = true })
                    .transition(reduceMotion ? .opacity : .move(edge: edge).combined(with: .opacity))
            }
        }
        .padding(.horizontal, 14).padding(.top, 6).padding(.bottom, 8)
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
        .allowsHitTesting(!moment.banners.isEmpty)
        .onTapGesture { moment.dismissBanners() }
        .onChange(of: moment.banners.isEmpty) { _, empty in
            if empty { var t = Transaction(); t.disablesAnimations = true; withTransaction(t) { dragY = 0; dismissing = false } }
        }
        .onChange(of: pressing) { _, now in moment.setTouching(now) }
        // A swipe that ended or was cancelled without leaving: the card springs back.
        .onChange(of: swiping) { _, now in
            guard !now else { return }
            DispatchQueue.main.async {
                if !dismissing { withAnimation(reduceMotion ? nil : .spring(duration: 0.25)) { dragY = 0 } }
            }
        }
        .onDisappear { moment.setTouching(false) }
    }

    /// The one notice for every kind (a warm cream / raised surface card): a 40 pt circle at the left with a tinted fill holding the symbol (the
    /// badge symbol in its series tint for awards, mappin / flag.fill / location.fill in the accent colour for milestones),
    /// then a bold title and one secondary line, each on one line. One fixed height for all kinds, so the queue never jumps;
    /// at accessibility sizes every kind grows the same way (text wraps, the card gets taller).
    private func card(_ b: MilestoneBanner) -> some View {
        let large = dynamicTypeSize >= .accessibility1
        let tint = b.award != nil ? b.tint : Theme.accent
        return HStack(spacing: 12) {
            if let level = b.rankLevel {
                RankEmblem(level: level, size: iconSize).accessibilityHidden(true)
            } else {
                SymbolIcon(b.icon)
                    .font(.system(size: iconSize * 0.43, weight: .semibold)).foregroundStyle(tint)
                    .frame(width: iconSize, height: iconSize).background(tint.opacity(0.2), in: Circle())
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(b.title).font(.subheadline.weight(.bold)).foregroundStyle(Theme.ink)
                Text(b.subtitle).font(.footnote).foregroundStyle(Theme.slate)
            }
            .lineLimit(large ? nil : 1)
            .fixedSize(horizontal: false, vertical: large)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
        .frame(maxWidth: .infinity, minHeight: cardHeight, maxHeight: large ? nil : cardHeight, alignment: .leading)
        .background(Self.noticeFill, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Self.noticeBorder, lineWidth: 0.7))
        .shadow(color: .black.opacity(0.10), radius: 8, x: 0, y: 3)
    }

    /// The notice surface: a very light warm cream in light mode (clearly apart from the white cards and the blue-grey screen),
    /// a raised blue-grey surface a step lighter than the dark screen in dark mode. Local to this view (not an art token).
    private static let noticeFill = Color(light: 0xF4EBDC, dark: 0x1D2838)
    private static let noticeBorder = Color(light: 0xE2D4BD, dark: 0x2F3E54)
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
        let code = place.primaryCountry(home: settings.displayHome(for: place, in: catalog)) ?? ""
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

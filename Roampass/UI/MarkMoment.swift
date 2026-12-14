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
}

@MainActor @Observable
final class MarkMoment {

    /// Place whose stamp is shown. Cleared when the visit is removed or the owning screen goes away.
    private(set) var stampedPlaceID: String?
    private(set) var banners: [MilestoneBanner] = []
    private var task: Task<Void, Never>?

    /// Marks the place and starts the moment. `visitedBefore` must be the visited ids from before this call,
    /// so the new place is not counted in its own milestones.
    func mark(_ place: Place, visitedBefore: Set<String>, catalog: Catalog, home: String, store: VisitStore, stamp: Bool = true,
              checkedIn: Bool = false, announceCheckIn: Bool = true) {
        let isNew = !visitedBefore.contains(place.id)
        let milestones = VisitMilestones.after(marking: place.id, visitedBefore: visitedBefore, catalog: catalog, homeCountry: home)
        if checkedIn { store.checkIn(placeID: place.id) } else { store.markVisited(placeID: place.id) }
        guard isNew || checkedIn else { return }
        var lines: [MilestoneBanner] = []
        if isNew {
            if stamp { stampedPlaceID = place.id }
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            lines = Self.banners(for: milestones, catalog: catalog)
        }
        if checkedIn && announceCheckIn {
            lines.insert(.init(icon: "location.fill", tint: Theme.bannerBlue, title: "Checked in at \(place.name)",
                               subtitle: isNew ? "Added to your passport" : "Visit confirmed"), at: 0)
        }
        show(lines)
    }

    /// A quiet one-line message in the banner style (no stamp, no milestones).
    func say(icon: String, title: String, subtitle: String) {
        show([.init(icon: icon, tint: Theme.bannerBlue, title: title, subtitle: subtitle)])
    }

    /// The visit was removed: the stamp fades out (the owner animates on this change) and banners go.
    func unmarked() {
        task?.cancel()
        stampedPlaceID = nil
        banners = []
    }

    /// The stamp moment is over (another place was selected); the card shows only the Visited badge again.
    func endStamp() { stampedPlaceID = nil }

    func dismissBanners() {
        guard !banners.isEmpty else { return }
        task?.cancel()
        withAnimation(.easeIn(duration: 0.25)) { banners = [] }
    }

    /// Leaving the screen cancels everything pending.
    func cancel() {
        task?.cancel()
        banners = []
        stampedPlaceID = nil
    }

    private func show(_ lines: [MilestoneBanner]) {
        task?.cancel()
        withAnimation(.easeIn(duration: 0.2)) { banners = [] }
        guard !lines.isEmpty else { return }
        UIAccessibility.post(notification: .announcement,
                             argument: lines.map { "\($0.title). \($0.subtitle)" }.joined(separator: ". "))
        task = Task { [weak self] in
            // Staggered entrance, 0.15 s apart; a short pause lets a previous banner leave first.
            try? await Task.sleep(for: .milliseconds(120))
            for line in lines {
                guard !Task.isCancelled, let self else { return }
                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { self.banners.append(line) }
                try? await Task.sleep(for: .milliseconds(150))
            }
            try? await Task.sleep(for: .seconds(6))
            guard !Task.isCancelled else { return }
            withAnimation(.easeIn(duration: 0.3)) { self?.banners = [] }
        }
    }

    /// New country first, then first stamp, then the place count; at most two are shown.
    static func banners(for milestones: [VisitMilestone], catalog: Catalog) -> [MilestoneBanner] {
        let gold = Theme.bannerGold
        let blue = Theme.bannerBlue
        var lines: [MilestoneBanner] = []
        for m in milestones {
            if case let .newCountry(code, ordinal) = m {
                lines.append(.init(icon: "globe.europe.africa.fill", tint: blue, title: "New country!",
                                   subtitle: "\(catalog.profile(for: code)?.name ?? code) \u{00B7} country #\(ordinal)"))
            }
        }
        for m in milestones {
            switch m {
            case .firstStampEver:
                lines.append(.init(icon: "sparkles", tint: gold, title: "Your first stamp!", subtitle: "Welcome to your passport"))
            case let .placeCount(n):
                lines.append(.init(icon: "star.fill", tint: gold, title: "\(n) places visited", subtitle: "Keep exploring"))
            case .newCountry: break
            }
        }
        return Array(lines.prefix(2))
    }
}

/// Notification-style banners that drop in from the top edge. Solid dark navy in both appearances.
struct MilestoneBanners: View {
    let moment: MarkMoment
    /// `.bottom` keeps the banners clear of the header buttons of root screens (they sit above the tab bar).
    var edge: Edge = .top
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 8) {
            ForEach(moment.banners) { banner in
                row(banner)
                    .transition(reduceMotion ? .opacity : .move(edge: edge).combined(with: .opacity))
            }
        }
        .padding(.horizontal, 14).padding(.top, 6).padding(.bottom, 8)
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
        .allowsHitTesting(!moment.banners.isEmpty)
        .onTapGesture { moment.dismissBanners() }
        .gesture(DragGesture(minimumDistance: 8).onEnded { if $0.translation.height < -8 { moment.dismissBanners() } })
    }

    private func row(_ b: MilestoneBanner) -> some View {
        HStack(spacing: 12) {
            Image(systemName: b.icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(b.tint)
                .frame(width: 36, height: 36)
                .background(b.tint.opacity(0.18), in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(b.title).font(.system(size: 15, weight: .semibold)).foregroundStyle(.white)
                Text(b.subtitle).font(.system(size: 13)).foregroundStyle(.white.opacity(0.72))
            }
            .dynamicTypeSize(...DynamicTypeSize.accessibility2)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 12).padding(.vertical, 10)
        .background(Theme.bannerSurface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Theme.bannerBlue, lineWidth: 1))
        .shadow(color: .black.opacity(0.3), radius: 10, y: 4)
        .accessibilityHidden(true)
    }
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
                      symbol: .forBiome(place.biome, subtype: place.subtype),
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

import SwiftUI
import SwiftData

struct RootView: View {
    let setup: PersistenceSetup
    @Environment(CatalogLoader.self) private var loader
    @Environment(AppSettings.self) private var settings
    @Environment(VisitStore.self) private var store
    @Environment(TipLedger.self) private var tipLedger

    var body: some View {
        Group {
            switch loader.state {
            case .loading:
                VStack(spacing: 16) {
                    ProgressView()
                    Text("Loading places…").font(Theme.rounded(.subheadline)).foregroundStyle(Theme.slate)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .accessibilityElement(children: .combine)
            case .failed(let message):
                VStack(spacing: 16) {
                    EmptyStateView(title: "Catalog unavailable", message: message, systemImage: "exclamationmark.triangle")
                    Button("Try Again") { Task { await loader.load() } }.buttonStyle(.borderedProminent).tint(Theme.buttonBlue)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .loaded(let catalog):
                MainTabs(catalog: catalog)
            }
        }
        .background(Theme.canvas.ignoresSafeArea())
        .alert("Something went wrong", isPresented: Binding(get: { store.lastError != nil },
                                                           set: { if !$0 { store.lastError = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { Text(store.lastError ?? "") }
        .task {
            settings.persistence = setup.mode
            settings.fallbackReason = setup.fallbackReason
            if case .loading = loader.state { await loader.load() }
            #if DEBUG
            if case .loaded(let catalog) = loader.state { DemoData.seedIfRequested(store: store, settings: settings, tips: tipLedger, catalog: catalog) }
            #endif
        }
    }
}

/// Shared navigation state of the tab bar: the selected tab and a group that Explore should open next.
@MainActor @Observable
final class AppRouter {
    enum Tab: Hashable { case journey, explore, awards, settings }
    var tab: Tab = .explore
    /// Set by a Journey ring; Explore consumes it (resets to its root, then pushes the group's list).
    var pendingGroup: (group: PlaceGroup, scope: Scope, home: String)?
    /// Set by the "No categories selected" empty state of Explore: Settings scrolls to the Interests section when it opens.
    var settingsScrollsToInterests = false
    /// Set by a tap on a "Badge earned" notice; Awards expands the matching collection or scrolls to the badge, then clears it.
    var focusedAward: Award?
    /// Set by Journey's "Badges" page: the Progress tab shows its Badges segment, then clears it.
    var showsAwardsSegment = false
    /// True while the welcome tour is open (first launch, or "Welcome tour" in Settings).
    var showsOnboarding = false
    /// Bumped when the already selected Explore tab item is tapped again: Explore leaves its map and shows the list.
    var exploreRetapTick = 0
    /// Bumped to close presented sheets (Settings, Check in) before switching tabs.
    var dismissPresentationsTick = 0

    /// Opens the Awards tab on `award` (closing any sheet first).
    func showAward(_ award: Award) {
        dismissPresentationsTick += 1
        focusedAward = award
        tab = .awards
    }

    #if DEBUG
    /// Screenshot helper (debug builds only): `-RoampassTab journey|progress|awards` opens that tab.
    init() {
        switch UserDefaults.standard.string(forKey: "RoampassTab") {
        case "journey": tab = .journey
        case "progress", "awards": tab = .awards
        default: break
        }
    }
    #endif

    func openInExplore(_ group: PlaceGroup, scope: Scope, home: String) {
        pendingGroup = (group, scope, home)
        tab = .explore
    }
}

struct MainTabs: View {
    let catalog: Catalog
    @Environment(VisitStore.self) private var store
    @Query private var entities: [VisitEntity]
    @Environment(AppSettings.self) private var settings
    @Environment(CompletionLedger.self) private var completions
    private typealias Tab = AppRouter.Tab
    @State private var router = AppRouter()
    private var tab: Tab {
        get { router.tab }
        nonmutating set { router.tab = newValue }
    }
    /// Shared by the listing cards: milestone banners only, no stamp.
    @State private var listingMoment = MarkMoment()
    @State private var bannerCenter = BannerCenter()

    var body: some View {
        TabView(selection: Binding(get: { router.tab }, set: { new in
            // A tap on the item of the tab that is already shown is reported with the same value.
            if new == router.tab, new == .explore { router.exploreRetapTick += 1 } else { router.tab = new }
        })) {
            SearchView(catalog: catalog)
                .tabItem { Label("Explore", systemImage: "safari") }.tag(Tab.explore)
            DashboardView(catalog: catalog, openExplore: { tab = .explore })
                .tabItem { Label("Journey", systemImage: "figure.hiking") }.tag(Tab.journey)
            ProgressTabView(catalog: catalog, openExplore: { tab = .explore })
                .tabItem { Label("Progress", systemImage: "rosette") }.tag(Tab.awards)
            SettingsView(catalog: catalog)
                .tabItem { Label("Settings", systemImage: "slider.horizontal.3") }.tag(Tab.settings)
        }
        .environment(\.openSettings, { [router] in router.tab = .settings })
        .environment(listingMoment)
        .environment(router)
        .environment(bannerCenter)
        .fullScreenCover(isPresented: Binding(get: { router.showsOnboarding }, set: { router.showsOnboarding = $0 })) {
            OnboardingView(catalog: catalog) { Onboarding.markSeen(); router.showsOnboarding = false }
                .environment(router)
        }
        .onAppear {
            if Onboarding.shouldAutoShow() { router.showsOnboarding = true }
            bannerCenter.add(listingMoment)
            BannerWindowHost.install(center: bannerCenter, router: router, settings: settings)
        }
        #if DEBUG
        // `-RoampassNoticeDemo YES`: a notice every 6 s on whatever screen is open (also shown once by each screen's own host).
        .task {
            guard UserDefaults.standard.bool(forKey: "RoampassNoticeDemo") else { return }
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(6))
                listingMoment.say(icon: "checkmark", title: "Notice demo", subtitle: "Shown by the root host")
            }
        }
        #endif
        .onAppear { store.catalog = catalog; store.cleanupDuplicates() }
        // Seasonal place art follows the visit date of a visited place (today for the others).
        .task(id: entities.map { "\($0.placeID)|\($0.visitedAt?.timeIntervalSince1970 ?? 0)" }) {
            var dates: [String: Date] = [:]
            for e in entities { if let d = e.visitedAt, dates[e.placeID].map({ d < $0 }) ?? true { dates[e.placeID] = d } }
            BundledPlaceArt.setVisitDates(dates)
        }
        // Remembers completion medals earned by computation (app launch, marks, a grown catalog); never without visits.
        .task(id: entities.count) {
            guard !entities.isEmpty else { return }
            let visits = VisitResolver.resolve(entities.map(\.visit), catalog: catalog)
            let home = settings.homeCountry(in: catalog)
            let remembered = completions.items
            let catalog = catalog
            let fresh = await Task.detached(priority: .utility) {
                Awards.newlyCompleted(visits: visits, catalog: catalog, homeCountry: home, remembered: remembered)
            }.value
            completions.remember(fresh)
        }
        .onChange(of: entities.count) { _, _ in store.cleanupDuplicates() }
    }
}

/// Resolved visits for a view's `@Query` results.
/// Keyed by the kept place id: a visit stored under a dropped duplicate (a catalog alias) counts for the kept place.
func resolvedVisits(_ entities: [VisitEntity], catalog: Catalog) -> [String: Visit] {
    Dictionary(uniqueKeysWithValues: VisitResolver.resolve(entities.map(\.visit), catalog: catalog).map { ($0.placeID, $0) })
}

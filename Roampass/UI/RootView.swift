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
                    Button("Try Again") { Task { await loader.load() } }.buttonStyle(.borderedProminent)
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
    enum Tab: Hashable { case journey, explore, progress, awards }
    var tab: Tab = .explore
    /// Set by a Journey ring; Explore consumes it (resets to its root, then pushes the group's list).
    var pendingGroup: (group: PlaceGroup, scope: Scope, home: String)?
    /// Set by Explore's "Customize": Settings scrolls to the Interests section when it opens.
    var settingsScrollsToInterests = false

    #if DEBUG
    /// Screenshot helper (debug builds only): `-RoampassTab journey|progress|awards` opens that tab.
    init() {
        switch UserDefaults.standard.string(forKey: "RoampassTab") {
        case "journey": tab = .journey
        case "progress": tab = .progress
        case "awards": tab = .awards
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
    @State private var showingSettings = false
    /// Shared by the listing cards: milestone banners only, no stamp.
    @State private var listingMoment = MarkMoment()

    var body: some View {
        TabView(selection: $router.tab) {
            SearchView(catalog: catalog)
                .tabItem { Label("Explore", systemImage: "safari") }.tag(Tab.explore)
            DashboardView(catalog: catalog, openExplore: { tab = .explore })
                .tabItem { Label("Journey", systemImage: "figure.hiking") }.tag(Tab.journey)
            ProgressTabView(catalog: catalog, openExplore: { tab = .explore })
                .tabItem { Label("Progress", systemImage: "chart.bar") }.tag(Tab.progress)
            AwardsView(catalog: catalog)
                .tabItem { Label("Awards", systemImage: "rosette") }.tag(Tab.awards)
        }
        .environment(\.openSettings, { showingSettings = true })
        .environment(listingMoment)
        .environment(router)
        .overlay(alignment: .top) { MilestoneBanners(moment: listingMoment) }
        // A sheet inherits the environment of where it is attached, not of modifiers applied inside it: pass the router explicitly.
        .sheet(isPresented: $showingSettings) { SettingsView(catalog: catalog).environment(router) }
        .onAppear { store.catalog = catalog; store.cleanupDuplicates() }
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

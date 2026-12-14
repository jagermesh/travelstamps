import SwiftUI
import SwiftData

struct RootView: View {
    let setup: PersistenceSetup
    @Environment(CatalogLoader.self) private var loader
    @Environment(AppSettings.self) private var settings
    @Environment(VisitStore.self) private var store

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
        }
    }
}

/// Shared navigation state of the tab bar: the selected tab and a group that Explore should open next.
@MainActor @Observable
final class AppRouter {
    enum Tab: Hashable { case journey, explore, passport, awards }
    var tab: Tab = .journey
    /// Set by a Journey ring; Explore consumes it (resets to its root, then pushes the group's list).
    var pendingGroup: (group: PlaceGroup, scope: Scope, home: String)?
    /// Set by Explore's "Customize": Settings scrolls to the Interests section when it opens.
    var settingsScrollsToInterests = false

    func openInExplore(_ group: PlaceGroup, scope: Scope, home: String) {
        pendingGroup = (group, scope, home)
        tab = .explore
    }
}

struct MainTabs: View {
    let catalog: Catalog
    @Environment(VisitStore.self) private var store
    @Query private var entities: [VisitEntity]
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
            DashboardView(catalog: catalog, openExplore: { tab = .explore })
                .tabItem { Label("Journey", systemImage: "figure.hiking") }.tag(Tab.journey)
            SearchView(catalog: catalog)
                .tabItem { Label("Explore", systemImage: "safari") }.tag(Tab.explore)
            PassportView(catalog: catalog, openExplore: { tab = .explore })
                // Custom passport-booklet icon (Assets.xcassets): outline, and filled with cut-outs when selected.
                .tabItem { Label("Passport", image: tab == .passport ? "TabPassportSelected" : "TabPassport") }.tag(Tab.passport)
            AwardsView(catalog: catalog)
                .tabItem { Label("Awards", systemImage: "rosette") }.tag(Tab.awards)
        }
        .environment(\.openSettings, { showingSettings = true })
        .environment(listingMoment)
        .environment(router)
        .overlay(alignment: .bottom) { MilestoneBanners(moment: listingMoment, edge: .bottom) }
        // A sheet inherits the environment of where it is attached, not of modifiers applied inside it: pass the router explicitly.
        .sheet(isPresented: $showingSettings) { SettingsView(catalog: catalog).environment(router) }
        .onAppear { store.cleanupDuplicates() }
        .onChange(of: entities.count) { _, _ in store.cleanupDuplicates() }
    }
}

/// Resolved visits for a view's `@Query` results.
func resolvedVisits(_ entities: [VisitEntity]) -> [String: Visit] {
    Dictionary(uniqueKeysWithValues: VisitResolver.resolve(entities.map(\.visit)).map { ($0.placeID, $0) })
}

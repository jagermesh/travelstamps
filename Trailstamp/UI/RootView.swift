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
            if case .loading = loader.state { await loader.load() }
        }
    }
}

struct MainTabs: View {
    let catalog: Catalog
    @Environment(VisitStore.self) private var store
    @Query private var entities: [VisitEntity]
    private enum Tab: Hashable { case journey, explore, passport, settings }
    @State private var tab: Tab = .journey

    var body: some View {
        TabView(selection: $tab) {
            DashboardView(catalog: catalog, openExplore: { tab = .explore })
                .tabItem { Label("Journey", systemImage: "figure.hiking") }.tag(Tab.journey)
            SearchView(catalog: catalog)
                .tabItem { Label("Explore", systemImage: "safari") }.tag(Tab.explore)
            PassportView(catalog: catalog)
                // Custom passport-booklet icon (Assets.xcassets): outline, and filled with cut-outs when selected.
                .tabItem { Label("Passport", image: tab == .passport ? "TabPassportSelected" : "TabPassport") }.tag(Tab.passport)
            SettingsView(catalog: catalog)
                .tabItem { Label("Settings", systemImage: "gearshape") }.tag(Tab.settings)
        }
        .onAppear { store.cleanupDuplicates() }
        .onChange(of: entities.count) { _, _ in store.cleanupDuplicates() }
    }
}

/// Resolved visits for a view's `@Query` results.
func resolvedVisits(_ entities: [VisitEntity]) -> [String: Visit] {
    Dictionary(uniqueKeysWithValues: VisitResolver.resolve(entities.map(\.visit)).map { ($0.placeID, $0) })
}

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

    var body: some View {
        TabView {
            DashboardView(catalog: catalog)
                .tabItem { Label("Dashboard", systemImage: "square.grid.2x2") }
            SearchView(catalog: catalog)
                .tabItem { Label("Search", systemImage: "magnifyingglass") }
            SettingsView(catalog: catalog)
                .tabItem { Label("Settings", systemImage: "gearshape") }
        }
        .onAppear { store.cleanupDuplicates() }
        .onChange(of: entities.count) { _, _ in store.cleanupDuplicates() }
    }
}

/// Resolved visits for a view's `@Query` results.
func resolvedVisits(_ entities: [VisitEntity]) -> [String: Visit] {
    Dictionary(uniqueKeysWithValues: VisitResolver.resolve(entities.map(\.visit)).map { ($0.placeID, $0) })
}

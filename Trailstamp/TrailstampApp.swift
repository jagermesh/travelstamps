import SwiftUI
import SwiftData

@main
struct TrailstampApp: App {
    private let setup: PersistenceSetup
    @State private var loader = CatalogLoader()
    @State private var settings = AppSettings()
    @State private var store: VisitStore

    init() {
        let setup = PersistenceFactory.make()
        self.setup = setup
        _store = State(initialValue: VisitStore(context: setup.container.mainContext))
    }

    var body: some Scene {
        WindowGroup {
            RootView(setup: setup)
                .environment(loader)
                .environment(settings)
                .environment(store)
                .tint(Theme.ocean)
        }
        .modelContainer(setup.container)
    }
}

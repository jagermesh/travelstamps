import SwiftUI
import SwiftData

@main
struct RoampassApp: App {
    private let setup: PersistenceSetup
    @State private var loader = CatalogLoader()
    @State private var detailsLoader = DetailsLoader()
    @State private var checkIn = CheckInService()
    @State private var tipJar = TipJarService()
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
                .environment(detailsLoader)
                .environment(checkIn)
                .environment(tipJar)
                .environment(settings)
                .environment(store)
                .tint(Theme.accent)
        }
        .modelContainer(setup.container)
    }
}

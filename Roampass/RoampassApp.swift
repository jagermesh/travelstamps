import SwiftUI
import SwiftData

@main
struct RoampassApp: App {
    private let setup: PersistenceSetup
    @State private var loader = CatalogLoader()
    @State private var detailsLoader: DetailsLoader
    @State private var storyLoader = StoryLoader()
    @State private var checkIn: CheckInService
    @State private var tipLedger: TipLedger
    @State private var completions: CompletionLedger
    @State private var tipJar: TipJarService
    @State private var settings = AppSettings()
    @State private var store: VisitStore

    init() {
        let setup = PersistenceFactory.make()
        self.setup = setup
        _store = State(initialValue: VisitStore(context: setup.container.mainContext))
        let details = DetailsLoader()
        _detailsLoader = State(initialValue: details)
        let checkInService = CheckInService()
        checkInService.detailsLoader = details
        _checkIn = State(initialValue: checkInService)
        let ledger = TipLedger()
        _tipLedger = State(initialValue: ledger)
        let completions = CompletionLedger()
        _completions = State(initialValue: completions)
        MarkMoment.completions = completions
        _tipJar = State(initialValue: TipJarService(ledger: ledger))
    }

    var body: some Scene {
        WindowGroup {
            RootView(setup: setup)
                .environment(loader)
                .environment(detailsLoader)
                .environment(storyLoader)
                .task { await storyLoader.load() }
                .task { settings.externalChangeLog = { ExploreLog.note("settings changed externally: \($0)") } }
                .environment(checkIn)
                .environment(tipJar)
                .environment(tipLedger)
                .environment(completions)
                .environment(settings)
                .environment(\.badgeStyle, settings.badgeStyle)
                .environment(store)
                .tint(Theme.accent)
                .appearanceChoice()
        }
        .modelContainer(setup.container)
    }
}

import Foundation
import Observation

/// Loads the `stories` table of the bundled `roampass.sqlite` once, off the main thread. A missing or unreadable database gives the empty index (no story cards).
@MainActor
@Observable
final class StoryLoader {
    private(set) var index: StoryIndex = .empty
    @ObservationIgnored private var started = false

    func load() async {
        guard !started else { return }
        started = true
        index = await Task.detached(priority: .utility) { () -> StoryIndex in
            guard let url = Bundle.main.url(forResource: "roampass", withExtension: "sqlite") else { return .empty }
            return (try? StoryIndex(databaseAt: url)) ?? .empty
        }.value
    }
}

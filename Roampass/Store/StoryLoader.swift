import Foundation
import Observation

/// Loads the bundled `stories.json` once, off the main thread. A missing or unreadable file gives the empty index (no story cards).
@MainActor
@Observable
final class StoryLoader {
    private(set) var index: StoryIndex = .empty
    @ObservationIgnored private var started = false

    func load() async {
        guard !started else { return }
        started = true
        index = await Task.detached(priority: .utility) { () -> StoryIndex in
            guard let url = Bundle.main.url(forResource: "stories", withExtension: "json"),
                  let data = try? Data(contentsOf: url) else { return .empty }
            return StoryIndex(data: data)
        }.value
    }
}

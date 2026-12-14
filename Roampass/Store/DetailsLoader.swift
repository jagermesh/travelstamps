import Foundation
import Observation

/// Lazily loads the bundled `details.json` once and keeps it in memory.
/// A missing or invalid file yields `nil` details; `loadError` is for debugging only.
@MainActor
@Observable
final class DetailsLoader {
    /// Debug-only description of why details are unavailable. Never shown to users.
    private(set) var loadError: String?

    @ObservationIgnored private var catalog: DetailsCatalog?
    @ObservationIgnored private var loadTask: Task<DetailsCatalog?, Never>?

    func details(for placeID: String) async -> PlaceDetails? {
        if let catalog { return catalog.details(for: placeID) }
        let task: Task<DetailsCatalog?, Never>
        if let loadTask {
            task = loadTask
        } else {
            task = Task.detached(priority: .userInitiated) { () -> DetailsCatalog? in
                guard let url = Bundle.main.url(forResource: "details", withExtension: "json"),
                      let data = try? Data(contentsOf: url) else { return nil }
                return try? DetailsCatalog.decode(from: data)
            }
            loadTask = task
        }
        let loaded = await task.value
        if let loaded {
            catalog = loaded
            loadError = nil
        } else if catalog == nil {
            loadError = "details.json is missing or invalid"
        }
        return loaded?.details(for: placeID)
    }
}

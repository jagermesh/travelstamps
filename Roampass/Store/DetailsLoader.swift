import Foundation
import Observation

/// Lazily loads the bundled `roampass.sqlite` (table `details`) once and keeps it in memory.
/// A missing or invalid file yields `nil` details; `loadError` is for debugging only.
@MainActor
@Observable
final class DetailsLoader {
    /// Debug-only description of why details are unavailable. Never shown to users.
    private(set) var loadError: String?

    @ObservationIgnored private var catalog: DetailsCatalog?
    @ObservationIgnored private var loadTask: Task<DetailsCatalog?, Never>?

    func details(for placeID: String) async -> PlaceDetails? {
        await catalog()?.details(for: placeID)
    }

    /// The one shared, lazily opened catalog (nil when the file is missing or unreadable).
    func catalog() async -> DetailsCatalog? {
        if let catalog { return catalog }
        let task: Task<DetailsCatalog?, Never>
        if let loadTask {
            task = loadTask
        } else {
            task = Task.detached(priority: .userInitiated) { () -> DetailsCatalog? in
                guard let url = Bundle.main.url(forResource: "roampass", withExtension: "sqlite") else { return nil }
                return try? DetailsCatalog(combinedDatabaseURL: url)
            }
            loadTask = task
        }
        let loaded = await task.value
        if let loaded {
            catalog = loaded
            loadError = nil
        } else if catalog == nil {
            loadError = "roampass.sqlite is missing or unreadable"
        }
        return loaded
    }
}

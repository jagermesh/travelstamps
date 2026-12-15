import Foundation

/// A moment worth a short caption after marking a place as visited. Never stored.
enum VisitMilestone: Equatable, Hashable, Sendable {
    case firstStampEver
    /// Primary country of the marked place that no earlier visit covered; `ordinal` counts countries so far.
    case newCountry(code: String, ordinal: Int)
    case placeCount(Int)
}

enum VisitMilestones {
    static let placeCountThresholds: Set<Int> = [5, 10, 25, 50, 100, 250, 500, 1000]

    /// Milestones reached by marking `placeID`, in order: first stamp, new country, place count.
    /// Unknown and retired places (marked or in `visitedBefore`) are ignored; marking a visited place gives none.
    static func after(marking placeID: String, visitedBefore: Set<String>, catalog: Catalog,
                       homeCountry: String) -> [VisitMilestone] {
        guard let marked = catalog.place(id: placeID), !marked.retired,
              !visitedBefore.contains(placeID), !visitedBefore.contains(marked.id) else { return [] }
        // An alias in `visitedBefore` counts as the kept place, once.
        let before = catalog.aliases.isEmpty ? visitedBefore : Set(visitedBefore.map(catalog.canonicalID))
        guard !before.contains(marked.id) else { return [] }
        var covered = Set<String>()
        var count = 0
        for id in before {
            guard let p = catalog.place(id: id), !p.retired else { continue }
            count += 1
            if let primary = p.primaryCountry(home: homeCountry) { covered.insert(primary) }
        }
        var result: [VisitMilestone] = []
        if count == 0 { result.append(.firstStampEver) }
        if let code = marked.primaryCountry(home: homeCountry), !covered.contains(code) {
            result.append(.newCountry(code: code, ordinal: covered.count + 1))
        }
        if placeCountThresholds.contains(count + 1) { result.append(.placeCount(count + 1)) }
        return result
    }
}

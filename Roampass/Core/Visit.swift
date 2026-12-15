import Foundation

/// Value-type mirror of the stored visit. Refers to the catalog by `placeID` only.
struct Visit: Hashable, Sendable, Identifiable {
    var id: UUID
    var placeID: String
    var visitedAt: Date?
    var note: String
    var inscription: String
    var stampSeed: Int
    var createdAt: Date
    var updatedAt: Date
    /// When the user checked in at the place on site (nil for manual marks). Additive; never affects counts or badges.
    var checkedInAt: Date? = nil
}

/// Collapses duplicate visits (possible after CloudKit sync) on read.
enum VisitResolver {
    /// One visit per place, ordered by placeID. Unknown places are kept.
    static func resolve(_ visits: [Visit]) -> [Visit] {
        groups(visits).map { merge($0) }
    }

    /// One visit per canonical place id (`catalog.canonicalID`), ordered by that id, merged with the same rules as `resolve(_:)`;
    /// the merged visit's `placeID` is the kept id. A pure read: the stored visits are never changed or deleted.
    static func resolve(_ visits: [Visit], catalog: Catalog) -> [Visit] {
        if catalog.aliases.isEmpty { return resolve(visits) }
        return Dictionary(grouping: visits, by: { catalog.canonicalID($0.placeID) })
            .sorted { $0.key < $1.key }
            .map { key, group in
                var merged = merge(group.sorted { a, b in
                    a.createdAt != b.createdAt ? a.createdAt < b.createdAt : a.id.uuidString < b.id.uuidString
                })
                merged.placeID = key
                return merged
            }
    }

    /// The ids of every visit stored under the place's kept id or any alias of it (what un-marking removes).
    static func visitIDs(for placeID: String, in visits: [Visit], catalog: Catalog) -> Set<UUID> {
        let key = catalog.canonicalID(placeID)
        return Set(visits.filter { catalog.canonicalID($0.placeID) == key }.map(\.id))
    }

    /// IDs of non-primary duplicates, which the store may delete.
    static func duplicateIDs(in visits: [Visit]) -> [UUID] {
        groups(visits).flatMap { $0.dropFirst().map(\.id) }
    }

    /// Groups sorted by placeID; each group sorted with the primary (earliest createdAt) first.
    private static func groups(_ visits: [Visit]) -> [[Visit]] {
        Dictionary(grouping: visits, by: \.placeID)
            .sorted { $0.key < $1.key }
            .map { $0.value.sorted { a, b in
                a.createdAt != b.createdAt ? a.createdAt < b.createdAt : a.id.uuidString < b.id.uuidString
            } }
    }

    private static func merge(_ group: [Visit]) -> Visit {
        var result = group[0]
        result.visitedAt = group.compactMap(\.visitedAt).min()
        result.checkedInAt = group.compactMap(\.checkedInAt).min()
        result.note = longest(group, \.note)
        result.inscription = longest(group, \.inscription)
        return result
    }

    private static func longest(_ group: [Visit], _ key: KeyPath<Visit, String>) -> String {
        let best = group.filter { !$0[keyPath: key].isEmpty }.max { a, b in
            let la = a[keyPath: key].count, lb = b[keyPath: key].count
            if la != lb { return la < lb }
            if a.updatedAt != b.updatedAt { return a.updatedAt < b.updatedAt }
            return a.id.uuidString < b.id.uuidString
        }
        return best?[keyPath: key] ?? ""
    }
}

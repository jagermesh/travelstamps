import Foundation

struct KindProgress: Hashable, Sendable {
    let kind: PlaceKind
    let visited: Int
    let total: Int
}

struct GroupProgress: Hashable, Sendable {
    let group: PlaceGroup
    let visited: Int
    let total: Int
}

struct ProgressSummary: Hashable, Sendable {
    let visited: Int
    let total: Int
    let kinds: [KindProgress]
    /// The same counts split by `PlaceGroup` (groups with no featured place in scope are omitted).
    let groups: [GroupProgress]
    /// Distinct visited non-featured places in scope; not part of `visited` / `total`.
    let extraVisited: Int

    init(visited: Int, total: Int, kinds: [KindProgress], groups: [GroupProgress] = [], extraVisited: Int = 0) {
        self.visited = visited
        self.total = total
        self.kinds = kinds
        self.groups = groups
        self.extraVisited = extraVisited
    }
}

enum Progress {
    /// Visited / total in scope. Only featured places count toward visited / total; visits to non-featured places go to `extraVisited`. Retired, unknown and out-of-scope places are not counted; each place once.
    static func summary(catalog: Catalog, visits: [Visit], scope: Scope, homeCountry: String,
                        interests enabledInterests: Set<Interest> = [], hiddenBase _: Set<PlaceGroup> = []) -> ProgressSummary {
        // Independent of the enabled groups: every interest counts, no base group is hidden (the parameters are ignored).
        // The 13 award interests always count; the Cities layer (`regionalCities`) only while the caller enables it.
        var interests = Set(Interest.awardInterests), hiddenBase = Set<PlaceGroup>()
        if enabledInterests.contains(.regionalCities) { interests.insert(.regionalCities) }
        var visitedByKind: [PlaceKind: Int] = [:]
        var visitedByGroup: [PlaceGroup: Int] = [:]
        var extra = 0
        // Visited country-only places stay counted in Global, on both sides: they join the denominators the browse rule leaves out.
        var hiddenByKind: [PlaceKind: Int] = [:]
        var hiddenByGroup: [PlaceGroup: Int] = [:]
        let visitedIDs = Set(visits.map(\.placeID))
        var seen = Set<String>()
        for v in visits where seen.insert(catalog.canonicalID(v.placeID)).inserted {
            if let kind = catalog.activeKind(ofID: v.placeID, in: scope, homeCountry: homeCountry) {
                if let place = catalog.place(id: v.placeID), place.isShown(enabled: interests, hiddenBase: hiddenBase) {
                    visitedByKind[kind, default: 0] += 1
                    let groups = place.groups(enabled: interests, hiddenBase: hiddenBase)
                    for g in groups { visitedByGroup[g, default: 0] += 1 }
                    if place.isHidden(in: scope) {
                        hiddenByKind[kind, default: 0] += 1
                        for g in groups { hiddenByGroup[g, default: 0] += 1 }
                    }
                } else { extra += 1 }
            }
        }
        let kinds = PlaceKind.allCases.compactMap { kind -> KindProgress? in
            let total = catalog.featuredCount(in: scope, homeCountry: homeCountry, kind: kind, interests: interests,
                                              hiddenBase: hiddenBase, visitedIDs: visitedIDs) + (hiddenByKind[kind] ?? 0)
            guard total > 0 else { return nil }
            return KindProgress(kind: kind, visited: visitedByKind[kind] ?? 0, total: total)
        }
        let groups = PlaceGroup.groups(enabling: interests, hiddenBase: hiddenBase).compactMap { group -> GroupProgress? in
            let total = catalog.featuredCount(in: scope, homeCountry: homeCountry, group: group, interests: interests,
                                              hiddenBase: hiddenBase, visitedIDs: visitedIDs) + (hiddenByGroup[group] ?? 0)
            guard total > 0 else { return nil }
            return GroupProgress(group: group, visited: visitedByGroup[group] ?? 0, total: total)
        }
        return ProgressSummary(visited: kinds.reduce(0) { $0 + $1.visited },
                               total: kinds.reduce(0) { $0 + $1.total }, kinds: kinds, groups: groups, extraVisited: extra)
    }
}

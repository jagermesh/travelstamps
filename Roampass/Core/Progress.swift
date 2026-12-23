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
    /// The same counts split by `PlaceGroup` (groups with no counted place in scope are omitted).
    let groups: [GroupProgress]
    /// Distinct visited in-scope places that belong to no category at all (e.g. a city with no award interest, or a Cities-layer-only place
    /// while the layer is off); not part of `visited` / `total`.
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
    /// Visited / total in scope, one rule for every category (base groups and interests alike). An UNVISITED place counts only when it
    /// is featured (`Place.isFeatured`, best RPS >= 7) and belongs to a category: its base group (when it has one) or an award
    /// interest (the Cities layer only while the caller enables it). A VISITED place counts in all its categories on both sides,
    /// featured or not (like a visited country-only place), so a visit never drops out and a ratio never exceeds 100%.
    /// `extraVisited` is a visited in-scope place that belongs to no category at all (not part of `visited` / `total`).
    /// Retired, unknown and out-of-scope places are not counted; each place once (aliases resolved).
    static func summary(catalog: Catalog, visits: [Visit], scope: Scope, homeCountry: String,
                        interests enabledInterests: Set<Interest> = [], hiddenBase _: Set<PlaceGroup> = []) -> ProgressSummary {
        // Independent of the enabled groups (the `hiddenBase` parameter is ignored): the award interests always count; the Cities
        // layer (`regionalCities`) only while the caller enables it.
        let layer = enabledInterests.contains(.regionalCities)
        var visitedByKind: [PlaceKind: Int] = [:]
        var visitedByGroup: [PlaceGroup: Int] = [:]
        var extra = 0
        // Visited places the cached featured totals do not hold (non-featured, umbrella, country-only in Global) join the denominators.
        var addedByKind: [PlaceKind: Int] = [:]
        var addedByGroup: [PlaceGroup: Int] = [:]
        var seen = Set<String>()
        for v in visits where seen.insert(catalog.canonicalID(v.placeID)).inserted {
            guard let kind = catalog.activeKind(ofID: v.placeID, in: scope, homeCountry: homeCountry),
                  let place = catalog.place(id: v.placeID) else { continue }
            let groups = place.progressGroups(citiesLayer: layer)
            if groups.isEmpty { extra += 1; continue }
            visitedByKind[kind, default: 0] += 1
            for g in groups { visitedByGroup[g, default: 0] += 1 }
            if place.umbrella || !place.isFeatured || place.isHidden(in: scope) {
                addedByKind[kind, default: 0] += 1
                for g in groups { addedByGroup[g, default: 0] += 1 }
            }
        }
        let base = catalog.progressTotals(in: scope, homeCountry: homeCountry, citiesLayer: layer)
        let kinds = PlaceKind.allCases.compactMap { kind -> KindProgress? in
            let total = (base.kinds[kind] ?? 0) + (addedByKind[kind] ?? 0)
            guard total > 0 else { return nil }
            return KindProgress(kind: kind, visited: visitedByKind[kind] ?? 0, total: total)
        }
        let groupList = PlaceGroup.groups(enabling: Set(Interest.awardInterests).union(layer ? [.regionalCities] : []), hiddenBase: [])
        let groups = groupList.compactMap { group -> GroupProgress? in
            let total = (base.groups[group] ?? 0) + (addedByGroup[group] ?? 0)
            guard total > 0 else { return nil }
            return GroupProgress(group: group, visited: visitedByGroup[group] ?? 0, total: total)
        }
        return ProgressSummary(visited: kinds.reduce(0) { $0 + $1.visited },
                               total: kinds.reduce(0) { $0 + $1.total }, kinds: kinds, groups: groups, extraVisited: extra)
    }
}

extension Place {
    /// The categories of the place for progress: its base group (when it has one) and each of its award interests, plus the Cities
    /// layer interest when `citiesLayer`; canonical order is not needed (callers key by group). The featured flag is not consulted.
    func progressGroups(citiesLayer: Bool) -> [PlaceGroup] {
        var out: [PlaceGroup] = []
        if hasBaseGroup { out.append(group) }
        for i in interests where i != .regionalCities || citiesLayer {
            if let g = PlaceGroup(rawValue: i.rawValue) { out.append(g) }
        }
        return out
    }
}

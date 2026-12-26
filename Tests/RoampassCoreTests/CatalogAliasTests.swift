import Testing
import Foundation
@testable import RoampassCore

/// Duplicate catalog places are dropped from `places` and kept in the top-level catalog key `aliases`
/// ({ "wd:dropped": "wd:kept" }). User data refers to places by id only, so a visit stored under a dropped id
/// must behave exactly like a visit on the kept place, everywhere, and never dangle.
///
/// Assumed API (Core):
///   Catalog.aliases: [String: String]            the alias table, empty when the key is absent
///   Catalog.canonicalID(_ id: String) -> String  kept id for an alias, else the id itself (also for unknown ids)
///   Catalog.place(id:) / activeKind(ofID:in:homeCountry:) resolve aliases
///   Progress.summary / Awards.* / ActivityJournal.build / PassportPages.build / VisitMilestones.after resolve aliases
///   Catalog.popular(...excluding:) treats an alias in `excluding` as the kept place
///   VisitResolver.resolve(_:catalog:) merges visits per canonical id at read time only (stored rows are never deleted)
///   VisitResolver.visitIDs(for:in:catalog:) -> Set<UUID>: ids of all visits stored under the place's kept id or any alias
struct CatalogAliasTests {
    typealias F = TestFixtures
    private static let t0 = Date(timeIntervalSince1970: 1_600_000_000)
    private static func day(_ n: Int) -> Date { t0.addingTimeInterval(Double(n) * 86_400) }

    private static func make(aliases: String?, extra: [String] = []) throws -> Catalog {
        let places = [
            F.place("wd:kept", "Kept Park", ["US"], "national"),
            F.place("wd:other", "Other Park", ["US"], "national"),
            F.place("wd:fr", "French Spot", ["FR"], "landmark"),
            F.place("wd:ret", "Retired Park", ["US"], "national", retired: true),
        ] + extra
        let profiles = [F.usProfile, F.chProfile, F.frProfile, F.aqProfile].joined(separator: ",")
        let a = aliases.map { ",\"aliases\":\($0)" } ?? ""
        let json = "{\"places\":[\(places.joined(separator: ","))],\"countries\":[\(profiles)]\(a)}"
        return try Catalog.decode(from: Data(json.utf8))
    }

    private static let table = "{\"wd:old\":\"wd:kept\",\"wd:oldfr\":\"wd:fr\"}"
    private func cat() throws -> Catalog { try Self.make(aliases: Self.table) }

    private func visit(_ place: String, day: Int? = nil, created: Int = 0, checkedIn: Int? = nil, note: String = "",
                       id: UUID = UUID()) -> Visit {
        Visit(id: id, placeID: place, visitedAt: day.map(Self.day), note: note, inscription: "", stampSeed: 0,
              createdAt: Self.day(created), updatedAt: Self.day(created), checkedInAt: checkedIn.map(Self.day))
    }

    // MARK: table and lookup

    @Test func catalogExposesTheAliasTable() throws {
        let c = try cat()
        #expect(c.aliases == ["wd:old": "wd:kept", "wd:oldfr": "wd:fr"])
    }

    @Test func canonicalIDMapsAliasesAndLeavesEverythingElseAlone() throws {
        let c = try cat()
        #expect(c.canonicalID("wd:old") == "wd:kept")
        #expect(c.canonicalID("wd:oldfr") == "wd:fr")
        #expect(c.canonicalID("wd:kept") == "wd:kept")
        #expect(c.canonicalID("wd:unknown") == "wd:unknown")
        #expect(c.canonicalID("") == "")
    }

    @Test(arguments: [nil, "{}"])
    func absentOrEmptyAliasesChangeNothing(_ aliases: String?) throws {
        let c = try Self.make(aliases: aliases)
        #expect(c.aliases.isEmpty)
        #expect(c.canonicalID("wd:kept") == "wd:kept")
        #expect(c.canonicalID("wd:old") == "wd:old")
        #expect(c.place(id: "wd:old") == nil)
        #expect(c.place(id: "wd:kept")?.name == "Kept Park")
    }

    @Test func placeLookupResolvesAnAliasToTheKeptPlace() throws {
        let c = try cat()
        #expect(c.place(id: "wd:old")?.id == "wd:kept")
        #expect(c.place(id: "wd:old")?.name == "Kept Park")
        #expect(c.place(id: "wd:kept")?.id == "wd:kept")
        #expect(c.place(id: "wd:nope") == nil)
        // The dropped place is not in the list any more.
        #expect(!c.places.contains { $0.id == "wd:old" })
    }

    @Test func activeKindResolvesAliases() throws {
        let c = try cat()
        #expect(c.activeKind(ofID: "wd:old", in: .global, homeCountry: "US") == .national)
        #expect(c.activeKind(ofID: "wd:old", in: .home, homeCountry: "FR") == nil)
        #expect(c.activeKind(ofID: "wd:oldfr", in: .home, homeCountry: "FR") == .landmark)
    }

    @Test func aliasToARetiredPlaceResolvesToTheRetiredPlace() throws {
        let c = try Self.make(aliases: "{\"wd:oldret\":\"wd:ret\"}")
        #expect(c.place(id: "wd:oldret")?.retired == true)
        #expect(c.activeKind(ofID: "wd:oldret", in: .global, homeCountry: "US") == nil)
        let s = Progress.summary(catalog: c, visits: [visit("wd:oldret")], scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(s.visited == 0)
        #expect(Awards.datedVisits([visit("wd:oldret")], catalog: c, homeCountry: "US").isEmpty)
    }

    // MARK: edge cases

    @Test func anAliasToAMissingPlaceIsIgnoredSafely() throws {
        let c = try Self.make(aliases: "{\"wd:gone\":\"wd:missing\"}")
        #expect(c.place(id: "wd:gone") == nil)
        #expect(c.place(id: "wd:missing") == nil)
        let vs = [visit("wd:gone", day: 1)]
        #expect(Progress.summary(catalog: c, visits: vs, scope: .global, homeCountry: "US", enabled: Enabled.of()).visited == 0)
        #expect(Awards.datedVisits(vs, catalog: c, homeCountry: "US").isEmpty)
        #expect(ActivityJournal.build(visits: vs, catalog: c, homeCountry: "US").allSatisfy { $0.id != "visited:wd:gone" })
        #expect(PassportPages.build(visits: vs, catalog: c, homeCountry: "US").visitedCount == 0)
    }

    @Test(.timeLimit(.minutes(1)))
    func aliasCyclesTerminate() throws {
        let c = try Self.make(aliases: "{\"wd:a\":\"wd:b\",\"wd:b\":\"wd:a\",\"wd:s\":\"wd:s\"}")
        // A cycle member resolves to itself (no kept place is reachable) and, being absent from `places`, finds no place.
        #expect(c.canonicalID("wd:a") == "wd:a")
        #expect(c.canonicalID("wd:b") == "wd:b")
        #expect(c.canonicalID("wd:s") == "wd:s")
        #expect(c.place(id: "wd:a") == nil)
        #expect(c.place(id: "wd:b") == nil)
        #expect(c.place(id: "wd:s") == nil)
        let vs = [visit("wd:a"), visit("wd:b"), visit("wd:s"), visit("wd:kept")]
        _ = Progress.summary(catalog: c, visits: vs, scope: .global, homeCountry: "US", enabled: Enabled.of())
        _ = Awards.compute(visits: vs, catalog: c, homeCountry: "US")
        _ = ActivityJournal.build(visits: vs, catalog: c, homeCountry: "US")
        #expect(c.place(id: "wd:kept")?.id == "wd:kept")
    }

    @Test func aKeptIDWithAnAliasEntryForItselfStillResolvesToItself() throws {
        let c = try Self.make(aliases: "{\"wd:kept\":\"wd:kept\"}")
        #expect(c.place(id: "wd:kept")?.id == "wd:kept")
        #expect(c.canonicalID("wd:kept") == "wd:kept")
    }

    // MARK: everything computed from visits

    @Test func progressCountsAnAliasedVisitForTheKeptPlace() throws {
        let c = try cat()
        for scope in [Scope.global, .home] {
            let old = Progress.summary(catalog: c, visits: [visit("wd:old")], scope: scope, homeCountry: "US", enabled: Enabled.of())
            let kept = Progress.summary(catalog: c, visits: [visit("wd:kept")], scope: scope, homeCountry: "US", enabled: Enabled.of())
            #expect(old == kept)
            #expect(old.visited == 1)
        }
        // Scope follows the kept place: FR alias is outside a US home scope, inside a FR one.
        #expect(Progress.summary(catalog: c, visits: [visit("wd:oldfr")], scope: .home, homeCountry: "US", enabled: Enabled.of()).visited == 0)
        #expect(Progress.summary(catalog: c, visits: [visit("wd:oldfr")], scope: .home, homeCountry: "FR", enabled: Enabled.of()).visited == 1)
    }

    @Test func progressCountsDroppedAndKeptVisitsOnce() throws {
        let c = try cat()
        let s = Progress.summary(catalog: c, visits: [visit("wd:old"), visit("wd:kept"), visit("wd:old")],
                                 scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(s.visited == 1)
        #expect(s == Progress.summary(catalog: c, visits: [visit("wd:kept")], scope: .global, homeCountry: "US", enabled: Enabled.of()))
    }

    @Test func datedVisitsUseTheKeptPlaceTheEarliestDateAndTheEarliestCheckIn() throws {
        let c = try cat()
        let vs = [visit("wd:kept", day: 10, checkedIn: 12), visit("wd:old", day: 3, checkedIn: 20),
                  visit("wd:old", day: 7, checkedIn: 5)]
        let dated = Awards.datedVisits(vs, catalog: c, homeCountry: "US")
        #expect(dated.count == 1)
        let d = try #require(dated.first)
        #expect(d.place.id == "wd:kept")
        #expect(d.date == Self.day(3))
        #expect(d.checkedInAt == Self.day(5))
    }

    @Test func awardsTreatAnAliasedVisitLikeTheKeptOne() throws {
        let c = try cat()
        let a = Awards.compute(visits: [visit("wd:old", day: 4, checkedIn: 4), visit("wd:oldfr", day: 5)], catalog: c, homeCountry: "US")
        let b = Awards.compute(visits: [visit("wd:kept", day: 4, checkedIn: 4), visit("wd:fr", day: 5)], catalog: c, homeCountry: "US")
        #expect(a == b)
        #expect(a.first { $0.series == .places }?.earned.isEmpty == false)
        #expect(a.first { $0.series == .checkIns }?.earned.isEmpty == false)
    }

    @Test func awardsCountABothIdsHolderOnce() throws {
        let c = try cat()
        let both = [visit("wd:old", day: 4), visit("wd:kept", day: 6, checkedIn: 6)]
        let single = [visit("wd:kept", day: 4, checkedIn: 6)]
        #expect(Awards.compute(visits: both, catalog: c, homeCountry: "US")
                == Awards.compute(visits: single, catalog: c, homeCountry: "US"))
        let places = try #require(Awards.compute(visits: both, catalog: c, homeCountry: "US").first { $0.series == .places })
        #expect(places.earned.map(\.id) == ["places.1"])
    }

    @Test func journalTreatsAnAliasedVisitLikeTheKeptOne() throws {
        let c = try cat()
        let a = ActivityJournal.build(visits: [visit("wd:old", day: 2, checkedIn: 3)], catalog: c, homeCountry: "US")
        let b = ActivityJournal.build(visits: [visit("wd:kept", day: 2, checkedIn: 3)], catalog: c, homeCountry: "US")
        #expect(a == b)
        #expect(a.contains { $0.id == "visited:wd:kept" })
        #expect(a.contains { $0.id == "checkin:wd:kept" })
        #expect(!a.contains { $0.id.contains("wd:old") })
    }

    @Test func journalHasOneVisitedAndOneCheckInEventForABothIdsHolder() throws {
        let c = try cat()
        let vs = [visit("wd:old", day: 5, checkedIn: 9), visit("wd:kept", day: 2, checkedIn: 7)]
        let events = ActivityJournal.build(visits: vs, catalog: c, homeCountry: "US")
        let visited = events.filter { $0.id.hasPrefix("visited:") }
        #expect(visited.map(\.id) == ["visited:wd:kept"])
        #expect(visited.first?.date == Self.day(2))
        let checkin = events.filter { $0.id.hasPrefix("checkin:") }
        #expect(checkin.map(\.id) == ["checkin:wd:kept"])
        #expect(checkin.first?.date == Self.day(7))
        #expect(events.filter { $0.id.hasPrefix("country:") }.count == 1)
    }

    @Test func passportStampsUseTheKeptPlaceOnce() throws {
        let c = try cat()
        let book = PassportPages.build(visits: [visit("wd:old", day: 4), visit("wd:kept", day: 2)], catalog: c, homeCountry: "US")
        #expect(book.visitedCount == 1)
        let single = PassportPages.build(visits: [visit("wd:kept", day: 2)], catalog: c, homeCountry: "US")
        #expect(book == single)
        #expect(PassportPages.build(visits: [visit("wd:old", day: 2)], catalog: c, homeCountry: "US") == single)
    }

    @Test func milestonesSeeAliasedVisitsAsVisited() throws {
        let c = try cat()
        #expect(VisitMilestones.after(marking: "wd:kept", visitedBefore: ["wd:old"], catalog: c, homeCountry: "US").isEmpty)
        #expect(VisitMilestones.after(marking: "wd:old", visitedBefore: ["wd:kept"], catalog: c, homeCountry: "US").isEmpty)
        #expect(VisitMilestones.after(marking: "wd:old", visitedBefore: [], catalog: c, homeCountry: "US")
                == VisitMilestones.after(marking: "wd:kept", visitedBefore: [], catalog: c, homeCountry: "US"))
        // The alias counts once: kept + other + fr + x1 are 4 distinct places (old is the same place as kept), so marking
        // x2 is the 5th place. Counting old twice would make it the 6th and give no milestone.
        let c5 = try Self.make(aliases: Self.table, extra: [F.place("wd:x1", "X1", ["US"], "national"),
                                                            F.place("wd:x2", "X2", ["US"], "national")])
        let visited: Set<String> = ["wd:old", "wd:kept", "wd:other", "wd:fr", "wd:x1"]
        let m = VisitMilestones.after(marking: "wd:x2", visitedBefore: visited, catalog: c5, homeCountry: "US")
        #expect(m == [.placeCount(5)])
        // Same set with the alias replaced by the kept id gives the same result.
        #expect(VisitMilestones.after(marking: "wd:x2", visitedBefore: ["wd:kept", "wd:other", "wd:fr", "wd:x1"],
                                      catalog: c5, homeCountry: "US") == m)
    }

    @Test func suggestionsSkipAVisitedPlaceStoredUnderADroppedID() throws {
        let c = try Self.make(aliases: Self.table, extra: [])
        let all = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 10, excluding: [], enabled: Enabled.of()).map(\.id)
        #expect(all.contains("wd:kept"))
        let r = c.popular(in: .global, homeCountry: "US", kind: nil, limit: 10, excluding: ["wd:old"], enabled: Enabled.of()).map(\.id)
        #expect(!r.contains("wd:kept"))
        #expect(r.contains("wd:other"))
        #expect(r.count == all.count - 1)
    }

    // MARK: visit merging, marking, unmarking

    @Test func resolverMergesDroppedAndKeptVisitsIntoOneUnderTheKeptID() throws {
        let c = try cat()
        let a = visit("wd:old", day: 3, created: 1, checkedIn: 9, note: "long note here")
        let b = visit("wd:kept", day: 8, created: 5, checkedIn: 4, note: "short")
        let r = VisitResolver.resolve([b, a], catalog: c)
        #expect(r.count == 1)
        let m = try #require(r.first)
        #expect(m.placeID == "wd:kept")
        #expect(m.visitedAt == Self.day(3))
        #expect(m.checkedInAt == Self.day(4))
        #expect(m.note == "long note here")
        #expect(m.id == a.id, "the earliest created visit is the primary")
    }

    @Test func resolverWithoutAliasesBehavesAsBefore() throws {
        let c = try Self.make(aliases: nil)
        let vs = [visit("wd:kept", day: 3), visit("wd:kept", day: 1), visit("wd:other", day: 2)]
        #expect(VisitResolver.resolve(vs, catalog: c) == VisitResolver.resolve(vs))
        // Without a catalog the ids are taken literally, as before.
        let c2 = try cat()
        #expect(VisitResolver.resolve([visit("wd:old"), visit("wd:kept")]).count == 2)
        #expect(VisitResolver.resolve([visit("wd:old"), visit("wd:kept")], catalog: c2).count == 1)
    }

    @Test func duplicateCleanupStaysSameIDOnlyAndNeverTouchesAliasedRows() throws {
        // Same-id duplicates are still reported for cleanup; a visit on a dropped id next to one on the kept id is NOT
        // a duplicate: user data is never deleted or migrated because of an alias.
        let a = visit("wd:old", created: 1), b = visit("wd:kept", created: 2)
        #expect(VisitResolver.duplicateIDs(in: [a, b]).isEmpty)
        let k1 = visit("wd:kept", created: 3), k2 = visit("wd:kept", created: 4)
        #expect(Set(VisitResolver.duplicateIDs(in: [a, b, k1, k2])) == [k1.id, k2.id])
    }

    @Test func resolvingIsAPureReadAndLeavesTheStoredVisitsUntouched() throws {
        let c = try cat()
        let vs = [visit("wd:old", day: 3, created: 1, checkedIn: 9, note: "n"), visit("wd:kept", day: 8, created: 5)]
        let copy = vs
        _ = VisitResolver.resolve(vs, catalog: c)
        _ = Progress.summary(catalog: c, visits: vs, scope: .global, homeCountry: "US", enabled: Enabled.of())
        _ = Awards.compute(visits: vs, catalog: c, homeCountry: "US")
        _ = ActivityJournal.build(visits: vs, catalog: c, homeCountry: "US")
        #expect(vs == copy)
        #expect(vs.map(\.placeID) == ["wd:old", "wd:kept"])
    }

    @Test func unknownAndUnaliasedPlacesAreKeptByTheResolver() throws {
        let c = try cat()
        let r = VisitResolver.resolve([visit("wd:ghost"), visit("wd:other")], catalog: c)
        #expect(r.map(\.placeID) == ["wd:ghost", "wd:other"])
    }

    @Test func unmarkingRemovesVisitsStoredUnderEitherID() throws {
        let c = try cat()
        let a = visit("wd:old"), b = visit("wd:kept"), z = visit("wd:other")
        let vs = [a, b, z]
        #expect(VisitResolver.visitIDs(for: "wd:kept", in: vs, catalog: c) == [a.id, b.id])
        #expect(VisitResolver.visitIDs(for: "wd:old", in: vs, catalog: c) == [a.id, b.id])
        #expect(VisitResolver.visitIDs(for: "wd:other", in: vs, catalog: c) == [z.id])
        #expect(VisitResolver.visitIDs(for: "wd:nope", in: vs, catalog: c).isEmpty)
    }

    @Test func markingWritesTheCanonicalID() throws {
        // The UI stores `catalog.canonicalID(placeID)`; every place a screen can hold maps to the kept id.
        let c = try cat()
        for id in ["wd:old", "wd:kept"] { #expect(c.canonicalID(id) == "wd:kept") }
        #expect(c.canonicalID(c.canonicalID("wd:old")) == "wd:kept")
    }

    @Test func visitModelStaysUnchanged() {
        // No migration: a visit still carries only its stored fields (memberwise init with the old shape).
        let v = Visit(id: UUID(), placeID: "wd:old", visitedAt: nil, note: "", inscription: "", stampSeed: 0,
                      createdAt: Self.t0, updatedAt: Self.t0)
        #expect(v.placeID == "wd:old")
        #expect(v.checkedInAt == nil)
    }

    // MARK: real catalog

    /// The catalog has aliases (39 at the time of writing): every alias resolves to a live kept place, with no chains.
    @Test func realCatalogAliasesAreConsistentAndSmokeWorks() throws {
        let c = try CatalogDataTests.load()
        let ids = Set(c.places.map(\.id))
        for (dropped, kept) in c.aliases {
            #expect(!ids.contains(dropped), "\(dropped) is both dropped and listed")
            #expect(ids.contains(kept), "\(dropped) -> \(kept): kept place missing")
            #expect(c.aliases[kept] == nil, "alias chain at \(kept)")
            #expect(c.canonicalID(dropped) == kept)
            #expect(c.place(id: dropped)?.id == kept)
        }
        for p in c.places.prefix(200) { #expect(c.canonicalID(p.id) == p.id) }
        #expect(c.canonicalID("wd:not-a-place") == "wd:not-a-place")
        for (dropped, kept) in c.aliases.sorted(by: { $0.key < $1.key }).prefix(20) {
            let both = VisitResolver.resolve([visit(dropped), visit(kept)], catalog: c)
            #expect(both.count == 1 && both[0].placeID == kept, "\(dropped) -> \(kept): \(both.map(\.placeID))")
        }
    }

    /// The duplicate cleanup is in the catalog: it carries aliases.
    @Test func realCatalogHasAliasesAfterDuplicateCleanup() throws {
        let c = try CatalogDataTests.load()
        #expect(!c.aliases.isEmpty, "the catalog has no aliases yet")
    }

    /// The 4 duplicate pairs aliased in the latest cleanup (35 -> 39 aliases): the dropped ids resolve to the surviving places.
    @Test func realTheFourLatestDuplicatesResolveToTheirSurvivors() throws {
        let c = try CatalogDataTests.load()
        #expect(c.aliases.count >= 39, "aliases: \(c.aliases.count)")   // 39 at the time of writing; the explicit pairs below are the pin
        let pairs = [("wd:Q64617589", "wd:Q207945"), ("wd:Q33707919", "wd:Q36433"), ("wd:Q23696223", "wd:Q51103"), ("wd:Q65130425", "wd:Q212773")]
        for (dropped, kept) in pairs {
            #expect(c.aliases[dropped] == kept && c.canonicalID(dropped) == kept, "\(dropped) -> \(kept)")
            let survivor = try #require(c.place(id: kept), "\(kept) missing")
            #expect(!survivor.retired)
            #expect(c.place(id: dropped)?.id == kept, "place(id:) follows the alias")
            #expect(!c.places.contains { $0.id == dropped }, "\(dropped) is no longer a place of its own")
            let both = VisitResolver.resolve([visit(dropped, created: 1), visit(kept, created: 2)], catalog: c)
            #expect(both.count == 1 && both[0].placeID == kept, "a visit on the dropped id and one on the survivor count once: \(both.map(\.placeID))")
            #expect(VisitResolver.resolve([visit(dropped)], catalog: c).map(\.placeID) == [kept])
        }
        for id in ["wd:Q207945", "wd:Q212773"] {
            #expect(c.place(id: id)?.interests.contains(.unesco) == true, "\(id) carries the unesco tag")
        }
    }
}

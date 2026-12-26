import Testing
import Foundation
@testable import RoampassCore

/// The real catalog after the serial-parts data change (owner decision 2026-12-20): 14 series umbrellas, their parts as separate
/// places, and the umbrella-free reference comparisons proven to differ from the old references by umbrellas only.
struct UmbrellaRealCatalogTests {
    typealias P = CatalogPerformanceTests

    static let umbrellaIDs: Set<String> = [
        "wd:Q4580", "wd:Q63724", "wd:Q465960", "wd:Q750675", "wd:Q1945612", "wd:Q3370031", "wd:Q8032604", "wd:Q16064866",
        "wd:Q32797097", "wd:Q39258498", "wd:Q55619850", "wd:Q64590591", "wd:Q98769058", "wd:Q128009257",
    ]

    private struct Frozen: Decodable { struct Part: Decodable { let qid: String; let umbrella: String }; let parts: [Part] }

    /// `Scripts/serial_parts_selected.json`: the frozen list of parts per umbrella (read by path, like the catalog).
    private static func frozenParts() throws -> [String: [String]] {
        let url = RepoPaths.root
            .appendingPathComponent("Scripts/serial_parts_selected.json")
        let f = try JSONDecoder().decode(Frozen.self, from: Data(contentsOf: url))
        return Dictionary(grouping: f.parts, by: \.umbrella).mapValues { $0.map { "wd:" + $0.qid } }
    }

    // MARK: the data

    @Test func theCatalogHasExactlyTheFourteenUmbrellas() throws {
        let c = try P.shared()
        let found = c.places.filter(\.umbrella)
        #expect(found.count == 14)
        #expect(Set(found.map(\.id)) == Self.umbrellaIDs)
        #expect(found.allSatisfy { !$0.retired && $0.countryCodes.count >= 2 && $0.kind == .landmark })
    }

    @Test func everyUmbrellaHasAtLeastTwoPartsThatAreOrdinaryPlaces() throws {
        let c = try P.shared()
        let parts = try Self.frozenParts()
        #expect(Set(parts.keys) == Self.umbrellaIDs)
        for u in Self.umbrellaIDs.sorted() {
            let ids = try #require(parts[u], "\(u)")
            let places = ids.compactMap { c.place(id: $0) }
            #expect(places.count >= 2, "\(u): parts in the catalog: \(places.count)")
            for p in places {
                #expect(p.id.hasPrefix("wd:Q") && p.countryCodes.count == 1 && !p.umbrella && !p.retired, "\(p.id) of \(u)")
                #expect(p.interests.contains(.unesco), "\(p.id) of \(u) is tagged unesco")
            }
        }
    }

    @Test func theDroppedAliasResolvesToItsUmbrellaAndIsNotAPlace() throws {
        let c = try P.shared()
        #expect(c.canonicalID("wd:Q846901") == "wd:Q98769058")
        #expect(c.place(id: "wd:Q846901")?.id == "wd:Q98769058")
        #expect(!c.places.contains { $0.id == "wd:Q846901" })
        #expect(c.place(id: "wd:Q98769058")?.umbrella == true)
    }

    // MARK: no umbrella is visible by default

    @Test func noUmbrellaShowsInTheDefaultListsSearchOrFeeds() throws {
        let c = try P.shared()
        let all = Set(CategorySets.stored)
        func clean(_ ps: [Place], _ label: String) { #expect(ps.allSatisfy { !$0.umbrella }, "\(label)") }
        for interests in [Set<Category>(), all] {
            clean(c.places(in: .global, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of(interests)), "global")
            clean(c.places(in: .global, homeCountry: "US", kind: .landmark, query: "", featuredOnly: true, enabled: Enabled.of(interests)), "featured")
            clean(c.popular(in: .global, homeCountry: "US", kind: nil, limit: 100_000, excluding: [], enabled: Enabled.of(interests)), "popular")
            clean(c.restOfPlaces(in: .global, homeCountry: "US", kind: nil, enabled: Enabled.of(interests, hidden: []), excluding: [],
                                 offset: 0, limit: 100_000), "rest")
            clean(c.categoryPlaces(in: .global, homeCountry: "US", group: .unesco, enabled: Enabled.of(all)), "unesco group")
            clean(c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks, enabled: Enabled.of(interests)), "landmarks group")
        }
        for id in Self.umbrellaIDs.sorted() {
            let u = try #require(c.place(id: id))
            for q in [u.name, String(u.name.prefix(12))] {
                #expect(!c.places(in: .global, homeCountry: "US", kind: nil, query: q, enabled: Enabled.of(all)).contains { $0.id == id }, "search \(q)")
            }
            for code in u.countryCodes {
                #expect(!c.places(in: .home, homeCountry: code, kind: nil, query: "", enabled: Enabled.of(all)).contains { $0.id == id }, "\(id) home \(code)")
                #expect(!c.popular(in: .home, homeCountry: code, kind: nil, limit: 100_000, excluding: [], enabled: Enabled.of(all)).contains { $0.id == id })
            }
        }
    }

    @Test func aVisitRevealsAnUmbrellaOfTheRealCatalogEverywhereItBelongs() throws {
        let c = try P.shared()
        for id in ["wd:Q55619850", "wd:Q98769058"] {
            let u = try #require(c.place(id: id))
            let seen: Set<String> = [id]
            #expect(c.places(in: .global, homeCountry: "US", kind: nil, query: u.name, enabled: Enabled.of(), visitedIDs: seen).contains { $0.id == id }, "\(id)")
            for code in u.countryCodes {
                #expect(c.places(in: .home, homeCountry: code, kind: nil, query: "", enabled: Enabled.of(), visitedIDs: seen).contains { $0.id == id }, "\(id) \(code)")
            }
            #expect(!c.places(in: .global, homeCountry: "US", kind: nil, query: u.name, enabled: Enabled.of()).contains { $0.id == id })
        }
        // Through the dropped alias id too.
        #expect(c.places(in: .global, homeCountry: "US", kind: nil, query: "Stone Circles of Senegambia", enabled: Enabled.of(), visitedIDs: ["wd:Q846901"])
            .contains { $0.id == "wd:Q98769058" })
        let s = Progress.summary(catalog: c, visits: [UmbrellaFixture.visit("wd:Q846901")], scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(s.visited == 1)
    }

    // MARK: the reference comparisons differ from the old references by umbrellas only (step 1 proof)

    /// `old` is the rule-free reference, `ref` the one with the rule, `got` the production answer. The rule-free reference must differ
    /// from production by umbrellas only, and the new reference must equal production exactly (order included).
    private func prove(_ old: [Place], _ got: [Place], _ ref: [Place], _ label: String) -> Set<String> {
        let diff = Set(old.map(\.id)).subtracting(got.map(\.id))
        #expect(diff.isSubset(of: Self.umbrellaIDs), "\(label): other ids differ: \(diff.subtracting(Self.umbrellaIDs).sorted().prefix(10))")
        #expect(got.map(\.id) == ref.map(\.id), "\(label)")
        #expect(old.filter { !$0.umbrella }.map(\.id) == got.map(\.id), "\(label): old minus umbrellas keeps the order")
        return diff
    }

    @Test func listReferencesDifferByUmbrellasOnly() throws {
        let c = try P.shared()
        var umbrellasSeen = Set<String>()
        for (scope, home) in [(Scope.global, "US"), (.home, "US"), (.home, "FR"), (.home, "JP")] {
            for kind in [nil, PlaceKind.landmark] {
                for featured in [false, true] {
                    for q in ["", "a", "park", "national", "saint", "mount"] {
                        let got = c.places(in: scope, homeCountry: home, kind: kind, query: q, featuredOnly: featured, enabled: Enabled.of())
                        let ref = P.referencePlaces(c, scope: scope, home: home, kind: kind, query: q, featuredOnly: featured)
                        let old = P.referencePlaces(c, scope: scope, home: home, kind: kind, query: q, featuredOnly: featured, hideUmbrellas: false)
                        umbrellasSeen.formUnion(prove(old, got, ref, "\(scope) \(home) \(kind?.rawValue ?? "all") '\(q)' featured \(featured)"))
                    }
                }
            }
        }
        #expect(!umbrellasSeen.isEmpty, "the comparison is not vacuous: the old reference listed umbrellas")
        // The unfiltered global list shows all 14 (none is retired or country-only).
        let old = P.referencePlaces(c, scope: .global, home: "US", kind: nil, query: "", hideUmbrellas: false)
        let got = c.places(in: .global, homeCountry: "US", kind: nil, query: "", enabled: Enabled.of())
        #expect(Set(old.map(\.id)).subtracting(got.map(\.id)) == Self.umbrellaIDs)
    }

    @Test func popularReferencesDifferByUmbrellasOnly() throws {
        let c = try P.shared()
        let all = Set(CategorySets.stored)
        var seen = Set<String>()
        for (scope, home) in [(Scope.global, "US"), (.home, "US"), (.home, "FR")] {
            for interests in [Set<Category>(), all] {
                for kind in [nil, PlaceKind.landmark] {
                    let got = c.popular(in: scope, homeCountry: home, kind: kind, limit: 300, excluding: [], enabled: Enabled.of(interests))
                    let ref = P.referencePopular(c, scope: scope, home: home, kind: kind, limit: 300, excluding: [], enabled: Enabled.of(interests))
                    let old = P.referencePopular(c, scope: scope, home: home, kind: kind, limit: 100_000, excluding: [], enabled: Enabled.of(interests),
                                                 hideUmbrellas: false)
                    let gotAll = c.popular(in: scope, homeCountry: home, kind: kind, limit: 100_000, excluding: [], enabled: Enabled.of(interests))
                    seen.formUnion(prove(old, gotAll, P.referencePopular(c, scope: scope, home: home, kind: kind, limit: 100_000, excluding: [],
                                                                         enabled: Enabled.of(interests)), "popular \(scope) \(home)"))
                    #expect(got.map(\.id) == ref.map(\.id))
                }
            }
        }
        #expect(!seen.isEmpty)
    }

    @Test func progressReferenceDiffersByUmbrellasOnly() throws {
        let c = try P.shared()
        for (scope, home) in [(Scope.global, "US"), (.home, "FR"), (.home, "US")] {
            let got = Progress.summary(catalog: c, visits: [], scope: scope, homeCountry: home, enabled: Enabled.of())
            let ref = P.referenceSummary(c, visits: [], scope: scope, home: home)
            let old = P.referenceSummary(c, visits: [], scope: scope, home: home, hideUmbrellas: false)
            #expect(got == ref, "\(scope) \(home)")
            if scope == .global || home == "FR" { #expect(old.total > got.total, "\(scope) \(home): the rule-free total counted umbrellas") }
        }
    }
}

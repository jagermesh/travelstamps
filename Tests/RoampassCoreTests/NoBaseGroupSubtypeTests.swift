import Testing
import Foundation
@testable import RoampassCore

// Owner decision (extends CitiesNotLandmarksTests): a place of kind landmark whose subtype is exactly "city", "capital" or
// "airport" has NO base group. It is never listed under Landmarks (or any base group), featured or not, and is shown only
// through its enabled interest. The rule is data-driven: one row per subtype with the interest that shows it.
// Other subtypes with a similar pattern (beach, ski_resort, zoo, theme_park, dive_site, lighthouse, sacred_site) are NOT
// part of this rule; they keep the Landmarks base group. Assumed API: `Place.hasKindCategory` (exists) and no new names.
struct NoBaseGroupSubtypeTests {
    typealias I = InterestFixture
    typealias A = AwardFixture

    struct Row: CustomTestStringConvertible, Sendable {
        let subtype: String, interest: Category, tag: String
        var testDescription: String { subtype }
    }
    static let rows = [Row(subtype: "city", interest: .cities, tag: "cities"),
                       Row(subtype: "capital", interest: .capitals, tag: "capitals"),
                       Row(subtype: "airport", interest: .airports, tag: "airports")]

    /// The single source of truth for "landmark subtypes without a base group" (shared with the reference helpers).
    static let noBaseSubtypes: Set<String> = Set(rows.map(\.subtype))

    /// Per subtype: tagged featured (`t`), untagged featured (`u`), tagged non-featured (`n`), plus a plain landmark `lm`,
    /// a case-different decoy `up`, and national / regional places with the same subtype.
    private func catalog(_ r: Row) throws -> Catalog {
        try I.catalog([
            I.place("lm", ["US"], "landmark", "tower"),
            I.place("t", ["US"], "landmark", r.subtype, feat: true, interests: [r.tag]),
            I.place("u", ["US"], "landmark", r.subtype, feat: true),
            I.place("n", ["US"], "landmark", r.subtype, feat: false, interests: [r.tag]),
            I.place("up", ["US"], "landmark", r.subtype.capitalized, feat: true),
            I.place("nat", ["US"], "national", r.subtype, feat: true),
            I.place("reg", ["US"], "regional", r.subtype, feat: true),
        ])
    }

    private func twin(_ r: Row) throws -> Catalog {
        try I.catalog([
            I.place("lm", ["US"], "landmark", "tower"),
            I.place("t", ["US"], "landmark", "x", feat: true, interests: [r.tag]),
            I.place("u", ["US"], "landmark", "x", feat: true),
        ])
    }

    private func group(_ c: Catalog, _ g: Category, _ enabled: Set<Category> = [], hidden: Set<Category> = [],
                       featuredOnly: Bool = true) -> [String] {
        I.ids(c.places(in: .global, homeCountry: "US", group: g, query: "", featuredOnly: featuredOnly, enabled: Enabled.of(enabled, hidden: hidden)))
    }

    @Test(arguments: rows) func noBaseGroupEvenWhenFeatured(_ r: Row) throws {
        let c = try catalog(r)
        for id in ["t", "u", "n"] {
            let p = try #require(c.place(id: id))
            #expect(!p.hasKindCategory, "\(id)")
            for enabled in [Set<Category>(), [r.interest], Set(CategorySets.stored)] {
                #expect(p.categories(in: Enabled.of(enabled, hidden: [])).allSatisfy { !Category.kindDerived.contains($0) }, "\(id) \(enabled)")
            }
        }
        #expect(try #require(c.place(id: "t")).categories(in: Enabled.of([r.interest], hidden: [])).count == 1)
        #expect(try #require(c.place(id: "t")).categories(in: Enabled.of([], hidden: [])).isEmpty)
        #expect(try #require(c.place(id: "u")).categories(in: Enabled.of(Set(CategorySets.stored), hidden: [])).isEmpty, "untagged: nowhere")
    }

    @Test(arguments: rows) func shownOnlyThroughTheEnabledInterest(_ r: Row) throws {
        let c = try catalog(r)
        let t = try #require(c.place(id: "t")), u = try #require(c.place(id: "u"))
        #expect(!t.isShown(in: Enabled.of([], hidden: [])) && !t.isShown(in: Enabled.of([])), "featured, but no base group")
        #expect(t.isShown(in: Enabled.of([r.interest], hidden: Set(Category.kindDerived))) && t.isShown(in: Enabled.of([r.interest])))
        let others = Set(CategorySets.stored).subtracting([r.interest])
        #expect(!t.isShown(in: Enabled.of(others, hidden: [])) && !t.isShown(in: Enabled.of(others)), "another interest does not show it")
        #expect(!u.isShown(in: Enabled.of(Set(CategorySets.stored), hidden: [])) && !u.isShown(in: Enabled.of(Set(CategorySets.stored))))
    }

    @Test(arguments: rows) func hasNoPrimaryCategoryWithoutAKindCategoryOrAnEnabledInterest(_ r: Row) throws {
        let c = try catalog(r)
        let t = try #require(c.place(id: "t")), u = try #require(c.place(id: "u"))
        #expect(t.primaryCategory(enabled: Enabled.of([])) == nil && u.primaryCategory(enabled: Enabled.of(Set(CategorySets.stored))) == nil)
        #expect(t.primaryCategory(enabled: Enabled.of([r.interest])) == r.interest)
        #expect(!group(c, .landmarks).contains("t") && !group(c, .landmarks, [r.interest]).contains("t"))
    }

    @Test(arguments: rows) func landmarksListsAndCountsExcludeIt(_ r: Row) throws {
        let c = try catalog(r)
        for featuredOnly in [true, false] {
            for enabled in [Set<Category>(), [r.interest]] {
                let l = group(c, .landmarks, enabled, featuredOnly: featuredOnly)
                #expect(Set(l).isDisjoint(with: ["t", "u", "n"]), "\(featuredOnly) \(enabled)")
                #expect(l.contains("lm") && l.contains("up"), "case-different subtype stays a landmark")
            }
        }
        let off = I.ids(c.places(in: .global, homeCountry: "US", kind: .landmark, query: "", featuredOnly: true, enabled: Enabled.of()))
        #expect(Set(off).isDisjoint(with: ["t", "u", "n"]))
        let on = Set(I.ids(c.places(in: .global, homeCountry: "US", kind: .landmark, query: "", featuredOnly: true, enabled: Enabled.of([r.interest]))))
        #expect(on.contains("t") && !on.contains("n") && !on.contains("u"), "featured-only: n is not featured, u carries no interest")
        #expect(c.featuredCount(in: .global, homeCountry: "US", kind: .landmark, enabled: Enabled.of()) == 2, "lm and the case decoy")
        #expect(c.chipCount(in: .global, homeCountry: "US", group: .landmarks, enabled: Enabled.of()) == 2)
    }

    @Test(arguments: rows) func otherKindsKeepTheirBaseGroup(_ r: Row) throws {
        let c = try catalog(r)
        #expect(try #require(c.place(id: "nat")).categories(in: Enabled.of([], hidden: [])) == [.nationalParks])
        #expect(try #require(c.place(id: "reg")).categories(in: Enabled.of([], hidden: [])) == [.stateAndRegionalParks])
        #expect(try #require(c.place(id: "up")).categories(in: Enabled.of([], hidden: [])) == [.landmarks], "case-sensitive subtype")
    }

    @Test(arguments: rows) func suggestionsNeedTheInterest(_ r: Row) throws {
        let c = try catalog(r)
        let off = Set(I.ids(c.popular(in: .global, homeCountry: "US", kind: nil, limit: 50, excluding: [], enabled: Enabled.of())))
        #expect(off.isDisjoint(with: ["t", "u", "n"]) && off.contains("lm"))
        let on = Set(I.ids(c.popular(in: .global, homeCountry: "US", kind: nil, limit: 50, excluding: [], enabled: Enabled.of([r.interest]))))
        #expect(on.contains("t") && !on.contains("u"))
    }

    @Test(arguments: rows) func searchStillFindsIt(_ r: Row) throws {
        let c = try catalog(r)
        for id in ["t", "u", "n"] {
            #expect(I.ids(c.places(in: .global, homeCountry: "US", kind: nil, query: "Name \(id)", enabled: Enabled.of())).contains(id), "\(id)")
        }
    }

    @Test(arguments: rows) func progressRingAndExtraVisit(_ r: Row) throws {
        let c = try catalog(r)
        let s = Progress.summary(catalog: c, visits: [], scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(s.groups.first { $0.group == .landmarks }?.total == 2, "lm and the case decoy")
        let ring = try #require(Category.allCases.first { $0.rawValue == r.tag })
        #expect(s.groups.first { $0.group == ring }?.total == 1, "t only: n is not featured and unvisited, the untagged one is in no ring")
        let v = Progress.summary(catalog: c, visits: [A.visit("t", day: 1), A.visit("u", day: 2)], scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(v.groups.first { $0.group == .landmarks }?.visited == 0)
        #expect(v.groups.first { $0.group == ring }?.visited == 1)
        #expect(v.extraVisited == 1, "the untagged one is outside every list")
        // A visit to the non-featured tagged place joins the ring on both sides.
        let w = Progress.summary(catalog: c, visits: [A.visit("n", day: 3)], scope: .global, homeCountry: "US", enabled: Enabled.of())
        #expect(w.groups.first { $0.group == ring } == GroupProgress(group: ring, visited: 1, total: 2))
        #expect(w.groups.first { $0.group == .landmarks }?.visited == 0 && w.extraVisited == 0)
    }

    @Test(arguments: rows) func curiosityAndFirstsAreNotEarnedByThisVisit(_ r: Row) throws {
        let c = try catalog(r), t = try twin(r)
        let one = [A.visit("t", day: 1)]
        let cur = try A.series(Awards.compute(visits: one, catalog: c, homeCountry: "US"), .curiosity)
        #expect(cur.next?.progress.current == 1, "only its own interest group, not landmarks")
        let ordinary = try A.series(Awards.compute(visits: one, catalog: t, homeCountry: "US"), .curiosity)
        #expect(ordinary.next?.progress.current == 2, "an ordinary place covers landmarks + its interest")
        #expect(try A.series(Awards.compute(visits: one, catalog: c, homeCountry: "US"), .firsts).earned.isEmpty, "no firsts.landmarks")
        let none = try A.series(Awards.compute(visits: [A.visit("u", day: 1)], catalog: c, homeCountry: "US"), .curiosity)
        #expect(none.next?.progress.current == 0)
        let lm = try A.series(Awards.compute(visits: [A.visit("lm", day: 1)], catalog: c, homeCountry: "US"), .curiosity)
        #expect(lm.next?.progress.current == 1)
    }

    @Test(arguments: rows) func otherSimilarSubtypesKeepTheLandmarksBaseGroup(_ r: Row) throws {
        _ = r
        for st in ["beach", "ski_resort", "zoo", "theme_park", "dive_site", "lighthouse", "sacred_site"] {
            let c = try I.catalog([I.place("x", ["US"], "landmark", st, feat: true)])
            #expect(try #require(c.place(id: "x")).categories(in: Enabled.of([], hidden: [])) == [.landmarks], "\(st)")
        }
    }

    @Test func realCatalogAirportsAreAllTagged() throws {
        let c = try CatalogDataTests.load()
        let airports = c.places.filter { $0.kind == .landmark && $0.subtype == "airport" && !$0.retired }
        #expect(!airports.isEmpty)
        let untagged = airports.filter { !$0.interests.contains(.airports) }
        #expect(untagged.isEmpty, "\(untagged.count) airports without the 'airports' tag, e.g. \(untagged.prefix(3).map(\.id))")
        #expect(airports.allSatisfy { !$0.hasKindCategory })
    }
}

import Testing
import Foundation
@testable import RoampassCore

/// Primary country of a place: the Home country when the place lists it, otherwise the first code in the data.
struct PrimaryCountryTests {
    typealias F = TestFixtures

    private func place(_ codes: [String]) throws -> Place {
        let c = try F.catalog(places: [F.place("wd:1", "X", codes, "national")])
        return try #require(c.places.first)
    }

    // MARK: API

    @Test func homeInListBecomesPrimary() throws {
        let p = try place(["CA", "US"])
        #expect(p.primaryCountry(home: "US") == "US")
        #expect(p.primaryCountry(home: "CA") == "CA")
    }

    @Test func homeNotInListFallsBackToFirstCode() throws {
        let p = try place(["CA", "US"])
        #expect(p.primaryCountry(home: "DE") == "CA")
        #expect(p.primaryCountry(home: "ZZ") == "CA")
    }

    @Test func homeIsComparedCaseInsensitivelyAndReturnsTheCatalogSpelling() throws {
        let p = try place(["CA", "US"])
        #expect(p.primaryCountry(home: "us") == "US")
        #expect(p.primaryCountry(home: "Us") == "US")
        // The catalog only accepts uppercase codes, so the returned spelling is always the catalog's uppercase one.
        #expect(p.primaryCountry(home: "ca") == "CA")
        #expect(p.countryCodesOrdered(home: "us") == ["US", "CA"])
    }

    @Test func emptyHomeFallsBackToFirstCode() throws {
        #expect(try place(["CA", "US"]).primaryCountry(home: "") == "CA")
        #expect(try place(["CA", "US"]).countryCodesOrdered(home: "") == ["CA", "US"])
    }

    @Test func singleCountryPlaceAlwaysReturnsItsCountry() throws {
        let p = try place(["FR"])
        for home in ["FR", "fr", "US", ""] {
            #expect(p.primaryCountry(home: home) == "FR", "home '\(home)'")
            #expect(p.countryCodesOrdered(home: home) == ["FR"], "home '\(home)'")
        }
    }

    @Test func emptyCountryCodesGiveNilAndEmptyList() throws {
        let p = try place([])
        for home in ["US", ""] {
            #expect(p.primaryCountry(home: home) == nil)
            #expect(p.countryCodesOrdered(home: home) == [])
        }
    }

    @Test func orderedPutsPrimaryFirstAndKeepsTheRestInDataOrder() throws {
        let p = try place(["AR", "BR", "PY", "UY", "VE"])
        #expect(p.countryCodesOrdered(home: "PY") == ["PY", "AR", "BR", "UY", "VE"])
        #expect(p.countryCodesOrdered(home: "VE") == ["VE", "AR", "BR", "PY", "UY"])
        #expect(p.countryCodesOrdered(home: "AR") == ["AR", "BR", "PY", "UY", "VE"])
        #expect(p.countryCodesOrdered(home: "br") == ["BR", "AR", "PY", "UY", "VE"])
        #expect(p.countryCodesOrdered(home: "DE") == ["AR", "BR", "PY", "UY", "VE"])
        for home in ["PY", "DE", "ve"] {
            let o = p.countryCodesOrdered(home: home)
            #expect(Set(o) == Set(p.countryCodes) && o.count == p.countryCodes.count)
            #expect(o.first == p.primaryCountry(home: home))
        }
    }

    // MARK: Passport

    private func visit(_ place: String, day: Double) -> Visit {
        Visit(id: UUID(), placeID: place, visitedAt: Date(timeIntervalSince1970: day * 86_400),
              note: "", inscription: "", stampSeed: 0,
              createdAt: Date(timeIntervalSince1970: 1), updatedAt: Date(timeIntervalSince1970: 1))
    }

    private func passportCatalog() throws -> Catalog {
        try F.catalog(places: [
            F.place("niagara", "Niagara", ["CA", "US"], "national"),
            F.place("u1", "Us One", ["US"], "national"),
            F.place("c1", "Ca One", ["CA"], "national"),
            F.place("none", "Nowhere", [], "national"),
        ])
    }

    private var visits: [Visit] { [visit("niagara", day: 1), visit("u1", day: 2), visit("c1", day: 3)] }

    @Test func multiCountryPlaceGoesOnTheHomeCountryPage() throws {
        let us = PassportPages.build(visits: visits, catalog: try passportCatalog(), homeCountry: "US")
        #expect(us.pages.map(\.countryCode) == ["US", "CA"])      // niagara (day 1) now opens the US page
        #expect(us.pages[0].placeIDs == ["niagara", "u1"])
        #expect(us.pages[1].placeIDs == ["c1"])
        let ca = PassportPages.build(visits: visits, catalog: try passportCatalog(), homeCountry: "CA")
        #expect(ca.pages.map(\.countryCode) == ["CA", "US"])
        #expect(ca.pages[0].placeIDs == ["niagara", "c1"])
        #expect(ca.pages[1].placeIDs == ["u1"])
    }

    @Test func homeNotInTheListUsesTheFirstCodesPage() throws {
        for home in ["DE", "ZZ", ""] {
            let b = PassportPages.build(visits: visits, catalog: try passportCatalog(), homeCountry: home)
            #expect(b.pages.map(\.countryCode) == ["CA", "US"], "home '\(home)'")
            #expect(b.pages[0].placeIDs == ["niagara", "c1"], "home '\(home)'")
        }
    }

    @Test func homeCountryCaseDoesNotMatter() throws {
        let b = PassportPages.build(visits: visits, catalog: try passportCatalog(), homeCountry: "us")
        #expect(b.pages.map(\.countryCode) == ["US", "CA"])
    }

    @Test func switchingHomeMovesTheStampButNeverLosesAVisit() throws {
        let cat = try passportCatalog()
        var reference: Set<String>?
        for home in ["CA", "US", "DE", "ca"] {
            let b = PassportPages.build(visits: visits, catalog: cat, homeCountry: home)
            #expect(b.visitedCount == 3, "home \(home)")
            #expect(b.isUnlocked)
            let ids = Set(b.pages.flatMap(\.placeIDs))
            #expect(ids == ["niagara", "u1", "c1"], "home \(home)")
            #expect(b.pages.flatMap(\.placeIDs).count == 3, "each stamp on one page only, home \(home)")
            if let reference { #expect(ids == reference) }
            reference = ids
        }
    }

    @Test func placeWithoutCountryCodesStillCountsButHasNoPageForAnyHome() throws {
        for home in ["US", "ZZ"] {
            let b = PassportPages.build(visits: [visit("none", day: 1)], catalog: try passportCatalog(), homeCountry: home)
            #expect(b.visitedCount == 1)
            #expect(b.pages == [])
        }
    }

    @Test func earliestDuplicateRuleStillAppliesWithHome() throws {
        let v = [visit("niagara", day: 9), visit("niagara", day: 2), visit("c1", day: 5)]
        let b = PassportPages.build(visits: v, catalog: try passportCatalog(), homeCountry: "US")
        #expect(b.visitedCount == 2)
        #expect(b.pages.map(\.countryCode) == ["US", "CA"])      // niagara's day 2 puts US first
    }

    // MARK: Milestones

    private func msCatalog() throws -> Catalog {
        try F.catalog(places: [
            F.place("niagara", "Niagara", ["CA", "US"], "national"),
            F.place("u1", "Us One", ["US"], "national"),
            F.place("c1", "Ca One", ["CA"], "national"),
            F.place("de1", "De One", ["DE"], "national"),
            F.place("jp1", "Jp One", ["JP"], "national"),
            F.place("none", "Nowhere", [], "national"),
        ] + (1...4).map { F.place("x\($0)", "X\($0)", ["US"], "national") })
    }

    @Test func newCountryIsThePrimaryCountryOfTheMarkedPlace() throws {
        let c = try msCatalog()
        #expect(VisitMilestones.after(marking: "niagara", visitedBefore: [], catalog: c, homeCountry: "US")
                == [.firstStampEver, .newCountry(code: "US", ordinal: 1)])
        #expect(VisitMilestones.after(marking: "niagara", visitedBefore: [], catalog: c, homeCountry: "CA")
                == [.firstStampEver, .newCountry(code: "CA", ordinal: 1)])
        #expect(VisitMilestones.after(marking: "niagara", visitedBefore: [], catalog: c, homeCountry: "DE")
                == [.firstStampEver, .newCountry(code: "CA", ordinal: 1)])
    }

    @Test func laterVisitToAHomeCountryOnlyPlaceIsNotANewCountry() throws {
        let c = try msCatalog()
        #expect(VisitMilestones.after(marking: "u1", visitedBefore: ["niagara"], catalog: c, homeCountry: "US").isEmpty)
        #expect(VisitMilestones.after(marking: "c1", visitedBefore: ["niagara"], catalog: c, homeCountry: "CA").isEmpty)
    }

    @Test func primaryCountryDecidesWhetherAMultiCountryPlaceIsNew() throws {
        let c = try msCatalog()
        // Only a US place visited: Niagara is not new with home US, but is a new country CA otherwise.
        #expect(VisitMilestones.after(marking: "niagara", visitedBefore: ["u1"], catalog: c, homeCountry: "US").isEmpty)
        #expect(VisitMilestones.after(marking: "niagara", visitedBefore: ["u1"], catalog: c, homeCountry: "CA")
                == [.newCountry(code: "CA", ordinal: 2)])
        #expect(VisitMilestones.after(marking: "niagara", visitedBefore: ["u1"], catalog: c, homeCountry: "ZZ")
                == [.newCountry(code: "CA", ordinal: 2)])
    }

    @Test func visitedPlaceCoversOnlyItsPrimaryCountry() throws {
        let c = try msCatalog()
        // Niagara with home US covers US only: a CA-only place is a new country, ordinal 2.
        #expect(VisitMilestones.after(marking: "c1", visitedBefore: ["niagara"], catalog: c, homeCountry: "US")
                == [.newCountry(code: "CA", ordinal: 2)])
        // With home CA the primary is CA, so the US-only place is the new one.
        #expect(VisitMilestones.after(marking: "u1", visitedBefore: ["niagara"], catalog: c, homeCountry: "CA")
                == [.newCountry(code: "US", ordinal: 2)])
        // Home DE: primary is the first code CA, so CA is covered and US is new.
        #expect(VisitMilestones.after(marking: "c1", visitedBefore: ["niagara"], catalog: c, homeCountry: "DE").isEmpty)
        #expect(VisitMilestones.after(marking: "u1", visitedBefore: ["niagara"], catalog: c, homeCountry: "DE")
                == [.newCountry(code: "US", ordinal: 2)])
    }

    @Test func secondPlaceWithTheSamePrimaryCountryIsNotNewAndKeepsTheOrdinal() throws {
        let c = try F.catalog(places: [
            F.place("niagara", "Niagara", ["CA", "US"], "national"),
            F.place("other", "Other Border", ["DE", "US"], "national"),
            F.place("fr1", "Fr One", ["FR"], "national"),
        ])
        #expect(VisitMilestones.after(marking: "other", visitedBefore: ["niagara"], catalog: c, homeCountry: "US").isEmpty)
        #expect(VisitMilestones.after(marking: "fr1", visitedBefore: ["niagara", "other"], catalog: c, homeCountry: "US")
                == [.newCountry(code: "FR", ordinal: 2)])
        // Without a matching home the primaries are CA and DE: the second place is new, ordinal 2, FR is 3.
        #expect(VisitMilestones.after(marking: "other", visitedBefore: ["niagara"], catalog: c, homeCountry: "ZZ")
                == [.newCountry(code: "DE", ordinal: 2)])
        #expect(VisitMilestones.after(marking: "fr1", visitedBefore: ["niagara", "other"], catalog: c, homeCountry: "ZZ")
                == [.newCountry(code: "FR", ordinal: 3)])
    }

    @Test func ordinalCountsDistinctPrimaryCountries() throws {
        let c = try msCatalog()
        // Visited Niagara and a US place: with home US both are US (one country), with home CA/ZZ it is CA + US.
        #expect(VisitMilestones.after(marking: "de1", visitedBefore: ["niagara", "u1"], catalog: c, homeCountry: "US")
                == [.newCountry(code: "DE", ordinal: 2)])
        #expect(VisitMilestones.after(marking: "de1", visitedBefore: ["niagara", "u1"], catalog: c, homeCountry: "CA")
                == [.newCountry(code: "DE", ordinal: 3)])
        #expect(VisitMilestones.after(marking: "jp1", visitedBefore: ["niagara", "u1", "de1"], catalog: c, homeCountry: "ZZ")
                == [.newCountry(code: "JP", ordinal: 4)])
    }

    @Test func placeCountDoesNotDependOnHome() throws {
        let c = try msCatalog()
        let before: Set<String> = ["x1", "x2", "x3", "x4"]
        for home in ["US", "CA", "ZZ", ""] {
            let r = VisitMilestones.after(marking: "niagara", visitedBefore: before, catalog: c, homeCountry: home)
            #expect(r.last == .placeCount(5), "home '\(home)'")
        }
    }

    @Test func placeWithoutCountryCodesGivesNoNewCountryForAnyHome() throws {
        let c = try msCatalog()
        for home in ["US", "ZZ"] {
            #expect(VisitMilestones.after(marking: "none", visitedBefore: [], catalog: c, homeCountry: home) == [.firstStampEver])
        }
    }

    // MARK: Real catalog

    @Test func everyMultiCountryPlaceInTheRealCatalogHonoursEachOfItsCountriesAsHome() throws {
        let catalog = try CatalogDataTests.load()
        let multi = catalog.places.filter { $0.countryCodes.count > 1 }
        try #require(multi.count >= 90, "multi-country places: \(multi.count)")
        for p in multi {
            for code in p.countryCodes {
                #expect(p.primaryCountry(home: code) == code, "\(p.id) home \(code)")
                let o = p.countryCodesOrdered(home: code)
                #expect(o.first == code, "\(p.id) home \(code)")
                #expect(Set(o) == Set(p.countryCodes) && o.count == p.countryCodes.count, "\(p.id) home \(code)")
                #expect(Array(o.dropFirst()) == p.countryCodes.filter { $0 != code }, "\(p.id) rest order, home \(code)")
            }
            #expect(p.primaryCountry(home: "ZZ") == p.countryCodes.first, "\(p.id)")
            #expect(p.countryCodesOrdered(home: "ZZ") == p.countryCodes, "\(p.id)")
        }
    }
}

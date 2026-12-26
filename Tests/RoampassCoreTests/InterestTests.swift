import Testing
import Foundation
@testable import RoampassCore

enum InterestFixture {
    static func place(_ id: String, _ codes: [String] = ["US"], _ kind: String = "national", _ subtype: String = "x",
                      feat: Bool = true, interest: String? = nil, interests: [String]? = nil, retired: Bool = false) -> String {
        let c = codes.map { "\"\($0)\"" }.joined(separator: ",")
        var extra = ""
        if !feat { extra += ",\"rps_featured\":false" }
        if let interest { extra += ",\"interest\":\"\(interest)\"" }
        if let interests { extra += ",\"interests\":[\(interests.map { "\"\($0)\"" }.joined(separator: ","))]" }
        if retired { extra += ",\"retired\":true" }
        return "{\"id\":\"\(id)\",\"name\":\"Name \(id)\",\"countryCodes\":[\(c)],\"kind\":\"\(kind)\","
            + "\"subtype\":\"\(subtype)\",\"biome\":\"forest\",\"latitude\":10,\"longitude\":20\(extra)}"
    }

    static func catalog(_ places: [String]) throws -> Catalog { try TestFixtures.catalog(places: places) }

    static func single(_ json: String) throws -> Place {
        try #require(try catalog([json]).places.first)
    }

    static func ids(_ ps: [Place]) -> [String] { ps.map(\.id) }

    /// US: n1 national; nf national not featured; l1/l2 lighthouses (l2 popular); c1/c2/cch castles (cch is CH);
    /// m1/m2 mountains (protected); d1 dive site; cv1 cave; gone retired lighthouse; plain tower.
    static func mixed() throws -> Catalog {
        try catalog([
            place("n1"),
            place("nf", feat: false),
            place("l1", ["US"], "landmark", "lighthouse", feat: false, interest: "lighthouses"),
            place("l2", ["US"], "landmark", "lighthouse", feat: true, interest: "lighthouses"),
            place("c1", ["US"], "landmark", "castle", feat: false, interest: "castles"),
            place("c2", ["US"], "landmark", "castle", feat: true, interest: "castles"),
            place("cch", ["CH"], "landmark", "castle", feat: false, interest: "castles"),
            place("m1", ["US"], "protected", "x", feat: false, interest: "mountains"),
            place("m2", ["US"], "protected", "x", feat: true, interest: "mountains"),
            place("d1", ["US"], "landmark", "x", feat: false, interest: "diveSites"),
            place("cv1", ["US"], "landmark", "x", feat: false, interest: "caves"),
            place("gone", ["US"], "landmark", "lighthouse", feat: false, interest: "lighthouses", retired: true),
            place("plain", ["US"], "landmark", "tower"),
        ])
    }
}

struct InterestTests {
    typealias I = InterestFixture

    @Test func interestCasesAndRawValuesAreStable() {
        #expect(CategorySets.stored.map(\.rawValue) == ["lighthouses", "castles", "mountains", "diveSites", "caves", "capitals", "cities",
                    "beaches", "skiResorts", "sacredPlaces", "airports", "entertainmentParks", "zoosAndGardens", "museums", "lakes", "waterfalls", "unesco", "filmLocations", "regionalCities"])
        #expect(Category(rawValue: "diveSites") == .diveSites)
        #expect(Category(rawValue: "divesites") == nil)
    }

    // MARK: Decoding

    @Test func missingInterestKeyDecodesToNil() throws {
        #expect(try I.single(I.place("a")).interests.isEmpty)
    }

    @Test(arguments: CategorySets.stored)
    func knownInterestDecodes(_ interest: Category) throws {
        #expect(try I.single(I.place("a", interest: interest.rawValue)).interests == [interest])
    }

    @Test(arguments: ["", "Lighthouses", "volcanoes", "castle", "null", "5"])
    func unknownInterestValueDecodesToNilWithoutThrowing(_ raw: String) throws {
        #expect(try I.single(I.place("a", interest: raw)).interests.isEmpty, "'\(raw)'")
        // The rest of the place survives.
        #expect(try I.single(I.place("a", interest: raw)).id == "a")
    }

    @Test func nonStringInterestValueDoesNotBreakTheCatalog() throws {
        let json = "{\"id\":\"a\",\"name\":\"A\",\"countryCodes\":[\"US\"],\"kind\":\"national\",\"subtype\":\"x\","
            + "\"biome\":\"forest\",\"latitude\":1,\"longitude\":1,\"interest\":7}"
        #expect(try I.single(json).interests.isEmpty)
    }

    @Test func interestRoundTripsThroughEncoding() throws {
        let p = try I.single(I.place("a", ["US"], "landmark", "castle", feat: false, interest: "castles"))
        let data = try JSONEncoder().encode(p)
        let back = try JSONDecoder().decode(Place.self, from: data)
        #expect(back.interests == [.castles])
        #expect(back == p)
        let object = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(object["interests"] as? [String] == ["castles"])
        #expect(object["interest"] == nil)
        let plain = try JSONEncoder().encode(try I.single(I.place("b")))
        #expect(try JSONDecoder().decode(Place.self, from: plain).interests.isEmpty)
    }

    @Test func interestDoesNotChangeTheBaseFeaturedFlag() throws {
        #expect(try I.single(I.place("a", feat: true, interest: "caves")).isFeatured)
        #expect(try !I.single(I.place("a", feat: false, interest: "caves")).isFeatured)
        #expect(try I.single(I.place("a", interest: "caves")).isFeatured)
    }

    // MARK: Category

    @Test func placeGroupHasTwentyCasesWithTheInterestsAppended() {
        #expect(Category.allCases.map(\.rawValue) == ["nationalParks", "stateAndRegionalParks", "natureReserves",
            "historicSites", "landmarks", "lighthouses", "castles", "mountains", "diveSites", "caves", "capitals", "cities",
            "beaches", "skiResorts", "sacredPlaces", "airports", "entertainmentParks", "zoosAndGardens", "museums", "lakes", "waterfalls", "unesco", "filmLocations", "regionalCities"])
        for i in CategorySets.stored { #expect(Category(rawValue: i.rawValue) == i) }
    }

    @Test func kindDerivedAreTheFirstFiveCases() {
        #expect(Category.kindDerived == [.nationalParks, .stateAndRegionalParks, .natureReserves,
                                          .historicSites, .landmarks])
        #expect(Category.kindDerived.allSatisfy { $0.isKindDerived } && !CategorySets.stored.contains { $0.isKindDerived })
        #expect(Category.allCases.prefix(5).elementsEqual(Category.kindDerived))
    }

    @Test func groupsEnablingKeepsBaseThenInterestsInInterestOrder() {
        #expect(Category.ordered(Enabled.of([])) == Category.kindDerived)
        #expect(Category.ordered(Enabled.of([.caves, .lighthouses])) == Category.kindDerived + [.lighthouses, .caves])
        #expect(Category.ordered(Enabled.of([.diveSites, .castles, .mountains]))
                == Category.kindDerived + [.castles, .mountains, .diveSites])
        #expect(Category.ordered(Enabled.of(Set(CategorySets.stored))) == Category.allCases)
    }

    // MARK: Place.primaryCategory(enabled: Enabled.of()) and isShown

    @Test func groupForALabelIsTheFirstEnabledInterestElseTheBaseGroup() throws {
        let castle = try I.single(I.place("a", ["US"], "landmark", "castle", feat: false, interest: "castles"))
        #expect(castle.kindCategory == .historicSites)
        #expect(castle.primaryCategory(enabled: Enabled.of([])) == .historicSites)
        #expect(castle.primaryCategory(enabled: Enabled.of([.lighthouses, .caves])) == .historicSites)
        #expect(castle.primaryCategory(enabled: Enabled.of([.castles])) == .castles)
        #expect(castle.primaryCategory(enabled: Enabled.of(Set(CategorySets.stored))) == .castles)
        let mountain = try I.single(I.place("m", ["US"], "protected", "x", interest: "mountains"))
        #expect(mountain.primaryCategory(enabled: Enabled.of([.mountains])) == .mountains)
        #expect(mountain.primaryCategory(enabled: Enabled.of([])) == .natureReserves)
    }

    @Test func enabledInterestAddsAMembershipWithoutLeavingTheBaseGroup() throws {
        let featuredCastle = try I.single(I.place("a", ["US"], "landmark", "castle", feat: true, interest: "castles"))
        #expect(featuredCastle.categories(in: Enabled.of([], hidden: [])) == [.historicSites])
        #expect(featuredCastle.categories(in: Enabled.of([.castles], hidden: [])) == [.historicSites, .castles])
        #expect(featuredCastle.categories(in: Enabled.of([.castles], hidden: [.historicSites])) == [.castles])
        #expect(featuredCastle.categories(in: Enabled.of([.lighthouses], hidden: [.historicSites])).isEmpty)
        // The featured flag plays no part in membership: a place that is not featured is in its kind category all the same.
        let hiddenCastle = try I.single(I.place("b", ["US"], "landmark", "castle", feat: false, interest: "castles"))
        #expect(hiddenCastle.categories(in: Enabled.of([], hidden: [])) == [.historicSites])
        #expect(hiddenCastle.categories(in: Enabled.of([.castles], hidden: [])) == [.historicSites, .castles])
    }

    @Test func placeWithoutInterestKeepsItsBaseGroupWhateverIsEnabled() throws {
        let p = try I.single(I.place("a", ["US"], "landmark", "castle"))
        #expect(p.primaryCategory(enabled: Enabled.of(Set(CategorySets.stored))) == .historicSites)
        #expect(p.primaryCategory(enabled: Enabled.of([])) == p.kindCategory)
    }

    @Test(arguments: [(true, true), (true, false), (false, true), (false, false)])
    func isShownIsMembershipOfAnEnabledCategoryWhateverTheFeaturedFlag(_ pair: (Bool, Bool)) throws {
        let (featured, enabled) = pair
        let p = try I.single(I.place("a", feat: featured, interest: "caves"))   // kind national: kind category nationalParks
        #expect(p.isShown(in: enabled ? [.caves] : []) == enabled, "feat \(featured) enabled \(enabled)")
        #expect(p.isShown(in: [.nationalParks]), "feat \(featured): shown through its kind category")
        #expect(!p.isShown(in: [.castles]), "feat \(featured): an unrelated category does not show it")
    }

    @Test func placeWithoutInterestIsShownThroughItsKindCategoryOnlyWhateverTheFeaturedFlag() throws {
        let feat = try I.single(I.place("a"))
        let hidden = try I.single(I.place("b", feat: false))
        for p in [feat, hidden] {
            #expect(!p.isShown(in: Set(CategorySets.stored)), "no interest of its own: only its kind category shows it")
            #expect(p.isShown(in: Enabled.of(Set(CategorySets.stored))))
        }
    }

    @Test func disabledFeaturedInterestPlaceStaysInItsBaseGroup() throws {
        let p = try I.single(I.place("a", ["US"], "landmark", "lighthouse", feat: true, interest: "lighthouses"))
        #expect(p.primaryCategory(enabled: Enabled.of([])) == .landmarks)
        #expect(p.isShown(in: Enabled.of([])))
    }
}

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
        #expect(Interest.allCases.map(\.rawValue) == ["lighthouses", "castles", "mountains", "diveSites", "caves", "capitals", "cities",
                    "beaches", "skiResorts", "sacredPlaces", "airports", "entertainmentParks", "zoosAndGardens", "museums", "lakes", "waterfalls", "unesco", "filmLocations", "regionalCities"])
        #expect(Interest(rawValue: "diveSites") == .diveSites)
        #expect(Interest(rawValue: "divesites") == nil)
    }

    // MARK: Decoding

    @Test func missingInterestKeyDecodesToNil() throws {
        #expect(try I.single(I.place("a")).interest == nil)
    }

    @Test(arguments: Interest.allCases)
    func knownInterestDecodes(_ interest: Interest) throws {
        #expect(try I.single(I.place("a", interest: interest.rawValue)).interest == interest)
    }

    @Test(arguments: ["", "Lighthouses", "volcanoes", "castle", "null", "5"])
    func unknownInterestValueDecodesToNilWithoutThrowing(_ raw: String) throws {
        #expect(try I.single(I.place("a", interest: raw)).interest == nil, "'\(raw)'")
        // The rest of the place survives.
        #expect(try I.single(I.place("a", interest: raw)).id == "a")
    }

    @Test func nonStringInterestValueDoesNotBreakTheCatalog() throws {
        let json = "{\"id\":\"a\",\"name\":\"A\",\"countryCodes\":[\"US\"],\"kind\":\"national\",\"subtype\":\"x\","
            + "\"biome\":\"forest\",\"latitude\":1,\"longitude\":1,\"interest\":7}"
        #expect(try I.single(json).interest == nil)
    }

    @Test func interestRoundTripsThroughEncoding() throws {
        let p = try I.single(I.place("a", ["US"], "landmark", "castle", feat: false, interest: "castles"))
        let data = try JSONEncoder().encode(p)
        let back = try JSONDecoder().decode(Place.self, from: data)
        #expect(back.interest == .castles)
        #expect(back == p)
        let object = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(object["interests"] as? [String] == ["castles"])
        #expect(object["interest"] == nil)
        let plain = try JSONEncoder().encode(try I.single(I.place("b")))
        #expect(try JSONDecoder().decode(Place.self, from: plain).interest == nil)
    }

    @Test func interestDoesNotChangeTheBaseFeaturedFlag() throws {
        #expect(try I.single(I.place("a", feat: true, interest: "caves")).isFeatured)
        #expect(try !I.single(I.place("a", feat: false, interest: "caves")).isFeatured)
        #expect(try I.single(I.place("a", interest: "caves")).isFeatured)
    }

    // MARK: PlaceGroup

    @Test func placeGroupHasTwentyCasesWithTheInterestsAppended() {
        #expect(PlaceGroup.allCases.map(\.rawValue) == ["nationalParks", "stateAndRegionalParks", "natureReserves",
            "historicSites", "landmarks", "lighthouses", "castles", "mountains", "diveSites", "caves", "capitals", "cities",
            "beaches", "skiResorts", "sacredPlaces", "airports", "entertainmentParks", "zoosAndGardens", "museums", "lakes", "waterfalls", "unesco", "filmLocations", "regionalCities"])
        for i in Interest.allCases { #expect(PlaceGroup(rawValue: i.rawValue)?.interest == i) }
    }

    @Test func baseGroupsHaveNoInterest() {
        #expect(PlaceGroup.baseGroups == [.nationalParks, .stateAndRegionalParks, .natureReserves,
                                          .historicSites, .landmarks])
        #expect(PlaceGroup.baseGroups.allSatisfy { $0.interest == nil })
        #expect(PlaceGroup.allCases.prefix(5).elementsEqual(PlaceGroup.baseGroups))
    }

    @Test func groupsEnablingKeepsBaseThenInterestsInInterestOrder() {
        #expect(PlaceGroup.groups(enabling: []) == PlaceGroup.baseGroups)
        #expect(PlaceGroup.groups(enabling: [.caves, .lighthouses]) == PlaceGroup.baseGroups + [.lighthouses, .caves])
        #expect(PlaceGroup.groups(enabling: [.diveSites, .castles, .mountains])
                == PlaceGroup.baseGroups + [.castles, .mountains, .diveSites])
        #expect(PlaceGroup.groups(enabling: Set(Interest.allCases)) == PlaceGroup.allCases)
    }

    // MARK: Place.group(enabled:) and isShown

    @Test func groupForALabelIsTheFirstEnabledInterestElseTheBaseGroup() throws {
        let castle = try I.single(I.place("a", ["US"], "landmark", "castle", feat: false, interest: "castles"))
        #expect(castle.group == .historicSites)
        #expect(castle.group(enabled: []) == .historicSites)
        #expect(castle.group(enabled: [.lighthouses, .caves]) == .historicSites)
        #expect(castle.group(enabled: [.castles]) == .castles)
        #expect(castle.group(enabled: Set(Interest.allCases)) == .castles)
        let mountain = try I.single(I.place("m", ["US"], "protected", "x", interest: "mountains"))
        #expect(mountain.group(enabled: [.mountains]) == .mountains)
        #expect(mountain.group(enabled: []) == .natureReserves)
    }

    @Test func enabledInterestAddsAMembershipWithoutLeavingTheBaseGroup() throws {
        let featuredCastle = try I.single(I.place("a", ["US"], "landmark", "castle", feat: true, interest: "castles"))
        #expect(featuredCastle.groups(enabled: [], hiddenBase: []) == [.historicSites])
        #expect(featuredCastle.groups(enabled: [.castles], hiddenBase: []) == [.historicSites, .castles])
        #expect(featuredCastle.groups(enabled: [.castles], hiddenBase: [.historicSites]) == [.castles])
        #expect(featuredCastle.groups(enabled: [.lighthouses], hiddenBase: [.historicSites]).isEmpty)
        // A place that is not featured has no base membership.
        let hiddenCastle = try I.single(I.place("b", ["US"], "landmark", "castle", feat: false, interest: "castles"))
        #expect(hiddenCastle.groups(enabled: [], hiddenBase: []).isEmpty)
        #expect(hiddenCastle.groups(enabled: [.castles], hiddenBase: []) == [.castles])
    }

    @Test func placeWithoutInterestKeepsItsBaseGroupWhateverIsEnabled() throws {
        let p = try I.single(I.place("a", ["US"], "landmark", "castle"))
        #expect(p.group(enabled: Set(Interest.allCases)) == .historicSites)
        #expect(p.group(enabled: []) == p.group)
    }

    @Test(arguments: [(true, true), (true, false), (false, true), (false, false)])
    func isShownIsFeaturedOrInterestEnabled(_ pair: (Bool, Bool)) throws {
        let (featured, enabled) = pair
        let p = try I.single(I.place("a", feat: featured, interest: "caves"))
        #expect(p.isShown(enabled: enabled ? [.caves] : []) == (featured || enabled), "feat \(featured) enabled \(enabled)")
        #expect(p.isShown(enabled: [.castles]) == featured)
    }

    @Test func placeWithoutInterestIsShownOnlyWhenFeatured() throws {
        let feat = try I.single(I.place("a"))
        let hidden = try I.single(I.place("b", feat: false))
        #expect(feat.isShown(enabled: Set(Interest.allCases)))
        #expect(!hidden.isShown(enabled: Set(Interest.allCases)))
    }

    @Test func disabledFeaturedInterestPlaceStaysInItsBaseGroup() throws {
        let p = try I.single(I.place("a", ["US"], "landmark", "lighthouse", feat: true, interest: "lighthouses"))
        #expect(p.group(enabled: []) == .landmarks)
        #expect(p.isShown(enabled: []))
    }
}

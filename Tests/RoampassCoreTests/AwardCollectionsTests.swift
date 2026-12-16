import Testing
import Foundation
@testable import RoampassCore

// Collections: one medal per item, each with an outline the UI draws later. Core only decides what is earned. Medals are computed,
// never stored. Supersedes the earlier 5/10/25 and 25/50/75% ladder designs for US states and regions.
//
// OWNER DECISIONS (coordinator text; change here first if the owner changes them):
//  - Nine collections in this order: us (50 states), canada (13 provinces and territories), australia (8 states and territories),
//    europe, asia, africa, northAmerica, southAmerica, oceania (UN members only, Russia excluded from Europe and Asia).
//    Counts: Europe 43, Asia 46, Africa 54, North America 23, South America 12, Oceania 14 (192 + RU = 193).
//  - Item medal id "collection.<collection>.<key>": key is the lowercase slug of the English region name (non-alphanumerics become "-")
//    for us/canada/australia ("texas", "new-york", "newfoundland-and-labrador") and the lowercase ISO alpha-2 for countries ("fr").
//    Completion id "collection.<collection>.all" (isCompletion). No progress-step medals.
//  - An item is earned when a distinct visited, non-retired, catalog place qualifies: US/CA/AU items by exact Place.region of a place
//    whose countryCodes contain US/CA/AU (DC, territories, other regions, nil regions, other countries do not count); country items by
//    the code being in the place's countryCodes (cross-border places count for each country). Dated by the earliest qualifying visit.
//    Independent of scope, home country, featured flags, interests; aliases resolve; duplicates count once.
//  - Each collection exposes its items alphabetically by name, each with an earned date or nil, the total, the visited count, and the
//    completion medal (earned when every item is visited, dated by the last item; locked form n/total).
//  - Collections are NOT part of Awards.compute (the ladder series list and counts are unchanged). They are NOT tiered: never archived.
//    They feed newlyCompleted (the completion ids), the milestone diff (Awards.earnedMedalIDs) and the ActivityJournal ("award:<id>").
// Assumed Core API:
//   enum CollectionID: String, CaseIterable, Sendable { case us, canada, australia, europe, asia, africa, northAmerica, southAmerica, oceania }
//   struct CollectionItem: Hashable, Sendable { let key: String; let name: String; let earnedAt: Date?; var id: String }   // id = medal id
//   struct AwardCollection: Hashable, Sendable {
//       let collection: CollectionID; let items: [CollectionItem]; var total: Int; var visited: Int
//       var earned: [Award]        // earned item medals then the completion if complete, each Award(series: .collection, ...)
//       var completion: Award }    // earned or locked (progress visited/total, isCompletion)
//   AwardSeries.collection (placed after .interest, before .supporter; never produced by Awards.compute)
//   Awards.collections(visits:catalog:homeCountry:remembered:) -> [AwardCollection]   // the nine, in order
//   Awards.earnedMedalIDs(visits:catalog:homeCountry:remembered:) -> Set<String>      // ladder + collection medals, for the banner diff
//   enum UNMembers { static let codes: [String] }                                       // 193 ISO alpha-2 codes
//   Awards.newlyCompleted(...) also reports earned collection completions; ActivityJournal.build lists earned collection medals.
struct AwardCollectionsTests {
    typealias A = AwardFixture

    static let un = "AF AL DZ AD AO AG AR AM AU AT AZ BS BH BD BB BY BE BZ BJ BT BO BA BW BR BN BG BF BI CV KH CM CA CF TD CL CN CO KM CG CD CR CI HR CU CY CZ DK DJ DM DO EC EG SV GQ ER EE SZ ET FJ FI FR GA GM GE DE GH GR GD GT GN GW GY HT HN HU IS IN ID IR IQ IE IL IT JM JP JO KZ KE KI KP KR KW KG LA LV LB LS LR LY LI LT LU MG MW MY MV ML MT MH MR MU MX FM MD MC MN ME MA MZ MM NA NR NP NL NZ NI NE NG MK NO OM PK PW PA PG PY PE PH PL PT QA RO RU RW KN LC VC WS SM ST SA SN RS SC SL SG SK SI SB SO ZA SS ES LK SD SR SE CH SY TJ TZ TH TL TG TO TT TN TR TM TV UG UA AE GB US UY UZ VU VE VN YE ZM ZW".split(separator: " ").map(String.init)
    static let totals: [(CollectionID, Int)] = [(.us, 50), (.canada, 13), (.australia, 8), (.europe, 43), (.asia, 46), (.africa, 54),
                                                (.northAmerica, 23), (.southAmerica, 12), (.oceania, 14)]
    static let fifty = ["Alabama", "Alaska", "Arizona", "Arkansas", "California", "Colorado", "Connecticut", "Delaware", "Florida", "Georgia",
                        "Hawaii", "Idaho", "Illinois", "Indiana", "Iowa", "Kansas", "Kentucky", "Louisiana", "Maine", "Maryland",
                        "Massachusetts", "Michigan", "Minnesota", "Mississippi", "Missouri", "Montana", "Nebraska", "Nevada", "New Hampshire",
                        "New Jersey", "New Mexico", "New York", "North Carolina", "North Dakota", "Ohio", "Oklahoma", "Oregon", "Pennsylvania",
                        "Rhode Island", "South Carolina", "South Dakota", "Tennessee", "Texas", "Utah", "Vermont", "Virginia", "Washington",
                        "West Virginia", "Wisconsin", "Wyoming"]
    static let canada = ["Alberta", "British Columbia", "Manitoba", "New Brunswick", "Newfoundland and Labrador", "Northwest Territories",
                         "Nova Scotia", "Nunavut", "Ontario", "Prince Edward Island", "Quebec", "Saskatchewan", "Yukon"]
    static let australia = ["Queensland", "New South Wales", "Western Australia", "Victoria", "Tasmania", "South Australia", "Northern Territory",
                            "Australian Capital Territory"]
    static func slug(_ s: String) -> String { s.lowercased().replacingOccurrences(of: " ", with: "-") }

    /// Region collections: (collection, country code, names).
    static let regionSets: [(CollectionID, String, [String])] = [(.us, "US", fifty), (.canada, "CA", canada), (.australia, "AU", australia)]
    static func countryCodes(_ c: CollectionID) -> [String] {
        let continent: Continent
        switch c {
        case .europe: continent = .europe
        case .asia: continent = .asia
        case .africa: continent = .africa
        case .northAmerica: continent = .northAmerica
        case .southAmerica: continent = .southAmerica
        case .oceania: continent = .oceania
        default: return []
        }
        return un.filter { Continent.of(countryCode: $0) == continent && $0 != "RU" }.sorted()
    }

    private static func json(_ id: String, codes: [String], region: String? = nil, retired: Bool = false, extra: String = "") -> String {
        let c = codes.map { "\"\($0)\"" }.joined(separator: ",")
        let r = region.map { ",\"region\":\"\($0)\"" } ?? ""
        return "{\"id\":\"\(id)\",\"name\":\"Name \(id)\",\"countryCodes\":[\(c)],\"kind\":\"national\",\"subtype\":\"x\",\"biome\":\"forest\","
            + "\"latitude\":10,\"longitude\":20\(r)\(retired ? ",\"retired\":true" : "")\(extra)}"
    }
    private func catalog(_ places: [String], aliases: String? = nil) throws -> Catalog {
        let profiles = [TestFixtures.usProfile, TestFixtures.chProfile, TestFixtures.frProfile, TestFixtures.aqProfile].joined(separator: ",")
        let a = aliases.map { ",\"aliases\":\($0)" } ?? ""
        return try Catalog.decode(from: Data("{\"places\":[\(places.joined(separator: ","))],\"countries\":[\(profiles)]\(a)}".utf8))
    }
    private func coll(_ id: CollectionID, _ visits: [Visit], _ c: Catalog, home: String = "US", remembered: [RememberedCompletion] = []) throws -> AwardCollection {
        let all = Awards.collections(visits: visits, catalog: c, homeCountry: home, remembered: remembered)
        return try #require(all.first { $0.collection == id }, "collection \(id) missing")
    }
    private func item(_ col: AwardCollection, _ key: String) throws -> CollectionItem { try #require(col.items.first { $0.key == key }, "item \(key)") }
    private func ids(_ a: [Award]) -> [String] { a.map(\.id) }

    /// One place per item: "s_texas", "c_FR".
    private func regionPlaces(_ id: CollectionID) -> [String] {
        let (_, code, names) = Self.regionSets.first { $0.0 == id }!
        return names.map { Self.json("r_\(Self.slug($0))", codes: [code], region: $0) }
    }
    private func regionVisits(_ id: CollectionID, count: Int, startDay: Double = 1) -> [Visit] {
        let names = Self.regionSets.first { $0.0 == id }!.2
        return (0..<count).map { A.visit("r_\(Self.slug(names[$0]))", day: startDay + Double($0)) }
    }
    private func countryPlaces(_ codes: [String]) -> [String] { codes.map { Self.json("c_\($0)", codes: [$0]) } }
    private func countryVisits(_ codes: [String], count: Int, startDay: Double = 1) -> [Visit] { (0..<count).map { A.visit("c_\(codes[$0])", day: startDay + Double($0)) } }

    // MARK: Constants and shape

    @Test func theUNListHas193UniqueCodesAndEveryOneResolvesToAContinent() {
        #expect(UNMembers.codes.count == 193 && Set(UNMembers.codes).count == 193)
        #expect(Set(UNMembers.codes) == Set(Self.un), "differs from the independent list: \(Set(UNMembers.codes).symmetricDifference(Self.un).sorted())")
        #expect(UNMembers.codes.allSatisfy { $0.count == 2 && $0 == $0.uppercased() })
        let unresolved = UNMembers.codes.filter { Continent.of(countryCode: $0) == nil }
        #expect(unresolved.isEmpty, "UN members without a continent: \(unresolved)")
        for observer in ["VA", "PS", "TW", "XK", "EH", "HK", "GL", "PR"] { #expect(!UNMembers.codes.contains(observer), "\(observer)") }
    }

    @Test func theNineCollectionsComeInOrderWithFixedTotalsAndAreAlwaysPresent() throws {
        #expect(CollectionID.allCases == [.us, .canada, .australia, .europe, .asia, .africa, .northAmerica, .southAmerica, .oceania])
        #expect(CollectionID.northAmerica.rawValue == "northAmerica" && CollectionID.us.rawValue == "us")
        let c = try catalog([Self.json("p", codes: ["JP"])])   // no US, CA or AU place at all: the lists are fixed data
        let all = Awards.collections(visits: [], catalog: c, homeCountry: "JP")
        #expect(all.map(\.collection) == CollectionID.allCases)
        for (id, total) in Self.totals {
            let col = try #require(all.first { $0.collection == id })
            #expect(col.total == total && col.items.count == total && col.visited == 0, "\(id)")
            #expect(col.items.allSatisfy { $0.earnedAt == nil } && col.earned.isEmpty)
            #expect(col.completion == Award(id: "collection.\(id.rawValue).all", series: .collection, earnedAt: nil,
                                            progress: .init(current: 0, target: total), isCompletion: true), "\(id)")
        }
    }

    @Test func itemKeysNamesAndOrderAreStable() throws {
        let all = Awards.collections(visits: [], catalog: try catalog([]), homeCountry: "US")
        for (id, _, names) in Self.regionSets {
            let col = try #require(all.first { $0.collection == id })
            #expect(Set(col.items.map(\.name)) == Set(names), "\(id)")
            #expect(Set(col.items.map(\.key)) == Set(names.map(Self.slug)), "\(id)")
        }
        for id in [CollectionID.europe, .asia, .africa, .northAmerica, .southAmerica, .oceania] {
            let col = try #require(all.first { $0.collection == id })
            #expect(Set(col.items.map(\.key)) == Set(Self.countryCodes(id).map { $0.lowercased() }), "\(id)")
        }
        for col in all {
            #expect(Set(col.items.map(\.key)).count == col.items.count && col.items.allSatisfy { !$0.name.isEmpty }, "\(col.collection)")
            for (a, b) in zip(col.items, col.items.dropFirst()) {
                #expect(a.name.compare(b.name, options: [.caseInsensitive, .diacriticInsensitive]) != .orderedDescending, "\(col.collection): \(a.name) before \(b.name)")
            }
            #expect(col.items.map(\.id) == col.items.map { "collection.\(col.collection.rawValue).\($0.key)" })
        }
        let us = try #require(all.first { $0.collection == .us })
        #expect(us.items.map(\.name) == Self.fifty, "alphabetical by English name")
        #expect(Set(us.items.map(\.key)).isSuperset(of: ["texas", "new-york", "north-carolina", "west-virginia"]))
        let ca = try #require(all.first { $0.collection == .canada })
        #expect(ca.items.map(\.key).contains("newfoundland-and-labrador") && ca.items.map(\.key).contains("prince-edward-island"))
        let au = try #require(all.first { $0.collection == .australia })
        #expect(au.items.map(\.key).contains("australian-capital-territory"))
        let eu = try #require(all.first { $0.collection == .europe })
        #expect(eu.items.first { $0.key == "fr" }?.name == "France" && !eu.items.map(\.key).contains("ru") && !eu.items.map(\.key).contains("va"))
        #expect(!(try #require(all.first { $0.collection == .asia })).items.map(\.key).contains("ru"))
    }

    @Test func theCountryCollectionsPartitionTheUNMembersWithoutRussia() throws {
        let all = Awards.collections(visits: [], catalog: try catalog([]), homeCountry: "US")
        var union = Set<String>()
        for id in [CollectionID.europe, .asia, .africa, .northAmerica, .southAmerica, .oceania] {
            let keys = Set(try #require(all.first { $0.collection == id }).items.map { $0.key.uppercased() })
            #expect(union.isDisjoint(with: keys), "\(id) overlaps")
            union.formUnion(keys)
        }
        #expect(union.count == 192 && !union.contains("RU") && union == Set(Self.un).subtracting(["RU"]))
        #expect(try #require(all.first { $0.collection == .asia }).items.contains { $0.key == "tr" }, "Turkey follows the Continent table: Asia")
    }

    // MARK: Earning item medals

    @Test func oneVisitEarnsOneItemMedalDatedByThatVisit() throws {
        let c = try catalog(regionPlaces(.us))
        let col = try coll(.us, [A.visit("r_texas", day: 7)], c)
        #expect(col.visited == 1 && col.total == 50)
        let tx = try item(col, "texas")
        #expect(tx.earnedAt == A.date(7) && tx.id == "collection.us.texas")
        #expect(col.items.filter { $0.earnedAt != nil }.count == 1)
        #expect(col.earned == [Award(id: "collection.us.texas", series: .collection, earnedAt: A.date(7), progress: .init(current: 1, target: 1))])
        #expect(col.completion.earnedAt == nil && col.completion.progress == .init(current: 1, target: 50) && col.completion.isCompletion)
    }

    @Test func theItemIsDatedByTheEarliestQualifyingVisitAcrossPlacesAndDuplicates() throws {
        let c = try catalog([Self.json("a", codes: ["US"], region: "Texas"), Self.json("b", codes: ["US"], region: "Texas"), Self.json("o", codes: ["US"], region: "Utah")])
        let v = [A.visit("a", day: 9), A.visit("b", day: 3), A.visit("a", day: 1), A.visit("o", day: 4), A.visit("b", day: 2)]
        let col = try coll(.us, v, c)
        let tx = try item(col, "texas"), ut = try item(col, "utah")
        #expect(tx.earnedAt == A.date(1) && ut.earnedAt == A.date(4) && col.visited == 2)
    }

    @Test func thereAreNoProgressStepMedalsOnlyItemsAndTheCompletion() throws {
        let c = try catalog(regionPlaces(.us))
        for n in [5, 10, 25, 49] {
            let col = try coll(.us, regionVisits(.us, count: n), c)
            #expect(col.earned.count == n && col.visited == n)
            #expect(col.earned.allSatisfy { $0.id.hasPrefix("collection.us.") && $0.id != "collection.us.all" && $0.progress == .init(current: 1, target: 1) && !$0.isCompletion }, "\(n)")
            #expect(col.completion.earnedAt == nil && col.completion.progress == .init(current: n, target: 50))
        }
    }

    @Test(arguments: [CollectionID.us, .canada, .australia])
    func visitingEveryRegionEarnsTheCompletionDatedByTheLastItem(_ id: CollectionID) throws {
        let total = Self.regionSets.first { $0.0 == id }!.2.count
        let col = try coll(id, regionVisits(id, count: total), try catalog(regionPlaces(id)))
        #expect(col.visited == total && col.earned.count == total + 1 && col.items.allSatisfy { $0.earnedAt != nil })
        let all = col.completion
        #expect(all.id == "collection.\(id.rawValue).all" && all.isCompletion && all.earnedAt == A.date(Double(total)) && all.progress == .init(current: total, target: total))
        #expect(col.earned.last == all, "the completion closes the list")
        // The item order of visits does not matter: the completion is dated by the last item.
        let reversed = (0..<total).map { A.visit("r_\(Self.slug(Self.regionSets.first { $0.0 == id }!.2[total - 1 - $0]))", day: Double($0 + 1)) }
        #expect(try coll(id, reversed, try catalog(regionPlaces(id))).completion.earnedAt == A.date(Double(total)))
    }

    @Test(arguments: [CollectionID.europe, .asia, .africa, .northAmerica, .southAmerica, .oceania])
    func visitingEveryCountryEarnsTheCompletionAndOneAlmostDoesNot(_ id: CollectionID) throws {
        let codes = Self.countryCodes(id), c = try catalog(countryPlaces(codes))
        let almost = try coll(id, countryVisits(codes, count: codes.count - 1), c)
        #expect(almost.completion.earnedAt == nil && almost.completion.progress == .init(current: codes.count - 1, target: codes.count) && almost.visited == codes.count - 1)
        let full = try coll(id, countryVisits(codes, count: codes.count), c)
        #expect(full.completion.earnedAt == A.date(Double(codes.count)) && full.earned.count == codes.count + 1 && full.visited == codes.count)
        #expect(try item(full, codes[0].lowercased()).id == "collection.\(id.rawValue).\(codes[0].lowercased())")
    }

    // MARK: What counts (regions)

    @Test(arguments: ["District of Columbia", "Puerto Rico", "Guam", "American Samoa", "U.S. Virgin Islands", "Northern Mariana Islands",
                      "British Columbia", "Manitoba", "Ontario", "Yukon", "texas", "TEXAS", "Texas ", "Tex", ""])
    func nonStatesDoNotCount(_ region: String) throws {
        let c = try catalog([Self.json("x", codes: ["US"], region: region)])
        #expect(try coll(.us, [A.visit("x", day: 1)], c).visited == 0, "region '\(region)'")
    }

    @Test func placesWithoutARegionOrOutsideTheCountryDoNotCount() throws {
        let c = try catalog([Self.json("norg", codes: ["US"]), Self.json("ca", codes: ["CA"], region: "Washington"), Self.json("fr", codes: ["FR"], region: "Texas"),
                             Self.json("ok", codes: ["US"], region: "Ohio")])
        #expect(try coll(.us, [A.visit("norg", day: 1), A.visit("ca", day: 2), A.visit("fr", day: 3)], c).visited == 0)
        #expect(try coll(.us, [A.visit("ok", day: 4)], c).visited == 1)
    }

    @Test func aMultiCountryPlaceCountsForItsOwnRegionInTheCountryThatListsIt() throws {
        let c = try catalog([Self.json("niagara", codes: ["CA", "US"], region: "New York"), Self.json("pk", codes: ["CA", "US"], region: "Ontario"),
                             Self.json("m", codes: ["CA", "US"], region: "Michigan")])
        let v = [A.visit("niagara", day: 1), A.visit("pk", day: 2), A.visit("m", day: 3)]
        #expect(try coll(.us, v, c).items.filter { $0.earnedAt != nil }.map(\.key) == ["michigan", "new-york"].sorted())
        #expect(try coll(.canada, v, c).items.filter { $0.earnedAt != nil }.map(\.key) == ["ontario"], "US-state regions of cross-border places do not count for Canada")
    }

    @Test func onlyTheSingleRegionCountsNeverTheRegionsList() throws {
        let c = try catalog([Self.json("multi", codes: ["US"], region: "Nevada", extra: ",\"regions\":[\"Nevada\",\"California\",\"Oregon\"]"),
                             Self.json("onlyList", codes: ["US"], extra: ",\"regions\":[\"Utah\"]")])
        let col = try coll(.us, [A.visit("multi", day: 1), A.visit("onlyList", day: 2)], c)
        #expect(col.items.filter { $0.earnedAt != nil }.map(\.key) == ["nevada"])
    }

    @Test func australiaExcludesJervisBayAshmoreAndNoRegionPlaces() throws {
        let c = try catalog(regionPlaces(.australia) + [Self.json("jb", codes: ["AU"], region: "Jervis Bay Territory"),
                                                        Self.json("ac", codes: ["AU"], region: "Ashmore and Cartier Islands"), Self.json("nr", codes: ["AU"]),
                                                        Self.json("kg", codes: ["AU"], region: "Kingston"), Self.json("nz", codes: ["NZ"], region: "Tasmania")])
        let extras = ["jb", "ac", "nr", "kg", "nz"].enumerated().map { A.visit($1, day: Double($0 + 1)) }
        #expect(try coll(.australia, extras, c).visited == 0)
        #expect(try coll(.australia, extras + regionVisits(.australia, count: 3, startDay: 10), c).visited == 3)
    }

    @Test func canadaCountsOnlyItsThirteenProvincesAndTerritories() throws {
        let c = try catalog(regionPlaces(.canada) + [Self.json("ak", codes: ["CA", "US"], region: "Alaska"), Self.json("old", codes: ["CA"], region: "Quebec", retired: true),
                                                     Self.json("typo", codes: ["CA"], region: "quebec")])
        #expect(try coll(.canada, [A.visit("ak", day: 1), A.visit("typo", day: 2)], c).visited == 0)
        #expect(try coll(.canada, regionVisits(.canada, count: 13), c).completion.earnedAt == A.date(13))
    }

    // MARK: What counts (countries)

    @Test func aCrossBorderPlaceCountsForEveryCountryItLists() throws {
        let c = try catalog([Self.json("border", codes: ["FR", "DE", "CH"]), Self.json("m", codes: ["FR", "JP", "EG"]), Self.json("far", codes: ["AR", "CL"])])
        #expect(try coll(.europe, [A.visit("border", day: 1)], c).items.filter { $0.earnedAt != nil }.map(\.key).sorted() == ["ch", "de", "fr"])
        #expect(try coll(.southAmerica, [A.visit("far", day: 2)], c).visited == 2)
        for (id, n) in [(CollectionID.europe, 1), (.asia, 1), (.africa, 1), (.northAmerica, 0)] { #expect(try coll(id, [A.visit("m", day: 1)], c).visited == n, "\(id)") }
        #expect(try item(try coll(.europe, [A.visit("border", day: 5)], c), "de").earnedAt == A.date(5), "every listed country is dated by the visit")
    }

    @Test func duplicatesRetiredUnknownAndNonUNCodesDoNotCount() throws {
        let c = try catalog([Self.json("fr1", codes: ["FR"]), Self.json("fr2", codes: ["FR"]), Self.json("old", codes: ["IT"], retired: true),
                             Self.json("vat", codes: ["VA"]), Self.json("tw", codes: ["TW"]), Self.json("xk", codes: ["XK"]), Self.json("ru", codes: ["RU"]),
                             Self.json("ps", codes: ["PS"]), Self.json("eh", codes: ["EH"]), Self.json("gl", codes: ["GL"])])
        let v = ["fr1", "fr2", "fr1", "old", "ghost", "vat", "xk", "ru", "tw", "ps", "eh", "gl"].enumerated().map { A.visit($1, day: Double($0 + 1)) }
        #expect(try coll(.europe, v, c).visited == 1, "only France counts: Vatican, Kosovo and Russia are not in the list")
        #expect(try coll(.asia, v, c).visited == 0, "Taiwan, Palestine and Russia are not in the Asia list")
        #expect(try coll(.africa, v, c).visited == 0, "Western Sahara is not a UN member")
        #expect(try coll(.northAmerica, v, c).visited == 0, "Greenland is not a UN member")
    }

    // MARK: Independence, aliases

    @Test func aliasesResolveAndHomeScopeFlagsAndInterestsDoNotMatter() throws {
        let hidden = ",\"feat\":false,\"ai_featured\":false,\"interests\":[\"castles\"]"
        let c = try catalog([Self.json("fr", codes: ["FR"]), Self.json("de", codes: ["DE"], extra: hidden)], aliases: "{\"wd:oldfr\":\"fr\"}")
        let v = [A.visit("wd:oldfr", day: 1), A.visit("fr", day: 2), A.visit("de", day: 3)]
        let reference = try coll(.europe, v, c, home: "FR")
        let fr = try item(reference, "fr")
        #expect(reference.visited == 2 && fr.earnedAt == A.date(1))
        for home in ["US", "GB", "JP", ""] { #expect(try coll(.europe, v, c, home: home) == reference, "home \(home)") }
    }

    // MARK: Remembered, newlyCompleted, journal, banner diff

    @Test func aRememberedCompletionKeepsTheCollectionCompletionEarned() throws {
        let c = try catalog(regionPlaces(.australia))
        let col = try coll(.australia, [], c, remembered: [RememberedCompletion(id: "collection.australia.all", date: A.date(40))])
        #expect(col.completion.earnedAt == A.date(40) && col.completion.isCompletion && col.visited == 0)
        #expect(col.earned.contains { $0.id == "collection.australia.all" })
    }

    @Test func newlyCompletedReportsCollectionCompletionsOnceAndNeverItemMedals() throws {
        let c = try catalog(regionPlaces(.canada) + regionPlaces(.australia))
        let v = regionVisits(.canada, count: 13) + regionVisits(.australia, count: 3)
        let fresh = Awards.newlyCompleted(visits: v, catalog: c, homeCountry: "US", remembered: [])
        #expect(fresh.contains(RememberedCompletion(id: "collection.canada.all", date: A.date(13))))
        #expect(!fresh.contains { $0.id == "collection.australia.all" || $0.id == "collection.canada.alberta" })
        #expect(!Awards.newlyCompleted(visits: v, catalog: c, homeCountry: "US", remembered: fresh).contains { $0.id == "collection.canada.all" })
    }

    @Test func theMilestoneDiffSeesNewItemAndCompletionMedals() throws {
        let c = try catalog(regionPlaces(.australia))
        let before = Awards.earnedMedalIDs(visits: regionVisits(.australia, count: 7), catalog: c, homeCountry: "US", remembered: [])
        let one = Awards.earnedMedalIDs(visits: regionVisits(.australia, count: 8), catalog: c, homeCountry: "US", remembered: [])
        #expect(one.subtracting(before).isSuperset(of: ["collection.australia.australian-capital-territory", "collection.australia.all"]))
        #expect(before.contains("collection.australia.queensland") && !before.contains("collection.australia.all"))
        // The ladder medals are still part of the diff set.
        #expect(before.contains("places.1") && before.contains("places.5"))
        let next = Awards.earnedMedalIDs(visits: regionVisits(.australia, count: 8) + [A.visit("r_victoria", day: 99)], catalog: c, homeCountry: "US", remembered: [])
        #expect(next == one, "a repeated visit changes nothing")
    }

    @Test func theJournalListsEveryEarnedCollectionMedalNewestFirst() throws {
        let c = try catalog(regionPlaces(.australia))
        let events = ActivityJournal.build(visits: regionVisits(.australia, count: 8), catalog: c, homeCountry: "US")
        let awardIDs = events.compactMap { e -> String? in if case .award(let id) = e.kind, id.hasPrefix("collection.australia.") { return id } else { return nil } }
        #expect(Set(awardIDs) == Set(Self.australia.map { "collection.australia.\(Self.slug($0))" } + ["collection.australia.all"]))
        #expect(events.map(\.date) == events.map(\.date).sorted(by: >))
        let lastDay = events.filter { $0.date == A.date(8) }.map(\.id)
        let awardsOfDay = lastDay.filter { $0.hasPrefix("award:") }
        #expect(awardsOfDay == awardsOfDay.sorted() && awardsOfDay.contains("award:collection.australia.all"), "awards of one day are ordered by id: \(lastDay)")
        #expect(lastDay.firstIndex(of: "award:collection.australia.all")! < lastDay.firstIndex { $0.hasPrefix("visited:") }!)
    }

    // MARK: Ladder series unchanged, never archived

    @Test func theLadderSeriesListAndCountsAreUnchanged() throws {
        let c = try catalog(regionPlaces(.us))
        let r = Awards.compute(visits: regionVisits(.us, count: 30), catalog: c, homeCountry: "US")
        #expect(r.map(\.series) == [.places, .checkIns, .countries, .continents, .firsts, .curiosity]
                + Array(repeating: AwardSeries.interest, count: Interest.awardInterests.count))
        #expect(!r.contains { $0.series == .collection })
        #expect(AwardSeries.allCases == [.places, .checkIns, .countries, .continents, .firsts, .curiosity, .interest, .collection, .supporter])
        #expect(try A.series(r, .places).earned.map(\.id) == ["places.1", "places.5", "places.10", "places.25"])
    }

    @Test func collectionMedalsAreNeverSplitOrArchived() throws {
        func medal(_ id: String, day: Double) -> Award { Award(id: id, series: .collection, earnedAt: A.date(day), progress: .init(current: 1, target: 1)) }
        let done = Award(id: "collection.us.all", series: .collection, earnedAt: A.date(9), progress: .init(current: 50, target: 50), isCompletion: true)
        let r = AwardSeriesResult(series: .collection, earned: [medal("collection.us.alabama", day: 1), medal("collection.us.texas", day: 2), done], next: nil)
        #expect(r.current == r.earned && r.archived.isEmpty, "earning the completion does not archive the items")
        #expect(Awards.archived(in: [r]).isEmpty)
        // And through the real compute path no collection id ever shows up in the archive.
        let c = try catalog(regionPlaces(.us))
        let all = Awards.compute(visits: regionVisits(.us, count: 50), catalog: c, homeCountry: "US")
        #expect(!Awards.archived(in: all).contains { $0.id.hasPrefix("collection.") })
        let col = try coll(.us, regionVisits(.us, count: 50), c)
        #expect(col.completion.earnedAt != nil && col.earned.count == 51, "items stay earned next to the completion")
    }

    // MARK: Real catalog

    @Test func everyCollectionItemHasARealNonRetiredPlaceSoEachCompletionIsReachable() throws {
        let c = try CatalogDataTests.load()
        let live = c.places.filter { !$0.retired }
        let withCountry = Set(live.flatMap(\.countryCodes))
        var problems: [String] = []
        for id in [CollectionID.europe, .asia, .africa, .northAmerica, .southAmerica, .oceania] {
            let missing = Self.countryCodes(id).filter { !withCountry.contains($0) }
            if !missing.isEmpty { problems.append("\(id): no place for \(missing)") }
        }
        for (id, code, names) in Self.regionSets {
            let missing = names.filter { n in !live.contains { $0.countryCodes.contains(code) && $0.region == n } }
            if !missing.isEmpty { problems.append("\(id): no \(code) place with region \(missing)") }
        }
        #expect(problems.isEmpty, "unreachable collections: \(problems)")
    }

    @Test func visitingOnePlacePerItemOnTheRealCatalogEarnsEveryCompletion() throws {
        let c = try CatalogDataTests.load()
        let live = c.places.filter { !$0.retired }
        var picks: [String] = [], seen = Set<String>()
        func add(_ p: Place) { if seen.insert(p.id).inserted { picks.append(p.id) } }
        for code in Self.un { if let p = live.first(where: { $0.countryCodes.contains(code) }) { add(p) } }
        for (_, code, names) in Self.regionSets { for n in names { if let p = live.first(where: { $0.countryCodes.contains(code) && $0.region == n }) { add(p) } } }
        let v = picks.enumerated().map { A.visit($1, day: Double($0 + 1)) }
        let all = Awards.collections(visits: v, catalog: c, homeCountry: "GB")
        for col in all { #expect(col.completion.earnedAt != nil && col.visited == col.total, "\(col.collection): \(col.visited)/\(col.total)") }
        #expect(all.map(\.total) == Self.totals.map(\.1))
    }
}

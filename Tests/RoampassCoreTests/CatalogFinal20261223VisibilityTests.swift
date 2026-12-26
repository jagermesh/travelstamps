import Testing
import Foundation
@testable import RoampassCore

// Visibility scenarios of the catalog package of 2026-12-23 (visibility.csv, stage "proposed" rows), checked on the real catalog in both
// shipped forms. The file's rules (implementation.md): no visits, all base groups allowed. Scenario `full_category` = the whole available
// list of the category (Catalog.categoryPlaces / the unfiltered group bucket); `featured_or_interest` = the base group only when the place
// is featured, enabled interests whatever the Featured flag. Setting `all` = every interest on, `no_interests` = every interest off.
// `home_*` lists the Home countries whose lists contain the place; `global_*` says whether Global does.
// Two code paths are compared with Place.groups / isShown, which is the implementation the CSV is checked against separately:
//   A: Catalog.categoryPlaces / Catalog.places (the public API)   B: CatalogLookup.bucket + select (the bucket rows)

struct VisibilityRow: Sendable {
    let id: String, name: String, stage: String, scenario: String
    let isFeatured: Bool, isCountryOnly: Bool, umbrella: Bool
    let groupsAll: [Category], groupsNo: [Category]
    let globalAll: Bool, globalNo: Bool
    let homeAll: [String], homeNo: [String]
    /// False for an archived (retired) card: every list is empty. The first package has no such card.
    var active: Bool = true
    /// The classification base group of the card as the file states it (second package only).
    var base: Category? = nil
    /// The file says `base: null`: the card has no base group (a city).
    var noBase = false

    static func parseCSV(_ text: String) -> [[String]] {
        var rows: [[String]] = [], row: [String] = [], field = "", quoted = false
        let chars = Array(text.replacingOccurrences(of: "\r\n", with: "\n"))
        var i = 0
        while i < chars.count {
            let ch = chars[i]
            if quoted {
                if ch == "\"" {
                    if i + 1 < chars.count, chars[i + 1] == "\"" { field.append("\""); i += 1 } else { quoted = false }
                } else { field.append(ch) }
            } else if ch == "\"" { quoted = true }
            else if ch == "," { row.append(field); field = "" }
            else if ch == "\n" { row.append(field); rows.append(row); row = []; field = "" }
            else { field.append(ch) }
            i += 1
        }
        if !field.isEmpty || !row.isEmpty { row.append(field); rows.append(row) }
        return rows
    }

    private static func list(_ s: String) -> [String] { s.split(separator: "|").map { $0.trimmingCharacters(in: .whitespaces) } }

    static func all() throws -> [VisibilityRow] {
        let table = parseCSV(CatalogFinal20261223Data.visibilityCSV)
        let header = try #require(table.first)
        #expect(header == ["id", "name", "stage", "scenario", "isFeatured", "isCountryOnly", "umbrella", "groups_all",
                           "groups_no_interests", "global_all", "global_no_interests", "home_all", "home_no_interests"])
        return try table.dropFirst().map { r in
            try #require(r.count == 13 ? r : nil, "bad row \(r)")
            func groups(_ s: String) throws -> [Category] {
                try list(s).map { try #require(Category(rawValue: $0), "unknown group \($0)") }
            }
            return VisibilityRow(id: r[0], name: r[1], stage: r[2], scenario: r[3], isFeatured: r[4] == "True",
                                 isCountryOnly: r[5] == "True", umbrella: r[6] == "True", groupsAll: try groups(r[7]),
                                 groupsNo: try groups(r[8]), globalAll: r[9] == "True", globalNo: r[10] == "True",
                                 homeAll: list(r[11]), homeNo: list(r[12]))
        }
    }

    static func proposed(_ id: String) throws -> [VisibilityRow] { try all().filter { $0.id == id && $0.stage == "proposed" } }
    static func before(_ id: String) throws -> [VisibilityRow] { try all().filter { $0.id == id && $0.stage == "before" } }

    /// The second package's visibility.csv (catalog-second-20261223), converted to the first package's shape: one `full_category` and
    /// one `featured_or_interest` row per stage. Its `full_*` columns are the full lists, its `selection_*` the Featured-or-interest
    /// ones; Global and Home of the card's country hold the same set; `after_if_accepted` is our "proposed".
    static let second: [VisibilityRow] = {
        func json<T: Decodable>(_ s: String, _ t: T.Type) -> T { try! JSONDecoder().decode(T.self, from: Data(s.utf8)) }
        func groups(_ s: String) -> [Category] { json(s, [String].self).map { Category(rawValue: $0)! } }
        let table = parseCSV(CatalogSecond20261223Data.visibilityCSV)
        precondition(table.first == ["id", "gate", "stage", "home", "active", "isFeatured", "base", "active_groups", "full_all",
                                     "full_no_interests", "selection_all", "selection_no_interests"], "second visibility.csv header changed")
        return table.dropFirst().flatMap { r -> [VisibilityRow] in
            let active = r[4] == "true"
            let base = json(r[6], String?.self).flatMap(Category.init(rawValue:))
            let stage = r[2] == "before" ? "before" : "proposed"
            func make(_ scenario: String, _ all: String, _ none: String) -> VisibilityRow {
                let a = groups(all), n = groups(none)
                return VisibilityRow(id: r[0], name: "", stage: stage, scenario: scenario, isFeatured: r[5] == "true",
                                     isCountryOnly: false, umbrella: false, groupsAll: a, groupsNo: n,
                                     globalAll: active && !a.isEmpty, globalNo: active && !n.isEmpty,
                                     homeAll: active && !a.isEmpty ? [r[3]] : [], homeNo: active && !n.isEmpty ? [r[3]] : [],
                                     active: active, base: base, noBase: r[6] == "null")
            }
            return [make("full_category", r[8], r[9]), make("featured_or_interest", r[10], r[11])]
        }
    }()

    func groups(all: Bool) -> [Category] { all ? groupsAll : groupsNo }
    func global(all: Bool) -> Bool { all ? globalAll : globalNo }
    func homes(all: Bool) -> [String] { all ? homeAll : homeNo }
}


/// The three checks of visibility.csv, shared by both packages. Each returns the list of problems (empty = as the file says).
enum VisibilityChecks {
    /// Place API (the implementation side): groups, isShown, isFeatured, isCountryOnly against the rows.
    static func placeLevel(_ id: String, _ source: FinalCatalogSource, rows: [VisibilityRow]) throws -> [String] {
        let p = try FinalCatalog.place(id, source)
        var problems: [String] = []
        for row in rows {
            if p.isFeatured != row.isFeatured { problems.append("\(row.scenario): ai_featured (AI view) \(p.isFeatured), file \(row.isFeatured)") }
            if p.isCountryOnly != row.isCountryOnly { problems.append("\(row.scenario): isCountryOnly \(p.isCountryOnly), file \(row.isCountryOnly)") }
            if p.umbrella != row.umbrella { problems.append("\(row.scenario): umbrella") }
            if let base = row.base, p.kindCategory != base { problems.append("\(row.scenario): base group \(p.kindCategory), file \(base)") }
            if !row.active {
                // An archived card: its classification is kept, the active catalog lists it nowhere (checked in `lists`).
                if !p.retired { problems.append("\(row.scenario): file says inactive, the card is not retired") }
                continue
            }
            if row.noBase, p.hasKindCategory { problems.append("\(row.scenario): the file says no base group, the card has \(p.kindCategory)") }
            for all in [true, false] {
                let enabled: Set<Category> = all ? Set(CategorySets.stored) : []
                // The scenario `featured_or_interest` is the featured-only surfaces: since 2026-12-23 one rule, featured AND a member of an
                // enabled category (the file's interest exemption for unrated places is gone), so an unrated place lists nowhere there.
                let expected = row.scenario == "full_category" || row.isFeatured ? row.groups(all: all) : []
                let got: [Category]
                if row.scenario == "full_category" {
                    // The whole category list: the base group (whatever Featured says) when the place has one, then the enabled interests.
                    got = (p.hasKindCategory ? [p.kindCategory!] : []) + p.interests.filter(enabled.contains).compactMap { Category(rawValue: $0.rawValue) }
                } else {
                    got = p.isFeatured ? p.categories(in: Enabled.of(enabled)) : []
                    let shown = p.isFeatured && p.isShown(in: Enabled.of(enabled))
                    if shown != !expected.isEmpty { problems.append("featured_or_interest \(all ? "all" : "no"): featured and shown \(shown), file groups \(expected)") }
                }
                if got != expected { problems.append("\(row.scenario) \(all ? "all" : "no_interests"): groups \(got), file \(expected)") }
            }
        }
        return problems
    }

    /// Global / Home lists through both code paths (Catalog API and CatalogLookup buckets), per group, interests all and none,
    /// also in a country the card is not in (and in its old countries).
    static func lists(_ id: String, _ source: FinalCatalogSource, rows: [VisibilityRow], beforeRows: [VisibilityRow],
                      oldCountries: [String]) throws -> [String] {
        let c = try FinalCatalog.catalog(source), lookup = try FinalCatalog.lookup(source)
        let p = try FinalCatalog.place(id, source)
        var homes = Set(p.countryCodes).union(oldCountries)
        for r in rows + beforeRows { homes.formUnion(r.homeAll + r.homeNo) }
        homes.insert(["JP", "DE"].first { !homes.contains($0) }!)   // another country: nothing of the card may show there
        var groups = Set(Category.kindDerived)
        groups.formUnion(p.interests.compactMap { Category(rawValue: $0.rawValue) })
        for r in rows + beforeRows { groups.formUnion(r.groupsAll + r.groupsNo) }
        var problems: [String] = []
        for row in rows {
            for all in [true, false] {
                let interests: Set<Category> = all ? Set(CategorySets.stored) : []
                let inGroups = row.scenario == "full_category" || row.isFeatured ? row.groups(all: all) : []
                let scopes: [(Scope, String, Bool)] =
                    [(Scope.global, "US", row.global(all: all))] + homes.sorted().map { (Scope.home, $0, row.homes(all: all).contains($0)) }
                for (scope, home, scopeFlag) in scopes {
                    for g in groups.sorted(by: { $0.rawValue < $1.rawValue }) {
                        let want = inGroups.contains(g) && scopeFlag
                        let label = "\(row.scenario) \(all ? "all" : "no_interests") \(scope) \(scope == .home ? home : "") \(g)"
                        let a: Bool, b: Bool
                        if row.scenario == "full_category" {
                            a = c.categoryPlaces(in: scope, homeCountry: home, group: g, enabled: Enabled.of(interests)).contains { $0.id == id }
                            b = lookup.select(lookup.bucket(scope: scope, home: home, group: g, featuredOnly: false, enabled: Enabled.of(interests)),
                                              needle: []).contains { $0.id == id }
                        } else {
                            a = c.places(in: scope, homeCountry: home, group: g, query: "", featuredOnly: true, enabled: Enabled.of(interests))
                                .contains { $0.id == id }
                            b = lookup.select(lookup.bucket(scope: scope, home: home, group: g, featuredOnly: true, enabled: Enabled.of(interests)),
                                              needle: []).contains { $0.id == id }
                        }
                        if a != want { problems.append("A \(label): present \(a), file says \(want)") }
                        if b != want { problems.append("B \(label): present \(b), file says \(want)") }
                    }
                    if row.scenario == "featured_or_interest" {
                        // The kind list with the shown predicate (Featured base group or an enabled interest).
                        let want = !inGroups.isEmpty && scopeFlag
                        let a = c.places(in: scope, homeCountry: home, kind: p.kind, query: "", featuredOnly: true, enabled: Enabled.of(interests))
                            .contains { $0.id == id }
                        let b = lookup.select(lookup.bucket(scope: scope, home: home, kind: p.kind, featuredOnly: true, enabled: Enabled.of(interests)),
                                              needle: []).contains { $0.id == id }
                        if a != want { problems.append("A kind \(p.kind) \(all ? "all" : "no") \(scope) \(home): present \(a), file says \(want)") }
                        if b != want { problems.append("B kind \(p.kind) \(all ? "all" : "no") \(scope) \(home): present \(b), file says \(want)") }
                    }
                }
            }
        }
        return problems
    }

    /// One hidden base group at a time: a hidden base group removes only the base-group part; interests still show the card.
    static func hiddenCategory(_ id: String, _ source: FinalCatalogSource, rows: [VisibilityRow]) throws -> [String] {
        let c = try FinalCatalog.catalog(source)
        let p = try FinalCatalog.place(id, source)
        var problems: [String] = []
        for row in rows {
            for all in [true, false] {
                let interests: Set<Category> = all ? Set(CategorySets.stored) : []
                let inGroups = row.scenario == "full_category" || row.isFeatured ? row.groups(all: all) : []
                let homes = row.homes(all: all)
                let scopes: [(Scope, String, Bool)] = [(Scope.global, "US", row.global(all: all))]
                    + (homes.first.map { [(Scope.home, $0, true)] } ?? [])
                for hidden in Category.kindDerived {
                    let shownGroups = inGroups.filter { $0 != hidden }
                    if row.scenario == "featured_or_interest", row.active {
                        let got = p.isFeatured ? p.categories(in: Enabled.of(interests, hidden: [hidden])) : []
                        if got != shownGroups { problems.append("Place.categories(in:) without \(hidden) \(all ? "all" : "no"): \(got), file minus that category \(shownGroups)") }
                        if (p.isFeatured && p.isShown(in: Enabled.of(interests, hidden: [hidden]))) != !shownGroups.isEmpty { problems.append("isShown without \(hidden) \(all ? "all" : "no")") }
                    }
                    for (scope, home, flag) in scopes {
                        let label = "\(row.scenario) \(all ? "all" : "no") \(scope) \(home) hidden \(hidden)"
                        if row.scenario == "full_category" {
                            // categoryPlaces answers [] for a hidden base group; every other group is unaffected.
                            for g in Category.kindDerived {
                                let want = inGroups.contains(g) && g != hidden && flag
                                let got = c.categoryPlaces(in: scope, homeCountry: home, group: g, enabled: Enabled.of(interests, hidden: [hidden]))
                                    .contains { $0.id == id }
                                if got != want { problems.append("categoryPlaces \(label) \(g): present \(got), want \(want)") }
                            }
                        } else {
                            for g in Set(inGroups).union(Category.kindDerived) {
                                let want = inGroups.contains(g) && g != hidden && flag
                                let got = c.places(in: scope, homeCountry: home, group: g, query: "", featuredOnly: true,
                                                   enabled: Enabled.of(interests, hidden: [hidden])).contains { $0.id == id }
                                if got != want { problems.append("places(group:) \(label) \(g): present \(got), want \(want)") }
                            }
                            let want = !shownGroups.isEmpty && flag
                            let got = c.places(in: scope, homeCountry: home, kind: p.kind, query: "", featuredOnly: true,
                                               enabled: Enabled.of(interests, hidden: [hidden])).contains { $0.id == id }
                            if got != want { problems.append("places(kind:) \(label): present \(got), want \(want)") }
                        }
                    }
                }
            }
        }
        return problems
    }
}

struct CatalogFinal20261223VisibilityTests {
    private static func proposed(_ id: String) throws -> [VisibilityRow] { try VisibilityRow.proposed(id) }

    /// Every row of the proposed stage, both scenarios.
    @Test(arguments: FinalExpect.ids, FinalCatalogSource.allCases)
    func placeGroupsAndIsShownMatchTheFile(_ id: String, _ source: FinalCatalogSource) throws {
        let problems = try VisibilityChecks.placeLevel(id, source, rows: Self.proposed(id))
        #expect(problems.isEmpty, "\(id) \(source): \(problems)")
    }

    /// Global / Home lists through both code paths, per group, with every interest on and off.
    @Test(arguments: FinalExpect.ids, FinalCatalogSource.allCases)
    func globalAndHomeListsMatchTheFileInBothCodePaths(_ id: String, _ source: FinalCatalogSource) throws {
        var old: [String] = []
        if case .array(let a)? = FinalExpect.card(id).current["countryCodes"] { for case .string(let s) in a { old.append(s) } }
        let problems = try VisibilityChecks.lists(id, source, rows: Self.proposed(id), beforeRows: VisibilityRow.before(id), oldCountries: old)
        #expect(problems.isEmpty, "\(id) \(source): \(problems.prefix(12)) (\(problems.count) in all)")
    }

    /// One hidden base group at a time: a hidden base group removes only the base-group part; interests still show the place.
    @Test(arguments: FinalExpect.ids, FinalCatalogSource.allCases)
    func aHiddenBaseGroupRemovesOnlyTheBaseGroupPart(_ id: String, _ source: FinalCatalogSource) throws {
        let problems = try VisibilityChecks.hiddenCategory(id, source, rows: Self.proposed(id))
        #expect(problems.isEmpty, "\(id) \(source): \(problems.prefix(12)) (\(problems.count) in all)")
    }

    // MARK: Named scenarios from the task text

    @Test(arguments: FinalCatalogSource.allCases) func kazbekIsInGlobalAndHomeGeorgiaAndNotInHomeRussia(_ source: FinalCatalogSource) throws {
        let c = try FinalCatalog.catalog(source)
        let id = "wd:Q207680"
        let all = Set(CategorySets.stored)
        for interests in [all, Set<Category>()] {
            #expect(c.places(in: .global, homeCountry: "US", group: .landmarks, query: "", featuredOnly: true, enabled: Enabled.of(interests)).contains { $0.id == id }, "Global landmarks")
            #expect(c.places(in: .home, homeCountry: "GE", group: .landmarks, query: "", featuredOnly: true, enabled: Enabled.of(interests)).contains { $0.id == id }, "Home GE landmarks")
            #expect(!c.places(in: .home, homeCountry: "RU", group: .landmarks, query: "", featuredOnly: true, enabled: Enabled.of(interests)).contains { $0.id == id }, "Home RU landmarks")
            #expect(c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks, enabled: Enabled.of(interests)).contains { $0.id == id })
            #expect(c.categoryPlaces(in: .home, homeCountry: "GE", group: .landmarks, enabled: Enabled.of(interests)).contains { $0.id == id })
            #expect(!c.categoryPlaces(in: .home, homeCountry: "RU", group: .landmarks, enabled: Enabled.of(interests)).contains { $0.id == id })
        }
        #expect(c.categoryPlaces(in: .global, homeCountry: "US", group: .mountains, enabled: Enabled.of([.mountains])).contains { $0.id == id })
        #expect(c.categoryPlaces(in: .home, homeCountry: "GE", group: .mountains, enabled: Enabled.of([.mountains])).contains { $0.id == id })
        #expect(!c.categoryPlaces(in: .home, homeCountry: "RU", group: .mountains, enabled: Enabled.of([.mountains])).contains { $0.id == id })
        // A search by name in Home GE finds it, in Home RU does not.
        #expect(c.places(in: .home, homeCountry: "GE", kind: nil, query: "Kazbek", enabled: Enabled.of()).contains { $0.id == id })
        #expect(!c.places(in: .home, homeCountry: "RU", kind: nil, query: "Kazbek", enabled: Enabled.of()).contains { $0.id == id })
    }

    @Test(arguments: FinalCatalogSource.allCases) func islandsAreInTheFullLandmarksListWithInterestsOff(_ source: FinalCatalogSource) throws {
        let c = try FinalCatalog.catalog(source)
        for (id, home) in [("wd:Q527809", "GR"), ("wd:Q658437", "TR")] {
            #expect(c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks, enabled: Enabled.of([])).contains { $0.id == id }, "\(id) Global")
            #expect(c.categoryPlaces(in: .home, homeCountry: home, group: .landmarks, enabled: Enabled.of([])).contains { $0.id == id }, "\(id) Home \(home)")
            // Not featured: no featured landmark list and no Cities (regionalCities) entry any more.
            #expect(!c.places(in: .global, homeCountry: "US", group: .landmarks, query: "", featuredOnly: true, enabled: Enabled.of([])).contains { $0.id == id })
            #expect(!c.categoryPlaces(in: .global, homeCountry: "US", group: .regionalCities, enabled: Enabled.of([.regionalCities])).contains { $0.id == id })
            #expect(!c.categoryPlaces(in: .home, homeCountry: home, group: .regionalCities, enabled: Enabled.of([.regionalCities])).contains { $0.id == id })
        }
    }

    @Test(arguments: FinalCatalogSource.allCases) func ussCairoStaysInFullLandmarksAndGainsMuseumsAccess(_ source: FinalCatalogSource) throws {
        let c = try FinalCatalog.catalog(source)
        let id = "wd:Q3545006"
        #expect(c.categoryPlaces(in: .global, homeCountry: "US", group: .landmarks, enabled: Enabled.of([])).contains { $0.id == id })
        #expect(c.categoryPlaces(in: .home, homeCountry: "US", group: .landmarks, enabled: Enabled.of([])).contains { $0.id == id })
        #expect(!c.places(in: .global, homeCountry: "US", group: .landmarks, query: "", featuredOnly: true, enabled: Enabled.of([])).contains { $0.id == id })
        #expect(c.places(in: .global, homeCountry: "US", group: .museums, query: "", featuredOnly: false, enabled: Enabled.of([.museums])).contains { $0.id == id })
        #expect(c.categoryPlaces(in: .global, homeCountry: "US", group: .museums, enabled: Enabled.of([.museums])).contains { $0.id == id })
        // Featured-only needs the featured flag as well as the enabled category, so a not featured place stays out of it.
        #expect(!c.places(in: .global, homeCountry: "US", group: .museums, query: "", featuredOnly: true, enabled: Enabled.of([.museums])).contains { $0.id == id })
        #expect(!c.places(in: .home, homeCountry: "US", kind: .landmark, query: "", featuredOnly: true, enabled: Enabled.of([.museums])).contains { $0.id == id })
        #expect(!c.places(in: .home, homeCountry: "US", kind: .landmark, query: "", featuredOnly: true, enabled: Enabled.of([])).contains { $0.id == id })
    }

    @Test(arguments: FinalCatalogSource.allCases) func grytvikenIsInFullHistoricSitesOfBothCountriesAndNotInFeatured(_ source: FinalCatalogSource) throws {
        let c = try FinalCatalog.catalog(source)
        let id = "wd:Q185672"
        for interests in [Set(CategorySets.stored), Set<Category>()] {
            #expect(c.categoryPlaces(in: .global, homeCountry: "US", group: .historicSites, enabled: Enabled.of(interests)).contains { $0.id == id })
            for home in ["AR", "GB"] {
                #expect(c.categoryPlaces(in: .home, homeCountry: home, group: .historicSites, enabled: Enabled.of(interests)).contains { $0.id == id }, "Home \(home)")
            }
            #expect(!c.places(in: .global, homeCountry: "US", group: .historicSites, query: "", featuredOnly: true, enabled: Enabled.of(interests)).contains { $0.id == id })
            #expect(!c.categoryPlaces(in: .global, homeCountry: "US", group: .regionalCities, enabled: Enabled.of([.regionalCities])).contains { $0.id == id })
        }
    }

    @Test(arguments: FinalExpect.usHistoric.map(\.id), FinalCatalogSource.allCases)
    func theFiveUSPlacesAndTuleLakeAreInFullHistoricSitesAndNoLongerInNatureReserves(_ id: String, _ source: FinalCatalogSource) throws {
        let c = try FinalCatalog.catalog(source)
        for interests in [Set(CategorySets.stored), Set<Category>()] {
            for (scope, home) in [(Scope.global, "US"), (.home, "US")] {
                #expect(c.categoryPlaces(in: scope, homeCountry: home, group: .historicSites, enabled: Enabled.of(interests)).contains { $0.id == id }, "\(scope) historicSites")
                #expect(!c.categoryPlaces(in: scope, homeCountry: home, group: .natureReserves, enabled: Enabled.of(interests)).contains { $0.id == id }, "\(scope) natureReserves")
                #expect(!c.categoryPlaces(in: scope, homeCountry: home, group: .landmarks, enabled: Enabled.of(interests)).contains { $0.id == id }, "\(scope) landmarks")
            }
        }
    }

    /// Every one of the 19 cards is found by its own name in its Home (when the file lists the Home), through the search path.
    @Test(arguments: FinalExpect.ids, FinalCatalogSource.allCases)
    func theNineteenCardsAreFoundByName(_ id: String, _ source: FinalCatalogSource) throws {
        let c = try FinalCatalog.catalog(source)
        let p = try FinalCatalog.place(id, source)
        // The countries the package gives the card (Kazbek: GE, no longer RU).
        guard case .array(let wanted)? = FinalExpect.card(id).proposed["countryCodes"] else { Issue.record("no countryCodes"); return }
        for case .string(let home) in wanted {
            let hits = c.places(in: .home, homeCountry: home, kind: p.kind, query: p.name, enabled: Enabled.of(Set(CategorySets.stored)))
            #expect(hits.contains { $0.id == id }, "\(p.name) not found in Home \(home) (countries now \(p.countryCodes))")
        }
    }
}

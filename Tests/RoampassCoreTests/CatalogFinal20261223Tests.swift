import Testing
import Foundation
@testable import RoampassCore

// Owner task 2026-12-23 (catalog package catalog-final-20261223): 18 cards get their final classification exactly as deltas.json
// says, Rockefeller Museum wd:Q1430185 stays unchanged, nothing else moves, ids / visits / settings are kept, RPS is not recomputed.
// NOTE: `isFeatured` here is read through `Catalog.aiFeaturedView` (RpsFeaturedSupport.swift): these assertions pin the AI opinion flag `ai_featured`, which the package must not change; they say nothing about what the user sees (that is `rps_featured`, see Rps*Tests).
// Data-bound: red until catalog.json AND roampass.sqlite carry the new cards. Both shipped forms are tested and must agree.

struct CatalogFinal20261223FixtureTests {
    @Test func theEmbeddedPackageHasNineteenCardsEighteenChangesAndOneKeep() {
        #expect(FinalExpect.cards.count == 19)
        #expect(Set(FinalExpect.ids).count == 19)
        #expect(FinalExpect.changedIDs.count == 18)
        #expect(FinalExpect.cards.filter { $0.action == "keep" }.map(\.id) == [FinalExpect.rockefeller])
        #expect(FinalExpect.card(FinalExpect.rockefeller).delta.isEmpty)
        #expect(FinalExpect.changedIDs.allSatisfy { !FinalExpect.card($0).delta.isEmpty })
        #expect(FinalExpect.usFive.allSatisfy { FinalExpect.idSet.contains($0.id) })
    }

    @Test func theVisibilityFileCoversTheSameNineteenCards() throws {
        let rows = try VisibilityRow.all()
        #expect(rows.count == 76)
        #expect(Set(rows.map(\.id)) == FinalExpect.idSet)
        #expect(rows.allSatisfy { !$0.umbrella })
    }
}

struct CatalogFinal20261223FieldTests {
    @Test(arguments: FinalCatalogSource.allCases) func allNineteenIDsExistOnceAndAreNotRetired(_ source: FinalCatalogSource) throws {
        let c = try FinalCatalog.catalog(source)
        for id in FinalExpect.ids {
            #expect(c.places.filter { $0.id == id }.count == 1, "\(id) must be in the \(source) catalog exactly once")
            let p = try FinalCatalog.place(id, source)
            #expect(!p.retired, "\(id)")
        }
    }

    /// Every field named in deltas.json equals `proposed`; `proposed_present: false` means the field is absent (no interest, etc.).
    @Test(arguments: FinalExpect.changedIDs, FinalCatalogSource.allCases)
    func everyDeltaFieldEqualsItsProposedValue(_ id: String, _ source: FinalCatalogSource) throws {
        let p = try FinalCatalog.place(id, source)
        let card = FinalExpect.card(id)
        for (field, d) in card.delta.sorted(by: { $0.key < $1.key }) {
            let expected: JSONValue? = d.present ? d.value : nil
            let got = FinalExpect.value(of: field, in: p)
            #expect(FinalExpect.same(got, expected), "\(id) \(source) \(field): expected \(FinalExpect.describe(expected)), got \(FinalExpect.describe(got))")
        }
    }

    /// The whole card (every field the package states) equals the proposed state: nothing outside deltas.json moved either.
    @Test(arguments: FinalExpect.ids, FinalCatalogSource.allCases)
    func theWholeCardEqualsTheProposedState(_ id: String, _ source: FinalCatalogSource) throws {
        let p = try FinalCatalog.place(id, source)
        let card = FinalExpect.card(id)
        for f in FinalExpect.compared {
            let got = FinalExpect.value(of: f, in: p)
            let want = FinalExpect.value(of: f, in: card.proposed)
            #expect(FinalExpect.same(got, want), "\(id) \(source) \(f): expected \(FinalExpect.describe(want)), got \(FinalExpect.describe(got))")
        }
        #expect(p.interests.first == p.interests.min { Category.allCases.firstIndex(of: $0)! < Category.allCases.firstIndex(of: $1)! }, "interests are in canonical order")
    }

    /// Fields the package does not change keep their old (impact `current`) value.
    @Test(arguments: FinalExpect.changedIDs, FinalCatalogSource.allCases)
    func fieldsOutsideTheDeltaKeepTheirOldValue(_ id: String, _ source: FinalCatalogSource) throws {
        let p = try FinalCatalog.place(id, source)
        let card = FinalExpect.card(id)
        for f in FinalExpect.compared where card.delta[f] == nil {
            let got = FinalExpect.value(of: f, in: p)
            let old = FinalExpect.value(of: f, in: card.current)
            #expect(FinalExpect.same(got, old), "\(id) \(source) \(f) is not in deltas.json but changed: was \(FinalExpect.describe(old)), now \(FinalExpect.describe(got))")
        }
    }

    @Test(arguments: FinalCatalogSource.allCases) func rockefellerMuseumIsUnchangedWithBothCountriesAndAllFields(_ source: FinalCatalogSource) throws {
        let p = try FinalCatalog.place(FinalExpect.rockefeller, source)
        #expect(p.name == "Rockefeller Museum")
        #expect(p.countryCodes == ["IL", "PS"])
        #expect(p.kind == .landmark && p.subtype == "museum" && p.biome == .city)
        #expect(p.interests == [.museums])
        #expect(p.region == "West Bank" && p.regions == ["West Bank", "Jerusalem District"])
        #expect(p.regionCountries == ["Jerusalem District": "IL"])
        #expect(p.city == "Jerusalem")
        #expect(p.isFeatured)
        #expect(p.kindCategory == .landmarks && p.hasKindCategory)
        #expect(p.categories(in: Enabled.of(Set(CategorySets.stored), hidden: [])) == [.landmarks, .museums])
        #expect(!p.isCountryOnly)
        // And it equals the package's `current` in every compared field.
        let card = FinalExpect.card(FinalExpect.rockefeller)
        for f in FinalExpect.compared {
            #expect(FinalExpect.same(FinalExpect.value(of: f, in: p), FinalExpect.value(of: f, in: card.current)), "\(f)")
        }
    }

    // MARK: Named cases from the task text (literal expectations, independent of the embedded package)

    @Test(arguments: FinalCatalogSource.allCases) func grytvikenIsAHistoricTownWithoutRegionalCitiesKeepingArAndGb(_ source: FinalCatalogSource) throws {
        let p = try FinalCatalog.place("wd:Q185672", source)
        #expect(p.kind == .landmark && p.subtype == "historic_town")
        #expect(!p.interests.contains(.regionalCities) && p.interests.isEmpty)
        #expect(p.countryCodes == ["AR", "GB"])
        #expect(p.kindCategory == .historicSites && p.hasKindCategory)
        #expect(!p.isFeatured, "ai_featured is not changed (AI view: the package never touched the opinion flag)")
    }

    @Test(arguments: FinalCatalogSource.allCases) func mountKazbekIsGeorgianOnlyWithItsRegion(_ source: FinalCatalogSource) throws {
        let p = try FinalCatalog.place("wd:Q207680", source)
        #expect(p.countryCodes == ["GE"])
        #expect(p.region == "Mtskheta-Mtianeti" && p.regions == ["Mtskheta-Mtianeti"])
        #expect(p.kind == .landmark && p.subtype == "mountain" && p.biome == .mountain && p.interests == [.mountains])
        #expect(!p.isCountryOnly, "no longer a Russian (country-only) place")
        #expect(p.isFeatured)
    }

    @Test(arguments: FinalCatalogSource.allCases) func islandsAreLandmarksWithoutRegionalCitiesAndNotAIFeatured(_ source: FinalCatalogSource) throws {
        for (id, code) in [("wd:Q527809", "GR"), ("wd:Q658437", "TR")] {   // Kalymnos, Imbros
            let p = try FinalCatalog.place(id, source)
            #expect(p.kind == .landmark && p.subtype == "landmark", "\(id): \(p.subtype)")
            #expect(p.interests.isEmpty, "\(id) lost regionalCities: \(p.interests)")
            #expect(!p.isFeatured, "\(id) is not ai_featured")
            #expect(p.countryCodes == [code])
            #expect(p.kindCategory == .landmarks)
        }
        let ios = try FinalCatalog.place("wd:Q216993", source)
        #expect(ios.subtype == "landmark" && ios.interests.isEmpty && ios.isFeatured && ios.kindCategory == .landmarks)
    }

    @Test(arguments: FinalCatalogSource.allCases) func ussCairoIsAMuseumLandmarkWithTheMuseumsInterest(_ source: FinalCatalogSource) throws {
        let p = try FinalCatalog.place("wd:Q3545006", source)
        #expect(p.kind == .landmark && p.subtype == "museum" && p.biome == .historic)
        #expect(p.interests == [.museums])
        #expect(!p.isFeatured)
        #expect(p.kindCategory == .landmarks)
        #expect(p.categories(in: []).isEmpty)
        #expect(p.categories(in: [.museums]) == [.museums])
        #expect(p.categories == [.landmarks, .museums])
    }

    // MARK: The five US places

    /// landmark, the given subtype, exactly the base group historicSites, no accidental interest, art biome kept.
    @Test(arguments: FinalExpect.usHistoric.map { [$0.id, $0.subtype] }, FinalCatalogSource.allCases)
    func theFiveUSPlacesAndTuleLakeAreHistoricLandmarks(_ row: [String], _ source: FinalCatalogSource) throws {
        let p = try FinalCatalog.place(row[0], source)
        #expect(p.kind == .landmark && p.subtype == row[1], "\(row[0]): \(p.kind) / \(p.subtype)")
        #expect(p.countryCodes == ["US"], "the old biome is kept for the five; Tule Lake gets historic (second package tests)")
        #expect(p.interests.isEmpty, "\(row[0]) must not get interests: \(p.interests)")
        #expect(p.kindCategory == .historicSites && p.hasKindCategory)
        let groups = p.categories(in: Set(CategorySets.stored).union(Category.kindDerived))
        #expect(groups == [.historicSites], "\(row[0]) groups \(groups) (the featured flag plays no part)")
        #expect(!groups.contains(.natureReserves))
        #expect(Category.kindDerived.filter(groups.contains).count <= 1)
    }

    /// A national_monument outside the five ids keeps its old classification (kind protected, nature reserves).
    @Test(arguments: FinalCatalogSource.allCases) func otherNationalMonumentsKeepTheirClassification(_ source: FinalCatalogSource) throws {
        let c = try FinalCatalog.catalog(source)
        let rest = c.places.filter { $0.subtype == "national_monument" }
        let five = Set(FinalExpect.usHistoric.map(\.id))
        #expect(rest.count == 124, "130 national_monument cards before, minus the five and Tule Lake wd:Q5944942: \(rest.count)")
        #expect(rest.allSatisfy { $0.kind == .protected && $0.kindCategory == .natureReserves }, "a national_monument moved")
        #expect(rest.allSatisfy { !five.contains($0.id) })
    }

    /// The new subtypes exist only on the five ids of the first package and Tule Lake (second package).
    @Test(arguments: FinalCatalogSource.allCases) func theNewSubtypesAreOnlyOnTheFiveIDsAndTuleLake(_ source: FinalCatalogSource) throws {
        let c = try FinalCatalog.catalog(source)
        let found = c.places.filter { $0.subtype == "historical_park" || $0.subtype == "historical_monument" }
        #expect(Set(found.map(\.id)) == Set(FinalExpect.usHistoric.map(\.id)), "\(found.map(\.id))")
        #expect(found.count == 6)
    }
}

struct CatalogFinal20261223NothingElseMovedTests {
    // Counts and fingerprints of the catalog before the change (git HEAD, catalog.json sha256 98b29da6...ea57c).
    static let placeCount = 22_961
    /// The `ai_featured` count (the AI opinion flag, not the app's featured status, which is `rps_featured`).
    static let aiFeaturedCount = 9_303
    static let aliasCount = 59
    static let countryCount = 216
    /// Classification fields of the 22,604 pre-existing places outside the 30 ids of both packages (see `FinalFingerprint.classification`);
    /// the 327 US ski resorts added later and the 11 older US places that only gained the `skiResorts` tag are excluded (`NewUSSkiPlaces`), so this digest is the value from before they existed.
    /// Third package (2026-12-25): its two changed cards (`ThirdPackage.catalogChanged`) are excluded too; the value was captured from
    /// the data before that change, over the same remaining places.
    /// Fourth package (2026-12-25): its six region cards and the 78 new ski resorts are excluded the same way, value captured before.
    static let classificationOutsideNineteen = "e93c29f5766a1a45"
    /// History: the pre-ski value over the 22,604 places outside the 30 ids was "d3fad21e906a9cb5". The 11 older US places that gained the
    /// `skiResorts` tag changed their line, so they are left out now (22,593 places: Boyce Park wd:Q4952256 is back in, it is untouched; the
    /// earlier value "d8374e90a516227a" over 22,592 places also left Boyce out). This value is the baseline catalog (22,634 places, before the
    /// US ski work) digested without the 30 ids and those 11: the digest of the baseline and of the current data are equal (2026-12-24),
    /// and a Python comparison of the two catalog.json files found exactly 11 changed places, each with only `interests` added.
    /// The featured id set (all places; neither the package nor the 327 new ski resorts, which are not ai_featured, change a flag).
    static let aiFeaturedSet = "2f17293b4edb9b97"
    /// Popularity and the model opinions of all 22,634 pre-existing places (the package changes no rating-like field); the 327 new ski
    /// resorts are excluded and pinned separately in `NewUSSkiPlacesTests`.
    static let opinionsAll = "ca19c1953f6ebaf9"

    @Test(arguments: FinalCatalogSource.allCases) func countsAndIDsAreUnchanged(_ source: FinalCatalogSource) throws {
        let c = try FinalCatalog.catalog(source)
        #expect(c.places.count == Self.placeCount)
        #expect(Set(c.places.map(\.id)).count == Self.placeCount, "ids are unique")
        #expect(c.countries.count == Self.countryCount)
        #expect(c.aliases.count == Self.aliasCount)
        #expect(c.places.filter(\.isFeatured).count == Self.aiFeaturedCount, "the ai_featured count moved (AI view)")
        #expect(c.places.allSatisfy { $0.id.hasPrefix("wd:Q") || $0.id.hasPrefix("tsp:") })
        let profiles = Set(c.countries.map(\.countryCode))
        #expect(Set(c.places.flatMap(\.countryCodes)).isSubset(of: profiles), "every country code is valid")
    }

    @Test func idsOfJSONAndSQLiteAreTheSameInTheSameOrder() throws {
        #expect(try FinalCatalog.catalog(.json).places.map(\.id) == FinalCatalog.catalog(.sqlite).places.map(\.id))
    }

    /// Everything outside the 30 ids (19 + 11 of both packages) is byte-for-byte the old classification.
    @Test(arguments: FinalCatalogSource.allCases) func classificationOfAllOtherPlacesIsUnchanged(_ source: FinalCatalogSource) throws {
        let places = try FinalCatalog.catalog(source).places
        let newSki = NewUSSkiPlaces.ids(places)
        #expect(newSki.count == NewUSSkiPlaces.count)
        let got = FinalFingerprint.classification(places, excluding: AllPackageIDs.set.union(newSki).union(NewUSSkiPlaces.retaggedOlder).union(ThirdPackage.catalogChanged)
            .union(FourthPackage.catalogChanged).union(SkiAddition.idSet))
        #expect(got == Self.classificationOutsideNineteen, "digest \(got) of \(places.count - 30 - newSki.count - NewUSSkiPlaces.retaggedOlder.count - ThirdPackage.catalogChanged.count - FourthPackage.catalogChanged.count - SkiAddition.ids.count) places")
    }

    @Test(arguments: FinalCatalogSource.allCases) func theAIFeaturedSetIsUnchanged(_ source: FinalCatalogSource) throws {
        let got = FinalFingerprint.featuredSet(try FinalCatalog.catalog(source).places)
        #expect(got == Self.aiFeaturedSet, "digest \(got)")
    }

    /// The 19 cards keep their featured flags (the package changes none), also id by id.
    @Test(arguments: FinalExpect.ids, FinalCatalogSource.allCases)
    func theFeaturedFlagOfTheNineteenIsAsBefore(_ id: String, _ source: FinalCatalogSource) throws {
        let p = try FinalCatalog.place(id, source)
        let card = FinalExpect.card(id)
        #expect(FinalExpect.same(FinalExpect.value(of: "ai_featured", in: p), FinalExpect.value(of: "ai_featured", in: card.current)))
    }

    /// Popularity and model opinions are not touched (RPS is not recomputed, the old ratings are not either).
    @Test(arguments: FinalCatalogSource.allCases) func popularityAndOpinionsAreUnchanged(_ source: FinalCatalogSource) throws {
        let places = try FinalCatalog.catalog(source).places
        let got = FinalFingerprint.opinions(places, excluding: NewUSSkiPlaces.ids(places))
        #expect(got == Self.opinionsAll, "digest \(got)")
    }

    @Test func jsonAndSQLiteAgreeOnEveryClassificationField() throws {
        let j = try FinalCatalog.catalog(.json).places, s = try FinalCatalog.catalog(.sqlite).places
        #expect(FinalFingerprint.classification(j, excluding: []) == FinalFingerprint.classification(s, excluding: []))
        #expect(FinalFingerprint.opinions(j) == FinalFingerprint.opinions(s))
        for (a, b) in zip(j, s) where AllPackageIDs.set.contains(a.id) {
            #expect(a.id == b.id)
            for f in FinalExpect.compared {
                #expect(FinalExpect.same(FinalExpect.value(of: f, in: a), FinalExpect.value(of: f, in: b)), "\(a.id) \(f)")
            }
        }
    }

    // MARK: Ratings are not recomputed (the stored RPS rows of the SQLite file)

    /// RPS rows of every place outside the 30 ids are as before. NOTE: this digest was CAPTURED from the rebuilt database (it pins the
    /// current rows, it is not derived from an independent source); the independent check against the preview JSON is
    /// `ratingsOutsideBothPackagesEqualThePreviewJSONRowForRow` below.
    /// Third package: San Basilio de Palenque is excluded (it loses its two unesco rows; `CatalogThird20261225Tests` pins the rest).
    static let rpsOutsideNineteen = "8270e0fb94d23399"

    @Test func storedRPSRatingsOutsideBothPackagesAreUnchanged() throws {
        let places = try FinalCatalog.catalog(.sqlite).places
        let got = FinalFingerprint.rps(places, excluding: AllPackageIDs.set.union(NewUSSkiPlaces.ids(places)).union([ThirdPackage.palenque]))
        #expect(got == Self.rpsOutsideNineteen, "digest \(got)")
    }

    /// Independent of the digest: every place OUTSIDE the 30 ids holds exactly the preview rows (nulls dropped, no path filtered), and a place
    /// the preview does not know holds none. A rebuild that recomputed or lost any other rating fails here.
    @Test func ratingsOutsideBothPackagesEqualThePreviewJSONRowForRow() throws {
        let preview = try PreviewRPS.load()
        let c = try FinalCatalog.catalog(.sqlite)
        var wrong: [String] = [], checked = 0
        for p in c.places where !AllPackageIDs.set.contains(p.id) && p.id != ThirdPackage.palenque {   // checked in the third package
            checked += 1
            let want = preview[p.id].map(PreviewRPS.rows) ?? [:]
            if PreviewRPS.rows(p.rps) != want { wrong.append(p.id) }
        }
        #expect(checked > 20_000, "checked \(checked)")
        #expect(wrong.isEmpty, "\(wrong.count) places differ from the preview, first: \(wrong.sorted().prefix(5))")
    }

    /// The stored rows of the 30 cards are the preview rows (nulls dropped) minus exactly the rows whose country or group is no longer
    /// valid for the card of the NEW catalog (derived here from countryCodes, Place.group / hasBaseGroup and interests, independent of the
    /// importer), and minus everything of the retired Stone Bridge. No row is added or changed: scores are the preview's.
    @Test func storedRPSRatingsOfTheThirtyCardsArePreviewMinusTheInvalidPaths() throws {
        let preview = try PreviewRPS.load()
        let c = try FinalCatalog.catalog(.sqlite)
        var problems: [String] = []
        for id in AllPackageIDs.set.sorted() {
            let p = try FinalCatalog.place(id, .sqlite)
            let want = PreviewRPS.expected(preview[id], for: p)
            let got = PreviewRPS.rows(p.rps)
            if got != want {
                problems.append("\(id): missing \(Set(want.keys).subtracting(got.keys).sorted()), extra \(Set(got.keys).subtracting(want.keys).sorted()), changed \(got.filter { want[$0.key] != nil && want[$0.key] != $0.value }.keys.sorted())")
            }
        }
        #expect(problems.isEmpty, "\(problems)")
        #expect(c.place(id: SecondExpect.stoneBridge)?.rps == nil, "the retired Stone Bridge has no ratings")
    }

    /// The dropped rows are exactly the 40 the developer listed (preview rows of the 30 cards that the database no longer holds).
    @Test func theDroppedRatingRowsAreExactlyTheFortyListed() throws {
        let preview = try PreviewRPS.load()
        var dropped = Set<String>()
        for id in AllPackageIDs.set {
            let p = try FinalCatalog.place(id, .sqlite)
            let got = PreviewRPS.rows(p.rps)
            for path in PreviewRPS.rows(try #require(preview[id], "\(id) is not in the preview")).keys where got[path] == nil { dropped.insert("\(id) \(path)") }
        }
        #expect(PreviewRPS.droppedRows.count == 40)
        #expect(dropped == PreviewRPS.droppedRows, "unexpected \(dropped.subtracting(PreviewRPS.droppedRows).sorted()), not dropped \(PreviewRPS.droppedRows.subtracting(dropped).sorted())")
    }

    // MARK: Old visits, aliases, ids

    @Test(arguments: FinalExpect.ids, FinalCatalogSource.allCases)
    func anOldVisitToTheIDStillResolvesAndNoAliasIsCreated(_ id: String, _ source: FinalCatalogSource) throws {
        let c = try FinalCatalog.catalog(source)
        let visit = GroupFixture.visit(id)
        let p = try #require(c.place(id: visit.placeID), "a visit to \(id) no longer resolves")
        #expect(p.id == id)
        #expect(c.canonicalID(id) == id)
        #expect(c.aliases[id] == nil, "\(id) must not become an alias")
        #expect(c.aliases.count == Self.aliasCount)
    }

    @Test(arguments: FinalCatalogSource.allCases) func noAliasStartsOrEndsAtTheNineteenIDs(_ source: FinalCatalogSource) throws {
        let c = try FinalCatalog.catalog(source)
        // None of the 59 aliases of the old catalog involves one of the 19 ids; a changed card keeps its id instead of being replaced.
        let touching = c.aliases.filter { FinalExpect.idSet.contains($0.key) || FinalExpect.idSet.contains($0.value) }
        #expect(touching.isEmpty, "aliases touching the 19 ids: \(touching)")
    }
}

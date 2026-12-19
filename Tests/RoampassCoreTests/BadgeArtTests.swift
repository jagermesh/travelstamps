import Foundation
import Testing
@testable import RoampassCore

/// Face, plaque and rim selection for the illustrated badge styles (Art/badges/README.md), as pure Core logic.
///
/// Locked collection faces: `BadgeArt.faceKey(for:locked:)` and `BadgeArt.face(for:style:registry:locked:)` take a `locked: Bool = false` (the default keeps
/// every earlier call site); `locked` means an unvisited collection item. Only a non-completion `.collection` award changes: `collectionBaseLocked`.
/// A style whose inventory lacks `collectionBaseLocked` falls back to `collectionBase`, then to classic (nil).
/// Core API these tests assume (internal, Roampass/Core):
/// - `extension Award { var level: Int; var interestParts: (interest: Interest, count: Int?)? }` MOVED from Roampass/UI/AwardsView.swift into Core
///   (same behaviour; the UI keeps using them). The UI's private `suffix` may stay private.
/// - `enum BadgeRim: Equatable, Sendable { case single, double, strongDouble, accentedDouble, goldSeal }` (the styles.json rim names).
/// - `enum BadgeArt` with
///   `static func faceKey(for award: Award) -> String`  (the key the README table gives; never nil, `completion` first),
///   `static func face(for award: Award, style: BadgeStyle, registry: BadgeStyleRegistry) -> String?`  (nil = draw the native Classic renderer),
///   `static func plaque(for award: Award) -> String?`  (exact decimal `progress.target`, numeric series only, nil otherwise),
///   `static func rim(for award: Award) -> BadgeRim`.
@Suite struct BadgeArtTests {
    static let stylesURL = DetailsDataTests.packageRoot.appendingPathComponent("Art/badges/styles.json")

    static func award(_ id: String, _ series: AwardSeries, target: Int = 1, completion: Bool = false) -> Award {
        Award(id: id, series: series, earnedAt: nil, progress: .init(current: 0, target: target), isCompletion: completion)
    }

    /// Every award id the app can produce, built from the model's own thresholds, series and collection lists.
    static func realAwards() -> [Award] {
        var out: [Award] = []
        out += Awards.placeThresholds.map { award("places.\($0)", .places, target: $0) }
        out += Awards.checkInThresholds.map { award("checkins.\($0)", .checkIns, target: $0) }
        out += Awards.countryThresholds.map { award("countries.\($0)", .countries, target: $0) }
        out.append(award("countries.all", .countries, target: 195, completion: true))
        out += Awards.medalContinents.map { award("continents.\($0.rawValue)", .continents) }
        out.append(award("continents.next", .continents, target: 6))
        out.append(award("continents.all", .continents, target: 6, completion: true))
        out += ["nationalParks", "stateAndRegionalParks", "natureReserves", "worldHeritage", "historicSites", "landmarks"].map { award("firsts.\($0)", .firsts) }
        out.append(award("curiosity.all", .curiosity, target: 21, completion: true))
        out.append(award("curiosity.next", .curiosity, target: 21, completion: true))
        for i in Interest.awardInterests {
            out += Awards.interestThresholds.map { award("interest.\(i.rawValue).\($0)", .interest, target: $0) }
            out.append(award("interest.\(i.rawValue).all", .interest, target: 40, completion: true))
        }
        out.append(award(Awards.supporterID, .supporter))
        for c in CollectionID.allCases {
            out += Awards.collectionItems(c).map { award("collection.\(c.rawValue).\($0.key)", .collection) }
            out.append(award("collection.\(c.rawValue).all", .collection, target: 50, completion: true))
        }
        return out
    }

    private func registry() throws -> BadgeStyleRegistry { BadgeStyleRegistry(data: try Data(contentsOf: Self.stylesURL)) }

    // MARK: face

    @Test func theFaceFollowsTheReadmeTable() {
        let cases: [(Award, String)] = [
            (Self.award("places.25", .places, target: 25), "places"),
            (Self.award("checkins.10", .checkIns, target: 10), "checkins"),
            (Self.award("countries.5", .countries, target: 5), "countries"),
            (Self.award("continents.europe", .continents), "continents"),
            (Self.award("continents.next", .continents, target: 6), "continents"),
            (Self.award("supporter.trailCompanion", .supporter), "supporter"),
            (Self.award("interest.castles.10", .interest, target: 10), "castles"),
            (Self.award("interest.diveSites.5", .interest, target: 5), "diveSites"),
            (Self.award("firsts.nationalParks", .firsts), "nationalParks"),
            (Self.award("firsts.stateAndRegionalParks", .firsts), "stateAndRegionalParks"),
            (Self.award("firsts.historicSites", .firsts), "historicSites"),
            (Self.award("firsts.worldHeritage", .firsts), "unesco"),
            (Self.award("collection.us.new-york", .collection), "collectionBase"),
            (Self.award("collection.europe.fr", .collection), "collectionBase"),
        ]
        for (a, key) in cases { #expect(BadgeArt.faceKey(for: a) == key, "\(a.id)") }
    }

    @Test func completionComesFirstForEverySeries() {
        let ids: [(String, AwardSeries)] = [("countries.all", .countries), ("continents.all", .continents), ("curiosity.all", .curiosity),
                                            ("curiosity.next", .curiosity), ("interest.castles.all", .interest), ("collection.us.all", .collection)]
        for (id, series) in ids { #expect(BadgeArt.faceKey(for: Self.award(id, series, target: 9, completion: true)) == "completion", "\(id)") }
        // The flag decides, not the id: an id ending in ".all" without the flag is a normal face.
        #expect(BadgeArt.faceKey(for: Self.award("countries.all", .countries, target: 9)) == "countries")
        #expect(BadgeArt.faceKey(for: Self.award("places.1000", .places, target: 1000)) == "places", "a maximum threshold is not a completion")
    }

    @Test func classicHasNoIllustratedFace() throws {
        let r = try registry()
        for a in Self.realAwards() { #expect(BadgeArt.face(for: a, style: .classic, registry: r) == nil, "\(a.id)") }
    }

    @Test(arguments: [BadgeStyle.enamel, .postcard, .fieldpatch])
    func everyRealAwardResolvesToAKeyOfTheStyle(_ style: BadgeStyle) throws {
        let r = try registry()
        let keys = r.assetKeys(for: style)
        let unresolved = Self.realAwards().filter { !keys.contains(BadgeArt.faceKey(for: $0)) }.map { "\($0.id) -> \(BadgeArt.faceKey(for: $0))" }
        #expect(unresolved.isEmpty, "\(style.rawValue): \(unresolved.count) awards without a face: \(unresolved.prefix(8))")
        for a in Self.realAwards() { #expect(BadgeArt.face(for: a, style: style, registry: r) == BadgeArt.faceKey(for: a), "\(style.rawValue) \(a.id)") }
        // Locked renditions resolve as well, and the locked collection face is in the inventory.
        #expect(keys.contains("collectionBaseLocked") && keys.contains("collectionBase"), "\(style.rawValue)")
        for a in Self.realAwards() {
            #expect(keys.contains(BadgeArt.faceKey(for: a, locked: true)), "\(style.rawValue) locked \(a.id)")
            #expect(BadgeArt.face(for: a, style: style, registry: r, locked: true) == BadgeArt.faceKey(for: a, locked: true), "\(style.rawValue) locked \(a.id)")
        }
    }

    // MARK: locked collection faces

    @Test func anUnvisitedCollectionItemUsesTheLockedBase() {
        let item = Self.award("collection.us.texas", .collection)
        #expect(BadgeArt.faceKey(for: item) == "collectionBase", "the default is the earned face")
        #expect(BadgeArt.faceKey(for: item, locked: false) == "collectionBase")
        #expect(BadgeArt.faceKey(for: item, locked: true) == "collectionBaseLocked")
        #expect(BadgeArt.faceKey(for: Self.award("collection.europe.fr", .collection), locked: true) == "collectionBaseLocked")
    }

    @Test func aLockedCompletionMedalKeepsTheCompletionFace() {
        let all = Self.award("collection.us.all", .collection, target: 50, completion: true)
        #expect(BadgeArt.faceKey(for: all, locked: true) == "completion")
        #expect(BadgeArt.faceKey(for: all, locked: false) == "completion")
        for (id, series) in [("countries.all", AwardSeries.countries), ("continents.all", .continents), ("curiosity.next", .curiosity), ("interest.castles.all", .interest)] {
            #expect(BadgeArt.faceKey(for: Self.award(id, series, target: 9, completion: true), locked: true) == "completion", "\(id)")
        }
    }

    @Test func everyOtherLockedAwardKeepsItsNormalKey() {
        for a in Self.realAwards() where a.series != .collection || a.isCompletion {
            #expect(BadgeArt.faceKey(for: a, locked: true) == BadgeArt.faceKey(for: a), "\(a.id)")
        }
        #expect(BadgeArt.faceKey(for: Self.award("places.25", .places, target: 25), locked: true) == "places")
        #expect(BadgeArt.faceKey(for: Self.award("firsts.worldHeritage", .firsts), locked: true) == "unesco")
    }

    @Test func aStyleWithoutTheLockedBaseFallsBackToTheEarnedBaseThenToClassic() {
        func registry(_ keys: [String]) -> BadgeStyleRegistry {
            let assets = keys.map { "{\"key\":\"\($0)\",\"file\":\"enamel/\($0).png\",\"sha256\":\"a\",\"bytes\":1}" }.joined(separator: ",")
            return BadgeStyleRegistry(data: Data("{\"schemaVersion\":1,\"defaultStyle\":\"classic\",\"styles\":[{\"id\":\"enamel\",\"assets\":[\(assets)]}]}".utf8))
        }
        let item = Self.award("collection.us.texas", .collection)
        #expect(BadgeArt.face(for: item, style: .enamel, registry: registry(["collectionBase", "collectionBaseLocked"]), locked: true) == "collectionBaseLocked")
        #expect(BadgeArt.face(for: item, style: .enamel, registry: registry(["collectionBase"]), locked: true) == "collectionBase")
        #expect(BadgeArt.face(for: item, style: .enamel, registry: registry(["places"]), locked: true) == nil)
        #expect(BadgeArt.face(for: item, style: .enamel, registry: registry(["collectionBaseLocked"]), locked: false) == nil, "an earned item never uses the locked face")
        #expect(BadgeArt.face(for: item, style: .classic, registry: registry(["collectionBase", "collectionBaseLocked"]), locked: true) == nil)
        // Other awards do not care about the locked base.
        let place = Self.award("places.5", .places, target: 5)
        #expect(BadgeArt.face(for: place, style: .enamel, registry: registry(["places"]), locked: true) == "places")
    }

    @Test func theRealCatalogCoversAllInterestsAndFirstsAndCollections() {
        let all = Self.realAwards()
        #expect(all.filter { $0.series == .interest }.count == Interest.awardInterests.count * (Awards.interestThresholds.count + 1))
        #expect(all.filter { $0.series == .collection }.count > 100)
        #expect(Set(all.map(\.id)).count == all.count, "award ids are unique")
    }

    /// The artist's 32 faces are 6 series faces + 18 interests + 5 base firsts + completion + collectionBase + collectionBaseLocked (unesco is both an
    /// interest and the mapped world heritage first). Every one is reachable from the award model (earned and locked) except `curiosity`: both Curiosity
    /// medals (curiosity.all and curiosity.next) have `isCompletion` true and the README says completion is checked first, so they get the gold
    /// `completion` face. Known README / model overlap.
    @Test func theFacesAreExactlyTheKeysTheAwardModelCanProduceExceptCuriosity() throws {
        let r = try registry()
        let used = Set(Self.realAwards().flatMap { [BadgeArt.faceKey(for: $0), BadgeArt.faceKey(for: $0, locked: true)] })
        let keys = r.assetKeys(for: .enamel)
        #expect(keys.count == 32)
        #expect(used == keys.subtracting(["curiosity"]), "unused keys \(keys.subtracting(used).sorted()), missing \(used.subtracting(keys).sorted())")
        #expect(BadgeArt.faceKey(for: Self.award("curiosity.all", .curiosity, target: 21, completion: true)) == "completion")
        #expect(BadgeArt.faceKey(for: Self.award("curiosity.x", .curiosity)) == "curiosity", "a non-completion curiosity award would use the curiosity face")
    }

    @Test func aMissingKeyInTheStyleFallsBackToClassic() {
        let r = BadgeStyleRegistry(data: Data("""
        {"schemaVersion":1,"defaultStyle":"classic","styles":[{"id":"enamel","assets":[{"key":"places","file":"enamel/places.png","sha256":"a","bytes":1}]}]}
        """.utf8))
        #expect(BadgeArt.face(for: Self.award("places.5", .places, target: 5), style: .enamel, registry: r) == "places")
        #expect(BadgeArt.face(for: Self.award("checkins.5", .checkIns, target: 5), style: .enamel, registry: r) == nil, "key not in the inventory")
        // A style the file does not list at all.
        #expect(BadgeArt.face(for: Self.award("places.5", .places, target: 5), style: .postcard, registry: r) == nil)
        #expect(BadgeArt.face(for: Self.award("places.5", .places, target: 5), style: .fieldpatch, registry: .classicOnly) == nil)
    }

    // MARK: plaque

    @Test func numericSeriesShowTheExactTarget() {
        #expect(BadgeArt.plaque(for: Self.award("places.1000", .places, target: 1000)) == "1000", "no grouping separator")
        #expect(BadgeArt.plaque(for: Self.award("places.1", .places, target: 1)) == "1")
        #expect(BadgeArt.plaque(for: Self.award("checkins.100", .checkIns, target: 100)) == "100")
        #expect(BadgeArt.plaque(for: Self.award("countries.3", .countries, target: 3)) == "3")
        #expect(BadgeArt.plaque(for: Self.award("countries.200", .countries, target: 200)) == "200", "a maximum threshold is still numeric")
        #expect(BadgeArt.plaque(for: Self.award("interest.castles.25", .interest, target: 25)) == "25")
    }

    @Test func thePlaqueIsTheTargetNotTheProgress() {
        let a = Award(id: "places.25", series: .places, earnedAt: nil, progress: .init(current: 7, target: 25))
        #expect(BadgeArt.plaque(for: a) == "25")
    }

    @Test func otherAwardsHaveNoPlaque() {
        let none: [Award] = [
            Self.award("countries.all", .countries, target: 195, completion: true), Self.award("continents.all", .continents, target: 6, completion: true),
            Self.award("curiosity.all", .curiosity, target: 21, completion: true), Self.award("curiosity.next", .curiosity, target: 21, completion: true),
            Self.award("interest.castles.all", .interest, target: 40, completion: true), Self.award("collection.us.all", .collection, target: 50, completion: true),
            Self.award("continents.europe", .continents), Self.award("continents.next", .continents, target: 6),
            Self.award("firsts.nationalParks", .firsts), Self.award("firsts.worldHeritage", .firsts),
            Self.award(Awards.supporterID, .supporter), Self.award("collection.us.texas", .collection),
        ]
        for a in none { #expect(BadgeArt.plaque(for: a) == nil, "\(a.id)") }
    }

    @Test func everyRealAwardHasAPlaqueExactlyWhenItIsANumericNonCompletion() {
        for a in Self.realAwards() {
            let numeric = [AwardSeries.places, .checkIns, .countries, .interest].contains(a.series) && !a.isCompletion
            #expect((BadgeArt.plaque(for: a) != nil) == numeric, "\(a.id)")
            if numeric { #expect(BadgeArt.plaque(for: a) == String(a.progress.target), "\(a.id)") }
        }
    }

    // MARK: rim

    @Test func theRimGrowsWithTheLevelOrdinal() {
        let expected: [BadgeRim] = [.single, .single, .double, .double, .strongDouble, .strongDouble, .accentedDouble, .accentedDouble, .accentedDouble]
        for (i, t) in Awards.placeThresholds.enumerated() {
            let a = Self.award("places.\(t)", .places, target: t)
            #expect(a.level == i + 1)
            #expect(BadgeArt.rim(for: a) == expected[i], "places.\(t) level \(a.level)")
        }
    }

    @Test func eachNumericSeriesUsesItsOwnOrdinal() {
        #expect(BadgeArt.rim(for: Self.award("checkins.1", .checkIns, target: 1)) == .single)
        #expect(BadgeArt.rim(for: Self.award("checkins.25", .checkIns, target: 25)) == .double)
        #expect(BadgeArt.rim(for: Self.award("checkins.100", .checkIns, target: 100)) == .strongDouble)
        #expect(BadgeArt.rim(for: Self.award("countries.3", .countries, target: 3)) == .single)
        #expect(Self.award("countries.200", .countries, target: 200).level == 7)
        #expect(BadgeArt.rim(for: Self.award("countries.200", .countries, target: 200)) == .accentedDouble)
        #expect(BadgeArt.rim(for: Self.award("interest.castles.1", .interest, target: 1)) == .single)
        #expect(BadgeArt.rim(for: Self.award("interest.castles.200", .interest, target: 200)) == .accentedDouble)
    }

    @Test func aCompletionIsAGoldSealWhateverItsLevel() {
        for id in ["countries.all", "continents.all", "curiosity.all", "interest.castles.all", "collection.us.all"] {
            let series = AwardSeries(rawValue: String(id.prefix { $0 != "." })) ?? .places
            #expect(BadgeArt.rim(for: Self.award(id, series, target: 50, completion: true)) == .goldSeal, "\(id)")
        }
    }

    @Test func awardsWithoutThresholdsStartAtTheSingleRim() {
        // Level is 1 for firsts, continents, supporter and collection items; the illustrated faces draw them with the narrowest rim.
        for a in [Self.award("firsts.landmarks", .firsts), Self.award("continents.asia", .continents), Self.award(Awards.supporterID, .supporter),
                  Self.award("collection.us.texas", .collection)] {
            #expect(a.level == 1)
            #expect(BadgeArt.rim(for: a) == .single, "\(a.id)")
        }
    }

    @Test func levelAndInterestPartsKeepTheirBehaviourInCore() {
        #expect(Self.award("interest.castles.25", .interest, target: 25).interestParts?.interest == .castles)
        #expect(Self.award("interest.castles.25", .interest, target: 25).interestParts?.count == 25)
        #expect(Self.award("interest.castles.all", .interest, target: 9, completion: true).interestParts?.count == nil)
        #expect(Self.award("interest.castles.all", .interest, target: 9, completion: true).interestParts?.interest == .castles)
        #expect(Self.award("places.25", .places, target: 25).interestParts == nil)
        #expect(Self.award("interest.castles.25", .interest, target: 25).level == 4)
    }

    // MARK: bundle

    /// The app bundle carries BadgeArt/<style>/<key>.<ext> (the extension is not pinned: the developer may convert the PNGs).
    @Test(arguments: [BadgeStyle.enamel, .postcard, .fieldpatch])
    func everyKeyOfTheRegistryHasAFileInTheBundleFolder(_ style: BadgeStyle) throws {
        let r = try registry()
        let dir = DetailsDataTests.packageRoot.appendingPathComponent("Roampass/Resources/BadgeArt/\(style.rawValue)")
        let names = (try? FileManager.default.contentsOfDirectory(atPath: dir.path)) ?? []
        let stems = Set(names.map { ($0 as NSString).deletingPathExtension })
        let missing = r.assetKeys(for: style).filter { !stems.contains($0) }.sorted()
        #expect(missing.isEmpty, "\(style.rawValue): \(missing.count) of \(r.assetKeys(for: style).count) keys have no file in \(dir.path): \(missing.prefix(6))")
    }

    @Test func theBundledBadgeRegistryIsByteIdenticalToTheArtistsFile() throws {
        let bundled = DetailsDataTests.packageRoot.appendingPathComponent("Roampass/Resources/BadgeArt/styles.json")
        let original = try Data(contentsOf: Self.stylesURL)
        let copy = try #require(try? Data(contentsOf: bundled), "Roampass/Resources/BadgeArt/styles.json is missing")
        #expect(copy == original, "bundled BadgeArt/styles.json differs from Art/badges/styles.json (\(copy.count) vs \(original.count) bytes)")
    }

    @Test func theBundleFolderHoldsNoStrayFiles() throws {
        let r = try registry()
        for style in [BadgeStyle.enamel, .postcard, .fieldpatch] {
            let dir = DetailsDataTests.packageRoot.appendingPathComponent("Roampass/Resources/BadgeArt/\(style.rawValue)")
            guard let names = try? FileManager.default.contentsOfDirectory(atPath: dir.path) else { continue }
            let stray = names.filter { !$0.hasPrefix(".") && !r.assetKeys(for: style).contains(($0 as NSString).deletingPathExtension) }
            #expect(stray.isEmpty, "\(style.rawValue): files without a registry key: \(stray.prefix(6))")
        }
    }
}

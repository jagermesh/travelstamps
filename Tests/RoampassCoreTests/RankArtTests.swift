import Foundation
import Testing
@testable import RoampassCore

/// Illustrated Traveler rank emblems (Art/ranks/README.md): 7 levels x 3 styles, files rank_01...rank_07, chosen by `TravelerLevel.index` (clamped).
/// The same `BadgeStyle` Settings choice applies to ranks.
///
/// Core API these tests assume (internal, Roampass/Core):
/// - `struct RankAsset: Equatable, Sendable { let level: Int; let name: String; let key: String; let file: String; let sha256: String; let bytes: Int }`
/// - `struct RankStyleRegistry: Sendable`: `init(data: Data)` (lenient, never throws), `static let classicOnly`, `var styles: [BadgeStyle]`,
///   `var defaultStyle: BadgeStyle`, `func assetKeys(for: BadgeStyle) -> Set<String>`, `func asset(_ key: String, style: BadgeStyle) -> RankAsset?`.
/// - `enum RankArt`: `static func key(forLevel: Int) -> String` ("rank_01" ... "rank_07", the level clamped to 1...7),
///   `static func key(for: TravelerLevel) -> String`, and
///   `static func face(level: Int, style: BadgeStyle, registry: RankStyleRegistry) -> String?` (nil for classic or a key the style does not list;
///   the UI then draws the native `RankEmblem`).
@Suite struct RankArtTests {
    static let stylesURL = DetailsDataTests.packageRoot.appendingPathComponent("Art/ranks/styles.json")
    static let illustrated: [BadgeStyle] = [.enamel, .postcard, .fieldpatch]

    private func registry() throws -> RankStyleRegistry { RankStyleRegistry(data: try Data(contentsOf: Self.stylesURL)) }

    // MARK: key

    @Test func theKeyIsTheTwoDigitLevel() {
        for level in TravelerLevel.allCases { #expect(RankArt.key(for: level) == String(format: "rank_%02d", level.index), "\(level.name)") }
        #expect(RankArt.key(forLevel: 1) == "rank_01")
        #expect(RankArt.key(forLevel: 7) == "rank_07")
    }

    @Test(arguments: [(0, "rank_01"), (-1, "rank_01"), (-100, "rank_01"), (Int.min, "rank_01"), (8, "rank_07"), (10, "rank_07"), (99, "rank_07"), (Int.max, "rank_07")])
    func aLevelOutsideTheRangeIsClamped(_ c: (Int, String)) {
        #expect(RankArt.key(forLevel: c.0) == c.1, "level \(c.0)")
    }

    @Test func theLevelsFollowThePointsOfTheRankModel() {
        #expect(RankArt.key(for: TravelerLevel.level(forPoints: 0)) == "rank_01")
        #expect(RankArt.key(for: TravelerLevel.level(forPoints: 1500)) == "rank_07")
        #expect(RankArt.key(for: TravelerLevel.level(forPoints: 1_000_000)) == "rank_07")
    }

    // MARK: face

    @Test func classicHasNoIllustratedRank() throws {
        let r = try registry()
        for level in -1...9 { #expect(RankArt.face(level: level, style: .classic, registry: r) == nil, "level \(level)") }
    }

    @Test(arguments: [BadgeStyle.enamel, .postcard, .fieldpatch])
    func everyLevelResolvesInEachIllustratedStyle(_ style: BadgeStyle) throws {
        let r = try registry()
        for level in TravelerLevel.allCases {
            #expect(RankArt.face(level: level.index, style: style, registry: r) == "rank_0\(level.index)", "\(style.rawValue) \(level.name)")
        }
        #expect(RankArt.face(level: 0, style: style, registry: r) == "rank_01")
        #expect(RankArt.face(level: 12, style: style, registry: r) == "rank_07")
    }

    @Test func aKeyMissingInTheStyleGivesNil() {
        let r = RankStyleRegistry(data: Data("""
        {"schemaVersion":1,"defaultStyle":"classic","styles":[{"id":"enamel","assets":[
          {"level":1,"name":"Beginner","key":"rank_01","file":"enamel/rank_01.png","sha256":"a","bytes":1}]}]}
        """.utf8))
        #expect(RankArt.face(level: 1, style: .enamel, registry: r) == "rank_01")
        #expect(RankArt.face(level: 2, style: .enamel, registry: r) == nil)
        #expect(RankArt.face(level: 99, style: .enamel, registry: r) == nil, "clamped to level 7, which this inventory lacks")
        #expect(RankArt.face(level: 1, style: .postcard, registry: r) == nil, "a style the file does not list")
        #expect(RankArt.face(level: 1, style: .fieldpatch, registry: .classicOnly) == nil)
    }

    // MARK: registry

    @Test func theRealRegistryHasSevenLevelsInEachOfThreeStylesAndTheNamesOfTheRankModel() throws {
        let r = try registry()
        #expect(r.styles == BadgeStyle.allCases)
        #expect(r.defaultStyle == .classic)
        #expect(r.assetKeys(for: .classic).isEmpty)
        for style in Self.illustrated {
            #expect(r.assetKeys(for: style) == Set((1...7).map { String(format: "rank_%02d", $0) }), "\(style.rawValue)")
            for level in TravelerLevel.allCases {
                let a = try #require(r.asset(RankArt.key(for: level), style: style), "\(style.rawValue) \(level.name)")
                #expect(a.level == level.index && a.name == level.name && a.key == RankArt.key(for: level), "\(style.rawValue): \(a)")
                #expect(a.file.hasPrefix("\(style.rawValue)/rank_") && !a.sha256.isEmpty && a.bytes > 0, "\(style.rawValue) \(level.name): \(a)")
            }
        }
    }

    @Test(arguments: ["", "   ", "not json", "[]", "null", "{}", "{\"schemaVersion\":1}", "{\"schemaVersion\":1,\"styles\":3}", "{\"schemaVersion\":\"1\",\"styles\":[]}",
                      "{\"schemaVersion\":2,\"styles\":[]}"])
    func aCorruptOrEmptyFileGivesClassicOnly(_ text: String) {
        let r = RankStyleRegistry(data: Data(text.utf8))
        #expect(r.styles == [.classic] && r.defaultStyle == .classic, "'\(text)'")
        for style in BadgeStyle.allCases { #expect(r.assetKeys(for: style).isEmpty) }
    }

    @Test func lenientDecodingDropsOnlyTheBadParts() {
        let r = RankStyleRegistry(data: Data("""
        {"schemaVersion":1,"defaultStyle":"vintage","futureKey":1,"styles":[
          {"id":"classic","renderer":"native"},
          {"id":"vintage","assets":[{"level":1,"name":"Beginner","key":"rank_01","file":"v/rank_01.png","sha256":"x","bytes":1}]},
          {"id":"enamel","assets":[
             {"level":1,"name":"Beginner","key":"rank_01","file":"enamel/rank_01.png","sha256":"a","bytes":10},
             {"level":2,"name":"Wanderer","key":"","file":"enamel/rank_02.png","sha256":"a","bytes":10},
             {"level":3,"name":"Explorer","file":"enamel/rank_03.png","sha256":"a","bytes":10},
             {"level":4,"name":"Traveler","key":"rank_04","file":"","sha256":"a","bytes":10},
             {"level":5,"name":"Pathfinder","key":"rank_05","sha256":"a","bytes":10},
             {"level":6,"key":7,"file":"enamel/x.png"},
             "junk",
             {"level":7,"name":"Legend","key":"rank_07","file":"enamel/rank_07.png","sha256":"b","bytes":20},
             {"level":7,"name":"Dup","key":"rank_07","file":"enamel/dup.png","sha256":"c","bytes":30}]},
          {"id":"postcard","assets":"none"},"junk"]}
        """.utf8))
        #expect(r.defaultStyle == .classic)
        #expect(r.styles == [.classic, .enamel, .postcard])
        #expect(r.assetKeys(for: .enamel) == ["rank_01", "rank_07"])
        #expect(r.asset("rank_07", style: .enamel)?.file == "enamel/rank_07.png", "the first entry of a duplicate key wins")
        #expect(r.asset("rank_07", style: .enamel)?.name == "Legend" && r.asset("rank_07", style: .enamel)?.level == 7)
        #expect(r.assetKeys(for: .postcard).isEmpty)
    }

    // MARK: bundle

    private func bundleDir(_ style: BadgeStyle) -> URL {
        DetailsDataTests.packageRoot.appendingPathComponent("Roampass/Resources/RankArt/\(style.rawValue)")
    }

    /// The app bundle carries RankArt/<style>/rank_NN.<ext> (the extension is not pinned) and RankArt/styles.json.
    @Test(arguments: [BadgeStyle.enamel, .postcard, .fieldpatch])
    func everyKeyOfTheRegistryHasAFileInTheBundleFolder(_ style: BadgeStyle) throws {
        let r = try registry()
        let names = (try? FileManager.default.contentsOfDirectory(atPath: bundleDir(style).path)) ?? []
        let stems = Set(names.map { ($0 as NSString).deletingPathExtension })
        let missing = r.assetKeys(for: style).filter { !stems.contains($0) }.sorted()
        #expect(missing.isEmpty, "\(style.rawValue): \(missing.count) of \(r.assetKeys(for: style).count) rank files missing in \(bundleDir(style).path): \(missing.prefix(7))")
    }

    @Test func theRankBundleFolderHoldsNoStrayFiles() throws {
        let r = try registry()
        for style in Self.illustrated {
            guard let names = try? FileManager.default.contentsOfDirectory(atPath: bundleDir(style).path) else { continue }
            let stray = names.filter { !$0.hasPrefix(".") && !r.assetKeys(for: style).contains(($0 as NSString).deletingPathExtension) }
            #expect(stray.isEmpty, "\(style.rawValue): files without a registry key: \(stray.prefix(6))")
        }
        let top = (try? FileManager.default.contentsOfDirectory(atPath: bundleDir(.enamel).deletingLastPathComponent().path)) ?? []
        let unexpected = top.filter { !$0.hasPrefix(".") && !(Self.illustrated.map(\.rawValue) + ["styles.json"]).contains($0) }
        #expect(unexpected.isEmpty, "unexpected entries in RankArt: \(unexpected)")
    }

    @Test func theBundledRankRegistryIsByteIdenticalToTheArtistsFile() throws {
        let bundled = DetailsDataTests.packageRoot.appendingPathComponent("Roampass/Resources/RankArt/styles.json")
        let original = try Data(contentsOf: Self.stylesURL)
        let copy = try #require(try? Data(contentsOf: bundled), "Roampass/Resources/RankArt/styles.json is missing")
        #expect(copy == original, "bundled RankArt/styles.json differs from Art/ranks/styles.json (\(copy.count) vs \(original.count) bytes)")
    }
}

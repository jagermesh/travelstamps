import Foundation
import Testing
@testable import RoampassCore

/// Selectable badge art styles (owner decision 2026-12-18). The user's choice is kept as a plain string in AppSettings (iCloud key-value mirror,
/// no CloudKit schema); the parsing and the registry live in Core. AppSettings itself is not part of the Core package, so only `BadgeStyle(stored:)`
/// is tested here.
///
/// (32 faces per illustrated style since collectionBaseLocked.)
/// Core API these tests assume:
/// - `enum BadgeStyle: String, CaseIterable, Sendable { case classic, enamel, postcard, fieldpatch }` with `static let default: BadgeStyle`,
///   `var label: String`, `init(stored: String?)`, `static let storageKey: String` ("badgeStyle").
/// - `struct BadgeStyleRegistry: Sendable` with `init(data: Data)` (lenient, never throws), `static let classicOnly`, `var styles: [BadgeStyle]`,
///   `var defaultStyle: BadgeStyle`, `func assetKeys(for: BadgeStyle) -> Set<String>`, `func asset(_ key: String, style: BadgeStyle) -> BadgeAsset?`
///   with `struct BadgeAsset: Equatable, Sendable { let key: String; let file: String; let sha256: String; let bytes: Int }`.
@Suite struct BadgeStyleTests {
    @Test func thereAreExactlyFourStylesInTheOrderOfTheSettingsList() {
        #expect(BadgeStyle.allCases == [.classic, .enamel, .postcard, .fieldpatch])
        #expect(BadgeStyle.allCases.map(\.rawValue) == ["classic", "enamel", "postcard", "fieldpatch"])
    }

    @Test func labelsAreTheEnglishNames() {
        #expect(BadgeStyle.allCases.map(\.label) == ["Classic", "Enamel", "Postcard", "Field Patch"])
    }

    // Owner decision 2026-12-19: no stored choice means Enamel; a stored choice (even "classic") is kept.
    @Test func theDefaultIsEnamel() {
        #expect(BadgeStyle.default == .enamel)
        #expect(BadgeStyle(stored: nil) == .enamel)
    }

    @Test func theDefaultStyleHasACompleteFaceSetInTheBundledRegistry() throws {
        let r = BadgeStyleRegistry(data: try realData())
        #expect(BadgeStyle.default != .classic)
        #expect(r.styles.contains(BadgeStyle.default))
        #expect(r.assetKeys(for: BadgeStyle.default).count == 32)
    }

    @Test func anExplicitClassicChoiceStaysClassic() {
        #expect(BadgeStyle(stored: "classic") == .classic)
    }

    @Test(arguments: [("enamel", BadgeStyle.enamel), ("postcard", .postcard), ("fieldpatch", .fieldpatch), ("classic", .classic)])
    func aStoredChoiceIsKeptAsStored(_ pair: (String, BadgeStyle)) {
        #expect(BadgeStyle(stored: pair.0) == pair.1)
    }

    @Test(arguments: BadgeStyle.allCases)
    func aStoredIdRoundTrips(_ style: BadgeStyle) {
        #expect(BadgeStyle(stored: style.rawValue) == style)
    }

    @Test(arguments: ["", " ", "Enamel", "ENAMEL", "enamel ", " enamel", "field patch", "field_patch", "fieldPatch", "vintage", "0", "1", "classic\n", "null"])
    func anUnknownStoredValueGivesTheDefaultEnamel(_ raw: String) {
        #expect(BadgeStyle(stored: raw) == .enamel, "stored '\(raw)'")
    }

    @Test func theStorageKeyIsStableAndDoesNotCollideWithTheOtherSettings() {
        #expect(BadgeStyle.storageKey == "badgeStyle")
        #expect(!["homeCountry", "enabledGroups", "scopeChoice", "recentCountries", "scope"].contains(BadgeStyle.storageKey))
    }

    @Test func noBadgeStyleIsBehindProForNow() {
        // All four styles are for everyone: there is no ProFeature for them (the declaration is added only when it exists).
        #expect(ProFeature.allCases.map(\.rawValue).allSatisfy { !$0.lowercased().contains("badge") })
    }

    // MARK: registry

    private func realData() throws -> Data {
        try Data(contentsOf: BadgeArtTests.stylesURL)
    }

    @Test func theRealRegistryDecodesWithAllFourStylesAndTheDefault() throws {
        let r = BadgeStyleRegistry(data: try realData())
        #expect(r.styles == BadgeStyle.allCases)
        #expect(r.defaultStyle == .classic)
        #expect(r.assetKeys(for: .classic).isEmpty, "classic is the native renderer: no assets")
        for style in [BadgeStyle.enamel, .postcard, .fieldpatch] { #expect(r.assetKeys(for: style).count == 32, "\(style.rawValue)") }
    }

    @Test func anAssetCarriesItsFileHashAndSize() throws {
        let r = BadgeStyleRegistry(data: try realData())
        let a = try #require(r.asset("places", style: .enamel))
        // Shape only: the hash and size change whenever the artwork is redrawn.
        #expect(a.key == "places" && a.file == "enamel/places.png")
        #expect(a.sha256.count == 64 && a.sha256.allSatisfy { $0.isHexDigit && !$0.isUppercase }, "sha256: \(a.sha256)")
        #expect(a.bytes > 0)
        #expect(r.asset("places", style: .classic) == nil)
        #expect(r.asset("nope", style: .enamel) == nil)
    }

    @Test(arguments: ["", "   ", "not json", "[]", "null", "{}", "{\"schemaVersion\":1}", "{\"schemaVersion\":1,\"styles\":5}", "{\"schemaVersion\":\"1\",\"styles\":[]}"])
    func aCorruptOrEmptyFileGivesClassicOnly(_ text: String) {
        let r = BadgeStyleRegistry(data: Data(text.utf8))
        #expect(r.styles == [.classic], "'\(text)'")
        #expect(r.defaultStyle == .classic)
        for style in BadgeStyle.allCases { #expect(r.assetKeys(for: style).isEmpty) }
    }

    @Test func anUnsupportedSchemaVersionGivesClassicOnly() throws {
        var json = try #require(try JSONSerialization.jsonObject(with: try realData()) as? [String: Any])
        for version in [0, 2, 99, -1] {
            json["schemaVersion"] = version
            let r = BadgeStyleRegistry(data: try JSONSerialization.data(withJSONObject: json))
            #expect(r.styles == [.classic], "schemaVersion \(version)")
        }
        json.removeValue(forKey: "schemaVersion")
        #expect(BadgeStyleRegistry(data: try JSONSerialization.data(withJSONObject: json)).styles == [.classic], "missing schemaVersion")
    }

    @Test func classicIsAlwaysAvailableEvenWhenTheFileOmitsIt() throws {
        let r = BadgeStyleRegistry(data: Data("""
        {"schemaVersion":1,"defaultStyle":"classic","styles":[{"id":"enamel","label":"Enamel","renderer":"illustrated",
         "assets":[{"key":"places","file":"enamel/places.png","sha256":"ab","bytes":10}]}]}
        """.utf8))
        #expect(r.styles == [.classic, .enamel])
        #expect(r.assetKeys(for: .enamel) == ["places"])
    }

    @Test func lenientDecodingDropsOnlyTheBadParts() throws {
        let r = BadgeStyleRegistry(data: Data("""
        {"schemaVersion":1,"defaultStyle":"vintage","futureKey":{"a":1},"styles":[
          {"id":"classic","renderer":"native"},
          {"id":"vintage","label":"Vintage","assets":[{"key":"places","file":"v/places.png","sha256":"x","bytes":1}]},
          {"id":"enamel","label":"Enamel","extra":true,"assets":[
             {"key":"places","file":"enamel/places.png","sha256":"ab","bytes":10},
             {"key":"","file":"enamel/x.png","sha256":"ab","bytes":10},
             {"key":"lakes","sha256":"ab","bytes":10},
             {"key":"caves","file":"","sha256":"ab","bytes":10},
             {"key":5,"file":"enamel/y.png"},
             "junk",
             {"key":"museums","file":"enamel/museums.png","sha256":"cd","bytes":20}]},
          {"id":"postcard","label":"Postcard","assets":"none"},
          "junk"]}
        """.utf8))
        #expect(r.defaultStyle == .classic, "an unknown default id gives classic")
        #expect(r.styles.contains(.enamel) && !r.styles.map(\.rawValue).contains("vintage"))
        #expect(r.assetKeys(for: .enamel) == ["places", "museums"])
        #expect(r.assetKeys(for: .postcard).isEmpty)
        #expect(r.asset("museums", style: .enamel)?.bytes == 20)
    }

    @Test func aDuplicateKeyKeepsTheFirstEntry() {
        let r = BadgeStyleRegistry(data: Data("""
        {"schemaVersion":1,"defaultStyle":"classic","styles":[{"id":"enamel","assets":[
          {"key":"places","file":"enamel/a.png","sha256":"1","bytes":1},{"key":"places","file":"enamel/b.png","sha256":"2","bytes":2}]}]}
        """.utf8))
        #expect(r.asset("places", style: .enamel)?.file == "enamel/a.png")
    }

    @Test func classicOnlyHasNoAssets() {
        let r = BadgeStyleRegistry.classicOnly
        #expect(r.styles == [.classic] && r.defaultStyle == .classic)
        for style in BadgeStyle.allCases { #expect(r.assetKeys(for: style).isEmpty) }
    }
}

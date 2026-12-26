import Foundation

/// The selectable look of the badges (owner decision 2026-12-18). Classic is the native SwiftUI renderer; the other three are illustrated kits
/// (`Art/badges/<style>/<key>.png`, bundled as `BadgeArt/<style>/<key>.heic`). The choice is a plain string kept by `AppSettings` (iCloud key-value
/// mirror, no CloudKit schema); it never changes an award id, a visit or any stored data.
enum BadgeStyle: String, CaseIterable, Sendable {
    case classic, enamel, postcard, fieldpatch

    static let `default`: BadgeStyle = .enamel
    /// The settings key (UserDefaults and iCloud key-value storage).
    static let storageKey = "badgeStyle"

    var label: String {
        switch self {
        case .classic: return "Classic"
        case .enamel: return "Enamel"
        case .postcard: return "Postcard"
        case .fieldpatch: return "Field Patch"
        }
    }

    /// An exact stored id, else the default, Enamel (unknown, empty, differently cased or padded values all give it).
    init(stored: String?) { self = stored.flatMap(BadgeStyle.init(rawValue:)) ?? .default }
}

/// One illustrated face of a style as `styles.json` lists it.
struct BadgeAsset: Equatable, Sendable {
    let key: String
    let file: String
    let sha256: String
    let bytes: Int
}

/// The inventory of `Art/badges/styles.json`. Lenient: a corrupt or unsupported file, a bad style or a bad asset entry is dropped and never
/// throws; with nothing usable only Classic remains. Classic is always available and has no assets (it is the native renderer).
struct BadgeStyleRegistry: Sendable {
    static let supportedSchemaVersion = 1
    static let classicOnly = BadgeStyleRegistry(styles: [.classic], defaultStyle: .classic, assets: [:])

    let styles: [BadgeStyle]
    let defaultStyle: BadgeStyle
    private let assets: [BadgeStyle: [String: BadgeAsset]]

    private init(styles: [BadgeStyle], defaultStyle: BadgeStyle, assets: [BadgeStyle: [String: BadgeAsset]]) {
        self.styles = styles
        self.defaultStyle = defaultStyle
        self.assets = assets
    }

    init(data: Data) {
        guard let root = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let version = root["schemaVersion"] as? Int, version == Self.supportedSchemaVersion,
              let entries = root["styles"] as? [Any] else { self = .classicOnly; return }
        var listed: Set<BadgeStyle> = [.classic]
        var found: [BadgeStyle: [String: BadgeAsset]] = [:]
        for case let entry as [String: Any] in entries {
            guard let id = entry["id"] as? String, let style = BadgeStyle(rawValue: id) else { continue }
            listed.insert(style)
            guard style != .classic, let raw = entry["assets"] as? [Any] else { continue }
            for case let a as [String: Any] in raw {
                guard let key = a["key"] as? String, !key.isEmpty, let file = a["file"] as? String, !file.isEmpty else { continue }
                if found[style]?[key] != nil { continue }
                found[style, default: [:]][key] = BadgeAsset(key: key, file: file, sha256: a["sha256"] as? String ?? "", bytes: a["bytes"] as? Int ?? 0)
            }
        }
        let ordered = BadgeStyle.allCases.filter(listed.contains)
        let wanted = (root["defaultStyle"] as? String).flatMap(BadgeStyle.init(rawValue:)) ?? .classic
        self.init(styles: ordered, defaultStyle: ordered.contains(wanted) ? wanted : .classic, assets: found)
    }

    func assetKeys(for style: BadgeStyle) -> Set<String> { Set(assets[style]?.keys.map { $0 } ?? []) }
    func asset(_ key: String, style: BadgeStyle) -> BadgeAsset? { assets[style]?[key] }
}

/// The weight of the rim the illustrated styles draw on top of a face (`Award.level` ordinal; completions are the gold seal).
enum BadgeRim: Equatable, Sendable { case single, double, strongDouble, accentedDouble, goldSeal }

/// Which face, plaque and rim an award gets in the illustrated styles (Art/badges/README.md). Pure selection; the drawing is in the UI.
enum BadgeArt {
    /// The asset key: `completion` first (the flag decides, not the id), then the series table of the README.
    /// `locked` means an unvisited collection item, which has its own quieter face (`collectionBaseLocked`); it changes nothing else.
    static func faceKey(for award: Award, locked: Bool = false) -> String {
        if award.isCompletion { return "completion" }
        switch award.series {
        case .places: return "places"
        case .checkIns: return "checkins"
        case .countries: return "countries"
        case .continents: return "continents"
        case .curiosity: return "curiosity"
        case .supporter: return "supporter"
        case .interest: return award.interestParts?.interest.rawValue ?? "places"
        case .firsts:
            let suffix = String(award.id.drop(while: { $0 != "." }).dropFirst())
            return suffix == "worldHeritage" ? "unesco" : suffix
        case .collection: return locked ? "collectionBaseLocked" : "collectionBase"
        }
    }

    /// The face to draw, or nil for the native Classic renderer (Classic itself, or a key the style does not list).
    /// A style without `collectionBaseLocked` uses `collectionBase` for an unvisited item, then Classic.
    static func face(for award: Award, style: BadgeStyle, registry: BadgeStyleRegistry, locked: Bool = false) -> String? {
        guard style != .classic else { return nil }
        let key = faceKey(for: award, locked: locked)
        if registry.asset(key, style: style) != nil { return key }
        if key == "collectionBaseLocked", registry.asset("collectionBase", style: style) != nil { return "collectionBase" }
        return nil
    }

    /// The exact threshold shown on the bottom plaque: numeric series only (places, check-ins, countries, interests), never a completion.
    static func plaque(for award: Award) -> String? {
        guard !award.isCompletion, [AwardSeries.places, .checkIns, .countries, .interest].contains(award.series) else { return nil }
        return String(award.progress.target)
    }

    static func rim(for award: Award) -> BadgeRim {
        if award.isCompletion { return .goldSeal }
        switch award.level {
        case ...2: return .single
        case 3...4: return .double
        case 5...6: return .strongDouble
        default: return .accentedDouble
        }
    }
}

extension Award {
    /// Position of the medal in its series' thresholds, starting at 1; 1 for medals without thresholds.
    var level: Int {
        let thresholds: [Int]
        switch series {
        case .places: thresholds = Awards.placeThresholds
        case .checkIns: thresholds = Awards.checkInThresholds
        case .countries: thresholds = Awards.countryThresholds
        case .interest: thresholds = Awards.interestThresholds
        case .continents, .firsts, .curiosity, .collection, .supporter: return 1
        }
        let n = series == .interest ? interestParts?.count : Int(id.drop(while: { $0 != "." }).dropFirst())
        return n.flatMap { thresholds.firstIndex(of: $0) }.map { $0 + 1 } ?? 1
    }

    /// For "interest.<name>.<n>" and "interest.<name>.all": the interest and the threshold (nil for "all").
    var interestParts: (interest: Category, count: Int?)? {
        let parts = id.split(separator: ".")
        guard series == .interest, parts.count == 3, let i = Category(rawValue: String(parts[1])) else { return nil }
        if parts[2] == "all" { return (i, nil) }
        return Int(parts[2]).map { (i, $0) }
    }
}

/// One illustrated Traveler rank emblem as `Art/ranks/styles.json` lists it.
struct RankAsset: Equatable, Sendable {
    let level: Int
    let name: String
    let key: String
    let file: String
    let sha256: String
    let bytes: Int
}

/// The inventory of `Art/ranks/styles.json`, read as leniently as `BadgeStyleRegistry` (bad parts dropped, nothing usable gives Classic only).
struct RankStyleRegistry: Sendable {
    static let classicOnly = RankStyleRegistry(styles: [.classic], defaultStyle: .classic, assets: [:])

    let styles: [BadgeStyle]
    let defaultStyle: BadgeStyle
    private let assets: [BadgeStyle: [String: RankAsset]]

    private init(styles: [BadgeStyle], defaultStyle: BadgeStyle, assets: [BadgeStyle: [String: RankAsset]]) {
        self.styles = styles
        self.defaultStyle = defaultStyle
        self.assets = assets
    }

    init(data: Data) {
        guard let root = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let version = root["schemaVersion"] as? Int, version == BadgeStyleRegistry.supportedSchemaVersion,
              let entries = root["styles"] as? [Any] else { self = .classicOnly; return }
        var listed: Set<BadgeStyle> = [.classic]
        var found: [BadgeStyle: [String: RankAsset]] = [:]
        for case let entry as [String: Any] in entries {
            guard let id = entry["id"] as? String, let style = BadgeStyle(rawValue: id) else { continue }
            listed.insert(style)
            guard style != .classic, let raw = entry["assets"] as? [Any] else { continue }
            for case let a as [String: Any] in raw {
                guard let key = a["key"] as? String, !key.isEmpty, let file = a["file"] as? String, !file.isEmpty else { continue }
                if found[style]?[key] != nil { continue }
                found[style, default: [:]][key] = RankAsset(level: a["level"] as? Int ?? 0, name: a["name"] as? String ?? "", key: key, file: file,
                                                           sha256: a["sha256"] as? String ?? "", bytes: a["bytes"] as? Int ?? 0)
            }
        }
        let ordered = BadgeStyle.allCases.filter(listed.contains)
        let wanted = (root["defaultStyle"] as? String).flatMap(BadgeStyle.init(rawValue:)) ?? .classic
        self.init(styles: ordered, defaultStyle: ordered.contains(wanted) ? wanted : .classic, assets: found)
    }

    func assetKeys(for style: BadgeStyle) -> Set<String> { Set(assets[style]?.keys.map { $0 } ?? []) }
    func asset(_ key: String, style: BadgeStyle) -> RankAsset? { assets[style]?[key] }
}

/// Which illustrated emblem a Traveler level gets (`rank_01` ... `rank_07`).
enum RankArt {
    static func key(forLevel level: Int) -> String { String(format: "rank_%02d", min(max(level, 1), 7)) }
    static func key(for level: TravelerLevel) -> String { key(forLevel: level.index) }

    /// The emblem to draw, or nil for the native `RankEmblem` (Classic, or a key the style does not list).
    static func face(level: Int, style: BadgeStyle, registry: RankStyleRegistry) -> String? {
        guard style != .classic else { return nil }
        let key = key(forLevel: level)
        return registry.asset(key, style: style) != nil ? key : nil
    }
}

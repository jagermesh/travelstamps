#if REVIEW_TOOLS
import Foundation
import Observation

/// Developer-only reviewer mode (compile flag `REVIEW_TOOLS`). The pure file model: encoding, decoding and the merge rules
/// ("the latest flag wins", "un-flag removes the entry"). One entry per canonical place id.
struct ReviewFlagFile: Codable, Equatable {
    static let reasonOrder = ["art", "category", "region", "name", "duplicate", "remove", "other"]

    struct Snapshot: Codable, Equatable {
        var kind: String
        var subtype: String
        var region: String
        var countryCodes: [String]
        var interests: [String]
        var group: String
        var hasOwnArt: Bool
    }

    struct Flag: Codable, Equatable {
        var id: String
        var name: String
        var reasons: [String]
        var note: String
        var flaggedAt: String
        var snapshot: Snapshot
    }

    var version = 1
    var exportedAt = ""
    var app = "com.jagermesh.roampass"
    var flags: [Flag] = []

    /// Sets or replaces the entry of `flag.id` (the latest flag wins); reasons are kept in the canonical order, unknown
    /// reasons dropped. Entries stay sorted by id so the file is stable.
    mutating func set(_ flag: Flag) {
        var flag = flag
        flag.reasons = Self.reasonOrder.filter { flag.reasons.contains($0) }
        flags.removeAll { $0.id == flag.id }
        flags.append(flag)
        flags.sort { $0.id < $1.id }
    }

    mutating func remove(id: String) { flags.removeAll { $0.id == id } }

    func flag(id: String) -> Flag? { flags.first { $0.id == id } }

    static func iso(_ date: Date) -> String {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f.string(from: date)
    }

    func encoded(exportedAt date: Date) throws -> Data {
        var copy = self
        copy.exportedAt = Self.iso(date)
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return try enc.encode(copy)
    }

    static func decode(_ data: Data) -> ReviewFlagFile? { try? JSONDecoder().decode(ReviewFlagFile.self, from: data) }
}

/// The reviewer's flags, stored as `Documents/review-flags.json` (atomic write, excluded from backup). Never in
/// UserDefaults, iCloud, the key-value store or SwiftData, and never copied into visits.
@MainActor @Observable
final class ReviewFlags {
    static let shared = ReviewFlags()

    private(set) var file = ReviewFlagFile()
    /// Set when the last write failed, so the reviewer sees it instead of losing a flag silently.
    private(set) var saveFailed = false
    private let url: URL

    init(url: URL? = nil) {
        self.url = url ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("review-flags.json")
        if let data = try? Data(contentsOf: self.url), let loaded = ReviewFlagFile.decode(data) { file = loaded }
    }

    var count: Int { file.flags.count }
    func flag(for place: Place, catalog: Catalog) -> ReviewFlagFile.Flag? { file.flag(id: catalog.canonicalID(place.id)) }
    func isFlagged(_ place: Place, catalog: Catalog) -> Bool { flag(for: place, catalog: catalog) != nil }

    func save(place: Place, catalog: Catalog, reasons: Set<String>, note: String, home: String) {
        let id = catalog.canonicalID(place.id)
        let p = catalog.place(id: id) ?? place
        let snapshot = ReviewFlagFile.Snapshot(
            kind: p.kind.rawValue, subtype: p.subtype, region: p.displayRegion(home: home) ?? "",
            countryCodes: p.countryCodes, interests: p.interests.map(\.rawValue), group: p.group.rawValue,
            hasOwnArt: Bundle.main.url(forResource: p.id.replacingOccurrences(of: ":", with: "_"), withExtension: "heic",
                                       subdirectory: "PlaceArt/places") != nil)
        file.set(.init(id: id, name: p.name, reasons: Array(reasons), note: note.trimmingCharacters(in: .whitespacesAndNewlines),
                       flaggedAt: ReviewFlagFile.iso(Date()), snapshot: snapshot))
        persist()
    }

    func clear(place: Place, catalog: Catalog) { file.remove(id: catalog.canonicalID(place.id)); persist() }
    func clearAll() { file.flags = []; persist() }

    /// A temporary copy of the JSON for the share sheet.
    func exportURL() -> URL? {
        guard let data = try? file.encoded(exportedAt: Date()) else { return nil }
        let out = FileManager.default.temporaryDirectory.appendingPathComponent("review-flags.json")
        do { try data.write(to: out, options: .atomic); return out } catch { return nil }
    }

    private func persist() {
        do {
            let data = try file.encoded(exportedAt: Date())
            try data.write(to: url, options: .atomic)
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            var u = url
            try? u.setResourceValues(values)
            saveFailed = false
        } catch { saveFailed = true }
    }
}
#endif

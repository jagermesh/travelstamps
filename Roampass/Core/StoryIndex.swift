import Foundation

/// A travel story (a blogger's review of a place) that opens in an in-app Safari sheet. The URL is always https.
struct Story: Sendable, Equatable, Identifiable {
    let title: String
    let author: String?
    let url: URL
    let lang: String?
    /// The URL string: unique within a place because duplicate URLs are dropped.
    var id: String { url.absoluteString }
}

extension Story {
    /// The URL the app opens: the story URL with `ref=roampass` and `pid=<place id>` appended after every other query item (an existing
    /// `ref` or `pid` is replaced, so no key repeats). Scheme, host, path and fragment are unchanged; the id is percent-encoded so it
    /// stays one value. `url` itself is never modified.
    func linkURL(forPlaceID placeID: String) -> URL {
        guard var parts = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return url }
        var items = (parts.percentEncodedQueryItems ?? []).filter {
            let name = $0.name.removingPercentEncoding ?? $0.name
            return name != "ref" && name != "pid"
        }
        let allowed = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~:")
        items.append(URLQueryItem(name: "ref", value: "roampass"))
        items.append(URLQueryItem(name: "pid", value: placeID.addingPercentEncoding(withAllowedCharacters: allowed) ?? ""))
        parts.percentEncodedQueryItems = items
        return parts.url ?? url
    }
}

/// The bundled stories (the `stories` table of `roampass.sqlite`; `stories.json` is the same data as a file) (`{"version": 1, "stories": {"wd:Q123": [{"title", "author", "url", "lang"}], ...}}`) read into a lookup by
/// place id. Lenient: anything unexpected gives an empty index or skips just the bad entry; never a crash. Alias resolution is the
/// caller's job (pass `Catalog.canonicalID`).
struct StoryIndex: Sendable, Equatable {
    /// At most this many stories per place (the first ones that survive the rules, in file order).
    static let maxPerPlace = 5
    static let empty = StoryIndex(byPlace: [:])

    private let byPlace: [String: [Story]]

    private init(byPlace: [String: [Story]]) { self.byPlace = byPlace }

    init(data: Data) {
        guard let root = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              Self.isVersionOne(root["version"]),
              let places = root["stories"] as? [String: Any] else { self = .empty; return }
        var out: [String: [Story]] = [:]
        for (placeID, value) in places {
            guard let entries = value as? [Any] else { continue }
            var kept: [Story] = []
            var seen = Set<String>()
            for case let entry as [String: Any] in entries {
                guard kept.count < Self.maxPerPlace, let story = Self.story(from: entry), seen.insert(story.id).inserted else { continue }
                kept.append(story)
            }
            if !kept.isEmpty { out[placeID] = kept }
        }
        self.init(byPlace: out)
    }

    /// Reads the `stories` table of the bundled database (`place_id`, `ord`, `title`, `author`, `url`, `lang`). The rules of the
    /// JSON reader apply (trim, at most `maxPerPlace`, duplicate URLs dropped, `ord` order); a row the JSON reader would skip
    /// is a damaged database: `invalidValue(placeID:column:)` with `title` or `url`.
    init(databaseAt url: URL) throws {
        let reader = try CatalogDatabaseReader.open(url, requiring: ["stories"])
        var out: [String: [Story]] = [:]
        var seen: [String: Set<String>] = [:]
        try reader.forEachRow("SELECT place_id, title, author, url, lang FROM stories ORDER BY place_id, ord") { s in
            guard let placeID = CatalogDatabaseReader.text(s, 0) else { throw CatalogDatabaseError.notADatabase }
            var entry: [String: Any] = [:]
            for (key, column) in [("title", Int32(1)), ("author", 2), ("url", 3), ("lang", 4)] {
                if let value = CatalogDatabaseReader.text(s, column) { entry[key] = value }
            }
            guard Self.trimmed(entry["title"]) != nil else { throw CatalogDatabaseError.invalidValue(placeID: placeID, column: "title") }
            guard let story = Self.story(from: entry) else { throw CatalogDatabaseError.invalidValue(placeID: placeID, column: "url") }
            guard out[placeID, default: []].count < Self.maxPerPlace, seen[placeID, default: []].insert(story.id).inserted else { return }
            out[placeID, default: []].append(story)
        }
        self.init(byPlace: out)
    }

    /// Stories of the place with exactly this id (no normalisation), in file order; [] when none.
    func stories(for placeID: String) -> [Story] { byPlace[placeID] ?? [] }

    /// Places with at least one kept story.
    var placeCount: Int { byPlace.count }
    var placeIDs: [String] { byPlace.keys.sorted() }

    // MARK: Parsing

    /// Only the number 1 is understood; a JSON `true` (bridged to a number too) is not a version.
    private static func isVersionOne(_ value: Any?) -> Bool {
        guard let n = value as? NSNumber, String(cString: n.objCType) != "c" else { return false }
        return n.doubleValue == 1
    }

    private static func trimmed(_ value: Any?) -> String? {
        guard let s = value as? String else { return nil }
        let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
        return t.isEmpty ? nil : t
    }

    private static func story(from entry: [String: Any]) -> Story? {
        guard let title = trimmed(entry["title"]), let raw = trimmed(entry["url"]),
              let url = URL(string: raw), url.scheme?.lowercased() == "https",
              let host = url.host, !host.isEmpty,
              // A real host name is needed: not empty or whitespace-only once percent-decoded (https://%20/ ).
              !(host.removingPercentEncoding ?? host).trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        return Story(title: title, author: trimmed(entry["author"]), url: url, lang: trimmed(entry["lang"]))
    }
}

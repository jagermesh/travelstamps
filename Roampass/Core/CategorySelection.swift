import Foundation

/// The stored form of the categories the user turned on: one comma-separated string of `Category` raw values under the key
/// "enabledGroups" (iCloud key-value store + UserDefaults, not part of the SwiftData / CloudKit schema). Pure: the key, the storage and
/// the observation stay in `AppSettings`.
enum CategorySelection {
    /// First launch: national parks, landmarks and iconic cities.
    static let defaultSet: Set<Category> = [.nationalParks, .landmarks, .cities]

    /// The enabled set of a stored string. Items are trimmed; unknown, empty and repeated items are dropped (matching is case-sensitive).
    /// The retired "worldHeritage" group became the `unesco` category: an old stored value keeps it switched on.
    static func parse(_ raw: String) -> Set<Category> {
        Set(raw.split(separator: ",").compactMap { item -> Category? in
            let name = item.trimmingCharacters(in: .whitespacesAndNewlines)
            return Category(rawValue: name == "worldHeritage" ? "unesco" : name)
        })
    }

    /// The stored string: the raw values in `Category.allCases` order, comma-separated (empty for none).
    static func serialize(_ set: Set<Category>) -> String {
        Category.ordered(set).map(\.rawValue).joined(separator: ",")
    }
}

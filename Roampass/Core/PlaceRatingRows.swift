import Foundation

/// One line of the place page's "Roampass rating" card: one of the place's four scores with its ready-made texts.
struct PlaceRatingRow: Hashable, Sendable {
    enum Kind: Hashable, Sendable { case worldwide, country, interest, countryInterest }
    let kind: Kind
    /// The row's country code; nil for `.worldwide` and `.interest`.
    let country: String?
    /// The row's group; nil for `.worldwide` and `.country`.
    let group: PlaceGroup?
    /// The stored score (0...10, two decimals).
    let score: Double
    /// One decimal, half away from zero on the stored two-decimal value ("0.0", "8.7", "10.0"); the dot is always a dot.
    let display: String
    let title: String
    /// "<title> rating <display> of 10".
    let accessibilityLabel: String
}

enum PlaceRatingRows {
    /// The place's known scores in the order worldwide, country, interest group, country + group. An unknown axis hides its row
    /// (no fallback to another axis); a stored 0 is shown. Country: `homeCountry` when the place lists it, else the first of its
    /// countries. Group: the base group when the place has one, else the group of its first interest. A retired place has no rows.
    static func make(for place: Place, homeCountry: String?, groupName: (PlaceGroup) -> String,
                     countryName: (String) -> String) -> [PlaceRatingRow] {
        guard !place.retired, let rps = place.rps else { return [] }
        let country: String? = {
            if let home = homeCountry, place.countryCodes.contains(home) { return home }
            return place.countryCodes.first
        }()
        let group: PlaceGroup? = place.hasBaseGroup ? place.group : place.interests.first.flatMap { PlaceGroup(rawValue: $0.rawValue) }

        var rows: [PlaceRatingRow] = []
        func add(_ kind: Kind, country: String?, group: PlaceGroup?, title: String) {
            guard let score = rps.score(for: RatingContext(country: country, group: group)) else { return }
            let display = format(score)
            rows.append(PlaceRatingRow(kind: kind, country: country, group: group, score: score, display: display, title: title,
                                       accessibilityLabel: "\(title) rating \(display) of 10"))
        }
        typealias Kind = PlaceRatingRow.Kind
        add(.worldwide, country: nil, group: nil, title: "Worldwide")
        if let c = country { add(.country, country: c, group: nil, title: countryName(c)) }
        if let g = group { add(.interest, country: nil, group: g, title: groupName(g)) }
        if let c = country, let g = group {
            add(.countryInterest, country: c, group: g, title: "\(countryName(c)) · \(groupName(g))")
        }
        return rows
    }

    /// One decimal from integer hundredths, half away from zero; no String(format:) and no locale.
    static func format(_ score: Double) -> String {
        let hundredths = Int((max(0, score) * 100).rounded())
        let tenths = (hundredths + 5) / 10
        return "\(tenths / 10).\(tenths % 10)"
    }
}

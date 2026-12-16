import Foundation

/// The display text of a film title with its release year ("Game of Thrones (2011)"). Plain Swift, display only.
public enum FilmLabel {
    /// This year, the upper bound (plus two) of a plausible release year.
    public static var currentYear: Int { Calendar(identifier: .gregorian).component(.year, from: Date()) }

    /// "Title (2011)" when `year` is within 1888...currentYear + 2, otherwise the trimmed title. A title that already ends with
    /// "(yyyy)" gets no second year.
    public static func text(title: String, year: Int?, currentYear: Int = FilmLabel.currentYear) -> String {
        let t = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let year, (1888...(currentYear + 2)).contains(year), !endsWithYear(t) else { return t }
        return "\(t) (\(year))"
    }

    private static func endsWithYear(_ t: String) -> Bool {
        let chars = Array(t)
        guard chars.count >= 6 else { return false }
        let tail = chars.suffix(6)
        return tail.first == "(" && tail.last == ")" && tail.dropFirst().dropLast().allSatisfy { $0.isASCII && $0.isNumber }
    }
}

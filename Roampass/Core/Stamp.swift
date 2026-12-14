import Foundation

enum StampTemplate: String, CaseIterable, Sendable {
    case doubleRing, notchedRect, oval, octagon, scalloped, ticket
}

enum StampInk: String, CaseIterable, Sendable {
    case rust, pine, plum, sky, ink
}

struct StampSpec: Hashable, Sendable {
    let template: StampTemplate
    let ink: StampInk
    /// Degrees, within -6...6.
    let rotation: Double

    /// Deterministic: the same place and seed give the same stamp on every device.
    static func make(placeID: String, seed: Int) -> StampSpec {
        var h: UInt64 = 0xcbf29ce484222325
        for b in placeID.utf8 { h = (h ^ UInt64(b)) &* 0x100000001b3 }
        var z = h ^ UInt64(bitPattern: Int64(seed))
        func next() -> UInt64 {
            z = z &+ 0x9e3779b97f4a7c15
            var x = z
            x = (x ^ (x >> 30)) &* 0xbf58476d1ce4e5b9
            x = (x ^ (x >> 27)) &* 0x94d049bb133111eb
            return x ^ (x >> 31)
        }
        let templates = StampTemplate.allCases
        let inks = StampInk.allCases
        let template = templates[Int(next() % UInt64(templates.count))]
        let ink = inks[Int(next() % UInt64(inks.count))]
        let rotation = Double(next() % 1201) / 100.0 - 6.0
        return StampSpec(template: template, ink: ink, rotation: rotation)
    }
}

enum Inscription {
    static let maxLength = 24

    /// Trim, collapse whitespace runs to one space, cap at 24 characters.
    static func normalize(_ text: String) -> String {
        let collapsed = text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        return String(collapsed.prefix(maxLength)).trimmingCharacters(in: .whitespaces)
    }
}

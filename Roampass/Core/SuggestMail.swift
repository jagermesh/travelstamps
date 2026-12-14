import Foundation

/// Pre-filled mails the app hands to the system (`mailto:`); the user edits and sends them. The app makes no request.
enum SuggestPlaceMail {
    static let address = "apps@jagermesh.com"

    /// "Suggest this place". The position is included only when given (the user has just checked in there); the
    /// accuracy is never sent.
    static func url(position: GeoPosition?) -> URL {
        var lines = ["Place name:", "Country:"]
        if let p = position {
            lines.append("Location: \(MailURL.coordinate(p.latitude)), \(MailURL.coordinate(p.longitude))")
            lines.append("")
            lines.append("Please edit anything above before you send this. The coordinates are where you checked in.")
        } else {
            lines.append("")
            lines.append("Please edit anything above before you send this.")
        }
        return MailURL.make(address: address, subject: "Roampass: suggest a place", body: lines.joined(separator: "\n"))
    }
}

/// "Report error" on a place page: the place name and id only, and an empty line for the user to say what is wrong.
enum ReportErrorMail {
    static func url(placeName: String, placeID: String) -> URL {
        let name = placeName.replacingOccurrences(of: "\n", with: " ").replacingOccurrences(of: "\r", with: " ")
        let body = "Place: \(name)\nID: \(placeID)\n\nWhat is wrong:"
        return MailURL.make(address: SuggestPlaceMail.address, subject: "Roampass: report error", body: body)
    }
}

private enum MailURL {
    /// Four decimals with a dot, whatever the locale.
    static func coordinate(_ value: Double) -> String {
        // Round half away from zero on the decimal text, so 7.98765 gives 7.9877 (binary rounding would give 7.9876).
        var d = Decimal(string: "\(value)", locale: Locale(identifier: "en_US_POSIX")) ?? Decimal(value)
        var r = Decimal()
        NSDecimalRound(&r, &d, 4, .plain)
        let text = NSDecimalNumber(decimal: r).stringValue
        let parts = text.split(separator: ".", omittingEmptySubsequences: false)
        let fraction = parts.count > 1 ? String(parts[1]) : ""
        return parts[0] + "." + fraction + String(repeating: "0", count: max(0, 4 - fraction.count))
    }

    private static let allowed = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")

    private static func encode(_ s: String) -> String { s.addingPercentEncoding(withAllowedCharacters: allowed) ?? "" }

    /// Every reserved character of the subject and body is percent-encoded, so the only `?` and `&` are ours.
    static func make(address: String, subject: String, body: String) -> URL {
        URL(string: "mailto:\(address)?subject=\(encode(subject))&body=\(encode(body))")
            ?? URL(string: "mailto:\(address)")!
    }
}

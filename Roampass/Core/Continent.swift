import Foundation

/// The seven continents, assigned to countries by our own static ISO 3166-1 alpha-2 table (no external data).
/// Conventional assignments: Russia, Cyprus and Turkey follow the usual map (RU, CY Europe; TR Asia), Caucasus and
/// Kazakhstan are Asia, Egypt is Africa; Greenland, Central America and the Caribbean are North America; the Pacific
/// islands are Oceania; the sub-Antarctic territories go with Antarctica.
enum Continent: String, CaseIterable, Codable, Sendable {
    case africa, antarctica, asia, europe, northAmerica, oceania, southAmerica

    /// The continent of an ISO alpha-2 code (case-insensitive); nil for anything that is not in the table.
    static func of(countryCode code: String) -> Continent? {
        guard code.utf8.count == 2 else { return nil }
        return table[code.uppercased()]
    }

    /// The codes of the table for this continent: upper-case, ascending, no duplicates.
    var countryCodes: [String] { Self.table.filter { $0.value == self }.keys.sorted() }

    private static let table: [String: Continent] = {
        let groups: [(Continent, String)] = [
            (.africa, "DZ AO BJ BW BF BI CV CM CF TD KM CG CD CI DJ EG GQ ER SZ ET GA GM GH GN GW KE LS LR LY MG MW ML MR MU YT MA MZ NA NE NG RE RW SH ST SN SC SL SO ZA SS SD TZ TG TN UG EH ZM ZW"),
            (.antarctica, "AQ BV HM GS TF"),
            (.asia, "AF AM AZ BH BD BT BN KH CN GE HK IN ID IR IQ IL JP JO KZ KW KG LA LB MO MY MV MN MM NP KP OM PK PS PH QA SA SG KR LK SY TW TJ TH TL TR TM AE UZ VN YE CX CC IO"),
            (.europe, "AL AD AT BY BE BA BG HR CY CZ DK EE FO FI FR DE GI GR GG VA HU IS IE IM IT JE XK LV LI LT LU MT MD MC ME NL MK NO PL PT RO RU SM RS SK SI ES SJ SE CH UA GB AX"),
            (.northAmerica, "AG BS BB BZ CA CR CU DM DO SV GD GT HT HN JM MX NI PA KN LC VC TT US AI AW BM BQ VG KY CW GL GP MQ MS PR BL MF PM SX TC VI UM"),
            (.oceania, "AU FJ KI MH FM NR NZ PW PG WS SB TO TV VU AS CK PF GU MP NC NU NF PN TK WF"),
            (.southAmerica, "AR BO BR CL CO EC FK GF GY PY PE SR UY VE"),
        ]
        var result: [String: Continent] = [:]
        for (continent, codes) in groups {
            for code in codes.split(separator: " ") { result[String(code)] = continent }
        }
        return result
    }()
}

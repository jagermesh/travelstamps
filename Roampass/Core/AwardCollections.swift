import Foundation

/// The 193 UN member states (ISO 3166-1 alpha-2). Observers (Vatican, Palestine) and disputed or dependent territories are not in
/// the list; the country collections are built from it.
enum UNMembers {
    static let codes: [String] = """
        AF AL DZ AD AO AG AR AM AU AT AZ BS BH BD BB BY BE BZ BJ BT BO BA BW BR BN BG BF BI CV KH CM CA CF TD CL CN CO KM CG CD CR CI \
        HR CU CY CZ DK DJ DM DO EC EG SV GQ ER EE SZ ET FJ FI FR GA GM GE DE GH GR GD GT GN GW GY HT HN HU IS IN ID IR IQ IE IL IT JM \
        JP JO KZ KE KI KP KR KW KG LA LV LB LS LR LY LI LT LU MG MW MY MV ML MT MH MR MU MX FM MD MC MN ME MA MZ MM NA NR NP NL NZ NI \
        NE NG MK NO OM PK PW PA PG PY PE PH PL PT QA RO RU RW KN LC VC WS SM ST SA SN RS SC SL SG SK SI SB SO ZA SS ES LK SD SR SE CH \
        SY TJ TZ TH TL TG TO TT TN TR TM TV UG UA AE GB US UY UZ VU VE VN YE ZM ZW
        """.split(separator: " ").map(String.init)
}

/// The nine collections of the Progress tab: one medal per item (state, province, territory or country) and one completion medal.
enum CollectionID: String, CaseIterable, Sendable {
    case us, canada, australia, europe, asia, africa, northAmerica, southAmerica, oceania

    /// The country of a region collection ("US", "CA", "AU"); nil for the country collections.
    var regionCountry: String? {
        switch self {
        case .us: return "US"
        case .canada: return "CA"
        case .australia: return "AU"
        default: return nil
        }
    }

    /// The continent of a country collection; nil for the region collections.
    var continent: Continent? {
        switch self {
        case .europe: return .europe
        case .asia: return .asia
        case .africa: return .africa
        case .northAmerica: return .northAmerica
        case .southAmerica: return .southAmerica
        case .oceania: return .oceania
        default: return nil
        }
    }
}

/// One item of a collection with the date of its earliest qualifying visit.
struct CollectionItem: Hashable, Sendable {
    /// Lowercase slug of the region name ("new-york") or the lowercase ISO alpha-2 code ("fr").
    let key: String
    let name: String
    let earnedAt: Date?
    var collection: CollectionID = .us

    /// The medal id: "collection.<collection>.<key>".
    var id: String { "collection.\(collection.rawValue).\(key)" }
}

struct AwardCollection: Hashable, Sendable {
    let collection: CollectionID
    /// Alphabetical by English name.
    let items: [CollectionItem]
    /// Date of the completion medal when it is earned (the last item's date, or the remembered date), else nil.
    private let completionDate: Date?

    init(collection: CollectionID, items: [CollectionItem], completionDate: Date?) {
        self.collection = collection
        self.items = items
        self.completionDate = completionDate
    }

    var total: Int { items.count }
    var visited: Int { items.filter { $0.earnedAt != nil }.count }

    /// Earned item medals (item order), then the completion if earned. Every medal has `series == .collection`.
    var earned: [Award] {
        var list = items.compactMap { i in
            i.earnedAt.map { Award(id: i.id, series: .collection, earnedAt: $0, progress: .init(current: 1, target: 1)) }
        }
        if completionDate != nil { list.append(completion) }
        return list
    }

    /// Earned or locked (progress visited/total).
    var completion: Award {
        Award(id: "collection.\(collection.rawValue).all", series: .collection, earnedAt: completionDate,
              progress: .init(current: completionDate == nil ? visited : max(visited, total), target: total), isCompletion: true)
    }
}

extension USStates {
    /// "new-york": the item key of a region name.
    static func slug(_ name: String) -> String {
        String(name.lowercased().map { $0.isLetter || $0.isNumber ? $0 : "-" })
    }
}

extension Awards {
    /// The Canadian provinces and territories, as in the catalog `region`.
    static let canadaRegions = ["Alberta", "British Columbia", "Manitoba", "New Brunswick", "Newfoundland and Labrador",
        "Northwest Territories", "Nova Scotia", "Nunavut", "Ontario", "Prince Edward Island", "Quebec", "Saskatchewan", "Yukon"]
    /// The Australian states and territories (no external territories).
    static let australiaRegions = ["Australian Capital Territory", "New South Wales", "Northern Territory", "Queensland",
        "South Australia", "Tasmania", "Victoria", "Western Australia"]

    private static let englishNames = Locale(identifier: "en_US")

    private static func sortedByName(_ items: [(key: String, name: String)]) -> [(key: String, name: String)] {
        items.sorted {
            let c = $0.name.compare($1.name, options: [.caseInsensitive, .diacriticInsensitive])
            return c == .orderedSame ? $0.key < $1.key : c == .orderedAscending
        }
    }

    /// The fixed item list (key, name) of a collection.
    static func collectionItems(_ id: CollectionID) -> [(key: String, name: String)] {
        if id.regionCountry != nil {
            let names: [String] = id == .us ? USStates.names : id == .canada ? canadaRegions : australiaRegions
            return sortedByName(names.map { (USStates.slug($0), $0) })
        }
        guard let continent = id.continent else { return [] }
        let codes = UNMembers.codes.filter { $0 != "RU" && Continent.of(countryCode: $0) == continent }
        return sortedByName(codes.map { ($0.lowercased(), englishNames.localizedString(forRegionCode: $0) ?? $0) })
    }

    /// The nine collections in `CollectionID` order. Independent of scope, home country, featured flags and interests.
    static func collections(visits: [Visit], catalog: Catalog, homeCountry: String,
                            remembered: [RememberedCompletion] = []) -> [AwardCollection] {
        collections(dated: datedVisits(visits, catalog: catalog, homeCountry: homeCountry), remembered: remembered)
    }

    static func collections(dated: [DatedVisit], remembered: [RememberedCompletion] = []) -> [AwardCollection] {
        // Earliest qualifying date per key, per collection. `dated` is sorted by date, so the first hit wins.
        var found: [CollectionID: [String: Date]] = [:]
        for v in dated {
            let p = v.place
            if let region = p.region {
                for id in [CollectionID.us, .canada, .australia] {
                    guard let code = id.regionCountry, p.countryCodes.contains(code),
                          collectionRegionSets[id]!.contains(region) else { continue }
                    let key = USStates.slug(region)
                    if found[id, default: [:]][key] == nil { found[id, default: [:]][key] = v.date }
                }
            }
            for raw in p.countryCodes {
                let code = raw.uppercased()
                guard code != "RU", unMemberSet.contains(code), let continent = Continent.of(countryCode: code),
                      let id = continentCollection[continent] else { continue }
                let key = code.lowercased()
                if found[id, default: [:]][key] == nil { found[id, default: [:]][key] = v.date }
            }
        }
        let rememberedDates = Dictionary(remembered.map { ($0.id, $0.date) }, uniquingKeysWith: min)
        return CollectionID.allCases.map { id in
            let dates = found[id] ?? [:]
            let items = collectionItems(id).map { CollectionItem(key: $0.key, name: $0.name, earnedAt: dates[$0.key], collection: id) }
            var completion: Date?
            if items.allSatisfy({ $0.earnedAt != nil }), let last = items.compactMap(\.earnedAt).max() { completion = last }
            else { completion = rememberedDates["collection.\(id.rawValue).all"] }
            return AwardCollection(collection: id, items: items, completionDate: completion)
        }
    }

    private static let collectionRegionSets: [CollectionID: Set<String>] = [
        .us: USStates.set, .canada: Set(canadaRegions), .australia: Set(australiaRegions)]
    private static let unMemberSet = Set(UNMembers.codes)
    private static let continentCollection: [Continent: CollectionID] = [
        .europe: .europe, .asia: .asia, .africa: .africa, .northAmerica: .northAmerica, .southAmerica: .southAmerica, .oceania: .oceania]

    private static let itemNames: [String: String] = {
        var out: [String: String] = [:]
        for id in CollectionID.allCases { for i in collectionItems(id) { out["\(id.rawValue).\(i.key)"] = i.name } }
        return out
    }()

    /// The English name of an item ("texas" in `.us` is "Texas"); nil for an unknown key.
    static func collectionItemName(_ id: CollectionID, key: String) -> String? { itemNames["\(id.rawValue).\(key)"] }

    /// Every earned medal id (ladder series and collection items and completions): the set the milestone banner diffs.
    static func earnedMedalIDs(visits: [Visit], catalog: Catalog, homeCountry: String,
                               remembered: [RememberedCompletion] = []) -> Set<String> {
        let dated = datedVisits(visits, catalog: catalog, homeCountry: homeCountry)
        var ids = Set(compute(dated: dated, catalog: catalog, homeCountry: homeCountry, remembered: remembered).flatMap(\.earned).map(\.id))
        for c in collections(dated: dated, remembered: remembered) { ids.formUnion(c.earned.map(\.id)) }
        return ids
    }
}

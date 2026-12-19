import Foundation

/// Latitude band of a place, used to pick generic artwork.
enum Climate: String, CaseIterable, Sendable {
    case polar, boreal, temperate, subtropical, tropical

    /// Bands by absolute latitude: <23 tropical, <35 subtropical, <55 temperate, 55...66 boreal (66 inclusive), else polar.
    /// Out-of-range values (including infinities) are polar; NaN is temperate.
    static func climate(latitude: Double) -> Climate {
        if latitude.isNaN { return .temperate }
        let a = abs(latitude)
        if a < 23 { return .tropical }
        if a < 35 { return .subtropical }
        if a < 55 { return .temperate }
        if a <= 66 { return .boreal }
        return .polar
    }

    /// Position from cold to warm.
    fileprivate var order: Int { Climate.allCases.firstIndex(of: self) ?? 2 }
}

extension Place {
    var climate: Climate { Climate.climate(latitude: latitude) }
}

/// A generic artwork pick: art category, climate actually used, and the variant number from the file list.
struct GenericArtChoice: Equatable, Sendable {
    let biome: String
    let climate: Climate
    let variant: Int

    /// Catalog biome (or alias) to art category; nil when no generic art exists for it.
    private static let categories: [String: String] = [
        "forest": "forest", "mountain": "mountain", "desert": "desert", "glacier": "glacier",
        "volcano": "volcano", "city": "city", "cave": "cave", "historic": "historic", "monument": "monument", "lake": "lake", "wetland": "wetland",
        "canyon": "canyon", "river": "canyon", "waterfall": "waterfall",
        "plains": "plains", "grassland": "plains", "savanna": "plains",
        "coast": "coast", "island": "coast", "beach": "coast",
    ]

    /// `available` maps `"<category>_<climate>"` to variant numbers. Uses the exact climate if present,
    /// else the nearest climate that has variants. Ties go to the climate nearer temperate; wanted
    /// temperate with only the two equidistant neighbours available picks the colder one.
    static func pick(biome: String, climate: Climate, placeID: String,
                     available: [String: [Int]]) -> GenericArtChoice? {
        guard let category = categories[biome] else { return nil }
        return pick(category: category, climate: climate, placeID: placeID, available: available)
    }

    /// Art-only categories chosen by a place's catalog subtype (exact, case-sensitive); the biome decides for any other subtype.
    private static let subtypeCategories: [String: String] = [
        "beach": "beach", "ski_resort": "ski", "sacred_site": "sacred", "airport": "airport", "theme_park": "themepark",
        "zoo": "zoo", "garden": "garden", "dive_site": "divesite", "capital": "capital", "city": "metropolis",
        "cave": "cavern", "mountain": "peak", "state_park": "statepark", "provincial_park": "statepark",
        "regional_park": "statepark", "national_recreation_area": "nationalrecreationarea", "skyscraper": "skyscraper",
        "lighthouse": "lighthouse", "castle": "castle", "bridge": "bridge", "archaeological_site": "ruins", "tower": "tower",
        "temple": "temple", "cathedral": "cathedral", "basilica": "basilica", "mosque": "mosque", "gate": "gate",
        "museum": "museum", "historic_town": "historictown", "waterfall": "waterfall",
        "cultural_landscape": "culturallandscape", "industrial_heritage": "industrial",
        "marine_protected_area": "marineprotectedarea", "national_forest": "nationalforest", "national_monument": "nationalmonument",
        "national_preserve": "nationalpreserve", "national_seashore": "nationalseashore", "nature_park": "naturepark",
        "nature_reserve": "naturereserve", "wilderness": "wilderness", "wildlife_refuge": "wildliferefuge", "national_park": "nationalpark",
    ]


    /// Style regions of the generic city art (owner decision 2026-12-18): the first country code of a `city` place selects one of ten
    /// categories, because typical city scenery depends on the country. Files are `<category>_<climate>_<NN>`; a region without a file in
    /// the bundle falls back to `metropolis`. ISO 3166 alpha-2, upper case; every code is in exactly one group. Borderline choices:
    /// Cyprus, Slovenia and Greenland (Danish) go with west Europe; Turkey, the Central Asian republics, Sudan, Mauritania and Western
    /// Sahara go with MENA; Djibouti, Somalia and Eritrea with Africa; North America is only US and CA, so Bermuda, the Falklands,
    /// Saint-Pierre and Miquelon and every Caribbean territory go with Latin America; Hawaii-style US territories (GU, MP, AS) with Oceania.
    static let cityRegionCategories: [String: Set<String>] = [
        "citywesteurope": ["AD", "AT", "AX", "BE", "CH", "CY", "DE", "DK", "ES", "FI", "FO", "FR", "GB", "GG", "GI", "GL", "GR", "HR", "IE", "IM",
                           "IS", "IT", "JE", "LI", "LU", "MC", "MT", "NL", "NO", "PT", "SE", "SI", "SJ", "SM", "VA"],
        "cityeasteurope": ["AL", "AM", "AZ", "BA", "BG", "BY", "CZ", "EE", "GE", "HU", "LT", "LV", "MD", "ME", "MK", "PL", "RO", "RS", "RU", "SK",
                           "UA", "XK"],
        "citynamerica": ["CA", "US"],
        "citylatam": ["AG", "AI", "AR", "AW", "BB", "BL", "BM", "BO", "BQ", "BR", "BS", "BZ", "CL", "CO", "CR", "CU", "CW", "DM", "DO", "EC", "FK",
                      "GD", "GF", "GP", "GS", "GT", "GY", "HN", "HT", "JM", "KN", "KY", "LC", "MF", "MQ", "MS", "MX", "NI", "PA", "PE", "PM", "PR",
                      "PY", "SR", "SV", "SX", "TC", "TT", "UY", "VC", "VE", "VG", "VI"],
        "cityeastasia": ["CN", "HK", "JP", "KP", "KR", "MN", "MO", "TW"],
        "citysoutheastasia": ["BN", "ID", "KH", "LA", "MM", "MY", "PH", "SG", "TH", "TL", "VN"],
        "citysouthasia": ["BD", "BT", "IN", "LK", "MV", "NP", "PK"],
        "citymena": ["AE", "AF", "BH", "DZ", "EG", "EH", "IL", "IQ", "IR", "JO", "KG", "KW", "KZ", "LB", "LY", "MA", "MR", "OM", "PS", "QA", "SA",
                     "SD", "SY", "TJ", "TM", "TN", "TR", "UZ", "YE"],
        "cityafrica": ["AO", "BF", "BI", "BJ", "BW", "CD", "CF", "CG", "CI", "CM", "CV", "DJ", "ER", "ET", "GA", "GH", "GM", "GN", "GQ", "GW", "KE",
                       "KM", "LR", "LS", "MG", "ML", "MU", "MW", "MZ", "NA", "NE", "NG", "RE", "RW", "SC", "SH", "SL", "SN", "SO", "SS", "ST", "SZ",
                       "TD", "TG", "TZ", "UG", "YT", "ZA", "ZM", "ZW"],
        "cityoceania": ["AS", "AU", "CC", "CK", "CX", "FJ", "FM", "GU", "KI", "MH", "MP", "NC", "NF", "NR", "NU", "NZ", "PF", "PG", "PN", "PW", "SB",
                        "TK", "TO", "TV", "VU", "WF", "WS"],
    ]

    private static let cityRegionByCountry: [String: String] = {
        var out: [String: String] = [:]
        for (category, codes) in cityRegionCategories { for code in codes { out[code] = category } }
        return out
    }()

    /// The region category of a country code (exact, case-sensitive), or nil when the country is in no group.
    static func cityCategory(forCountry code: String) -> String? { cityRegionByCountry[code] }

    /// The art category a subtype selects, or nil when the subtype has none (the biome is used then).
    static func category(forSubtype subtype: String) -> String? { subtypeCategories[subtype] }

    /// Every art category the app can select: the biome categories and the subtype ones.
    static var knownCategories: Set<String> {
        Set(categories.values).union(subtypeCategories.values).union(cityRegionCategories.keys)
    }

    /// A mapped subtype uses its own art category (with the place's climate) when `available` has at least one non-empty
    /// entry in it; otherwise, and for every other subtype, the biome's category decides.
    static func pick(for place: Place, available: [String: [Int]]) -> GenericArtChoice? {
        // A city takes its art from the style region of its first country when the bundle has files for it (else `metropolis`, as before).
        if place.subtype == "city", let region = place.countryCodes.first.flatMap(cityCategory(forCountry:)),
           let choice = pick(category: region, climate: place.climate, placeID: place.id, available: available) {
            return choice
        }
        if let category = subtypeCategories[place.subtype],
           let choice = pick(category: category, climate: place.climate, placeID: place.id, available: available) {
            return choice
        }
        return pick(biome: place.biome.rawValue, climate: place.climate, placeID: place.id, available: available)
    }

    private static func pick(category: String, climate: Climate, placeID: String,
                             available: [String: [Int]]) -> GenericArtChoice? {
        var best: (climate: Climate, dist: Int, temperateDist: Int)?
        for c in Climate.allCases {
            guard let list = available["\(category)_\(c.rawValue)"], !list.isEmpty else { continue }
            let cand = (climate: c, dist: abs(c.order - climate.order), temperateDist: abs(c.order - Climate.temperate.order))
            if let b = best {
                if cand.dist > b.dist { continue }
                if cand.dist == b.dist && cand.temperateDist >= b.temperateDist { continue }  // cold-to-warm scan keeps colder on full tie
            }
            best = cand
        }
        guard let chosen = best?.climate, let list = available["\(category)_\(chosen.rawValue)"] else { return nil }
        let index = Int(fnv1a(placeID) % UInt64(list.count))
        return GenericArtChoice(biome: category, climate: chosen, variant: list[index])
    }

    /// The picks for a whole list, in display order: the same category and climate as `pick(for:available:)` for every place, but a
    /// place whose pick equals the one before it takes another variant of its category/climate (deterministic, from the place id), so
    /// neighbours never show the same file when there are two or more variants. A place without generic art (`hasOwnArt`, or no
    /// files) is nil and separates its neighbours. `after` is the choice shown just before the first place (previous page).
    static func pickSequence(for places: [Place], after: GenericArtChoice? = nil, hasOwnArt: (Place) -> Bool = { _ in false },
                             available: [String: [Int]]) -> [GenericArtChoice?] {
        var out: [GenericArtChoice?] = []
        out.reserveCapacity(places.count)
        var previous = after
        for place in places {
            guard !hasOwnArt(place), var choice = pick(for: place, available: available) else {
                out.append(nil)
                previous = nil
                continue
            }
            if choice == previous,
               let list = available["\(choice.biome)_\(choice.climate.rawValue)"], list.count > 1 {
                let start = Int(fnv1a(place.id) % UInt64(list.count))
                for offset in 0..<list.count {
                    let variant = list[(start + offset) % list.count]
                    if variant != choice.variant {
                        choice = GenericArtChoice(biome: choice.biome, climate: choice.climate, variant: variant)
                        break
                    }
                }
            }
            out.append(choice)
            previous = choice
        }
        return out
    }

    /// FNV-1a 64-bit over UTF-8 bytes. Stable across launches (never Swift's `Hasher`).
    static func fnv1a(_ s: String) -> UInt64 {
        var h: UInt64 = 14695981039346656037
        for b in s.utf8 { h = (h ^ UInt64(b)) &* 1099511628211 }
        return h
    }
}

/// Parses generic artwork file names `<biome>_<climate>_<NN>.png|heic` (variant 1...99, one or two digits).
struct GenericArtName: Equatable, Sendable {
    let biome: String
    let climate: Climate
    let variant: Int

    static func parse(_ name: String) -> GenericArtName? {
        guard let dot = name.lastIndex(of: ".") else { return nil }
        let ext = name[name.index(after: dot)...].lowercased()
        guard ext == "png" || ext == "heic" else { return nil }
        let parts = name[..<dot].split(separator: "_", omittingEmptySubsequences: false)
        guard parts.count == 3, !parts[0].isEmpty, let climate = Climate(rawValue: String(parts[1])) else { return nil }
        let digits = parts[2].utf8
        guard (1...2).contains(digits.count), digits.allSatisfy({ $0 >= 48 && $0 <= 57 }),
              let v = Int(parts[2]), v >= 1 else { return nil }
        return GenericArtName(biome: String(parts[0]), climate: climate, variant: v)
    }
}

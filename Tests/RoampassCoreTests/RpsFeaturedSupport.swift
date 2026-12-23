import Foundation
@testable import RoampassCore

/// The AI opinion flag as data (`ai_featured`; nil counts as false). Since 2026-12-23 no screen uses it: `Place.isFeatured` is the
/// `rps_featured` flag. Data tests that pin the AI data itself (catalog.json) read it through this.
extension Place {
    var aiIsFeatured: Bool { aiFeatured ?? false }
}

extension Place {
    /// The same place with another featured flag (every other field copied).
    func withFeatured(_ featured: Bool) -> Place {
        Place(id: id, name: name, countryCodes: countryCodes, kind: kind, subtype: subtype, biome: biome, latitude: latitude,
              longitude: longitude, retired: retired, region: region, popularity: popularity, regions: regions, isFeatured: featured,
              interests: interests, regionCountries: regionCountries, opinions: opinions, aiFeatured: aiFeatured, aiRating: aiRating,
              aiConfidence: aiConfidence, needsReview: needsReview, countryOnly: countryOnly, umbrella: umbrella, films: films,
              filmYears: filmYears, city: city, rps: rps)
    }
}

extension Catalog {
    /// The catalog as the AI opinion flag saw it: every place featured exactly when `ai_featured` is true. Used by the tests of the
    /// owner's 2026-12-23 catalog packages (classification, visibility digests, CSV rows), which were written against that flag and
    /// check classification logic, not what "featured" means. The real featured status is `rps_featured` (see RpsFeatured*Tests).
    var aiFeaturedView: Catalog {
        Catalog(places: places.map { $0.withFeatured($0.aiIsFeatured) }, countries: countries, aliases: aliases)
    }
}

/// The bundled database (the source of `rps_featured` and of the ratings), opened once per process.
enum BundledRpsCatalog {
    static let url = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Roampass/Resources/roampass.sqlite")
    private static let result = Result { try Catalog(databaseAt: url) }
    static func load() throws -> Catalog { try result.get() }

    /// The best score of a place over its four contexts (worldwide, country, interest, country + interest); nil when it has no rating row.
    static func best(_ p: Place) -> Double? {
        guard let r = p.rps else { return nil }
        let all = [r.global].compactMap { $0 } + Array(r.country.values) + Array(r.interest.values) + r.countryInterest.values.flatMap { Array($0.values) }
        return all.max()
    }

    /// `rps_progress_threshold` (owner decision 2026-12-23), inclusive.
    static let threshold = 7.0
    static func isRpsFeatured(_ p: Place) -> Bool { (best(p) ?? -1) >= threshold }
}

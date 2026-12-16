import Foundation

/// The area table of the check-in matcher (`CheckInMatcher(areasKm2:)`), built from the details store.
enum CheckInAreas {
    /// placeID -> `areaSquareKm` for the requested ids whose details have a positive, finite area. Unknown ids, missing areas and
    /// zero, negative, NaN or infinite areas are left out; duplicate ids are harmless. Only the requested rows are read.
    static func table(from catalog: DetailsCatalog, placeIDs: [String]) -> [String: Double] {
        var out: [String: Double] = [:]
        for id in placeIDs where out[id] == nil {
            if let a = catalog.details(for: id)?.areaSquareKm, a.isFinite, a > 0 { out[id] = a }
        }
        return out
    }
}

import Foundation
import SwiftData

/// Stored visit. CloudKit-compatible: no unique constraints, every property defaulted.
@Model
final class VisitEntity {
    var id: UUID = UUID()
    var placeID: String = ""
    var visitedAt: Date? = nil
    var note: String = ""
    var inscription: String = ""
    var stampSeed: Int = 0
    var createdAt: Date = Date()
    var updatedAt: Date = Date()
    /// Additive optional CloudKit field: when the visit was created by an on-site check-in.
    var checkedInAt: Date? = nil

    init() {}

    convenience init(visit: Visit) {
        self.init()
        id = visit.id
        placeID = visit.placeID
        visitedAt = visit.visitedAt
        note = visit.note
        inscription = visit.inscription
        stampSeed = visit.stampSeed
        createdAt = visit.createdAt
        updatedAt = visit.updatedAt
        checkedInAt = visit.checkedInAt
    }

    var visit: Visit {
        Visit(id: id, placeID: placeID, visitedAt: visitedAt, note: note, inscription: inscription,
              stampSeed: stampSeed, createdAt: createdAt, updatedAt: updatedAt, checkedInAt: checkedInAt)
    }
}

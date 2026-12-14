import Foundation
import Observation
import SwiftData

/// Visit operations on top of a SwiftData context. Reads go through `@Query` + `VisitResolver` in views.
/// Failures are published in `lastError` (shown as an alert by the root view), never swallowed.
@MainActor
@Observable
final class VisitStore {
    @ObservationIgnored let context: ModelContext
    var lastError: String?

    init(context: ModelContext) { self.context = context }

    private func fetch(_ descriptor: FetchDescriptor<VisitEntity>) -> [VisitEntity] {
        do { return try context.fetch(descriptor) } catch {
            lastError = "Could not read your visits: \(error.localizedDescription)"
            return []
        }
    }

    private func save() {
        do { try context.save() } catch {
            lastError = "Could not save your visits: \(error.localizedDescription)"
            context.rollback()
        }
    }

    private func entities(for placeID: String) -> [VisitEntity] {
        fetch(FetchDescriptor<VisitEntity>(predicate: #Predicate { $0.placeID == placeID },
                                           sortBy: [SortDescriptor(\.createdAt), SortDescriptor(\.id)]))
    }

    /// Marks a place visited. `date` nil means "date unknown". An existing visit is kept.
    /// Place ids with a visit right now, read from the store (for callers that do not hold the full visit list).
    func visitedPlaceIDs() -> Set<String> {
        Set(VisitResolver.resolve(fetch(FetchDescriptor<VisitEntity>()).map(\.visit)).map(\.placeID))
    }

    /// Place ids whose visit has a check-in time right now.
    func checkedInPlaceIDs() -> Set<String> {
        Set(VisitResolver.resolve(fetch(FetchDescriptor<VisitEntity>()).map(\.visit)).filter { $0.checkedInAt != nil }.map(\.placeID))
    }

    func markVisited(placeID: String, date: Date? = Date()) {
        guard entities(for: placeID).isEmpty else { return }
        let now = Date()
        let visit = Visit(id: UUID(), placeID: placeID, visitedAt: date, note: "", inscription: "",
                          stampSeed: Int.random(in: 0..<1_000_000), createdAt: now, updatedAt: now)
        context.insert(VisitEntity(visit: visit))
        save()
    }

    /// Records an on-site check-in: creates the visit (today) when there is none, and stamps `checkedInAt` with now.
    /// An existing check-in time is kept (the earliest wins), and an existing visit date is never changed.
    func checkIn(placeID: String, now: Date = Date()) {
        if entities(for: placeID).isEmpty {
            let visit = Visit(id: UUID(), placeID: placeID, visitedAt: now, note: "", inscription: "",
                              stampSeed: Int.random(in: 0..<1_000_000), createdAt: now, updatedAt: now, checkedInAt: now)
            context.insert(VisitEntity(visit: visit))
            save()
        } else {
            edit(placeID: placeID) { if $0.checkedInAt == nil { $0.checkedInAt = now } }
        }
    }

    /// Deletes every visit of the place.
    func unmark(placeID: String) {
        for e in entities(for: placeID) { context.delete(e) }
        save()
    }

    /// Edits the primary visit. Duplicates are merged first so a later merge cannot revert the edit.
    private func edit(placeID: String, _ change: (VisitEntity) -> Void) {
        cleanupDuplicates()
        guard let primary = entities(for: placeID).first else { return }
        change(primary)
        primary.updatedAt = Date()
        save()
    }

    func setDate(placeID: String, to date: Date?) { edit(placeID: placeID) { $0.visitedAt = date } }
    func setNote(placeID: String, to note: String) { edit(placeID: placeID) { $0.note = note } }
    func setInscription(placeID: String, to text: String) {
        edit(placeID: placeID) { $0.inscription = Inscription.normalize(text) }
    }

    /// Merges duplicates (possible after sync) into the primary visit, then deletes the others.
    func cleanupDuplicates() {
        let all = fetch(FetchDescriptor<VisitEntity>())
        let visits = all.map(\.visit)
        let duplicates = Set(VisitResolver.duplicateIDs(in: visits))
        guard !duplicates.isEmpty else { return }
        let merged = Dictionary(uniqueKeysWithValues: VisitResolver.resolve(visits).map { ($0.id, $0) })
        for e in all {
            if duplicates.contains(e.id) { context.delete(e) }
            else if let m = merged[e.id] {
                e.visitedAt = m.visitedAt; e.checkedInAt = m.checkedInAt; e.note = m.note; e.inscription = m.inscription
            }
        }
        save()
    }
}

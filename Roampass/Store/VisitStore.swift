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
    /// Set once the catalog is loaded: marks write the kept id of a place and every read or edit covers the place's aliases too.
    @ObservationIgnored var catalog: Catalog?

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

    private func canonical(_ placeID: String) -> String { catalog?.canonicalID(placeID) ?? placeID }

    /// The kept id and every alias of it: the ids a visit of the place may be stored under.
    private func storedIDs(for placeID: String) -> [String] {
        let key = canonical(placeID)
        guard let catalog, !catalog.aliases.isEmpty else { return [key] }
        return [key] + catalog.aliases.keys.filter { catalog.canonicalID($0) == key && $0 != key }.sorted()
    }

    private func entities(for placeID: String) -> [VisitEntity] {
        let ids = storedIDs(for: placeID)
        return fetch(FetchDescriptor<VisitEntity>(predicate: #Predicate { ids.contains($0.placeID) },
                                           sortBy: [SortDescriptor(\.createdAt), SortDescriptor(\.id)]))
    }

    /// Marks a place visited. `date` nil means "date unknown". An existing visit is kept.
    /// Place ids with a visit right now, read from the store (for callers that do not hold the full visit list).
    func visitedPlaceIDs() -> Set<String> {
        Set(resolved().map(\.placeID))
    }

    /// Place ids whose visit has a check-in time right now.
    func checkedInPlaceIDs() -> Set<String> {
        Set(resolved().filter { $0.checkedInAt != nil }.map(\.placeID))
    }

    private func resolved() -> [Visit] {
        let visits = fetch(FetchDescriptor<VisitEntity>()).map(\.visit)
        return catalog.map { VisitResolver.resolve(visits, catalog: $0) } ?? VisitResolver.resolve(visits)
    }

    func markVisited(placeID: String, date: Date? = Date()) {
        guard entities(for: placeID).isEmpty else { return }
        let now = Date()
        let visit = Visit(id: UUID(), placeID: canonical(placeID), visitedAt: date, note: "", inscription: "",
                          stampSeed: Int.random(in: 0..<1_000_000), createdAt: now, updatedAt: now)
        context.insert(VisitEntity(visit: visit))
        save()
    }

    /// Records an on-site check-in: creates the visit (today) when there is none, and stamps `checkedInAt` with now.
    /// An existing check-in time is kept (the earliest wins), and an existing visit date is never changed.
    func checkIn(placeID: String, now: Date = Date()) {
        if entities(for: placeID).isEmpty {
            let visit = Visit(id: UUID(), placeID: canonical(placeID), visitedAt: now, note: "", inscription: "",
                              stampSeed: Int.random(in: 0..<1_000_000), createdAt: now, updatedAt: now, checkedInAt: now)
            context.insert(VisitEntity(visit: visit))
            save()
        } else {
            edit(placeID: placeID) { if $0.checkedInAt == nil { $0.checkedInAt = now } }
        }
    }

    /// Deletes every visit of the place, stored under its kept id or any alias (the only deletion an alias ever causes).
    func unmark(placeID: String) {
        for e in entities(for: placeID) { context.delete(e) }
        save()
    }

    /// Edits the place's visit. Same-id duplicates are merged first so a later merge cannot revert the edit; when rows are
    /// stored under both the kept id and an alias (never merged or deleted), the change applies to every row, so the read-time
    /// merge shows it.
    private func edit(placeID: String, _ change: (VisitEntity) -> Void) {
        cleanupDuplicates()
        let rows = entities(for: placeID)
        guard !rows.isEmpty else { return }
        let now = Date()
        for row in rows { change(row); row.updatedAt = now }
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

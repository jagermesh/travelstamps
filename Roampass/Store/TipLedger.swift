import Foundation
import Observation

/// The tips the user left: transaction id, date and product id only (no price, no account). Kept in UserDefaults and mirrored
/// to iCloud key-value storage (the same pattern as `AppSettings`; union of ids on merge); no CloudKit schema change.
@MainActor @Observable
final class TipLedger {
    private static let key = "tips.ledger.v1"

    private struct Stored: Codable { let id: String; let date: Double; let tierID: String }

    private(set) var tips: [TipRecord] = []
    @ObservationIgnored private var observer: NSObjectProtocol?

    /// True once at least one tip exists, and for good.
    var isSupporter: Bool { ActivityJournal.isSupporter(tips) }

    init() {
        let remoteRaw = KeyValueMirror.string(forKey: Self.key)
        tips = Self.merge(Self.decode(UserDefaults.standard.string(forKey: Self.key)), Self.decode(remoteRaw))
        KeyValueMirror.synchronize()
        // Never overwrite a non-empty iCloud copy with an empty list (this device may start before the key-value sync):
        // write only a non-empty merge that the remote copy does not already hold.
        if !tips.isEmpty, Self.ids(Self.decode(remoteRaw)) != Set(tips.map(\.id)) { persist() }
        observer = NotificationCenter.default.addObserver(
            forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                let remote = Self.decode(KeyValueMirror.string(forKey: Self.key))
                let merged = Self.merge(self.tips, remote)
                let changed = merged != self.tips
                if changed { self.tips = merged }
                // Re-persist when the remote copy lacks a local id.
                if changed || !Set(merged.map(\.id)).isSubset(of: Self.ids(remote)) { self.persist() }
            }
        }
    }

    private static func ids(_ tips: [TipRecord]) -> Set<String> { Set(tips.map(\.id)) }

    /// Adds a tip once: a known transaction id (a replay) changes nothing.
    func add(_ record: TipRecord) {
        guard !tips.contains(where: { $0.id == record.id }) else { return }
        tips.append(record)
        tips.sort { $0.date != $1.date ? $0.date < $1.date : $0.id < $1.id }
        persist()
    }

    private func persist() {
        guard let raw = Self.encode(tips) else { return }
        UserDefaults.standard.set(raw, forKey: Self.key)
        KeyValueMirror.set(raw, forKey: Self.key)
    }

    /// Union by id; the first list wins on a clash.
    private static func merge(_ a: [TipRecord], _ b: [TipRecord]) -> [TipRecord] {
        var seen = Set<String>(), out: [TipRecord] = []
        for t in a + b where seen.insert(t.id).inserted { out.append(t) }
        return out.sorted { $0.date != $1.date ? $0.date < $1.date : $0.id < $1.id }
    }

    private static func encode(_ tips: [TipRecord]) -> String? {
        let stored = tips.map { Stored(id: $0.id, date: $0.date.timeIntervalSince1970, tierID: $0.tierID) }
        return (try? JSONEncoder().encode(stored)).flatMap { String(data: $0, encoding: .utf8) }
    }

    private static func decode(_ raw: String?) -> [TipRecord] {
        guard let raw, let data = raw.data(using: .utf8), let stored = try? JSONDecoder().decode([Stored].self, from: data) else { return [] }
        return stored.map { TipRecord(id: $0.id, date: Date(timeIntervalSince1970: $0.date), tierID: $0.tierID) }
    }
}

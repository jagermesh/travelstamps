import Foundation
import Observation

/// The completion medals the user has earned once (id and date only), so they never disappear when the catalog grows. Kept in
/// UserDefaults and mirrored to iCloud key-value storage through `KeyValueMirror` (off in a DEBUG demo run); union of ids,
/// earliest date, on merge. No CloudKit schema change, no visit data.
@MainActor @Observable
final class CompletionLedger {
    private static let key = "completions.ledger.v1"
    private struct Stored: Codable { let id: String; let date: Double }

    private(set) var items: [RememberedCompletion] = []
    @ObservationIgnored private var observer: NSObjectProtocol?

    init() {
        let remoteRaw = KeyValueMirror.string(forKey: Self.key)
        items = RememberedCompletion.merged(Self.decode(UserDefaults.standard.string(forKey: Self.key)), Self.decode(remoteRaw))
        KeyValueMirror.synchronize()
        // Never overwrite a non-empty iCloud copy with an empty list: write only a non-empty merge the remote copy lacks.
        if !items.isEmpty, items != Self.decode(remoteRaw) { persist() }
        observer = NotificationCenter.default.addObserver(
            forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                let remote = Self.decode(KeyValueMirror.string(forKey: Self.key))
                let merged = RememberedCompletion.merged(self.items, remote)
                let changed = merged != self.items
                if changed { self.items = merged }
                // Re-persist when the remote copy lacks a local id or holds a later date for one.
                if changed || merged != remote { if !merged.isEmpty { self.persist() } }
            }
        }
    }

    /// Remembers newly earned completions (union, earliest date). Does nothing in a DEBUG demo run (the mirror is off) and for
    /// an empty list.
    func remember(_ newly: [RememberedCompletion]) {
        guard KeyValueMirror.isEnabled, !newly.isEmpty else { return }
        let merged = RememberedCompletion.merged(items, newly)
        guard merged != items else { return }
        items = merged
        persist()
    }

    private func persist() {
        guard !items.isEmpty, let data = try? JSONEncoder().encode(items.map { Stored(id: $0.id, date: $0.date.timeIntervalSince1970) }),
              let raw = String(data: data, encoding: .utf8) else { return }
        UserDefaults.standard.set(raw, forKey: Self.key)
        KeyValueMirror.set(raw, forKey: Self.key)
    }

    private static func decode(_ raw: String?) -> [RememberedCompletion] {
        guard let raw, let data = raw.data(using: .utf8), let stored = try? JSONDecoder().decode([Stored].self, from: data) else { return [] }
        return RememberedCompletion.merged(stored.map { RememberedCompletion(id: $0.id, date: Date(timeIntervalSince1970: $0.date)) }, [])
    }
}

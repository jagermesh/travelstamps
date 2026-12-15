import Foundation

/// The iCloud key-value mirror of the small stores (`AppSettings`, `TipLedger`). In a DEBUG demo run (`-RoampassDemo YES`) the
/// mirror is off: nothing is read from or written to iCloud, so the demo data can never reach a real account.
enum KeyValueMirror {
    static var isEnabled: Bool {
        #if DEBUG
        return !DemoData.isRequested
        #else
        return true
        #endif
    }

    static func string(forKey key: String) -> String? {
        isEnabled ? NSUbiquitousKeyValueStore.default.string(forKey: key) : nil
    }

    static func set(_ value: String, forKey key: String) {
        if isEnabled { NSUbiquitousKeyValueStore.default.set(value, forKey: key) }
    }

    static func synchronize() {
        if isEnabled { NSUbiquitousKeyValueStore.default.synchronize() }
    }
}

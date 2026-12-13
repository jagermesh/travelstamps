import Foundation
import Observation

/// App-wide settings. Home country lives in iCloud key-value storage (local fallback);
/// the Home/Global scope is persisted with `@AppStorage(AppSettings.scopeKey)` by every screen.
@MainActor
@Observable
final class AppSettings {
    static let scopeKey = "scope"
    private static let homeKey = "homeCountry"

    private(set) var storedHome: String?
    var persistence: PersistenceMode = .localDevice
    @ObservationIgnored private var observer: NSObjectProtocol?

    init() {
        let kv = NSUbiquitousKeyValueStore.default
        storedHome = kv.string(forKey: Self.homeKey) ?? UserDefaults.standard.string(forKey: Self.homeKey)
        kv.synchronize()
        observer = NotificationCenter.default.addObserver(
            forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                if let value = NSUbiquitousKeyValueStore.default.string(forKey: Self.homeKey) { self?.storedHome = value }
            }
        }
    }

    /// Stored choice if the catalog knows it, else the device-region default.
    func homeCountry(in catalog: Catalog) -> String {
        if let code = storedHome, catalog.profile(for: code) != nil { return code }
        return HomeCountry.defaultCode(regionIdentifier: Locale.current.region?.identifier, catalog: catalog)
    }

    func setHomeCountry(_ code: String) {
        storedHome = code
        UserDefaults.standard.set(code, forKey: Self.homeKey)
        NSUbiquitousKeyValueStore.default.set(code, forKey: Self.homeKey)
    }
}

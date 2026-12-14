import Foundation
import Observation
import CloudKit

/// App-wide settings. Home country lives in iCloud key-value storage (local fallback);
/// the Home/Global scope is persisted with `@AppStorage(AppSettings.scopeKey)` by every screen.
@MainActor
@Observable
final class AppSettings {
    static let scopeKey = "scope"
    private static let homeKey = "homeCountry"

    private(set) var storedHome: String?
    var persistence: PersistenceMode = .localDevice
    /// Why CloudKit was not used (nil when it is). Diagnostic text for Settings.
    var fallbackReason: String?
    /// The user's iCloud account state for the Settings message; nil until `refreshAccountStatus()` finishes.
    var accountStatus: String?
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

    /// Asks CloudKit about the user's own iCloud account. Only used for the Settings message; off the launch path.
    func refreshAccountStatus() async {
        // CKContainer raises an exception in a process without the CloudKit entitlement (unsigned builds), so it is
        // only asked once the CloudKit-backed store has been created, which proves the entitlement is present.
        guard persistence == .cloudKit else {
            accountStatus = FileManager.default.ubiquityIdentityToken == nil ? "no account" : "not checked"
            return
        }
        do {
            let status = try await CKContainer(identifier: PersistenceFactory.containerID).accountStatus()
            switch status {
            case .available: accountStatus = "available"
            case .restricted: accountStatus = "restricted"
            case .noAccount: accountStatus = "no account"
            default: accountStatus = "could not determine"
            }
        } catch {
            accountStatus = "could not determine"
        }
    }
}

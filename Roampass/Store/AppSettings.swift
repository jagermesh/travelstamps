import Foundation
import Observation
import CloudKit

/// What the place lists cover: the Home country, the whole world, or one specific country.
enum ScopeChoice: Hashable, Sendable {
    case home, worldwide
    case country(String)

    var stored: String {
        switch self {
        case .home: return "home"
        case .worldwide: return "worldwide"
        case .country(let code): return "country:\(code)"
        }
    }
    init(stored: String?) {
        switch stored {
        case "worldwide", "global": self = .worldwide
        case let s? where s.hasPrefix("country:"): self = .country(String(s.dropFirst(8)))
        default: self = .home
        }
    }
}

/// App-wide settings. Home country lives in iCloud key-value storage (local fallback);
/// the Home/Global scope is persisted with `@AppStorage(AppSettings.scopeKey)` by every screen.
@MainActor
@Observable
final class AppSettings {
    static let scopeKey = "scope"
    private static let homeKey = "homeCountry"
    private static let groupsKey = "enabledGroups"   // the old "interests" key is ignored (no released users)
    private static let scopeChoiceKey = "scopeChoice"
    private static let recentKey = "recentCountries"

    private(set) var storedHome: String?
    /// The look of the badges (Enamel by default). Same pattern as the Home country: iCloud key-value storage with a local
    /// fallback; a plain string, not part of the SwiftData / CloudKit schema. An unknown stored value means the default.
    private(set) var badgeStyle: BadgeStyle = .default
    /// Groups the user wants in lists, rings and awards (any of the 22 groups; first launch: national parks, landmarks and iconic cities only).
    /// Kept like the home country in iCloud key-value storage with a local fallback, as a comma-separated
    /// string (an empty string means all off): not part of the SwiftData / CloudKit schema.
    private(set) var enabledGroups: Set<PlaceGroup> = AppSettings.defaultGroups
    static let defaultGroups: Set<PlaceGroup> = [.nationalParks, .landmarks, .cities]
    /// The enabled interest groups, as the Core queries take them.
    var interests: Set<Interest> { Set(enabledGroups.compactMap(\.interest)) }
    /// The base groups switched off, as the Core queries take them.
    var hiddenBase: Set<PlaceGroup> { Set(PlaceGroup.baseGroups).subtracting(enabledGroups) }
    /// The shared place scope of Journey, Explore, Awards and the map. Device-local (UserDefaults); a stored legacy
    /// "scope" value (home / global) is migrated on first read.
    private(set) var scopeChoice: ScopeChoice = .home
    /// The last three other countries picked, newest first (device-local, never includes Home).
    private(set) var recentCountries: [String] = []
    var persistence: PersistenceMode = .localDevice
    /// Why CloudKit was not used (nil when it is). Diagnostic text for Settings.
    var fallbackReason: String?
    /// The user's iCloud account state for the Settings message; nil until `refreshAccountStatus()` finishes.
    var accountStatus: String?
    @ObservationIgnored private var observer: NSObjectProtocol?
    /// Told which setting changed through iCloud (the app wires it to the Explore diagnostics log; the store knows nothing of the UI).
    @ObservationIgnored var externalChangeLog: ((String) -> Void)?

    init() {
        storedHome = KeyValueMirror.string(forKey: Self.homeKey) ?? UserDefaults.standard.string(forKey: Self.homeKey)
        if let raw = KeyValueMirror.string(forKey: Self.groupsKey) ?? UserDefaults.standard.string(forKey: Self.groupsKey) { enabledGroups = Self.parse(raw) }
        badgeStyle = BadgeStyle(stored: KeyValueMirror.string(forKey: BadgeStyle.storageKey) ?? UserDefaults.standard.string(forKey: BadgeStyle.storageKey))
        let defaults = UserDefaults.standard
        scopeChoice = ScopeChoice(stored: defaults.string(forKey: Self.scopeChoiceKey) ?? defaults.string(forKey: "scope"))
        recentCountries = (defaults.string(forKey: Self.recentKey) ?? "").split(separator: ",").map(String.init)
        KeyValueMirror.synchronize()
        observer = NotificationCenter.default.addObserver(
            forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                // Assign only a value that really differs: an equal re-assignment still invalidates every observer.
                guard let self else { return }
                if let value = KeyValueMirror.string(forKey: Self.homeKey), value != self.storedHome {
                    self.externalChangeLog?("home")
                    self.storedHome = value
                }
                if let value = KeyValueMirror.string(forKey: Self.groupsKey) {
                    let groups = Self.parse(value)
                    if groups != self.enabledGroups {
                        self.externalChangeLog?("groups")
                        self.enabledGroups = groups
                    }
                }
                if let value = KeyValueMirror.string(forKey: BadgeStyle.storageKey) {
                    let style = BadgeStyle(stored: value)
                    if style != self.badgeStyle { self.badgeStyle = style }
                }
            }
        }
    }

    private static func parse(_ raw: String) -> Set<PlaceGroup> {
        // The retired "worldHeritage" base group became the `unesco` interest: an old stored value keeps it switched on.
        Set(raw.split(separator: ",").compactMap { PlaceGroup(rawValue: $0 == "worldHeritage" ? "unesco" : String($0)) })
    }

    /// Picks the badge look; it applies at once everywhere. Nothing else is touched (award ids, visits and iCloud data stay).
    func setBadgeStyle(_ style: BadgeStyle) {
        badgeStyle = style
        UserDefaults.standard.set(style.rawValue, forKey: BadgeStyle.storageKey)
        KeyValueMirror.set(style.rawValue, forKey: BadgeStyle.storageKey)
    }

    /// Switches one group on or off. Visits are never touched; only what the lists and awards show changes.
    func setGroup(_ group: PlaceGroup, enabled: Bool) {
        if enabled { enabledGroups.insert(group) } else { enabledGroups.remove(group) }
        let raw = PlaceGroup.allCases.filter { enabledGroups.contains($0) }.map(\.rawValue).joined(separator: ",")
        UserDefaults.standard.set(raw, forKey: Self.groupsKey)
        KeyValueMirror.set(raw, forKey: Self.groupsKey)
    }

    /// Sets every group at once (Select all, Reset to defaults). Visits are never touched.
    func setGroups(_ groups: Set<PlaceGroup>) {
        enabledGroups = groups
        let raw = PlaceGroup.allCases.filter { groups.contains($0) }.map(\.rawValue).joined(separator: ",")
        UserDefaults.standard.set(raw, forKey: Self.groupsKey)
        KeyValueMirror.set(raw, forKey: Self.groupsKey)
    }

    /// Picks a scope. A country becomes the newest recent (deduplicated, at most 3; Home is never a recent).
    func setScope(_ choice: ScopeChoice, catalog: Catalog) {
        let home = homeCountry(in: catalog)
        var choice = choice
        if case .country(let code) = choice {
            if code == home { choice = .home } else {
                recentCountries = Array(([code] + recentCountries.filter { $0 != code }).prefix(3))
                UserDefaults.standard.set(recentCountries.joined(separator: ","), forKey: Self.recentKey)
            }
        }
        scopeChoice = choice
        UserDefaults.standard.set(choice.stored, forKey: Self.scopeChoiceKey)
    }

    /// The choice as the `(scope, homeCountry)` pair every query takes. An unknown country falls back to Home.
    func scopeTarget(in catalog: Catalog) -> (scope: Scope, home: String) {
        let home = homeCountry(in: catalog)
        switch scopeChoice {
        case .home: return (.home, home)
        case .worldwide: return (.global, home)
        case .country(let code): return catalog.profile(for: code) != nil ? (.home, code) : (.home, home)
        }
    }

    /// The country a list card or row names under a place: the country picked in the scope switcher when the place lists
    /// it (a place of several countries shows the filtered one), else Home as before. Display only; filtering is unchanged.
    func displayHome(for place: Place, in catalog: Catalog) -> String {
        let home = homeCountry(in: catalog)
        if case .country(let code) = scopeChoice, catalog.profile(for: code) != nil, place.countryCodes.contains(code) { return code }
        return home
    }

    /// Recent countries that still exist in the catalog and are not Home.
    func recents(in catalog: Catalog) -> [String] {
        let home = homeCountry(in: catalog)
        return recentCountries.filter { $0 != home && catalog.profile(for: $0) != nil }
    }

    /// Stored choice if the catalog knows it, else the device-region default.
    func homeCountry(in catalog: Catalog) -> String {
        if let code = storedHome, catalog.profile(for: code) != nil { return code }
        return HomeCountry.defaultCode(regionIdentifier: Locale.current.region?.identifier, catalog: catalog)
    }

    func setHomeCountry(_ code: String) {
        recentCountries.removeAll { $0 == code }
        if scopeChoice == .country(code) { scopeChoice = .home; UserDefaults.standard.set("home", forKey: Self.scopeChoiceKey) }
        storedHome = code
        UserDefaults.standard.set(code, forKey: Self.homeKey)
        KeyValueMirror.set(code, forKey: Self.homeKey)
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

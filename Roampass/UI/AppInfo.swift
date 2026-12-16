import Foundation

/// App-wide constants that come from outside the code.
enum AppInfo {
    /// The App Store page of Roampass, added to share captions. Nil until the owner supplies the link (no Apple ID is invented);
    /// with nil the caption has no URL.
    static let appStoreURL: URL? = nil
}

import SwiftUI
import SafariServices

/// `SFSafariViewController` for a full-height sheet: the system-provided, out-of-process browser (the only in-app web content of the
/// app). Our code makes no request and injects nothing; the system Done button and a pull-down dismiss it. Reader mode is off.
struct SafariSheet: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> SFSafariViewController {
        let config = SFSafariViewController.Configuration()
        config.entersReaderIfAvailable = false
        let controller = SFSafariViewController(url: url, configuration: config)
        controller.preferredControlTintColor = UIColor(Theme.accent)
        controller.preferredBarTintColor = UIColor(Theme.canvas)
        return controller
    }

    func updateUIViewController(_ controller: SFSafariViewController, context: Context) {}
}

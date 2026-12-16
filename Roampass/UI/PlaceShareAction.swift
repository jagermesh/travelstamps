import SwiftUI
import ImageIO
import LinkPresentation

/// The one share sheet of the app (`SharePresenter`): a standard UIActivityViewController with the card as a real UIImage and the caption as a separate
/// text item. The image source gives every target (Messages, Mail, Instagram, Facebook, WhatsApp, Telegram, Save Image, Copy, AirDrop)
/// the picture plus a link preview (title and the card as thumbnail); the caption source gives text only to targets that accept it
/// (not to Instagram, TikTok or Save Image). Local only: no network, no analytics, no URL schemes, no third-party SDK.
enum SharePresenter {
    /// Presents a UIActivityViewController from the top-most view controller. It must be presented modally by UIKit: embedding the
    /// controller as the content of a SwiftUI sheet is unsupported, and on a device the share extensions (Instagram, WhatsApp,
    /// Facebook, Telegram...) then fail to load, leaving only the built-in actions such as Print.
    @MainActor
    static func present(_ items: PlaceShareItems) {
        guard let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first(where: { $0.activationState == .foregroundActive })
                ?? UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first,
              var top = (scene.windows.first(where: \.isKeyWindow) ?? scene.windows.first)?.rootViewController
        else { return }
        while let next = top.presentedViewController, !next.isBeingDismissed { top = next }
        let controller = UIActivityViewController(activityItems: [ShareImageSource(image: items.image, title: items.title),
                                                                  ShareCaptionSource(text: items.caption)], applicationActivities: nil)
        controller.excludedActivityTypes = nil
        if let popover = controller.popoverPresentationController {
            popover.sourceView = top.view
            popover.sourceRect = CGRect(x: top.view.bounds.midX, y: top.view.bounds.maxY - 80, width: 1, height: 1)
        }
        top.present(controller, animated: true)
    }
}

/// What a share sheet shows: the rendered card (a real image), the caption and the title for the link preview.
struct PlaceShareItems: Identifiable {
    let id = UUID()
    let image: UIImage
    let caption: String
    var title: String = "Roampass"
}

/// Supplies the card image to every activity and its preview (LinkPresentation metadata with the card as thumbnail).
final class ShareImageSource: NSObject, UIActivityItemSource {
    private let image: UIImage
    private let title: String
    init(image: UIImage, title: String) { self.image = image; self.title = title }

    func activityViewControllerPlaceholderItem(_ activityViewController: UIActivityViewController) -> Any { image }
    func activityViewController(_ activityViewController: UIActivityViewController, itemForActivityType activityType: UIActivity.ActivityType?) -> Any? { image }
    func activityViewController(_ activityViewController: UIActivityViewController, subjectForActivityType activityType: UIActivity.ActivityType?) -> String { title }
    func activityViewControllerLinkMetadata(_ activityViewController: UIActivityViewController) -> LPLinkMetadata? {
        let metadata = LPLinkMetadata()
        metadata.title = title
        let provider = NSItemProvider(object: image)
        metadata.imageProvider = provider
        metadata.iconProvider = provider
        return metadata
    }
}

/// Supplies the caption as text, but not to targets that take only a picture.
final class ShareCaptionSource: NSObject, UIActivityItemSource {
    private let text: String
    init(text: String) { self.text = text }

    private static let imageOnly: Set<String> = ["instagram", "tiktok"]

    func activityViewControllerPlaceholderItem(_ activityViewController: UIActivityViewController) -> Any { text }
    func activityViewController(_ activityViewController: UIActivityViewController, itemForActivityType activityType: UIActivity.ActivityType?) -> Any? {
        guard let type = activityType else { return text }
        if type == .saveToCameraRoll || type == .assignToContact { return nil }
        let raw = type.rawValue.lowercased()
        if Self.imageOnly.contains(where: { raw.contains($0) }) { return nil }
        return text
    }
}

enum PlaceShareRenderer {
    /// Builds the card from the place and its details record, renders it at 1080 x 1350 px (scale 1) into a temporary PNG. Local only.
    @MainActor
    static func render(place: Place, details: PlaceDetails?, location: String, pictureURL: URL?, format: ShareCardFormat = .feed4x5, visited: Bool = true) async -> PlaceShareItems? {
        let picture: UIImage? = await Task.detached(priority: .userInitiated) { () -> UIImage? in
            guard let pictureURL, let src = CGImageSourceCreateWithURL(pictureURL as CFURL, nil),
                  let cg = CGImageSourceCreateThumbnailAtIndex(src, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true,
                                                                       kCGImageSourceThumbnailMaxPixelSize: 2000,
                                                                       kCGImageSourceCreateThumbnailWithTransform: true] as CFDictionary)
            else { return nil }
            return UIImage(cgImage: cg)
        }.value

        let text = PlaceShareText.summaryWithCredit(summary: details?.summary, sources: details?.sources ?? [])
        let groups = place.groups(enabled: Set(Interest.allCases), hiddenBase: [])
        var facts = [place.typeLabel]
        if details?.unescoYear != nil || place.interests.contains(.unesco) { facts.append("UNESCO World Heritage") }
        let card = PlaceShareCard(name: place.name, location: location, summary: text?.summary, textCredit: text?.credit,
                                  interests: groups.map { PlaceShareInterest(id: $0.rawValue, title: $0.title, symbol: $0.symbol, tint: Theme.color(for: $0)) },
                                  facts: facts, picture: picture, fallbackTint: Theme.color(for: place.group))
        let renderer = ImageRenderer(content: PlaceShareCardView(card: card, format: format, visited: visited)
            .frame(width: format.size.width, height: format.size.height)
            .environment(\.colorScheme, .light))
        renderer.scale = 1
        renderer.proposedSize = ProposedViewSize(format.size)
        guard let image = renderer.uiImage, let data = image.pngData(), let png = UIImage(data: data) else { return nil }
        return PlaceShareItems(image: png, caption: PlaceShareText.caption(placeName: place.name, appStoreURL: AppInfo.appStoreURL), title: place.name)
    }
}

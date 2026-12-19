import SwiftUI
import ImageIO
import LinkPresentation
import Vision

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

/// Where the subject of a picture is, so a crop can keep it: the union of the objects the system's attention-based saliency finds (Vision,
/// computed on the device, nothing leaves it), and the crop window placement for a frame of another shape.
enum PictureFocus {
    /// The salient region in unit coordinates with the origin top-left, widened by 3% on each side; nil when nothing was found.
    static func rect(of image: CGImage) -> CGRect? {
        let request = VNGenerateAttentionBasedSaliencyImageRequest()
        guard (try? VNImageRequestHandler(cgImage: image).perform([request])) != nil,
              let objects = request.results?.first?.salientObjects, !objects.isEmpty else { return nil }
        let union = objects.map(\.boundingBox).reduce(CGRect.null) { $0.union($1) }
        guard !union.isNull, union.width > 0, union.height > 0 else { return nil }
        let r = CGRect(x: union.minX, y: 1 - union.maxY, width: union.width, height: union.height).insetBy(dx: -0.03, dy: -0.03)
        return r.intersection(CGRect(x: 0, y: 0, width: 1, height: 1))
    }

    /// The picture scaled to cover `frame`, and the origin of the visible window in that scaled picture. With a focus the window covers it
    /// where it can (a focus taller than the window is centred); without one the window is centred.
    static func crop(imageSize: CGSize, frame: CGSize, focus: CGRect?) -> CGRect {
        guard imageSize.width > 0, imageSize.height > 0 else { return CGRect(origin: .zero, size: frame) }
        let k = max(frame.width / imageSize.width, frame.height / imageSize.height)
        let size = CGSize(width: imageSize.width * k, height: imageSize.height * k)
        func offset(_ total: CGFloat, _ window: CGFloat, _ lo: CGFloat?, _ hi: CGFloat?) -> CGFloat {
            let excess = max(0, total - window)
            guard excess > 0 else { return 0 }
            guard let lo, let hi else { return excess / 2 }
            let l = lo * total, h = hi * total
            let wanted = h - l <= window ? min(max((l + h) / 2 - window / 2, h - window), l) : (l + h) / 2 - window / 2
            return min(max(wanted, 0), excess)
        }
        let x = offset(size.width, frame.width, focus?.minX, focus?.maxX)
        let y = offset(size.height, frame.height, focus?.minY, focus?.maxY)
        return CGRect(x: x, y: y, width: size.width, height: size.height)
    }
}

enum PlaceShareRenderer {
    /// Builds the card from the place and its details record, renders it at 1080 x 1350 px (scale 1) into a temporary PNG. Local only.
    @MainActor
    static func render(place: Place, details: PlaceDetails?, location: String, pictureURL: URL?, format: ShareCardFormat = .feed4x5, visited: Bool = true) async -> PlaceShareItems? {
        var focus: CGRect?
        let picture: UIImage? = await Task.detached(priority: .userInitiated) { () -> (UIImage, CGRect?)? in
            guard let pictureURL, let src = CGImageSourceCreateWithURL(pictureURL as CFURL, nil),
                  let cg = CGImageSourceCreateThumbnailAtIndex(src, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true,
                                                                       kCGImageSourceThumbnailMaxPixelSize: 2000,
                                                                       kCGImageSourceCreateThumbnailWithTransform: true] as CFDictionary)
            else { return nil }
            return (UIImage(cgImage: cg), PictureFocus.rect(of: cg))
        }.value.map { focus = $0.1; return $0.0 }

        let text = PlaceShareText.summaryWithCredit(summary: details?.summary, sources: details?.sources ?? [])
        let groups = place.groups(enabled: Set(Interest.allCases), hiddenBase: [])
        var facts = [place.typeLabel]
        if details?.unescoYear != nil || place.interests.contains(.unesco) { facts.append("UNESCO World Heritage") }
        let card = PlaceShareCard(name: place.name, location: location, summary: text?.summary, textCredit: text?.credit,
                                  interests: groups.map { PlaceShareInterest(id: $0.rawValue, title: $0.title, symbol: $0.symbol, tint: Theme.color(for: $0)) },
                                  facts: facts, picture: picture, pictureFocus: focus, fallbackTint: Theme.color(for: place.group))
        let renderer = ImageRenderer(content: PlaceShareCardView(card: card, format: format, visited: visited)
            .frame(width: format.size.width, height: format.size.height)
            .environment(\.colorScheme, .light))
        renderer.scale = 1
        renderer.proposedSize = ProposedViewSize(format.size)
        guard let image = renderer.uiImage, let data = image.pngData(), let png = UIImage(data: data) else { return nil }
        return PlaceShareItems(image: png, caption: PlaceShareText.caption(placeName: place.name, appStoreURL: AppInfo.appStoreURL), title: place.name)
    }
}

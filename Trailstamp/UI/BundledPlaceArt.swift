import SwiftUI
import ImageIO

/// Offline postcard artwork. The source directory is a single Xcode folder resource,
/// so newly generated HEICs (Scripts/optimize_art.py) are included on rebuild without changing the project.
enum BundledPlaceArt {
    // Each group starts with its canonical filename. Older catalog IDs resolve the same art.
    private static let relatedIDs: [[String]] = [
        ["wd:Q217136", "wd:Q49482738"], // Denali
        ["wd:Q609097", "wd:Q49495619"], // Great Sand Dunes
        ["wd:Q712296", "wd:Q14221931"], // Lake Clark
        ["wd:Q1163799", "wd:Q7054706"], // North Cascades
        ["wd:Q7011245", "wd:Q31818549"] // New River Gorge
    ]

    private static let urls: [String: URL] = {
        let files = Bundle.main.urls(forResourcesWithExtension: "heic", subdirectory: "PlaceArt/places") ?? []
        return Dictionary(files.map { ($0.deletingPathExtension().lastPathComponent, $0) },
                          uniquingKeysWith: { first, _ in first })
    }()

    /// Cached display-resolution thumbnails, not the full print originals.
    private static let cache: NSCache<NSString, CGImage> = {
        let cache = NSCache<NSString, CGImage>()
        cache.totalCostLimit = 48 * 1024 * 1024
        return cache
    }()

    /// Generic art files by category/climate, built once from the bundle contents (never a hard-coded list):
    /// `available` maps "<biome>_<climate>" to variant numbers for `GenericArtChoice.pick`.
    private static let generic: (available: [String: [Int]], urls: [String: URL]) = {
        let files = Bundle.main.urls(forResourcesWithExtension: "heic", subdirectory: "PlaceArt/generic") ?? []
        var available: [String: [Int]] = [:]
        var urls: [String: URL] = [:]
        for url in files {
            guard let name = GenericArtName.parse(url.lastPathComponent) else { continue }
            available["\(name.biome)_\(name.climate.rawValue)", default: []].append(name.variant)
            urls["\(name.biome)_\(name.climate.rawValue)_\(name.variant)"] = url
        }
        for key in available.keys { available[key]?.sort() }
        return (available, urls)
    }()

    /// Resolution order: individual illustration, then generic art for biome and climate, else nil (code-drawn art).
    static func url(for place: Place) -> URL? {
        let candidates = relatedIDs.first(where: { $0.contains(place.id) }) ?? [place.id]
        for id in candidates {
            if let url = urls[id.replacingOccurrences(of: ":", with: "_")] { return url }
        }
        guard let choice = GenericArtChoice.pick(biome: place.biome.rawValue, climate: place.climate,
                                                 placeID: place.id, available: generic.available) else { return nil }
        return generic.urls["\(choice.biome)_\(choice.climate.rawValue)_\(choice.variant)"]
    }

    /// Pixel bucket for an area: source postcards are landscape 16:9, so request enough to fill a cropped die-cut
    /// shape as well as a wide postcard; nearby sizes share decoded thumbnails.
    static func maxPixels(area: CGSize, displayScale: CGFloat) -> Int {
        let pixels = max(area.width, area.height * 16 / 9) * max(1, displayScale)
        return max(128, Int(ceil(pixels / 128)) * 128)
    }

    /// True when drawing needs no decode: the place has no bundled art (vector fallback) or its thumbnail is cached.
    static func isReady(_ place: Place, area: CGSize, displayScale: CGFloat) -> Bool {
        guard area.width > 0, area.height > 0 else { return true }
        guard let url = url(for: place) else { return true }
        return cache.object(forKey: cacheKey(url, maxPixels(area: area, displayScale: displayScale))) != nil
    }

    /// Decodes into the cache off the main thread.
    static func warm(_ place: Place, area: CGSize, displayScale: CGFloat) async {
        guard let url = url(for: place) else { return }
        let pixels = maxPixels(area: area, displayScale: displayScale)
        await Task.detached(priority: .userInitiated) { _ = thumbnail(at: url, maxPixels: pixels) }.value
    }

    static func draw(_ place: Place, context: GraphicsContext, area: CGRect, displayScale: CGFloat) -> Bool {
        guard area.width > 0, area.height > 0 else { return false }
        let maxPixels = maxPixels(area: area.size, displayScale: displayScale)
        guard let url = url(for: place), let image = thumbnail(at: url, maxPixels: maxPixels) else { return false }
        let factor = max(area.width / CGFloat(image.width), area.height / CGFloat(image.height))
        let width = CGFloat(image.width) * factor
        let height = CGFloat(image.height) * factor
        let destination = CGRect(x: area.midX - width / 2, y: area.midY - height / 2, width: width, height: height)
        context.draw(Image(decorative: image, scale: 1), in: destination)
        return true
    }

    private static func cacheKey(_ url: URL, _ maxPixels: Int) -> NSString {
        "\(url.deletingLastPathComponent().lastPathComponent)/\(url.lastPathComponent)|\(maxPixels)" as NSString
    }

    private static func thumbnail(at url: URL, maxPixels: Int) -> CGImage? {
        let key = cacheKey(url, maxPixels)
        if let cached = cache.object(forKey: key) { return cached }
        let sourceOptions: [CFString: Any] = [kCGImageSourceShouldCache: false]
        guard let source = CGImageSourceCreateWithURL(url as CFURL, sourceOptions as CFDictionary) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixels
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        cache.setObject(image, forKey: key, cost: image.bytesPerRow * image.height)
        return image
    }
}

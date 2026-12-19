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

    /// One place's pictures: the unseasonal base and the `_spring/_summer/_fall/_winter` variants (`PlaceArtName.parse`).
    private struct Entry {
        var base: URL?
        var seasons: [Season: URL] = [:]
    }

    private static let entries: [String: Entry] = {
        let files = Bundle.main.urls(forResourcesWithExtension: "heic", subdirectory: "PlaceArt/places") ?? []
        var out: [String: Entry] = [:]
        for url in files {
            let name = PlaceArtName.parse(fileName: url.lastPathComponent)
            if let season = name.season { out[name.placeKey, default: Entry()].seasons[season] = url }
            else { out[name.placeKey, default: Entry()].base = url }
        }
        return out
    }()

    /// Visit dates by place id, kept in step with the user's visits by `RootView`: art for a visited place follows the season of
    /// its visit date, the art of an unvisited place the season of today. Read by the code-drawn views (`StickerArt`) that
    /// only know the place.
    private static let visitDateLock = NSLock()
    nonisolated(unsafe) private static var visitDates: [String: Date] = [:]

    static func setVisitDates(_ dates: [String: Date]) {
        visitDateLock.lock(); visitDates = dates; visitDateLock.unlock()
    }

    private static func registeredVisitDate(_ id: String) -> Date? {
        visitDateLock.lock(); defer { visitDateLock.unlock() }
        return visitDates[id]
    }

    /// Generic picks fixed for the places of the lists on screen (`assignListPicks`), by place id. A place in no list keeps its own
    /// `GenericArtChoice.pick`. Never cleared on a visited mark, so a list does not reshuffle while it is shown.
    private static let listPickLock = NSLock()
    nonisolated(unsafe) private static var listPicks: [String: GenericArtChoice] = [:]

    private static func listPick(_ id: String) -> GenericArtChoice? {
        listPickLock.lock(); defer { listPickLock.unlock() }
        return listPicks[id]
    }

    /// Chooses the generic pictures of a list over its final display order so neighbours never show the same file
    /// (`GenericArtChoice.pickSequence`), and remembers them for `url(for:)`. `previous` is the last place already shown (next page).
    static func assignListPicks(_ places: [Place], after previous: Place? = nil) {
        let before = previous.flatMap { genericChoice(for: $0) }
        let picks = GenericArtChoice.pickSequence(for: places, after: before, hasOwnArt: { hasOwnArt($0) }, available: generic.available)
        listPickLock.lock(); defer { listPickLock.unlock() }
        for (place, pick) in zip(places, picks) { listPicks[place.id] = pick }
    }

    private static func hasOwnArt(_ place: Place) -> Bool {
        guard let e = entry(for: place), let c = choices(e, place, date: nil, gallery: false).first else { return false }
        return resolve(c, e) != nil
    }

    private static func genericChoice(for place: Place) -> GenericArtChoice? {
        guard !hasOwnArt(place) else { return nil }
        return listPick(place.id) ?? GenericArtChoice.pick(for: place, available: generic.available)
    }

    private static func entry(for place: Place) -> Entry? {
        let candidates = relatedIDs.first(where: { $0.contains(place.id) }) ?? [place.id]
        for id in candidates {
            if let e = entries[id.replacingOccurrences(of: ":", with: "_")] { return e }
        }
        return nil
    }

    private static func choices(_ e: Entry, _ place: Place, date: Date?, gallery: Bool) -> [SeasonalArtChoice.Choice] {
        let day = SeasonalArtDate.resolve(visitDate: date ?? registeredVisitDate(place.id), today: Date())
        let wanted = Season.of(date: day, latitude: place.latitude, calendar: .current)
        let available = Set(e.seasons.keys)
        if gallery {
            return SeasonalArtChoice.gallery(available: available, hasBase: e.base != nil, wanted: wanted, seed: place.id)
        }
        return SeasonalArtChoice.pick(available: available, hasBase: e.base != nil, wanted: wanted, seed: place.id).map { [$0] } ?? []
    }

    private static func resolve(_ c: SeasonalArtChoice.Choice, _ e: Entry) -> URL? {
        switch c {
        case .base: return e.base
        case .season(let s): return e.seasons[s]
        }
    }

    /// Every picture of the place in swipe order, the first one being the one cards show (`url(for:date:)`).
    /// More than one only for a place with seasonal art. `date` is the visit date (nil: the registered one, else today).
    static func variants(for place: Place, date: Date? = nil) -> [URL] {
        guard let e = entry(for: place) else { return url(for: place, date: date).map { [$0] } ?? [] }
        return choices(e, place, date: date, gallery: true).compactMap { resolve($0, e) }
    }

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

    /// Resolution order: individual illustration (the seasonal variant for the visit date or today, else the base), then generic
    /// art for biome and climate, else nil (code-drawn art).
    static func url(for place: Place, date: Date? = nil) -> URL? {
        if let e = entry(for: place), let c = choices(e, place, date: date, gallery: false).first, let url = resolve(c, e) { return url }
        guard let choice = listPick(place.id) ?? GenericArtChoice.pick(for: place, available: generic.available) else { return nil }
        return generic.urls["\(choice.biome)_\(choice.climate.rawValue)_\(choice.variant)"]
    }

    /// True when the place shows a stand-in picture (an illustration chosen by kind, climate or city region) and not its own named one;
    /// false for a place with its own illustration and for a place drawn in code (no picture file at all).
    static func showsGenericPicture(_ place: Place) -> Bool {
        !hasOwnArt(place) && url(for: place) != nil
    }

    /// The exact generic picture ("<category>_<climate>_<variant>") a place shows, for spreading identical pictures in lists (`ArtSpread`);
    /// nil when the place has its own illustration or no generic art (nothing to conflict with).
    static func genericGroup(for place: Place) -> String? {
        if let e = entry(for: place), let c = choices(e, place, date: nil, gallery: false).first, resolve(c, e) != nil { return nil }
        return (listPick(place.id) ?? GenericArtChoice.pick(for: place, available: generic.available)).map { "\($0.biome)_\($0.climate.rawValue)_\($0.variant)" }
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

    /// The same three calls for one given picture (a gallery page), not the one chosen for the place.
    static func isReady(url: URL, area: CGSize, displayScale: CGFloat) -> Bool {
        guard area.width > 0, area.height > 0 else { return true }
        return cache.object(forKey: cacheKey(url, maxPixels(area: area, displayScale: displayScale))) != nil
    }

    static func warm(url: URL, area: CGSize, displayScale: CGFloat) async {
        let pixels = maxPixels(area: area, displayScale: displayScale)
        await Task.detached(priority: .userInitiated) { _ = thumbnail(at: url, maxPixels: pixels) }.value
    }

    static func draw(_ place: Place, context: GraphicsContext, area: CGRect, displayScale: CGFloat) -> Bool {
        guard let url = url(for: place) else { return false }
        return draw(url: url, context: context, area: area, displayScale: displayScale)
    }

    static func draw(url: URL, context: GraphicsContext, area: CGRect, displayScale: CGFloat) -> Bool {
        guard area.width > 0, area.height > 0 else { return false }
        let maxPixels = maxPixels(area: area.size, displayScale: displayScale)
        guard let image = thumbnail(at: url, maxPixels: maxPixels) else { return false }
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

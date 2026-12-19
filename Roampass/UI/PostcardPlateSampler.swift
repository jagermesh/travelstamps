import SwiftUI
import ImageIO

/// Samples the picture region under the Panorama plate and maps the Core palette to the art view's plate style.
/// Procedure (docs/art-style.md "Postcard palette"): crop the picture to 3:2 around its centre, take x 56%...100% and y 0...30% of that
/// crop, draw it into a 16 x 16 sRGB bitmap (medium interpolation), read the 256 pixels.
enum PostcardPlateSampler {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var cache: [String: PostcardPalette] = [:]

    /// The palette for a picture file; cached per file, computed on the caller's thread (call it off the main thread).
    static func palette(for url: URL, image: CGImage, corner: PostcardCorner = .topRight) -> PostcardPalette {
        let key = "\(url.path)#\(corner.rawValue)"
        lock.lock(); let hit = cache[key]; lock.unlock()
        if let hit { return hit }
        let origin = corner.sampleOrigin
        let p = PostcardPalette.choose(stats(of: image, x: origin.x, y: origin.y))
        lock.lock(); cache[key] = p; lock.unlock()
        return p
    }

    /// True when the Gallery watermark must be dark: the mean luminance of the box the watermark covers (x 78%...98%, y 86%...96% of the
    /// 3:2 crop) is at least 0.36. A cream wordmark at 65% opacity is only legible on clearly dark ground, so the switch sits well
    /// below the 0.5 midpoint used for text ink (snow and sky average about 0.44 and need the dark mark).
    static let darkWatermarkThreshold = 0.36

    static func bottomRightIsBright(_ image: CGImage) -> Bool {
        stats(of: image, x: 0.78, y: 0.86, width: 0.20, height: 0.10).mean >= darkWatermarkThreshold
    }

    static func stats(of image: CGImage, x: Double = 0.56, y: Double = 0, width: Double = 0.44, height: Double = 0.30) -> PostcardRegionStats {
        let w = image.width, h = image.height
        guard w > 0, h > 0 else { return PostcardRegionStats.from(luminances: [], hue: 0, saturation: 0) }
        // 3:2 crop around the centre.
        var cw = w, ch = h
        if Double(w) / Double(h) > 1.5 { cw = Int((Double(h) * 1.5).rounded()) } else { ch = Int((Double(w) / 1.5).rounded()) }
        let cx = (w - cw) / 2, cy = (h - ch) / 2
        let region = CGRect(x: Double(cx) + x * Double(cw), y: Double(cy) + y * Double(ch), width: width * Double(cw), height: height * Double(ch)).integral
        guard let part = image.cropping(to: region) else { return PostcardRegionStats.from(luminances: [], hue: 0, saturation: 0) }
        let n = 16
        var pixels = [UInt8](repeating: 0, count: n * n * 4)
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let ctx = CGContext(data: &pixels, width: n, height: n, bitsPerComponent: 8, bytesPerRow: n * 4, space: space,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return PostcardRegionStats.from(luminances: [], hue: 0, saturation: 0) }
        ctx.interpolationQuality = .medium
        ctx.draw(part, in: CGRect(x: 0, y: 0, width: n, height: n))
        var lums: [Double] = []
        var r = 0.0, g = 0.0, b = 0.0
        for i in 0..<(n * n) {
            let rr = Double(pixels[i * 4]) / 255, gg = Double(pixels[i * 4 + 1]) / 255, bb = Double(pixels[i * 4 + 2]) / 255
            lums.append(PostcardRGB(red: rr, green: gg, blue: bb).luminance)
            r += rr; g += gg; b += bb
        }
        let count = Double(n * n)
        let (hue, sat) = hueSaturation(r: r / count, g: g / count, b: b / count)
        return PostcardRegionStats.from(luminances: lums, hue: hue, saturation: sat)
    }

    /// HSV hue (degrees) and saturation of an sRGB colour.
    static func hueSaturation(r: Double, g: Double, b: Double) -> (Double, Double) {
        let mx = max(r, g, b), mn = min(r, g, b), d = mx - mn
        guard mx > 0, d > 0 else { return (0, 0) }
        var h: Double
        if mx == r { h = (g - b) / d } else if mx == g { h = 2 + (b - r) / d } else { h = 4 + (r - g) / d }
        h *= 60
        if h < 0 { h += 360 }
        return (h, d / mx)
    }

    static func style(_ p: PostcardPalette) -> PostcardArtPlateStyle {
        func color(_ c: PostcardRGB) -> Color { Color(red: c.red, green: c.green, blue: c.blue) }
        return PostcardArtPlateStyle(fill: color(p.fill), opacity: p.opacity, ink: color(p.ink), accent: color(p.accent), lightInk: p.lightInk)
    }
}

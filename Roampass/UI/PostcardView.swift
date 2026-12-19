import SwiftUI
import ImageIO

/// The one share screen of a place (any place, visited or not): swipeable pages (place card Feed 4:5, place card Story 9:16,
/// postcard Gallery, postcard Panorama), the season picture, "Include date" (a visited place with a known date; postcard pages
/// only) and one Share button that shares the page on show. The last page is remembered. Everything renders locally.
struct PlaceShareScreen: View {
    let place: Place
    let visit: Visit?
    let catalog: Catalog
    let home: String
    let details: PlaceDetails?
    /// The season picture the place page was showing.
    var initialPicture = 0
    @Environment(\.dismiss) private var dismiss

    private enum Page: Int, CaseIterable {
        case placeFeed, placeStory, postcardGallery, postcardPanorama
        var title: String {
            switch self {
            case .placeFeed: "Place card, feed"
            case .placeStory: "Place card, story"
            case .postcardGallery: "Postcard, gallery"
            case .postcardPanorama: "Postcard, panorama"
            }
        }
        var format: ShareCardFormat? { self == .placeFeed ? .feed4x5 : self == .placeStory ? .story9x16 : nil }
        var postcardStyle: PostcardStyle? { self == .postcardGallery ? .gallery : self == .postcardPanorama ? .panorama : nil }
    }

    @State private var storedPage = 0
    @State private var pageID: Int?
    @State private var includeDate = false
    /// Full-size picture (2400 px) for the exported postcard; the small copy is what the live postcard previews show.
    @State private var picture: UIImage?
    @State private var previewPicture: UIImage?
    @State private var plate = PostcardArtPlateStyle.paperDefault
    @State private var darkWatermark = false
    /// The corner of the panorama picture the title plate sits in; this screen's own state, not remembered.
    @State private var corner = PostcardCorner.topRight
    @State private var pictureIndex = 0
    @State private var cardImages: [ShareCardFormat: UIImage] = [:]

    private var current: Page { Page(rawValue: pageID ?? storedPage) ?? .placeFeed }
    private var variants: [URL] { BundledPlaceArt.variants(for: place, date: visit?.visitedAt) }
    private var pictureURL: URL? {
        let v = variants
        return v.indices.contains(pictureIndex) ? v[pictureIndex] : BundledPlaceArt.url(for: place, date: visit?.visitedAt)
    }
    private var location: String {
        PostcardText.locationLine(region: place.primaryRegion(home: home), codes: place.countryCodes, locale: .current)
    }
    private var dateText: String? {
        guard visit != nil else { return nil }
        return PostcardText.dateLine(visitDate: visit?.visitedAt, locale: .current, calendar: .current)
    }
    private static func seasonTitle(_ url: URL) -> String {
        PlaceArtName.parse(fileName: url.lastPathComponent).season?.rawValue.capitalized ?? "Classic"
    }

    private func postcardContent(_ style: PostcardStyle, exporting: Bool = false) -> PostcardArtContent {
        PostcardArtContent(style: style == .panorama ? .panorama : .gallery, title: place.name,
                           typeLine: PostcardText.typeLine(placeName: place.name, typeName: place.typeLabel), location: location,
                           picture: exporting ? picture : (previewPicture ?? picture), fallbackTint: Theme.color(for: place.group),
                           plate: plate, corner: corner, darkWatermark: darkWatermark, date: includeDate ? dateText : nil)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: ScreenMetrics.sectionSpacing) {
                // The carousel takes the height left above the controls and sits centred in it.
                GeometryReader { geo in
                    carousel(boxHeight: max(200, geo.size.height - 28))
                        .frame(width: geo.size.width, height: geo.size.height, alignment: .center)
                }
                let options = variants
                if options.count > 1 {
                    Picker("Season", selection: $pictureIndex) {
                        ForEach(Array(options.enumerated()), id: \.offset) { i, url in Text(Self.seasonTitle(url)).tag(i) }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, ScreenTitle.horizontalPadding)
                    .accessibilityHint("Chooses which picture of the place the cards use")
                }
                ShareInviteLine()
                // Only on the postcard pages, and only for a visited place with a known date. The row keeps its space on the place-card pages
                // (hidden, disabled, out of the accessibility tree) so nothing moves when swiping; the value is kept between pages.
                let onPostcard = current.postcardStyle != nil
                let onPanorama = current == .postcardPanorama
                // One row for both postcard options: the date toggle (a visited place with a date) and, on the panorama page only, the corner
                // the title plate sits in (it can cover the subject). The row keeps its height on every page so nothing moves when swiping.
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 16) { dateToggle(onPostcard); cornerChoice(onPanorama) }
                    VStack(spacing: 8) { dateToggle(onPostcard); cornerChoice(onPanorama) }
                }
                .frame(minHeight: 36)
                .padding(.horizontal, ScreenTitle.horizontalPadding)
                .animation(.easeInOut(duration: 0.2), value: current)
                Button { shareCurrent() } label: {
                    Label("Share", systemImage: "square.and.arrow.up").placeAction(.primary)
                }
                .buttonStyle(.plain)
                .disabled(!canShare).opacity(canShare ? 1 : 0.5)
                .padding(.horizontal, ScreenTitle.horizontalPadding)
            }
            .padding(.bottom, ScreenTitle.bottomPadding)
            .background(Theme.canvas)
            .navigationTitle("Share").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
            .onAppear {
                pictureIndex = initialPicture
                if pageID == nil { pageID = Page(rawValue: storedPage) != nil ? storedPage : 0 }
            }
            .onChange(of: pageID) { _, new in if let new { storedPage = new } }
            .task(id: pictureIndex) { await loadPicture() }
            .task(id: corner) { await updatePlate() }
            .task(id: "\(pictureIndex)") { await renderCards() }
        }
    }

    @ViewBuilder private func dateToggle(_ onPostcard: Bool) -> some View {
        if dateText != nil {
            Toggle("Include date", isOn: $includeDate)
                .opacity(onPostcard ? 1 : 0).disabled(!onPostcard).accessibilityHidden(!onPostcard)
        }
    }

    @ViewBuilder private func cornerChoice(_ onPanorama: Bool) -> some View {
        cornerPicker.opacity(onPanorama ? 1 : 0).disabled(!onPanorama).accessibilityHidden(!onPanorama)
    }

    /// Four corner choices as icons (the system "inset" rectangles), compact; the date toggle shares the row.
    private var cornerPicker: some View {
        Picker("Title corner", selection: $corner) {
            ForEach(PostcardCorner.allCases, id: \.self) { c in
                Image(systemName: c.symbol).accessibilityLabel(c.title).tag(c)
            }
        }
        .pickerStyle(.segmented)
        .frame(width: 150)
        .accessibilityLabel("Title corner")
    }

    private var canShare: Bool {
        if let f = current.format { return cardImages[f] != nil }
        return picture != nil
    }

    private func carousel(boxHeight: CGFloat) -> some View {
        VStack(spacing: 10) {
            ScrollView(.horizontal) {
                LazyHStack(spacing: 0) {
                    ForEach(Page.allCases, id: \.rawValue) { page in
                        pageView(page)
                            .frame(height: boxHeight)
                            .containerRelativeFrame(.horizontal)
                            .id(page.rawValue)
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.paging)
            .scrollPosition(id: $pageID)
            .scrollIndicators(.hidden)
            HStack(spacing: 7) {
                ForEach(Page.allCases, id: \.rawValue) { page in
                    Circle().fill(page == current ? Theme.accent : Theme.line).frame(width: 7, height: 7)
                }
            }
            .accessibilityHidden(true)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(current.title) of \(place.name)")
        .accessibilityAdjustableAction { direction in
            let next = min(Page.allCases.count - 1, max(0, current.rawValue + (direction == .increment ? 1 : -1)))
            pageID = next
        }
    }

    @ViewBuilder private func pageView(_ page: Page) -> some View {
        GeometryReader { geo in
            if let format = page.format {
                let size = format.size
                let k = min(geo.size.width / size.width, geo.size.height / size.height)
                Group {
                    if let image = cardImages[format] {
                        Image(uiImage: image).resizable().scaledToFit()
                    } else {
                        RoundedRectangle(cornerRadius: 12).fill(Theme.line).overlay(ProgressView())
                    }
                }
                .frame(width: size.width * k, height: size.height * k)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .shadow(color: .black.opacity(0.18), radius: 8, y: 3)
                .frame(width: geo.size.width, height: geo.size.height)
            } else if let style = page.postcardStyle {
                let c = postcardContent(style)
                let size = PostcardArtFront.size(for: c)
                let k = min(geo.size.width / size.width, geo.size.height / size.height)
                PostcardArtFront(content: c)
                    .scaleEffect(k, anchor: .topLeading)
                    .frame(width: size.width * k, height: size.height * k, alignment: .topLeading)
                    .shadow(color: .black.opacity(0.18), radius: 8, y: 3)
                    .frame(width: geo.size.width, height: geo.size.height)
            }
        }
        .padding(.horizontal, 6)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(page.title)
    }

    private func shareCurrent() {
        let caption = PlaceShareText.caption(placeName: place.name, appStoreURL: AppInfo.appStoreURL)
        if let f = current.format, let image = cardImages[f] {
            SharePresenter.present(PlaceShareItems(image: image, caption: caption, title: place.name))
        } else if let style = current.postcardStyle, let image = renderPostcard(style) {
            SharePresenter.present(PlaceShareItems(image: image, caption: caption, title: place.name))
        }
    }

    /// Renders both place cards in the background; the previous image stays until the new one is ready.
    private func renderCards() async {
        let url = pictureURL, visited = visit != nil
        for format in ShareCardFormat.allCases {
            if let items = await PlaceShareRenderer.render(place: place, details: details, location: location, pictureURL: url,
                                                           format: format, visited: visited) {
                withAnimation(.easeInOut(duration: 0.25)) { cardImages[format] = items.image }
            }
        }
    }

    private func loadPicture() async {
        guard let url = pictureURL else { return }
        let result = await Task.detached(priority: .userInitiated) { () -> (UIImage, UIImage, PostcardArtPlateStyle, Bool)? in
            guard let src = CGImageSourceCreateWithURL(url as CFURL, nil),
                  let cg = CGImageSourceCreateThumbnailAtIndex(src, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true,
                                                                       kCGImageSourceThumbnailMaxPixelSize: 2400,
                                                                       kCGImageSourceCreateThumbnailWithTransform: true] as CFDictionary)
            else { return nil }
            let small = Self.downscaled(cg, maxPixel: 1100)
            return (UIImage(cgImage: cg), UIImage(cgImage: small), PostcardPlateSampler.style(PostcardPlateSampler.palette(for: url, image: cg, corner: corner)),
                    PostcardPlateSampler.bottomRightIsBright(cg))
        }.value
        if let (image, small, style, dark) = result { picture = image; previewPicture = small; plate = style; darkWatermark = dark }
    }

    /// Samples the plate style under the chosen corner (cached per picture and corner).
    private func updatePlate() async {
        guard let url = pictureURL, let cg = picture?.cgImage else { return }
        let corner = corner
        plate = await Task.detached(priority: .userInitiated) {
            PostcardPlateSampler.style(PostcardPlateSampler.palette(for: url, image: cg, corner: corner))
        }.value
    }

    /// A smaller copy of `image` (long side `maxPixel`), made off the main thread; the original when it is already small.
    nonisolated private static func downscaled(_ image: CGImage, maxPixel: Int) -> CGImage {
        let longSide = max(image.width, image.height)
        guard longSide > maxPixel else { return image }
        let k = Double(maxPixel) / Double(longSide)
        let w = max(1, Int(Double(image.width) * k)), h = max(1, Int(Double(image.height) * k))
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: space,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return image }
        ctx.interpolationQuality = .high
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
        return ctx.makeImage() ?? image
    }

    /// 3000 px on the long side, rendered locally when Share is tapped.
    private func renderPostcard(_ style: PostcardStyle) -> UIImage? {
        let c = postcardContent(style, exporting: true)
        let size = PostcardArtFront.size(for: c)
        let renderer = ImageRenderer(content: PostcardArtFront(content: c))
        renderer.proposedSize = ProposedViewSize(size)
        renderer.scale = 3000 / max(size.width, size.height)
        guard let data = renderer.uiImage?.pngData() else { return nil }
        return UIImage(data: data)
    }
}

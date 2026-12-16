import SwiftUI
import ImageIO

/// Full-screen picture viewer: pinch to zoom (1x to 4x), pan while zoomed, double-tap toggles 1x / 2.5x, swipe down at 1x or the
/// Close button dismisses. Loads the full-resolution file (long side capped at 4096 px) off the main thread. Local only.
struct PictureViewer: View {
    let url: URL
    let title: String
    @Environment(\.dismiss) private var dismiss
    @State private var image: UIImage?
    @State private var scale: CGFloat = 1
    @State private var committedScale: CGFloat = 1
    @State private var offset: CGSize = .zero
    @State private var committedOffset: CGSize = .zero

    private static let maxScale: CGFloat = 4

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if let image {
                Image(uiImage: image).resizable().scaledToFit()
                    .scaleEffect(scale).offset(offset)
                    .gesture(drag).gesture(magnify)
                    .onTapGesture(count: 2) { toggleZoom() }
                    .accessibilityLabel("Picture of \(title)")
                    .accessibilityHint("Double tap to zoom in or out")
                    .accessibilityAddTraits(.isImage)
            } else {
                ProgressView().tint(.white)
            }
        }
        .overlay(alignment: .topTrailing) {
            Button { dismiss() } label: {
                Image(systemName: "xmark").font(.body.weight(.semibold)).foregroundStyle(.white)
                    .frame(width: 44, height: 44).background(.ultraThinMaterial, in: Circle()).environment(\.colorScheme, .dark)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain).padding(12)
            .accessibilityLabel("Close picture")
        }
        .task {
            let loaded = await Task.detached(priority: .userInitiated) { () -> UIImage? in
                guard let src = CGImageSourceCreateWithURL(url as CFURL, nil),
                      let cg = CGImageSourceCreateThumbnailAtIndex(src, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true,
                                                                           kCGImageSourceThumbnailMaxPixelSize: 4096,
                                                                           kCGImageSourceCreateThumbnailWithTransform: true] as CFDictionary)
                else { return nil }
                return UIImage(cgImage: cg)
            }.value
            image = loaded
        }
    }

    private var magnify: some Gesture {
        MagnifyGesture()
            .onChanged { scale = min(Self.maxScale, max(1, committedScale * $0.magnification)) }
            .onEnded { _ in
                committedScale = scale
                if scale <= 1 { reset() }
            }
    }

    private var drag: some Gesture {
        DragGesture()
            .onChanged { v in
                if scale > 1 { offset = CGSize(width: committedOffset.width + v.translation.width, height: committedOffset.height + v.translation.height) }
                else if v.translation.height > 0 { offset = CGSize(width: 0, height: v.translation.height) }
            }
            .onEnded { v in
                if scale > 1 { committedOffset = offset }
                else if v.translation.height > 120 { dismiss() }
                else { withAnimation(.easeOut(duration: 0.2)) { offset = .zero } }
            }
    }

    private func toggleZoom() {
        withAnimation(.easeInOut(duration: 0.25)) {
            if scale > 1 { reset() } else { scale = 2.5; committedScale = 2.5 }
        }
    }

    private func reset() {
        scale = 1; committedScale = 1; offset = .zero; committedOffset = .zero
    }
}

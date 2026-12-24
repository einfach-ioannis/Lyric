import SwiftUI

/// Cover art loaded from a URL, with the shared placeholder while loading or missing.
struct RemoteArtwork: View {
    let url: URL?
    let size: Double
    let cornerRadius: Double

    @Environment(\.displayScale) private var displayScale
    @State private var loaded: (url: URL, image: NSImage)?

    private var pixels: Int { Int((size * displayScale).rounded(.up)) }

    private var image: NSImage? {
        if let loaded, loaded.url == url { return loaded.image }
        return ThumbnailCache.cached(url, pixels: pixels)
    }

    var body: some View {
        ZStack {
            if let image {
                Image(nsImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                ArtworkPlaceholder(size: size)
            }
        }
        .frame(width: size, height: size)
        .clipShape(.rect(cornerRadius: cornerRadius))
        .accessibilityHidden(true)
        .task(id: url) {
            guard let url, let image = await ThumbnailCache.load(url, pixels: pixels), !Task.isCancelled else { return }
            loaded = (url, image)
        }
    }
}

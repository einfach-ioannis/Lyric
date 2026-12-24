import AppKit
import ImageIO

/// Small cover images, scaled down once and kept in memory, so lists scroll without
/// decoding full-size covers or loading them again.
enum ThumbnailCache {
    private static let images: NSCache<NSString, NSImage> = {
        let cache = NSCache<NSString, NSImage>()
        cache.countLimit = 300
        return cache
    }()

    static func cached(_ url: URL?, pixels: Int) -> NSImage? {
        guard let url else { return nil }
        return images.object(forKey: key(url, pixels))
    }

    static func load(_ url: URL, pixels: Int) async -> NSImage? {
        if let cached = cached(url, pixels: pixels) { return cached }
        guard let thumbnail = await download(url, pixels: pixels) else { return nil }
        let image = NSImage(cgImage: thumbnail, size: .zero)
        images.setObject(image, forKey: key(url, pixels))
        return image
    }

    private static func key(_ url: URL, _ pixels: Int) -> NSString {
        "\(pixels) \(url.absoluteString)" as NSString
    }

    @concurrent
    private nonisolated static func download(_ url: URL, pixels: Int) async -> CGImage? {
        guard let (data, _) = try? await URLSession.shared.data(from: url),
              let source = CGImageSourceCreateWithData(data as CFData, nil)
        else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: pixels,
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }
}

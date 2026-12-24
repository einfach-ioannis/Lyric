import AppKit
import CoreImage
import ImageIO

/// The blurred cover behind the player, made once per song. Blurring a tiny copy and letting
/// it stretch looks the same as a live blur, but costs nothing while the lyrics move over it.
enum ArtworkBlur {
    private nonisolated static let pixels = 96.0

    static func backdrop(from data: Data) async -> NSImage? {
        guard let image = await blurred(data) else { return nil }
        return NSImage(cgImage: image, size: .zero)
    }

    @concurrent
    private nonisolated static func blurred(_ data: Data) async -> CGImage? {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceThumbnailMaxPixelSize: pixels,
        ]
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let small = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
        else { return nil }
        let input = CIImage(cgImage: small)
        let output = input
            .clampedToExtent()
            .applyingGaussianBlur(sigma: pixels * 0.1)
            .applyingFilter("CIColorControls", parameters: [kCIInputSaturationKey: 1.35])
            .cropped(to: input.extent)
        return CIContext(options: [.cacheIntermediates: false]).createCGImage(output, from: input.extent)
    }
}

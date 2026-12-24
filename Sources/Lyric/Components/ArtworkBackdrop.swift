import SwiftUI

/// A dark-tinted wash behind the popover: the blurred cover (see `ArtworkBlur`), with the artwork's accent
/// glowing in from the top.
struct ArtworkBackdrop: View {
    let image: NSImage?
    let accent: Color

    var body: some View {
        Theme.Palette.popoverTint
            .overlay {
                if let image {
                    Image(nsImage: image)
                        .resizable()
                        .interpolation(.high)
                        .scaledToFill()
                        .opacity(Theme.Popover.artworkBlurOpacity)
                        // A new identity per cover, so songs crossfade into each other.
                        .id(ObjectIdentifier(image))
                        .transition(.opacity)
                }
            }
            .overlay {
                LinearGradient(
                    stops: [
                        .init(color: accent.opacity(Theme.Popover.accentWashOpacity), location: 0),
                        .init(color: .clear, location: 0.55),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            .overlay {
                // Deeper towards the bottom, so the lyrics stand out on bright covers.
                LinearGradient(colors: [.clear, .black.opacity(0.32)], startPoint: .center, endPoint: .bottom)
            }
            .clipped()
            .allowsHitTesting(false)
            .animation(Theme.Motion.backdrop, value: image)
            .animation(Theme.Motion.backdrop, value: accent)
    }
}

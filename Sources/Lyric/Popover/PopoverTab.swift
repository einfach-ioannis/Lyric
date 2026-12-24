import CoreGraphics
import Foundation

/// The sections below the transport controls in the popover.
enum PopoverTab: String, CaseIterable, Identifiable {
    case lyrics
    case upNext
    case playlists

    var id: Self { self }

    /// Position in the tab bar, from the leading side.
    var index: Int { Self.allCases.firstIndex(of: self) ?? 0 }

    /// The tab at `x` in a bar of this width; positions outside it count as the outermost tabs.
    static func nearest(to x: CGFloat, width: CGFloat) -> PopoverTab {
        guard width > 0 else { return allCases[0] }
        let index = Int((x / width * CGFloat(allCases.count)).rounded(.down))
        return allCases[min(max(index, 0), allCases.count - 1)]
    }

    var title: LocalizedStringResource {
        switch self {
        case .lyrics: "Lyrics"
        case .upNext: "Up Next"
        case .playlists: "Playlists"
        }
    }
}

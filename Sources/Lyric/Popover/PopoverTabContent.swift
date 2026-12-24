import SwiftUI

/// The fixed-height area under the tab picker. Pages slide the way the pill moves.
struct PopoverTabContent: View {
    let tab: PopoverTab

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var direction = PageDirection()

    var body: some View {
        // Noted before the pages change, so the old and the new one move the same way.
        let _ = direction.move(to: tab)
        ZStack {
            switch tab {
            case .lyrics:
                LyricsPanel()
                    .transition(slide)
            case .upNext:
                UpNextList()
                    .transition(slide)
            case .playlists:
                PlaylistsGrid()
                    .transition(slide)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: Theme.Popover.contentHeight)
        .clipped()
        .animation(Theme.Motion.page, value: tab)
    }

    private var slide: PageSlide {
        PageSlide(direction: direction, distance: reduceMotion ? 0 : Theme.Popover.width)
    }
}

/// Which way the pages last moved. A reference, because a page on its way out keeps the
/// transition it was given when it appeared.
final class PageDirection {
    private var current: PopoverTab?
    /// 1 towards the trailing tabs, -1 back.
    private(set) var sign: CGFloat = 1

    func move(to tab: PopoverTab) {
        if let current, current != tab {
            sign = tab.index > current.index ? 1 : -1
        }
        current = tab
    }
}

private struct PageSlide: Transition {
    let direction: PageDirection
    let distance: CGFloat

    func body(content: Content, phase: TransitionPhase) -> some View {
        content
            // Moves the page as one piece; otherwise its lists jump ahead to where they end up.
            .geometryGroup()
            // -1 while appearing, 1 while disappearing.
            .offset(x: -phase.value * direction.sign * distance)
            .opacity(phase.isIdentity ? 1 : 0)
    }
}

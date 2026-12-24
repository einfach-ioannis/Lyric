import Observation

/// UI state of the menu bar item that the SwiftUI label draws itself.
@Observable
final class StatusItemState {
    var isPopoverShown = false

    /// Whether Lyric draws the highlight behind the label itself. Since macOS 27 the menu bar
    /// highlights the item while its popover is open; a second pill inside it looks doubled.
    var showsHighlight: Bool {
        if #available(macOS 27, *) { false } else { isPopoverShown }
    }
}

import SwiftUI

/// Header, scrubber, transport and tabs: the top half of the popover.
struct NowPlayingSection: View {
    let track: Track
    @Binding var tab: PopoverTab

    var body: some View {
        VStack(spacing: 18) {
            NowPlayingHeader(track: track)
            ProgressScrubber()
            PopoverTransportRow()
            PopoverTabBar(selection: $tab)
        }
        .padding(.horizontal, 22)
        .padding(.top, 22)
        .padding(.bottom, Theme.Spacing.small)
    }
}

import SwiftUI

/// Lyrics · Up Next · Playlists with a glass pill, like the system's Liquid Glass tab bars.
/// Click a tab, or press and hold: the pill lifts, follows the pointer and settles on the
/// nearest tab when let go.
struct PopoverTabBar: View {
    @Binding var selection: PopoverTab

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var width: CGFloat = 0
    /// Centre of the pill while the bar is held down.
    @State private var heldAt: CGFloat?
    /// Resets by itself when the system cancels the press.
    @GestureState private var isPressed = false

    private let tabs = PopoverTab.allCases
    private var tabWidth: CGFloat { width / CGFloat(tabs.count) }

    /// The tab under the pill.
    private var highlighted: PopoverTab { heldAt.map(tab(at:)) ?? selection }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(tabs) { tab in
                Text(tab.title)
                    .font(.callout.weight(.semibold))
                    .lineLimit(1)
                    .foregroundStyle(.white)
                    .opacity(highlighted == tab ? 1 : 0.55)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 7)
                    .accessibilityAddTraits(highlighted == tab ? [.isButton, .isSelected] : .isButton)
                    .accessibilityAction { select(tab) }
            }
        }
        .onGeometryChange(for: CGFloat.self, of: \.size.width) { width = $0 }
        .background(alignment: .leading) { pill }
        .contentShape(.capsule)
        .gesture(press)
        .padding(3)
        .background(.white.opacity(0.07), in: .capsule)
        .animation(Theme.Motion.quick, value: highlighted)
        .onChange(of: isPressed) { _, pressed in
            if !pressed, heldAt != nil {
                withAnimation(Theme.Motion.page) { heldAt = nil }
            }
        }
    }

    private var pill: some View {
        Capsule()
            .fill(.white.opacity(isPressed ? 0.13 : 0.16))
            .glassEffect(.clear, in: .capsule)
            .overlay {
                // Light catching the rim once the pill is lifted off the bar.
                Capsule()
                    .strokeBorder(
                        LinearGradient(colors: [.white.opacity(0.6), .white.opacity(0.12), .white.opacity(0.35)], startPoint: .topLeading, endPoint: .bottomTrailing),
                        lineWidth: 1
                    )
                    .opacity(isPressed ? 1 : 0)
            }
            .frame(width: tabWidth)
            .scaleEffect(x: isPressed && !reduceMotion ? 1.08 : 1, y: isPressed && !reduceMotion ? 1.22 : 1)
            .offset(x: (heldAt ?? center(of: selection)) - tabWidth / 2)
            .animation(Theme.Motion.lift, value: isPressed)
            .accessibilityHidden(true)
    }

    private var press: some Gesture {
        DragGesture(minimumDistance: 0)
            .updating($isPressed) { _, isPressed, _ in isPressed = true }
            .onChanged { value in
                guard width > 0 else { return }
                let position = min(max(value.location.x, tabWidth / 2), width - tabWidth / 2)
                withAnimation(Theme.Motion.follow) { heldAt = position }
            }
            .onEnded { value in
                guard width > 0 else { return }
                select(tab(at: value.location.x))
            }
    }

    private func select(_ tab: PopoverTab) {
        withAnimation(Theme.Motion.page) {
            heldAt = nil
            selection = tab
        }
    }

    private func center(of tab: PopoverTab) -> CGFloat {
        (CGFloat(tab.index) + 0.5) * tabWidth
    }

    private func tab(at x: CGFloat) -> PopoverTab {
        PopoverTab.nearest(to: x, width: width)
    }
}

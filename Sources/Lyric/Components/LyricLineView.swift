import SwiftUI

/// A line of lyrics, Apple Music style: the sung line bright and full size, the others
/// smaller and dimmer, and softer the further away they are. Everything moves only in the
/// moment the song reaches the next line; between lines nothing is redrawn.
struct LyricLineView: View {
    let line: LyricLine
    let isSynced: Bool
    let isCurrent: Bool
    /// How many lines after the sung line this is (negative for lines already sung); `nil`
    /// while the person is scrolling, which shows every line sharp.
    var offset: Int?
    /// When the next line starts, for timing instrumental breaks.
    var nextTime: TimeInterval?
    var fontSize: CGFloat = 22
    /// Whether the line reacts to the pointer (where a click jumps to it).
    var isInteractive = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovering = false

    private var isLit: Bool { isCurrent || !isSynced }

    private var blur: CGFloat {
        guard isSynced, !isCurrent, !isHovering, let offset else { return 0 }
        return min(CGFloat(abs(offset)), 4) * 0.6
    }

    private var opacity: Double {
        guard !isLit else { return 1 }
        guard !isHovering else { return 0.75 }
        guard isSynced, let offset else { return 0.4 }
        // What was sung steps back further than what comes next.
        return offset < 0
            ? max(0.28 + Double(offset + 1) * 0.06, 0.12)
            : max(0.42 - Double(offset - 1) * 0.07, 0.16)
    }

    /// Lines still to come sit slightly further apart the later they are. As the song moves
    /// on they close up one after another, which makes the lyrics flow.
    private var drop: CGFloat {
        guard isSynced, !reduceMotion, let offset, offset > 0 else { return 0 }
        return CGFloat(min(offset, 5)) * fontSize * 0.22
    }

    var body: some View {
        content
            // Every line is laid out at the same size, so wrapping never changes and nothing
            // below jumps; only how it's drawn changes, which animates smoothly.
            .font(.system(size: fontSize, weight: .heavy))
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            .blur(radius: blur)
            .scaleEffect(isLit || reduceMotion ? 1 : 0.94, anchor: .leading)
            .offset(y: drop)
            .animation(reduceMotion ? Theme.Motion.lyric : Theme.Motion.lyricFlow(step: offset ?? 0), value: offset)
            .animation(Theme.Motion.quick, value: isHovering)
            .contentShape(.rect)
            .onHover { isHovering = isInteractive && $0 }
    }

    @ViewBuilder private var content: some View {
        if line.isBreak, isSynced, let nextTime {
            BreakDots(start: line.time, end: nextTime, isCurrent: isCurrent, size: fontSize * 0.36)
        } else {
            // Fading the whole layer instead of the text colour keeps the animation on the
            // GPU; animating the colour redraws every glyph on the CPU each frame.
            Text(line.isBreak ? "♪" : line.text)
                .foregroundStyle(.white)
                .shadow(color: .white.opacity(isCurrent && isSynced ? 0.14 : 0), radius: fontSize * 0.3)
                .opacity(opacity)
        }
    }
}

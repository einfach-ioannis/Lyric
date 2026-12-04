import SwiftUI

/// The player's volume (0...100). Mirrors the player and only writes back real changes.
/// Click the speaker to mute and unmute; ↑ and ↓ change the volume while the popover is open.
struct VolumeSlider: View {
    @Environment(NowPlayingController.self) private var nowPlaying
    @State private var level = 0.0
    @State private var levelBeforeMute: Double?

    private static let keyStep = 10.0

    var body: some View {
        HStack(spacing: Theme.Spacing.small) {
            Button(action: toggleMute) {
                Image(systemName: level < 0.5 ? "speaker.slash.fill" : "speaker.wave.3.fill", variableValue: level / 100)
                    .frame(width: 20)
            }
                .buttonStyle(.plain)
                .accessibilityLabel(level < 0.5 ? "Unmute" : "Mute")
                .contentTransition(.symbolEffect(.replace))
                .help(level < 0.5 ? "Unmute" : "Mute")

            Slider(value: $level, in: 0...100) {
                Text("Volume")
            }
            .labelsHidden()
            .controlSize(.small)
            .tint(.white)
        }
        .background {
            // Keyboard only: ↑ / ↓ nudge the volume.
            Group {
                Button("Volume Up") { nudge(by: Self.keyStep) }
                    .keyboardShortcut(.upArrow, modifiers: [])
                Button("Volume Down") { nudge(by: -Self.keyStep) }
                    .keyboardShortcut(.downArrow, modifiers: [])
            }
            .opacity(0)
            .accessibilityHidden(true)
        }
        .onChange(of: nowPlaying.volume, initial: true) { _, newVolume in
            sync(to: newVolume)
        }
        .onChange(of: level) { _, newLevel in
            apply(newLevel)
        }
    }

    private func toggleMute() {
        if level >= 0.5 {
            levelBeforeMute = level
            level = 0
        } else {
            level = levelBeforeMute ?? 50
            levelBeforeMute = nil
        }
    }

    private func nudge(by step: Double) {
        guard nowPlaying.volume != nil else { return }
        level = min(max(level + step, 0), 100)
    }

    private func sync(to volume: Double?) {
        if let volume {
            level = volume
        }
    }

    private func apply(_ newLevel: Double) {
        guard let current = nowPlaying.volume, abs(current - newLevel) >= 0.5 else { return }
        nowPlaying.setVolume(newLevel)
    }
}

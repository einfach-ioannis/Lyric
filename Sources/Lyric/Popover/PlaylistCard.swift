import SwiftUI

/// A playlist tile. Clicking shows its songs; the play button on its cover starts it straight away.
struct PlaylistCard: View {
    let playlist: PlaylistSummary

    @Environment(LibraryController.self) private var library
    @State private var isHovering = false

    var body: some View {
        Button(action: open) {
            HStack(spacing: Theme.Spacing.small) {
                artwork

                VStack(alignment: .leading, spacing: 1) {
                    Text(playlist.name)
                        .font(.callout)
                        .bold()
                        .lineLimit(1)
                    if !playlist.detail.isEmpty {
                        Text(playlist.detail)
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.6))
                            .lineLimit(1)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(Theme.Spacing.compact)
        }
        .buttonStyle(CardButtonStyle())
        .help(Text(playlist.name))
        .accessibilityHint(Text("Show Songs"))
        .overlay(alignment: .leading) {
            if isHovering {
                playButton
                    .padding(.leading, Theme.Spacing.compact)
                    .transition(.opacity)
            }
        }
        .onHover { hovering in
            withAnimation(Theme.Motion.quick) { isHovering = hovering }
        }
        .contextMenu {
            Button("Play", systemImage: "play.fill", action: play)
            Button("Show Songs", systemImage: "music.note.list", action: open)
            Button("Show in \(playlist.source.displayName)", systemImage: "arrow.up.forward.app") {
                library.reveal(playlist)
            }
        }
        .accessibilityAction(named: Text("Play"), play)
    }

    private var playButton: some View {
        Button(action: play) {
            Image(systemName: "play.fill")
                .font(.callout)
                .foregroundStyle(.white)
                .frame(width: Theme.Popover.playlistArtworkSize, height: Theme.Popover.playlistArtworkSize)
                .background(.black.opacity(0.45), in: .rect(cornerRadius: Theme.Radius.artworkSmall))
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .help(Text("Play \(playlist.name)"))
        .accessibilityLabel(Text("Play \(playlist.name)"))
    }

    @ViewBuilder
    private var artwork: some View {
        if playlist.isLikedSongs {
            LikedSongsArtwork(size: Theme.Popover.playlistArtworkSize)
        } else {
            RemoteArtwork(url: playlist.artworkURL, size: Theme.Popover.playlistArtworkSize, cornerRadius: Theme.Radius.artworkSmall)
        }
    }

    private func open() {
        withAnimation(Theme.Motion.quick) { library.open(playlist) }
    }

    private func play() {
        library.play(playlist)
    }
}

/// A purple-to-blue gradient with a white heart, as Spotify draws Liked Songs.
struct LikedSongsArtwork: View {
    let size: Double

    var body: some View {
        LinearGradient(
            colors: [Color(red: 0.27, green: 0.16, blue: 0.84), Color(red: 0.55, green: 0.75, blue: 0.95)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .overlay {
            Image(systemName: "heart.fill")
                .font(.system(size: size * 0.38))
                .foregroundStyle(.white)
        }
        .frame(width: size, height: size)
        .clipShape(.rect(cornerRadius: Theme.Radius.artworkSmall))
        .accessibilityHidden(true)
    }
}

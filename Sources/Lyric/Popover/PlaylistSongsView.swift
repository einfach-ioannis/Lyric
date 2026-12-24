import SwiftUI

/// The songs of the opened playlist, in place of the playlist tiles.
struct PlaylistSongsView: View {
    let list: PlaylistSongList

    @Environment(LibraryController.self) private var library
    @Environment(NowPlayingController.self) private var nowPlaying

    var body: some View {
        VStack(spacing: 0) {
            header
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private var header: some View {
        HStack(spacing: Theme.Spacing.small) {
            Button("Back", systemImage: "chevron.left") {
                withAnimation(Theme.Motion.quick) { library.closePlaylist() }
            }
            .help(Text("Back"))

            VStack(alignment: .leading, spacing: 1) {
                Text(list.playlist.name)
                    .font(.callout)
                    .bold()
                    .lineLimit(1)
                if !list.playlist.detail.isEmpty {
                    Text(list.playlist.detail)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.6))
                        .lineLimit(1)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Button("Play", systemImage: "play.fill") {
                library.play(list.playlist)
            }
            .help(Text("Play \(list.playlist.name)"))
        }
        .labelStyle(.iconOnly)
        .buttonStyle(CircleButtonStyle())
        .padding(.horizontal, Theme.Spacing.medium)
        .padding(.top, Theme.Spacing.compact)
    }

    @ViewBuilder
    private var content: some View {
        if list.songs.isEmpty {
            if let message = list.errorMessage {
                ContentUnavailableView {
                    Label("No Songs", systemImage: "music.note.list")
                } description: {
                    Text(message)
                } actions: {
                    Button("Try Again") { list.loadMore() }
                }
            } else if list.isLoading || list.hasMore {
                ProgressView()
                    .controlSize(.small)
            } else {
                ContentUnavailableView("No Songs", systemImage: "music.note.list")
            }
        } else {
            songs
        }
    }

    private var songs: some View {
        ScrollView {
            LazyVStack(spacing: Theme.Spacing.hairline) {
                ForEach(list.songs) { song in
                    PlaylistSongRow(song: song, isCurrent: song.trackID == nowPlaying.track?.id) {
                        library.play(song, in: list.playlist)
                    }
                }
                if list.errorMessage != nil {
                    Button("Try Again") { list.loadMore() }
                        .padding(Theme.Spacing.small)
                } else if list.hasMore {
                    ProgressView()
                        .controlSize(.small)
                        .padding(Theme.Spacing.small)
                        // Recreated after every batch, so it asks again if it is still in view.
                        .id(list.songs.count)
                        .onAppear { list.loadMore() }
                }
            }
            .padding(.horizontal, Theme.Spacing.medium)
            .padding(.vertical, Theme.Spacing.compact)
        }
        .scrollIndicators(.never)
    }
}

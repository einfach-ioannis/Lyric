import SwiftUI

/// All playlists as tiles, or the songs of the one that was opened.
struct PlaylistsGrid: View {
    @Environment(LibraryController.self) private var library
    @Environment(NowPlayingController.self) private var nowPlaying

    private let columns = [
        GridItem(.flexible(), spacing: Theme.Spacing.regular),
        GridItem(.flexible(), spacing: Theme.Spacing.regular),
    ]

    var body: some View {
        ZStack {
            // Stays underneath, so going back lands at the same scroll position.
            tiles
                .opacity(library.openPlaylist == nil ? 1 : 0)
                .allowsHitTesting(library.openPlaylist == nil)
                .accessibilityHidden(library.openPlaylist != nil)
            if let list = library.openPlaylist {
                PlaylistSongsView(list: list)
                    .id(list.playlist.id)
                    .transition(.move(edge: .trailing).combined(with: .opacity))
            }
        }
        .clipped()
        .task(id: nowPlaying.track?.source) {
            library.reloadPlaylists()
        }
    }

    private var tiles: some View {
        Group {
            if !library.playlists.isEmpty {
                ScrollView {
                    LazyVGrid(columns: columns, spacing: Theme.Spacing.regular) {
                        ForEach(library.playlists) { playlist in
                            PlaylistCard(playlist: playlist)
                        }
                    }
                    .padding(.horizontal, Theme.Spacing.medium)
                    .padding(.vertical, Theme.Spacing.regular)
                }
                .scrollIndicators(.never)
            } else if library.isLoadingPlaylists {
                ProgressView()
                    .controlSize(.small)
            } else if let message = library.playlistsError {
                ContentUnavailableView {
                    Label("No Playlists", systemImage: "music.note.list")
                } description: {
                    Text(message)
                } actions: {
                    Button("Try Again") { library.reloadPlaylists(force: true) }
                }
            } else if !library.spotifyConnection.isConnected {
                ContentUnavailableView {
                    Label("No Playlists", systemImage: "music.note.list")
                } description: {
                    Text("Connect Spotify in Settings to switch playlists from here.")
                } actions: {
                    OpenSettingsButton(title: "Open Settings")
                }
            } else {
                ContentUnavailableView(
                    "No Playlists",
                    systemImage: "music.note.list",
                    description: Text("Playlists you make or follow will appear here.")
                )
            }
        }
    }
}

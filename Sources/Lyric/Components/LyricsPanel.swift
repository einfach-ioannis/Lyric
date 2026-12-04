import SwiftUI

struct LyricsPanel: View {
    @Environment(NowPlayingController.self) private var nowPlaying

    var body: some View {
        ZStack {
            switch nowPlaying.lyrics {
            case .loading:
                ProgressView()
                    .controlSize(.small)
            case .loaded(let lyrics):
                LyricsScrollView(lyrics: lyrics, currentIndex: nowPlaying.currentLyricIndex)
            case .instrumental:
                ContentUnavailableView("Instrumental", systemImage: "pianokeys", description: Text("Sit back and enjoy the music."))
            case .idle, .unavailable:
                ContentUnavailableView {
                    Label("No Lyrics", systemImage: "quote.bubble")
                } description: {
                    Text("Lyrics for this song aren’t available yet.")
                } actions: {
                    if let track = nowPlaying.track {
                        // Side by side when the words fit, stacked in longer languages.
                        ViewThatFits {
                            HStack(spacing: 8) { actions(for: track) }
                            VStack(spacing: 8) { actions(for: track) }
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: Theme.Popover.contentHeight)
        .transition(.opacity)
    }

    @ViewBuilder
    private func actions(for track: Track) -> some View {
        Button("Search on Google", systemImage: "magnifyingglass") {
            SongActions.searchLyrics(for: track)
        }
        Button("Try Again", systemImage: "arrow.clockwise") {
            nowPlaying.reloadLyrics()
        }
    }
}

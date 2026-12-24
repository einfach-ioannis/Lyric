import SwiftUI

/// A song in an opened playlist. Clicking plays it, and the playlist goes on from there.
struct PlaylistSongRow: View {
    let song: PlaylistSong
    let isCurrent: Bool
    let play: () -> Void

    @State private var isHovering = false

    var body: some View {
        Button(action: play) {
            QueueRow(item: QueueItem(
                id: song.id,
                title: song.title,
                artist: song.artist,
                duration: song.duration,
                artworkURL: song.artworkURL
            ))
            .background(.white.opacity(isCurrent ? 0.16 : isHovering ? 0.09 : 0), in: .rect(cornerRadius: Theme.Radius.row))
            .contentShape(.rect(cornerRadius: Theme.Radius.row))
        }
        .buttonStyle(.plain)
        .onHover { isHovering = $0 }
        .help(Text("Play \(song.title)"))
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
    }
}

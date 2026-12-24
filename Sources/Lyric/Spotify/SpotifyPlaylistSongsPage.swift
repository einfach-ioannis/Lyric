import Foundation

/// One page of a playlist's songs, or of Liked Songs.
nonisolated struct SpotifyPlaylistSongsPage: Decodable, Sendable {
    /// A row names its song `item` in newer responses and `track` in older ones.
    struct Row: Decodable, Sendable {
        let song: SpotifyQueueEntry?

        private enum CodingKeys: String, CodingKey { case item, track }

        init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            // Removed songs come as null or without a name; skip those rather than fail the page.
            song = (try? container.decode(SpotifyQueueEntry.self, forKey: .item))
                ?? (try? container.decode(SpotifyQueueEntry.self, forKey: .track))
        }
    }

    let items: [Row?]
    let next: String?

    func page(offset: Int) -> PlaylistSongPage {
        let songs = items.enumerated().compactMap { index, row -> PlaylistSong? in
            guard let entry = row?.song, let uri = entry.uri, !entry.name.isEmpty else { return nil }
            let item = entry.queueItem(position: offset + index)
            return PlaylistSong(
                id: item.id,
                trackID: uri,
                title: item.title,
                artist: item.artist,
                duration: item.duration,
                artworkURL: item.artworkURL
            )
        }
        return PlaylistSongPage(songs: songs, nextOffset: next == nil || items.isEmpty ? nil : offset + items.count)
    }
}

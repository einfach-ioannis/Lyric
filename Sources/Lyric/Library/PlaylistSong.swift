import Foundation

/// A song inside a playlist.
nonisolated struct PlaylistSong: Identifiable, Equatable, Sendable {
    /// Position plus track, so a song that is in the playlist twice stays two rows.
    let id: String
    /// Spotify URI or the Music track's persistent ID; the same value as `Track.id`.
    let trackID: String
    let title: String
    let artist: String
    let duration: TimeInterval
    let artworkURL: URL?
}

/// One batch of a playlist's songs.
nonisolated struct PlaylistSongPage: Equatable, Sendable {
    let songs: [PlaylistSong]
    /// Where the next batch starts, or `nil` after the last one.
    let nextOffset: Int?
}

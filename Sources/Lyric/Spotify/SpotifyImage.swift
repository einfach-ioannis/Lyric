import Foundation

/// Artwork in one size; Spotify lists the largest first.
nonisolated struct SpotifyImage: Decodable, Sendable {
    let url: URL
    /// Missing for covers people uploaded themselves.
    var width: Int?
}

nonisolated extension [SpotifyImage] {
    /// The smallest cover that is still sharp in a list row (40 pt on a Retina display).
    var thumbnailURL: URL? {
        let sharp = filter { ($0.width ?? 0) >= 80 }
        return (sharp.min { ($0.width ?? 0) < ($1.width ?? 0) } ?? first)?.url
    }
}

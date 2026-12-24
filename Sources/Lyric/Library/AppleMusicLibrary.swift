import AppKit

/// Favorites and playlists for Apple Music via AppleScript.
///
/// Every call is a no-op (or returns empty/`nil`) while Music isn't running, so it never launches it.
final class AppleMusicLibrary {
    private let runner = AppleScriptRunner()

    /// Whether the current Music track is favorited, or `nil` if unknown.
    func isCurrentTrackFavorite() async -> Bool? {
        guard let output = await run(AppleMusicScripts.currentTrackFavorite) else { return nil }
        return AppleMusicScripts.parseFavorite(output)
    }

    func setCurrentTrackFavorite(_ favorite: Bool) async {
        _ = await run(AppleMusicScripts.setCurrentTrackFavorite(favorite))
    }

    /// The person's user playlists (not smart/system ones like Library or Music Videos).
    func playlists() async -> [PlaylistSummary] {
        AppleMusicScripts.parsePlaylists(await run(AppleMusicScripts.playlists))
    }

    func play(_ playlist: PlaylistSummary) async {
        guard playlist.source == .appleMusic else { return }
        _ = await run(AppleMusicScripts.play(playlistID: playlist.id))
    }

    func reveal(_ playlist: PlaylistSummary) async {
        guard playlist.source == .appleMusic else { return }
        _ = await run(AppleMusicScripts.reveal(playlistID: playlist.id))
    }

    /// Up to `limit` songs of a playlist from `offset` on.
    func songs(in playlist: PlaylistSummary, offset: Int, limit: Int = 100) async -> PlaylistSongPage {
        let output = await run(AppleMusicScripts.songs(playlistID: playlist.id, offset: offset, limit: limit))
        return AppleMusicScripts.parseSongs(output, offset: offset)
    }

    func play(_ song: PlaylistSong, in playlist: PlaylistSummary) async {
        _ = await run(AppleMusicScripts.play(trackID: song.trackID, playlistID: playlist.id))
    }

    /// Apple Music's queue isn't scriptable; returns the next tracks of the current playlist when possible.
    func upNext(limit: Int) async -> [QueueItem] {
        guard limit > 0 else { return [] }
        return AppleMusicScripts.parseQueue(await run(AppleMusicScripts.upNext(limit: limit)))
    }

    private var isMusicRunning: Bool {
        !NSRunningApplication.runningApplications(withBundleIdentifier: PlayerSource.appleMusic.bundleIdentifier).isEmpty
    }

    /// The script's string result, or `nil` when Music isn't running or the script failed.
    private func run(_ source: String) async -> String? {
        guard isMusicRunning, case .success(let output) = await runner.run(source) else { return nil }
        return output.string ?? ""
    }
}

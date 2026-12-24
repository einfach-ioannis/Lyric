import AppKit

/// Starts a Spotify playlist, album, Liked Songs or a song in one of them through AppleScript.
///
/// Unlike the Web API's play endpoint this works without Spotify Premium.
enum SpotifyPlaylistPlayer {
    private static let runner = AppleScriptRunner()

    /// Plays `uri`; with a `context`, that playlist goes on after the song.
    /// The timeout leaves Spotify time to launch.
    static func script(forURI uri: String, context: String? = nil) -> String {
        let inContext = context.map { " in context \"\(AppleMusicScripts.escaped($0))\"" } ?? ""
        return """
        with timeout of 10 seconds
            tell application "Spotify" to play track "\(AppleMusicScripts.escaped(uri))"\(inContext)
        end timeout
        """
    }

    /// Returns whether Spotify accepted the command.
    static func play(uri: String, context: String? = nil) async -> Bool {
        if case .success = await runner.run(script(forURI: uri, context: context)) { true } else { false }
    }

    /// Shows a playlist (or Liked Songs) in the Spotify app.
    static func open(uri: String) {
        let target = uri.hasSuffix(":collection") ? "spotify:collection:tracks" : uri
        guard let url = URL(string: target) else { return }
        NSWorkspace.shared.open(url)
    }
}

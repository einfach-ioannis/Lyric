import Foundation
import Testing
@testable import Lyric

@MainActor
struct PlaylistSongsTests {
    @Test func readsNewAndOldRowsAndSkipsRemovedSongs() throws {
        let json = """
        {"next": "https://api.spotify.com/v1/more", "items": [
          {"item": {"name": "New", "uri": "spotify:track:1", "duration_ms": 1000, "artists": [{"name": "A"}],
            "album": {"images": [{"url": "https://i/640", "width": 640}, {"url": "https://i/300", "width": 300}, {"url": "https://i/64", "width": 64}]}}},
          {"track": {"name": "Old", "uri": "spotify:track:2", "duration_ms": 2000, "artists": [{"name": "B"}]}},
          {"track": null}, null,
          {"track": {"name": "Old", "uri": "spotify:track:2", "duration_ms": 2000}}
        ]}
        """
        let page = try SpotifyEndpoints.decoder().decode(SpotifyPlaylistSongsPage.self, from: Data(json.utf8)).page(offset: 50)
        #expect(page.songs.map(\.title) == ["New", "Old", "Old"])
        #expect(page.songs[0].artworkURL == URL(string: "https://i/300"))
        #expect(Set(page.songs.map(\.id)).count == 3)
        // Skipped rows still count, or the next page would repeat songs.
        #expect(page.nextOffset == 55)
    }

    @Test func parsesMusicSongs() {
        let output = "3\u{1E}ID1\u{1F}One\u{1F}A\u{1F}61,5\u{1E}ID2\u{1F}Two\u{1F}\u{1F}10\u{1E}"
        let page = AppleMusicScripts.parseSongs(output, offset: 0)
        #expect(page.songs.map(\.trackID) == ["ID1", "ID2"])
        #expect(page.songs[0].duration == 61.5)
        #expect(page.nextOffset == 2)
        #expect(AppleMusicScripts.parseSongs("3\u{1E}ID3\u{1F}T\u{1F}A\u{1F}1\u{1E}", offset: 2).nextOffset == nil)
        #expect(AppleMusicScripts.parseSongs(nil, offset: 0).nextOffset == nil)
    }

    @Test func loadsBatchesAndRetriesAfterAnError() async throws {
        var calls: [Int] = []
        let summary = PlaylistSummary(id: "p", name: "P", detail: "", artworkURL: nil, source: .spotify)
        let list = PlaylistSongList(playlist: summary) { offset in
            calls.append(offset)
            if calls.count == 2 { throw SpotifyError.rateLimited }
            let song = PlaylistSong(id: "\(offset)", trackID: "t", title: "T", artist: "", duration: 1, artworkURL: nil)
            return PlaylistSongPage(songs: [song], nextOffset: offset == 0 ? 50 : nil)
        }
        for _ in 0..<4 {
            list.loadMore()
            list.loadMore() // ignored while loading
            while list.isLoading { await Task.yield() }
        }
        #expect(calls == [0, 50, 50])
        #expect(list.songs.count == 2)
        #expect(!list.hasMore && list.errorMessage == nil)
    }

    @Test func findsTheNextLyricLine() {
        let lines = [1.0, 5.0, 9.0].enumerated().map { LyricLine(id: $0.offset, time: $0.element, text: "x") }
        let lyrics = Lyrics(lines: lines, isSynced: true)
        #expect(lyrics.nextLineTime(after: 0) == 1)
        #expect(lyrics.nextLineTime(after: 5) == 9)
        #expect(lyrics.nextLineTime(after: 9) == nil)
    }
}

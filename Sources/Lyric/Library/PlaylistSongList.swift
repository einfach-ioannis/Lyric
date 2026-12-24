import Observation

/// The playlist opened in the Playlists tab, loading its songs batch by batch while scrolling.
@Observable
final class PlaylistSongList {
    let playlist: PlaylistSummary
    private(set) var songs: [PlaylistSong] = []
    private(set) var isLoading = false
    private(set) var errorMessage: String?

    private var nextOffset: Int? = 0
    @ObservationIgnored private var task: Task<Void, Never>?
    @ObservationIgnored private let fetch: (Int) async throws -> PlaylistSongPage

    var hasMore: Bool { nextOffset != nil }

    init(playlist: PlaylistSummary, fetch: @escaping (Int) async throws -> PlaylistSongPage) {
        self.playlist = playlist
        self.fetch = fetch
    }

    /// Loads the next batch; does nothing while one is loading or when everything is here.
    func loadMore() {
        guard !isLoading, let offset = nextOffset else { return }
        isLoading = true
        errorMessage = nil
        task = Task {
            do {
                let page = try await fetch(offset)
                guard !Task.isCancelled else { return }
                songs += page.songs
                nextOffset = page.nextOffset
            } catch {
                guard !Task.isCancelled else { return }
                errorMessage = error.localizedDescription
            }
            isLoading = false
        }
    }

    func cancel() {
        task?.cancel()
    }
}

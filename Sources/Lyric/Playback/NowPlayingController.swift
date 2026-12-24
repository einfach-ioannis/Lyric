import AppKit
import Observation
import SwiftUI

/// The single source of truth for what is playing, shared by the menu bar label and popover.
@Observable
final class NowPlayingController {
    private(set) var track: Track?
    private(set) var isPlaying = false {
        didSet {
            guard isPlaying != oldValue else { return }
            updatePausedLong()
            scheduleNextLyric()
            startPolling()
        }
    }
    /// True once playback has stayed paused past `pauseCollapseDelay`, so short pauses keep the full menu bar item.
    private(set) var isPausedLong = false
    @ObservationIgnored private var pausedLongTask: Task<Void, Never>?
    private let pauseCollapseDelay: Duration = .seconds(10)
    private(set) var artwork: NSImage?
    /// The cover, blurred for the background. Stays until the next song's is ready.
    private(set) var backdrop: NSImage?
    private(set) var accent: Color = .white
    private(set) var lyrics: LyricsState = .idle
    private(set) var currentLyricIndex: Int?
    private(set) var needsAutomationPermission = false
    /// Shuffle, repeat and volume (0...100) as reported by the player. `nil` while unknown.
    private(set) var isShuffling: Bool?
    private(set) var isRepeating: Bool?
    private(set) var volume: Double?

    /// Playback position is interpolated between polls from this anchor.
    private var anchorPosition: TimeInterval = 0
    private var anchorDate: Date = .now

    /// When the person last changed these locally; a poll arriving sooner may still carry the old value.
    @ObservationIgnored private var shuffleChangedAt: Date = .distantPast
    @ObservationIgnored private var repeatChangedAt: Date = .distantPast
    @ObservationIgnored private var volumeChangedAt: Date = .distantPast
    private let localChangeHold: TimeInterval = 1.5

    @ObservationIgnored private let bridge = PlayerBridge()
    @ObservationIgnored private var isRefreshing = false
    @ObservationIgnored private var refreshQueued = false
    /// Counts commands sent, so a reading that started before one can be told apart.
    @ObservationIgnored private var commandGeneration = 0
    @ObservationIgnored private let lyricsService = LyricsService()
    @ObservationIgnored private var pollTask: Task<Void, Never>?
    @ObservationIgnored private var lyricTask: Task<Void, Never>?
    @ObservationIgnored private var watchers: Set<Watcher> = []
    @ObservationIgnored private var trackChangedAt: Date = .distantPast
    @ObservationIgnored private var detailsTask: Task<Void, Never>?
    @ObservationIgnored private var artworkTask: Task<Void, Never>?
    /// When the last artwork attempt for the current track finished without an image.
    @ObservationIgnored private var artworkFailedAt: Date?
    private let artworkRetryInterval: TimeInterval = 4
    @ObservationIgnored private var observers: [any NSObjectProtocol] = []

    /// Lyrics are shown a touch early so the highlight lands as the line begins.
    private let lyricLead: TimeInterval = 0.25

    /// The point in the lyrics that matches the song at `date`.
    func lyricTime(at date: Date) -> TimeInterval {
        position(at: date) + lyricLead
    }

    /// Plays from the point where `line` is sung.
    func seek(to line: LyricLine) {
        seek(to: line.time)
    }

    var loadedLyrics: Lyrics? {
        if case .loaded(let lyrics) = lyrics { lyrics } else { nil }
    }

    var currentLyricLine: LyricLine? {
        guard case .loaded(let lyrics) = lyrics, let currentLyricIndex else { return nil }
        return lyrics.lines[currentLyricIndex]
    }

    func position(at date: Date) -> TimeInterval {
        guard let track else { return 0 }
        let elapsed = isPlaying ? date.timeIntervalSince(anchorDate) : 0
        let position = max(anchorPosition + elapsed, 0)
        return track.duration > 0 ? min(position, track.duration) : position
    }

    func progress(at date: Date) -> Double {
        guard let duration = track?.duration, duration > 0 else { return 0 }
        return position(at: date) / duration
    }

    // MARK: Lifecycle

    func start() {
        guard observers.isEmpty else { return }
        updatePausedLong()

        let center = DistributedNotificationCenter.default()
        for source in PlayerSource.allCases {
            let observer = center.addObserver(forName: source.playbackNotification, object: nil, queue: .main) { [weak self] _ in
                Task { @MainActor in
                    self?.refresh()
                }
            }
            observers.append(observer)
        }

        refresh()
        startPolling()
    }

    /// Something on screen that follows the song closely.
    enum Watcher {
        case popover, lockScreen, menuBarLyrics
    }

    /// Tells the controller what is on screen. With nothing watching, it leaves the player mostly
    /// alone: the players announce song changes, play and pause themselves.
    func setWatching(_ watcher: Watcher, _ isWatching: Bool) {
        let wasWatched = isWatched
        if isWatching {
            watchers.insert(watcher)
        } else {
            watchers.remove(watcher)
        }
        guard isWatched != wasWatched else { return }
        updateLyricIndex()
        if isWatched { refresh() }
        startPolling()
    }

    private var isWatched: Bool { !watchers.isEmpty }

    private var pollInterval: Duration {
        // Covers often arrive late or wrong right after a song starts.
        let isSettling = track != nil
            && Date.now.timeIntervalSince(trackChangedAt) < (artwork == nil ? 60 : 10)
        if isWatched || isSettling {
            return isPlaying ? .seconds(2) : .seconds(3)
        }
        return isPlaying ? .seconds(10) : .seconds(15)
    }

    /// Reads the player now and then, for what it doesn't announce (seeking, volume, shuffle).
    private func startPolling() {
        guard !observers.isEmpty else { return }
        pollTask?.cancel()
        pollTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let interval = self?.pollInterval else { return }
                try? await Task.sleep(for: interval, tolerance: interval / 10)
                guard !Task.isCancelled else { return }
                self?.refresh()
            }
        }
    }

    /// Wakes up exactly when the next line begins, instead of checking all the time.
    private func scheduleNextLyric() {
        lyricTask?.cancel()
        lyricTask = nil
        guard isWatched, isPlaying, let loadedLyrics else { return }
        let time = lyricTime(at: .now)
        guard let next = loadedLyrics.nextLineTime(after: time) else { return }
        lyricTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(max(next - time, 0.05)), tolerance: .milliseconds(20))
            guard !Task.isCancelled else { return }
            self?.updateLyricIndex()
        }
    }

    /// Reads the player in the background. Only one read runs at a time; a refresh asked for
    /// meanwhile runs right after it.
    func refresh() {
        guard !isRefreshing else {
            refreshQueued = true
            return
        }
        isRefreshing = true
        let generation = commandGeneration
        Task {
            let reading = await bridge.read(preferring: track?.source)
            isRefreshing = false
            // A command sent while reading makes the reading stale; the queued refresh after it is current.
            if generation == commandGeneration {
                apply(reading)
            } else {
                refreshQueued = true
            }
            if refreshQueued {
                refreshQueued = false
                refresh()
            }
        }
    }

    private func apply(_ reading: PlaybackReading) {
        switch reading {
        case .snapshot(let snapshot):
            apply(snapshot)
        case .nothingPlaying:
            needsAutomationPermission = false
            clear()
        case .permissionDenied:
            needsAutomationPermission = true
            clear()
        }
    }

    private func send(_ command: PlayerCommand, to source: PlayerSource) {
        commandGeneration += 1
        bridge.send(command, to: source)
    }

    // MARK: Controls

    func togglePlayPause() {
        guard let track else { return }
        reanchor(to: position(at: .now))
        isPlaying.toggle()
        send(.playPause, to: track.source)
        scheduleRefresh()
    }

    func nextTrack() {
        guard let track else { return }
        send(.nextTrack, to: track.source)
        scheduleRefresh()
    }

    func previousTrack() {
        guard let track else { return }
        send(.previousTrack, to: track.source)
        scheduleRefresh()
    }

    func seek(to time: TimeInterval) {
        guard let track else { return }
        reanchor(to: time)
        send(.seek(time), to: track.source)
        updateLyricIndex()
    }

    func toggleShuffle() {
        guard let track else { return }
        let enabled = !(isShuffling ?? false)
        isShuffling = enabled
        shuffleChangedAt = .now
        send(.setShuffle(enabled), to: track.source)
        scheduleRefresh()
    }

    func toggleRepeat() {
        guard let track else { return }
        let enabled = !(isRepeating ?? false)
        isRepeating = enabled
        repeatChangedAt = .now
        send(.setRepeat(enabled), to: track.source)
        scheduleRefresh()
    }

    /// Called continuously while a slider drags, so only whole-step changes reach the player.
    func setVolume(_ volume: Double) {
        guard let track else { return }
        let clamped = VolumeLevel.clamped(volume)
        let previous = self.volume
        self.volume = clamped
        volumeChangedAt = .now
        guard VolumeLevel.needsSend(from: previous, to: clamped) else { return }
        send(.setVolume(VolumeLevel.step(clamped)), to: track.source)
    }

    func openSourceApp() {
        guard let source = track?.source,
              let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: source.bundleIdentifier)
        else { return }
        NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration())
    }

    // MARK: State updates

    private func apply(_ snapshot: PlaybackSnapshot) {
        needsAutomationPermission = false
        let trackChanged = snapshot.track.id != track?.id
        let drift = abs(position(at: .now) - snapshot.position)

        if trackChanged || drift > 0.75 || snapshot.isPlaying != isPlaying {
            reanchor(to: snapshot.position)
        }
        isPlaying = snapshot.isPlaying
        applyModes(from: snapshot)

        if trackChanged {
            track = snapshot.track
            trackChangedAt = .now
            loadDetails(for: snapshot.track)
            startPolling()
        } else if snapshot.track.artworkURL != track?.artworkURL {
            // Spotify often reports the previous cover (or none) right as a track changes.
            track = snapshot.track
            loadArtwork(for: snapshot.track)
        } else if artwork == nil, artworkTask == nil,
                  let failedAt = artworkFailedAt, Date.now.timeIntervalSince(failedAt) > artworkRetryInterval {
            loadArtwork(for: snapshot.track)
        }
        updateLyricIndex()
    }

    /// Shuffle, repeat and volume follow the player except shortly after a local change.
    private func applyModes(from snapshot: PlaybackSnapshot) {
        let now = Date.now
        if now.timeIntervalSince(shuffleChangedAt) > localChangeHold, snapshot.isShuffling != isShuffling {
            isShuffling = snapshot.isShuffling
        }
        if now.timeIntervalSince(repeatChangedAt) > localChangeHold, snapshot.isRepeating != isRepeating {
            isRepeating = snapshot.isRepeating
        }
        if now.timeIntervalSince(volumeChangedAt) > localChangeHold, snapshot.volume != volume {
            volume = snapshot.volume
        }
    }

    private func clear() {
        guard track != nil else { return }
        isShuffling = nil
        isRepeating = nil
        volume = nil
        detailsTask?.cancel()
        artworkTask?.cancel()
        artworkTask = nil
        artworkFailedAt = nil
        track = nil
        isPlaying = false
        artwork = nil
        backdrop = nil
        accent = .white
        lyrics = .idle
        currentLyricIndex = nil
    }

    private func updatePausedLong() {
        pausedLongTask?.cancel()
        if isPlaying {
            isPausedLong = false
            return
        }
        pausedLongTask = Task { [weak self, pauseCollapseDelay] in
            try? await Task.sleep(for: pauseCollapseDelay)
            guard !Task.isCancelled, let self, !self.isPlaying else { return }
            self.isPausedLong = true
        }
    }

    private func reanchor(to position: TimeInterval) {
        anchorPosition = position
        anchorDate = .now
    }

    private func updateLyricIndex() {
        defer { scheduleNextLyric() }
        guard case .loaded(let lyrics) = lyrics else {
            if currentLyricIndex != nil { currentLyricIndex = nil }
            return
        }
        let index = lyrics.lineIndex(at: lyricTime(at: .now))
        if index != currentLyricIndex {
            currentLyricIndex = index
        }
    }

    private func scheduleRefresh() {
        Task {
            try? await Task.sleep(for: .milliseconds(350))
            refresh()
        }
    }

    private func loadDetails(for track: Track) {
        detailsTask?.cancel()
        artwork = nil
        lyrics = .loading
        currentLyricIndex = nil

        loadArtwork(for: track)
        loadLyrics(for: track)
    }

    /// Asks LRCLIB again for the current song, skipping anything remembered.
    func reloadLyrics() {
        guard let track else { return }
        detailsTask?.cancel()
        withAnimation(Theme.Motion.lyric) {
            lyrics = .loading
        }
        loadLyrics(for: track, reload: true)
    }

    private func loadLyrics(for track: Track, reload: Bool = false) {
        detailsTask = Task {
            let loadedLyrics = await lyricsService.lyrics(for: track, reload: reload)
            guard !Task.isCancelled, self.track?.id == track.id else { return }
            withAnimation(Theme.Motion.lyric) {
                lyrics = loadedLyrics
            }
            updateLyricIndex()
        }
    }

    private func loadArtwork(for track: Track) {
        artworkTask?.cancel()
        artworkFailedAt = nil
        artworkTask = Task {
            let artworkData = await artworkData(for: track)
            guard !Task.isCancelled, self.track?.id == track.id else { return }
            artworkTask = nil
            if let artworkData, let image = NSImage(data: artworkData) {
                artwork = image
                async let blurred = ArtworkBlur.backdrop(from: artworkData)
                let newAccent = await ArtworkPalette.accent(from: artworkData) ?? .white
                let newBackdrop = await blurred
                guard !Task.isCancelled, self.track?.id == track.id else { return }
                accent = newAccent
                backdrop = newBackdrop
            } else {
                artworkFailedAt = .now
                if artwork == nil {
                    accent = .white
                    backdrop = nil
                }
            }
        }
    }

    private func artworkData(for track: Track) async -> Data? {
        if track.source == .appleMusic, let embedded = await bridge.musicArtworkData() {
            return embedded
        }
        if let url = track.artworkURL, let downloaded = await ArtworkFetcher.download(url) {
            return downloaded
        }
        return await ArtworkFetcher.search(title: track.title, artist: track.artist)
    }
}

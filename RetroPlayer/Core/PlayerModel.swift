import Foundation
import Observation

/// The player's brain: a stack of menu screens plus playback, driven by hardware-style buttons.
/// It knows nothing about how the device looks.
@MainActor
@Observable
final class PlayerModel {
    enum Source: Equatable { case playlists, albums, liked, collection(Collection) }

    enum Action: Equatable {
        case open(String, Source)
        case nowPlaying, settings, skins, fullScreen, haptics, shuffle, signIn, demo, signOut, openSpotify
        case style(Skin.Style)
        case skin(String)
        case play(Track)
    }

    struct Row: Equatable {
        var title: String
        var detail = ""
        var action: Action
        var opensScreen = false
    }

    struct Screen: Identifiable, Equatable {
        enum Kind: Equatable { case menu, list(Source), nowPlaying }
        let id = UUID()
        var title: String
        var kind = Kind.menu
        var rows: [Row] = []
        var selection = 0
        var nextOffset: Int?
        var isLoading = false
        var error: String?
    }

    /// What the hand should notice.
    enum Feel: Sendable {
        /// One step of a scroll.
        case step
        /// Pushing against the start or end of a list.
        case edge
        case problem
    }

    enum HapticStrength: String, CaseIterable, Sendable {
        case strong = "Strong", medium = "Medium", light = "Light", off = "Off"
    }

    /// Things only the app can do, such as showing a sign-in sheet.
    struct Host {
        var signIn: @MainActor () async throws -> MusicService
        var signOut: @MainActor () async -> Void
        var openSpotify: @MainActor () -> Void
        var saveSkin: @MainActor (String) -> Void
        var saveFullScreen: @MainActor (Bool) -> Void
        var saveHaptics: @MainActor (HapticStrength) -> Void
        var feel: @MainActor (Feel) -> Void
        /// The phone's own volume, from 0 to 1.
        var phoneVolume: @MainActor () -> Double
        /// Returns false if the phone's volume can't be changed.
        var setPhoneVolume: @MainActor (Double) -> Bool
    }

    private(set) var stack: [Screen] = []
    private(set) var playback: PlaybackState?
    private(set) var skin: Skin
    /// What the user asked for. Some players keep their own shape: see `fillsScreen`.
    private(set) var wantsFullScreen: Bool
    private(set) var notice: String?
    private(set) var haptics: HapticStrength
    /// The volume to show, for a moment after it changes.
    private(set) var shownVolume: Double?
    /// In Now Playing, whether scrolling moves through the song and not the volume.
    private(set) var isScrubbing = false

    @ObservationIgnored private var service: MusicService?
    @ObservationIgnored let host: Host
    @ObservationIgnored private var pendingPlay: PlayTarget?
    @ObservationIgnored private var commandCount = 0
    @ObservationIgnored private var seekTask: Task<Void, Never>?
    @ObservationIgnored private var isSigningIn = false
    @ObservationIgnored private var volumeTask: Task<Void, Never>?
    @ObservationIgnored private var hideVolumeTask: Task<Void, Never>?
    @ObservationIgnored private var stopScrubbingTask: Task<Void, Never>?
    @ObservationIgnored private var lastVolumeStep = Date.distantPast
    /// Pushing on at the end of a list is felt once, not on every step.
    @ObservationIgnored private var isAtEdge = false

    var screen: Screen { stack[stack.count - 1] }
    var fillsScreen: Bool { wantsFullScreen && skin.shape.fitsFullScreen }
    var canGoBack: Bool { stack.count > 1 }

    init(service: MusicService?, skinID: String?, fullScreen: Bool = false,
         haptics: HapticStrength = .strong, host: Host) {
        self.service = service
        self.host = host
        wantsFullScreen = fullScreen
        self.haptics = haptics
        skin = Skin.all.first { $0.id == skinID } ?? Skin.all[0]
        stack = [home()]
    }

    // MARK: Buttons

    func scroll(_ steps: Int) {
        guard steps != 0 else { return }
        notice = nil
        if screen.kind == .nowPlaying {
            // Clockwise means more. So does up, although it moves backwards through a list.
            let more = switch skin.shape.controls {
            case .wheel, .keysAndWheel: steps
            default: -steps
            }
            return isScrubbing ? scrub(more) : changeVolume(more)
        }
        let top = stack.count - 1
        let target = min(max(stack[top].selection + steps, 0), max(stack[top].rows.count - 1, 0))
        guard target != stack[top].selection else { return bump() }
        isAtEdge = false
        stack[top].selection = target
        host.feel(.step)
        rowAppeared(target)
    }

    /// Fetches the next page when the end of the list is getting close.
    func rowAppeared(_ row: Int) {
        if screen.nextOffset != nil, row >= screen.rows.count - 15 { loadMore(screen.id) }
    }

    func select() {
        notice = nil
        if screen.kind == .nowPlaying {
            guard playback?.track != nil else { return }
            isScrubbing ? stopScrubbing() : startScrubbing()
            return
        }
        if screen.error != nil { return loadMore(screen.id) }
        guard screen.rows.indices.contains(screen.selection) else { return }
        perform(screen.rows[screen.selection].action)
    }

    func select(row: Int) {
        guard screen.rows.indices.contains(row) else { return }
        stack[stack.count - 1].selection = row
        select()
    }

    func back() {
        notice = nil
        if stack.count > 1 { stack.removeLast() }
        leaveNowPlaying()
    }

    func goHome() {
        notice = nil
        stack = [home()]
        leaveNowPlaying()
    }

    /// For assistive technologies, which only know "more" and "less".
    func adjust(more: Bool) {
        let isWheel = skin.shape.controls == .wheel || skin.shape.controls == .keysAndWheel
        let step = screen.kind == .nowPlaying && !isWheel ? -1 : 1
        scroll(more ? step : -step)
    }

    func playPause() {
        guard let state = playback, state.track != nil else {
            return command { try await $0.resume() }
        }
        rebase { $0.isPlaying.toggle() }
        command { state.isPlaying ? try await $0.pause() : try await $0.resume() }
    }

    func next() { command { try await $0.next() } }
    func previous() { command { try await $0.previous() } }

    /// Moves the position at once, then tells the service when the finger or wheel stops.
    func seek(to position: TimeInterval) {
        guard let track = playback?.track, service != nil else { return }
        let target = min(max(position, 0), max(track.duration - 1, 0))
        rebase { $0.progress = target }
        commandCount += 1
        seekTask?.cancel()
        seekTask = Task {
            try? await Task.sleep(for: .milliseconds(400))
            guard !Task.isCancelled else { return }
            command { try await $0.seek(to: target) }
        }
    }

    // MARK: Volume

    private func changeVolume(_ steps: Int) {
        let source = playback?.volume ?? .phone
        let current: Double
        switch source {
        case .phone: current = shownVolume ?? host.phoneVolume()
        case .remote(let level): current = level
        case .fixed:
            notice = "\(playback?.deviceName ?? "This device") doesn't let other apps change its volume."
            return
        }
        // About one and a half turns of the wheel from silent to full.
        let target = min(max(current + Double(steps) / 32, 0), 1)
        lastVolumeStep = Date()
        guard target != current else {
            showVolume(target)
            return bump()
        }
        if source == .phone {
            guard host.setPhoneVolume(target) else {
                notice = "Use the buttons on the side of your phone to change the volume."
                return
            }
        } else {
            playback?.volume = .remote(target)
            commandCount += 1
            volumeTask?.cancel()
            volumeTask = Task {
                try? await Task.sleep(for: .milliseconds(250))
                guard !Task.isCancelled else { return }
                command { try await $0.setVolume(target) }
            }
        }
        isAtEdge = false
        showVolume(target)
        host.feel(.step)
    }

    /// Call when the phone's volume changes, such as with its side buttons.
    func phoneVolumeChanged(to level: Double) {
        // Our own changes come back here too, rounded.
        guard screen.kind == .nowPlaying, Date().timeIntervalSince(lastVolumeStep) > 0.5 else { return }
        showVolume(level)
    }

    private func showVolume(_ level: Double) {
        shownVolume = level
        hideVolumeTask?.cancel()
        hideVolumeTask = Task {
            try? await Task.sleep(for: .seconds(1.5))
            if !Task.isCancelled { shownVolume = nil }
        }
    }

    private func startScrubbing() {
        isScrubbing = true
        shownVolume = nil
        stopScrubbingTask?.cancel()
        stopScrubbingTask = Task {
            try? await Task.sleep(for: .seconds(6))
            if !Task.isCancelled { isScrubbing = false }
        }
    }

    private func stopScrubbing() {
        stopScrubbingTask?.cancel()
        isScrubbing = false
    }

    private func leaveNowPlaying() {
        stopScrubbing()
        hideVolumeTask?.cancel()
        shownVolume = nil
    }

    // MARK: Playback updates

    /// Call when the app comes to the front. Finishes a play that was waiting for Spotify to open.
    func becameActive() async {
        if let target = pendingPlay, let service {
            pendingPlay = nil
            do {
                try await service.play(target)
                notice = nil
            } catch { report(error) }
        }
        await refresh()
    }

    func refresh() async {
        guard let service else { return }
        let before = commandCount
        do {
            let state = try await service.playbackState()
            // Drop answers that were overtaken by a button press.
            if before == commandCount { playback = state }
        } catch MusicError.signedOut {
            report(MusicError.signedOut)
        } catch {} // A missed update is harmless: the next one catches up.
    }

    /// Seconds until the next update. Kept long because Spotify limits total requests.
    func pollDelay(now: Date = Date()) -> Double {
        guard let playback, playback.isPlaying, let track = playback.track else { return 20 }
        return min(10, max(1, track.duration - playback.progress(at: now) + 0.5))
    }

    // MARK: Internals

    private func home() -> Screen {
        guard service != nil else {
            return Screen(title: "Welcome", rows: [
                Row(title: "Sign in to Spotify", action: .signIn),
                Row(title: "Try the Demo", action: .demo),
                Row(title: "Skins", action: .skins, opensScreen: true),
            ])
        }
        return Screen(title: "Music", rows: [
            Row(title: "Playlists", action: .open("Playlists", .playlists), opensScreen: true),
            Row(title: "Albums", action: .open("Albums", .albums), opensScreen: true),
            Row(title: "Liked Songs", action: .open("Liked Songs", .liked), opensScreen: true),
            Row(title: "Now Playing", action: .nowPlaying, opensScreen: true),
            Row(title: "Shuffle", action: .shuffle),
            Row(title: "Settings", action: .settings, opensScreen: true),
        ])
    }

    private func settingsRows() -> [Row] {
        [
            Row(title: "Skins", action: .skins, opensScreen: true),
            Row(title: "Full Screen: \(wantsFullScreen ? "On" : "Off")", action: .fullScreen),
            Row(title: "Haptics: \(haptics.rawValue)", action: .haptics),
            Row(title: "Open Spotify", action: .openSpotify),
            Row(title: "Sign Out", action: .signOut),
        ]
    }

    private func perform(_ action: Action) {
        switch action {
        case .open(let title, let source):
            let new = Screen(title: title, kind: .list(source), nextOffset: 0)
            stack.append(new)
            loadMore(new.id)
        case .nowPlaying:
            stack.append(Screen(title: "Now Playing", kind: .nowPlaying))
        case .settings:
            stack.append(Screen(title: "Settings", rows: settingsRows()))
        case .fullScreen:
            wantsFullScreen.toggle()
            host.saveFullScreen(wantsFullScreen)
            stack[stack.count - 1].rows = settingsRows()
            if wantsFullScreen, !fillsScreen { notice = "\(skin.name) keeps its own shape. Other skins will fill the screen." }
        case .haptics:
            let all = HapticStrength.allCases
            haptics = all[(all.firstIndex(of: haptics)! + 1) % all.count]
            host.saveHaptics(haptics)
            stack[stack.count - 1].rows = settingsRows()
            host.feel(.step)
        case .skins:
            let styles = Skin.Style.allCases
            stack.append(Screen(title: "Skins", rows: styles.map {
                Row(title: $0.rawValue, detail: "\($0.skins.count) players", action: .style($0), opensScreen: true)
            }, selection: styles.firstIndex(of: skin.style) ?? 0))
        case .style(let style):
            stack.append(Screen(title: style.rawValue, rows: style.skins.map { Row(title: $0.name, detail: $0.basis, action: .skin($0.id)) },
                                selection: style.skins.firstIndex(of: skin) ?? 0))
        case .skin(let id):
            skin = Skin.all.first { $0.id == id } ?? skin
            host.saveSkin(skin.id)
        case .shuffle:
            let on = !(playback?.shuffle ?? false)
            rebase { $0.shuffle = on }
            notice = "Shuffle \(on ? "on" : "off")"
            command { try await $0.setShuffle(on) }
        case .play(let track):
            play(track)
        case .openSpotify:
            host.openSpotify()
        case .demo:
            service = DemoService()
            goHome()
        case .signIn:
            guard !isSigningIn else { return }
            isSigningIn = true
            Task {
                defer { isSigningIn = false }
                do {
                    service = try await host.signIn()
                    goHome()
                    await refresh()
                } catch is CancellationError {
                } catch { report(error) }
            }
        case .signOut:
            service = nil
            playback = nil
            pendingPlay = nil
            goHome()
            Task { await host.signOut() }
        }
    }

    private func play(_ track: Track) {
        guard let service else { return }
        let target: PlayTarget
        if case .list(.collection(let collection)) = screen.kind {
            target = .context(uri: collection.uri, position: track.position)
        } else {
            let uris = screen.rows.dropFirst(screen.selection).prefix(100).compactMap { row -> String? in
                if case .play(let track) = row.action { track.uri } else { nil }
            }
            target = .tracks(uris)
        }
        playback = PlaybackState(track: track, isPlaying: true, shuffle: playback?.shuffle ?? false,
                                 deviceName: playback?.deviceName)
        stack.append(Screen(title: "Now Playing", kind: .nowPlaying))
        commandCount += 1
        Task {
            do {
                try await service.play(target)
                await refreshSoon()
            } catch {
                rebase { $0.isPlaying = false }
                report(error)
                if error as? MusicError == .noDevice {
                    pendingPlay = target
                    host.openSpotify()
                }
            }
        }
    }

    private func command(_ run: @escaping (MusicService) async throws -> Void) {
        guard let service else { return }
        notice = notice?.hasPrefix("Shuffle") == true ? notice : nil
        commandCount += 1
        Task {
            do { try await run(service) } catch { report(error) }
            await refreshSoon()
        }
    }

    /// Spotify takes a moment to report a change after accepting it.
    private func refreshSoon() async {
        let current = commandCount
        try? await Task.sleep(for: .milliseconds(700))
        if current == commandCount { await refresh() }
    }

    private func scrub(_ steps: Int) {
        startScrubbing() // Any movement restarts the clock.
        guard let state = playback, let track = state.track else { return }
        let now = state.progress(at: Date())
        if steps < 0 ? now <= 0 : now >= track.duration - 1 { return bump() }
        isAtEdge = false
        seek(to: now + Double(steps) * 5)
        host.feel(.step)
    }

    private func bump() {
        if !isAtEdge { host.feel(.edge) }
        isAtEdge = true
    }

    private func rebase(_ change: (inout PlaybackState) -> Void) {
        guard var state = playback else { return }
        let now = Date()
        state.progress = state.progress(at: now)
        state.fetchedAt = now
        change(&state)
        playback = state
    }

    private func report(_ error: Error) {
        if error as? MusicError == .signedOut, service != nil {
            service = nil
            playback = nil
            goHome()
        }
        notice = error.localizedDescription
        host.feel(.problem)
    }

    private func loadMore(_ id: UUID) {
        guard let service, let index = stack.firstIndex(where: { $0.id == id }),
              case .list(let source) = stack[index].kind,
              let offset = stack[index].nextOffset, !stack[index].isLoading else { return }
        stack[index].isLoading = true
        stack[index].error = nil
        Task {
            var rows: [Row] = []
            var next: Int? = offset
            var failure: Error?
            do {
                switch source {
                case .playlists, .albums:
                    let page = source == .albums ? try await service.albums(offset: offset)
                                                 : try await service.playlists(offset: offset)
                    rows = page.items.map {
                        Row(title: $0.title, detail: $0.subtitle, action: .open($0.title, .collection($0)), opensScreen: true)
                    }
                    next = page.nextOffset
                case .liked, .collection:
                    let page: Page<Track>
                    if case .collection(let collection) = source {
                        page = try await service.tracks(in: collection, offset: offset)
                    } else {
                        page = try await service.likedTracks(offset: offset)
                    }
                    rows = page.items.map { Row(title: $0.title, detail: $0.artist, action: .play($0)) }
                    next = page.nextOffset
                }
            } catch { failure = error }

            if failure as? MusicError == .signedOut { return report(MusicError.signedOut) }
            // The user may have left this screen while it loaded.
            guard let index = stack.firstIndex(where: { $0.id == id }) else { return }
            stack[index].rows += rows
            stack[index].nextOffset = next
            stack[index].isLoading = false
            // With rows already showing, scrolling retries by itself.
            stack[index].error = stack[index].rows.isEmpty ? failure?.localizedDescription : nil
            if failure == nil, rows.isEmpty, next != nil { loadMore(id) }
        }
    }
}

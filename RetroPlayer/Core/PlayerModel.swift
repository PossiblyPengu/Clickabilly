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
        case nowPlaying, settings, skins, fullScreen, haptics, keyClicks, stayAwake, backlight, shuffle, shuffleSongs, repeatMode, volumeLimit, sleepTimer, covers, clock, signIn, demo, signOut, openSpotify
        case style(Skin.Style)
        case skin(String)
        /// Repaints the player in use.
        case colour(String), colours
        case shortcuts, nothing
        /// What the player lies on. Nil goes with the player.
        case surfaces, surface(String?)
        case play(Track)
    }

    struct Row: Equatable {
        var title: String
        var detail = ""
        var action: Action
        var opensScreen = false
        /// A dot of colour, as 0xRRGGBB.
        var swatch: UInt32?
        /// Album sleeve, for the covers browser.
        var artworkURL: URL?
    }

    struct Screen: Identifiable, Equatable {
        enum Kind: Equatable { case menu, list(Source), nowPlaying, covers, clock }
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

    enum VolumeLimit: String, CaseIterable, Sendable {
        case off = "Off", sixty = "60%", eighty = "80%"

        var cap: Double? {
            switch self {
            case .off: nil
            case .sixty: 0.6
            case .eighty: 0.8
            }
        }

        func next() -> VolumeLimit {
            switch self {
            case .off: .sixty
            case .sixty: .eighty
            case .eighty: .off
            }
        }
    }

    enum Backlight: String, CaseIterable, Sendable {
        case off = "Off", fifteen = "15 seconds", thirty = "30 seconds"

        var interval: TimeInterval? {
            switch self {
            case .off: nil
            case .fifteen: 15
            case .thirty: 30
            }
        }

        func next() -> Backlight {
            switch self {
            case .off: .fifteen
            case .fifteen: .thirty
            case .thirty: .off
            }
        }
    }

    enum KeyClicks: String, CaseIterable, Sendable {
        case off = "Off", soft = "Soft", loud = "Loud"

        var volume: Float? {
            switch self {
            case .off: nil
            case .soft: 0.32
            case .loud: 0.85
            }
        }

        func next() -> KeyClicks {
            switch self {
            case .off: .soft
            case .soft: .loud
            case .loud: .off
            }
        }
    }

    /// The character of a control's mechanical click.
    enum KeyClickVoice: Hashable, CaseIterable, Sendable {
        case detent, tap, clack
    }

    enum SleepTimer: String, CaseIterable, Sendable {
        case off = "Off", fifteen = "15 minutes", thirty = "30 minutes", sixty = "60 minutes", ninety = "90 minutes"

        var interval: TimeInterval? {
            switch self {
            case .off: nil
            case .fifteen: 15 * 60
            case .thirty: 30 * 60
            case .sixty: 60 * 60
            case .ninety: 90 * 60
            }
        }

        func next() -> SleepTimer {
            switch self {
            case .off: .fifteen
            case .fifteen: .thirty
            case .thirty: .sixty
            case .sixty: .ninety
            case .ninety: .off
            }
        }
    }

    /// Things only the app can do, such as showing a sign-in sheet.
    struct Host {
        var signIn: @MainActor () async throws -> MusicService
        var signOut: @MainActor () async -> Void
        var openSpotify: @MainActor () -> Void
        var saveSkin: @MainActor (String) -> Void
        var saveFullScreen: @MainActor (Bool) -> Void
        var saveHaptics: @MainActor (HapticStrength) -> Void
        var saveKeyClicks: @MainActor (KeyClicks) -> Void
        var saveStayAwake: @MainActor (Bool) -> Void
        var saveBacklight: @MainActor (Backlight) -> Void
        var saveSurface: @MainActor (String?) -> Void
        var saveVolumeLimit: @MainActor (VolumeLimit) -> Void
        var feel: @MainActor (Feel) -> Void
        /// The phone's own volume, from 0 to 1.
        var phoneVolume: @MainActor () -> Double
        /// Returns false if the phone's volume can't be changed.
        var setPhoneVolume: @MainActor (Double) -> Bool
    }

    private(set) var stack: [Screen] = []
    private(set) var playback: PlaybackState?
    /// Locks the player's controls until the Hold switch is moved back.
    private(set) var isHeld = false
    /// True while the display is dimmed for inactivity.
    private(set) var isDimmed = false
    /// Kept even when nothing is playing, so the Home rows can change at once.
    private(set) var shuffle = false
    private(set) var repeatMode: RepeatMode = .off
    private(set) var skin: Skin
    /// What the user asked for. Some players keep their own shape: see `fillsScreen`.
    private(set) var wantsFullScreen: Bool
    /// Goes away by itself, unless it is about losing touch with Spotify.
    private(set) var notice: String? {
        didSet {
            hideNoticeTask?.cancel()
            guard notice != nil, failures < 3 else { return }
            hideNoticeTask = Task {
                try? await Task.sleep(for: .seconds(6))
                if !Task.isCancelled { notice = nil }
            }
        }
    }
    @ObservationIgnored private var hideNoticeTask: Task<Void, Never>?
    private(set) var haptics: HapticStrength
    /// How loud the wheel and button clicks are, or Off.
    private(set) var keyClicks: KeyClicks
    /// Stops the phone from locking itself while the app is in front.
    private(set) var staysAwake: Bool
    /// How long the display stays lit without input.
    private(set) var backlight: Backlight
    /// The loudest volume the player will set, wherever it controls playback.
    private(set) var volumeLimit: VolumeLimit
    /// The sleep timer's chosen duration. Off on every launch.
    private(set) var sleepTimer = SleepTimer.off
    /// Nil lets each player choose its own.
    private(set) var surface: Surface?
    /// The volume to show, for a moment after it changes.
    private(set) var shownVolume: Double?
    /// In Now Playing, whether scrolling moves through the song and not the volume.
    private(set) var isScrubbing = false
    /// The row number to show while racing through a long list.
    private(set) var shownPlace: Int?

    @ObservationIgnored private var service: MusicService?
    @ObservationIgnored let host: Host
    /// Changes with every sign-in and sign-out, so late answers for the last account can be dropped.
    @ObservationIgnored private var account = 0
    typealias Command = @MainActor (MusicService) async throws -> Void
    /// Waiting for the user to open Spotify.
    @ObservationIgnored private var pendingCommand: Command?
    @ObservationIgnored private var commandCount = 0
    /// Commands go out one at a time, so quick presses arrive in order.
    @ObservationIgnored private var lastCommand: Task<Void, Never>?
    /// True from a button press until Spotify reports its effect. What's on screen is newer than what Spotify says.
    @ObservationIgnored private var isSettling = false
    /// What each kind of button press is waiting to see. Several can be on their way together.
    @ObservationIgnored private var unsettled: [Effect: @MainActor (PlaybackState?) -> Bool] = [:]
    private enum Effect { case track, playing, position, volume, shuffle, repeatMode }
    @ObservationIgnored private var lastRefresh = Date.distantPast
    @ObservationIgnored private var lastActivity = Date()
    @ObservationIgnored private var lastInput = Date()
    @ObservationIgnored private var sleepTimerEndsAt: Date?
    @ObservationIgnored private var failures = 0
    /// The last song Spotify itself reported, which it may go on reporting after a skip.
    @ObservationIgnored private var reportedTrack: Track?
    /// The list that was played from, to show the next song without waiting.
    @ObservationIgnored private var queue: [Track] = []
    @ObservationIgnored private var seekTask: Task<Void, Never>?
    @ObservationIgnored private var isSigningIn = false
    @ObservationIgnored private var isShufflingSongs = false
    @ObservationIgnored private var volumeTask: Task<Void, Never>?
    @ObservationIgnored private var hideVolumeTask: Task<Void, Never>?
    @ObservationIgnored private var stopScrubbingTask: Task<Void, Never>?
    @ObservationIgnored private var lastPhoneVolumeSet = Date.distantPast
    @ObservationIgnored private var lastPhoneVolumeTarget: Double?
    @ObservationIgnored private var accelerator = ScrollAccelerator()
    @ObservationIgnored private var hidePlaceTask: Task<Void, Never>?
    /// Songs added to the queue here that haven't played yet.
    @ObservationIgnored private var queued: [Track] = []
    /// Lists that were left recently, to come back to the same place.
    @ObservationIgnored private var visited: [(list: Screen, left: Date)] = []
    /// Pushing on at the end of a list is felt once, not on every step.
    @ObservationIgnored private var isAtEdge = false

    var screen: Screen { stack[stack.count - 1] }
    var fillsScreen: Bool { wantsFullScreen && skin.shape.fitsFullScreen }
    var backdrop: Skin.Backdrop { surface?.backdrop ?? skin.backdrop }
    var canGoBack: Bool { stack.count > 1 }

    init(service: MusicService?, skinID: String?, fullScreen: Bool = false,
         haptics: HapticStrength = .strong, keyClicks: KeyClicks = .off, stayAwake: Bool = false,
         surfaceID: String? = nil, backlight: Backlight = .off, volumeLimit: VolumeLimit = .off, host: Host) {
        self.service = service
        self.host = host
        wantsFullScreen = fullScreen
        self.haptics = haptics
        self.keyClicks = keyClicks
        staysAwake = stayAwake
        self.backlight = backlight
        self.volumeLimit = volumeLimit
        surface = Surface.all.first { $0.id == surfaceID }
        skin = skinID.flatMap(Skin.find) ?? Skin.all[0]
        stack = [home()]
    }

    // MARK: Buttons

    func setHold(_ on: Bool) {
        noteActivity()
        guard on != isHeld else { return }
        isHeld = on
    }

    /// Wakes the display and restarts the quiet countdown.
    func noteActivity(at now: Date = Date()) {
        lastInput = now
        if isDimmed { isDimmed = false }
    }

    /// Dims the display once the chosen quiet interval has passed.
    func updateBacklight(now: Date = Date()) {
        guard let interval = backlight.interval else {
            if isDimmed { isDimmed = false }
            return
        }
        if !isDimmed, now.timeIntervalSince(lastInput) >= interval { isDimmed = true }
    }

    /// Whole minutes left on the sleep timer, rounded up, or nil when it is off.
    func sleepTimerMinutes(at now: Date = Date()) -> Int? {
        guard sleepTimer != .off, let end = sleepTimerEndsAt else { return nil }
        let left = end.timeIntervalSince(now)
        return left > 0 ? Int(ceil(left / 60)) : 1
    }

    /// Pauses playback when the sleep timer runs out.
    func updateSleepTimer(now: Date = Date()) {
        guard sleepTimer != .off, let end = sleepTimerEndsAt, now >= end else { return }
        sleepTimer = .off
        sleepTimerEndsAt = nil
        let wasPlaying = playback?.isPlaying == true
        if wasPlaying {
            rebase { $0.isPlaying = false }
            command(.playing, until: { $0?.isPlaying != true }) { try await $0.pause() }
        }
        notice = wasPlaying ? "Sleep timer ended. Playback paused." : "Sleep timer ended."
        updateSettings()
    }

    func scroll(_ steps: Int, at now: Date = Date()) {
        guard steps != 0, !isHeld else { return }
        noteActivity()
        if screen.kind == .clock { return }
        notice = nil
        if screen.kind == .nowPlaying {
            // Clockwise means more. So does up, although it moves backwards through a list.
            let more = switch skin.shape.controls {
            case .wheel, .keysAndWheel, .homeWheel: steps
            default: -steps
            }
            return isScrubbing ? scrub(more) : changeVolume(more)
        }
        let top = stack.count - 1
        var distance = steps
        if stack[top].rows.count > 30, stack[top].kind != .covers {
            let isKey = switch skin.shape.controls {
            case .brick, .joystick, .keypad, .crossPad: true
            default: false
            }
            let speed = accelerator.rowsPerStep(steps, at: now, isKey: isKey)
            distance *= speed
            if speed > 1 { showPlace() }
        }
        let target = min(max(stack[top].selection + distance, 0), max(stack[top].rows.count - 1, 0))
        guard target != stack[top].selection else {
            // Not the real end if more is on its way.
            if steps < 0 || stack[top].nextOffset == nil { bump() }
            return
        }
        isAtEdge = false
        stack[top].selection = target
        if shownPlace != nil { shownPlace = target + 1 }
        host.feel(.step)
        rowAppeared(target)
    }

    /// Fetches the next page when the end of the list is getting close.
    func rowAppeared(_ row: Int) {
        if screen.nextOffset != nil, row >= screen.rows.count - 30 { loadMore(screen.id) }
    }

    func select() {
        guard !isHeld else { return }
        noteActivity()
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
        guard !isHeld, screen.rows.indices.contains(row) else { return }
        stack[stack.count - 1].selection = row
        select()
    }

    /// Holding Select adds a song to the queue. On anything else it does the same as a press.
    func hold() {
        guard !isHeld else { return }
        noteActivity()
        guard screen.rows.indices.contains(screen.selection), case .play(let track) = screen.rows[screen.selection].action else { return select() }
        addToQueue(track)
    }

    func hold(row: Int) {
        guard !isHeld, screen.rows.indices.contains(row) else { return }
        stack[stack.count - 1].selection = row
        hold()
    }

    /// Jumps straight to Now Playing from anywhere.
    func showNowPlaying() {
        guard !isHeld else { return }
        noteActivity()
        notice = nil
        if let index = stack.firstIndex(where: { $0.kind == .nowPlaying }) {
            stack.removeSubrange((index + 1)...)
        } else {
            perform(.nowPlaying)
        }
    }

    private func addToQueue(_ track: Track) {
        guard let service else { return }
        notice = nil
        // Waits its turn, but doesn't change what is playing, so there is nothing to settle.
        let previous = lastCommand, account = account
        lastCommand = Task {
            await previous?.value
            guard account == self.account else { return }
            do {
                try await service.addToQueue(track)
                guard account == self.account else { return }
                queued.append(track)
                notice = "Added to queue: \(track.title)"
            } catch MusicError.noDevice {
                notice = "Play something first, then add to the queue."
                host.feel(.problem)
            } catch { report(error) }
        }
    }

    private func showPlace() {
        shownPlace = screen.selection + 1
        hidePlaceTask?.cancel()
        hidePlaceTask = Task {
            try? await Task.sleep(for: .seconds(0.7))
            if !Task.isCancelled { shownPlace = nil }
        }
    }

    /// Keeps a list for a while, so it opens at the same place without loading again.
    private func remember(_ screen: Screen) {
        guard case .list(let source) = screen.kind, !screen.rows.isEmpty else { return }
        var screen = screen
        screen.isLoading = false
        visited.removeAll { $0.list.kind == .list(source) }
        visited.append((screen, Date()))
        if visited.count > 12 { visited.removeFirst() }
    }

    private func recall(_ source: Source) -> Screen? {
        visited.removeAll { Date().timeIntervalSince($0.left) > 15 * 60 }
        return visited.first { $0.list.kind == .list(source) }?.list
    }

    func back() {
        guard !isHeld else { return }
        noteActivity()
        notice = nil
        shownPlace = nil
        if stack.count > 1 { remember(stack.removeLast()) }
        leaveNowPlaying()
    }

    func goHome() {
        guard !isHeld else { return }
        noteActivity()
        goHomeNow()
    }

    private func goHomeNow() {
        notice = nil
        shownPlace = nil
        stack.forEach(remember)
        stack = [home()]
        leaveNowPlaying()
    }

    /// For assistive technologies, which only know "more" and "less".
    func adjust(more: Bool) {
        let isWheel = switch skin.shape.controls {
        case .wheel, .keysAndWheel, .homeWheel: true
        default: false
        }
        let step = screen.kind == .nowPlaying && !isWheel ? -1 : 1
        scroll(more ? step : -step)
    }

    /// Moves the volume one step up or down from a dedicated volume key, on any screen.
    func adjustVolume(_ step: Int) {
        guard step != 0, !isHeld else { return }
        noteActivity()
        notice = nil
        changeVolume(step)
    }

    /// Steps through the repeat modes from a key some players have for it.
    func cycleRepeat() {
        guard !isHeld else { return }
        noteActivity()
        notice = nil
        setRepeatMode(repeatMode.next())
    }

    func playPause() {
        guard !isHeld else { return }
        noteActivity()
        let plays = playback?.isPlaying != true
        rebase { $0.isPlaying = plays }
        if plays {
            command(.playing, until: { $0?.isPlaying == true }, opensSpotify: true) { try await $0.resume() }
        } else {
            command(.playing, until: { $0?.isPlaying != true }) { try await $0.pause() }
        }
    }

    func next() {
        guard !isHeld else { return }
        noteActivity()
        let old = playback?.track
        if old != nil, let first = queued.first {
            queued.removeFirst()
            rebase {
                $0.track = first
                $0.progress = 0
                $0.isPlaying = true
            }
        } else if let old, playback?.shuffle != true, let index = queue.firstIndex(where: { $0.isSame(as: old) }), index + 1 < queue.count {
            rebase {
                $0.track = queue[index + 1]
                $0.progress = 0
                $0.isPlaying = true
            }
        }
        skip(from: old) { try await $0.next() }
    }

    func previous() {
        guard !isHeld else { return }
        noteActivity()
        // The song Spotify last reported is old news, unless it is the one to go back to.
        let index = queue.firstIndex { track in playback?.track.map(track.isSame) ?? false }
        let isOldNews = index.map { $0 == 0 || reportedTrack.map(queue[$0 - 1].isSame) != true } ?? false
        skip(from: playback?.track, reportedIsOld: isOldNews) { try await $0.previous() }
    }

    private func skip(from old: Track?, reportedIsOld: Bool = true, _ run: @escaping Command) {
        let progress = playback?.progress(at: Date()) ?? 0
        let known = [old, reportedIsOld ? reportedTrack : nil].compactMap { $0 }
        command(.track, until: { state in
            guard let state, let track = state.track else { return false }
            // Skipping can also restart the same song.
            return !known.contains { track.isSame(as: $0) } || state.progress + 2 < progress
        }, run)
    }

    /// Moves the position at once, then tells the service when the finger or wheel stops.
    func seek(to position: TimeInterval) {
        guard !isHeld, let track = playback?.track, service != nil else { return }
        noteActivity()
        let target = min(max(position, 0), max(track.duration - 1, 0))
        rebase { $0.progress = target }
        settleLater()
        seekTask?.cancel()
        seekTask = Task {
            try? await Task.sleep(for: .milliseconds(400))
            guard !Task.isCancelled else { return }
            command(.position, until: { abs(($0?.progress(at: Date()) ?? target) - target) < 6 }) { try await $0.seek(to: target) }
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
        let cap = volumeLimit.cap ?? 1
        let target = min(max(current + Double(steps) / 32, 0), cap)
        guard target != current else {
            showVolume(target)
            return bump()
        }
        if source == .phone {
            lastPhoneVolumeSet = Date()
            let changed = host.setPhoneVolume(target)
            lastPhoneVolumeTarget = changed ? target : nil
            guard changed else {
                notice = "Use the buttons on the side of your phone to change the volume."
                return
            }
        } else {
            setRemoteVolume(target)
        }
        isAtEdge = false
        showVolume(target)
        host.feel(.step)
    }

    private func setRemoteVolume(_ target: Double) {
        lastPhoneVolumeTarget = nil
        playback?.volume = .remote(target)
        settleLater()
        volumeTask?.cancel()
        volumeTask = Task {
            try? await Task.sleep(for: .milliseconds(250))
            guard !Task.isCancelled else { return }
            command(.volume, until: {
                if case .remote(let level)? = $0?.volume { abs(level - target) < 0.03 } else { true }
            }) { try await $0.setVolume(target) }
        }
    }

    /// Brings volume back under a chosen limit wherever the player controls it.
    private func enforceVolumeLimit() {
        guard let cap = volumeLimit.cap else { return }
        switch playback?.volume ?? .phone {
        case .phone:
            guard host.phoneVolume() > cap + 0.005 else { return }
            lastPhoneVolumeSet = Date()
            lastPhoneVolumeTarget = host.setPhoneVolume(cap) ? cap : nil
            if screen.kind == .nowPlaying { showVolume(cap) }
        case .remote(let level):
            guard level > cap + 0.005 else { return }
            setRemoteVolume(cap)
        case .fixed:
            break
        }
    }

    /// Call when the phone's volume changes, such as with its side buttons.
    func phoneVolumeChanged(to level: Double) {
        // Our own changes come back here too, rounded.
        let ownChange = Date().timeIntervalSince(lastPhoneVolumeSet) < 0.5
            && lastPhoneVolumeTarget.map { abs(level - $0) < 0.04 } == true
        if let cap = volumeLimit.cap, !ownChange, level > cap + 0.005 {
            lastPhoneVolumeSet = Date()
            lastPhoneVolumeTarget = host.setPhoneVolume(cap) ? cap : nil
            if screen.kind == .nowPlaying, playback?.volume ?? .phone == .phone { showVolume(cap) }
            return
        }
        guard !ownChange, screen.kind == .nowPlaying, playback?.volume ?? .phone == .phone else { return }
        showVolume(level)
    }

    private func showVolume(_ level: Double) {
        shownVolume = min(max(level, 0), volumeLimit.cap ?? 1)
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
        noteActivity()
        lastActivity = Date()
        if let pending = pendingCommand, let service {
            pendingCommand = nil
            let id = commandCount
            // Spotify needs a few seconds after opening before it can be controlled.
            for attempt in 1...4 {
                do {
                    try await pending(service)
                    guard id == commandCount else { return }
                    notice = nil
                    rebase { $0.isPlaying = true }
                    unsettled = [.playing: { $0?.isPlaying == true }]
                    return await settle(id)
                } catch _ where id != commandCount {
                    return // Another button was pressed meanwhile.
                } catch _ where Task.isCancelled {
                    pendingCommand = pending // The app went away again, so try next time.
                    return
                } catch MusicError.noDevice where attempt < 4 {
                    try? await Task.sleep(for: .seconds(1.5))
                    guard id == commandCount else { return }
                } catch {
                    report(error)
                    break
                }
            }
        }
        await refresh()
        enforceVolumeLimit()
        updateSleepTimer()
    }

    /// Call every second while the app is in front.
    func tick() async {
        updateSleepTimer()
        updateBacklight()
        if Date().timeIntervalSince(lastRefresh) >= pollDelay() { await refresh() }
    }

    func refresh() async {
        guard !isSettling else { return }
        let before = commandCount
        guard let answer = await fetch() else { return }
        // Drop answers that were overtaken by a button press.
        if before == commandCount { accept(answer) }
    }

    /// Seconds between updates. Spotify limits total requests without saying how many, so only check often when it matters.
    func pollDelay(now: Date = Date()) -> Double {
        if failures > 0 { return min(5 * pow(2, Double(failures)), 60) }
        let isWatching = screen.kind == .nowPlaying && now.timeIntervalSince(lastActivity) < 120
        guard let playback, playback.isPlaying, let track = playback.track, track.duration > 0 else { return isWatching ? 5 : 20 }
        let left = track.duration - playback.progress(at: now) + 0.5
        return min(isWatching ? 5 : 10, max(1, left))
    }

    /// The outer optional is nil if Spotify couldn't be asked. The inner one is nil if it says nothing is playing.
    private func fetch() async -> PlaybackState?? {
        guard let service else { return nil }
        lastRefresh = Date()
        let account = account
        do {
            let state = try await service.playbackState()
            guard account == self.account else { return nil }
            if failures >= 3 { notice = nil }
            failures = 0
            return .some(state)
        } catch _ where account != self.account {
        } catch MusicError.signedOut {
            report(MusicError.signedOut)
        } catch is CancellationError {
        } catch let error as URLError where error.code == .cancelled {
        } catch {
            // One missed update is harmless. Several mean the screen may be wrong, so say so.
            failures += 1
            if error as? MusicError == .quotaExceeded { failures = max(failures, 3) }
            if failures == 3 {
                notice = error as? MusicError == .quotaExceeded ? error.localizedDescription : "Can't reach Spotify. This may be out of date."
            }
        }
        return nil
    }

    private func accept(_ state: PlaybackState?) {
        if let state {
            syncShuffle(state.shuffle)
            syncRepeat(state.repeatMode)
        }
        if let track = state?.track {
            reportedTrack = track
            // Songs leave the queue when they start.
            if playback?.track?.isSame(as: track) != true, let index = queued.firstIndex(where: { $0.isSame(as: track) }) { queued.removeSubrange(...index) }
        }
        guard let current = playback, let track = current.track else {
            playback = state
            return
        }
        // Some minutes after pausing, Spotify forgets what was playing. Keep showing it.
        guard var state else { return rebase { $0.isPlaying = false } }
        // Between songs it can briefly leave the song out.
        guard let newTrack = state.track else { return }
        // Small differences are network delay, and would make the clock stutter.
        let now = Date()
        if newTrack.isSame(as: track), state.isPlaying, current.isPlaying,
           abs(state.progress(at: now) - current.progress(at: now)) < 2 {
            state.progress = current.progress(at: now)
            state.fetchedAt = now
        }
        playback = state
    }

    /// Ignores updates from before a change that is about to be sent.
    private func settleLater() {
        commandCount += 1
        isSettling = true
        lastActivity = Date()
    }

    /// Keeps asking until Spotify reports the effect of a command, because it answers with the old state for a while.
    private func settle(_ id: Int) async {
        guard id == commandCount else { return }
        isSettling = true
        var latest: PlaybackState??
        for delay in [0.4, 0.8, 1.5, 2.5, 4] {
            try? await Task.sleep(for: .seconds(delay))
            guard id == commandCount else { return }
            let answer = await fetch()
            guard id == commandCount else { return }
            if let answer {
                latest = answer
                if unsettled.values.allSatisfy({ $0(answer) }) { break }
            } else if failures >= 3 { break }
        }
        isSettling = false
        unsettled = [:]
        // If it never happened, show what Spotify says after all.
        if let latest { accept(latest) }
    }

    // MARK: Internals

    private func home() -> Screen {
        guard service != nil else {
            return Screen(title: "Clickabilly", rows: [
                Row(title: "Sign in to Spotify", action: .signIn),
                Row(title: "Try the Demo", action: .demo),
                Row(title: "Skins", action: .skins, opensScreen: true),
                Row(title: "Clock", action: .clock, opensScreen: true),
            ])
        }
        return Screen(title: "Music", rows: [
            Row(title: "Playlists", action: .open("Playlists", .playlists), opensScreen: true),
            Row(title: "Albums", action: .open("Albums", .albums), opensScreen: true),
            Row(title: "Covers", action: .covers, opensScreen: true),
            Row(title: "Liked Songs", action: .open("Liked Songs", .liked), opensScreen: true),
            Row(title: "Now Playing", action: .nowPlaying, opensScreen: true),
            Row(title: "Shuffle: \(shuffle ? "On" : "Off")", action: .shuffle),
            Row(title: "Shuffle Songs", action: .shuffleSongs),
            Row(title: "Repeat: \(repeatMode.rawValue)", action: .repeatMode),
            Row(title: "Settings", action: .settings, opensScreen: true),
            Row(title: "Clock", action: .clock, opensScreen: true),
        ])
    }

    private func settingsRows() -> [Row] {
        var rows = [
            Row(title: "Skins", action: .skins, opensScreen: true),
            Row(title: "Surface: \(surface?.name ?? "Automatic")", action: .surfaces, opensScreen: true),
            Row(title: "Full Screen: \(wantsFullScreen ? "On" : "Off")", action: .fullScreen),
            Row(title: "Haptics: \(haptics.rawValue)", action: .haptics),
            Row(title: "Key Clicks: \(keyClicks.rawValue)", action: .keyClicks),
            Row(title: "Stay Awake: \(staysAwake ? "On" : "Off")", action: .stayAwake),
            Row(title: "Backlight: \(backlight.rawValue)", action: .backlight),
            Row(title: "Volume Limit: \(volumeLimit.rawValue)", action: .volumeLimit),
            Row(title: "Sleep Timer: \(sleepTimer.rawValue)", action: .sleepTimer),
            Row(title: "Shortcuts", action: .shortcuts, opensScreen: true),
            Row(title: "Open Spotify", action: .openSpotify),
            Row(title: "Sign Out", action: .signOut),
        ]
        if let colour = skin.colour {
            rows.insert(Row(title: "Colour: \(colour)", action: .colours, opensScreen: true), at: 1)
        }
        return rows
    }

    private func wear(_ new: Skin) {
        skin = new
        host.saveSkin(new.key)
        updateSettings()
    }

    /// Settings names what is chosen, and may be further back.
    private func updateSettings() {
        for index in stack.indices where stack[index].rows.contains(where: { $0.action == .haptics }) {
            stack[index].rows = settingsRows()
        }
    }

    private func syncShuffle(_ on: Bool) {
        guard on != shuffle else { return }
        shuffle = on
        updateShuffleRow()
    }

    /// Keeps the Home row in step with the shuffle toggle.
    private func updateShuffleRow() {
        let title = "Shuffle: \(shuffle ? "On" : "Off")"
        for index in stack.indices {
            if let row = stack[index].rows.firstIndex(where: { $0.action == .shuffle }) {
                stack[index].rows[row].title = title
            }
        }
    }

    private func syncRepeat(_ mode: RepeatMode) {
        guard mode != repeatMode else { return }
        repeatMode = mode
        updateRepeatRow()
    }

    /// Keeps the Home row in step with the repeat mode.
    private func updateRepeatRow() {
        let title = "Repeat: \(repeatMode.rawValue)"
        for index in stack.indices {
            if let row = stack[index].rows.firstIndex(where: { $0.action == .repeatMode }) {
                stack[index].rows[row].title = title
            }
        }
    }

    private func openColours() {
        let colours = skin.colours
        stack.append(Screen(title: "\(skin.name) Colours", rows: colours.map {
            Row(title: $0.colour ?? $0.name, action: .colour($0.key), swatch: $0.swatch)
        }, selection: colours.firstIndex(of: skin) ?? 0))
    }

    private func perform(_ action: Action) {
        switch action {
        case .open(let title, let source):
            if let old = recall(source) { return stack.append(old) }
            let new = Screen(title: title, kind: .list(source), nextOffset: 0)
            stack.append(new)
            loadMore(new.id)
        case .nowPlaying:
            stack.append(Screen(title: "Now Playing", kind: .nowPlaying))
            lastActivity = Date()
            Task { await refresh() }
        case .covers:
            let new = Screen(title: "Covers", kind: .covers, nextOffset: 0)
            stack.append(new)
            loadMore(new.id)
        case .clock:
            stack.append(Screen(title: "Clock", kind: .clock))
        case .settings:
            stack.append(Screen(title: "Settings", rows: settingsRows()))
        case .fullScreen:
            wantsFullScreen.toggle()
            host.saveFullScreen(wantsFullScreen)
            stack[stack.count - 1].rows = settingsRows()
            if wantsFullScreen, !fillsScreen { notice = "\(skin.name) keeps its own shape. Other skins will fill the screen." }
        case .nothing: break
        case .surfaces:
            let rows = [Row(title: "Automatic", detail: "Goes with the player", action: .surface(nil))]
                + Surface.all.map { Row(title: $0.name, action: .surface($0.id), swatch: $0.backdrop.top) }
            let current = surface.flatMap { Surface.all.firstIndex(of: $0) }
            stack.append(Screen(title: "Surface", rows: rows, selection: current.map { $0 + 1 } ?? 0))
        case .surface(let id):
            surface = Surface.all.first { $0.id == id }
            host.saveSurface(surface?.id)
            updateSettings()
            if fillsScreen { notice = "Turn off Full Screen to see the surface." }
        case .shortcuts:
            let isTouch = skin.shape.controls == .touch
            let homeHint: String = switch skin.shape.controls {
            case .wheel, .crossPad: "Hold MENU: Home"
            case .homeWheel: "Press Home: Main menu"
            default: "Hold Back: Home"
            }
            stack.append(Screen(title: "Shortcuts", rows: [
                Row(title: isTouch ? "Hold a song: Queue it" : "Hold Select: Queue song", detail: "It plays after the current song", action: .nothing),
                Row(title: homeHint, detail: "From any screen", action: .nothing),
                Row(title: "Hold Play: Now Playing", detail: "From any screen", action: .nothing),
            ] + (isTouch ? [] : [Row(title: "Scroll fast: Skip ahead", detail: "In lists of more than 30", action: .nothing)])))
        case .stayAwake:
            staysAwake.toggle()
            host.saveStayAwake(staysAwake)
            stack[stack.count - 1].rows = settingsRows()
            if staysAwake { notice = "The screen stays on while this app is open. That uses more battery." }
        case .backlight:
            backlight = backlight.next()
            host.saveBacklight(backlight)
            stack[stack.count - 1].rows = settingsRows()
        case .volumeLimit:
            volumeLimit = volumeLimit.next()
            host.saveVolumeLimit(volumeLimit)
            stack[stack.count - 1].rows = settingsRows()
            enforceVolumeLimit()
        case .sleepTimer:
            sleepTimer = sleepTimer.next()
            sleepTimerEndsAt = sleepTimer.interval.map { Date().addingTimeInterval($0) }
            stack[stack.count - 1].rows = settingsRows()
        case .haptics:
            let all = HapticStrength.allCases
            haptics = all[(all.firstIndex(of: haptics)! + 1) % all.count]
            host.saveHaptics(haptics)
            stack[stack.count - 1].rows = settingsRows()
            host.feel(.step)
        case .keyClicks:
            keyClicks = keyClicks.next()
            host.saveKeyClicks(keyClicks)
            stack[stack.count - 1].rows = settingsRows()
        case .skins:
            let styles = Skin.Style.allCases
            stack.append(Screen(title: "Skins", rows: styles.map {
                Row(title: $0.rawValue, detail: "\($0.skins.count) players", action: .style($0), opensScreen: true)
            }, selection: styles.firstIndex(of: skin.style) ?? 0))
        case .style(let style):
            stack.append(Screen(title: style.rawValue, rows: style.skins.map { 
                Row(title: $0.name, detail: $0.basis, action: .skin($0.id), opensScreen: $0.colour != nil)
            }, selection: style.skins.firstIndex { $0.id == skin.id } ?? 0))
        case .skin(let id):
            if id != skin.id, let new = Skin.find(id) { wear(new) }
            if skin.colour != nil { openColours() }
        case .colour(let key):
            if let new = Skin.find(key) { wear(new) }
        case .colours:
            openColours()
        case .shuffle:
            let on = !shuffle
            syncShuffle(on)
            rebase { $0.shuffle = on }
            notice = "Shuffle \(on ? "on" : "off")"
            command(.shuffle, until: { ($0?.shuffle ?? on) == on }) { try await $0.setShuffle(on) }
        case .shuffleSongs:
            shuffleSongs()
        case .repeatMode:
            setRepeatMode(repeatMode.next())
        case .play(let track):
            play(track)
        case .openSpotify:
            host.openSpotify()
        case .demo:
            changeAccount(to: DemoService())
        case .signIn:
            guard !isSigningIn else { return }
            isSigningIn = true
            Task {
                defer { isSigningIn = false }
                do {
                    changeAccount(to: try await host.signIn())
                    await refresh()
                } catch is CancellationError {
                } catch { report(error) }
            }
        case .signOut:
            changeAccount(to: nil)
            Task { await host.signOut() }
        }
    }

    /// Sets the repeat mode and keeps the player and Spotify in step.
    private func setRepeatMode(_ mode: RepeatMode) {
        repeatMode = mode
        rebase { $0.repeatMode = mode }
        updateRepeatRow()
        command(.repeatMode, until: { ($0?.repeatMode ?? mode) == mode }) { try await $0.setRepeat(mode) }
        notice = "Repeat \(mode.rawValue.lowercased())"
    }

    private func play(_ track: Track) {
        guard service != nil else { return }
        let target: PlayTarget
        let list = screen.rows.compactMap { row -> Track? in
            if case .play(let track) = row.action { track } else { nil }
        }
        if case .list(.collection(let collection)) = screen.kind {
            target = .context(uri: collection.uri, position: track.position)
        } else {
            target = .tracks(list.drop { $0 != track }.prefix(100).map(\.uri))
        }
        queue = list
        playback = PlaybackState(track: track, isPlaying: true, shuffle: shuffle,
                                 repeatMode: repeatMode, deviceName: playback?.deviceName,
                                 volume: playback?.volume ?? .phone)
        stack.append(Screen(title: "Now Playing", kind: .nowPlaying))
        command(.track, until: { $0?.isPlaying == true && $0?.track?.isSame(as: track) == true }, opensSpotify: true) { try await $0.play(target) }
    }

    private func shuffleSongs() {
        guard let service, !isShufflingSongs else { return }
        isShufflingSongs = true
        syncShuffle(true)
        rebase { $0.shuffle = true }
        notice = "Shuffling Liked Songs…"
        let account = account
        Task {
            defer { isShufflingSongs = false }
            do {
                let liked = try await likedForShuffle(service)
                guard account == self.account else { return }
                guard !liked.isEmpty else {
                    notice = "No liked songs to shuffle."
                    return
                }
                let tracks = liked.shuffled()
                guard let first = tracks.first else { return }
                queue = tracks
                queued = []
                playback = PlaybackState(track: first, isPlaying: true, shuffle: true,
                                         repeatMode: repeatMode, deviceName: playback?.deviceName,
                                         volume: playback?.volume ?? .phone)
                stack.append(Screen(title: "Now Playing", kind: .nowPlaying))
                notice = nil
                command(.track, until: { state in
                    guard let state, state.isPlaying, state.shuffle, let track = state.track else { return false }
                    return tracks.contains { track.isSame(as: $0) }
                }, opensSpotify: true) { service in
                    try await service.play(.tracks(tracks.map(\.uri)))
                    try await service.setShuffle(true)
                }
            } catch {
                guard account == self.account else { return }
                report(error)
            }
        }
    }

    /// Up to the 100 songs one play request can hold, from Liked Songs.
    private func likedForShuffle(_ service: MusicService) async throws -> [Track] {
        var liked: [Track] = []
        var offset: Int? = 0
        while let start = offset, liked.count < 100 {
            let page = try await service.likedTracks(offset: start)
            liked += page.items
            guard let next = page.nextOffset, next > start else { break }
            offset = next
        }
        return Array(liked.prefix(100))
    }

    /// Sends a command, then waits for Spotify to report its effect.
    private func command(_ effect: Effect, until isDone: @escaping @MainActor (PlaybackState?) -> Bool, opensSpotify: Bool = false,
                         _ run: @escaping Command) {
        guard let service else { return }
        notice = notice?.hasPrefix("Shuffle") == true ? notice : nil
        pendingCommand = nil
        settleLater()
        if effect == .track {
            // A seek or pause meant for the old song says nothing about the new one.
            seekTask?.cancel()
            unsettled[.position] = nil
            unsettled[.playing] = nil
        }
        unsettled[effect] = isDone
        let id = commandCount, previous = lastCommand, account = account
        let sending = Task { () -> Bool in
            await previous?.value
            guard account == self.account else { return false }
            do {
                try await run(service)
                return true
            } catch {
                guard account == self.account else { return false }
                unsettled[effect] = nil
                await failed(error, id: id, opensSpotify: opensSpotify, run)
                return false
            }
        }
        lastCommand = Task { _ = await sending.value }
        Task {
            if await sending.value { await settle(id) }
        }
    }

    private func failed(_ error: Error, id: Int, opensSpotify: Bool, _ run: @escaping Command) async {
        let isLatest = id == commandCount
        if isLatest { isSettling = false }
        switch error as? MusicError {
        case .noDevice:
            rebase { $0.isPlaying = false }
            report(error)
            if isLatest, opensSpotify {
                pendingCommand = run
                host.openSpotify()
            }
        case .forbidden(let message) where message.localizedCaseInsensitiveContains("restriction"):
            // Usually means it was already done, such as pausing what's already paused.
            if isLatest { await refresh() }
        default:
            report(error)
            if isLatest { await refresh() }
        }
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
            changeAccount(to: nil)
        }
        notice = error.localizedDescription
        host.feel(.problem)
    }

    /// Starts afresh, so nothing from one account shows up in another.
    private func changeAccount(to new: MusicService?) {
        account += 1
        service = new
        playback = nil
        commandCount += 1
        pendingCommand = nil
        lastCommand = nil
        seekTask?.cancel()
        volumeTask?.cancel()
        unsettled = [:]
        isSettling = false
        failures = 0
        lastRefresh = .distantPast
        reportedTrack = nil
        queue = []
        queued = []
        shuffle = false
        repeatMode = .off
        sleepTimer = .off
        sleepTimerEndsAt = nil
        goHomeNow()
        visited = []
    }

    private func loadMore(_ id: UUID) {
        guard let service, let index = stack.firstIndex(where: { $0.id == id }),
              let offset = stack[index].nextOffset, !stack[index].isLoading else { return }
        let kind = stack[index].kind
        guard kind != .nowPlaying else { return }
        stack[index].isLoading = true
        stack[index].error = nil
        let account = account
        Task {
            var rows: [Row] = []
            var next: Int? = offset
            var failure: Error?
            do {
                switch kind {
                case .covers:
                    let page = try await service.albums(offset: offset)
                    rows = page.items.map {
                        Row(title: $0.title, detail: $0.subtitle, action: .open($0.title, .collection($0)),
                            opensScreen: true, artworkURL: $0.artworkURL)
                    }
                    next = page.nextOffset
                case .list(let source):
                    switch source {
                    case .playlists, .albums:
                        let page = source == .albums ? try await service.albums(offset: offset)
                                                     : try await service.playlists(offset: offset)
                        rows = page.items.map {
                            Row(title: $0.title, detail: $0.subtitle, action: .open($0.title, .collection($0)),
                                opensScreen: true, artworkURL: $0.artworkURL)
                        }
                        next = page.nextOffset
                    case .liked, .collection:
                        let page: Page<Track>
                        if case .collection(let collection) = source {
                            page = try await service.tracks(in: collection, offset: offset)
                        } else {
                            page = try await service.likedTracks(offset: offset)
                        }
                        rows = page.items.map {
                            Row(title: $0.title, detail: $0.artist, action: .play($0), artworkURL: $0.artworkURL)
                        }
                        next = page.nextOffset
                    }
                case .menu, .nowPlaying, .clock:
                    break
                }
            } catch { failure = error }

            guard account == self.account else { return }
            if failure as? MusicError == .signedOut { return report(MusicError.signedOut) }
            // The user may have left this screen while it loaded, and even come back and loaded this page again.
            guard let index = stack.firstIndex(where: { $0.id == id }), stack[index].isLoading,
                  stack[index].nextOffset == offset else { return }
            stack[index].rows += rows
            stack[index].nextOffset = next
            stack[index].isLoading = false
            // With rows already showing, scrolling retries by itself.
            stack[index].error = stack[index].rows.isEmpty ? failure?.localizedDescription : nil
            if failure == nil, rows.isEmpty, next != nil { loadMore(id) }
        }
    }
}

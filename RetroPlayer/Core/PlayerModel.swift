import Foundation
import Observation

/// The player's brain: a stack of menu screens plus playback, driven by hardware-style buttons.
/// Which menus there are and what some keys do comes from the player's Firmware. How it looks doesn't matter here.
@MainActor
@Observable
final class PlayerModel {
    enum Source: Equatable { case playlists, albums, artists, liked, collection(Collection), artist(String) }

    enum Action: Equatable {
        case open(String, Source)
        /// The entries of the menu it is in say what comes next.
        case menu(Int)
        case nowPlaying, shuffleSongs, drawer, signIn, demo
        /// Album sleeves to leaf through.
        case covers
        case clock
        /// Each press goes on to the next choice.
        case shuffle, repeatMode, keyClicks, backlight, stayAwake, volumeLimit, sleepTimer
        /// Something this app has nothing to put in.
        case empty(String)
        case play(Track), queue(Track)
    }

    struct Row: Equatable {
        var title: String
        var detail = ""
        var value = ""
        var action: Action
        var opensScreen = false
        var icon: Icon?
        var art: URL?
    }

    struct Screen: Identifiable, Equatable {
        enum Kind: Equatable { case menu, list(Source), nowPlaying, covers, clock }
        let id = UUID()
        var title: String
        var kind = Kind.menu
        var rows: [Row] = []
        var selection = 0
        /// The first row in view.
        var top = 0
        var nextOffset: Int?
        var isLoading = false
        var error: String?
        /// Shown when there are no rows.
        var message: String?
        /// Where the rows of a menu came from, to write them again when a setting changes.
        var entries: [Firmware.Entry] = []

        static func == (a: Screen, b: Screen) -> Bool {
            a.id == b.id && a.title == b.title && a.rows == b.rows && a.selection == b.selection && a.top == b.top && a.nextOffset == b.nextOffset
                && a.isLoading == b.isLoading && a.error == b.error && a.message == b.message
        }
    }

    /// How large the player is on the phone.
    enum Size: String, CaseIterable, Sendable {
        case fitted = "Fitted", actual = "Actual Size", full = "Full Screen"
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

    /// The loudest the player will set the volume.
    enum VolumeLimit: String, CaseIterable, Sendable {
        case off = "Off", sixty = "60%", eighty = "80%"
        var cap: Double { self == .off ? 1 : self == .sixty ? 0.6 : 0.8 }
    }

    /// How long the display stays lit without a press.
    enum Backlight: String, CaseIterable, Sendable {
        case off = "Off", fifteen = "15 seconds", thirty = "30 seconds"
        var interval: TimeInterval? { self == .off ? nil : self == .fifteen ? 15 : 30 }
        /// As a player's own menu puts it.
        var value: String { self == .off ? "Always On" : self == .fifteen ? "15 sec" : "30 sec" }
    }

    enum KeyClicks: String, CaseIterable, Sendable {
        case off = "Off", soft = "Soft", loud = "Loud"
        var volume: Float? { self == .off ? nil : self == .soft ? 0.32 : 0.85 }
    }

    /// The sound of a control.
    enum KeyClickVoice: Hashable, CaseIterable, Sendable { case detent, tap, clack }

    enum SleepTimer: String, CaseIterable, Sendable {
        case off = "Off", fifteen = "15 minutes", thirty = "30 minutes", sixty = "60 minutes", ninety = "90 minutes"
        var minutes: Int { [0, 15, 30, 60, 90][Self.allCases.firstIndex(of: self)!] }
    }

    /// Things only the app can do, such as showing a sign-in sheet.
    struct Host {
        var signIn: @MainActor () async throws -> MusicService
        var signOut: @MainActor () async -> Void
        var openSpotify: @MainActor () -> Void
        var saveSkin: @MainActor (String) -> Void
        var saveSize: @MainActor (Size) -> Void
        var saveHaptics: @MainActor (HapticStrength) -> Void
        var saveKeyClicks: @MainActor (KeyClicks) -> Void
        var saveStayAwake: @MainActor (Bool) -> Void
        var saveBacklight: @MainActor (Backlight) -> Void
        var saveVolumeLimit: @MainActor (VolumeLimit) -> Void
        var saveSurface: @MainActor (String?) -> Void
        var feel: @MainActor (Feel) -> Void
        /// The phone's own volume, from 0 to 1.
        var phoneVolume: @MainActor () -> Double
        /// Returns false if the phone's volume can't be changed.
        var setPhoneVolume: @MainActor (Double) -> Bool
        /// Reads something out, on players without a display.
        var speak: @MainActor (String) -> Void
    }

    private(set) var stack: [Screen] = []
    private(set) var playback: PlaybackState? {
        didSet { if (oldValue?.track == nil) != (playback?.track == nil) { rewriteMenus() } }
    }
    /// Kept while nothing is playing, so the menus can show what was chosen.
    private(set) var shuffle = false { didSet { if oldValue != shuffle { rewriteMenus() } } }
    private(set) var repeatMode = RepeatMode.off { didSet { if oldValue != repeatMode { rewriteMenus() } } }
    private(set) var skin: Skin
    /// What the user asked for. Some players keep their own shape: see `fillsScreen`.
    private(set) var size: Size
    /// Whether the app's own settings are open. No player had those, so they stay off its screen.
    var showsDrawer = false
    /// The display is off until the next press.
    private(set) var isAsleep = false
    /// The Hold switch is on, so nothing else on the player works.
    private(set) var isHeld = false
    /// The backlight has gone out by itself.
    private(set) var isDimmed = false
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
    private(set) var keyClicks: KeyClicks
    private(set) var backlight: Backlight
    private(set) var volumeLimit: VolumeLimit
    /// Off at every start.
    private(set) var sleepTimer = SleepTimer.off
    private var sleepsAt: Date?
    /// Stops the phone from locking itself while the app is in front.
    private(set) var staysAwake: Bool
    /// Nil lets each player choose its own.
    private(set) var surface: Surface?
    /// The volume to show, for a moment after it changes.
    private(set) var shownVolume: Double?
    /// Playlists and albums to step through, and the one chosen last.
    private var shelf: [Collection] = []
    private var listURI: String?
    /// How often a Display key was pressed.
    private(set) var info = 0
    /// Set for a moment after pressing the On key of players that have one.
    private var isOnUntil: Date?
    private var litUntil: Date?
    /// Two quick presses of Play make some players listen for a shake.
    private var playedAt: Date?
    private var armedUntil: Date?
    private var hasMenus: Bool { skin.blueprint.hasMenus }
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
    /// The last touch of the player, for the backlight.
    @ObservationIgnored private var lastInput = Date()
    @ObservationIgnored private var failures = 0
    /// The last song Spotify itself reported, which it may go on reporting after a skip.
    @ObservationIgnored private var reportedTrack: Track?
    /// The list that was played from, to show the next song without waiting.
    @ObservationIgnored private var queue: [Track] = []
    /// Whether that is the whole list, so its length can be shown.
    @ObservationIgnored private var queueIsWhole = false
    @ObservationIgnored private var skimTask: Task<Void, Never>?
    /// Saved albums, from which the artists are made.
    @ObservationIgnored private var savedAlbums: (all: [Collection], fetched: Date)?
    @ObservationIgnored private var seekTask: Task<Void, Never>?
    @ObservationIgnored private var isSigningIn = false
    @ObservationIgnored private var volumeTask: Task<Void, Never>?
    @ObservationIgnored private var hideVolumeTask: Task<Void, Never>?
    @ObservationIgnored private var stopScrubbingTask: Task<Void, Never>?
    /// The last volume set here, which comes back as if someone else had set it.
    @ObservationIgnored private var ownVolume: (level: Double, set: Date)?
    @ObservationIgnored private var accelerator = ScrollAccelerator()
    @ObservationIgnored private var hidePlaceTask: Task<Void, Never>?
    /// Songs added to the queue here that haven't played yet.
    @ObservationIgnored private var queued: [Track] = []
    /// Lists that were left recently, to come back to the same place.
    @ObservationIgnored private var visited: [(list: Screen, left: Date)] = []
    /// Pushing on at the end of a list is felt once, not on every step.
    @ObservationIgnored private var isAtEdge = false

    var screen: Screen { stack[stack.count - 1] }
    var fillsScreen: Bool { size == .full && skin.canFill }
    var backdrop: Skin.Backdrop { surface?.backdrop ?? skin.backdrop }
    var canGoBack: Bool { stack.count > 1 }
    var isSignedIn: Bool { service != nil }
    private var firmware: Firmware { skin.firmware }

    init(service: MusicService?, skinID: String?, size: Size = .fitted,
         haptics: HapticStrength = .strong, keyClicks: KeyClicks = .off, stayAwake: Bool = false,
         backlight: Backlight = .off, volumeLimit: VolumeLimit = .off, surfaceID: String? = nil, host: Host) {
        self.service = service
        self.host = host
        self.size = size
        self.haptics = haptics
        self.keyClicks = keyClicks
        staysAwake = stayAwake
        self.backlight = backlight
        self.volumeLimit = volumeLimit
        surface = Surface.all.first { $0.id == surfaceID }
        // A colour that is no longer offered still says which player it was.
        skin = skinID.flatMap { id in Skin.find(id) ?? Skin.find(String(id.prefix { $0 != "/" })) } ?? Skin.all[0]
        stack = [home()]
    }

    // MARK: Keys

    /// What a key does on the current screen.
    private func meaning(of key: Device.Key) -> Device.Key {
        if let isOnUntil, isOnUntil > Date() {
            switch key {
            case .left: return .quieter
            case .right: return .louder
            case .play: return .menu
            default: break
            }
        }
        if screen.kind == .nowPlaying {
            if let other = firmware.playingKeys[key] { return other }
            return key == .left ? .previous : key == .right ? .next : key
        }
        if stack.count == 1, let other = firmware.homeKeys[key] { return other }
        if let other = firmware.menuKeys[key] { return other }
        return key == .left ? .menu : key == .right ? .select : key
    }

    func press(_ key: Device.Key) {
        if key == .hold { return setHold(!isHeld) }
        guard !wake() else { return }
        // These leaf through the sleeves instead of the songs.
        if screen.kind == .covers, key == .next || key == .previous { return scroll(key == .next ? 1 : -1) }
        if firmware.twists, key == .left || key == .right, stack.count == 2, let tab {
            return openTab((tab + (key == .left ? -1 : 1) + firmware.tabs.count) % firmware.tabs.count)
        }
        if let entry = firmware.launches[key] {
            stack.removeSubrange(1...)
            return perform(row(entry, 0).action, in: [entry])
        }
        if firmware.homeColumns > 1, stack.count == 1, key == .up || key == .down {
            return scroll(key == .up ? -firmware.homeColumns : firmware.homeColumns)
        }
        let key = meaning(of: key)
        // Turning the volume up a step at a time keeps the On key working.
        isOnUntil = key == .on || isOnUntil != nil && (key == .louder || key == .quieter) ? Date().addingTimeInterval(4) : nil
        switch key {
        case .menu: back()
        case .home: goHome()
        case .on: changeVolume(0)
        case .light: litUntil = Date().addingTimeInterval(3)
        case .first, .second, .third, .fourth: break
        case .info: info += 1
        case .pageUp: scroll(-firmware.visible)
        case .pageDown: scroll(firmware.visible)
        case .playing: screen.kind == .nowPlaying ? back() : showNowPlaying()
        case .nextList: stepList(1)
        case .previousList: stepList(-1)
        case .stop:
            if screen.kind == .nowPlaying || !hasMenus, playback?.track != nil {
                if playback?.isPlaying == true { playPause() }
                seek(to: 0)
            }
            if hasMenus { back() }
        case .play:
            if skin.blueprint.shake == .shuffle {
                if let playedAt, playedAt.timeIntervalSinceNow > -0.7 { armedUntil = Date().addingTimeInterval(6) }
                playedAt = Date()
            }
            // With nothing loaded, Play starts the song that is pointed at.
            if playback?.track == nil, screen.rows.indices.contains(screen.selection), case .play = screen.rows[screen.selection].action { select() } else { playPause() }
        case .next, .right: next()
        case .previous, .left:
            // The first press goes back to the start of the song, as on nearly every player.
            if let now = playback?.progress(at: Date()), now > 3 { seek(to: 0) } else { previous() }
        case .up: scroll(-1)
        case .down: scroll(1)
        case .select: select()
        case .louder: changeVolume(1)
        case .quieter: changeVolume(-1)
        case .power: isAsleep = true
        case .options: openOptions()
        case .shuffle: toggleShuffle()
        case .repeats: setRepeat(nextChoice(repeatMode))
        case .speak: speak()
        case .hold: break
        }
    }

    /// What holding a key does, or nil if that is the same as pressing it.
    func holdLabel(_ key: Device.Key) -> String? {
        switch meaning(of: key) {
        case .menu: "Home"
        case .play: hasMenus ? "Now Playing" : skin.blueprint.shake == .shuffle ? "Shuffle" : nil
        case .info: hasMenus ? "Home" : nil
        case .select: "Add to queue"
        case .next where screen.kind != .covers: "Fast forward"
        case .previous where screen.kind != .covers: "Rewind"
        default: nil
        }
    }

    func hold(_ key: Device.Key) {
        guard !wake() else { return }
        switch meaning(of: key) {
        case .menu: goHome()
        case .play: hasMenus ? showNowPlaying() : toggleShuffle()
        case .info: goHome()
        case .select: hold()
        case .next: skim(1)
        case .previous: skim(-1)
        default: break
        }
    }

    /// Call when any key comes up.
    func release() {
        skimTask?.cancel()
        skimTask = nil
    }

    /// Runs through the song, faster after a while.
    private func skim(_ direction: Double) {
        skimTask?.cancel()
        skimTask = Task {
            var count = 0.0
            while !Task.isCancelled, let state = playback, state.track != nil {
                seek(to: state.progress(at: Date()) + direction * (count < 12 ? 3 : 8))
                count += 1
                try? await Task.sleep(for: .milliseconds(200))
            }
        }
    }

    /// Call for every touch. The first after the display went off only turns it on again, and under Hold none of them count.
    private func wake() -> Bool {
        noteActivity()
        if isHeld {
            notice = "Hold is on"
            return true
        }
        defer { isAsleep = false }
        return isAsleep
    }

    /// Moves the Hold switch.
    func setHold(_ on: Bool) {
        noteActivity()
        guard on != isHeld else { return }
        isHeld = on
        isAsleep = false
        if notice == "Hold is on" { notice = nil }
        // Without a display, words beside the player have to say it.
        if on, !hasMenus { notice = "Hold is on" }
        release()
        stopScrubbing()
    }

    /// Brings the backlight back.
    func noteActivity(at now: Date = Date()) {
        lastInput = now
        if isDimmed { isDimmed = false }
    }

    func updateBacklight(now: Date = Date()) {
        let isOut = backlight.interval.map { now.timeIntervalSince(lastInput) >= $0 } ?? false
        if isOut != isDimmed { isDimmed = isOut }
    }

    private func speak() {
        guard let track = playback?.track else { return host.speak("Nothing is playing") }
        host.speak("\(track.title), by \(track.artist)")
    }

    /// Some players took a shake to mean: play something else, whatever it is.
    func shake() {
        guard !isHeld else { return }
        noteActivity()
        guard let shake = skin.blueprint.shake, let playback, playback.track != nil else { return }
        if shake == .shuffle {
            guard let armedUntil, armedUntil > Date() else { return }
            self.armedUntil = nil
            toggleShuffle()
            // A different song starts at once.
            return next()
        }
        if !shuffle { toggleShuffle() }
        next()
        host.feel(.step)
    }

    /// Slides a bar on a touchscreen to a place from 0 to 1.
    func drag(_ bar: Firmware.Target.Action, to share: Double) {
        guard !wake() else { return }
        switch bar {
        case .scrub:
            if isScrubbing { startScrubbing() }
            seek(to: (playback?.track?.duration ?? 0) * share)
        case .volume: setVolume(share)
        default: break
        }
    }

    /// Turns the pages of a home screen that has them.
    func turnPage(_ direction: Int) {
        guard !wake(), stack.count == 1, let size = firmware.pageSize else { return }
        let page = min(max(screen.selection / size + direction, 0), (screen.rows.count - 1) / size)
        guard page != screen.selection / size else { return bump() }
        isAtEdge = false
        stack[0].selection = page * size
        host.feel(.step)
    }

    /// Opens a list from anywhere.
    func open(_ title: String, _ source: Source) {
        if let index = firmware.tabs.firstIndex(where: { row($0, 0).action == .open(title, source) }) { return openTab(index) }
        perform(.open(title, source))
    }

    /// The tab in view, or the one that led to what is in view.
    private var tab: Int? {
        guard !firmware.tabs.isEmpty, stack.count > 1, case .list(let source) = stack[1].kind else { return nil }
        return firmware.tabs.firstIndex { row($0, 0).action == .open($0.title, source) }
    }

    func openTab(_ index: Int) {
        guard !isHeld || !wake(), firmware.tabs.indices.contains(index) else { return }
        goHome()
        perform(row(firmware.tabs[index], index).action, in: firmware.tabs)
    }

    // MARK: Moving about

    func scroll(_ steps: Int, at now: Date = Date()) {
        guard steps != 0, !wake(), screen.kind != .clock else { return }
        notice = nil
        if screen.kind == .nowPlaying {
            // Clockwise means more. So does up, although it moves backwards through a list.
            let more = skin.input.turns ? steps : -steps
            return isScrubbing ? scrub(more) : changeVolume(more)
        }
        let top = stack.count - 1
        var distance = steps
        if stack[top].rows.count > 30, stack[top].kind != .covers {
            let speed = accelerator.rowsPerStep(steps, at: now, isKey: skin.input == .keys)
            distance *= speed
            if speed > 1 { showPlace() }
        }
        let count = stack[top].rows.count
        var target = min(max(stack[top].selection + distance, 0), max(count - 1, 0))
        if top == 0, firmware.wrapsHome, count > 1 { target = ((stack[top].selection + distance) % count + count) % count }
        guard target != stack[top].selection else {
            // Not the real end if more is on its way.
            if steps < 0 || stack[top].nextOffset == nil { bump() }
            return
        }
        isAtEdge = false
        stack[top].selection = target
        keepInView()
        if shownPlace != nil { shownPlace = target + 1 }
        host.feel(.step)
        rowAppeared(target)
    }

    /// The highlight moves through the rows in view, and only pushes the list along at its ends.
    private func keepInView() {
        let index = stack.count - 1, count = index == 0 ? firmware.visibleHome ?? firmware.visible : firmware.visible
        let selection = stack[index].selection
        stack[index].top = max(min(max(stack[index].top, selection - count + 1), selection, max(stack[index].rows.count - count, 0)), 0)
    }

    /// Fetches the next page when the end of the list is getting close.
    func rowAppeared(_ row: Int) {
        if screen.nextOffset != nil, row >= screen.rows.count - 30 { loadMore(screen.id) }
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
        perform(screen.rows[screen.selection].action, in: screen.entries)
    }

    func select(row: Int) {
        guard !wake(), screen.rows.indices.contains(row) else { return }
        stack[stack.count - 1].selection = row
        select()
    }

    /// Holding Select adds a song to the queue. On anything else it does the same as a press.
    func hold() {
        guard screen.rows.indices.contains(screen.selection), case .play(let track) = screen.rows[screen.selection].action else { return select() }
        addToQueue(track)
    }

    func hold(row: Int) {
        guard !wake(), screen.rows.indices.contains(row) else { return }
        stack[stack.count - 1].selection = row
        hold()
    }

    /// A finger on a touchscreen's way to Now Playing.
    func tapNowPlaying() {
        if !wake() { showNowPlaying() }
    }

    /// Jumps straight to Now Playing from anywhere.
    func showNowPlaying() {
        notice = nil
        if let index = stack.firstIndex(where: { $0.kind == .nowPlaying }) {
            stack.removeSubrange((index + 1)...)
        } else {
            perform(.nowPlaying)
        }
    }

    /// Things to do with the song that is pointed at or playing.
    private func openOptions() {
        // Without menus, the drawer does their work.
        guard hasMenus else { return showsDrawer = true }
        var rows: [Row] = []
        if screen.rows.indices.contains(screen.selection), case .play(let track) = screen.rows[screen.selection].action {
            rows.append(Row(title: "Add to queue", action: .queue(track)))
        }
        if screen.title == "Options" { return back() }
        let entries = [Firmware.Entry("Shuffle", .shuffle), .init("Repeat", .repeats), .init("Backlight", .backlight), .init("Clickabilly", .app)]
        stack.append(Screen(title: "Options", rows: rows + entries.enumerated().map { row($1, $0) }, entries: rows.isEmpty ? entries : []))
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
        notice = nil
        shownPlace = nil
        if stack.count > 1 { remember(stack.removeLast()) }
        leaveNowPlaying()
    }

    func goHome() {
        notice = nil
        shownPlace = nil
        stack.forEach(remember)
        stack = [home()]
        leaveNowPlaying()
    }

    /// For assistive technologies, which only know "more" and "less".
    func adjust(more: Bool) {
        let step = screen.kind == .nowPlaying && !skin.input.turns ? -1 : 1
        scroll(more ? step : -step)
    }

    func playPause() {
        let plays = playback?.isPlaying != true
        rebase { $0.isPlaying = plays }
        if plays {
            command(.playing, until: { $0?.isPlaying == true }, opensSpotify: true) { try await $0.resume() }
        } else {
            command(.playing, until: { $0?.isPlaying != true }) { try await $0.pause() }
        }
    }

    func next() {
        let old = playback?.track
        if old != nil, let first = queued.first {
            queued.removeFirst()
            rebase {
                $0.track = first
                $0.progress = 0
                $0.isPlaying = true
            }
        } else if let old, !shuffle, let index = queue.firstIndex(where: { $0.isSame(as: old) }), index + 1 < queue.count {
            rebase {
                $0.track = queue[index + 1]
                $0.progress = 0
                $0.isPlaying = true
            }
        }
        skip(from: old) { try await $0.next() }
    }

    func previous() {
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
        guard let track = playback?.track, service != nil else { return }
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
        notice = nil
        // About one and a half turns of the wheel from silent to full.
        let current = if case .remote(let level)? = playback?.volume { level } else { shownVolume ?? host.phoneVolume() }
        setVolume(current + Double(steps) / 32)
    }

    private func setVolume(_ level: Double) {
        let source = playback?.volume ?? .phone
        let current: Double
        switch source {
        case .phone: current = shownVolume ?? host.phoneVolume()
        case .remote(let level): current = level
        case .fixed:
            notice = "\(playback?.deviceName ?? "This device") doesn't let other apps change its volume."
            return
        }
        let target = min(max(level, 0), volumeLimit.cap)
        guard target != current else {
            showVolume(target)
            return bump()
        }
        if source == .phone {
            guard setPhoneVolume(target) else {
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

    @discardableResult private func setPhoneVolume(_ target: Double) -> Bool {
        ownVolume = (target, Date())
        return host.setPhoneVolume(target)
    }

    private func setRemoteVolume(_ target: Double) {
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

    private var showsVolumeNow: Bool { screen.kind == .nowPlaying || firmware.showsVolume }

    /// Brings the volume back under the limit, wherever the music plays.
    private func enforceVolumeLimit() {
        let cap = volumeLimit.cap
        switch playback?.volume ?? .phone {
        case .phone:
            guard host.phoneVolume() > cap + 0.005 else { return }
            setPhoneVolume(cap)
            if showsVolumeNow { showVolume(cap) }
        case .remote(let level):
            if level > cap + 0.005 { setRemoteVolume(cap) }
        case .fixed: break
        }
    }

    /// Call when the phone's volume changes, such as with its side buttons.
    func phoneVolumeChanged(to level: Double) {
        // Our own changes come back here too, rounded.
        if let ownVolume, Date().timeIntervalSince(ownVolume.set) < 0.5, abs(level - ownVolume.level) < 0.04 { return }
        let cap = volumeLimit.cap, isOver = level > cap + 0.005
        if isOver { setPhoneVolume(cap) }
        if showsVolumeNow, playback?.volume ?? .phone == .phone { showVolume(isOver ? cap : level) }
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
        if volumeLimit != .off { enforceVolumeLimit() }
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
            shuffle = state.shuffle
            repeatMode = state.repeatMode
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
        if service == nil {
            return Screen(title: firmware.title, rows: [
                Row(title: "Sign in to Spotify", action: .signIn, icon: .person),
                Row(title: "Try the Demo", action: .demo, icon: .music),
                Row(title: "Clickabilly", action: .drawer, icon: .app),
            ])
        }
        return menu(firmware.title, firmware.home)
    }

    private func menu(_ title: String, _ entries: [Firmware.Entry]) -> Screen {
        let hidesNowPlaying = firmware.hidesNowPlaying && playback?.track == nil
        return Screen(title: title, rows: entries.enumerated().compactMap { index, entry in
            if hidesNowPlaying, case .nowPlaying = entry.kind { nil } else { row(entry, index) }
        }, entries: entries)
    }

    private func row(_ entry: Firmware.Entry, _ index: Int) -> Row {
        var row = Row(title: entry.title, action: .menu(index), opensScreen: true, icon: entry.icon)
        switch entry.kind {
        case .playlists: row.action = .open(entry.title, .playlists)
        case .albums: row.action = .open(entry.title, .albums)
        case .artists: row.action = .open(entry.title, .artists)
        case .songs: row.action = .open(entry.title, .liked)
        case .menu: break
        case .nowPlaying: row.action = .nowPlaying
        case .empty(let message): row.action = .empty(message)
        case .app: row.action = .drawer
        case .shuffleSongs:
            row.action = .shuffleSongs
            row.opensScreen = false
        case .covers: row.action = .covers
        case .clock: row.action = .clock
        case .shuffle: set(.shuffle, shuffle ? "On" : "Off")
        case .repeats: set(.repeatMode, repeatMode.rawValue)
        case .clicker: set(.keyClicks, keyClicks.rawValue)
        case .backlight: set(.backlight, backlight.value)
        case .autoLock: set(.stayAwake, staysAwake ? "Never" : "On")
        case .volumeLimit: set(.volumeLimit, volumeLimit.rawValue)
        case .sleepTimer: set(.sleepTimer, sleepTimer == .off ? "Off" : "\(sleepTimer.minutes) min")
        }
        return row

        func set(_ action: Action, _ value: String) {
            row.action = action
            row.value = value
            row.opensScreen = false
        }
    }

    /// Settings show what is chosen, and Now Playing comes and goes, also on screens further back.
    private func rewriteMenus() {
        for index in stack.indices where !stack[index].entries.isEmpty {
            let old = stack[index], new = index == 0 ? home() : menu(old.title, old.entries)
            guard old.rows != new.rows else { continue }
            let title = old.rows.indices.contains(old.selection) ? old.rows[old.selection].title : ""
            stack[index].rows = new.rows
            stack[index].entries = new.entries
            stack[index].selection = new.rows.firstIndex { $0.title == title } ?? min(old.selection, max(new.rows.count - 1, 0))
        }
        keepInView()
    }

    // MARK: The app's own settings

    /// Puts on another player or colour, by its key.
    func wear(_ key: String) {
        guard let new = Skin.find(key), new != skin else { return }
        let isSamePlayer = new.id == skin.id, wasPlaying = screen.kind == .nowPlaying
        skin = new
        host.saveSkin(new.key)
        isAsleep = false
        guard !isSamePlayer else { return }
        isHeld = false
        // It has its own menus, so start from the top.
        goHome()
        if wasPlaying { stack.append(Screen(title: firmware.playing, kind: .nowPlaying)) }
        if size == .full, !fillsScreen { notice = "\(new.name) keeps its own shape." }
    }

    func resize(_ new: Size) {
        size = new
        host.saveSize(new)
        if new == .full, !fillsScreen { notice = "\(skin.name) keeps its own shape. Other players will fill the screen." }
    }

    func lay(on id: String?) {
        surface = Surface.all.first { $0.id == id }
        host.saveSurface(surface?.id)
    }

    func setHaptics(_ new: HapticStrength) {
        haptics = new
        host.saveHaptics(new)
        host.feel(.step)
    }

    func setKeyClicks(_ new: KeyClicks) {
        keyClicks = new
        host.saveKeyClicks(new)
        rewriteMenus()
        host.feel(.step)
    }

    func setBacklight(_ new: Backlight) {
        backlight = new
        host.saveBacklight(new)
        rewriteMenus()
        noteActivity()
    }

    func setVolumeLimit(_ new: VolumeLimit) {
        volumeLimit = new
        host.saveVolumeLimit(new)
        rewriteMenus()
        enforceVolumeLimit()
    }

    func setSleepTimer(_ new: SleepTimer) {
        sleepTimer = new
        sleepsAt = new == .off ? nil : Date().addingTimeInterval(Double(new.minutes) * 60)
        rewriteMenus()
    }

    /// Whole minutes left on the sleep timer, rounded up, or nil when it is off.
    func sleepTimerMinutes(at now: Date = Date()) -> Int? {
        sleepsAt.map { max(Int(($0.timeIntervalSince(now) / 60).rounded(.up)), 1) }
    }

    /// Pauses the music once the sleep timer runs out.
    func updateSleepTimer(now: Date = Date()) {
        guard let sleepsAt, now >= sleepsAt else { return }
        setSleepTimer(.off)
        // It ran out long ago, while the app was closed. Whatever plays now was started since.
        guard now.timeIntervalSince(sleepsAt) < 300 else { return }
        if playback?.isPlaying == true { playPause() }
        notice = "Sleep timer ended"
    }

    func setRepeat(_ mode: RepeatMode) {
        repeatMode = mode
        rebase { $0.repeatMode = mode }
        command(.repeatMode, until: { ($0?.repeatMode ?? mode) == mode }) { try await $0.setRepeat(mode) }
        // Menus show it in place.
        if !screen.rows.contains(where: { $0.action == .repeatMode }) { notice = "Repeat \(mode.rawValue.lowercased())" }
    }

    /// The choice after this one, and after the last the first again.
    private func nextChoice<Choice: CaseIterable & Equatable>(_ now: Choice) -> Choice where Choice.AllCases == [Choice] {
        let all = Choice.allCases
        return all[(all.firstIndex(of: now)! + 1) % all.count]
    }

    func setStaysAwake(_ on: Bool) {
        staysAwake = on
        host.saveStayAwake(on)
        rewriteMenus()
    }

    func signIn() {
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
    }

    func startDemo() { changeAccount(to: DemoService()) }

    func signOut() {
        changeAccount(to: nil)
        Task { await host.signOut() }
    }

    /// Playlists and albums, to put music on a player that has no display to choose it with.
    func library() async throws -> [Collection] {
        guard let service else { return [] }
        async let playlists = service.playlists(offset: 0).items
        async let albums = service.albums(offset: 0).items
        return try await playlists + albums
    }

    /// Plays the playlist or album after the one that is playing, on players with keys for that.
    private func stepList(_ step: Int) {
        guard service != nil else { return }
        let account = account, kind = firmware.steps
        Task {
            do {
                if shelf.isEmpty { shelf = try await library() }
                let lists = shelf.filter { $0.kind == kind }
                guard account == self.account, !lists.isEmpty else { return }
                let place = lists.firstIndex { $0.uri == listURI }
                let next = lists[((place ?? (step > 0 ? -1 : 0)) + step + lists.count) % lists.count]
                notice = next.title
                play(next)
            } catch { report(error) }
        }
    }

    func play(_ collection: Collection) {
        guard let service else { return }
        let account = account
        listURI = collection.uri
        Task {
            do {
                let page = try await service.tracks(in: collection, offset: 0)
                guard account == self.account, let first = page.items.first else { return }
                play(first, in: page.items, whole: page.nextOffset == nil, from: .context(uri: collection.uri, position: first.position))
            } catch { report(error) }
        }
    }

    // MARK: Choosing

    func toggleShuffle() {
        let on = !shuffle
        shuffle = on
        rebase { $0.shuffle = on }
        command(.shuffle, until: { ($0?.shuffle ?? on) == on }) { try await $0.setShuffle(on) }
        if !screen.rows.contains(where: { $0.action == .shuffle }) { notice = "Shuffle \(on ? "on" : "off")" }
    }

    private func perform(_ action: Action, in entries: [Firmware.Entry] = []) {
        switch action {
        case .open(let title, let source):
            if let old = recall(source) {
                stack.append(old)
                return keepInView()
            }
            let new = Screen(title: title, kind: .list(source), nextOffset: 0)
            stack.append(new)
            loadMore(new.id)
        case .menu(let index):
            guard entries.indices.contains(index), case .menu(let inner) = entries[index].kind else { return }
            stack.append(menu(entries[index].title, inner))
        case .empty(let message):
            stack.append(Screen(title: screen.rows.indices.contains(screen.selection) ? screen.rows[screen.selection].title : "", message: message))
        case .nowPlaying:
            stack.append(Screen(title: firmware.playing, kind: .nowPlaying))
            lastActivity = Date()
            Task { await refresh() }
        case .covers:
            let new = Screen(title: "Cover Flow", kind: .covers, nextOffset: 0)
            stack.append(new)
            loadMore(new.id)
        case .clock: stack.append(Screen(title: screen.rows.indices.contains(screen.selection) ? screen.rows[screen.selection].title : "Clock", kind: .clock))
        case .drawer: showsDrawer = true
        case .stayAwake: setStaysAwake(!staysAwake)
        case .keyClicks: setKeyClicks(nextChoice(keyClicks))
        case .backlight: setBacklight(nextChoice(backlight))
        case .volumeLimit: setVolumeLimit(nextChoice(volumeLimit))
        case .sleepTimer: setSleepTimer(nextChoice(sleepTimer))
        case .repeatMode: setRepeat(nextChoice(repeatMode))
        case .shuffle: toggleShuffle()
        case .shuffleSongs: shuffleSongs()
        case .play(let track): play(track)
        case .queue(let track):
            back()
            addToQueue(track)
        case .demo: startDemo()
        case .signIn: signIn()
        }
    }

    /// Plays the liked songs in a random order.
    func shuffleSongs() {
        guard let service else { return }
        let account = account
        notice = nil
        Task {
            do {
                var songs: [Track] = [], next: Int? = 0
                while let offset = next, songs.count < 400 {
                    let page = try await service.likedTracks(offset: offset)
                    songs += page.items
                    next = page.nextOffset
                }
                guard account == self.account else { return }
                let mix = Array(songs.shuffled().prefix(100))
                guard let first = mix.first else { return notice = "There are no liked songs yet." }
                play(first, in: mix, whole: true, from: .tracks(mix.map(\.uri)))
            } catch { if account == self.account { report(error) } }
        }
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
        play(track, in: list, whole: screen.nextOffset == nil, from: target)
    }

    private func play(_ track: Track, in list: [Track], whole: Bool, from target: PlayTarget) {
        queue = list
        queueIsWhole = whole
        playback = PlaybackState(track: track, isPlaying: true, shuffle: shuffle, repeatMode: repeatMode,
                                 deviceName: playback?.deviceName, volume: playback?.volume ?? .phone)
        showNowPlaying()
        command(.track, until: { $0?.isPlaying == true && $0?.track?.isSame(as: track) == true }, opensSpotify: true) { try await $0.play(target) }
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
        shelf = []
        listURI = nil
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
        savedAlbums = nil
        skimTask?.cancel()
        queue = []
        queued = []
        shuffle = false
        repeatMode = .off
        setSleepTimer(.off)
        isHeld = false
        goHome()
        visited = []
    }

    private func loadMore(_ id: UUID) {
        guard let service, let index = stack.firstIndex(where: { $0.id == id }),
              let offset = stack[index].nextOffset, !stack[index].isLoading else { return }
        let source: Source
        switch stack[index].kind {
        case .list(let list): source = list
        case .covers: source = .albums
        case .menu, .nowPlaying, .clock: return
        }
        stack[index].isLoading = true
        stack[index].error = nil
        let account = account
        Task {
            var rows: [Row] = []
            var next: Int? = offset
            var failure: Error?
            do {
                switch source {
                case .artists:
                    let names = Dictionary(grouping: try await everyAlbum(service), by: \.subtitle)
                    rows = names.keys.sorted { $0.localizedStandardCompare($1) == .orderedAscending }.map { name in
                        let count = names[name]?.count ?? 0
                        return Row(title: name, detail: count == 1 ? "1 album" : "\(count) albums", action: .open(name, .artist(name)), opensScreen: true)
                    }
                    next = nil
                case .artist(let name):
                    rows = try await everyAlbum(service).filter { $0.subtitle == name }.map {
                        Row(title: $0.title, detail: $0.subtitle, action: .open($0.title, .collection($0)), opensScreen: true, art: $0.artworkURL)
                    }
                    next = nil
                case .playlists, .albums:
                    let page = source == .albums ? try await service.albums(offset: offset)
                                                 : try await service.playlists(offset: offset)
                    rows = page.items.map {
                        Row(title: $0.title, detail: $0.subtitle, action: .open($0.title, .collection($0)), opensScreen: true, art: $0.artworkURL)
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
    /// Spotify can't list the artists of saved albums, so they are gathered here.
    private func everyAlbum(_ service: MusicService) async throws -> [Collection] {
        if let savedAlbums, Date().timeIntervalSince(savedAlbums.fetched) < 15 * 60 { return savedAlbums.all }
        let account = account
        var all: [Collection] = [], next: Int? = 0
        while let offset = next, all.count < 1000 {
            let page = try await service.albums(offset: offset)
            all += page.items
            next = page.nextOffset
        }
        if account == self.account { savedAlbums = (all, Date()) }
        return all
    }

    // MARK: What to show

    /// Everything on the display at a moment.
    func showing(at now: Date = Date()) -> Showing {
        var show = Showing()
        let screen = screen, playing = playback?.track
        show.page = switch screen.kind {
        case .nowPlaying: .playing
        case .list, .covers: .list
        case .menu, .clock: stack.count == 1 ? .home : .menu
        }
        show.isCovers = screen.kind == .covers
        show.isClock = screen.kind == .clock
        show.title = screen.title
        show.selection = screen.selection
        show.top = screen.top
        // Only rows in view matter, except where a finger can fling them.
        let near = screen.kind == .covers ? max(screen.selection - 6, 0)..<min(screen.selection + 7, screen.rows.count) : skin.input == .touch || show.page == .home ? 0..<screen.rows.count : max(screen.top - 1, 0)..<max(min(screen.top + 24, screen.rows.count), max(screen.top - 1, 0))
        show.rows = screen.rows.indices.map { index in
            guard near.contains(index) else { return Showing.Row(title: "") }
            let row = screen.rows[index]
            var isCurrent = false
            if let playing, case .play(let track) = row.action { isCurrent = track.isSame(as: playing) }
            return Showing.Row(title: row.title, detail: row.detail, value: row.value, opens: row.opensScreen, isCurrent: isCurrent, icon: row.icon, art: row.art)
        }
        if screen.kind != .nowPlaying, screen.rows.isEmpty {
            show.message = screen.kind == .clock ? Self.clock(at: now) : screen.message ?? screen.error ?? (screen.isLoading || screen.nextOffset != nil ? "Loading…" : "Nothing here")
        }
        if let playback, let track = playback.track {
            show.track = track
            show.elapsed = playback.progress(at: now)
            show.isPlaying = playback.isPlaying
            if queueIsWhole, let index = queue.firstIndex(where: { $0.isSame(as: track) }) {
                show.place = index + 1
                show.count = queue.count
                if !shuffle {
                    show.before = index > 0 ? queue[index - 1] : nil
                    show.after = index + 1 < queue.count ? queue[index + 1] : nil
                }
            }
        }
        show.volume = shownVolume
        show.level = if case .remote(let level)? = playback?.volume { level } else { shownVolume ?? host.phoneVolume() }
        show.isScrubbing = isScrubbing
        show.shuffle = shuffle
        show.repeatMode = repeatMode
        show.isHeld = isHeld
        show.info = info
        show.isLit = litUntil.map { $0 > now } ?? false
        show.isArmed = armedUntil.map { $0 > now } ?? false
        show.notice = notice
        show.racing = shownPlace
        show.canGoBack = stack.count > (firmware.tabs.isEmpty ? 1 : 2)
        show.tab = tab
        return show
    }

    /// The time, and under it the day.
    private static func clock(at now: Date) -> String {
        let time = now.formatted(.dateTime.hour(.conversationalDefaultDigits(amPM: .abbreviated)).minute().second())
        return "\(time)\n\(now.formatted(.dateTime.weekday(.wide)))\n\(now.formatted(.dateTime.day().month(.wide).year()))"
    }
}

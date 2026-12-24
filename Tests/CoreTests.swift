import XCTest
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
@testable import PlayerCore

final class MemoryStore: TokenStore, @unchecked Sendable {
    var tokens: SpotifyTokens?
    init(_ tokens: SpotifyTokens?) { self.tokens = tokens }
    func load() -> SpotifyTokens? { tokens }
    func save(_ tokens: SpotifyTokens?) { self.tokens = tokens }
}

/// Answers requests from a list of replies and records what was sent.
actor FakeServer {
    struct Reply { var status = 200; var body = ""; var headers: [String: String] = [:] }
    var replies: [Reply]
    var log: [String] = []
    var bodies: [String] = []
    init(_ replies: [Reply]) { self.replies = replies }
    func handle(_ request: URLRequest) -> (Data, HTTPURLResponse) {
        log.append("\(request.httpMethod!) \(request.url!.path)\(request.url!.query.map { "?" + $0 } ?? "")")
        bodies.append(request.httpBody.map { String(decoding: $0, as: UTF8.self) } ?? "")
        let reply = replies.isEmpty ? Reply(status: 500) : replies.removeFirst()
        return (Data(reply.body.utf8), HTTPURLResponse(url: request.url!, statusCode: reply.status,
                                                       httpVersion: nil, headerFields: reply.headers)!)
    }
}

final class SpotifyTests: XCTestCase {
    func make(_ replies: [FakeServer.Reply], expired: Bool = false) -> (SpotifyService, FakeServer, MemoryStore) {
        let server = FakeServer(replies)
        let store = MemoryStore(.init(access: "old", refresh: "r1", expires: Date().addingTimeInterval(expired ? -1 : 3600)))
        let transport: Transport = { await server.handle($0) }
        let auth = SpotifyAuth(clientID: "cid", store: store, transport: transport)
        return (SpotifyService(auth: auth, transport: transport, sleep: { _ in }), server, store)
    }
    let noDevice = FakeServer.Reply(status: 404, body: #"{"error":{"status":404,"message":"No active device","reason":"NO_ACTIVE_DEVICE"}}"#)

    func testPKCEEncodingMatchesRFC7636() {
        let digest = Data([19, 211, 30, 150, 26, 26, 216, 236, 47, 22, 177, 12, 76, 152, 46, 8, 118, 168, 120, 173,
                           109, 241, 68, 86, 110, 225, 137, 74, 203, 112, 249, 195])
        XCTAssertEqual(SpotifyAuth.base64URL(digest), "E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM")
    }

    func testPlaylistItemsKeepTheirRealPositions() async throws {
        let (service, server, _) = make([.init(body: """
        {"offset":0,"next":"more","items":[{"item":null},
        {"item":{"uri":"spotify:track:a","name":"A","duration_ms":61000,"artists":[{"name":"X"},{"name":"Y"}],"album":{"name":"Al","images":[{"url":"https://i/1"}]}}},
        {"item":{"uri":"spotify:episode:e","name":"E","duration_ms":5000,"show":{"name":"Pod"}}}]}
        """)])
        let list = Collection(kind: .playlist, id: "p1", uri: "spotify:playlist:p1", title: "P", subtitle: "")
        let page = try await service.tracks(in: list, offset: 0)
        XCTAssertEqual(page.items.map(\.position), [1, 2])
        XCTAssertEqual(page.items.map(\.artist), ["X, Y", "Pod"])
        XCTAssertEqual(page.items[0].duration, 61)
        XCTAssertEqual(page.nextOffset, 3)
        let log = await server.log
        XCTAssertEqual(log, ["GET /v1/playlists/p1/items?limit=100&offset=0"])
    }

    func testVolumeDependsOnTheDevice() async throws {
        let (service, server, _) = make([
            .init(body: #"{"device":{"name":"Phone","type":"Smartphone","supports_volume":false,"volume_percent":100}}"#),
            .init(body: #"{"device":{"name":"Mac","type":"Computer","supports_volume":true,"volume_percent":40}}"#),
            .init(body: #"{"device":{"name":"TV","type":"TV","supports_volume":false}}"#), .init(status: 204)])
        var found: [PlaybackState.Volume?] = []
        for _ in 0..<3 { found.append(try await service.playbackState()?.volume) }
        XCTAssertEqual(found, [.phone, .remote(0.4), .fixed])
        try await service.setVolume(0.425)
        let last = await server.log.last
        XCTAssertEqual(last, "PUT /v1/me/player/volume?volume_percent=43")
    }

    func testRepeatModesMapToSpotifyAndBack() async throws {
        let (service, server, _) = make([
            .init(body: #"{"repeat_state":"off"}"#),
            .init(body: #"{"repeat_state":"context"}"#),
            .init(body: #"{"repeat_state":"track"}"#),
            .init(status: 204), .init(status: 204), .init(status: 204),
        ])
        var found: [RepeatMode?] = []
        for _ in 0..<3 { found.append(try await service.playbackState()?.repeatMode) }
        XCTAssertEqual(found, [.off, .all, .one])
        try await service.setRepeat(.off)
        try await service.setRepeat(.all)
        try await service.setRepeat(.one)
        let log = await server.log
        XCTAssertEqual(Array(log.suffix(3)), [
            "PUT /v1/me/player/repeat?state=off",
            "PUT /v1/me/player/repeat?state=context",
            "PUT /v1/me/player/repeat?state=track",
        ])
    }

    func testNothingPlaying() async throws {
        let (service, _, _) = make([.init(status: 204)])
        let state = try await service.playbackState()
        XCTAssertNil(state)
    }

    func testPlayFallsBackToThePhone() async throws {
        let (service, server, _) = make([noDevice, .init(body: """
        {"devices":[{"id":"tv","type":"TV","is_restricted":false},{"id":"ph","type":"Smartphone","is_restricted":false}]}
        """), .init(status: 204)])
        try await service.play(.context(uri: "spotify:album:1", position: 4))
        let log = await server.log, bodies = await server.bodies
        XCTAssertEqual(log.last, "PUT /v1/me/player/play?device_id=ph")
        XCTAssertTrue(bodies[2].contains(#""position":4"#))
    }

    func testPlayWithNoDeviceAtAll() async {
        let (service, _, _) = make([noDevice, .init(body: #"{"devices":[]}"#)])
        do { try await service.resume(); XCTFail("expected an error") }
        catch { XCTAssertEqual(error as? MusicError, .noDevice) }
    }

    func testRejectedTokenIsRefreshedOnceAndRotated() async throws {
        let (service, _, store) = make([.init(status: 401),
            .init(body: #"{"access_token":"new","refresh_token":"r2","expires_in":3600}"#), .init(status: 204)])
        try await service.pause()
        XCTAssertEqual(store.tokens?.access, "new")
        XCTAssertEqual(store.tokens?.refresh, "r2")
    }

    func testParallelRequestsShareOneRefresh() async throws {
        let token = FakeServer.Reply(body: #"{"access_token":"new","expires_in":3600}"#)
        let (service, server, store) = make([token, .init(status: 204), .init(status: 204)], expired: true)
        async let a: Void = service.pause()
        async let b: Void = service.next()
        _ = try await (a, b)
        let refreshes = await server.log.filter { $0 == "POST /api/token" }.count
        XCTAssertEqual(refreshes, 1)
        XCTAssertEqual(store.tokens?.refresh, "r1")
    }

    func testRevokedSignInClearsTokensButOutageKeepsThem() async {
        let (revoked, _, store) = make([.init(status: 400, body: #"{"error":"invalid_grant"}"#)], expired: true)
        do { try await revoked.pause(); XCTFail("expected an error") }
        catch { XCTAssertEqual(error as? MusicError, .signedOut) }
        XCTAssertNil(store.tokens)

        let (outage, _, kept) = make([.init(status: 503)], expired: true)
        try? await outage.pause()
        XCTAssertNotNil(kept.tokens)
    }

    func testRateLimitRetriesButQuotaStops() async throws {
        let (limited, _, _) = make([.init(status: 429, headers: ["Retry-After": "2"]), .init(status: 204)])
        try await limited.pause()

        let (service, server, _) = make([.init(status: 429, body: #"{"error":{"reason":"QUOTA_EXCEEDED"}}"#, headers: ["Retry-After": "600"])])
        for _ in 0..<2 {
            do { _ = try await service.playlists(offset: 0); XCTFail("expected an error") }
            catch { XCTAssertEqual(error as? MusicError, .quotaExceeded) }
        }
        let count = await server.log.count
        XCTAssertEqual(count, 1)
    }

    func testSignInChecksState() async throws {
        let server = FakeServer([.init(body: #"{"access_token":"a","refresh_token":"r","expires_in":3600}"#)])
        let store = MemoryStore(nil)
        let auth = SpotifyAuth(clientID: "cid", store: store) { await server.handle($0) }
        let callback = URL(string: "retroplayer-login://callback?code=abc&state=good")!
        do { try await auth.finishSignIn(callback: callback, verifier: "v", state: "bad"); XCTFail("expected an error") } catch {}
        XCTAssertNil(store.tokens)
        try await auth.finishSignIn(callback: callback, verifier: "v", state: "good")
        XCTAssertEqual(store.tokens?.access, "a")
        let body = await server.bodies[0]
        XCTAssertTrue(body.contains("redirect_uri=retroplayer-login%3A%2F%2Fcallback"))
    }
}

final class WheelTests: XCTestCase {
    func testFullTurnsBothWaysAcrossTheWrap() {
        for direction in [1.0, -1.0] {
            var wheel = WheelTracker()
            var steps = 0
            for degree in 0...365 {
                let angle = direction * Double(degree) * .pi / 180
                steps += wheel.move(x: cos(angle), y: sin(angle))
            }
            XCTAssertEqual(steps, Int(direction) * 20)
        }
    }
}

/// Reports no device until Spotify has been "opened".
actor SleepySpotify: MusicService {
    var awake = false
    var played: [PlayTarget] = []
    func wake() { awake = true }
    func playlists(offset: Int) -> Page<Collection> { Page(items: []) }
    func albums(offset: Int) -> Page<Collection> { Page(items: []) }
    func likedTracks(offset: Int) -> Page<Track> {
        Page(items: (0..<50).map { Track(uri: "t\(offset + $0)", title: "T\(offset + $0)", artist: "", album: "", duration: 100) },
             nextOffset: offset < 100 ? offset + 50 : nil)
    }
    func tracks(in collection: Collection, offset: Int) -> Page<Track> { Page(items: []) }
    func playbackState() -> PlaybackState? { nil }
    func play(_ target: PlayTarget) throws {
        guard awake else { throw MusicError.noDevice }
        played.append(target)
    }
    func resume() {}
    func pause() {}
    func next() {}
    func previous() {}
    func seek(to position: TimeInterval) {}
    func setShuffle(_ on: Bool) {}
    func setRepeat(_ mode: RepeatMode) {}
    func setVolume(_ level: Double) {}
    func addToQueue(_ track: Track) { added.append(track.uri) }
    var added: [String] = []
}

/// Like the real thing: accepts commands at once, but reports the old state for the next few questions.
actor LaggySpotify: MusicService {
    static let songs = (0..<5).map { Track(uri: "s\($0)", title: "S\($0)", artist: "A", album: "", duration: 200) }
    var log: [String] = []
    private var index = 0, lag = 0, isForgotten = false
    private var now = PlaybackState(track: songs[0], isPlaying: true, progress: 50)
    private var reported = PlaybackState(track: songs[0], isPlaying: true, progress: 50)
    func forget() { isForgotten = true }
    private func change(_ name: String, _ edit: (inout PlaybackState) -> Void) async {
        // The first command is the slowest, so unordered ones would overtake it.
        try? await Task.sleep(for: .milliseconds(log.isEmpty ? 80 : 1))
        log.append(name)
        edit(&now)
        now.fetchedAt = Date()
        lag = 2
    }
    func playlists(offset: Int) -> Page<Collection> { Page(items: []) }
    func albums(offset: Int) -> Page<Collection> { Page(items: []) }
    func likedTracks(offset: Int) -> Page<Track> { Page(items: Self.songs) }
    func tracks(in collection: Collection, offset: Int) -> Page<Track> { Page(items: []) }
    func playbackState() -> PlaybackState? {
        if isForgotten { return nil }
        if lag > 0 { lag -= 1 } else { reported = now }
        return reported
    }
    func play(_ target: PlayTarget) async {
        guard case .tracks(let uris) = target else { return }
        index = Self.songs.firstIndex { $0.uri == uris[0] }!
        await change("play") { $0.track = Self.songs[index]; $0.isPlaying = true; $0.progress = 0 }
    }
    func resume() async { await change("resume") { $0.isPlaying = true } }
    func pause() async { await change("pause") { $0.isPlaying = false } }
    func next() async { index += 1; await change("next") { $0.track = Self.songs[index]; $0.progress = 0 } }
    func previous() async { index -= 1; await change("previous") { $0.track = Self.songs[index]; $0.progress = 0 } }
    func seek(to position: TimeInterval) async { await change("seek") { $0.progress = position } }
    func setShuffle(_ on: Bool) async { await change("shuffle") { $0.shuffle = on } }
    func setRepeat(_ mode: RepeatMode) async { await change("repeat") { $0.repeatMode = mode } }
    func setVolume(_ level: Double) {}
    func addToQueue(_ track: Track) { added.append(track.uri) }
    var added: [String] = []
}

actor RemoteSpotify: MusicService {
    var state = PlaybackState(track: Track(uri: "r0", title: "Remote", artist: "A", album: "", duration: 200),
                              isPlaying: true, volume: .remote(0.5))
    var volumes: [Double] = []
    func playlists(offset: Int) -> Page<Collection> { Page(items: []) }
    func albums(offset: Int) -> Page<Collection> { Page(items: []) }
    func likedTracks(offset: Int) -> Page<Track> { Page(items: []) }
    func tracks(in collection: Collection, offset: Int) -> Page<Track> { Page(items: []) }
    func playbackState() -> PlaybackState? { state }
    func play(_ target: PlayTarget) {}
    func resume() {}
    func pause() {}
    func next() {}
    func previous() {}
    func seek(to position: TimeInterval) {}
    func setShuffle(_ on: Bool) {}
    func setRepeat(_ mode: RepeatMode) {}
    func setVolume(_ level: Double) { volumes.append(level); state.volume = .remote(level) }
    func addToQueue(_ track: Track) {}
}

actor EmptySpotify: MusicService {
    func playlists(offset: Int) -> Page<Collection> { Page(items: []) }
    func albums(offset: Int) -> Page<Collection> { Page(items: []) }
    func likedTracks(offset: Int) -> Page<Track> { Page(items: []) }
    func tracks(in collection: Collection, offset: Int) -> Page<Track> { Page(items: []) }
    func playbackState() -> PlaybackState? { nil }
    func play(_ target: PlayTarget) {}
    func resume() {}
    func pause() {}
    func next() {}
    func previous() {}
    func seek(to position: TimeInterval) {}
    func setShuffle(_ on: Bool) {}
    func setRepeat(_ mode: RepeatMode) {}
    func setVolume(_ level: Double) {}
    func addToQueue(_ track: Track) {}
}

actor CoversSpotify: MusicService {
    private let savedAlbums = [
        Collection(kind: .album, id: "a0", uri: "spotify:album:a0", title: "First Cover", subtitle: "Artist A",
                   artworkURL: URL(string: "https://example.com/first.jpg")),
        Collection(kind: .album, id: "a1", uri: "spotify:album:a1", title: "Second Cover", subtitle: "Artist B", artworkURL: nil),
        Collection(kind: .album, id: "a2", uri: "spotify:album:a2", title: "Third Cover", subtitle: "Artist C",
                   artworkURL: URL(string: "https://example.com/third.jpg")),
    ]
    func playlists(offset: Int) -> Page<Collection> { Page(items: []) }
    func albums(offset: Int) -> Page<Collection> {
        guard savedAlbums.indices.contains(offset) else { return Page(items: [], nextOffset: nil) }
        return Page(items: [savedAlbums[offset]], nextOffset: offset + 1 < savedAlbums.count ? offset + 1 : nil)
    }
    func likedTracks(offset: Int) -> Page<Track> { Page(items: []) }
    func tracks(in collection: Collection, offset: Int) -> Page<Track> {
        Page(items: [Track(uri: "track:\(collection.id)", title: "First Song", artist: "Artist A",
                           album: collection.title, artworkURL: collection.artworkURL, duration: 180)])
    }
    func playbackState() -> PlaybackState? { nil }
    func play(_ target: PlayTarget) {}
    func resume() {}
    func pause() {}
    func next() {}
    func previous() {}
    func seek(to position: TimeInterval) {}
    func setShuffle(_ on: Bool) {}
    func setRepeat(_ mode: RepeatMode) {}
    func setVolume(_ level: Double) {}
    func addToQueue(_ track: Track) {}
}

@MainActor
final class PlayerModelTests: XCTestCase {
    var opened = 0
    var savedFullScreen: Bool?
    var savedStayAwake: Bool?
    var savedBacklight: PlayerModel.Backlight?
    var savedKeyClicks: PlayerModel.KeyClicks?
    var savedSurface: String?
    var savedVolumeLimit: PlayerModel.VolumeLimit?
    var felt: [PlayerModel.Feel] = []
    var phoneVolume = 0.5
    var savedSkin: String?

    func model(_ service: MusicService?) -> PlayerModel {
        PlayerModel(service: service, skinID: nil, host: .init(
            signIn: { DemoService() }, signOut: {}, openSpotify: { self.opened += 1 }, saveSkin: { self.savedSkin = $0 }, saveFullScreen: { self.savedFullScreen = $0 },
            saveHaptics: { _ in }, saveKeyClicks: { self.savedKeyClicks = $0 }, saveStayAwake: { self.savedStayAwake = $0 },
            saveBacklight: { self.savedBacklight = $0 }, saveSurface: { self.savedSurface = $0 }, saveVolumeLimit: { self.savedVolumeLimit = $0 },
            feel: { self.felt.append($0) }, phoneVolume: { self.phoneVolume }, setPhoneVolume: { self.phoneVolume = $0; return true }))
    }

    func wait(_ what: String, _ condition: () async -> Bool) async {
        for _ in 0..<800 {
            if await condition() { return }
            try? await Task.sleep(for: .milliseconds(10))
        }
        XCTFail("timed out: \(what)")
    }

    func testBrowseAndPlayInTheDemo() async {
        let m = model(nil)
        m.scroll(1); m.select() // Try the Demo
        XCTAssertEqual(m.screen.title, "Music")
        m.scroll(1); m.select() // Albums
        await wait("albums") { m.screen.rows.count == 4 }
        m.select()
        await wait("tracks") { m.screen.rows.count == 12 }
        m.scroll(2)
        let title = m.screen.rows[2].title
        m.select()
        XCTAssertEqual(m.screen.kind, .nowPlaying)
        XCTAssertEqual(m.playback?.track?.title, title)
        await wait("confirmed") { m.playback?.deviceName == "Demo" }
        XCTAssertEqual(m.playback?.track?.title, title)
        m.playPause()
        XCTAssertEqual(m.playback?.isPlaying, false)
        let start = m.playback!.progress
        m.scroll(4)
        XCTAssertEqual(phoneVolume, 0.625)
        XCTAssertEqual(m.shownVolume, 0.625)
        XCTAssertEqual(m.playback!.progress, start)
        m.select() // Now the wheel moves through the song.
        m.scroll(3)
        XCTAssertGreaterThanOrEqual(m.playback!.progress, 15)
        XCTAssertEqual(phoneVolume, 0.625)
        m.select()
        m.scroll(-99)
        XCTAssertEqual(phoneVolume, 0)
        m.back(); m.back()
        XCTAssertEqual(m.screen.title, "Albums")
    }

    func testOldAnswersNeverReplaceTheNewSong() async {
        let m = model(LaggySpotify())
        await m.refresh()
        m.scroll(3); m.select() // Liked Songs
        await wait("songs") { m.screen.rows.count == 5 }
        m.scroll(2); m.select()
        var seen: Set<String> = []
        for _ in 0..<350 { // Long enough to be told about the old song twice.
            seen.insert(m.playback?.track?.title ?? "none")
            await m.tick()
            try? await Task.sleep(for: .milliseconds(10))
        }
        XCTAssertEqual(seen, ["S2"])
        m.next()
        XCTAssertEqual(m.playback?.track?.title, "S3") // At once, from the list it was played from.
        m.next()
        for _ in 0..<150 {
            XCTAssertEqual(m.playback?.track?.title, "S4")
            try? await Task.sleep(for: .milliseconds(10))
        }
    }

    func testQuickPressesArriveInOrder() async {
        let service = LaggySpotify()
        let m = model(service)
        await m.refresh()
        m.playPause(); m.playPause(); m.next()
        await wait("all sent") { await service.log.count == 3 }
        let log = await service.log
        XCTAssertEqual(log, ["pause", "resume", "next"])
        await wait("new song") { m.playback?.track?.title == "S1" }
        XCTAssertEqual(m.playback?.isPlaying, true)
    }

    func testKeepsTheSongWhenSpotifyForgetsIt() async {
        let service = LaggySpotify()
        let m = model(service)
        await m.refresh()
        await service.forget()
        await m.refresh()
        XCTAssertEqual(m.playback?.track?.title, "S0")
        XCTAssertEqual(m.playback?.isPlaying, false)
    }

    func testUpIsLouderOnPlayersWithButtons() {
        let m = PlayerModel(service: DemoService(), skinID: "brick", host: model(nil).host)
        m.scroll(4); m.select() // Now Playing
        m.scroll(-1) // The Up key
        XCTAssertGreaterThan(phoneVolume, 0.5)
        m.adjust(more: false)
        XCTAssertEqual(phoneVolume, 0.5)
    }

    func testCrossPadKeysCycleRepeatAndTurnVolume() {
        let m = PlayerModel(service: DemoService(), skinID: "chip", host: model(nil).host)
        XCTAssertEqual(m.skin.shape.controls, .crossPad)
        m.cycleRepeat()
        XCTAssertEqual(m.repeatMode, .all)
        XCTAssertEqual(m.notice, "Repeat all")
        let before = phoneVolume
        m.adjustVolume(1)
        XCTAssertGreaterThan(phoneVolume, before)
        m.adjustVolume(-1)
        XCTAssertEqual(phoneVolume, before, accuracy: 0.001)
    }

    func testScrollingStopsAtTheEndsAndLoadsMore() async {
        let m = model(SleepySpotify())
        m.scroll(-5)
        XCTAssertEqual(m.screen.selection, 0)
        m.scroll(3); m.select() // Liked Songs
        await wait("first page") { m.screen.rows.count == 50 }
        m.scroll(40)
        await wait("second page") { m.screen.rows.count == 100 }
        m.scroll(999)
        XCTAssertEqual(m.screen.selection, 99)
    }

    func testPlayWaitsForSpotifyToOpen() async {
        let service = SleepySpotify()
        let m = model(service)
        m.scroll(3); m.select()
        await wait("tracks") { !m.screen.rows.isEmpty }
        m.scroll(3); m.select()
        await wait("Spotify opened") { self.opened == 1 }
        XCTAssertNotNil(m.notice)
        await service.wake()
        await m.becameActive()
        let played = await service.played
        guard case .tracks(let uris)? = played.first else { return XCTFail("nothing played") }
        XCTAssertEqual(uris.first, "t3")
        XCTAssertNil(m.notice)
    }

    func testSkins() {
        let m = model(nil)
        m.scroll(2); m.select()
        XCTAssertEqual(m.screen.rows.map(\.title), Skin.Style.allCases.map(\.rawValue))
        m.scroll(Skin.Style.allCases.firstIndex(of: .keys)!); m.select()
        XCTAssertEqual(m.screen.title, "Push Buttons")
        m.select()
        XCTAssertEqual(m.skin.id, "brick")
        m.back(); m.back(); m.select() // The menu now opens on the group in use.
        XCTAssertEqual(m.screen.selection, Skin.Style.allCases.firstIndex(of: .keys))
    }

    func testRepeatCyclesFromHome() async {
        let m = model(LaggySpotify())
        await m.refresh()
        XCTAssertEqual(m.screen.rows[7].title, "Repeat: Off")
        m.scroll(7); m.select()
        XCTAssertEqual(m.repeatMode, .all)
        XCTAssertEqual(m.screen.rows[7].title, "Repeat: All")
        XCTAssertEqual(m.notice, "Repeat all")
        m.select()
        XCTAssertEqual(m.repeatMode, .one)
        XCTAssertEqual(m.screen.rows[7].title, "Repeat: One")
        m.select()
        XCTAssertEqual(m.repeatMode, .off)
        XCTAssertEqual(m.screen.rows[7].title, "Repeat: Off")
    }

    func testShuffleToggleShowsState() {
        let m = model(EmptySpotify())
        XCTAssertEqual(m.screen.rows[5].title, "Shuffle: Off")
        m.scroll(5); m.select()
        XCTAssertEqual(m.shuffle, true)
        XCTAssertEqual(m.screen.rows[5].title, "Shuffle: On")
        XCTAssertEqual(m.notice, "Shuffle on")
        m.select()
        XCTAssertEqual(m.shuffle, false)
        XCTAssertEqual(m.screen.rows[5].title, "Shuffle: Off")
        XCTAssertEqual(m.notice, "Shuffle off")
    }

    func testShuffleSongsWithNoLikedSongs() async {
        let m = model(EmptySpotify())
        m.scroll(6); m.select()
        await wait("empty notice") { m.notice == "No liked songs to shuffle." }
        XCTAssertTrue(m.shuffle)
        XCTAssertEqual(m.screen.title, "Music")
        XCTAssertEqual(m.screen.rows[5].title, "Shuffle: On")
        XCTAssertNil(m.playback)
    }

    func testShuffleSongsPlaysShuffledLikedSongsInDemo() async {
        let demo = DemoService()
        let m = PlayerModel(service: demo, skinID: nil, host: model(nil).host)
        let liked = await demo.likedTracks(offset: 0).items
        m.scroll(6); m.select()
        await wait("now playing") { m.screen.kind == .nowPlaying }
        await wait("settled") { m.playback?.deviceName == "Demo" }
        let playing = await demo.playbackState()
        XCTAssertEqual(playing?.shuffle, true)
        XCTAssertEqual(playing?.isPlaying, true)
        XCTAssertTrue(playing?.track.map { track in liked.contains { $0.isSame(as: track) } } == true)
        XCTAssertTrue(m.shuffle)
        m.back()
        XCTAssertEqual(m.screen.title, "Music")
        XCTAssertEqual(m.screen.rows[5].title, "Shuffle: On")
    }

    func testDemoKeepsChosenSongOrder() async {
        let demo = DemoService()
        let liked = await demo.likedTracks(offset: 0).items
        let order = [liked[7], liked[2], liked[5]]
        await demo.play(.tracks(order.map(\.uri)))
        let state = await demo.playbackState()
        XCTAssertEqual(state?.track?.uri, liked[7].uri)
    }

    func testHoldLocksNavigationAndSelection() async {
        let m = model(SleepySpotify())
        XCTAssertFalse(m.isHeld)
        m.scroll(3); m.select() // Liked Songs
        await wait("songs") { m.screen.rows.count == 50 }
        m.scroll(5)

        m.setHold(true)
        m.scroll(1)
        m.adjust(more: true)
        m.select()
        m.hold()
        m.select(row: 10)
        m.hold(row: 10)
        m.back()
        m.goHome()
        m.showNowPlaying()
        XCTAssertEqual(m.screen.title, "Liked Songs")
        XCTAssertEqual(m.screen.selection, 5)
        XCTAssertEqual(m.stack.count, 2)
        XCTAssertNil(m.playback)

        m.setHold(false)
        m.scroll(1)
        XCTAssertEqual(m.screen.selection, 6)
        m.back()
        XCTAssertEqual(m.screen.title, "Music")
    }

    func testHoldLocksPlaybackControlsWhileMusicContinues() async {
        let demo = DemoService()
        let m = PlayerModel(service: demo, skinID: nil, host: model(nil).host)
        m.scroll(3); m.select() // Liked Songs
        await wait("liked songs") { m.screen.rows.count == 40 }
        m.select()
        await wait("playing") { m.playback?.deviceName == "Demo" && m.playback?.isPlaying == true }
        let track = m.playback?.track
        let depth = m.stack.count

        m.setHold(true)
        m.playPause()
        m.next()
        m.previous()
        m.seek(to: 100)
        m.select()
        m.scroll(4)
        m.back()
        m.goHome()
        m.showNowPlaying()
        XCTAssertFalse(m.isScrubbing)
        XCTAssertNil(m.shownVolume)
        XCTAssertEqual(m.screen.kind, .nowPlaying)
        XCTAssertEqual(m.stack.count, depth)
        XCTAssertEqual(m.playback?.track, track)
        XCTAssertEqual(m.playback?.isPlaying, true)
        XCTAssertLessThan(m.playback?.progress ?? 100, 5)

        await m.refresh()
        XCTAssertEqual(m.playback?.track, track)
        XCTAssertEqual(m.playback?.isPlaying, true)

        m.setHold(false)
        m.playPause()
        XCTAssertEqual(m.playback?.isPlaying, false)
    }

    func testCoversOpenAlbumsAndReturnHome() async {
        let demo = DemoService()
        let m = PlayerModel(service: demo, skinID: nil, host: model(nil).host)
        m.scroll(2); m.select() // Covers
        await wait("covers") { m.screen.kind == .covers && m.screen.rows.count == 4 }
        XCTAssertEqual(m.screen.title, "Covers")
        XCTAssertTrue(m.screen.rows.allSatisfy { $0.artworkURL == nil })

        m.scroll(99)
        XCTAssertEqual(m.screen.selection, 3)
        m.scroll(-99)
        XCTAssertEqual(m.screen.selection, 0)
        m.scroll(2)
        let album = m.screen.rows[2]
        XCTAssertEqual(album.title, "Night Bus Atlas")
        m.select()
        XCTAssertEqual(m.screen.title, album.title)
        guard case .list(_) = m.screen.kind else { return XCTFail("album did not open") }
        await wait("tracks") { m.screen.rows.count == 12 }
        m.back()
        XCTAssertEqual(m.screen.kind, .covers)
        XCTAssertEqual(m.screen.selection, 2)
        m.back()
        XCTAssertEqual(m.screen.title, "Music")
        XCTAssertEqual(m.screen.kind, .menu)
    }

    func testCoversLoadArtworkAndPages() async {
        let m = PlayerModel(service: CoversSpotify(), skinID: nil, host: model(nil).host)
        m.scroll(2); m.select() // Covers
        await wait("first cover") { m.screen.rows.count == 1 }
        XCTAssertEqual(m.screen.nextOffset, 1)
        XCTAssertEqual(m.screen.rows[0].artworkURL?.absoluteString, "https://example.com/first.jpg")
        m.rowAppeared(0)
        await wait("second cover") { m.screen.rows.count == 2 }
        XCTAssertNil(m.screen.rows[1].artworkURL)
        m.scroll(1)
        await wait("third cover") { m.screen.rows.count == 3 }
        XCTAssertEqual(m.screen.rows[2].artworkURL?.absoluteString, "https://example.com/third.jpg")
        XCTAssertNil(m.screen.nextOffset)
    }

    func testListRowsKeepArtworkForAlbumsAndSongs() async {
        let m = PlayerModel(service: CoversSpotify(), skinID: nil, host: model(nil).host)
        m.scroll(1); m.select() // Albums
        await wait("album row") { !m.screen.rows.isEmpty }
        XCTAssertEqual(m.screen.rows[0].artworkURL?.absoluteString, "https://example.com/first.jpg")
        m.select()
        await wait("song row") { !m.screen.rows.isEmpty }
        XCTAssertEqual(m.screen.rows[0].artworkURL?.absoluteString, "https://example.com/first.jpg")
    }

    func testClockScreenWorksWithoutAService() {
        let m = model(nil)
        XCTAssertEqual(m.screen.rows.map(\.title), ["Sign in to Spotify", "Try the Demo", "Skins", "Clock"])
        m.scroll(3); m.select()
        XCTAssertEqual(m.screen.kind, .clock)
        XCTAssertEqual(m.screen.title, "Clock")
        XCTAssertTrue(m.canGoBack)
        m.scroll(1)
        m.select()
        XCTAssertEqual(m.screen.kind, .clock)
        m.back()
        XCTAssertEqual(m.screen.title, "Clickabilly")
        XCTAssertEqual(m.screen.kind, .menu)
    }

    func testClockScreenWorksWhenSignedIn() {
        let m = model(SleepySpotify())
        XCTAssertEqual(m.screen.rows.last?.title, "Clock")
        XCTAssertEqual(m.screen.rows[8].title, "Settings")
        m.scroll(9); m.select()
        XCTAssertEqual(m.screen.kind, .clock)
        XCTAssertEqual(m.screen.title, "Clock")
        m.back()
        XCTAssertEqual(m.screen.title, "Music")
        XCTAssertEqual(m.screen.kind, .menu)
    }

    func testColours() {
        let m = PlayerModel(service: SleepySpotify(), skinID: "limeade", host: model(nil).host) // Saved by an old version.
        XCTAssertEqual(m.skin.key, "sorbet/green")
        m.scroll(8); m.select() // Settings
        XCTAssertEqual(m.screen.rows[1].title, "Colour: Green")
        m.scroll(1); m.select()
        XCTAssertEqual(m.screen.rows.map(\.title), ["Pink", "Green", "Blue", "Gold", "Silver"])
        XCTAssertEqual(m.screen.selection, 1)
        m.scroll(1); m.select()
        XCTAssertEqual(savedSkin, "sorbet/blue")
        m.back()
        XCTAssertEqual(m.screen.rows[1].title, "Colour: Blue")
        m.scroll(-1); m.select(); m.select(); m.select() // Skins > Small Wheels > the same player keeps its colour.
        XCTAssertEqual(m.screen.title, "Sorbet Colours")
        XCTAssertEqual(m.skin.colour, "Blue")
    }

    func testFullScreenOnlyAppliesWhereItFits() {
        let m = PlayerModel(service: SleepySpotify(), skinID: "dime", host: model(nil).host)
        m.scroll(8); m.select() // Settings
        m.scroll(3); m.select() // Full Screen, after Skins, Colour and Surface
        XCTAssertEqual(savedFullScreen, true)
        XCTAssertEqual(m.screen.rows[3].title, "Full Screen: On")
        XCTAssertFalse(m.fillsScreen)
        XCTAssertNotNil(m.notice)
        m.scroll(-3); m.select() // Skins
        m.scroll(-99); m.select() // Full-Size Wheels
        m.scroll(-99); m.select() // Pearl
        XCTAssertTrue(m.fillsScreen)
    }

    func testEdgesAreFeltOnce() {
        let m = model(SleepySpotify())
        m.scroll(-1); m.scroll(-1)
        XCTAssertEqual(felt, [.edge])
        m.scroll(1); m.scroll(-1); m.scroll(-1)
        XCTAssertEqual(felt, [.edge, .step, .step, .edge])
    }

    func testHoldingAddsToTheQueue() async {
        let service = LaggySpotify()
        let m = model(service)
        await m.refresh()
        m.scroll(3); m.select()
        await wait("songs") { m.screen.rows.count == 5 }
        m.scroll(3); m.hold()
        await wait("queued") { m.notice?.contains("S3") == true }
        let added = await service.added
        XCTAssertEqual(added, ["s3"])
        XCTAssertEqual(m.playback?.track?.title, "S0")
        m.next()
        XCTAssertEqual(m.playback?.track?.title, "S3") // The queue comes first.
    }

    func testQueueInTheDemo() async throws {
        let demo = DemoService()
        let songs = await demo.likedTracks(offset: 0).items
        await demo.play(.tracks(songs.prefix(3).map(\.uri)))
        try await demo.addToQueue(songs[8])
        try await demo.addToQueue(songs[9])
        var heard: [String?] = []
        for _ in 0..<3 { await demo.next(); heard.append(await demo.playbackState()?.track?.uri) }
        XCTAssertEqual(heard, [songs[8].uri, songs[9].uri, songs[1].uri])
    }

    func testDemoHonoursRepeatModes() async {
        let demo = DemoService()
        let songs = await demo.likedTracks(offset: 0).items
        let first = songs[0], second = songs[1]
        let pair = [first.uri, second.uri]

        await demo.play(.tracks(pair))
        await demo.setRepeat(.off)
        await demo.seek(to: first.duration)
        var state = await demo.playbackState()
        XCTAssertEqual(state?.track?.uri, second.uri)
        XCTAssertEqual(state?.isPlaying, true)
        await demo.seek(to: second.duration)
        state = await demo.playbackState()
        XCTAssertEqual(state?.track?.uri, second.uri)
        XCTAssertEqual(state?.isPlaying, false)
        XCTAssertEqual(state?.repeatMode, .off)

        await demo.play(.tracks(pair))
        await demo.next()
        await demo.setRepeat(.all)
        await demo.seek(to: second.duration)
        state = await demo.playbackState()
        XCTAssertEqual(state?.track?.uri, first.uri)
        XCTAssertEqual(state?.isPlaying, true)

        await demo.setRepeat(.one)
        await demo.seek(to: first.duration)
        state = await demo.playbackState()
        XCTAssertEqual(state?.track?.uri, first.uri)
        XCTAssertEqual(state?.isPlaying, true)
        XCTAssertEqual(state?.progress ?? -1, 0, accuracy: 0.01)
    }

    func testShortcutsJumpAround() async {
        let m = model(SleepySpotify())
        m.scroll(3); m.select()
        m.showNowPlaying()
        XCTAssertEqual(m.screen.kind, .nowPlaying)
        m.back()
        XCTAssertEqual(m.screen.title, "Liked Songs")
        m.hold() // Nothing to queue while loading.
        m.goHome()
        XCTAssertFalse(m.canGoBack)
    }

    func testListsReopenAtTheSamePlace() async {
        let m = model(SleepySpotify())
        m.scroll(3); m.select()
        await wait("songs") { m.screen.rows.count == 50 }
        m.scroll(12)
        m.goHome()
        m.scroll(3); m.select()
        XCTAssertEqual(m.screen.selection, 12)
        XCTAssertEqual(m.screen.rows.count, 50)
        m.scroll(30) // It can still load the rest.
        await wait("second page") { m.screen.rows.count == 100 }
    }

    func testFastSpinsSkipAhead() async {
        let m = model(SleepySpotify())
        m.scroll(3); m.select()
        await wait("songs") { m.screen.rows.count == 50 }
        var now = Date()
        for _ in 0..<10 { now += 0.2; m.scroll(1, at: now) } // Unhurried
        XCTAssertEqual(m.screen.selection, 10)
        XCTAssertNil(m.shownPlace)
        for _ in 0..<12 { now += 0.03; m.scroll(1, at: now) }
        XCTAssertGreaterThan(m.screen.selection, 35)
        XCTAssertEqual(m.shownPlace, m.screen.selection + 1)
        let place = m.screen.selection
        now += 0.03; m.scroll(-1, at: now) // Turning back is exact at once.
        XCTAssertEqual(m.screen.selection, place - 1)
    }

    func testSurface() {
        let m = model(SleepySpotify())
        XCTAssertEqual(m.backdrop, m.skin.backdrop)
        m.scroll(8); m.select()
        m.scroll(2); m.select()
        XCTAssertEqual(m.screen.rows.count, Surface.all.count + 1)
        m.scroll(2); m.select()
        XCTAssertEqual(savedSurface, "walnut")
        XCTAssertEqual(m.backdrop, Surface.all[1].backdrop)
        m.back()
        XCTAssertEqual(m.screen.rows[2].title, "Surface: Walnut")
        m.select()
        XCTAssertEqual(m.screen.selection, 2)
        m.scroll(-99); m.select()
        XCTAssertNil(savedSurface)
        XCTAssertEqual(m.backdrop, m.skin.backdrop)
        let restored = PlayerModel(service: nil, skinID: nil, surfaceID: "marble", host: m.host)
        XCTAssertEqual(restored.surface?.name, "White Marble")
    }

    func testPauseSurvivesAQuickSeek() async {
        let service = LaggySpotify()
        let m = model(service)
        await m.refresh()
        m.seek(to: 120)
        m.playPause()
        for _ in 0..<250 {
            XCTAssertEqual(m.playback?.isPlaying, false)
            XCTAssertGreaterThan(m.playback!.progress, 110)
            await m.tick()
            try? await Task.sleep(for: .milliseconds(10))
        }
        let log = await service.log
        XCTAssertEqual(log, ["pause", "seek"])
    }

    func testASeekNeverLandsOnTheNextSong() async {
        let service = LaggySpotify()
        let m = model(service)
        await m.refresh()
        m.seek(to: 120)
        m.next()
        try? await Task.sleep(for: .milliseconds(700))
        let log = await service.log
        XCTAssertEqual(log, ["next"])
    }

    func testPreviousRightAfterNext() async {
        let m = model(LaggySpotify())
        await m.refresh()
        m.scroll(3); m.select()
        await wait("songs") { m.screen.rows.count == 5 }
        m.scroll(1); m.select() // S1
        await wait("S1 settled") { m.playback?.track?.title == "S1" }
        try? await Task.sleep(for: .seconds(2))
        m.next(); m.previous()
        await wait("back on S1") { m.playback?.track?.title == "S1" }
    }

    func testNothingIsLeftFromTheLastAccount() async {
        let m = model(LaggySpotify())
        await m.refresh()
        m.scroll(3); m.select()
        await wait("songs") { m.screen.rows.count == 5 }
        m.hold()
        m.goHome()
        m.scroll(8); m.select(); m.scroll(99); m.select() // Sign Out
        try? await Task.sleep(for: .milliseconds(200))
        XCTAssertNil(m.playback)
        XCTAssertNil(m.notice)
        XCTAssertEqual(m.screen.title, "Clickabilly")
    }

    func testStayAwake() {
        let m = model(SleepySpotify())
        XCTAssertFalse(m.staysAwake)
        m.scroll(8); m.select()
        m.scroll(6); m.select()
        XCTAssertEqual(m.screen.rows[6].title, "Stay Awake: On")
        XCTAssertEqual(savedStayAwake, true)
        m.select()
        XCTAssertEqual(m.screen.rows[6].title, "Stay Awake: Off")
        XCTAssertEqual(savedStayAwake, false)
    }

    func testHapticStrengthCycles() {
        let m = model(SleepySpotify())
        m.scroll(8); m.select()
        m.scroll(4)
        let seen = (0..<4).map { _ in m.select(); return m.screen.rows[4].title }
        XCTAssertEqual(seen, ["Haptics: Medium", "Haptics: Light", "Haptics: Off", "Haptics: Strong"])
    }

    func testKeyClicksCyclesAndRestores() {
        let m = model(SleepySpotify())
        XCTAssertEqual(m.keyClicks, .off)
        XCTAssertNil(PlayerModel.KeyClicks.off.volume)
        XCTAssertLessThan(PlayerModel.KeyClicks.soft.volume ?? 0, PlayerModel.KeyClicks.loud.volume ?? 0)
        m.scroll(8); m.select() // Settings
        m.scroll(5); m.select() // Key Clicks
        XCTAssertEqual(m.keyClicks, .soft)
        XCTAssertEqual(m.screen.rows[5].title, "Key Clicks: Soft")
        XCTAssertEqual(savedKeyClicks, .soft)
        m.select()
        XCTAssertEqual(m.keyClicks, .loud)
        XCTAssertEqual(m.screen.rows[5].title, "Key Clicks: Loud")
        XCTAssertEqual(savedKeyClicks, .loud)
        m.select()
        XCTAssertEqual(m.keyClicks, .off)
        XCTAssertEqual(m.screen.rows[5].title, "Key Clicks: Off")
        XCTAssertEqual(savedKeyClicks, .off)

        let restored = PlayerModel(service: SleepySpotify(), skinID: nil, keyClicks: .loud, host: m.host)
        XCTAssertEqual(restored.keyClicks, .loud)
        restored.scroll(8); restored.select()
        XCTAssertEqual(restored.screen.rows[5].title, "Key Clicks: Loud")
    }

    func testKeyClicksStayIndependentOfHaptics() {
        let m = model(SleepySpotify())
        m.scroll(8); m.select() // Settings
        m.scroll(4); m.select() // Haptics: Medium
        m.select() // Light
        m.select() // Off
        XCTAssertEqual(m.haptics, .off)
        m.scroll(1); m.select() // Key Clicks: Soft
        XCTAssertEqual(m.keyClicks, .soft)
        XCTAssertEqual(m.haptics, .off)
        XCTAssertEqual(savedKeyClicks, .soft)
    }

    func testKeyClickVoiceMatchesControls() {
        let voices: [(Skin.Controls, PlayerModel.KeyClickVoice)] = [
            (.wheel, .detent), (.keysAndWheel, .detent), (.homeWheel, .detent), (.menuWheel, .detent),
            (.pad, .tap), (.strip, .tap), (.zenPanel, .tap), (.touch, .tap), (.fuzePlus, .tap),
            (.shaker, .tap), (.rolly, .tap),
            (.brick, .clack), (.joystick, .clack), (.keypad, .clack), (.crossPad, .clack),
            (.zuneDpad, .clack), (.clipRing, .clack), (.clipZip, .clack), (.clipSport, .clack),
            (.c200Keys, .clack), (.expressKeys, .clack), (.archosDisk, .clack), (.pmp300, .clack),
            (.shuffle4, .clack), (.cubeCluster, .clack), (.beoPad, .clack), (.discus, .clack),
            (.watchKeys, .clack), (.muvo, .clack), (.t10, .clack), (.ifpRing, .clack),
            (.beanKeys, .clack), (.cali, .clack),
        ]
        for (controls, voice) in voices {
            XCTAssertEqual(controls.clickVoice, voice)
        }
    }

    func testBacklightCyclesAndRestores() {
        let m = model(SleepySpotify())
        XCTAssertEqual(m.backlight, .off)
        m.scroll(8); m.select() // Settings
        m.scroll(7); m.select() // Backlight
        XCTAssertEqual(m.backlight, .fifteen)
        XCTAssertEqual(m.screen.rows[7].title, "Backlight: 15 seconds")
        XCTAssertEqual(savedBacklight, .fifteen)
        m.select()
        XCTAssertEqual(m.backlight, .thirty)
        XCTAssertEqual(m.screen.rows[7].title, "Backlight: 30 seconds")
        XCTAssertEqual(savedBacklight, .thirty)
        m.select()
        XCTAssertEqual(m.backlight, .off)
        XCTAssertEqual(m.screen.rows[7].title, "Backlight: Off")
        XCTAssertEqual(savedBacklight, .off)

        let restored = PlayerModel(service: SleepySpotify(), skinID: nil, backlight: .thirty, host: m.host)
        XCTAssertEqual(restored.backlight, .thirty)
        restored.scroll(8); restored.select()
        XCTAssertEqual(restored.screen.rows[7].title, "Backlight: 30 seconds")
    }

    func testBacklightDimsAfterIdleAndInputWakes() {
        let m = model(SleepySpotify())
        let start = Date()
        m.noteActivity(at: start)
        m.updateBacklight(now: start.addingTimeInterval(100))
        XCTAssertFalse(m.isDimmed)

        m.scroll(8); m.select() // Settings
        m.scroll(7); m.select() // Backlight: 15 seconds
        let quiet = Date()
        m.noteActivity(at: quiet)
        m.updateBacklight(now: quiet.addingTimeInterval(14.9))
        XCTAssertFalse(m.isDimmed)
        m.updateBacklight(now: quiet.addingTimeInterval(15))
        XCTAssertTrue(m.isDimmed)

        m.noteActivity(at: quiet.addingTimeInterval(16))
        XCTAssertFalse(m.isDimmed)
        m.updateBacklight(now: quiet.addingTimeInterval(30.9))
        XCTAssertFalse(m.isDimmed)
        m.updateBacklight(now: quiet.addingTimeInterval(31))
        XCTAssertTrue(m.isDimmed)

        m.setHold(true)
        XCTAssertFalse(m.isDimmed)
        m.setHold(false)
    }

    func testVolumeLimitCyclesAndRestores() {
        phoneVolume = 0.9
        let m = model(SleepySpotify())
        m.scroll(8); m.select() // Settings
        m.scroll(8); m.select() // Volume Limit
        XCTAssertEqual(m.volumeLimit, .sixty)
        XCTAssertEqual(m.screen.rows[8].title, "Volume Limit: 60%")
        XCTAssertEqual(savedVolumeLimit, .sixty)
        XCTAssertEqual(phoneVolume, 0.6, accuracy: 0.001)
        m.select()
        XCTAssertEqual(m.volumeLimit, .eighty)
        XCTAssertEqual(m.screen.rows[8].title, "Volume Limit: 80%")
        XCTAssertEqual(savedVolumeLimit, .eighty)
        m.select()
        XCTAssertEqual(m.volumeLimit, .off)
        XCTAssertEqual(m.screen.rows[8].title, "Volume Limit: Off")
        XCTAssertEqual(savedVolumeLimit, .off)

        let restored = PlayerModel(service: SleepySpotify(), skinID: nil, volumeLimit: .eighty, host: m.host)
        XCTAssertEqual(restored.volumeLimit, .eighty)
        restored.scroll(8); restored.select()
        XCTAssertEqual(restored.screen.rows[8].title, "Volume Limit: 80%")
    }

    func testVolumeLimitCapsPhoneAndSideButtons() async {
        phoneVolume = 0.9
        let m = PlayerModel(service: SleepySpotify(), skinID: nil, volumeLimit: .sixty, host: model(nil).host)
        await m.becameActive()
        XCTAssertEqual(phoneVolume, 0.6, accuracy: 0.001)
        phoneVolume = 0.9
        m.phoneVolumeChanged(to: 0.9)
        XCTAssertEqual(phoneVolume, 0.6, accuracy: 0.001)

        phoneVolume = 0.5
        m.showNowPlaying()
        for _ in 0..<6 { m.scroll(1) }
        XCTAssertEqual(phoneVolume, 0.6, accuracy: 0.001)
        XCTAssertEqual(m.shownVolume ?? -1, 0.6, accuracy: 0.001)
        m.scroll(1)
        XCTAssertEqual(phoneVolume, 0.6, accuracy: 0.001)
        XCTAssertEqual(m.shownVolume ?? -1, 0.6, accuracy: 0.001)

        phoneVolume = 0.8
        m.phoneVolumeChanged(to: 0.8)
        XCTAssertEqual(phoneVolume, 0.6, accuracy: 0.001)
        XCTAssertEqual(m.shownVolume ?? -1, 0.6, accuracy: 0.001)
    }

    func testVolumeLimitCapsRemoteDevice() async {
        let service = RemoteSpotify()
        let m = PlayerModel(service: service, skinID: nil, volumeLimit: .sixty, host: model(nil).host)
        await m.refresh()
        m.showNowPlaying()
        for _ in 0..<8 { m.scroll(1) }
        XCTAssertEqual(m.playback?.volume, .remote(0.6))
        XCTAssertEqual(m.shownVolume ?? -1, 0.6, accuracy: 0.001)
        await wait("remote volume capped") { await service.volumes.last == 0.6 }
    }

    func testSleepTimerCyclesOffAndDurations() {
        let m = model(SleepySpotify())
        XCTAssertEqual(m.sleepTimer, .off)
        XCTAssertNil(m.sleepTimerMinutes())
        m.scroll(8); m.select() // Settings
        m.scroll(9); m.select() // Sleep Timer
        XCTAssertEqual(m.sleepTimer, .fifteen)
        XCTAssertEqual(m.screen.rows[9].title, "Sleep Timer: 15 minutes")
        XCTAssertEqual(m.sleepTimerMinutes(), 15)
        m.updateSleepTimer(now: Date().addingTimeInterval(60))
        XCTAssertEqual(m.sleepTimer, .fifteen)
        m.select()
        XCTAssertEqual(m.sleepTimer, .thirty)
        XCTAssertEqual(m.screen.rows[9].title, "Sleep Timer: 30 minutes")
        XCTAssertEqual(m.sleepTimerMinutes(), 30)
        m.select()
        XCTAssertEqual(m.sleepTimer, .sixty)
        XCTAssertEqual(m.sleepTimerMinutes(), 60)
        m.select()
        XCTAssertEqual(m.sleepTimer, .ninety)
        XCTAssertEqual(m.sleepTimerMinutes(), 90)
        m.select()
        XCTAssertEqual(m.sleepTimer, .off)
        XCTAssertNil(m.sleepTimerMinutes())
        XCTAssertEqual(m.screen.rows[9].title, "Sleep Timer: Off")
    }

    func testSleepTimerPausesAtZeroEvenWhenHeld() async {
        let demo = DemoService()
        let m = PlayerModel(service: demo, skinID: nil, host: model(nil).host)
        m.scroll(3); m.select() // Liked Songs
        await wait("liked songs") { m.screen.rows.count == 40 }
        m.select()
        await wait("playing") { m.playback?.deviceName == "Demo" && m.playback?.isPlaying == true }
        m.goHome()
        m.scroll(8); m.select() // Settings
        m.scroll(9); m.select() // Sleep Timer: 15 minutes
        XCTAssertEqual(m.sleepTimer, .fifteen)
        m.setHold(true)
        m.updateSleepTimer(now: Date().addingTimeInterval(15 * 60 + 1))
        XCTAssertTrue(m.isHeld)
        XCTAssertEqual(m.sleepTimer, .off)
        XCTAssertNil(m.sleepTimerMinutes())
        XCTAssertEqual(m.playback?.isPlaying, false)
        XCTAssertEqual(m.notice, "Sleep timer ended. Playback paused.")
        XCTAssertEqual(m.screen.rows[9].title, "Sleep Timer: Off")
        await wait("demo paused") { await demo.playbackState()?.isPlaying == false }
    }

    func testSignOutClearsTheSleepTimer() {
        let m = model(SleepySpotify())
        m.scroll(8); m.select() // Settings
        m.scroll(9); m.select() // Sleep Timer: 15 minutes
        XCTAssertEqual(m.sleepTimer, .fifteen)
        m.goHome()
        m.scroll(8); m.select()
        m.scroll(99); m.select() // Sign Out
        XCTAssertEqual(m.sleepTimer, .off)
        XCTAssertNil(m.sleepTimerMinutes())
        XCTAssertEqual(m.screen.title, "Clickabilly")
        XCTAssertEqual(m.screen.rows.map(\.title), ["Sign in to Spotify", "Try the Demo", "Skins", "Clock"])
    }

    func testTouchScrollingLoadsMore() async {
        let m = model(SleepySpotify())
        m.scroll(3); m.select()
        await wait("first page") { m.screen.rows.count == 50 }
        m.rowAppeared(10)
        XCTAssertFalse(m.screen.isLoading)
        m.rowAppeared(45)
        await wait("second page") { m.screen.rows.count == 100 }
    }
}

final class SkinTests: XCTestCase {
    func testListArtOnlyWhereEveryPlayerHasRoom() {
        var shownAny = false, hiddenAny = false
        for (short, long) in [(320.0, 548.0), (375, 647), (440, 860)] {
            for skin in Skin.all {
                let bounds = skin.shape.sideways ? (long, short) : (short, long)
                let player = skin.shape.size(width: bounds.0, height: bounds.1)
                let width = player.width * skin.shape.screenWidth
                let height = player.height * skin.shape.screenHeight
                let shows = skin.showsRowArt(displayWidth: width, displayHeight: height)
                shownAny = shownAny || shows
                hiddenAny = hiddenAny || !shows
                if skin.display.monochrome || height < 185 || width < 260 { XCTAssertFalse(shows, skin.id) }
                if shows {
                    let art = skin.shape.controls == .touch ? 30.0 : 26.0
                    let roomForText = width - 24 - art - 9 - 28
                    XCTAssertGreaterThanOrEqual(roomForText, 150, skin.id)
                }
            }
        }
        XCTAssertTrue(shownAny)
        XCTAssertTrue(hiddenAny)
    }

    func testIDsAreUnique() {
        XCTAssertEqual(Set(Skin.all.map(\.id)).count, Skin.all.count)
        XCTAssertEqual(Set(Skin.all.map(\.name)).count, Skin.all.count)
    }

    func testEveryColourCanBeSavedAndToldApart() {
        for skin in Skin.all {
            let colours = skin.colours
            XCTAssertEqual(colours.count > 1, skin.colour != nil, skin.id)
            XCTAssertEqual(Set(colours.map(\.swatch)).count, colours.count, skin.id)
            for colour in colours { XCTAssertEqual(Skin.find(colour.key), colour) }
        }
    }

    func testPlayersStandOutFromTheBackdrop() {
        func parts(_ hex: UInt32) -> [Double] { [16, 8, 0].map { Double(hex >> UInt32($0) & 0xFF) } }
        for skin in Skin.all.flatMap(\.colours) {
            let gap = zip(parts(skin.body), zip(parts(skin.backdrop.top), parts(skin.backdrop.bottom)))
                .reduce(0) { $0 + pow($1.0 - ($1.1.0 + $1.1.1) / 2, 2) }.squareRoot()
            XCTAssertGreaterThan(gap, 35, skin.key)
        }
    }

    func testSansaFuzeAndM250WearTheirRealControls() {
        let fuze = Skin.find("beacon")
        XCTAssertEqual(fuze?.basis, "SanDisk Sansa Fuze (2008)")
        XCTAssertEqual(fuze?.shape.controls, .homeWheel)
        XCTAssertEqual(fuze?.style, .classic)
        let fuzePlus = Skin.find("glide")
        XCTAssertEqual(fuzePlus?.basis, "SanDisk Sansa Fuze+ (2010)")
        XCTAssertEqual(fuzePlus?.shape.controls, .fuzePlus)
        let m250 = Skin.all.first { $0.basis == "SanDisk Sansa m250 (2005)" }
        XCTAssertNotNil(m250)
        XCTAssertEqual(m250?.shape.controls, .crossPad)
        XCTAssertEqual(m250?.style, .keys)
        XCTAssertTrue(m250?.display.monochrome ?? false)
        XCTAssertFalse(m250?.shape.sideways ?? true)
    }

    func testStylesMatchWhatYouSee() {
        for skin in Skin.all where skin.style != .odd {
            let expected: Skin.Style = switch skin.shape.controls {
            case .wheel, .keysAndWheel, .homeWheel, .menuWheel:
                skin.shape.scale > 0.8 ? .classic : .mini
            case .pad, .strip, .zenPanel, .fuzePlus, .zuneDpad: .pad
            case .touch: .touch
            case .joystick, .keypad:
                skin.shape.corner == 0.5 || skin.shape.outline != .rounded ? .round : skin.shape.sideways ? .wide : .keys
            default:
                skin.shape.outline != .rounded || skin.shape.corner == 0.5 ? .round : skin.shape.sideways ? .wide : .keys
            }
            XCTAssertEqual(skin.style, expected, skin.name)
        }
    }

    func testEverySkinNamesARealPlayer() {
        for skin in Skin.all { XCTAssertFalse(skin.basis.isEmpty, skin.id) }
    }

    func testEveryStyleHasSkins() {
        for style in Skin.Style.allCases { XCTAssertGreaterThan(style.skins.count, 1, style.rawValue) }
    }

    func testEveryPlayerFitsSmallAndLargePhones() {
        for (short, long) in [(320.0, 548.0), (375, 647), (440, 860)] {
            for skin in Skin.all {
                let (width, height) = skin.shape.sideways ? (long, short) : (short, long)
                let size = skin.shape.size(width: width, height: height)
                XCTAssertLessThan(size.width, width, skin.id)
                XCTAssertLessThan(size.height, height, skin.id)
            }
        }
    }

    func testTextIsReadable() {
        func luminance(_ hex: UInt32) -> Double {
            let parts = [16, 8, 0].map { shift -> Double in
                let value = Double(hex >> UInt32(shift) & 0xFF) / 255
                return value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
            }
            return 0.2126 * parts[0] + 0.7152 * parts[1] + 0.0722 * parts[2]
        }
        func contrast(_ a: UInt32, _ b: UInt32) -> Double {
            let pair = [luminance(a), luminance(b)].sorted()
            return (pair[1] + 0.05) / (pair[0] + 0.05)
        }
        for skin in Skin.all.flatMap(\.colours) {
            XCTAssertGreaterThan(contrast(skin.display.text, skin.display.back), 4.5, skin.id)
            XCTAssertGreaterThan(contrast(skin.display.highlightText, skin.display.highlight), 4.5, skin.id)
            XCTAssertGreaterThan(contrast(skin.controlText, skin.control), 3, skin.key)
        }
    }

    func testLongNamesRestThenSlideAndRepeat() {
        XCTAssertEqual(Slide.offset(after: 1.9, width: 284), 0)
        XCTAssertEqual(Slide.offset(after: 3, width: 284), 32)
        XCTAssertEqual(Slide.offset(after: 11.99, width: 284), 320, accuracy: 0.5) // The second copy is now in place.
        XCTAssertEqual(Slide.offset(after: 12.5, width: 284), 0)
        XCTAssertEqual(Slide.offset(after: -1, width: 284), 0)
    }

    func testSlideTracker() {
        var slide = SlideTracker()
        XCTAssertEqual([10, 23, 50, 21, -30].map { slide.move(distance: $0) }, [0, 1, 1, -2, -1])
    }
}

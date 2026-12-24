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
    func setVolume(_ level: Double) {}
    func addToQueue(_ track: Track) { added.append(track.uri) }
    var added: [String] = []
}

@MainActor
final class PlayerModelTests: XCTestCase {
    var opened = 0
    var savedSize: PlayerModel.Size?
    var spoken: [String] = []
    var savedStayAwake: Bool?
    var savedSurface: String?
    var felt: [PlayerModel.Feel] = []
    var phoneVolume = 0.5
    var savedSkin: String?

    func model(_ service: MusicService?, _ skin: String? = nil) -> PlayerModel {
        PlayerModel(service: service, skinID: skin, host: .init(
            signIn: { DemoService() }, signOut: {}, openSpotify: { self.opened += 1 }, saveSkin: { self.savedSkin = $0 }, saveSize: { self.savedSize = $0 },
            saveHaptics: { _ in }, saveStayAwake: { self.savedStayAwake = $0 }, saveSurface: { self.savedSurface = $0 }, feel: { self.felt.append($0) },
            phoneVolume: { self.phoneVolume }, setPhoneVolume: { self.phoneVolume = $0; return true },
            speak: { self.spoken.append($0) }))
    }

    /// Turns to an entry by its name and presses Select, through as many menus as needed.
    func pick(_ m: PlayerModel, _ titles: String..., file: StaticString = #filePath, line: UInt = #line) {
        for title in titles {
            guard let row = m.screen.rows.firstIndex(where: { $0.title == title }) else { return XCTFail("no \(title) in \(m.screen.rows.map(\.title))", file: file, line: line) }
            if row != m.screen.selection { m.scroll(row - m.screen.selection) }
            m.select()
        }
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
        pick(m, "Try the Demo", "Music", "Albums")
        await wait("albums") { m.screen.rows.count == 4 }
        m.select()
        await wait("tracks") { m.screen.rows.count == 12 }
        XCTAssertFalse(m.showing().rows.contains(where: \.isCurrent))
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
        pick(m, "Music", "Songs")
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
        let m = model(DemoService(), "brick")
        m.showNowPlaying()
        m.scroll(-1) // The Up key
        XCTAssertGreaterThan(phoneVolume, 0.5)
        m.adjust(more: false)
        XCTAssertEqual(phoneVolume, 0.5)
    }

    func testMenusComeFromThePlayer() async {
        let m = model(LaggySpotify(), "ember")
        XCTAssertEqual(m.screen.rows.map(\.title), ["Playlists", "Browse", "Extras", "Settings"])
        await m.refresh()
        XCTAssertEqual(m.screen.rows.last?.title, "Now Playing") // Only there while there is something to show.
        m.wear("pearl")
        XCTAssertEqual(m.screen.rows.first?.title, "Music")
        XCTAssertEqual(savedSkin, "pearl")
        pick(m, "Extras", "Notes")
        XCTAssertEqual(m.showing().message, "No notes")
        m.press(.menu); m.press(.menu); m.press(.menu)
        XCTAssertEqual(m.showing().page, .home)
    }

    func testChangingPlayersKeepsNowPlaying() async {
        let m = model(LaggySpotify())
        await m.refresh()
        m.showNowPlaying()
        m.wear("marathon")
        XCTAssertEqual(m.screen.kind, .nowPlaying)
        m.press(.menu)
        XCTAssertFalse(m.canGoBack)
    }

    func testDeviceKeys() async {
        let m = model(DemoService())
        pick(m, "Music", "Songs")
        await wait("songs") { m.screen.rows.count == 40 }
        m.press(.right) // Opens, as Select does.
        XCTAssertEqual(m.screen.kind, .nowPlaying)
        XCTAssertEqual(m.showing().place, 1)
        XCTAssertEqual(m.showing().count, 40)
        m.press(.louder)
        XCTAssertGreaterThan(phoneVolume, 0.5)
        m.press(.power)
        XCTAssertTrue(m.isAsleep)
        m.press(.menu) // Only wakes it.
        XCTAssertEqual(m.screen.kind, .nowPlaying)
        m.seek(to: 60)
        m.press(.left) // Back to the start of the song first.
        XCTAssertLessThan(m.playback!.progress, 1)
        XCTAssertEqual(m.showing().place, 1)
        m.hold(.next)
        try? await Task.sleep(for: .milliseconds(500))
        m.release()
        XCTAssertGreaterThan(m.playback!.progress, 5)
        XCTAssertEqual(m.showing().place, 1)
        m.press(.speak)
        XCTAssertEqual(spoken, ["\(m.playback!.track!.title), by The Placeholders"])
        m.press(.menu)
        XCTAssertEqual(m.showing().rows.firstIndex(where: \.isCurrent), 0)
    }

    func testArtistsAreGatheredFromAlbums() async {
        let m = model(DemoService())
        pick(m, "Music", "Artists")
        await wait("artists") { m.screen.rows.count == 1 }
        XCTAssertEqual(m.screen.rows[0].detail, "4 albums")
        m.select()
        await wait("albums") { m.screen.rows.count == 4 }
        m.select()
        await wait("songs") { m.screen.rows.count == 12 }
    }

    func testShuffleSongs() async {
        let m = model(DemoService())
        pick(m, "Shuffle Songs")
        await wait("playing") { m.screen.kind == .nowPlaying }
        XCTAssertEqual(m.showing().count, 40)
    }

    func testTheListOnlyMovesWhenTheHighlightReachesItsEnd() async {
        let m = model(DemoService()) // Shows nine rows.
        pick(m, "Music", "Songs")
        await wait("songs") { m.screen.rows.count == 40 }
        let visible = m.skin.firmware.visible
        m.scroll(visible - 1)
        XCTAssertEqual(m.screen.top, 0)
        m.scroll(1)
        XCTAssertEqual(m.screen.top, 1)
        m.scroll(-3)
        XCTAssertEqual(m.screen.top, 1)
        m.scroll(-visible)
        XCTAssertEqual(m.screen.top, 0)
    }

    func testTouchscreens() async {
        let m = model(DemoService(), "slate")
        m.select(row: m.screen.rows.firstIndex { $0.title == "Music" }!)
        XCTAssertEqual(m.showing().tab, 0)
        XCTAssertFalse(m.showing().canGoBack)
        m.openTab(2)
        await wait("songs") { m.screen.rows.count == 40 }
        XCTAssertEqual(m.showing().tab, 2)
        m.select(row: 4)
        m.drag(.volume, to: 0.25)
        XCTAssertEqual(phoneVolume, 0.25)
        m.drag(.scrub, to: 0.5)
        XCTAssertEqual(m.showing().fraction, 0.5, accuracy: 0.02)
        m.press(.home)
        XCTAssertEqual(m.showing().page, .home)
        m.wear("stamp")
        m.turnPage(1)
        XCTAssertEqual(m.screen.selection, 4)
        m.turnPage(1); m.turnPage(1)
        XCTAssertEqual(felt.last, .edge)
    }

    func testMusicForPlayersWithoutADisplay() async throws {
        let m = model(DemoService(), "lapel")
        let library = try await m.library()
        XCTAssertEqual(library.count, 7)
        m.play(library[3])
        await wait("playing") { m.playback?.track?.album == "Paper Satellites" }
    }

    func testScrollingStopsAtTheEndsAndLoadsMore() async {
        let m = model(SleepySpotify())
        m.scroll(-5)
        XCTAssertEqual(m.screen.selection, 0)
        pick(m, "Music", "Songs")
        await wait("first page") { m.screen.rows.count == 50 }
        m.scroll(40)
        await wait("second page") { m.screen.rows.count == 100 }
        m.scroll(999)
        XCTAssertEqual(m.screen.selection, 99)
    }

    func testPlayWaitsForSpotifyToOpen() async {
        let service = SleepySpotify()
        let m = model(service)
        pick(m, "Music", "Songs")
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

    func testColours() {
        let m = model(SleepySpotify(), "limeade") // Saved by an old version.
        XCTAssertEqual(m.skin.key, "sorbet/green")
        m.scroll(1)
        m.wear("sorbet/blue")
        XCTAssertEqual(savedSkin, "sorbet/blue")
        XCTAssertEqual(m.screen.selection, 1) // The same player, so it stays where it was.
    }

    func testFullScreenOnlyAppliesWhereItFits() {
        let m = model(SleepySpotify(), "stamp")
        m.resize(.full)
        XCTAssertEqual(savedSize, .full)
        XCTAssertFalse(m.fillsScreen)
        XCTAssertNotNil(m.notice)
        m.wear("pearl")
        XCTAssertTrue(m.fillsScreen)
    }

    func testAppSettingsOpenFromThePlayer() {
        let m = model(SleepySpotify())
        pick(m, "Settings", "Clickabilly")
        XCTAssertTrue(m.showsDrawer)
        XCTAssertEqual(m.screen.title, "Settings")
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
        pick(m, "Music", "Songs")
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

    func testShortcutsJumpAround() async {
        let m = model(SleepySpotify())
        pick(m, "Music", "Songs")
        m.showNowPlaying()
        XCTAssertEqual(m.screen.kind, .nowPlaying)
        m.back()
        XCTAssertEqual(m.screen.title, "Songs")
        m.hold() // Nothing to queue while loading.
        m.goHome()
        XCTAssertFalse(m.canGoBack)
    }

    func testListsReopenAtTheSamePlace() async {
        let m = model(SleepySpotify())
        pick(m, "Music", "Songs")
        await wait("songs") { m.screen.rows.count == 50 }
        m.scroll(12)
        m.goHome()
        pick(m, "Music", "Songs")
        XCTAssertEqual(m.screen.selection, 12)
        XCTAssertEqual(m.screen.rows.count, 50)
        m.scroll(30) // It can still load the rest.
        await wait("second page") { m.screen.rows.count == 100 }
    }

    func testFastSpinsSkipAhead() async {
        let m = model(SleepySpotify())
        pick(m, "Music", "Songs")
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
        m.lay(on: "walnut")
        XCTAssertEqual(savedSurface, "walnut")
        XCTAssertEqual(m.backdrop, Surface.all[1].backdrop)
        m.lay(on: nil)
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
        pick(m, "Music", "Songs")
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
        pick(m, "Music", "Songs")
        await wait("songs") { m.screen.rows.count == 5 }
        m.hold()
        m.goHome()
        m.signOut()
        try? await Task.sleep(for: .milliseconds(200))
        XCTAssertNil(m.playback)
        XCTAssertNil(m.notice)
        XCTAssertEqual(m.screen.rows.map(\.title), ["Sign in to Spotify", "Try the Demo", "Clickabilly"])
    }

    func testSettingsOnThePlayer() {
        let m = model(SleepySpotify())
        pick(m, "Settings", "Backlight")
        XCTAssertEqual(savedStayAwake, true)
        XCTAssertEqual(m.screen.rows[m.screen.selection].value, "Always On")
        m.select()
        XCTAssertEqual(savedStayAwake, false)
        pick(m, "Clicker")
        XCTAssertEqual(m.screen.rows[m.screen.selection].value, "Medium")
        m.setHaptics(.off) // From the drawer.
        XCTAssertEqual(m.screen.rows[m.screen.selection].value, "Off")
    }

    func testTouchScrollingLoadsMore() async {
        let m = model(SleepySpotify())
        pick(m, "Music", "Songs")
        await wait("first page") { m.screen.rows.count == 50 }
        m.rowAppeared(10)
        XCTAssertFalse(m.screen.isLoading)
        m.rowAppeared(45)
        await wait("second page") { m.screen.rows.count == 100 }
    }

    // MARK: Every player's own keys

    /// Everything a finger can do to a player at this moment, as PlayerView and GlassView pass it on.
    private func moves(_ m: PlayerModel) -> [(name: String, move: () -> Void)] {
        var all: [(String, () -> Void)] = []
        func press(_ key: Device.Key?) {
            guard let key else { return }
            all.append((key.rawValue, { m.press(key); m.release() }))
            if m.holdLabel(key) != nil { all.append(("hold \(key.rawValue)", { m.hold(key); m.release() })) }
        }
        func slide() { for steps in [-3, -1, 1, 4] { all.append(("slide \(steps)", { m.scroll(steps) })) } }
        for part in m.skin.blueprint.device(m.skin).parts {
            switch part.action {
            case .key(let key): press(key)
            case .ring(let keys): slide(); keys.forEach(press)
            case .pad(let keys, let middle): slide(); keys.forEach(press); press(middle)
            case .band(let keys): keys.forEach(press)
            }
        }
        for target in m.skin.firmware.screen(m.showing()).targets {
            switch target.action {
            case .key(let key): press(key)
            case .row(let row): all.append(("row \(row)", { m.select(row: row) }))
            case .tab(let tab): all.append(("tab \(tab)", { m.openTab(tab) }))
            case .nowPlaying: all.append(("now playing", { m.showNowPlaying() }))
            case .scrub, .volume: all.append(("bar", { m.drag(target.action, to: 0.4) }))
            }
        }
        if m.skin.input == .touch, m.skin.firmware.screen(m.showing()).scroller != nil {
            for row in m.screen.rows.indices.prefix(12) { all.append(("row \(row)", { m.select(row: row) })) }
        }
        return all
    }

    /// Presses each player's keys at random. Whatever happens, it has to draw, and music has to be within reach.
    func testEveryPlayerCanFindPlayAndLeaveMusic() async {
        for skin in Skin.all where skin.blueprint.hasMenus {
            var luck: UInt64 = 7
            func pick(_ count: Int) -> Int {
                luck = luck &* 6364136223846793005 &+ 1442695040888963407
                return Int((luck >> 33) % UInt64(count))
            }
            let m = model(DemoService(), skin.id)
            var hasListed = false, hasPlayed = false, hasLeft = false, presses = 0
            while presses < 3000, !(hasListed && hasPlayed && hasLeft && presses > 250) {
                presses += 1
                let all = moves(m)
                guard !all.isEmpty else { return XCTFail("\(skin.id) has nothing to press") }
                // A few times over, as a thumb does, or it would hardly ever get down a list.
                let chosen = pick(all.count)
                for _ in 0..<(["up", "down"].contains(all[chosen].name) ? 1 + pick(5) : 1) { all[chosen].move() }
                m.showsDrawer = false
                for _ in 0..<100 where m.screen.isLoading { try? await Task.sleep(for: .milliseconds(2)) }
                let show = m.showing()
                XCTAssertTrue(show.page == .playing || !show.rows.isEmpty || show.message != nil, skin.id)
                _ = skin.firmware.screen(show)
                if show.page == .list, show.rows.count > 2 { hasListed = true }
                if show.page == .playing, show.isPlaying { hasPlayed = true }
                if hasPlayed, show.page == .home { hasLeft = true }
            }
            XCTAssertTrue(hasListed, "\(skin.id) never showed a list")
            XCTAssertTrue(hasPlayed, "\(skin.id) never played")
            XCTAssertTrue(hasLeft, "\(skin.id) never came home")
        }
    }

    func testEveryScreenOfEveryPlayerDraws() {
        let song = Track(uri: "a", title: "Señorita 夜に駆ける – A Rather Long Name for a Song That Won't Fit 🎧", artist: "Björk & 椎名林檎", album: "Ágætis byrjun", duration: 3725)
        for skin in Skin.all {
            let firmware = skin.firmware, glass = skin.blueprint.device(skin).glass
            var shows: [Showing] = []
            for page in [Showing.Page.home, .menu, .list, .playing] {
                for count in [0, 1, 3, 60] {
                    var show = Showing()
                    show.page = page
                    show.title = song.title
                    // The main menu always has all of its own entries.
                    show.rows = page == .home ? firmware.home.map { .init(title: $0.title, icon: $0.icon) }
                        : (0..<count).map { .init(title: $0 % 2 == 0 ? song.title : "", detail: song.artist, value: $0 == 1 ? "On" : "", opens: $0 == 2, isCurrent: $0 == 0) }
                    show.canGoBack = page != .home
                    if show.rows.isEmpty { show.message = "Nothing here" }
                    for selection in Set([0, show.rows.count / 2, max(show.rows.count - 1, 0)]) {
                        show.selection = selection
                        show.top = min(selection, max(show.rows.count - firmware.visible, 0))
                        show.age = Double(selection) * 3
                        shows.append(show)
                        var full = show
                        full.track = song
                        full.elapsed = 5000
                        full.place = 1234
                        full.count = 12345
                        (full.isPlaying, full.shuffle, full.isLit, full.isArmed, full.isCharging) = (true, true, true, true, true)
                        full.before = song
                        full.after = song
                        full.info = 5 + selection
                        full.battery = 0
                        shows.append(full)
                        full.volume = 1
                        full.level = 1
                        full.racing = selection + 1
                        full.notice = "Added to queue: \(song.title)"
                        full.tab = firmware.tabs.isEmpty ? nil : firmware.tabs.count - 1
                        shows.append(full)
                        full.isScrubbing = true
                        full.volume = 0
                        shows.append(full)
                    }
                }
            }
            for show in shows {
                let picture = firmware.screen(show)
                guard let glass else { continue }
                // The Rolly only has lights, which are out until it plays.
                if skin.blueprint.hasMenus { XCTAssertFalse(picture.drawing.steps.isEmpty, "\(skin.id) \(show.page)") }
                for target in picture.targets {
                    XCTAssertTrue(CGRect(origin: .zero, size: glass.pixels).intersects(target.area), "\(skin.id): \(target.label)")
                }
                if let scroller = picture.scroller { for row in show.rows.indices.prefix(3) { _ = scroller.draw(row) } }
            }
        }
    }

    func testMainMenusGoRoundWhereTheyDid() {
        let m = model(DemoService(), "halo")
        XCTAssertTrue(m.skin.firmware.wrapsHome)
        m.scroll(-1)
        XCTAssertEqual(m.screen.selection, m.screen.rows.count - 1)
        m.scroll(1)
        XCTAssertEqual(m.screen.selection, 0)
        let pod = model(DemoService(), "pearl")
        pod.scroll(-1)
        XCTAssertEqual(pod.screen.selection, 0)
    }

    func testIconGridsMoveByRows() {
        let m = model(DemoService(), "memo")
        let columns = m.skin.firmware.homeColumns
        XCTAssertGreaterThan(columns, 1)
        m.press(.down)
        XCTAssertEqual(m.screen.selection, columns)
        m.press(.right)
        XCTAssertEqual(m.screen.selection, columns + 1)
        m.press(.up)
        XCTAssertEqual(m.screen.selection, 1)
    }

    func testApplicationKeysOpenFromAnywhere() async {
        let m = model(DemoService(), "memo")
        m.press(.third)
        XCTAssertEqual(m.screen.title, "Albums")
        await wait("albums") { !m.screen.rows.isEmpty }
        m.press(.second)
        XCTAssertEqual(m.screen.title, "Artists")
        m.press(.home)
        XCTAssertEqual(m.showing().page, .home)
    }

    func testShakes() async {
        let nano = model(DemoService(), "ribbon")
        nano.shake() // Nothing to change yet.
        nano.shuffleSongs()
        await wait("playing") { nano.playback?.track != nil }
        let first = nano.playback!.track!
        nano.shake()
        await wait("another") { nano.playback?.track != first }

        let egg = model(DemoService(), "yolk")
        egg.shuffleSongs()
        await wait("playing") { egg.playback?.track != nil }
        let shuffles = egg.playback!.shuffle
        egg.shake() // It isn't listening.
        XCTAssertEqual(egg.playback!.shuffle, shuffles)
        egg.press(.play); egg.press(.play)
        XCTAssertTrue(egg.showing().isArmed)
        egg.shake()
        XCTAssertEqual(egg.playback!.shuffle, !shuffles)
        XCTAssertFalse(egg.showing().isArmed)
    }

    func testKeysThatOnlySomePlayersHave() async {
        let m = model(DemoService())
        pick(m, "Music", "Songs")
        await wait("songs") { m.screen.rows.count == 40 }
        m.press(.pageDown)
        XCTAssertGreaterThan(m.screen.selection, 3)
        m.press(.pageUp)
        XCTAssertEqual(m.screen.selection, 0)
        m.select()
        m.press(.info)
        XCTAssertEqual(m.showing().info, 1)
        m.press(.light)
        XCTAssertTrue(m.showing().isLit)
        XCTAssertFalse(m.showing(at: Date().addingTimeInterval(4)).isLit)
        m.press(.playing) // Goes back to the list, and to the song again.
        XCTAssertEqual(m.showing().page, .list)
        m.press(.playing)
        XCTAssertEqual(m.showing().page, .playing)
        m.seek(to: 60)
        m.press(.stop)
        XCTAssertEqual(m.playback?.isPlaying, false)
        XCTAssertLessThan(m.playback!.progress, 1)
        XCTAssertEqual(m.showing().page, .list)
    }

    func testHoldsHaveNames() {
        let pod = model(DemoService(), "pearl")
        XCTAssertEqual(pod.holdLabel(.play), "Now Playing")
        XCTAssertEqual(pod.holdLabel(.menu), "Home")
        XCTAssertNil(pod.holdLabel(.louder))
        XCTAssertNil(model(DemoService(), "lapel").holdLabel(.play)) // Has no screens to go to.
        XCTAssertEqual(model(DemoService(), "yolk").holdLabel(.play), "Shuffle")
    }
}

final class SkinTests: XCTestCase {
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

    func testStylesMatchWhatYouSee() {
        for skin in Skin.all where skin.style != .odd && skin.style != .round {
            let expected: [Skin.Style] = switch skin.input {
            case .wheel, .dial: [.classic, .mini]
            case .pad: [.pad]
            case .touch: [.touch]
            case .keys: [skin.isSideways ? .wide : .keys]
            }
            XCTAssertTrue(expected.contains(skin.style), skin.name)
        }
    }

    func testEverySkinNamesARealPlayer() {
        for skin in Skin.all { XCTAssertFalse(skin.basis.isEmpty, skin.id) }
    }

    func testEveryStyleHasSkins() {
        for style in Skin.Style.allCases { XCTAssertGreaterThan(style.skins.count, 1, style.rawValue) }
    }

    func testEveryPlayerIsMeasured() {
        XCTAssertEqual(Set(Blueprint.all.keys), Set(Skin.all.map(\.id)))
        for skin in Skin.all.flatMap(\.colours) {
            let device = skin.blueprint.device(skin)
            let body = CGRect(origin: .zero, size: device.size), room = body.insetBy(dx: -device.overhang - 6, dy: -device.overhang - 6)
            XCTAssertFalse(device.art.steps.isEmpty, skin.key)
            XCTAssertFalse(device.parts.isEmpty, skin.key)
            for part in device.parts {
                XCTAssertTrue(room.contains(part.form.bounds), "\(skin.key): \(part.label)")
                // Keys on the sides stick out a little, but enough has to be on the player to hit them on a narrow phone.
                let seen = part.form.bounds.insetBy(dx: -part.reach, dy: -part.reach).intersection(body.insetBy(dx: -1.5, dy: -1.5))
                XCTAssertGreaterThan(min(seen.width, seen.height), 3.4, "\(skin.key): \(part.label)")
                XCTAssertFalse(part.label.isEmpty, skin.key)
            }
            if let glass = device.glass {
                XCTAssertTrue(room.contains(glass.frame), skin.key)
                // Dots are square, give or take.
                XCTAssertEqual(glass.frame.width / glass.pixels.width, glass.frame.height / glass.pixels.height, accuracy: 0.04, skin.key)
            }
        }
    }

    func testFullScreenPlayersFillAPhone() {
        for skin in Skin.all where skin.canFill {
            for ratio in [2.0, 2.165] {
                let extra = skin.blueprint.width * ratio - skin.blueprint.height
                guard extra > 0 else { continue }
                let device = skin.blueprint.device(skin, extra: extra)
                XCTAssertEqual(device.size.height / device.size.width, ratio, accuracy: 0.001, skin.id)
                for part in device.parts { XCTAssertLessThanOrEqual(part.form.bounds.maxY, device.size.height + 0.01, "\(skin.id): \(part.label)") }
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
            // Labels are as faint as the real ones, as long as they can be made out.
            XCTAssertGreaterThan(contrast(skin.controlText, skin.control), 1.7, skin.key)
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

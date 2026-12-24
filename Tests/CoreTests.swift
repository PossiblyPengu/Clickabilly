import XCTest
#if canImport(CoreGraphics)
import CoreGraphics
#endif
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

    func testStationsAreAskedForByAddressAlone() async throws {
        let (service, server, _) = make([.init(status: 204), .init(body: #"{"is_playing":true,"progress_ms":0,"item":null,"context":{"type":"playlist","uri":"spotify:playlist:37i9dQZF1EYkqdzj48dyYq"},"device":{"id":"d","name":"Phone","supports_volume":false}}"#)])
        try await service.play(.station(Station.djURI))
        let log = await server.log, bodies = await server.bodies
        XCTAssertEqual(log[0], "PUT /v1/me/player/play")
        // The DJ has no list of songs, so there is no place in it to start from.
        XCTAssertEqual(bodies[0], #"{"context_uri":"spotify:playlist:37i9dQZF1EYkqdzj48dyYq"}"#)
        // While he talks there is no song.
        let state = try await service.playbackState()
        XCTAssertNil(state?.track)
        XCTAssertEqual(state?.contextURI, Station.djURI)
        XCTAssertEqual(state?.isPlaying, true)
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

/// Has the DJ and a few playlists. Its DJ can be on, ignored without a word, or refused.
actor RadioSpotify: MusicService {
    enum DJ { case works, talks, ignored, refused }
    static let lists = ["Focus", "Gym", "Road Trip"].map { Collection(kind: .playlist, id: $0, uri: "spotify:playlist:\($0)", title: $0, subtitle: "") }
    private(set) var dj: DJ
    private(set) var log: [String] = []
    var state: PlaybackState?
    init(_ dj: DJ = .works, shuffle: Bool = false) {
        self.dj = dj
        state = PlaybackState(track: Track(uri: "old", title: "Old", artist: "A", album: "", duration: 200), isPlaying: false, shuffle: shuffle)
    }
    func become(_ dj: DJ) { self.dj = dj }
    /// As when something is started in Spotify itself.
    func start(_ uri: String?, _ title: String) {
        state = PlaybackState(track: Track(uri: title, title: title, artist: "B", album: "", duration: 200), isPlaying: true, contextURI: uri)
    }
    func playlists(offset: Int) -> Page<Collection> { Page(items: Self.lists) }
    func albums(offset: Int) -> Page<Collection> { Page(items: []) }
    func likedTracks(offset: Int) -> Page<Track> { Page(items: [Track(uri: "l", title: "Liked", artist: "", album: "", duration: 100)]) }
    func tracks(in collection: Collection, offset: Int) -> Page<Track> { Page(items: []) }
    func playbackState() -> PlaybackState? { state }
    func play(_ target: PlayTarget) throws {
        guard case .station(let uri) = target else {
            log.append("play songs")
            return start(nil, "Liked")
        }
        log.append("play \(uri.split(separator: ":").last!)")
        guard uri == Station.djURI else {
            let shuffle = state?.shuffle == true
            start(uri, "On \(uri)")
            state?.shuffle = shuffle
            return
        }
        switch dj {
        case .works: start(uri, "Picked")
        case .talks:
            start(uri, "")
            state?.track = nil
        case .ignored: break
        case .refused: throw MusicError.http(404, "Not found")
        }
    }
    func resume() { log.append("resume"); state?.isPlaying = true }
    func pause() { log.append("pause"); state?.isPlaying = false }
    func next() { log.append("next") }
    func previous() { log.append("previous") }
    func seek(to position: TimeInterval) { log.append("seek") }
    func setShuffle(_ on: Bool) { log.append("shuffle \(on)"); state?.shuffle = on }
    func setRepeat(_ mode: RepeatMode) {}
    func setVolume(_ level: Double) {}
    func addToQueue(_ track: Track) { log.append("queue") }
}

@MainActor
final class RadioTests: XCTestCase {
    var opened: [String?] = []
    let live = "play 37i9dQZF1EYkqdzj48dyYq"

    func model(_ service: MusicService, _ skin: String) -> PlayerModel {
        PlayerModel(service: service, skinID: skin, host: .init(
            signIn: { DemoService() }, signOut: {}, openSpotify: { self.opened.append($0) }, saveSkin: { _ in }, saveSize: { _ in }, saveHaptics: { _ in }, saveKeyClicks: { _ in },
            saveStayAwake: { _ in }, saveBacklight: { _ in }, saveVolumeLimit: { _ in }, saveSurface: { _ in }, feel: { _ in }, phoneVolume: { 0.5 }, setPhoneVolume: { _ in true }, speak: { _ in }))
    }

    func wait(_ what: String, _ condition: () async -> Bool) async {
        for _ in 0..<800 {
            if await condition() { return }
            try? await Task.sleep(for: .milliseconds(10))
        }
        XCTFail("timed out: \(what)")
    }

    /// Finds the radio in the player's own menus, however deep it is.
    func openRadio(_ m: PlayerModel, file: StaticString = #filePath, line: UInt = #line) {
        func path(_ entries: [Firmware.Entry]) -> [String]? {
            for entry in entries {
                if case .radio = entry.kind { return [entry.title] }
                if case .menu(let inner) = entry.kind, let rest = path(inner) { return [entry.title] + rest }
            }
            return nil
        }
        guard let titles = path(m.skin.firmware.home) else { return XCTFail("\(m.skin.id) has no radio", file: file, line: line) }
        // Some menus leave out Now Playing while nothing does.
        for title in titles {
            guard let row = m.screen.rows.firstIndex(where: { $0.title == title }) else { return XCTFail("\(m.skin.id): no \(title)", file: file, line: line) }
            m.select(row: row)
        }
    }

    func testEveryPlaylistHasAPlaceOfItsOwnThatItKeeps() {
        let lists = (0..<60).map { Collection(kind: .playlist, id: "\($0)", uri: "spotify:playlist:list\($0)", title: "List \($0)", subtitle: "") }
        let dial = Station.dial(lists)
        XCTAssertEqual(dial.count, Station.most)
        XCTAssertEqual(dial.first, .dj)
        XCTAssertEqual(dial.map(\.frequency), dial.map(\.frequency).sorted())
        for (one, next) in zip(dial, dial.dropFirst()) { XCTAssertGreaterThanOrEqual(next.frequency - one.frequency, 4) }
        for station in dial {
            XCTAssertTrue(Station.band.contains(station.frequency))
            XCTAssertEqual((station.frequency - Station.band.lowerBound) % Station.step, 0, "\(station)")
        }
        // Another one at the end of the list moves nothing.
        let few = Station.dial(Array(lists.prefix(5)))
        for station in few { XCTAssertTrue(Station.dial(Array(lists.prefix(6))).contains(station)) }
        // The DJ isn't there twice if it was saved as a playlist.
        XCTAssertEqual(Station.dial([Collection(kind: .playlist, id: "x", uri: Station.djURI, title: "DJ", subtitle: "")]), [.dj])
        XCTAssertEqual(Station.dial([]), [.dj])
    }

    func testTheDialGoesRound() {
        XCTAssertEqual(Station.step(from: 1079, by: 1), 875)
        XCTAssertEqual(Station.step(from: 875, by: -1), 1079)
        XCTAssertEqual(Station.step(from: 881, by: 3), 887)
        XCTAssertEqual(Station.written(881), "88.1")
        XCTAssertEqual(Station.written(1001), "100.1")
    }

    func testPlayersWithATunerAreTheOnesWithARadio() {
        func has(_ entries: [Firmware.Entry]) -> Bool {
            entries.contains { entry in
                if case .radio = entry.kind { return true }
                if case .menu(let inner) = entry.kind { return has(inner) }
                return false
            }
        }
        for skin in Skin.all { XCTAssertEqual(has(skin.firmware.home), skin.firmware.tuner != nil, skin.id) }
        XCTAssertGreaterThan(Skin.all.filter { $0.firmware.tuner != nil }.count, 20)
    }

    func testOpeningTheRadioStartsTheDJ() async {
        let spotify = RadioSpotify(shuffle: true), m = model(spotify, "campfire")
        await m.refresh()
        openRadio(m)
        XCTAssertEqual(m.screen.kind, .radio)
        XCTAssertEqual(m.showing().radio?.written, "88.1")
        XCTAssertEqual(m.showing().radio?.title, "Spotify DJ")
        await wait("the DJ") { m.showing().radio?.title == "Picked" }
        let radio = m.showing().radio
        XCTAssertEqual(radio?.isLive, true)
        XCTAssertEqual(radio?.isMuted, false)
        // The DJ decides on his own order, so shuffle is left alone.
        let log = await spotify.log
        XCTAssertEqual(log, [live])
        XCTAssertEqual(opened.count, 0)
    }

    func testTheNextStationIsAPlaylistShuffled() async {
        let spotify = RadioSpotify(), m = model(spotify, "campfire")
        await m.refresh()
        openRadio(m)
        await wait("stations") { m.stations.count == 4 }
        await wait("the DJ") { m.showing().radio?.title == "Picked" }
        m.press(.right)
        let station = m.stations[1]
        XCTAssertEqual(m.dial, station.frequency)
        XCTAssertEqual(m.showing().radio?.preset, 2)
        await wait("the station") { await spotify.state?.contextURI == station.uri }
        await wait("shuffle") { await spotify.state?.shuffle == true }
        await wait("its song") { m.showing().radio?.title == "On \(station.uri)" }
        // Whatever plays next goes back to what was chosen before.
        m.goHome()
        XCTAssertFalse(m.shuffle)
    }

    func testRunningPastStationsPlaysOnlyTheLast() async {
        let spotify = RadioSpotify(), m = model(spotify, "campfire")
        openRadio(m)
        await wait("stations") { m.stations.count == 4 }
        await wait("the DJ") { await spotify.log.count == 1 }
        for _ in 0..<3 { m.press(.right) }
        let last = m.stations[3]
        await wait("the last") { await spotify.state?.contextURI == last.uri }
        let plays = await spotify.log.filter { $0.hasPrefix("play") }
        XCTAssertEqual(plays.count, 2)
    }

    func testBetweenStationsIsSilence() async {
        let spotify = RadioSpotify(), m = model(spotify, "halo")
        openRadio(m)
        await wait("stations") { m.stations.count == 4 }
        await wait("the DJ") { m.showing().radio?.title == "Picked" }
        m.press(.next)
        XCTAssertEqual(m.dial, 883)
        XCTAssertNil(m.showing().radio?.station)
        XCTAssertEqual(m.showing().radio?.title, "No station")
        await wait("silence") { await spotify.log.last == "pause" }
        // Back again it goes on.
        m.press(.previous)
        await wait("sound") { await spotify.log.last == "resume" }
        XCTAssertEqual(m.showing().radio?.isLive, true)
    }

    func testHoldingAKeySearchesForTheNextStation() async {
        let spotify = RadioSpotify(), m = model(spotify, "halo")
        openRadio(m)
        await wait("stations") { m.stations.count == 4 }
        m.hold(.next)
        XCTAssertEqual(m.showing().radio?.isSeeking, true)
        let first = m.stations[1]
        await wait("found") { m.dial == first.frequency && !m.isSeeking }
        await wait("playing") { await spotify.state?.contextURI == first.uri }
        // Any key stops it.
        m.hold(.next)
        m.press(.play)
        XCTAssertFalse(m.isSeeking)
    }

    func testARefusedDJIsStartedInSpotify() async {
        let spotify = RadioSpotify(.refused), m = model(spotify, "campfire")
        await m.refresh()
        openRadio(m)
        await wait("Spotify") { self.opened == [Station.djURI] }
        XCTAssertNotNil(m.notice)
        // The DJ was started there, so coming back leaves it alone.
        await spotify.start(Station.djURI, "Picked")
        await m.becameActive()
        await wait("the DJ") { m.showing().radio?.title == "Picked" }
        let log = await spotify.log
        XCTAssertEqual(log, [live])
        XCTAssertNil(m.notice)
    }

    func testAnIgnoredDJSaysSoAndOpensSpotifyTheNextTime() async {
        let spotify = RadioSpotify(.ignored), m = model(spotify, "campfire")
        await m.refresh()
        openRadio(m)
        // Spotify gets some seconds to change its mind.
        for _ in 0..<500 where m.notice == nil { try? await Task.sleep(for: .milliseconds(10)) }
        await wait("notice") { m.notice == "Spotify didn't start DJ. Press Play to open it there." }
        XCTAssertEqual(opened.count, 0)
        XCTAssertEqual(m.showing().radio?.isMuted, true)
        m.press(.play)
        await wait("Spotify") { self.opened == [Station.djURI] }
    }

    func testTheDJTalking() async {
        let spotify = RadioSpotify(.talks), m = model(spotify, "campfire")
        openRadio(m)
        await wait("talk") { m.showing().radio?.title == Track.djTalking.title }
        XCTAssertEqual(m.showing().radio?.isMuted, false)
        XCTAssertNil(m.notice)
    }

    func testTheDJStartedElsewhereIsOnTheRadioToo() async {
        let spotify = RadioSpotify(), m = model(spotify, "campfire")
        await spotify.start(Station.djURI, "Picked")
        await m.refresh()
        openRadio(m)
        XCTAssertEqual(m.showing().radio?.title, "Picked")
        try? await Task.sleep(for: .milliseconds(100))
        let log = await spotify.log
        XCTAssertEqual(log, [])
        // And when something else is chosen in Spotify, the radio is off.
        await spotify.start("spotify:album:x", "Other")
        await m.refresh()
        XCTAssertEqual(m.showing().radio?.isMuted, true)
    }

    func testPlayMutesAndTheListOfStationsWorks() async {
        let spotify = RadioSpotify(), m = model(spotify, "halo")
        openRadio(m)
        await wait("stations") { m.stations.count == 4 }
        await wait("the DJ") { m.showing().radio?.title == "Picked" }
        m.press(.play)
        await wait("silence") { await spotify.log.last == "pause" }
        XCTAssertEqual(m.showing().radio?.isMuted, true)
        m.press(.options)
        XCTAssertEqual(m.screen.kind, .stations)
        XCTAssertEqual(m.screen.rows.count, 5)
        XCTAssertEqual(m.screen.rows.last?.title, "Skip Song")
        m.select(row: 2)
        XCTAssertEqual(m.screen.kind, .radio)
        XCTAssertEqual(m.dial, m.stations[2].frequency)
        let chosen = m.stations[2]
        await wait("the station") { await spotify.state?.contextURI == chosen.uri }
        // Held Select has nothing to add to a queue here.
        m.hold(.select)
        let log = await spotify.log
        XCTAssertFalse(log.contains("queue"))
    }

    func testDraggingTheDialSnapsToAStationCloseBy() async {
        let spotify = RadioSpotify(), m = model(spotify, "ripple")
        openRadio(m)
        await wait("stations") { m.stations.count == 4 }
        let station = m.stations[1], start = m.dial
        m.turnDial(from: start, by: Double(station.frequency - start + 2) / 10)
        XCTAssertEqual(m.dial, station.frequency + 2)
        await wait("the station") { await spotify.state?.contextURI == station.uri }
        XCTAssertEqual(m.dial, station.frequency)
        // It doesn't go round when dragged.
        m.turnDial(from: m.dial, by: 90)
        XCTAssertEqual(m.dial, 1079)
    }

    func testChoosingASongTurnsTheRadioOffAndShuffleGoesBack() async {
        let spotify = RadioSpotify(), m = model(spotify, "campfire")
        await m.refresh()
        openRadio(m)
        await wait("stations") { m.stations.count == 4 }
        await wait("the DJ") { m.showing().radio?.title == "Picked" }
        m.press(.right)
        await wait("shuffle") { await spotify.state?.shuffle == true }
        await wait("settled") { m.showing().radio?.title.hasPrefix("On ") == true }
        XCTAssertFalse(m.shuffle)
        m.wear("pearl")
        XCTAssertNotEqual(m.screen.kind, .radio)
        m.wear("halo")
        m.showNowPlaying()
        XCTAssertEqual(m.screen.kind, .radio, "the station is still on")
    }

    func testKeysThatTheTunerTookStillWorkWhenHeld() async {
        for skin in Skin.all {
            guard let tuner = skin.firmware.tuner, skin.blueprint.hasMenus else { continue }
            for (key, use) in tuner.keys where use == .tuning || use == .nextPreset {
                let m = model(DemoService(), skin.id)
                openRadio(m)
                if tuner.listsFirst { m.select(row: 0) }
                let usual = skin.firmware.playingKeys[key] ?? key
                if usual == .menu || usual == .home {
                    m.hold(key)
                    XCTAssertEqual(m.stack.count, 1, "\(skin.id) \(key)")
                } else if usual == .play {
                    await wait("sound") { m.playback?.deviceName == "Demo" }
                    m.hold(key)
                    XCTAssertEqual(m.playback?.isPlaying, false, "\(skin.id) \(key)")
                }
            }
        }
    }

    /// Everything on the real one that can be pressed, and on its screen.
    private func keys(_ m: PlayerModel) -> [Device.Key] {
        m.skin.blueprint.device(m.skin).parts.flatMap { part -> [Device.Key] in
            switch part.action {
            case .key(let key): [key]
            case .ring(let keys): keys.compactMap { $0 }
            case .band(let keys): keys.compactMap { $0 }
            case .pad(let keys, let middle): (keys + [middle]).compactMap { $0 }
            case .slide(let slider): [slider.tap].compactMap { $0 }
            }
        } + m.skin.firmware.picture(m.showing()).targets.compactMap { if case .key(let key) = $0.action { key } else { nil } }
    }

    /// With only its own keys, each has to get to every station, to silence, to the volume and out again.
    func testEveryTunerCanBeWorkedWithItsOwnKeys() async {
        for skin in Skin.all where skin.firmware.tuner != nil {
            var found: Set<String> = []
            let probe = model(DemoService(), skin.id)
            openRadio(probe)
            if skin.firmware.tuner?.listsFirst == true { probe.select(row: 0) }
            let onlyNumber = Set(keys(probe))
            // The square nano's controls come up when its screen is tapped.
            probe.press(.info)
            for key in onlyNumber.union(probe.screen.kind == .radio ? keys(probe) : []) {
                for isHeld in [false, true] {
                    let m = model(DemoService(), skin.id)
                    openRadio(m)
                    if skin.firmware.tuner?.listsFirst == true { m.select(row: 0) }
                    await wait("stations") { m.stations.count == 4 }
                    let before = m.dial
                    if isHeld { if m.holdLabel(key) != nil { m.hold(key) } else { continue } } else { m.press(key) }
                    if m.screen.kind == .stations { found.insert("list") }
                    if m.screen.kind != .radio, m.screen.kind != .stations { found.insert("leave") }
                    if m.dial != before { found.insert([.next, .down, .up, .right, .nextPreset].contains(key) && m.dial == (m.showing().radio?.byPresets == true ? m.stations[1].frequency : before + 2) ? "up" : "down") }
                    if m.isSeeking { found.insert("search") }
                    if m.playback?.isPlaying == false { found.insert("mute") }
                    if m.showing().volume != nil { found.insert("volume") }
                }
            }
            if skin.blueprint.device(skin).parts.contains(where: { switch $0.action { case .ring, .pad: true; default: false } }) { found.insert("volume") }
            // Without a list, the keys have to go to every station.
            if skin.firmware.tuner?.byPresets == true || skin.firmware.tuner?.keys.values.contains(.tuning) == true { found.insert("list") }
            if skin.blueprint.input == .touch { found.insert("volume") }
            for need in ["list", "leave", "up", "down", "search", "mute", "volume"] { XCTAssertTrue(found.contains(need), "\(skin.id) can't \(need): \(found.sorted())") }
        }
    }

    func testEveryRadioCanBeLeft() async {
        for skin in Skin.all where skin.firmware.tuner != nil {
            let m = model(DemoService(), skin.id)
            openRadio(m)
            if skin.firmware.tuner?.listsFirst == true { m.select(row: 0) }
            XCTAssertEqual(m.screen.kind, .radio, skin.id)
            XCTAssertNotNil(m.showing().radio, skin.id)
            XCTAssertFalse(skin.firmware.picture(m.showing()).drawing.steps.isEmpty, skin.id)
            m.goHome()
            XCTAssertEqual(m.showing().page, .home, skin.id)
        }
    }
}

@MainActor
final class PlayerModelTests: XCTestCase {
    var opened = 0
    var openedAt: String?
    var savedSize: PlayerModel.Size?
    var spoken: [String] = []
    var savedStayAwake: Bool?
    var savedSurface: String?
    var felt: [PlayerModel.Feel] = []
    var phoneVolume = 0.5
    var savedSkin: String?
    var savedKeyClicks: PlayerModel.KeyClicks?
    var savedBacklight: PlayerModel.Backlight?
    var savedVolumeLimit: PlayerModel.VolumeLimit?

    func model(_ service: MusicService?, _ skin: String? = nil, keyClicks: PlayerModel.KeyClicks = .off,
               backlight: PlayerModel.Backlight = .off, volumeLimit: PlayerModel.VolumeLimit = .off) -> PlayerModel {
        PlayerModel(service: service, skinID: skin, keyClicks: keyClicks, backlight: backlight, volumeLimit: volumeLimit, host: .init(
            signIn: { DemoService() }, signOut: {}, openSpotify: { self.opened += 1; self.openedAt = $0 }, saveSkin: { self.savedSkin = $0 }, saveSize: { self.savedSize = $0 },
            saveHaptics: { _ in }, saveKeyClicks: { self.savedKeyClicks = $0 }, saveStayAwake: { self.savedStayAwake = $0 },
            saveBacklight: { self.savedBacklight = $0 }, saveVolumeLimit: { self.savedVolumeLimit = $0 }, saveSurface: { self.savedSurface = $0 }, feel: { self.felt.append($0) },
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
        func value() -> String { m.screen.rows[m.screen.selection].value }
        /// Presses Select until it comes round again, noting what the menu shows.
        func values(_ title: String) -> [String] {
            pick(m, title)
            var all = [value()]
            while all.count < 6, all.count < 2 || value() != all[0] || all.count == 1 {
                m.select()
                if value() == all[0] { break }
                all.append(value())
            }
            return all
        }
        pick(m, "Settings")
        XCTAssertEqual(values("Repeat"), ["All", "One", "Off"])
        XCTAssertEqual(m.repeatMode, .all)
        XCTAssertNil(m.notice) // The menu shows it already.
        XCTAssertEqual(values("Clicker"), ["Soft", "Loud", "Off"])
        XCTAssertEqual(savedKeyClicks, .soft)
        XCTAssertEqual(values("Backlight"), ["15 sec", "30 sec", "Always On"])
        XCTAssertEqual(savedBacklight, .fifteen)
        m.setKeyClicks(.loud) // From the drawer.
        XCTAssertEqual(m.screen.rows.first { $0.title == "Clicker" }?.value, "Loud")
        let colour = model(SleepySpotify(), "marathon", volumeLimit: .eighty)
        pick(colour, "Settings", "Volume Limit")
        XCTAssertEqual(savedVolumeLimit, .off)
        XCTAssertEqual(colour.screen.rows[colour.screen.selection].value, "Off")
    }

    func testAutoLockOnTouchscreens() {
        let m = model(SleepySpotify(), "slate")
        m.select(row: m.screen.rows.firstIndex { $0.title == "Settings" }!)
        let row = m.screen.rows.firstIndex { $0.title == "Auto-Lock" }!
        m.select(row: row)
        XCTAssertEqual(savedStayAwake, true)
        XCTAssertEqual(m.screen.rows[row].value, "Never")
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

    // MARK: Hold, repeat, timers and limits

    func testHoldLocksEveryPlayer() async {
        for skin in Skin.all {
            let m = model(DemoService(), skin.id)
            m.shuffleSongs()
            await wait("\(skin.id) plays") { m.playback?.deviceName == "Demo" }
            if skin.blueprint.hasMenus {
                m.goHome()
                m.scroll(1)
            }
            m.setHold(true)
            let screen = m.screen, track = m.playback?.track, volume = phoneVolume, shuffle = m.shuffle, mode = m.repeatMode
            for (name, move) in moves(m) where name != "hold" {
                move()
                XCTAssertEqual(m.screen, screen, "\(skin.id) \(name)")
                XCTAssertEqual(m.playback?.track, track, "\(skin.id) \(name)")
                XCTAssertEqual(m.playback?.isPlaying, true, "\(skin.id) \(name)")
                XCTAssertEqual(phoneVolume, volume, "\(skin.id) \(name)")
                XCTAssertFalse(m.isAsleep || m.showsDrawer || m.shuffle != shuffle || m.repeatMode != mode, "\(skin.id) \(name)")
            }
            XCTAssertEqual(m.notice, "Hold is on", skin.id)
            m.setHold(false)
            XCTAssertNil(m.notice, skin.id)
        }
    }

    func testHoldLetsTheMusicGoOn() async {
        let m = model(DemoService())
        pick(m, "Music", "Songs")
        await wait("songs") { m.screen.rows.count == 40 }
        m.select()
        await wait("playing") { m.playback?.deviceName == "Demo" && m.playback?.isPlaying == true }
        m.setHold(true)
        XCTAssertTrue(m.showing().isHeld)
        m.press(.play); m.press(.next); m.press(.menu); m.scroll(4); m.hold(.menu); m.shake(); m.drag(.scrub, to: 0.9)
        XCTAssertFalse(m.isScrubbing)
        XCTAssertEqual(m.screen.kind, .nowPlaying)
        await m.refresh()
        XCTAssertEqual(m.playback?.isPlaying, true)
        XCTAssertLessThan(m.playback!.progress, 5)
        m.press(.hold) // Some lock with a key.
        XCTAssertFalse(m.isHeld)
        m.press(.play)
        XCTAssertEqual(m.playback?.isPlaying, false)
        m.setHold(true)
        m.wear("ember") // Its switch may be somewhere else, or nowhere.
        XCTAssertFalse(m.isHeld)
    }

    func testHoldSwitchesCanBeSlid() {
        var count = 0
        for skin in Skin.all {
            let device = skin.blueprint.device(skin)
            for part in device.parts {
                guard case .slide(let slider) = part.action else { continue }
                count += 1
                // It sits on the edge of the case, where what stands out past the outline is drawn.
                XCTAssertTrue(device.outline.bounds.insetBy(dx: -2, dy: -2).contains(slider.frame), skin.id)
                let start = slider.orbit == nil ? slider.frame.centre : CGPoint(x: slider.frame.midX, y: slider.frame.midY)
                var far = slider.travel
                if let orbit = slider.orbit {
                    let turn = orbit.turn * .pi / 180, dx = start.x - orbit.centre.x, dy = start.y - orbit.centre.y
                    far = CGSize(width: dx * cos(turn) - dy * sin(turn) - dx, height: dx * sin(turn) + dy * cos(turn) - dy)
                }
                XCTAssertEqual(slider.progress(from: start, by: .zero), 0, accuracy: 0.001, skin.id)
                XCTAssertEqual(slider.progress(from: start, by: far), 1, accuracy: 0.001, skin.id)
                XCTAssertGreaterThan(hypot(far.width, far.height), 1, skin.id)
                XCTAssertNotEqual(slider.drawing(0), slider.drawing(1), skin.id)
                XCTAssertTrue(part.form.bounds.insetBy(dx: -part.reach, dy: -part.reach).contains(start), skin.id)
            }
            // In full screen the edges are out of sight.
            guard skin.canFill else { continue }
            for part in skin.blueprint.device(skin, extra: 1).parts { if case .slide(let slider) = part.action { XCTAssertNotNil(slider.orbit, skin.id) } }
        }
        XCTAssertGreaterThan(count, 20)
    }

    func testRepeatKeys() async {
        let m = model(LaggySpotify(), "dice")
        await m.refresh()
        m.showNowPlaying()
        m.press(.repeats)
        XCTAssertEqual(m.showing().repeatMode, .all)
        XCTAssertEqual(m.notice, "Repeat all")
        await m.refresh() // Spotify may still report the old one.
        XCTAssertEqual(m.repeatMode, .all)
        m.press(.repeats)
        m.press(.repeats)
        XCTAssertEqual(m.repeatMode, .off)
        for id in ["dice", "fizz", "jellybean", "origin"] {
            let parts = Skin.find(id)!.blueprint.device(Skin.find(id)!).parts
            XCTAssertTrue(parts.contains { $0.action == .key(.repeats) }, id)
        }
    }

    func testShuffleSongsWithNoLikedSongs() async {
        let m = model(EmptySpotify())
        pick(m, "Shuffle Songs")
        await wait("a notice") { m.notice == "There are no liked songs yet." }
        XCTAssertEqual(m.showing().page, .home)
        XCTAssertNil(m.playback)
    }

    func testCoverFlow() async {
        let m = model(DemoService(), "marathon")
        pick(m, "Music", "Cover Flow")
        await wait("covers") { m.screen.kind == .covers && m.screen.rows.count == 4 }
        XCTAssertTrue(m.showing().isCovers)
        m.scroll(99)
        XCTAssertEqual(m.screen.selection, 3)
        m.scroll(-99)
        m.press(.next); m.press(.next) // Leafs through the sleeves, not the songs.
        XCTAssertEqual(m.screen.selection, 2)
        XCTAssertNil(m.playback?.track)
        XCTAssertNil(m.holdLabel(.next))
        let album = m.screen.rows[2]
        m.select()
        XCTAssertEqual(m.screen.title, album.title)
        await wait("tracks") { m.screen.rows.count == 12 }
        m.press(.menu)
        XCTAssertEqual(m.screen.kind, .covers)
        XCTAssertEqual(m.screen.selection, 2)
        m.press(.menu)
        XCTAssertEqual(m.screen.title, "Music")
        // Older ones never had it.
        let old = model(DemoService(), "pearl")
        pick(old, "Music")
        XCTAssertFalse(old.screen.rows.contains { $0.title == "Cover Flow" })
    }

    func testCoversLoadArtworkAndPages() async {
        let m = model(CoversSpotify(), "marathon")
        pick(m, "Music", "Cover Flow")
        await wait("first cover") { m.screen.rows.count == 1 }
        XCTAssertEqual(m.showing().rows[0].art?.absoluteString, "https://example.com/first.jpg")
        m.rowAppeared(0)
        await wait("second cover") { m.screen.rows.count == 2 }
        XCTAssertNil(m.showing().rows[1].art)
        m.scroll(1)
        await wait("third cover") { m.screen.rows.count == 3 }
        XCTAssertEqual(m.showing().rows[2].art?.absoluteString, "https://example.com/third.jpg")
        XCTAssertNil(m.screen.nextOffset)
    }

    func testClock() {
        let m = model(SleepySpotify(), "pearl")
        pick(m, "Extras", "Clock", "Date & Time")
        XCTAssertEqual(m.screen.kind, .clock)
        XCTAssertTrue(m.showing().isClock)
        XCTAssertEqual(m.showing().message?.split(separator: "\n").count, 3)
        m.scroll(1); m.select()
        XCTAssertEqual(m.screen.kind, .clock)
        m.press(.menu); m.press(.menu); m.press(.menu)
        XCTAssertEqual(m.showing().page, .home)
        let split = model(SleepySpotify(), "marathon")
        pick(split, "Extras", "Clocks")
        XCTAssertTrue(split.showing().isClock)
    }

    func testDemoKeepsChosenSongOrder() async {
        let demo = DemoService()
        let liked = await demo.likedTracks(offset: 0).items
        let order = [liked[7], liked[2], liked[5]]
        await demo.play(.tracks(order.map(\.uri)))
        let state = await demo.playbackState()
        XCTAssertEqual(state?.track?.uri, liked[7].uri)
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

    func testBacklightGoesOutAndComesBack() {
        let m = model(SleepySpotify())
        let start = Date()
        m.noteActivity(at: start)
        m.updateBacklight(now: start.addingTimeInterval(100))
        XCTAssertFalse(m.isDimmed)
        m.setBacklight(.fifteen)
        m.noteActivity(at: start)
        m.updateBacklight(now: start.addingTimeInterval(14.9))
        XCTAssertFalse(m.isDimmed)
        m.updateBacklight(now: start.addingTimeInterval(15))
        XCTAssertTrue(m.isDimmed)
        m.scroll(1)
        XCTAssertFalse(m.isDimmed)
        m.updateBacklight(now: Date().addingTimeInterval(20))
        XCTAssertTrue(m.isDimmed)
        m.setHold(true)
        XCTAssertFalse(m.isDimmed)
    }

    func testVolumeLimitCapsPhoneAndSideButtons() async {
        phoneVolume = 0.9
        let m = model(SleepySpotify(), volumeLimit: .sixty)
        await m.becameActive()
        XCTAssertEqual(phoneVolume, 0.6, accuracy: 0.001)
        phoneVolume = 0.9
        m.phoneVolumeChanged(to: 0.9)
        XCTAssertEqual(phoneVolume, 0.6, accuracy: 0.001)
        phoneVolume = 0.5
        m.showNowPlaying()
        for _ in 0..<7 { m.scroll(1) }
        XCTAssertEqual(phoneVolume, 0.6, accuracy: 0.001)
        XCTAssertEqual(m.shownVolume ?? -1, 0.6, accuracy: 0.001)
        m.drag(.volume, to: 1)
        XCTAssertEqual(phoneVolume, 0.6, accuracy: 0.001)
        m.setVolumeLimit(.off)
        m.drag(.volume, to: 1)
        XCTAssertEqual(phoneVolume, 1, accuracy: 0.001)
        m.setVolumeLimit(.eighty)
        XCTAssertEqual(phoneVolume, 0.8, accuracy: 0.001)
    }

    func testVolumeLimitCapsRemoteDevice() async {
        let service = RemoteSpotify()
        let m = model(service, volumeLimit: .sixty)
        await m.refresh()
        m.showNowPlaying()
        for _ in 0..<8 { m.scroll(1) }
        XCTAssertEqual(m.playback?.volume, .remote(0.6))
        XCTAssertEqual(m.shownVolume ?? -1, 0.6, accuracy: 0.001)
        await wait("remote volume capped") { await service.volumes.last == 0.6 }
    }

    func testSleepTimerPausesTheMusicEvenUnderHold() async {
        let demo = DemoService(), m = model(demo, "pearl")
        m.shuffleSongs()
        await wait("playing") { m.playback?.deviceName == "Demo" && m.playback?.isPlaying == true }
        m.goHome()
        pick(m, "Extras", "Clock", "Sleep Timer")
        XCTAssertEqual(m.sleepTimer, .fifteen)
        XCTAssertEqual(m.sleepTimerMinutes(), 15)
        XCTAssertEqual(m.screen.rows[m.screen.selection].value, "15 min")
        m.updateSleepTimer(now: Date().addingTimeInterval(60))
        XCTAssertEqual(m.sleepTimer, .fifteen)
        m.setHold(true)
        m.updateSleepTimer(now: Date().addingTimeInterval(15 * 60 + 1))
        XCTAssertTrue(m.isHeld)
        XCTAssertEqual(m.sleepTimer, .off)
        XCTAssertNil(m.sleepTimerMinutes())
        XCTAssertEqual(m.playback?.isPlaying, false)
        XCTAssertEqual(m.notice, "Sleep timer ended")
        await wait("demo paused") { await demo.playbackState()?.isPlaying == false }
        // Coming back hours later mustn't stop what plays then.
        m.setHold(false)
        m.playPause()
        m.setSleepTimer(.thirty)
        m.updateSleepTimer(now: Date().addingTimeInterval(9 * 3600))
        XCTAssertEqual(m.sleepTimer, .off)
        XCTAssertEqual(m.playback?.isPlaying, true)
        m.setSleepTimer(.ninety)
        m.signOut()
        XCTAssertEqual(m.sleepTimer, .off)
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
        if m.skin.firmware.pageSize != nil, m.stack.count == 1 { for way in [-1, 1] { all.append(("swipe \(way)", { m.turnPage(way) })) } }
        func slide() { for steps in [-3, -1, 1, 4] { all.append(("slide \(steps)", { m.scroll(steps) })) } }
        // The half behind can only be reached while the camera is open.
        let behind = m.isCameraOpen ? m.skin.blueprint.back(m.skin)?.parts ?? [] : []
        for part in m.skin.blueprint.device(m.skin).parts + behind {
            switch part.action {
            case .key(let key): press(key)
            case .ring(let keys): slide(); keys.forEach(press)
            case .pad(let keys, let middle): slide(); keys.forEach(press); press(middle)
            case .band(let keys): keys.forEach(press)
            case .slide(let slider): press(slider.tap)
            }
        }
        for target in m.skin.firmware.picture(m.showing()).targets {
            switch target.action {
            case .key(let key): press(key)
            case .row(let row): all.append(("row \(row)", { m.select(row: row) }))
            case .tab(let tab): all.append(("tab \(tab)", { m.openTab(tab) }))
            case .nowPlaying: all.append(("now playing", { m.tapNowPlaying() }))
            case .scrub, .volume, .zoom: all.append(("bar", { m.drag(target.action, to: 0.4) }))
            case .lens(let act): all.append(("camera \(act)", { act == .aim ? m.aim(at: CGPoint(x: 0.3, y: 0.6)) : m.use(act) }))
            case .dial: for far in [-3.0, 0.4, 5] { all.append(("dial \(far)", { m.turnDial(from: m.dial, by: far) })) }
            }
        }
        if m.skin.input == .touch, m.skin.firmware.picture(m.showing()).scroller != nil {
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
            var hasListed = false, hasPlayed = false, hasLeft = false, hasTuned = skin.firmware.tuner == nil, hasLooked = skin.firmware.lens == nil, presses = 0
            while presses < 3000, !(hasListed && hasPlayed && hasLeft && hasTuned && hasLooked && presses > 250) {
                presses += 1
                let all = moves(m)
                guard !all.isEmpty else { return XCTFail("\(skin.id) has nothing to press") }
                // A few times over, as a thumb does, or it would hardly ever get down a list.
                let chosen = pick(all.count)
                for _ in 0..<(["up", "down"].contains(all[chosen].name) ? 1 + pick(5) : 1) { all[chosen].move() }
                m.showsDrawer = false
                for _ in 0..<100 where m.screen.isLoading { try? await Task.sleep(for: .milliseconds(2)) }
                let show = m.showing()
                XCTAssertTrue(show.page == .playing || show.radio != nil || show.camera != nil || !show.rows.isEmpty || show.message != nil, skin.id)
                _ = skin.firmware.picture(show)
                if show.page == .list, show.rows.count > 2 { hasListed = true }
                if show.page == .playing, show.isPlaying { hasPlayed = true }
                if hasPlayed, show.page == .home { hasLeft = true }
                if show.page == .radio { hasTuned = true }
                if show.page == .camera { hasLooked = true }
            }
            XCTAssertTrue(hasListed, "\(skin.id) never showed a list")
            XCTAssertTrue(hasPlayed, "\(skin.id) never played")
            XCTAssertTrue(hasLeft, "\(skin.id) never came home")
            XCTAssertTrue(hasTuned, "\(skin.id) never found its radio")
            XCTAssertTrue(hasLooked, "\(skin.id) never opened its camera")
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
                    show.isCovers = page == .list && count == 60
                    show.isClock = page == .menu && count == 0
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
                        full.repeatMode = selection % 2 == 0 ? .all : .one
                        full.isHeld = true
                        full.flow = Double(selection) + 0.4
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
            if let tuner = firmware.tuner {
                for frequency in [875, 881, 1001, 1079] { for isOn in [true, false] { for volume in [nil, 0, 1.0] {
                    var show = Showing()
                    show.page = .radio
                    show.title = tuner.title
                    show.track = isOn ? song : nil
                    show.radio = .init(frequency: frequency, station: isOn ? song.title : nil, preset: isOn ? 30 : nil, presets: Array(stride(from: 875, through: 1079, by: 12)), byPresets: isOn,
                                       isMuted: !isOn, isSeeking: !isOn, title: isOn ? song.title : "", artist: isOn ? song.artist : "")
                    (show.volume, show.age, show.info) = (volume, volume == nil ? 0 : 9, volume == nil ? 0 : 1)
                    if volume == 1 { show.notice = song.title }
                    shows.append(show)
                } } }
            }
            for show in shows {
                let picture = firmware.picture(show)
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
        m.press(.fourth)
        XCTAssertEqual(m.screen.title, "Songs")
        await wait("songs") { !m.screen.rows.isEmpty }
        m.press(.third)
        XCTAssertTrue(m.isCameraOpen)
        m.press(.third)
        XCTAssertEqual(m.camera.view, .sheet)
        m.press(.second)
        XCTAssertEqual(m.screen.title, "Artists")
        m.press(.home)
        XCTAssertEqual(m.showing().page, .home)
    }

    func testDemoSongsHaveNamesOfTheirOwn() async {
        let songs = await DemoService().likedTracks(offset: 0).items
        XCTAssertEqual(Set(songs.map(\.title)).count, songs.count)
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
    /// The small touch nano's wallpaper came in the colour of its case.
    func testWallpaperMatchesTheCase() throws {
        let skins = try XCTUnwrap(Skin.find("ripple")).colours
        XCTAssertGreaterThan(skins.count, 5)
        let pictures = skins.map { skin -> Drawing in
            var show = Showing()
            show.page = .home
            show.casing = skin.edge ?? skin.body
            return Firmware.nanoTall.picture(show).drawing
        }
        for (a, b) in zip(pictures, pictures.dropFirst()) { XCTAssertNotEqual(a.steps, b.steps) }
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

    func testTheM250IsABlackM200() {
        let chip = Skin.find("chip")!, nugget = Skin.find("nugget")!
        XCTAssertEqual(chip.basis, "SanDisk Sansa m250 (2005)")
        XCTAssertEqual(chip.blueprint.width, nugget.blueprint.width)
        XCTAssertNotEqual(chip.body, nugget.body)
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

/// The players that had a camera, with a pretended phone behind them.
@MainActor
final class CameraTests: XCTestCase {
    var taken = 0, dropped: [Lens.Photo] = [], aimed: [CGPoint] = [], settings = 0, works = true, isUpright = true

    func model(_ skin: String) -> PlayerModel {
        PlayerModel(service: DemoService(), skinID: skin, host: .init(
            signIn: { DemoService() }, signOut: {}, openSpotify: { _ in }, saveSkin: { _ in }, saveSize: { _ in }, saveHaptics: { _ in }, saveKeyClicks: { _ in },
            saveStayAwake: { _ in }, saveBacklight: { _ in }, saveVolumeLimit: { _ in }, saveSurface: { _ in }, feel: { _ in }, phoneVolume: { 0.5 }, setPhoneVolume: { _ in true }, speak: { _ in },
            takePhoto: {
                self.taken += 1
                return self.works ? Lens.Photo(URL(string: "photo:\(self.taken)")!, isUpright: self.isUpright) : nil
            }, dropPhoto: { self.dropped.append($0) }, aim: { self.aimed.append($0) }, openSettings: { self.settings += 1 }))
    }

    func shoot(_ m: PlayerModel, _ press: () -> Void) async {
        press()
        XCTAssertTrue(m.camera.isBusy)
        for _ in 0..<400 where m.camera.isBusy { try? await Task.sleep(for: .milliseconds(5)) }
        XCTAssertFalse(m.camera.isBusy)
    }

    func testOnlyPlayersThatHadACameraHaveOne() {
        XCTAssertEqual(Set(Skin.all.filter { $0.blueprint.firmware.lens != nil }.map { String($0.key.prefix { $0 != "/" }) }), ["summit", "reef", "memo"])
        for skin in Skin.all where skin.blueprint.firmware.lens == nil {
            let m = model(skin.key)
            m.openCamera()
            m.press(.camera)
            XCTAssertFalse(m.isCameraOpen, skin.key)
        }
    }

    func testEveryScreenKeepsItsButtonsOnTheDisplay() {
        for id in ["summit", "reef", "memo"] {
            let firmware = Skin.find(id)!.blueprint.firmware, pixels = Skin.find(id)!.blueprint.device(Skin.find(id)!).glass!.pixels
            let all = CGRect(origin: .zero, size: pixels), photos = (0..<12).map { Lens.Photo(URL(string: "photo:\($0)")!, isUpright: $0 % 2 == 0) }
            for view in [Lens.View.finder, .sheet, .photo(3), .options] {
                for spot in [nil, CGPoint(x: 0.5, y: 0.5)] {
                    var now = Showing()
                    now.page = .camera
                    now.camera = .init(view: view, canFlip: firmware.lens?.front != nil, photos: photos, chosen: 3, left: 9, spot: spot)
                    let targets = firmware.picture(now).targets
                    XCTAssertFalse(targets.isEmpty)
                    for target in targets {
                        XCTAssertTrue(all.insetBy(dx: -9, dy: -9).contains(target.area), "\(id) \(view) \(target.label)")
                        XCTAssertFalse(target.label.isEmpty)
                    }
                }
            }
        }
    }

    func testTouchTakesPhotosAndLooksAtThem() async {
        let m = model("summit")
        XCTAssertNil(m.lens)
        let row = m.screen.rows.firstIndex { $0.title == "Camera" }
        XCTAssertNotNil(row)
        m.select(row: row!)
        XCTAssertTrue(m.isCameraOpen)
        XCTAssertEqual(m.lens?.size, .init(720, 960))
        XCTAssertNil(m.lens?.flash)
        await shoot(m) { m.use(.shutter) }
        isUpright = false
        await shoot(m) { m.use(.shutter) }
        XCTAssertEqual(m.showing().camera?.photos.map(\.isUpright), [true, false])
        m.use(.photo(1))
        m.use(.next)
        XCTAssertEqual(m.camera.view, .photo(1))
        m.use(.previous)
        XCTAssertEqual(m.camera.view, .photo(0))
        m.use(.trash)
        XCTAssertEqual(dropped.map(\.url.absoluteString), ["photo:1"])
        XCTAssertEqual(m.camera.view, .photo(0))
        m.use(.trash)
        XCTAssertEqual(m.camera.view, .finder)
        XCTAssertTrue(m.camera.photos.isEmpty)
        m.press(.home)
        XCTAssertFalse(m.isCameraOpen)
        XCTAssertNil(m.lens)
        // It starts empty the next time.
        m.openCamera()
        XCTAssertEqual(m.camera.view, .finder)
    }

    func testFrontCameraFlashAndVolumeKey() async {
        let m = model("reef")
        m.openCamera()
        XCTAssertEqual(m.lens?.flash, .auto)
        m.use(.flash)
        XCTAssertEqual(m.lens?.flash, .on)
        XCTAssertEqual(m.lens?.size, .init(1936, 2592))
        m.use(.flip)
        XCTAssertEqual(m.lens?.isFront, true)
        XCTAssertNil(m.lens?.flash)
        XCTAssertEqual(m.lens?.size, .init(960, 1280))
        await shoot(m) { m.press(.louder) }
        XCTAssertEqual(taken, 1)
        m.use(.options)
        m.use(.grid)
        m.use(.options)
        XCTAssertEqual(m.showing().camera?.grid, true)
        XCTAssertEqual(m.camera.view, .finder)
    }

    func testPalmSlidesOpen() async {
        let m = model("memo")
        m.press(.camera)
        XCTAssertTrue(m.isCameraOpen)
        XCTAssertEqual(m.showing().camera?.left, 318)
        XCTAssertEqual(m.lens?.finder, CGSize(width: 320, height: 240))
        for _ in 0..<4 { await shoot(m) { m.press(.shutter) } }
        XCTAssertEqual(m.showing().camera?.left, 314)
        m.use(.sheet)
        XCTAssertEqual(m.camera.chosen, 3)
        m.press(.up)
        XCTAssertEqual(m.camera.chosen, 0)
        m.press(.right)
        m.press(.select)
        XCTAssertEqual(m.camera.view, .photo(1))
        m.use(.trash)
        XCTAssertEqual(dropped.count, 1)
        XCTAssertEqual(m.camera.view, .sheet)
        // From there the shutter first goes back to the picture.
        m.press(.shutter)
        XCTAssertEqual(m.camera.view, .finder)
        XCTAssertEqual(taken, 4)
        m.use(.options)
        m.use(.size)
        XCTAssertEqual(m.lens?.size, .init(320, 240))
        m.use(.stamp)
        XCTAssertEqual(m.lens?.stamp, true)
        m.use(.review)
        m.use(.done)
        await shoot(m) { m.press(.select) }
        XCTAssertEqual(m.camera.view, .photo(3))
        m.press(.camera)
        XCTAssertFalse(m.isCameraOpen)
        // What was chosen stays chosen.
        m.press(.camera)
        XCTAssertEqual(m.lens?.size, .init(320, 240))
    }

    func testCameraIsOffWheneverItCannotBeSeen() {
        let m = model("summit")
        m.openCamera()
        XCTAssertNotNil(m.lens)
        m.showsDrawer = true
        XCTAssertNil(m.lens)
        m.showsDrawer = false
        XCTAssertNotNil(m.lens)
        m.press(.power)
        XCTAssertNil(m.lens)
        m.press(.power)
        XCTAssertNotNil(m.lens)
        m.wear("slate")
        XCTAssertNil(m.lens)
        XCTAssertFalse(m.isCameraOpen)
    }

    func testTroubleLeadsToSettings() async {
        let m = model("summit")
        m.openCamera()
        m.cameraTrouble("No")
        m.use(.shutter)
        m.aim(at: CGPoint(x: 0.5, y: 0.5))
        XCTAssertEqual(settings, 2)
        XCTAssertEqual(taken, 0)
        m.cameraTrouble(nil)
        works = false
        await shoot(m) { m.use(.shutter) }
        XCTAssertNotNil(m.notice)
        XCTAssertTrue(m.camera.photos.isEmpty)
    }

    func testAimingAndZooming() async {
        let m = model("summit")
        m.openCamera()
        m.aim(at: CGPoint(x: 0.25, y: 0.75))
        XCTAssertEqual(aimed, [CGPoint(x: 0.25, y: 0.75)])
        XCTAssertNotNil(m.showing().camera?.spot)
        m.drag(.zoom, to: 0.5)
        XCTAssertEqual(m.lens?.zoom, 0.5)
        XCTAssertNil(m.showing(at: Date().addingTimeInterval(6)).camera?.spot)
        // The Palm had neither.
        let palm = model("memo")
        palm.openCamera()
        palm.aim(at: CGPoint(x: 0.5, y: 0.5))
        XCTAssertEqual(aimed.count, 1)
    }

    func testPictureIsCutToTheShapeThePlayerHad() {
        func near(_ a: CGRect, _ b: CGRect, line: UInt = #line) {
            for (x, y) in [(a.minX, b.minX), (a.minY, b.minY), (a.width, b.width), (a.height, b.height)] { XCTAssertEqual(x, y, accuracy: 0.001, line: line) }
        }
        let eye = Skin.find("memo")!.blueprint.firmware.lens!.rear, frame = CGSize(width: 3024, height: 4032)
        // A picture lying down, out of a phone standing up.
        near(Lens.Setting(eye: eye, size: .init(640, 480)).area(in: frame, onDisplay: false), CGRect(0, 0.21875, 1, 0.5625))
        var tall = Lens.Setting(eye: eye, size: .init(720, 960), finder: CGSize(width: 640, height: 944))
        near(tall.area(in: frame, onDisplay: false), CGRect(0, 0, 1, 1))
        // Held sideways.
        near(tall.area(in: CGSize(width: 4032, height: 3024), onDisplay: false), CGRect(0, 0, 1, 1))
        // The display is narrower than the picture.
        XCTAssertEqual(tall.area(in: frame, onDisplay: true).width, 640 / 944.0 * 4 / 3, accuracy: 0.001)
        tall.zoom = 0.25
        near(tall.area(in: frame, onDisplay: false), CGRect(0.25, 0.25, 0.5, 0.5))
    }

    func testBladesCloseAndOpen() {
        XCTAssertEqual(Lens.closed(at: -1), 0)
        XCTAssertEqual(Lens.closed(at: Lens.blades.close + 0.01), 1)
        XCTAssertEqual(Lens.closed(at: 5), 0)
    }

    /// Both halves of the player that slides have keys that can be reached.
    func testSlidingPlayerHasItsShutterBehind() {
        let skin = Skin.find("memo")!, back = skin.blueprint.back(skin)!
        XCTAssertTrue(back.parts.contains { if case .key(.shutter) = $0.action { true } else { false } })
        XCTAssertTrue(skin.blueprint.device(skin).parts.contains { if case .key(.camera) = $0.action { true } else { false } })
        XCTAssertNil(Skin.find("summit")!.blueprint.back(Skin.find("summit")!))
    }
}

final class IconTests: XCTestCase {
    func testIconsStayInTheirBox() {
        let box = CGRect(10, 20, 60, 60)
        for icon in Icon.allCases {
            let forms = icon.forms(box)
            XCTAssertFalse(forms.isEmpty, icon.rawValue)
            for form in forms { XCTAssertTrue(box.insetBy(dx: -2.5, dy: -2.5).contains(form.bounds), "\(icon.rawValue) \(form.bounds)") }
        }
    }

    /// It is often drawn see-through, where parts that overlap would show.
    func testNoteIsOneShapeThatFillsItsBox() {
        let box = CGRect(0, 0, 82, 100), note = Sign.note(box)
        XCTAssertEqual(note.count, 1)
        XCTAssertEqual(note[0].bounds.width, 82, accuracy: 3)
        XCTAssertEqual(note[0].bounds.height, 100, accuracy: 3)
    }
}

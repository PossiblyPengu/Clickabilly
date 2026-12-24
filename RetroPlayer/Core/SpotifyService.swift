import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Browses the library and remote-controls playback through the Spotify Web API.
/// Sound comes from the user's Spotify app, not from this app.
actor SpotifyService: MusicService {
    private let auth: SpotifyAuth
    private let transport: Transport
    private let sleep: @Sendable (Double) async throws -> Void
    private var blockedUntil: [String: Date] = [:]

    init(auth: SpotifyAuth, transport: @escaping Transport,
         sleep: @escaping @Sendable (Double) async throws -> Void = { try await Task.sleep(for: .seconds($0)) }) {
        self.auth = auth
        self.transport = transport
        self.sleep = sleep
    }

    // MARK: Library

    func playlists(offset: Int) async throws -> Page<Collection> {
        let page: APIPage<APICollection> = try await get("me/playlists", page: offset, limit: 50)
        return page.map { $0.collection(.playlist) }
    }

    func albums(offset: Int) async throws -> Page<Collection> {
        struct Saved: Decodable { var album: APICollection? }
        let page: APIPage<Saved> = try await get("me/albums", page: offset, limit: 50)
        return page.map { $0.album?.collection(.album) }
    }

    func likedTracks(offset: Int) async throws -> Page<Track> {
        struct Saved: Decodable { var track: APITrack? }
        let page: APIPage<Saved> = try await get("me/tracks", page: offset, limit: 50)
        return page.mapIndexed { $0.track?.track(position: $1) }
    }

    func tracks(in collection: Collection, offset: Int) async throws -> Page<Track> {
        switch collection.kind {
        case .playlist:
            struct Entry: Decodable { var item: APITrack? }
            let page: APIPage<Entry> = try await get("playlists/\(collection.id)/items", page: offset, limit: 100)
            return page.mapIndexed { $0.item?.track(position: $1) }
        case .album:
            let page: APIPage<APITrack> = try await get("albums/\(collection.id)/tracks", page: offset, limit: 50)
            return page.mapIndexed {
                // Album track lists don't repeat the album's own details.
                var track = $0.track(position: $1)
                track?.album = collection.title
                track?.artworkURL = collection.artworkURL
                return track
            }
        }
    }

    // MARK: Playback

    func playbackState() async throws -> PlaybackState? {
        struct State: Decodable {
            struct Device: Decodable {
                var name: String?
                var type: String?
                var supports_volume: Bool?
                var volume_percent: Double?

                var volume: PlaybackState.Volume {
                    // Spotify never lets an iPhone's volume be set this way, but the app can change it directly.
                    if type?.lowercased() == "smartphone" { return .phone }
                    guard supports_volume != false, let volume_percent else { return .fixed }
                    return .remote(volume_percent / 100)
                }
            }
            struct Context: Decodable { var uri: String? }
            var device: Device?
            var context: Context?
            var item: APITrack?
            var is_playing: Bool?
            var progress_ms: Double?
            var shuffle_state: Bool?
            var repeat_state: String?
        }
        let data = try await send("GET", "me/player", query: ["additional_types": "track,episode"])
        guard !data.isEmpty else { return nil } // 204: nothing is active.
        let state = try JSONDecoder().decode(State.self, from: data)
        return PlaybackState(track: state.item?.track(position: 0), isPlaying: state.is_playing ?? false,
                             shuffle: state.shuffle_state ?? false, repeatMode: RepeatMode(spotify: state.repeat_state),
                             progress: (state.progress_ms ?? 0) / 1000,
                             deviceName: state.device?.name, volume: state.device?.volume ?? .phone, contextURI: state.context?.uri)
    }

    func play(_ target: PlayTarget) async throws {
        let body: [String: Any] = switch target {
        case .context(let uri, let position): ["context_uri": uri, "offset": ["position": position]]
        case .tracks(let uris): ["uris": uris]
        case .station(let uri): ["context_uri": uri]
        }
        try await start(body: try JSONSerialization.data(withJSONObject: body))
    }

    func resume() async throws { try await start(body: nil) }
    func pause() async throws { _ = try await send("PUT", "me/player/pause") }
    func next() async throws { _ = try await send("POST", "me/player/next") }
    func previous() async throws { _ = try await send("POST", "me/player/previous") }

    func seek(to position: TimeInterval) async throws {
        _ = try await send("PUT", "me/player/seek", query: ["position_ms": String(Int(position * 1000))])
    }

    func setShuffle(_ on: Bool) async throws {
        _ = try await send("PUT", "me/player/shuffle", query: ["state": on ? "true" : "false"])
    }

    func setRepeat(_ mode: RepeatMode) async throws {
        _ = try await send("PUT", "me/player/repeat", query: ["state": mode.spotifyValue])
    }

    func addToQueue(_ track: Track) async throws {
        _ = try await send("POST", "me/player/queue", query: ["uri": track.uri])
    }

    func setVolume(_ level: Double) async throws {
        _ = try await send("PUT", "me/player/volume", query: ["volume_percent": String(Int((level * 100).rounded()))])
    }

    /// Plays on the active device, or wakes an idle one if nothing is active.
    private func start(body: Data?) async throws {
        do {
            _ = try await send("PUT", "me/player/play", body: body)
        } catch MusicError.noDevice {
            struct Devices: Decodable {
                struct Device: Decodable { var id: String?; var type: String?; var is_restricted: Bool? }
                var devices: [Device]
            }
            let data = try await send("GET", "me/player/devices")
            let usable = try JSONDecoder().decode(Devices.self, from: data).devices
                .filter { $0.id != nil && $0.is_restricted != true }
            guard let device = usable.first(where: { $0.type?.lowercased() == "smartphone" }) ?? usable.first,
                  let id = device.id else { throw MusicError.noDevice }
            _ = try await send("PUT", "me/player/play", query: ["device_id": id], body: body)
        }
    }

    // MARK: Requests

    private func get<T: Decodable>(_ path: String, page offset: Int, limit: Int) async throws -> T {
        let data = try await send("GET", path, query: ["limit": String(limit), "offset": String(offset)])
        return try JSONDecoder().decode(T.self, from: data)
    }

    private func send(_ method: String, _ path: String, query: [String: String] = [:],
                      body: Data? = nil) async throws -> Data {
        // Quotas are per group of endpoints, so running out of one shouldn't block the others.
        let group = method + path.split(separator: "/").prefix(2).joined(separator: "/")
        if let until = blockedUntil[group], until > Date() { throw MusicError.quotaExceeded }

        var parts = URLComponents(string: "https://api.spotify.com/v1/\(path)")!
        if !query.isEmpty {
            parts.queryItems = query.sorted { $0.key < $1.key }.map { .init(name: $0.key, value: $0.value) }
        }
        var request = URLRequest(url: parts.url!)
        request.httpMethod = method
        request.httpBody = body
        if body != nil { request.setValue("application/json", forHTTPHeaderField: "Content-Type") }

        var token = try await auth.accessToken()
        var refreshed = false
        var retries = 0
        while true {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            let (data, response) = try await transport(request)
            if (200..<300).contains(response.statusCode) { return data }

            struct Failure: Decodable {
                struct Detail: Decodable { var message: String?; var reason: String? }
                var error: Detail?
            }
            let detail = (try? JSONDecoder().decode(Failure.self, from: data))?.error
            let message = detail?.message ?? ""

            switch response.statusCode {
            case 401 where !refreshed:
                refreshed = true
                token = try await auth.accessToken(rejected: token)
            case 401:
                throw MusicError.signedOut
            case 403:
                throw MusicError.forbidden(message.isEmpty ? "not allowed" : message)
            case 404 where path.hasPrefix("me/player"):
                throw MusicError.noDevice
            case 429:
                let wait = response.value(forHTTPHeaderField: "Retry-After").flatMap(Double.init) ?? 1
                if detail?.reason == "QUOTA_EXCEEDED" || wait > 10 || retries == 3 {
                    blockedUntil[group] = Date().addingTimeInterval(wait)
                    throw MusicError.quotaExceeded
                }
                retries += 1
                try await sleep(wait)
            case 502...504 where method != "POST" && retries == 0: // Repeating a POST could skip two songs.
                retries += 1
                try await sleep(1)
            default:
                throw MusicError.http(response.statusCode, message)
            }
        }
    }
}

// MARK: - Response shapes

private extension RepeatMode {
    init(spotify value: String?) {
        switch value {
        case "context": self = .all
        case "track": self = .one
        default: self = .off
        }
    }

    var spotifyValue: String {
        switch self {
        case .off: "off"
        case .all: "context"
        case .one: "track"
        }
    }
}

private struct APIPage<Item: Decodable>: Decodable {
    var items: [Item?]
    var offset: Int
    var next: String?

    func map<T>(_ transform: (Item) -> T?) -> Page<T> { mapIndexed { item, _ in transform(item) } }

    func mapIndexed<T>(_ transform: (Item, Int) -> T?) -> Page<T> {
        let mapped = items.enumerated().compactMap { index, item in
            item.flatMap { transform($0, offset + index) }
        }
        return Page(items: mapped, nextOffset: next == nil || items.isEmpty ? nil : offset + items.count)
    }
}

private struct APIImage: Decodable { var url: String }
private struct APINamed: Decodable { var name: String?; var display_name: String?; var images: [APIImage]? }

private struct APICollection: Decodable {
    var id: String?
    var uri: String?
    var name: String?
    var images: [APIImage]?
    var artists: [APINamed]?
    var owner: APINamed?

    func collection(_ kind: Collection.Kind) -> Collection? {
        guard let id, let uri else { return nil }
        let subtitle = artists?.compactMap(\.name).joined(separator: ", ") ?? owner?.display_name ?? ""
        return Collection(kind: kind, id: id, uri: uri, title: name ?? "Untitled", subtitle: subtitle,
                          artworkURL: images?.first.flatMap { URL(string: $0.url) })
    }
}

/// A song or a podcast episode.
private struct APITrack: Decodable {
    var uri: String?
    var name: String?
    var duration_ms: Double?
    var artists: [APINamed]?
    var album: APINamed?
    var show: APINamed?
    var images: [APIImage]?

    func track(position: Int) -> Track? {
        guard let uri, let name else { return nil }
        let image = (album?.images ?? images ?? show?.images)?.first
        return Track(uri: uri, title: name,
                     artist: artists?.compactMap(\.name).joined(separator: ", ") ?? show?.name ?? "",
                     album: album?.name ?? show?.name ?? "",
                     artworkURL: image.flatMap { URL(string: $0.url) },
                     duration: (duration_ms ?? 0) / 1000, position: position)
    }
}

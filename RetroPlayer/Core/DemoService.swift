import Foundation

/// Made-up music with simulated, silent playback, for working on the interface without an account.
actor DemoService: MusicService {
    private static let albums = ["Paper Satellites", "Slow Elevator", "Night Bus Atlas", "Kitchen Radio"]
    private static let words = ["Lantern", "Static", "Harbour", "Velvet", "Orbit", "Maple", "Signal", "Drift", "Copper", "Hollow", "Neon", "Tide"]

    private var queue: [Track] = []
    private var index = 0
    private var queued: [Track] = []
    private var state = PlaybackState(deviceName: "Demo")

    private static func tracks(_ name: String, seed: Int, count: Int) -> [Track] {
        // Every twelve songs the words pair up differently, so no two songs share a name.
        (0..<count).map { i in
            Track(uri: "demo:\(seed):\(i)", title: "\(words[(i * 5 + seed) % 12]) \(words[(i * 7 + seed + 3 + i / 12 * 2) % 12])",
                  artist: "The Placeholders", album: name, duration: Double(150 + (i * 37 + seed * 11) % 120), position: i)
        }
    }

    private static func collections(_ names: [String], _ kind: Collection.Kind) -> Page<Collection> {
        Page(items: names.enumerated().map {
            Collection(kind: kind, id: "\($0)", uri: "demo:\(kind):\($0)", title: $1, subtitle: "The Placeholders")
        })
    }

    func playlists(offset: Int) -> Page<Collection> { Self.collections(["Road Trip", "Focus", "Sunday Morning"], .playlist) }
    func albums(offset: Int) -> Page<Collection> { Self.collections(Self.albums, .album) }
    func likedTracks(offset: Int) -> Page<Track> { Page(items: Self.tracks("Liked Songs", seed: 9, count: 40)) }

    func tracks(in collection: Collection, offset: Int) -> Page<Track> {
        let seed = (Int(collection.id) ?? 0) + (collection.kind == .album ? 0 : 4)
        return Page(items: Self.tracks(collection.title, seed: seed, count: 12))
    }

    func playbackState() -> PlaybackState? {
        settle()
        return state.track == nil ? nil : state
    }

    func play(_ target: PlayTarget) {
        let all = Self.collections(["Road Trip", "Focus", "Sunday Morning"], .playlist).items
            + Self.collections(Self.albums, .album).items
        // A plain list of songs has no address.
        state.contextURI = if case .context(let uri, _) = target { uri } else if case .station(let uri) = target { uri } else { nil }
        switch target {
        case .station(let uri):
            let match = all.first { $0.uri == uri }
            // Stations are heard from somewhere in the middle.
            queue = match.map { tracks(in: $0, offset: 0).items } ?? Self.tracks("On the Air", seed: 6, count: 60)
            start(match == nil ? 7 : 4)
        case .context(let uri, let position):
            guard let match = all.first(where: { $0.uri == uri }) else { return }
            queue = tracks(in: match, offset: 0).items
            start(position)
        case .tracks(let uris):
            let liked = likedTracks(offset: 0).items
            let byURI = Dictionary(uniqueKeysWithValues: liked.map { ($0.uri, $0) })
            queue = uris.compactMap { byURI[$0] }
            start(0)
        }
    }

    func resume() { settle(); state.isPlaying = state.track != nil }
    func pause() { settle(); state.isPlaying = false }
    func next() { start(index + 1) }
    func previous() { settle(); start(state.progress > 3 ? index : index - 1) }
    func addToQueue(_ track: Track) throws {
        guard state.track != nil else { throw MusicError.noDevice }
        queued.append(track)
        queue.insert(track, at: index + queued.count)
    }
    func setVolume(_ level: Double) {}
    func seek(to position: TimeInterval) { state.progress = position; state.fetchedAt = Date() }
    func setShuffle(_ on: Bool) { state.shuffle = on }
    func setRepeat(_ mode: RepeatMode) { state.repeatMode = mode }

    private func start(_ newIndex: Int) {
        guard !queue.isEmpty else { return }
        if newIndex == index + 1, !queued.isEmpty { queued.removeFirst() } else { queued = [] }
        index = (newIndex + queue.count) % queue.count
        state.track = queue[index]
        state.progress = 0
        state.fetchedAt = Date()
        state.isPlaying = true
    }

    private func settle() {
        let now = Date()
        state.progress = state.progress(at: now)
        state.fetchedAt = now
        guard state.isPlaying, let track = state.track, state.progress >= track.duration else { return }
        switch state.repeatMode {
        case .one:
            state.progress = 0
        case .all:
            start(index + 1)
        case .off:
            if index + 1 < queue.count {
                start(index + 1)
            } else {
                state.progress = track.duration
                state.isPlaying = false
            }
        }
    }
}

import Foundation

struct Track: Equatable, Sendable {
    var uri: String
    var title: String
    var artist: String
    var album: String
    var artworkURL: URL?
    var duration: TimeInterval
    /// Index in the playlist or album, counting entries we can't show.
    var position: Int = 0

    /// Spotify can swap in another copy of a song, with a different address.
    func isSame(as other: Track) -> Bool {
        uri == other.uri || (title == other.title && artist == other.artist)
    }
}

struct Collection: Equatable, Sendable {
    enum Kind: Sendable { case playlist, album }
    var kind: Kind
    var id: String
    var uri: String
    var title: String
    var subtitle: String
    var artworkURL: URL?
}

struct Page<Item: Sendable>: Sendable {
    var items: [Item]
    /// Offset of the next page, or nil on the last page.
    var nextOffset: Int?
}

/// How playback continues when a song ends.
enum RepeatMode: String, CaseIterable, Sendable {
    case off = "Off"
    case all = "All"
    case one = "One"

    func next() -> RepeatMode {
        switch self {
        case .off: .all
        case .all: .one
        case .one: .off
        }
    }
}

struct PlaybackState: Equatable, Sendable {
    /// Who controls how loud the music is.
    enum Volume: Equatable, Sendable {
        /// It plays on this phone, so the phone's own volume does.
        case phone
        /// Another device, currently this loud from 0 to 1.
        case remote(Double)
        /// Another device that won't let us.
        case fixed
    }

    var track: Track?
    var isPlaying = false
    var shuffle = false
    var repeatMode = RepeatMode.off
    var progress: TimeInterval = 0
    var deviceName: String?
    var volume = Volume.phone
    /// The playlist or album it plays from, if it says.
    var contextURI: String?
    var fetchedAt = Date()

    /// Moves progress forward locally, so we don't have to poll every second.
    func progress(at now: Date) -> TimeInterval {
        let elapsed = isPlaying ? max(0, now.timeIntervalSince(fetchedAt)) : 0
        return min(progress + elapsed, track?.duration ?? 0)
    }
}

enum PlayTarget: Equatable, Sendable {
    /// A playlist or album, starting at a position in it.
    case context(uri: String, position: Int)
    /// A plain list of tracks. Liked Songs has no context to play from.
    case tracks([String])
    /// A playlist from wherever the service likes to start, such as the DJ, which has no positions.
    case station(String)
}

enum MusicError: LocalizedError, Equatable {
    case signedOut
    case noDevice
    case forbidden(String)
    case quotaExceeded
    case http(Int, String)

    var errorDescription: String? {
        switch self {
        case .signedOut: "Please sign in to Spotify again."
        case .noDevice: "Spotify isn't running. Open it, then come back."
        case .forbidden(let message): "Spotify refused: \(message)"
        case .quotaExceeded: "Spotify's request limit was reached. Try again later."
        case .http(let status, let message): "Spotify error \(status). \(message)"
        }
    }
}

/// Everything the player needs from a streaming service.
/// Add another service, such as Apple Music, by implementing this.
protocol MusicService: Sendable {
    func playlists(offset: Int) async throws -> Page<Collection>
    func albums(offset: Int) async throws -> Page<Collection>
    func likedTracks(offset: Int) async throws -> Page<Track>
    func tracks(in collection: Collection, offset: Int) async throws -> Page<Track>

    func playbackState() async throws -> PlaybackState?
    func play(_ target: PlayTarget) async throws
    func resume() async throws
    func pause() async throws
    func next() async throws
    func previous() async throws
    func seek(to position: TimeInterval) async throws
    func setShuffle(_ on: Bool) async throws
    func setRepeat(_ mode: RepeatMode) async throws
    /// Plays a song after the current one, and after any others added this way.
    func addToQueue(_ track: Track) async throws
    /// Only used when playback reports a remote volume.
    func setVolume(_ level: Double) async throws
}

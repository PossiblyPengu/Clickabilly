import Foundation

/// Something to tune in to. The live one is Spotify's DJ, who talks between songs it picks as it goes;
/// the others are the user's own playlists, shuffled.
struct Station: Equatable, Sendable {
    /// In tenths of a megahertz, so 881 is 88.1.
    var frequency: Int
    var name: String
    var uri: String

    /// The DJ is a playlist like any other to Spotify, only without a list of songs that apps can see.
    static let djURI = "spotify:playlist:37i9dQZF1EYkqdzj48dyYq"
    static let dj = Station(frequency: 881, name: "Spotify DJ", uri: djURI)
    var isLive: Bool { uri == Self.djURI }

    /// What the FM band spans, and how far apart the places on it are.
    static let band = 875...1079
    static let step = 2
    static let most = 30

    /// Whether Spotify playing from an address means this station is on. Autoplay goes on with an address of its own that ends the same.
    func isPlaying(from uri: String?) -> Bool {
        guard let id = self.uri.split(separator: ":").last else { return false }
        return uri?.hasSuffix(id) == true
    }

    /// Gives playlists places on the dial. Each keeps its own as others come and go, because it is worked out from its address.
    static func dial(_ playlists: [Collection]) -> [Station] {
        let places = (band.upperBound - dj.frequency) / 4
        var taken: Set<Int> = [0], stations = [dj]
        for playlist in playlists where playlist.uri != djURI && stations.count < most {
            var hash: UInt64 = 0xCBF2_9CE4_8422_2325
            for byte in playlist.uri.utf8 { hash = (hash ^ UInt64(byte)) &* 0x100_0000_01B3 }
            // The low bits of this sum hardly differ between addresses that are alike.
            var place = Int((hash ^ hash >> 32) % UInt64(places)) + 1
            while taken.contains(place) { place = place % places + 1 }
            taken.insert(place)
            stations.append(Station(frequency: dj.frequency + place * 4, name: playlist.title, uri: playlist.uri))
        }
        return stations.sorted { $0.frequency < $1.frequency }
    }

    /// As a tuner writes it, such as 88.1.
    static func written(_ frequency: Int) -> String { "\(frequency / 10).\(frequency % 10)" }

    /// The next place on the dial, which goes round.
    static func step(from frequency: Int, by steps: Int) -> Int {
        let places = (band.upperBound - band.lowerBound) / step + 1
        let place = Int((Double(frequency - band.lowerBound) / Double(step)).rounded()) + steps
        return band.lowerBound + ((place % places + places) % places) * step
    }
}

extension Track {
    /// Stands in while the DJ talks, when Spotify names no song.
    static let djTalking = Track(uri: Station.djURI, title: "DJ", artist: "Spotify", album: "On the air", duration: 0)
}

extension Showing {
    /// What a tuner's display can tell.
    struct Radio: Equatable, Sendable {
        /// In tenths of a megahertz.
        var frequency = Station.dj.frequency
        /// Nil in between stations.
        var station: String?
        /// Which preset that is, from 1.
        var preset: Int?
        /// Where they all are.
        var presets: [Int] = []
        /// The DJ, live.
        var isLive = false
        /// The left and right keys go from preset to preset, and not along the dial.
        var byPresets = true
        var isMuted = false
        /// Looking for a station.
        var isSeeking = false
        /// Two lines about what is on.
        var title = ""
        var artist = ""

        var written: String { Station.written(frequency) }
        /// Whether a station comes in.
        var isStereo: Bool { station != nil && !isSeeking }
        /// How far along a scale that runs between two frequencies it is.
        func share(_ from: Double = 87.5, _ to: Double = 108) -> Double { min(max((Double(frequency) / 10 - from) / (to - from), 0), 1) }
        /// The preset's number and name.
        var place: String? { preset.flatMap { number in station.map { "\(number)  \($0)" } } }
        /// What it says on one line.
        var words: String { [title, artist].filter { !$0.isEmpty }.joined(separator: " - ") }
    }
}

/// How a player's tuner looks and works.
struct Tuner {
    /// Its name above the screen.
    var title = "FM Radio"
    /// What the presets are called where they are listed.
    var list = "Presets"
    /// Whether the keys go from preset to preset at first, and not along the dial.
    var byPresets = true
    /// Shows the stations before anything plays.
    var listsFirst = false
    /// Keys that do something else than in Now Playing.
    var keys: [Device.Key: Device.Key] = [:]
    /// Its display, unless the player's own software draws that along with the rest.
    var screen: ((Showing) -> Firmware.Picture)?
}

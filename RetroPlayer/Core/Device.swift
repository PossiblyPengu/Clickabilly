import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

/// A real player, measured in millimetres and seen from straight above. Docs/Players.md lists where the numbers came from.
struct Device {
    /// What a finger does to scroll, which decides what "more" means.
    enum Input: Sendable {
        /// A ring to stroke, and one that really turns.
        case wheel, dial
        case pad, keys, touch

        /// Whether it goes round, so that clockwise means more.
        var turns: Bool { self == .wheel || self == .dial }
    }

    enum Key: String, Sendable {
        case menu, home, play, next, previous, up, down, left, right, select, louder, quieter, power, options, shuffle, speak
        /// Steps through the repeat modes.
        case repeats
        /// Locks all the other keys, or lets them go.
        case hold
        /// Stops the song and leaves it. In menus it goes back.
        case stop
        /// Changes what the display tells about the song.
        case info
        /// Steps to another playlist or album.
        case nextList, previousList
        /// A screenful at a time.
        case pageUp, pageDown
        /// Goes to the song that is playing, and from there back to where you were.
        case playing
        /// Each opens something of its own from anywhere.
        case first, second, third, fourth
        /// Lights up the display.
        case light
        /// Makes the next few presses of left, right and play mean quieter, louder and back.
        case on
        /// On the radio: lists the stations, goes to the next one, or changes what left and right do.
        case presets, nextPreset, tuning
        /// Opens the camera or shuts it, and takes a picture.
        case camera, shutter
    }

    enum Action: Equatable, Sendable {
        case key(Key)
        /// A ring to circle. Pressing its edges works the four keys, clockwise from the top; a nil edge does nothing.
        case ring([Key?])
        /// A surface to slide up and down on. Tapping presses the middle, or the edges as on a ring.
        case pad([Key?], middle: Key?)
        /// A wheel seen from above, that turns to the left and right. Given two keys it works them again and again;
        /// given four it works the last two instead once it has been turned a quarter of the way round.
        case band([Key])
        /// The Hold switch: slide it over, or tap it.
        case slide(Slider)
    }

    /// The switch that locks the keys. On an edge it slides, and only what stands out past the case shows.
    struct Slider: Equatable, Sendable {
        var frame: CGRect
        /// How far it slides to lock.
        var travel: CGSize
        /// Which way it lies, in degrees.
        var angle = 0.0
        /// A switch that goes round a point instead, by this many degrees, and what it looks like. It lies on the case.
        var orbit: Orbit?
        struct Orbit: Equatable, Sendable {
            var centre: CGPoint
            var turn: Double
            var art: Drawing
        }
        var tint: Tint
        /// The colour that comes into view when it is locked.
        var mark: Tint = 0xFF7A1A
        /// What a tap does where the switch also turns the player off, as many did when pushed the other way.
        var tap: Key?

        /// How it looks when it has gone this far, from 0 to 1.
        func drawing(_ along: Double) -> Drawing {
            var d = Drawing()
            if let orbit {
                d.turned(orbit.turn * along, about: orbit.centre) { $0.add(orbit.art) }
                return d
            }
            let radius = min(frame.width, frame.height) * 0.45, moved = frame.offsetBy(dx: travel.width * along, dy: travel.height * along)
            if along > 0.1 { d.turned(angle, about: frame.centre) { $0.fill(.round(frame, radius), mark) } }
            d.turned(angle, about: moved.centre) { d in
                d.fill(.round(moved, radius), .slant(moved, tint.lighter(0.4), tint, tint.darker(0.45)))
                d.stroke(.round(moved, radius), .black(0.35), 0.12)
            }
            return d
        }

        /// How far a finger that has moved this much, from this place, has taken it.
        func progress(from start: CGPoint, by move: CGSize) -> Double {
            if let orbit {
                let x: Double = start.x - orbit.centre.x, y: Double = start.y - orbit.centre.y
                let turned: Double = atan2(y + move.height, x + move.width) - atan2(y, x)
                let degrees: Double = atan2(sin(turned), cos(turned)) * 180 / .pi
                return degrees / orbit.turn
            }
            let far: Double = travel.width * travel.width + travel.height * travel.height
            let gone: Double = move.width * travel.width + move.height * travel.height
            return far > 0 ? gone / far : 0
        }
    }

    struct Part: Equatable, Sendable {
        var form: Form
        var action: Action
        var label: String
        /// Extra room for the finger all round, for keys smaller than a fingertip.
        var reach = 0.0
        /// Keeps going while held down.
        var repeats = false
        /// Darkens when pressed. Off for things that don't move, such as touch pads.
        var sinks = true
    }

    /// A display. Everything on it is drawn in its own pixels.
    struct Glass: Equatable, Sendable {
        var frame: CGRect
        var pixels: CGSize
        var corner = 0.0
    }

    var size: CGSize
    /// How far it stands off the table.
    var depth: Double
    /// Its edge, for the shadow it casts.
    var outline: Form
    /// Whether it is held sideways.
    var sideways = false
    var input = Input.wheel
    /// Straps, plugs and other things that stick out further than the case.
    var behind = Drawing()
    /// How far those stick out.
    var overhang = 0.0
    var art = Drawing()
    /// Reflections, drawn over the display.
    var gloss = Drawing()
    var glass: Glass?
    var parts: [Part] = []

    /// Extra height when it fills a phone that is taller than itself.
    var extra = 0.0
    var fills: Bool { extra > 0 }

    /// The Hold switch. A player that fills the phone has no edges, so then it is in the drawer.
    mutating func holdSwitch(_ frame: CGRect, _ tint: Tint, dx: Double = 0, dy: Double = 0, angle: Double = 0, mark: Tint = 0xFF7A1A, tap: Key? = nil, reach: Double = 3) {
        guard !fills else { return }
        let slider = Slider(frame: frame, travel: CGSize(width: dx, height: dy), angle: angle, tint: tint, mark: mark, tap: tap)
        parts.append(Part(form: .rect(frame.union(frame.offsetBy(dx: dx, dy: dy))), action: .slide(slider), label: tap == .power ? "Power and Hold switch" : "Hold switch", reach: reach, sinks: false))
    }

    mutating func key(_ form: Form, _ key: Key, _ label: String, reach: Double = 0, repeats: Bool = false, sinks: Bool = true) {
        parts.append(Part(form: form, action: .key(key), label: label, reach: reach, repeats: repeats, sinks: sinks))
    }
}

extension Device.Key {
    /// For people who can't see it.
    var name: String {
        switch self {
        case .menu: "Back"
        case .home: "Home"
        case .play: "Play or pause"
        case .next: "Next track"
        case .previous: "Previous track"
        case .up: "Up"
        case .down: "Down"
        case .left: "Left"
        case .right: "Right"
        case .select: "Select"
        case .louder: "Volume up"
        case .quieter: "Volume down"
        case .power: "Display on or off"
        case .options: "Options"
        case .shuffle: "Shuffle"
        case .speak: "Say the song"
        case .stop: "Stop"
        case .info: "Change the display"
        case .nextList: "Next playlist"
        case .previousList: "Previous playlist"
        case .pageUp: "Page up"
        case .pageDown: "Page down"
        case .playing: "Now Playing"
        case .on: "Volume with the next keys"
        case .first, .second, .third, .fourth: "Open"
        case .light: "Light"
        case .repeats: "Repeat"
        case .hold: "Hold switch"
        case .presets: "Stations"
        case .nextPreset: "Next station"
        case .tuning: "Tune by station or by frequency"
        case .camera: "Open or close the camera"
        case .shutter: "Take a photo"
        }
    }
}

/// How to build a player from its colours.
struct Blueprint {
    /// Millimetres.
    var width: Double
    var height: Double
    var depth: Double
    var input = Device.Input.wheel
    /// Whether it can stretch over a whole phone without looking wrong.
    var fills = false
    var firmware: Firmware

    var sideways: Bool { width > height * 1.15 }
    /// Whether it has a display with one colour of dots, which shows its own background.
    var isLCD = false
    /// Whether songs can be chosen on it. If not, that happens in the drawer.
    var hasMenus = true
    /// What shaking it does, if anything. Shuffling takes two quick presses of Play first, so that it won't happen by accident.
    var shake: Shake?
    enum Shake { case another, shuffle }
    /// A part behind the player that comes into view when it is slid up to open the camera.
    var tray: Tray?
    struct Tray {
        /// How far the front slides, in millimetres.
        var rise: Double
        var draw: (Skin, inout Device) -> Void
    }
    var draw: (Skin, inout Device) -> Void

    /// What lies behind the front of a player that slides.
    func back(_ skin: Skin) -> Device? {
        guard let tray else { return nil }
        let size = CGSize(width: width, height: height)
        var device = Device(size: size, depth: depth * 0.6, outline: .rect(CGRect(origin: .zero, size: size)), sideways: sideways, input: input)
        tray.draw(skin, &device)
        return device
    }

    /// `extra` is how much taller to make it, to fill a phone.
    func device(_ skin: Skin, extra: Double = 0) -> Device {
        let size = CGSize(width: width, height: height + extra)
        var device = Device(size: size, depth: depth, outline: .rect(CGRect(origin: .zero, size: size)), sideways: sideways, input: input)
        device.extra = extra
        draw(skin, &device)
        return device
    }
}

/// What the display has to show, whichever player it is on.
struct Showing: Equatable, Sendable {
    enum Page: Sendable { case home, menu, list, playing, radio, camera }
    struct Row: Equatable, Sendable {
        var title: String
        var detail = ""
        /// A setting's value, shown at the far end.
        var value = ""
        var opens = false
        /// The song that is playing.
        var isCurrent = false
        var icon: Icon?
        var art: URL?
    }

    var page = Page.home
    /// What the tuner receives, while it is in view.
    var radio: Radio?
    /// What the camera is doing, while it is open.
    var camera: Camera?
    var title = ""
    var rows: [Row] = []
    var selection = 0
    /// The first row in view.
    var top = 0
    /// Always there when a menu or list has no rows.
    var message: String?

    var track: Track?
    var elapsed: TimeInterval = 0
    /// The songs on either side of it, if that is known.
    var before: Track?
    var after: Track?
    /// Where the song is in the list it plays from.
    var place: Int?
    var count: Int?
    var isPlaying = false
    var shuffle = false
    var repeatMode = RepeatMode.off
    /// The keys are locked.
    var isHeld = false
    /// The rows are album sleeves to leaf through.
    var isCovers = false
    /// Set for a moment after the volume changes.
    var volume: Double?
    /// The volume all the time.
    var level = 0.6
    var isScrubbing = false
    /// Counts presses of a Display key, on players that show one thing at a time.
    var info = 0
    var notice: String?
    /// The chosen tab, on players that have them.
    var tab: Int?
    /// The row number to show while racing through a long list.
    var racing: Int?
    var canGoBack = false
    /// The display is lit up for a moment.
    var isLit = false
    /// The colour of the case, for players with a wallpaper to match.
    var casing: UInt32?
    /// A shake would change something now.
    var isArmed = false

    /// The message is the time and the day, one on each line.
    var isClock = false
    /// Which sleeve faces you, in between two while they move. Without it, the chosen one.
    var flow: Double?
    var clock = "9:41"
    var hour = 9
    var minute = 41
    var second = 27
    var weekday = "TH"
    var date = "12-24"
    var battery = 1.0
    var isCharging = false
    /// Seconds the current screen has looked as it does, for names that slide.
    var age: TimeInterval = 0

    var duration: TimeInterval { track?.duration ?? 0 }
    var fraction: Double { duration > 0 ? min(max(elapsed / duration, 0), 1) : 0 }

    static func time(_ seconds: TimeInterval, digits: Int = 1) -> String {
        let whole = max(0, Int(seconds))
        return String(format: "%0\(digits)d:%02d", whole / 60, whole % 60)
    }
    /// With hours, such as 00:03:24.
    static func long(_ seconds: TimeInterval) -> String {
        let whole = max(0, Int(seconds))
        return String(format: "%02d:%02d:%02d", whole / 3600, whole / 60 % 60, whole % 60)
    }
    var played: String { Self.time(elapsed) }
    var left: String { "-" + Self.time(duration - elapsed) }
    var total: String { Self.time(duration) }

    /// The rows in view, with their numbers.
    func window(_ count: Int) -> [(index: Int, row: Row, isSelected: Bool)] {
        (top..<min(top + count, max(rows.count, top))).map { ($0, rows[$0], $0 == selection) }
    }
}

/// The menus and looks of a player's own software.
struct Firmware {
    struct Entry {
        enum Kind {
            case playlists, albums, songs, artists, nowPlaying, shuffleSongs
            case menu([Entry])
            /// Something this app has nothing to put in, with what the player would say.
            case empty(String)
            /// Albums by their sleeves.
            case covers
            case clock
            /// The tuner. Only players with one of their own have it.
            case radio
            /// Only players with a camera of their own have it.
            case camera
            /// Settings that work. Auto-lock is the phone's own; the backlight only dims the player's display.
            case shuffle, repeats, clicker, backlight, autoLock, volumeLimit, sleepTimer
            /// This app's own settings, which no player had.
            case app
        }
        var title: String
        var kind: Kind
        var icon: Icon?

        init(_ title: String, _ kind: Kind, _ icon: Icon? = nil) {
            self.title = title
            self.kind = kind
            self.icon = icon
        }
    }

    /// Touch areas on a touchscreen, in pixels.
    struct Target: Equatable, Sendable {
        enum Action: Equatable, Sendable {
            case key(Device.Key), row(Int), tab(Int), nowPlaying
            /// Bars to drag along.
            case scrub, volume
            /// A scale that shows this many megahertz. It moves along with the finger, or its needle does if that is less than nothing.
            case dial(Double)
            case lens(Lens.Act)
            case zoom
        }
        var area: CGRect
        var action: Action
        var label: String
        /// How much further it reaches at each end than the bar it moves.
        var inset = 0.0
    }

    /// Rows of a touchscreen that a finger can fling. Each is drawn from its own top left corner.
    struct Scroller {
        var area: CGRect
        var rowHeight: Double
        var draw: (Int) -> Drawing
        /// Space above the first row that scrolls along.
        var header = 0.0
    }

    struct Picture {
        var drawing = Drawing()
        var targets: [Target] = []
        var scroller: Scroller?
        /// Lies over the scroller.
        var over = Drawing()
        /// Something is sliding, so it has to be drawn again soon.
        var isMoving = false
    }

    /// Title of the main menu.
    var title: String
    /// How many rows fit.
    var visible: Int
    var home: [Entry]
    var screen: (Showing) -> Picture
    var tuner: Tuner?
    var lens: Lens?
    /// How many rows fit on the main menu, where that differs.
    var visibleHome: Int?
    /// Name of the playing screen.
    var playing = "Now Playing"
    /// Along the bottom of a touchscreen's lists.
    var tabs: [Entry] = []
    /// What the keys that step to another list look for.
    var steps = Collection.Kind.playlist
    /// Whether left and right move between those tabs, on players with keys.
    var twists = false
    /// How many icons are on each page of the home screen, if it has pages.
    var pageSize: Int?
    /// Keys that do something else in Now Playing, or in menus.
    var playingKeys: [Device.Key: Device.Key] = [:]
    var menuKeys: [Device.Key: Device.Key] = [:]
    /// And on the main menu, such as where that lies on its side.
    var homeKeys: [Device.Key: Device.Key] = [:]
    /// Keys that open something from anywhere.
    var launches: [Device.Key: Entry] = [:]
    /// How many icons stand side by side there, so that up and down move by a whole row.
    var homeColumns = 1
    /// Whether the main menu goes round and round.
    var wrapsHome = false
    /// Leaves Now Playing out of the main menu while there is nothing to show.
    var hidesNowPlaying = false
    /// Whether it shows the volume on every screen, and not only in Now Playing.
    var showsVolume = false
}

extension Firmware {
    /// The whole display. A tuner has a screen of its own, and so has a camera.
    func picture(_ now: Showing) -> Picture {
        if now.page == .camera, let look = lens?.screen { return look(now) }
        if now.page == .radio, let tune = tuner?.screen { return tune(now) }
        return screen(now)
    }

    func with(_ change: (inout Firmware) -> Void) -> Firmware {
        var copy = self
        change(&copy)
        return copy
    }
}

extension Blueprint {
    /// Every player's design, by the id of its skin.
    nonisolated(unsafe) static let all: [String: Blueprint] = {
        // In parts, because the compiler is slow with one long list.
        let first: [String: Blueprint] = ["pearl": pearl, "marathon": marathon, "encore": encore, "ember": ember, "sorbet": sorbet, "sliver": sliver, "locket": locket, "ribbon": ribbon, "lapel": lapel, "slate": slate, "summit": summit, "reef": reef]
        let second: [String: Blueprint] = ["ripple": ripple, "stamp": stamp, "halo": halo, "beacon": beacon, "snippet": snippet, "dash": dash, "zipper": zipper, "sprint": sprint, "vista": vista, "relay": relay, "glide": glide, "shuttle": shuttle]
        let third: [String: Blueprint] = ["nugget": nugget, "chip": nugget, "maraca": maraca, "campfire": campfire, "duet": duet, "facet": facet, "marshmallow": marshmallow, "flint": flint, "groove": groove, "prism": prism, "fizz": fizz, "trail": trail]
        let fourth: [String: Blueprint] = ["origin": origin, "brick": brick, "cinema": cinema, "pebble": pebble, "plectrum": plectrum, "memo": memo, "discus": discus, "jellybean": jellybean, "yolk": yolk, "dice": dice, "wristy": wristy]
        return [first, second, third, fourth].reduce(into: [:]) { $0.merge($1) { old, _ in old } }
    }()
}

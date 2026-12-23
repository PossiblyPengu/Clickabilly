/// How a player looks and which controls it has. Every skin drives the same PlayerModel.
/// Keep these original: inspired by an era, with no real product names, logos or exact replicas.
struct Skin: Equatable, Identifiable, Sendable {
    /// The groups in the Skins menu, in order. They go by what you see, not by what inspired a player.
    enum Style: String, CaseIterable, Sendable {
        case classic = "Full-Size Wheels"
        case mini = "Small Wheels"
        /// Pads and strips you slide a finger on.
        case pad = "Touch Pads"
        /// Upright, with keys to press.
        case keys = "Push Buttons"
        /// Held sideways.
        case wide = "Widescreen"
        case touch = "Touchscreens"
        case round = "Round & Curvy"
        case odd = "Oddballs"

        var skins: [Skin] { Skin.all.filter { $0.style == self } }
    }

    enum Controls: Sendable {
        /// A touch ring with four labelled edges.
        case wheel
        /// A row of four keys above a plain touch ring.
        case keysAndWheel
        /// A square touch pad between two round keys.
        case pad
        /// A vertical touch strip between two columns of keys.
        case strip
        /// Rows of chunky separate keys.
        case brick
        /// A small direction pad with a key on either side.
        case joystick
        /// The same, on a square base.
        case keypad
        /// A touchscreen; see TouchKeys for what goes with it.
        case touch
    }

    enum Finish: Sendable { case matte, gloss, metal }

    enum Outline: Sendable { case rounded, ellipse, egg, hexagon }

    /// Something that sticks out of the case, or is fixed to it.
    enum Extra: Sendable { case disc, plug, antenna, caps, cube, strap, ears, stylus }

    /// The physical buttons of a touchscreen player.
    enum TouchKeys: Sendable {
        /// A round home button with a dot.
        case dot
        /// A flat home key.
        case bar
        /// A home button inside a lit ring.
        case ring
        /// Back, Home and Play.
        case trio
        /// Nothing but the screen.
        case none
    }

    /// Proportions of the player. Fractions are of the player's own width or height.
    struct Shape: Equatable, Sendable {
        var controls: Controls
        /// Width divided by height.
        var aspect: Double
        /// Width compared with the phone's screen.
        var scale: Double
        var corner: Double
        var screenWidth: Double
        var screenHeight: Double
        var topInset = 0.07
        /// A wide player: controls beside the screen, and the phone held in landscape.
        var sideways = false
        /// Gap at each end of a wide player.
        var sideInset = 0.05
        /// Puts Back and Play beside the direction pad, not beneath it.
        var keysBeside = false
        var outline = Outline.rounded
        var extra: Extra?
        var touchKeys = TouchKeys.dot
        /// How thick the case is, which decides how round its edges look and how far its shadow falls.
        var depth = 0.06

        var isRound: Bool { corner == 0.5 && aspect == 1 }

        /// Whether the player can stretch over the whole phone without looking wrong.
        var fitsFullScreen: Bool {
            outline == .rounded && corner < 0.3 && extra != .strap && (sideways || aspect < 0.7)
        }

        /// The largest size that keeps the proportions and leaves some backdrop showing.
        func size(width: Double, height: Double) -> (width: Double, height: Double) {
            let fitted = min(width * scale, width - 24, (height - 24) * aspect)
            return (max(fitted, 0), max(fitted, 0) / aspect)
        }

        static let classic = Shape(controls: .wheel, aspect: 0.6, scale: 0.9, corner: 0.08, screenWidth: 0.84, screenHeight: 0.4)
        static let keys = Shape(controls: .keysAndWheel, aspect: 0.59, scale: 0.9, corner: 0.08, screenWidth: 0.8, screenHeight: 0.35)
        static let mini = Shape(controls: .wheel, aspect: 0.56, scale: 0.8, corner: 0.16, screenWidth: 0.76, screenHeight: 0.35, topInset: 0.1)
        static let slim = Shape(controls: .wheel, aspect: 0.46, scale: 0.72, corner: 0.07, screenWidth: 0.86, screenHeight: 0.42, depth: 0.05)
        static let squat = Shape(controls: .wheel, aspect: 0.82, scale: 0.94, corner: 0.08, screenWidth: 0.84, screenHeight: 0.42, topInset: 0.06)
        static let pad = Shape(controls: .pad, aspect: 0.58, scale: 0.88, corner: 0.05, screenWidth: 0.88, screenHeight: 0.55, topInset: 0.06)
        static let strip = Shape(controls: .strip, aspect: 0.6, scale: 0.86, corner: 0.09, screenWidth: 0.82, screenHeight: 0.44, topInset: 0.09)
        static let brick = Shape(controls: .brick, aspect: 0.64, scale: 0.86, corner: 0.09, screenWidth: 0.82, screenHeight: 0.36, topInset: 0.09, depth: 0.1)
        static let stick = Shape(controls: .joystick, aspect: 1.95, scale: 0.96, corner: 0.12, screenWidth: 0.5, screenHeight: 0.74, sideways: true, depth: 0.045)
        static let halo = Shape(controls: .wheel, aspect: 0.52, scale: 0.8, corner: 0.13, screenWidth: 0.74, screenHeight: 0.43, topInset: 0.1)
        static let card = Shape(controls: .wheel, aspect: 0.62, scale: 0.84, corner: 0.06, screenWidth: 0.8, screenHeight: 0.41, topInset: 0.08)
        static let clip = Shape(controls: .joystick, aspect: 0.66, scale: 0.76, corner: 0.09, screenWidth: 0.78, screenHeight: 0.31, topInset: 0.1)
        static let tablet = Shape(controls: .joystick, aspect: 1.68, scale: 0.9, corner: 0.07, screenWidth: 0.52, screenHeight: 0.74, sideways: true, depth: 0.045)
        static let round = Shape(controls: .joystick, aspect: 1, scale: 0.96, corner: 0.5, screenWidth: 0.6, screenHeight: 0.36, topInset: 0.12, keysBeside: true)
        static let disc = Shape(controls: .joystick, aspect: 1, scale: 1, corner: 0.5, screenWidth: 0.6, screenHeight: 0.36, topInset: 0.12, keysBeside: true, extra: .disc)
        static let zip = Shape(controls: .keypad, aspect: 0.66, scale: 0.76, corner: 0.07, screenWidth: 0.78, screenHeight: 0.33, topInset: 0.09)
        static let sport = Shape(controls: .keypad, aspect: 0.58, scale: 0.8, corner: 0.11, screenWidth: 0.8, screenHeight: 0.4, topInset: 0.1)
        static let vista = Shape(controls: .wheel, aspect: 0.58, scale: 0.86, corner: 0.05, screenWidth: 0.88, screenHeight: 0.49, topInset: 0.06)
        static let antenna = Shape(controls: .wheel, aspect: 0.56, scale: 0.8, corner: 0.1, screenWidth: 0.78, screenHeight: 0.4, topInset: 0.1, extra: .antenna)
        static let plug = Shape(controls: .joystick, aspect: 2.3, scale: 0.82, corner: 0.05, screenWidth: 0.42, screenHeight: 0.74, sideways: true, keysBeside: true, extra: .plug, depth: 0.045)
        static let nugget = Shape(controls: .joystick, aspect: 1.75, scale: 0.92, corner: 0.27, screenWidth: 0.44, screenHeight: 0.62, sideways: true, sideInset: 0.09, depth: 0.045)
        static let shaker = Shape(controls: .joystick, aspect: 0.56, scale: 0.8, corner: 0.5, screenWidth: 0.7, screenHeight: 0.27, topInset: 0.26, extra: .caps, depth: 0.16)
        static let bean = Shape(controls: .joystick, aspect: 0.72, scale: 0.92, corner: 0, screenWidth: 0.66, screenHeight: 0.29, topInset: 0.26, keysBeside: true, outline: .ellipse, depth: 0.12)
        static let egg = Shape(controls: .joystick, aspect: 0.77, scale: 0.94, corner: 0, screenWidth: 0.6, screenHeight: 0.29, topInset: 0.32, keysBeside: true, outline: .egg, depth: 0.14)
        static let cube = Shape(controls: .keypad, aspect: 1, scale: 0.8, corner: 0.09, screenWidth: 0.82, screenHeight: 0.42, topInset: 0.08, keysBeside: true, extra: .cube, depth: 0.24)
        static let watch = Shape(controls: .joystick, aspect: 0.88, scale: 0.8, corner: 0.2, screenWidth: 0.76, screenHeight: 0.4, topInset: 0.12, keysBeside: true, extra: .strap)
        static let cat = Shape(controls: .joystick, aspect: 1, scale: 0.94, corner: 0.5, screenWidth: 0.6, screenHeight: 0.36, topInset: 0.13, keysBeside: true, extra: .ears, depth: 0.1)
        static let prism = Shape(controls: .joystick, aspect: 2.05, scale: 0.96, corner: 0, screenWidth: 0.42, screenHeight: 0.7, sideways: true, sideInset: 0.12, outline: .hexagon, depth: 0.06)
        static let touch = Shape(controls: .touch, aspect: 0.53, scale: 0.92, corner: 0.14, screenWidth: 0.88, screenHeight: 0.75, topInset: 0.17)
        static let tall = Shape(controls: .touch, aspect: 0.475, scale: 0.84, corner: 0.11, screenWidth: 0.89, screenHeight: 0.76, topInset: 0.18, depth: 0.045)
        static let slab = Shape(controls: .touch, aspect: 0.54, scale: 0.88, corner: 0.03, screenWidth: 0.92, screenHeight: 0.82, topInset: 0.08, touchKeys: .bar, depth: 0.05)
        static let chin = Shape(controls: .touch, aspect: 0.55, scale: 0.88, corner: 0.2, screenWidth: 0.86, screenHeight: 0.71, topInset: 0.14, touchKeys: .ring)
        static let organiser = Shape(controls: .touch, aspect: 0.64, scale: 0.88, corner: 0.07, screenWidth: 0.86, screenHeight: 0.72, topInset: 0.1, extra: .stylus, touchKeys: .trio, depth: 0.08)
        static let cinema = Shape(controls: .touch, aspect: 1.8, scale: 0.95, corner: 0.05, screenWidth: 0.78, screenHeight: 0.84, sideways: true, sideInset: 0.045, touchKeys: .trio, depth: 0.04)
        static let stamp = Shape(controls: .touch, aspect: 1, scale: 0.76, corner: 0.15, screenWidth: 0.84, screenHeight: 0.84, topInset: 0.08, touchKeys: .none, depth: 0.1)
        static let porthole = Shape(controls: .touch, aspect: 1, scale: 0.96, corner: 0.5, screenWidth: 0.66, screenHeight: 0.64, topInset: 0.155, touchKeys: .bar, depth: 0.09)
    }

    /// Whatever the player is lying on.
    struct Backdrop: Equatable, Sendable {
        enum Pattern: Sendable { case plain, stripes, dots, grid, wood, rays }
        var pattern: Pattern
        var top: UInt32
        var bottom: UInt32
    }

    /// Colours of the display, as 0xRRGGBB.
    struct Display: Equatable, Sendable {
        var back: UInt32
        var text: UInt32
        var highlight: UInt32
        var highlightText: UInt32
        /// One-colour LCD: fixed-width type and tinted artwork.
        var monochrome = false

        static let day = Display(back: 0xFAFBFC, text: 0x15171A, highlight: 0x2468B4, highlightText: 0xFFFFFF)
        static let night = Display(back: 0x0B0C0F, text: 0xEDEFF3, highlight: 0xE2703A, highlightText: 0x14100D)
        static let azure = Display(back: 0x081A33, text: 0xEAF3FF, highlight: 0x66B8FF, highlightText: 0x06152B)
        static let neon = Display(back: 0x000000, text: 0xF7F7F9, highlight: 0xFF5FA2, highlightText: 0x1E000E)
        static let green = lcd(0xA9B889, 0x1E2616)
        static let paper = lcd(0xC9CDC4, 0x22262A)
        static let ice = lcd(0x9CCBE8, 0x0D2436)
        static let amber = lcd(0x1C1206, 0xFFA630)
        static let blue = lcd(0x07142E, 0x7CC4FF)

        static func lcd(_ back: UInt32, _ text: UInt32) -> Display {
            Display(back: back, text: text, highlight: text, highlightText: back, monochrome: true)
        }
    }

    var id: String
    var name: String
    var style: Style
    var shape: Shape
    var finish: Finish
    var body: UInt32
    var bodyShade: UInt32
    var control: UInt32
    var controlText: UInt32
    var display: Display
    var backdrop: Backdrop
    /// Lights up the edge of the wheel or direction pad.
    var glow: UInt32?
    /// Colour of the rim, where it differs from the front.
    var edge: UInt32?

    static let all: [Skin] = [
        // Scroll wheels
        Skin(id: "pearl", name: "Pearl", style: .classic, shape: .classic, finish: .gloss, body: 0xF6F5F1, bodyShade: 0xD6D4CC,
             control: 0xE4E3DD, controlText: 0x6F6D67, display: .day,
             backdrop: .init(pattern: .plain, top: 0x8FB8C9, bottom: 0x4B7488), edge: 0xC4C9D0),
        Skin(id: "midnight", name: "Midnight", style: .classic, shape: .classic, finish: .metal, body: 0x3A3D45, bodyShade: 0x1B1D22,
             control: 0x121317, controlText: 0xC9CCD4, display: .night,
             backdrop: .init(pattern: .wood, top: 0x8A5A35, bottom: 0x54331C), edge: 0xC4C9D0),
        Skin(id: "encore", name: "Encore", style: .classic, shape: .classic, finish: .gloss, body: 0x1D1D20, bodyShade: 0x0B0B0D,
             control: 0xB3212B, controlText: 0xFFE9E6, display: .day,
             backdrop: .init(pattern: .rays, top: 0xD9A441, bottom: 0xB5762A), edge: 0xC4C9D0),
        Skin(id: "ember", name: "Ember", style: .classic, shape: .keys, finish: .gloss, body: 0xF3F2EE, bodyShade: 0xD2D0C9,
             control: 0xDEDCD5, controlText: 0xB8391B, display: .paper,
             backdrop: .init(pattern: .stripes, top: 0x51606B, bottom: 0x35414A), edge: 0xC4C9D0),
        // Small metal wheels
        Skin(id: "rosette", name: "Rosette", style: .mini, shape: .mini, finish: .metal, body: 0xE79BB4, bodyShade: 0xC26D8A,
             control: 0xF4F1F0, controlText: 0xA84468, display: .paper,
             backdrop: .init(pattern: .dots, top: 0xF7DDE4, bottom: 0xE9BCCB)),
        Skin(id: "limeade", name: "Limeade", style: .mini, shape: .mini, finish: .metal, body: 0xB5CF6B, bodyShade: 0x86A43E,
             control: 0xF3F4EC, controlText: 0x55702A, display: .paper,
             backdrop: .init(pattern: .grid, top: 0x2F5D50, bottom: 0x1D3F37)),
        Skin(id: "lagoon", name: "Lagoon", style: .mini, shape: .mini, finish: .metal, body: 0x7FB6D9, bodyShade: 0x4A85AC,
             control: 0xF0F4F6, controlText: 0x2F6688, display: .paper,
             backdrop: .init(pattern: .stripes, top: 0xF1D9A7, bottom: 0xE0BC78)),
        Skin(id: "honey", name: "Honey", style: .mini, shape: .mini, finish: .metal, body: 0xD9B567, bodyShade: 0xA98538,
             control: 0xF6F2E8, controlText: 0x7F6020, display: .paper,
             backdrop: .init(pattern: .wood, top: 0x5B3A29, bottom: 0x352016)),
        // Tall and thin
        Skin(id: "frost", name: "Frost", style: .mini, shape: .slim, finish: .gloss, body: 0xFBFBFA, bodyShade: 0xDEDFE0,
             control: 0xE6E7E8, controlText: 0x696C70, display: .day,
             backdrop: .init(pattern: .dots, top: 0xE58C6A, bottom: 0xCB6A48), edge: 0xC4C9D0),
        Skin(id: "onyx", name: "Onyx", style: .mini, shape: .slim, finish: .gloss, body: 0x232427, bodyShade: 0x08080A,
             control: 0x36383D, controlText: 0xE0E2E6, display: .day,
             backdrop: .init(pattern: .plain, top: 0xB9BEC6, bottom: 0x7C838E), edge: 0xC4C9D0),
        Skin(id: "plum", name: "Plum", style: .mini, shape: .slim, finish: .metal, body: 0x8D5BB0, bodyShade: 0x5B3379,
             control: 0x1C1622, controlText: 0xE6D8F0, display: .night,
             backdrop: .init(pattern: .rays, top: 0xF2C6D8, bottom: 0xDFA3BE)),
        // Short and wide
        Skin(id: "cobalt", name: "Cobalt", style: .classic, shape: .squat, finish: .metal, body: 0x3F74C4, bodyShade: 0x234A8A,
             control: 0xEEF1F5, controlText: 0x234A8A, display: .day,
             backdrop: .init(pattern: .grid, top: 0xEDEFF2, bottom: 0xCDD4DD)),
        Skin(id: "dime", name: "Dime", style: .classic, shape: .squat, finish: .metal, body: 0xCDD0D4, bodyShade: 0x9DA2A9,
             control: 0xF5F6F7, controlText: 0x62666C, display: .day,
             backdrop: .init(pattern: .plain, top: 0x9B2F3F, bottom: 0x5D1723)),
        // Touch pads
        Skin(id: "cocoa", name: "Cocoa", style: .pad, shape: .pad, finish: .matte, body: 0x5A4032, bodyShade: 0x3B281E,
             control: 0x4A3327, controlText: 0xE9D9CB, display: .night,
             backdrop: .init(pattern: .stripes, top: 0x7F9A6B, bottom: 0x5E7A4C)),
        Skin(id: "fern", name: "Fern", style: .pad, shape: .pad, finish: .matte, body: 0x5F7350, bodyShade: 0x3F5034,
             control: 0x36452D, controlText: 0xF2E3C9, display: .night,
             backdrop: .init(pattern: .wood, top: 0xC49A6C, bottom: 0x94693E)),
        // Touch strips
        Skin(id: "graphite", name: "Graphite", style: .pad, shape: .strip, finish: .matte, body: 0x4A4F57, bodyShade: 0x2A2D33,
             control: 0x1B1D21, controlText: 0xBFE3FF, display: .blue,
             backdrop: .init(pattern: .grid, top: 0x1F6F78, bottom: 0x124349)),
        Skin(id: "marshmallow", name: "Marshmallow", style: .pad, shape: .strip, finish: .gloss, body: 0xF7F3EE, bodyShade: 0xDAD2C8,
             control: 0xE8E1D8, controlText: 0x6B5F52, display: .ice,
             backdrop: .init(pattern: .dots, top: 0x7D8FC7, bottom: 0x596BA6)),
        // Chunky keys
        Skin(id: "brick", name: "Brick", style: .keys, shape: .brick, finish: .matte, body: 0x3E5C76, bodyShade: 0x1D2D44,
             control: 0xD9DDE2, controlText: 0x1D2D44, display: .green,
             backdrop: .init(pattern: .wood, top: 0xB98A5A, bottom: 0x85592F)),
        Skin(id: "trail", name: "Trail", style: .keys, shape: .brick, finish: .matte, body: 0xF0B429, bodyShade: 0xC98A12,
             control: 0x2A2B2E, controlText: 0xF8D77E, display: .paper,
             backdrop: .init(pattern: .stripes, top: 0x46594A, bottom: 0x2E3D32)),
        // Flash-memory players
        Skin(id: "halo", name: "Halo", style: .mini, shape: .halo, finish: .gloss, body: 0x26282C, bodyShade: 0x0C0D0F,
             control: 0x191B1F, controlText: 0xD5DAE2, display: .azure,
             backdrop: .init(pattern: .stripes, top: 0xAEB6C1, bottom: 0x7F8996), glow: 0x3FA9FF),
        Skin(id: "beacon", name: "Beacon", style: .classic, shape: .card, finish: .metal, body: 0x4A2A33, bodyShade: 0x230F15,
             control: 0x1A1114, controlText: 0xF1DDE2, display: .azure,
             backdrop: .init(pattern: .dots, top: 0x6C8A94, bottom: 0x45616B), glow: 0x5BC0FF),
        Skin(id: "snippet", name: "Snippet", style: .keys, shape: .clip, finish: .matte, body: 0x2B2C2F, bodyShade: 0x141517,
             control: 0x3A3C41, controlText: 0xE4E7EB, display: .blue,
             backdrop: .init(pattern: .rays, top: 0xE7B84B, bottom: 0xC98F24), glow: 0x3FA9FF),
        Skin(id: "dash", name: "Dash", style: .wide, shape: .tablet, finish: .gloss, body: 0x303338, bodyShade: 0x111215,
             control: 0xC3C8CF, controlText: 0x2A2D33, display: .azure,
             backdrop: .init(pattern: .wood, top: 0x9A6A42, bottom: 0x684224)),
        Skin(id: "zipper", name: "Zipper", style: .keys, shape: .zip, finish: .gloss, body: 0xC02637, bodyShade: 0x7C1220,
             control: 0x1E1F22, controlText: 0xF0F1F3, display: .night,
             backdrop: .init(pattern: .grid, top: 0xDADFE5, bottom: 0xB4BCC7)),
        Skin(id: "sprint", name: "Sprint", style: .keys, shape: .sport, finish: .matte, body: 0x2A2C30, bodyShade: 0x17181B,
             control: 0xB6E03A, controlText: 0x26300A, display: .day,
             backdrop: .init(pattern: .stripes, top: 0xC4502E, bottom: 0x9C3719)),
        Skin(id: "vista", name: "Vista", style: .classic, shape: .vista, finish: .gloss, body: 0x1E2023, bodyShade: 0x08090A,
             control: 0x26292E, controlText: 0xDDE2E8, display: .azure,
             backdrop: .init(pattern: .wood, top: 0xA98263, bottom: 0x75543A), glow: 0xF2F6FF, edge: 0xC4C9D0),
        Skin(id: "relay", name: "Relay", style: .mini, shape: .antenna, finish: .matte, body: 0x34373C, bodyShade: 0x1C1E21,
             control: 0x141518, controlText: 0xFFB37A, display: .night,
             backdrop: .init(pattern: .rays, top: 0x5F9E8F, bottom: 0x417A6D), glow: 0xFF7A2E),
        Skin(id: "glide", name: "Glide", style: .pad, shape: .pad, finish: .gloss, body: 0x2C6FB0, bodyShade: 0x153F6B,
             control: 0x10263D, controlText: 0xCFE6FF, display: .azure,
             backdrop: .init(pattern: .dots, top: 0xF0C987, bottom: 0xDDA955)),
        Skin(id: "shuttle", name: "Shuttle", style: .wide, shape: .plug, finish: .gloss, body: 0x2A2C31, bodyShade: 0x121316,
             control: 0xD0D4DA, controlText: 0x24262B, display: .blue,
             backdrop: .init(pattern: .stripes, top: 0x8FA6B5, bottom: 0x647E90)),
        Skin(id: "nugget", name: "Nugget", style: .wide, shape: .nugget, finish: .metal, body: 0x93A7BA, bodyShade: 0x5D7389,
             control: 0x22303D, controlText: 0xE3EDF6, display: .ice,
             backdrop: .init(pattern: .dots, top: 0x8C4A5E, bottom: 0x662F41)),
        // Pocket sticks
        Skin(id: "flint", name: "Flint", style: .wide, shape: .stick, finish: .metal, body: 0xB9BEC5, bodyShade: 0x878D96,
             control: 0x2A2D33, controlText: 0xE8EBEF, display: .blue,
             backdrop: .init(pattern: .plain, top: 0x35507A, bottom: 0x1C2C49)),
        Skin(id: "fizz", name: "Fizz", style: .wide, shape: .stick, finish: .gloss, body: 0xE8552F, bodyShade: 0xB53A19,
             control: 0xFFF1EA, controlText: 0x9A2F12, display: .amber,
             backdrop: .init(pattern: .rays, top: 0x3BA7A0, bottom: 0x2A827C)),
        // Round
        Skin(id: "pebble", name: "Pebble", style: .round, shape: .round, finish: .matte, body: 0x8E9AA3, bodyShade: 0x5F6B74,
             control: 0x3A434A, controlText: 0xE9EEF1, display: .ice,
             backdrop: .init(pattern: .dots, top: 0xE8DDC8, bottom: 0xCFBF9F)),
        Skin(id: "discus", name: "Discus", style: .round, shape: .disc, finish: .metal, body: 0xD3D7DD, bodyShade: 0x9BA2AC,
             control: 0x3C4C7A, controlText: 0xF0F3FA, display: .green,
             backdrop: .init(pattern: .grid, top: 0x5B4A8A, bottom: 0x352A57)),
        Skin(id: "maraca", name: "Maraca", style: .round, shape: .shaker, finish: .gloss, body: 0xF7F4EC, bodyShade: 0xDCD6C6,
             control: 0xD9304F, controlText: 0xFFF3F4, display: .ice,
             backdrop: .init(pattern: .rays, top: 0x3E9FB5, bottom: 0x27798C)),
        Skin(id: "jellybean", name: "Jellybean", style: .round, shape: .bean, finish: .gloss, body: 0xF08CB5, bodyShade: 0xC9558A,
             control: 0xFFF2F7, controlText: 0xA22E63, display: .ice,
             backdrop: .init(pattern: .stripes, top: 0xBFE3CF, bottom: 0x93C7AA)),
        Skin(id: "yolk", name: "Yolk", style: .round, shape: .egg, finish: .gloss, body: 0xFFFDF6, bodyShade: 0xE4DCC8,
             control: 0xF6B21B, controlText: 0x4F3500, display: .amber,
             backdrop: .init(pattern: .grid, top: 0x4C7FA8, bottom: 0x2F5C80)),
        Skin(id: "dice", name: "Dice", style: .odd, shape: .cube, finish: .matte, body: 0x3B8F6B, bodyShade: 0x31805E,
             control: 0xF3EFE4, controlText: 0x1F523C, display: .green,
             backdrop: .init(pattern: .wood, top: 0x7A4A35, bottom: 0x4E2B1D)),
        Skin(id: "wristy", name: "Wristy", style: .odd, shape: .watch, finish: .metal, body: 0x5B6068, bodyShade: 0x2D3036,
             control: 0x1A1C20, controlText: 0xFFC46B, display: .green,
             backdrop: .init(pattern: .plain, top: 0xD9A98A, bottom: 0xB57F60)),
        Skin(id: "whiskers", name: "Whiskers", style: .odd, shape: .cat, finish: .matte, body: 0xF0993E, bodyShade: 0xCB7120,
             control: 0x4A2A12, controlText: 0xFFE2C2, display: .paper,
             backdrop: .init(pattern: .dots, top: 0x5C6FA8, bottom: 0x3E4E82)),
        Skin(id: "prism", name: "Prism", style: .odd, shape: .prism, finish: .metal, body: 0x7A6BC4, bodyShade: 0x3F3483,
             control: 0x1B1638, controlText: 0xE2DCFF, display: .blue,
             backdrop: .init(pattern: .rays, top: 0xF3B1A0, bottom: 0xDE8A78)),
        // Early touchscreens
        Skin(id: "slate", name: "Slate", style: .touch, shape: .touch, finish: .gloss, body: 0x18191B, bodyShade: 0x050506,
             control: 0x1F2023, controlText: 0x9A9DA3, display: .day,
             backdrop: .init(pattern: .plain, top: 0x9FB6C6, bottom: 0x5F7A8E), edge: 0xC4C9D0),
        Skin(id: "glacier", name: "Glacier", style: .touch, shape: .touch, finish: .gloss, body: 0xFAFAF9, bodyShade: 0xE0E1E2,
             control: 0xF0F0EF, controlText: 0x7A7D82, display: .night,
             backdrop: .init(pattern: .rays, top: 0x6FA8C9, bottom: 0x4F87A9), edge: 0xC4C9D0),
        Skin(id: "coral", name: "Coral", style: .touch, shape: .tall, finish: .metal, body: 0xF2705E, bodyShade: 0xCB4A3A,
             control: 0xF7F4F1, controlText: 0xA63526, display: .day,
             backdrop: .init(pattern: .grid, top: 0xBFE0DC, bottom: 0x8FBDB8)),
        Skin(id: "mango", name: "Mango", style: .touch, shape: .tall, finish: .metal, body: 0xF6C22F, bodyShade: 0xD99A12,
             control: 0x2A2417, controlText: 0xFFE08A, display: .night,
             backdrop: .init(pattern: .stripes, top: 0x7A5FB0, bottom: 0x553E87)),
        Skin(id: "obsidian", name: "Obsidian", style: .touch, shape: .slab, finish: .metal, body: 0x34363B, bodyShade: 0x16171A,
             control: 0x5A5E66, controlText: 0xF0F2F5, display: .neon,
             backdrop: .init(pattern: .wood, top: 0xC49A6C, bottom: 0x8A6238)),
        Skin(id: "ripple", name: "Ripple", style: .touch, shape: .chin, finish: .matte, body: 0xEDEFF1, bodyShade: 0xC7CCD1,
             control: 0x23272C, controlText: 0x8DE3D0, display: .azure,
             backdrop: .init(pattern: .dots, top: 0x2F6E73, bottom: 0x1A464B), glow: 0x57E0C4),
        Skin(id: "memo", name: "Memo", style: .touch, shape: .organiser, finish: .metal, body: 0x8C95A6, bodyShade: 0x5F687A,
             control: 0x2C3240, controlText: 0xE4E9F2, display: .paper,
             backdrop: .init(pattern: .wood, top: 0x7D4E32, bottom: 0x4C2C1A)),
        Skin(id: "cinema", name: "Cinema", style: .touch, shape: .cinema, finish: .gloss, body: 0x7D1F2D, bodyShade: 0x450D17,
             control: 0xE9D9B8, controlText: 0x4F1019, display: .night,
             backdrop: .init(pattern: .rays, top: 0xD8B46A, bottom: 0xAE863C)),
        Skin(id: "stamp", name: "Stamp", style: .touch, shape: .stamp, finish: .metal, body: 0x4FA2C7, bodyShade: 0x2B7396,
             control: 0x17485F, controlText: 0xE4F5FC, display: .night,
             backdrop: .init(pattern: .plain, top: 0xE8D9BE, bottom: 0xC6B08A)),
        Skin(id: "porthole", name: "Porthole", style: .touch, shape: .porthole, finish: .metal, body: 0xC99A4B, bodyShade: 0x8D6425,
             control: 0x3A2810, controlText: 0xFFE3AE, display: .azure,
             backdrop: .init(pattern: .stripes, top: 0x2E5C86, bottom: 0x1B3B5B)),
    ]
}

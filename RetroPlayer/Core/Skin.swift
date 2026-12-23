/// How a player looks and which controls it has. Every skin drives the same PlayerModel.
/// Keep these original: inspired by an era, with no real product names, logos or exact replicas.
struct Skin: Equatable, Identifiable, Sendable {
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
        /// A touchscreen with a home button.
        case touch
    }

    enum Finish: Sendable { case matte, gloss, metal }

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
        var showsDisc = false

        var isRound: Bool { corner == 0.5 && aspect == 1 }

        /// Whether the player can stretch over the whole phone without looking wrong.
        var fitsFullScreen: Bool { sideways || aspect < 0.7 }

        /// The largest size that keeps the proportions and leaves some backdrop showing.
        func size(width: Double, height: Double) -> (width: Double, height: Double) {
            let fitted = min(width * scale, width - 20, (height - 16) * aspect)
            return (max(fitted, 0), max(fitted, 0) / aspect)
        }

        static let classic = Shape(controls: .wheel, aspect: 0.6, scale: 0.9, corner: 0.08, screenWidth: 0.84, screenHeight: 0.4)
        static let keys = Shape(controls: .keysAndWheel, aspect: 0.59, scale: 0.9, corner: 0.08, screenWidth: 0.8, screenHeight: 0.35)
        static let mini = Shape(controls: .wheel, aspect: 0.56, scale: 0.8, corner: 0.16, screenWidth: 0.76, screenHeight: 0.35, topInset: 0.1)
        static let slim = Shape(controls: .wheel, aspect: 0.46, scale: 0.72, corner: 0.07, screenWidth: 0.86, screenHeight: 0.42)
        static let squat = Shape(controls: .wheel, aspect: 0.82, scale: 0.94, corner: 0.08, screenWidth: 0.84, screenHeight: 0.42, topInset: 0.06)
        static let pad = Shape(controls: .pad, aspect: 0.58, scale: 0.88, corner: 0.05, screenWidth: 0.88, screenHeight: 0.55, topInset: 0.06)
        static let strip = Shape(controls: .strip, aspect: 0.6, scale: 0.86, corner: 0.09, screenWidth: 0.82, screenHeight: 0.44, topInset: 0.09)
        static let brick = Shape(controls: .brick, aspect: 0.64, scale: 0.86, corner: 0.09, screenWidth: 0.82, screenHeight: 0.36, topInset: 0.09)
        static let stick = Shape(controls: .joystick, aspect: 1.95, scale: 0.96, corner: 0.12, screenWidth: 0.5, screenHeight: 0.74, sideways: true)
        static let halo = Shape(controls: .wheel, aspect: 0.52, scale: 0.8, corner: 0.13, screenWidth: 0.74, screenHeight: 0.43, topInset: 0.1)
        static let card = Shape(controls: .wheel, aspect: 0.62, scale: 0.84, corner: 0.06, screenWidth: 0.8, screenHeight: 0.41, topInset: 0.08)
        static let clip = Shape(controls: .joystick, aspect: 0.66, scale: 0.76, corner: 0.09, screenWidth: 0.78, screenHeight: 0.31, topInset: 0.1)
        static let tablet = Shape(controls: .joystick, aspect: 1.68, scale: 0.9, corner: 0.07, screenWidth: 0.52, screenHeight: 0.74, sideways: true)
        static let round = Shape(controls: .joystick, aspect: 1, scale: 0.96, corner: 0.5, screenWidth: 0.6, screenHeight: 0.36, topInset: 0.12)
        static let disc = Shape(controls: .joystick, aspect: 1, scale: 1, corner: 0.5, screenWidth: 0.6, screenHeight: 0.36, topInset: 0.12, showsDisc: true)
        static let touch = Shape(controls: .touch, aspect: 0.53, scale: 0.92, corner: 0.14, screenWidth: 0.88, screenHeight: 0.75, topInset: 0.17)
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

    static let all: [Skin] = [
        // Scroll wheels
        Skin(id: "pearl", name: "Pearl", shape: .classic, finish: .gloss, body: 0xF6F5F1, bodyShade: 0xD6D4CC,
             control: 0xE4E3DD, controlText: 0x6F6D67, display: .day,
             backdrop: .init(pattern: .plain, top: 0x8FB8C9, bottom: 0x4B7488)),
        Skin(id: "midnight", name: "Midnight", shape: .classic, finish: .metal, body: 0x3A3D45, bodyShade: 0x1B1D22,
             control: 0x121317, controlText: 0xC9CCD4, display: .night,
             backdrop: .init(pattern: .wood, top: 0x8A5A35, bottom: 0x54331C)),
        Skin(id: "encore", name: "Encore", shape: .classic, finish: .gloss, body: 0x1D1D20, bodyShade: 0x0B0B0D,
             control: 0xB3212B, controlText: 0xFFE9E6, display: .day,
             backdrop: .init(pattern: .rays, top: 0xD9A441, bottom: 0xB5762A)),
        Skin(id: "ember", name: "Ember", shape: .keys, finish: .gloss, body: 0xF3F2EE, bodyShade: 0xD2D0C9,
             control: 0xDEDCD5, controlText: 0xB8391B, display: .paper,
             backdrop: .init(pattern: .stripes, top: 0x51606B, bottom: 0x35414A)),
        // Small metal wheels
        Skin(id: "rosette", name: "Rosette", shape: .mini, finish: .metal, body: 0xE79BB4, bodyShade: 0xC26D8A,
             control: 0xF4F1F0, controlText: 0xA84468, display: .paper,
             backdrop: .init(pattern: .dots, top: 0xF7DDE4, bottom: 0xE9BCCB)),
        Skin(id: "limeade", name: "Limeade", shape: .mini, finish: .metal, body: 0xB5CF6B, bodyShade: 0x86A43E,
             control: 0xF3F4EC, controlText: 0x55702A, display: .paper,
             backdrop: .init(pattern: .grid, top: 0x2F5D50, bottom: 0x1D3F37)),
        Skin(id: "lagoon", name: "Lagoon", shape: .mini, finish: .metal, body: 0x7FB6D9, bodyShade: 0x4A85AC,
             control: 0xF0F4F6, controlText: 0x2F6688, display: .paper,
             backdrop: .init(pattern: .stripes, top: 0xF1D9A7, bottom: 0xE0BC78)),
        Skin(id: "honey", name: "Honey", shape: .mini, finish: .metal, body: 0xD9B567, bodyShade: 0xA98538,
             control: 0xF6F2E8, controlText: 0x7F6020, display: .paper,
             backdrop: .init(pattern: .wood, top: 0x5B3A29, bottom: 0x352016)),
        // Tall and thin
        Skin(id: "frost", name: "Frost", shape: .slim, finish: .gloss, body: 0xFBFBFA, bodyShade: 0xDEDFE0,
             control: 0xE6E7E8, controlText: 0x696C70, display: .day,
             backdrop: .init(pattern: .dots, top: 0xE58C6A, bottom: 0xCB6A48)),
        Skin(id: "onyx", name: "Onyx", shape: .slim, finish: .gloss, body: 0x232427, bodyShade: 0x08080A,
             control: 0x36383D, controlText: 0xE0E2E6, display: .day,
             backdrop: .init(pattern: .plain, top: 0xB9BEC6, bottom: 0x7C838E)),
        Skin(id: "plum", name: "Plum", shape: .slim, finish: .metal, body: 0x8D5BB0, bodyShade: 0x5B3379,
             control: 0x1C1622, controlText: 0xE6D8F0, display: .night,
             backdrop: .init(pattern: .rays, top: 0xF2C6D8, bottom: 0xDFA3BE)),
        // Short and wide
        Skin(id: "cobalt", name: "Cobalt", shape: .squat, finish: .metal, body: 0x3F74C4, bodyShade: 0x234A8A,
             control: 0xEEF1F5, controlText: 0x234A8A, display: .day,
             backdrop: .init(pattern: .grid, top: 0xEDEFF2, bottom: 0xCDD4DD)),
        Skin(id: "dime", name: "Dime", shape: .squat, finish: .metal, body: 0xCDD0D4, bodyShade: 0x9DA2A9,
             control: 0xF5F6F7, controlText: 0x62666C, display: .day,
             backdrop: .init(pattern: .plain, top: 0x9B2F3F, bottom: 0x5D1723)),
        // Touch pads
        Skin(id: "cocoa", name: "Cocoa", shape: .pad, finish: .matte, body: 0x5A4032, bodyShade: 0x3B281E,
             control: 0x4A3327, controlText: 0xE9D9CB, display: .night,
             backdrop: .init(pattern: .stripes, top: 0x7F9A6B, bottom: 0x5E7A4C)),
        Skin(id: "fern", name: "Fern", shape: .pad, finish: .matte, body: 0x5F7350, bodyShade: 0x3F5034,
             control: 0x36452D, controlText: 0xF2E3C9, display: .night,
             backdrop: .init(pattern: .wood, top: 0xC49A6C, bottom: 0x94693E)),
        // Touch strips
        Skin(id: "graphite", name: "Graphite", shape: .strip, finish: .matte, body: 0x4A4F57, bodyShade: 0x2A2D33,
             control: 0x1B1D21, controlText: 0xBFE3FF, display: .blue,
             backdrop: .init(pattern: .grid, top: 0x1F6F78, bottom: 0x124349)),
        Skin(id: "marshmallow", name: "Marshmallow", shape: .strip, finish: .gloss, body: 0xF7F3EE, bodyShade: 0xDAD2C8,
             control: 0xE8E1D8, controlText: 0x6B5F52, display: .ice,
             backdrop: .init(pattern: .dots, top: 0x7D8FC7, bottom: 0x596BA6)),
        // Chunky keys
        Skin(id: "brick", name: "Brick", shape: .brick, finish: .matte, body: 0x3E5C76, bodyShade: 0x1D2D44,
             control: 0xD9DDE2, controlText: 0x1D2D44, display: .green,
             backdrop: .init(pattern: .wood, top: 0xB98A5A, bottom: 0x85592F)),
        Skin(id: "trail", name: "Trail", shape: .brick, finish: .matte, body: 0xF0B429, bodyShade: 0xC98A12,
             control: 0x2A2B2E, controlText: 0xF8D77E, display: .paper,
             backdrop: .init(pattern: .stripes, top: 0x46594A, bottom: 0x2E3D32)),
        // Flash-memory players
        Skin(id: "halo", name: "Halo", shape: .halo, finish: .gloss, body: 0x26282C, bodyShade: 0x0C0D0F,
             control: 0x191B1F, controlText: 0xD5DAE2, display: .azure,
             backdrop: .init(pattern: .stripes, top: 0xAEB6C1, bottom: 0x7F8996), glow: 0x3FA9FF),
        Skin(id: "beacon", name: "Beacon", shape: .card, finish: .metal, body: 0x4A2A33, bodyShade: 0x230F15,
             control: 0x1A1114, controlText: 0xF1DDE2, display: .azure,
             backdrop: .init(pattern: .dots, top: 0x6C8A94, bottom: 0x45616B), glow: 0x5BC0FF),
        Skin(id: "snippet", name: "Snippet", shape: .clip, finish: .matte, body: 0x2B2C2F, bodyShade: 0x141517,
             control: 0x3A3C41, controlText: 0xE4E7EB, display: .blue,
             backdrop: .init(pattern: .rays, top: 0xE7B84B, bottom: 0xC98F24), glow: 0x3FA9FF),
        Skin(id: "dash", name: "Dash", shape: .tablet, finish: .gloss, body: 0x303338, bodyShade: 0x111215,
             control: 0xC3C8CF, controlText: 0x2A2D33, display: .azure,
             backdrop: .init(pattern: .wood, top: 0x9A6A42, bottom: 0x684224)),
        // Pocket sticks
        Skin(id: "flint", name: "Flint", shape: .stick, finish: .metal, body: 0xB9BEC5, bodyShade: 0x878D96,
             control: 0x2A2D33, controlText: 0xE8EBEF, display: .blue,
             backdrop: .init(pattern: .plain, top: 0x35507A, bottom: 0x1C2C49)),
        Skin(id: "fizz", name: "Fizz", shape: .stick, finish: .gloss, body: 0xE8552F, bodyShade: 0xB53A19,
             control: 0xFFF1EA, controlText: 0x9A2F12, display: .amber,
             backdrop: .init(pattern: .rays, top: 0x3BA7A0, bottom: 0x2A827C)),
        // Round
        Skin(id: "pebble", name: "Pebble", shape: .round, finish: .matte, body: 0x8E9AA3, bodyShade: 0x5F6B74,
             control: 0x3A434A, controlText: 0xE9EEF1, display: .ice,
             backdrop: .init(pattern: .dots, top: 0xE8DDC8, bottom: 0xCFBF9F)),
        Skin(id: "discus", name: "Discus", shape: .disc, finish: .metal, body: 0xD3D7DD, bodyShade: 0x9BA2AC,
             control: 0x3C4C7A, controlText: 0xF0F3FA, display: .green,
             backdrop: .init(pattern: .grid, top: 0x5B4A8A, bottom: 0x352A57)),
        // Early touchscreens
        Skin(id: "slate", name: "Slate", shape: .touch, finish: .gloss, body: 0x18191B, bodyShade: 0x050506,
             control: 0x1F2023, controlText: 0x9A9DA3, display: .day,
             backdrop: .init(pattern: .plain, top: 0x9FB6C6, bottom: 0x5F7A8E)),
        Skin(id: "glacier", name: "Glacier", shape: .touch, finish: .gloss, body: 0xFAFAF9, bodyShade: 0xE0E1E2,
             control: 0xF0F0EF, controlText: 0x7A7D82, display: .night,
             backdrop: .init(pattern: .rays, top: 0x6FA8C9, bottom: 0x4F87A9)),
    ]
}

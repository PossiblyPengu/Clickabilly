/// How a player looks and which controls it has. Every skin drives the same PlayerModel.
/// Each is modelled on a real player, named in `basis`. Keep the skins' own names original, and leave out logos.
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

    enum Controls: Sendable, Equatable {
        /// A touch ring with four labelled edges (iPod click wheel).
        case wheel
        /// A row of four backlit keys above a plain touch ring (iPod 3G).
        case keysAndWheel
        /// A scroll wheel with Play, Options and the track keys around it, and a Home key beside it.
        case homeWheel
        /// A glowing scroll ring beside a separate Menu/Power key (Sansa e200, Connect).
        case menuWheel
        /// A square touch pad between two keys.
        case pad
        /// A vertical touch strip between two labelled keys (iRiver H10).
        case strip
        /// Creative Zen Micro's touch panel with inline illuminated icons.
        case zenPanel
        /// Rows of chunky separate keys.
        case brick
        /// A small direction pad with a key on either side.
        case joystick
        /// The same, on a square base.
        case keypad
        /// A cross of four keys around Select, with Menu and volume on the side.
        case crossPad
        /// A touchscreen; see TouchKeys for what goes with it.
        case touch
        /// Fuze+ touchpad only, with no physical front keys.
        case fuzePlus
        /// Zune 30's pressable circular D-pad with Back and Play beside it.
        case zuneDpad
        /// Sansa Clip: round four-way ring, centre select and a separate Home key.
        case clipRing
        /// Sansa Clip Zip: square five-way pad and a raised Back key above-left.
        case clipZip
        /// Sansa Clip Sport: six keys in a row below the screen.
        case clipSport
        /// Sansa c200 keypad beside a landscape screen.
        case c200Keys
        /// Sansa Express square pad, Menu key and volume keys.
        case expressKeys
        /// Archos Jukebox: ON and MENU keys with a round four-way disc.
        case archosDisk
        /// Rio PMP300's circular transport pad and side keys.
        case pmp300
        /// iPod shuffle 4G: five-way circular pad and VoiceOver button.
        case shuffle4
        /// MobiBLU cube: right circular cluster and left Menu/Hold keys.
        case cubeCluster
        /// Bang & Olufsen BeoSound 2: GO and four triangle keys with volume keys.
        case beoPad
        /// Philips eXpanium: round keys, ESP and rotary volume wheel.
        case discus
        /// Sansa Shaker: Play button with LED ring and twist rings.
        case shaker
        /// Sony Rolly: two buttons and LED bands.
        case rolly
        /// Casio WMP-1 watch buttons.
        case watchKeys
        /// Creative MuVo TX side keys.
        case muvo
        /// iriver T10 circular dial at one end and side keys.
        case t10
        /// iriver iFP prism NAVI/MENU/VOL ring.
        case ifpRing
        /// Sony Walkman Bean: round volume button and side key.
        case beanKeys
        /// Rio Cali: central joystick with four keys.
        case cali

        /// The click character a player with these controls makes.
        var clickVoice: PlayerModel.KeyClickVoice {
            switch self {
            case .wheel, .keysAndWheel, .homeWheel, .menuWheel: .detent
            case .pad, .strip, .zenPanel, .touch, .fuzePlus: .tap
            case .shaker, .rolly: .tap
            default: .clack
            }
        }

        /// Wheels that turn clockwise for more.
        var turnsClockwise: Bool {
            switch self {
            case .wheel, .keysAndWheel, .homeWheel, .menuWheel: true
            default: false
            }
        }

        /// Controls that step a list with press keys rather than a wheel or slide.
        var isKeyInput: Bool {
            switch self {
            case .wheel, .keysAndWheel, .homeWheel, .menuWheel, .pad, .strip, .zenPanel, .touch, .fuzePlus: false
            default: true
            }
        }
    }

    enum Finish: Sendable { case matte, gloss, metal }

    enum Outline: Sendable { case rounded, egg, bean }

    /// Something that sticks out of the case, or is fixed to it.
    enum Extra: Sendable { case disc, plug, antenna, caps, strap, bumpers, ridge }

    /// The physical buttons of a touchscreen player.
    enum TouchKeys: Sendable {
        /// A round home button with a dot.
        case dot
        /// A round home button with a rounded square glyph (iPod touch).
        case square
        /// A flat home key.
        case bar
        /// A home button inside a lit ring.
        case ring
        /// Back, Home and Play.
        case trio
        /// Palm-style silkscreen, five-way pad and four app keys.
        case palm
        /// Nothing but the screen.
        case none
    }

    /// Keys along the side of a player that is otherwise a touchscreen or pad.
    enum SideKeys: Sendable, Equatable {
        case none
        /// A volume rocker.
        case volume
        /// Cowon D2's − / M / + keys.
        case cowon
        /// Archos 605's right-edge control strip.
        case archos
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
        /// Makes a touch pad circular.
        var roundPad = false
        var outline = Outline.rounded
        var extra: Extra?
        var touchKeys = TouchKeys.dot
        var sideKeys = SideKeys.none
        /// Fraction of the width the display is shifted horizontally (negative moves it left).
        var screenShift = 0.0
        /// Clips the display to a circle, as on a CD player's round LCD.
        var circleScreen = false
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

        static let classic = Shape(controls: .wheel, aspect: 0.59, scale: 0.9, corner: 0.08, screenWidth: 0.83, screenHeight: 0.365, topInset: 0.075)
        static let keys = Shape(controls: .keysAndWheel, aspect: 0.587, scale: 0.9, corner: 0.08, screenWidth: 0.72, screenHeight: 0.32, topInset: 0.075)
        static let mini = Shape(controls: .wheel, aspect: 0.56, scale: 0.8, corner: 0.16, screenWidth: 0.76, screenHeight: 0.34, topInset: 0.1)
        static let nano1 = Shape(controls: .wheel, aspect: 0.461, scale: 0.72, corner: 0.07, screenWidth: 0.74, screenHeight: 0.256, topInset: 0.08, depth: 0.05)
        static let nano4 = Shape(controls: .wheel, aspect: 0.427, scale: 0.74, corner: 0.11, screenWidth: 0.78, screenHeight: 0.45, topInset: 0.07, depth: 0.045)
        static let squat = Shape(controls: .wheel, aspect: 0.749, scale: 0.88, corner: 0.12, screenWidth: 0.78, screenHeight: 0.44, topInset: 0.06)
        static let pad = Shape(controls: .pad, aspect: 0.58, scale: 0.88, corner: 0.05, screenWidth: 0.88, screenHeight: 0.55, topInset: 0.06)
        static let zune4 = Shape(controls: .pad, aspect: 0.452, scale: 0.86, corner: 0.07, screenWidth: 0.86, screenHeight: 0.30, topInset: 0.07, depth: 0.05)
        static let strip = Shape(controls: .strip, aspect: 0.568, scale: 0.85, corner: 0.08, screenWidth: 0.56, screenHeight: 0.318, topInset: 0.08, depth: 0.07)
        static let zen = Shape(controls: .zenPanel, aspect: 0.607, scale: 0.85, corner: 0.14, screenWidth: 0.8, screenHeight: 0.315, topInset: 0.075, depth: 0.1)
        static let brick = Shape(controls: .brick, aspect: 0.64, scale: 0.86, corner: 0.09, screenWidth: 0.82, screenHeight: 0.36, topInset: 0.09, depth: 0.1)
        static let stick = Shape(controls: .t10, aspect: 2.05, scale: 0.94, corner: 0.16, screenWidth: 0.44, screenHeight: 0.64, sideways: true, sideInset: 0.06, depth: 0.1)
        static let muvo = Shape(controls: .muvo, aspect: 0.496, scale: 0.72, corner: 0.15, screenWidth: 0.7, screenHeight: 0.18, topInset: 0.30, depth: 0.08)
        static let halo = Shape(controls: .menuWheel, aspect: 0.484, scale: 0.8, corner: 0.14, screenWidth: 0.67, screenHeight: 0.405, topInset: 0.07)
        static let card = Shape(controls: .homeWheel, aspect: 0.608, scale: 0.84, corner: 0.06, screenWidth: 0.8, screenHeight: 0.39, topInset: 0.075)
        static let chip = Shape(controls: .crossPad, aspect: 0.445, scale: 0.78, corner: 0.1, screenWidth: 0.68, screenHeight: 0.26, topInset: 0.09, depth: 0.09)
        static let clip = Shape(controls: .clipRing, aspect: 0.637, scale: 0.8, corner: 0.14, screenWidth: 0.68, screenHeight: 0.21, topInset: 0.08, sideKeys: .volume, depth: 0.07)
        static let tablet = Shape(controls: .c200Keys, aspect: 2.286, scale: 0.94, corner: 0.07, screenWidth: 0.46, screenHeight: 0.66, sideways: true, sideInset: 0.05, depth: 0.06)
        static let round = Shape(controls: .beoPad, aspect: 1, scale: 0.96, corner: 0.5, screenWidth: 0.52, screenHeight: 0.30, topInset: 0.19, depth: 0.1)
        static let disc = Shape(controls: .discus, aspect: 1, scale: 0.98, corner: 0.5, screenWidth: 0.44, screenHeight: 0.44, topInset: 0.22, extra: .disc, circleScreen: true, depth: 0.08)
        static let zip = Shape(controls: .clipZip, aspect: 0.631, scale: 0.8, corner: 0.13, screenWidth: 0.58, screenHeight: 0.35, topInset: 0.09, sideKeys: .volume, depth: 0.07)
        static let sport = Shape(controls: .clipSport, aspect: 0.64, scale: 0.82, corner: 0.14, screenWidth: 0.72, screenHeight: 0.44, topInset: 0.08, sideKeys: .volume, depth: 0.07)
        static let vista = Shape(controls: .homeWheel, aspect: 0.458, scale: 0.86, corner: 0.06, screenWidth: 0.9, screenHeight: 0.31, topInset: 0.07, sideKeys: .volume)
        static let connect = Shape(controls: .menuWheel, aspect: 0.571, scale: 0.82, corner: 0.1, screenWidth: 0.86, screenHeight: 0.37, topInset: 0.07, depth: 0.09)
        static let fuzePlus = Shape(controls: .fuzePlus, aspect: 0.532, scale: 0.86, corner: 0.08, screenWidth: 0.92, screenHeight: 0.38, topInset: 0.07, depth: 0.07)
        static let plug = Shape(controls: .expressKeys, aspect: 2.3, scale: 0.82, corner: 0.1, screenWidth: 0.44, screenHeight: 0.58, sideways: true, sideInset: 0.07, extra: .plug, depth: 0.065)
        static let shaker = Shape(controls: .shaker, aspect: 0.5, scale: 0.8, corner: 0.5, screenWidth: 0.64, screenHeight: 0.22, topInset: 0.28, extra: .caps, depth: 0.14)
        static let bean = Shape(controls: .beanKeys, aspect: 1.74, scale: 0.92, corner: 0, screenWidth: 0.26, screenHeight: 0.16, sideways: true, sideInset: 0.09, outline: .bean, depth: 0.08)
        static let egg = Shape(controls: .rolly, aspect: 0.68, scale: 0.88, corner: 0, screenWidth: 0.5, screenHeight: 0.22, topInset: 0.22, outline: .egg, depth: 0.14)
        static let cube = Shape(controls: .cubeCluster, aspect: 1, scale: 0.78, corner: 0.05, screenWidth: 0.78, screenHeight: 0.52, topInset: 0.08, depth: 0.24)
        static let watch = Shape(controls: .watchKeys, aspect: 0.91, scale: 0.8, corner: 0.22, screenWidth: 0.64, screenHeight: 0.33, topInset: 0.22, extra: .strap, depth: 0.11)
        static let prism = Shape(controls: .ifpRing, aspect: 0.42, scale: 0.78, corner: 0.12, screenWidth: 0.66, screenHeight: 0.20, topInset: 0.09, extra: .ridge, depth: 0.07)
        static let zune = Shape(controls: .zuneDpad, aspect: 0.545, scale: 0.86, corner: 0.08, screenWidth: 0.84, screenHeight: 0.345, topInset: 0.07, depth: 0.12)
        static let rugged = Shape(controls: .archosDisk, aspect: 0.713, scale: 0.88, corner: 0.06, screenWidth: 0.46, screenHeight: 0.16, topInset: 0.12, extra: .bumpers, screenShift: -0.14, depth: 0.14)
        static let pioneer = Shape(controls: .pmp300, aspect: 0.731, scale: 0.86, corner: 0.07, screenWidth: 0.48, screenHeight: 0.16, topInset: 0.11, depth: 0.1)
        static let badge = Shape(controls: .shuffle4, aspect: 0.918, scale: 0.8, corner: 0.27, screenWidth: 0.76, screenHeight: 0.34, topInset: 0.12, depth: 0.07)
        static let picture = Shape(controls: .touch, aspect: 1.41, scale: 0.95, corner: 0.05, screenWidth: 0.84, screenHeight: 0.82, sideways: true, sideInset: 0.08, touchKeys: .none, depth: 0.07)
        static let cowon = Shape(controls: .touch, aspect: 0.71, scale: 0.86, corner: 0.09, screenWidth: 0.88, screenHeight: 0.47, topInset: 0.07, touchKeys: .none, sideKeys: .cowon, depth: 0.09)
        static let smallTouch = Shape(controls: .touch, aspect: 0.52, scale: 0.78, corner: 0.13, screenWidth: 0.78, screenHeight: 0.70, topInset: 0.08, touchKeys: .square, depth: 0.05)
        static let touch = Shape(controls: .touch, aspect: 0.531, scale: 0.88, corner: 0.16, screenWidth: 0.83, screenHeight: 0.665, topInset: 0.10, touchKeys: .square, sideKeys: .volume, depth: 0.05)
        static let touch1 = Shape(controls: .touch, aspect: 0.562, scale: 0.88, corner: 0.17, screenWidth: 0.80, screenHeight: 0.67, topInset: 0.11, touchKeys: .square, depth: 0.055)
        static let tall = Shape(controls: .touch, aspect: 0.475, scale: 0.85, corner: 0.13, screenWidth: 0.93, screenHeight: 0.80, topInset: 0.10, touchKeys: .square, sideKeys: .volume, depth: 0.045)
        static let slab = Shape(controls: .touch, aspect: 0.516, scale: 0.88, corner: 0.04, screenWidth: 0.79, screenHeight: 0.715, topInset: 0.05, touchKeys: .none, sideKeys: .volume, depth: 0.06)
        static let organiser = Shape(controls: .touch, aspect: 0.649, scale: 0.86, corner: 0.08, screenWidth: 0.72, screenHeight: 0.467, topInset: 0.08, touchKeys: .palm, depth: 0.08)
        static let cinema = Shape(controls: .touch, aspect: 1.488, scale: 0.94, corner: 0.05, screenWidth: 0.82, screenHeight: 0.74, sideways: true, sideInset: 0.035, touchKeys: .none, sideKeys: .archos, depth: 0.05)
        static let stamp = Shape(controls: .touch, aspect: 0.915, scale: 0.76, corner: 0.22, screenWidth: 0.83, screenHeight: 0.76, topInset: 0.08, touchKeys: .none, depth: 0.1)
        static let cali = Shape(controls: .cali, aspect: 0.962, scale: 0.78, corner: 0.2, screenWidth: 0.52, screenHeight: 0.26, topInset: 0.13, depth: 0.13)
    }

    /// Whatever the player is lying on.
    struct Backdrop: Equatable, Sendable {
        enum Pattern: Sendable { case plain, stripes, dots, grid, wood, rays, marble, concrete, cork, leather, denim, steel, gingham }
        var pattern: Pattern
        var top: UInt32
        var bottom: UInt32
    }

    /// Colours of the display, as 0xRRGGBB.
    struct Display: Equatable, Sendable {
        /// How the firmware's screen was laid out.
        enum Style: Equatable, Sendable {
            case standard
            /// iPod 2007–2008 split pane: list on the left, preview on the right.
            case split
            /// Two-colour OLED: a status line in `accent` over a main colour.
            case dual
            /// Zune HD's Metro type on black.
            case metro
            /// Zune 30/4's lowercase twist menu.
            case twist
            /// iOS-like status bar, back button and rounded lists.
            case ios
            /// SanDisk Sansa colour menus, blue headers and glossy rows.
            case sansa
            /// Sansa Fuze+ horizontal tile carousel.
            case tiles
            /// Character LCD: plain monospaced text, reversed selection.
            case char
            /// One-line or segmented indicator display.
            case line
            /// A minimal virtual display for players that had no screen.
            case virtual
        }

        var back: UInt32
        var text: UInt32
        var highlight: UInt32
        var highlightText: UInt32
        /// One-colour LCD: fixed-width type and tinted artwork.
        var monochrome = false
        var style = Style.standard
        /// Second ink colour, for two-colour OLEDs and status accents.
        var accent: UInt32?

        static let day = Display(back: 0xFAFBFC, text: 0x15171A, highlight: 0x2468B4, highlightText: 0xFFFFFF)
        static let night = Display(back: 0x0B0C0F, text: 0xEDEFF3, highlight: 0xE2703A, highlightText: 0x14100D)
        static let azure = Display(back: 0x081A33, text: 0xEAF3FF, highlight: 0x66B8FF, highlightText: 0x06152B)
        static let neon = Display(back: 0x000000, text: 0xF7F7F9, highlight: 0xFF5FA2, highlightText: 0x1E000E)
        static let green = lcd(0xA9B889, 0x1E2616)
        static let paper = lcd(0xC9CDC4, 0x22262A)
        static let ice = lcd(0x9CCBE8, 0x0D2436)
        static let amber = lcd(0x1C1206, 0xFFA630)
        static let blue = lcd(0x07142E, 0x7CC4FF)

        // Real-device presentation modes.
        static let split = Display(back: 0xF6F5F0, text: 0x17181B, highlight: 0x2468B4, highlightText: 0xFFFFFF, style: .split)
        static let iosLight = Display(back: 0xF4F4F6, text: 0x15171A, highlight: 0x2468B4, highlightText: 0xFFFFFF, style: .ios)
        static let iosDark = Display(back: 0x0B0C0F, text: 0xEDEFF3, highlight: 0x66B8FF, highlightText: 0x06152B, style: .ios)
        static let twist = Display(back: 0x000000, text: 0xECECEE, highlight: 0xE2703A, highlightText: 0x050505, style: .twist)
        static let metro = Display(back: 0x000000, text: 0xFFFFFF, highlight: 0xFFFFFF, highlightText: 0x000000, style: .metro)
        static let sansa = Display(back: 0x0A2347, text: 0xEAF4FF, highlight: 0x2E9BEF, highlightText: 0x041220, style: .sansa, accent: 0x61C8FF)
        static let sansaLight = Display(back: 0xF4F5F7, text: 0x15171A, highlight: 0x2E9BEF, highlightText: 0x041220, style: .sansa, accent: 0x2E9BEF)
        static let fuzeTiles = Display(back: 0x0A2347, text: 0xEAF4FF, highlight: 0x2E9BEF, highlightText: 0x041220, style: .tiles, accent: 0x61C8FF)
        static let clipDual = Display(back: 0x05070A, text: 0x5FD0EE, highlight: 0x5FD0EE, highlightText: 0x051018, monochrome: true, style: .dual, accent: 0xF2D24B)
        static let expressDual = Display(back: 0x05070A, text: 0x63C7F0, highlight: 0x63C7F0, highlightText: 0x051018, monochrome: true, style: .dual, accent: 0xF08A36)
        static let disc = Display(back: 0x9FB8CC, text: 0x12202E, highlight: 0x12202E, highlightText: 0x9FB8CC, monochrome: true, style: .line)
        static let bean = Display(back: 0x02060E, text: 0x58C8FF, highlight: 0x58C8FF, highlightText: 0x02060E, monochrome: true, style: .line)
        static let virtualMono = Display(back: 0x0B0C0F, text: 0xE8ECEF, highlight: 0x4CD0FF, highlightText: 0x04121B, monochrome: true, style: .virtual, accent: 0x4CD0FF)
        static let virtualBlue = Display(back: 0x05060A, text: 0xE6ECFF, highlight: 0x7A8CFF, highlightText: 0x05060A, style: .virtual, accent: 0x7A8CFF)
        static let oled = Display(back: 0x02050A, text: 0xDFF4FF, highlight: 0x45C4FF, highlightText: 0x03070D)
        static let warm = lcd(0xF2EFE8, 0x25262A)

        static func lcd(_ back: UInt32, _ text: UInt32, style: Style = .standard) -> Display {
            Display(back: back, text: text, highlight: text, highlightText: back, monochrome: true, style: style)
        }

        /// The same palette with a different presentation.
        static func themed(_ base: Display, _ style: Style, accent: UInt32? = nil) -> Display {
            var display = base
            display.style = style
            if let accent { display.accent = accent }
            return display
        }
    }

    /// Another colour the real player was sold in. Whatever is left out stays as on the first one.
    struct Paint: Equatable, Sendable {
        var name: String
        var body: UInt32
        var control: UInt32?
        var controlText: UInt32?
        var edge: UInt32?
        var backdrop: Backdrop?

        init(_ name: String, _ body: UInt32, control: UInt32? = nil, text: UInt32? = nil, edge: UInt32? = nil, on backdrop: Backdrop? = nil) {
            self.name = name
            self.body = body
            self.control = control
            controlText = text
            self.edge = edge
            self.backdrop = backdrop
        }

        /// The darker end of the case's shading.
        var shade: UInt32 {
            let bright = body >> 16 & 0xFF > 0xD0 && body >> 8 & 0xFF > 0xD0 && body & 0xFF > 0xD0
            return [16, 8, 0].reduce(0) { $0 | UInt32(Double(body >> $1 & 0xFF) * (bright ? 0.88 : 0.68)) << $1 }
        }
    }

    var id: String
    var name: String
    /// The real player it is modelled on.
    var basis: String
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
    /// Name of the colour it has now. Nil if the real player only came in one.
    var colour: String?
    var paints: [Paint] = []

    /// Every colour it comes in, or just itself.
    var colours: [Skin] {
        guard let first = Skin.all.first(where: { $0.id == id }) else { return [self] }
        return [first] + first.paints.map { paint in
            var skin = first
            skin.colour = paint.name
            skin.body = paint.body
            skin.bodyShade = paint.shade
            skin.control = paint.control ?? first.control
            skin.controlText = paint.controlText ?? first.controlText
            skin.edge = paint.edge ?? first.edge
            skin.backdrop = paint.backdrop ?? first.backdrop
            return skin
        }
    }

    /// What tells its colours apart: the case, or the rim or keys where the front is always the same.
    var swatch: UInt32 {
        let all = colours
        if Set(all.map(\.body)).count == all.count { return body }
        return Set(all.map(\.edge)).count == all.count ? edge ?? body : control
    }

    /// Identifies a player and its colour, such as "sorbet/green". Used for saving.
    var key: String {
        guard let colour, colour != Skin.all.first(where: { $0.id == id })?.colour else { return id }
        return id + "/" + colour.lowercased().split(separator: " ").joined(separator: "-")
    }

    static func find(_ key: String) -> Skin? {
        // Players that used to be listed once per colour.
        let old = ["rosette": "sorbet", "limeade": "sorbet/green", "lagoon": "sorbet/blue", "honey": "sorbet/gold",
                   "frost": "sliver", "onyx": "sliver/black", "cobalt": "locket", "dime": "locket/silver",
                   "coral": "reef", "mango": "reef/yellow", "midnight": "marathon", "plum": "ribbon", "cocoa": "campfire",
                   "fern": "duet", "graphite": "groove", "obsidian": "facet", "glacier": "summit"]
        let key = old[key] ?? key
        let id = String(key.prefix { $0 != "/" })
        return all.first { $0.id == id }?.colours.first { $0.key == key }
    }

    static let all: [Skin] = [
        // Scroll wheels
        Skin(id: "pearl", name: "Pearl", basis: "iPod, 5th generation (2005)", style: .classic, shape: .classic, finish: .gloss, body: 0xF6F5F1, bodyShade: 0xD6D4CC,
             control: 0xE4E3DD, controlText: 0x6F6D67, display: .day,
             backdrop: .init(pattern: .plain, top: 0x8FB8C9, bottom: 0x4B7488), edge: 0xC4C9D0,
             colour: "White", paints: [
                 Paint("Black", 0x232427, control: 0x36383D, text: 0xE0E2E6),
             ]),
        Skin(id: "marathon", name: "Marathon", basis: "iPod classic (2007)", style: .classic, shape: .classic, finish: .metal, body: 0x3A3D45, bodyShade: 0x1B1D22,
             control: 0x121317, controlText: 0xC9CCD4, display: .split,
             backdrop: .init(pattern: .wood, top: 0x8A5A35, bottom: 0x54331C), edge: 0xC4C9D0,
             colour: "Black", paints: [
                 Paint("Silver", 0xCDD0D4, control: 0x17181B, text: 0xE8EAED),
             ]),
        Skin(id: "encore", name: "Encore", basis: "iPod U2 Special Edition", style: .classic, shape: .classic, finish: .gloss, body: 0x1D1D20, bodyShade: 0x0B0B0D,
             control: 0xB3212B, controlText: 0xFFE9E6, display: .day,
             backdrop: .init(pattern: .rays, top: 0xD9A441, bottom: 0xB5762A), edge: 0xC4C9D0),
        Skin(id: "ember", name: "Ember", basis: "iPod, 3rd generation (2003)", style: .classic, shape: .keys, finish: .gloss, body: 0xF3F2EE, bodyShade: 0xD2D0C9,
             control: 0xDEDCD5, controlText: 0xB8391B, display: .paper,
             backdrop: .init(pattern: .stripes, top: 0x51606B, bottom: 0x35414A), edge: 0xC4C9D0),
        // Small metal wheels
        Skin(id: "sorbet", name: "Sorbet", basis: "iPod mini (2004)", style: .mini, shape: .mini, finish: .metal, body: 0xE79BB4, bodyShade: 0xC26D8A,
             control: 0xF4F1F0, controlText: 0xA84468, display: .paper,
             backdrop: .init(pattern: .dots, top: 0xF7DDE4, bottom: 0xE9BCCB),
             colour: "Pink", paints: [
                 Paint("Green", 0xB5CF6B, control: 0xF3F4EC, text: 0x55702A, on: .init(pattern: .grid, top: 0x2F5D50, bottom: 0x1D3F37)),
                 Paint("Blue", 0x7FB6D9, control: 0xF0F4F6, text: 0x2F6688, on: .init(pattern: .stripes, top: 0xF1D9A7, bottom: 0xE0BC78)),
                 Paint("Gold", 0xD9B567, control: 0xF6F2E8, text: 0x7F6020, on: .init(pattern: .wood, top: 0x5B3A29, bottom: 0x352016)),
                 Paint("Silver", 0xD0D3D7, control: 0xF4F4F5, text: 0x5F646B, on: .init(pattern: .plain, top: 0x35507A, bottom: 0x1C2C49)),
             ]),
        // Tall and thin
        Skin(id: "sliver", name: "Sliver", basis: "iPod nano, 1st generation (2005)", style: .mini, shape: .nano1, finish: .gloss, body: 0xFBFBFA, bodyShade: 0xDEDFE0,
             control: 0xE6E7E8, controlText: 0x696C70, display: .day,
             backdrop: .init(pattern: .dots, top: 0xE58C6A, bottom: 0xCB6A48), edge: 0xC4C9D0,
             colour: "White", paints: [
                 Paint("Black", 0x232427, control: 0x36383D, text: 0xE0E2E6, on: .init(pattern: .plain, top: 0xB9BEC6, bottom: 0x7C838E)),
             ]),
        Skin(id: "ribbon", name: "Ribbon", basis: "iPod nano, 4th generation (2008)", style: .mini, shape: .nano4, finish: .metal, body: 0x8D5BB0, bodyShade: 0x5B3379,
             control: 0xF4F4F5, controlText: 0x6A6D73, display: .split,
             backdrop: .init(pattern: .rays, top: 0xF2C6D8, bottom: 0xDFA3BE),
             colour: "Purple", paints: [
                 Paint("Silver", 0xD0D3D7, on: .init(pattern: .plain, top: 0x35507A, bottom: 0x1C2C49)),
                 Paint("Black", 0x2C2D31, control: 0x141518, text: 0xE6E8EC),
                 Paint("Blue", 0x3C8FCB),
                 Paint("Green", 0x7DB843),
                 Paint("Yellow", 0xF0CB32),
                 Paint("Orange", 0xEE8433),
                 Paint("Pink", 0xE4568F, on: .init(pattern: .rays, top: 0x5F9E8F, bottom: 0x417A6D)),
                 Paint("Red", 0xC8202F),
             ]),
        // Short and wide
        Skin(id: "locket", name: "Locket", basis: "iPod nano, 3rd generation (2007)", style: .classic, shape: .squat, finish: .metal, body: 0x79AFCB, bodyShade: 0x4A86A6,
             control: 0xEEF1F5, controlText: 0x35677F, display: .split,
             backdrop: .init(pattern: .grid, top: 0xEDEFF2, bottom: 0xCDD4DD),
             colour: "Blue", paints: [
                 Paint("Silver", 0xCDD0D4, control: 0xF5F6F7, text: 0x62666C, on: .init(pattern: .plain, top: 0x9B2F3F, bottom: 0x5D1723)),
                 Paint("Black", 0x2C2D31, control: 0x141518, text: 0xE6E8EC),
                 Paint("Green", 0x9CCB9A, control: 0xF4F4F5, text: 0x4B7A49),
                 Paint("Pink", 0xE7A8BD, control: 0xF4F4F5, text: 0x7A2A48),
                 Paint("Red", 0xB8202F, control: 0xF4F4F5, text: 0x8E1A26),
             ]),
        // Touch pads
        Skin(id: "campfire", name: "Campfire", basis: "Zune 30 (2006)", style: .pad, shape: .zune, finish: .matte, body: 0x5A4032, bodyShade: 0x3B281E,
             control: 0x4A3327, controlText: 0xE9D9CB, display: .twist,
             backdrop: .init(pattern: .stripes, top: 0x7F9A6B, bottom: 0x5E7A4C),
             colour: "Brown", paints: [
                 Paint("Black", 0x26272A, control: 0x1A1B1D, text: 0xE0E2E6),
                 Paint("White", 0xF4F3EF, control: 0xE2E1DC, text: 0x5F5D58),
                 Paint("Pink", 0xEC8FB5, control: 0xDD779F, text: 0x4A1129),
                 Paint("Red", 0xD23A44, control: 0xB62C36, text: 0xFFE9E6),
             ]),
        Skin(id: "duet", name: "Duet", basis: "Zune 4 (2007)", style: .pad, shape: .zune4, finish: .matte, body: 0x5F7350, bodyShade: 0x3F5034,
             control: 0x36452D, controlText: 0xF2E3C9, display: .twist,
             backdrop: .init(pattern: .wood, top: 0xC49A6C, bottom: 0x94693E),
             colour: "Green", paints: [
                 Paint("Black", 0x242528, control: 0x17181A, text: 0xE0E2E6),
                 Paint("Pink", 0xE680A8, control: 0xCF6690, text: 0x3F0E24, on: .init(pattern: .rays, top: 0x5F9E8F, bottom: 0x417A6D)),
                 Paint("Red", 0xB8232F, control: 0x931924, text: 0xFFE9E6),
                 Paint("Blue", 0x2D6DA8, control: 0x1D4A7A, text: 0xE5F0FF),
             ]),
        // Touch strips
        Skin(id: "groove", name: "Groove", basis: "iriver H10 (2005)", style: .pad, shape: .strip, finish: .matte, body: 0x4A4F57, bodyShade: 0x2A2D33,
             control: 0x1B1D21, controlText: 0xBFE3FF, display: .azure,
             backdrop: .init(pattern: .grid, top: 0x1F6F78, bottom: 0x124349),
             colour: "Grey", paints: [
                 Paint("Blue", 0x2B4A80, on: .init(pattern: .plain, top: 0xE8D9BE, bottom: 0xC6B08A)),
                 Paint("Red", 0xA82A35),
                 Paint("Silver", 0xC9CDD2),
             ]),
        Skin(id: "marshmallow", name: "Marshmallow", basis: "Creative Zen Micro (2004)", style: .pad, shape: .zen, finish: .gloss, body: 0xF7F3EE, bodyShade: 0xDAD2C8,
             control: 0xE8E1D8, controlText: 0x6B5F52, display: .warm,
             backdrop: .init(pattern: .dots, top: 0x7D8FC7, bottom: 0x596BA6),
             colour: "White", paints: [
                 Paint("Black", 0x232427, control: 0x36383D, text: 0xE0E2E6),
                 Paint("Silver", 0xC4C8CE, control: 0xDDE0E4, text: 0x555A61),
                 Paint("Light Blue", 0x8CC4E6, control: 0xB6DBF0, text: 0x24506B, on: .init(pattern: .plain, top: 0xE8D9BE, bottom: 0xC6B08A)),
                 Paint("Dark Blue", 0x274B93, control: 0x3B62AE, text: 0xE8F0FF, on: .init(pattern: .plain, top: 0xE8D9BE, bottom: 0xC6B08A)),
                 Paint("Red", 0xC62B36, control: 0xDB4650, text: 0xFFFFFF),
                 Paint("Orange", 0xF08A2C, control: 0xF8A450, text: 0x5A2C00),
                 Paint("Green", 0x9AC93C, control: 0xB4DB62, text: 0x35500A),
                 Paint("Purple", 0x7A4AA5, control: 0x9465BE, text: 0xFFFFFF, on: .init(pattern: .plain, top: 0xE8D9BE, bottom: 0xC6B08A)),
                 Paint("Pink", 0xF09CBC, control: 0xF7BBD1, text: 0x7C2A4C),
             ]),
        // Chunky keys
        Skin(id: "brick", name: "Brick", basis: "Archos Jukebox 6000 (2000)", style: .keys, shape: .rugged, finish: .metal, body: 0xAEB6BF, bodyShade: 0x7F8892,
             control: 0x2B4E8C, controlText: 0xEAF0FA, display: .themed(.green, .char),
             backdrop: .init(pattern: .wood, top: 0xB98A5A, bottom: 0x85592F)),
        Skin(id: "trail", name: "Trail", basis: "Rio Cali (2003)", style: .keys, shape: .cali, finish: .matte, body: 0x2B2D2C, bodyShade: 0x151716,
             control: 0x7DBB3C, controlText: 0x16240A, display: .ice,
             backdrop: .init(pattern: .stripes, top: 0x46594A, bottom: 0x2E3D32)),
        Skin(id: "origin", name: "Origin", basis: "Diamond Rio PMP300 (1998)", style: .keys, shape: .pioneer, finish: .matte, body: 0x2A2B2D, bodyShade: 0x141516,
             control: 0xC5C9CE, controlText: 0x2A2C30, display: .themed(.paper, .char),
             backdrop: .init(pattern: .grid, top: 0xB3423A, bottom: 0x7E2822),
             colour: "Black", paints: [
                 Paint("Teal", 0x2A9C9C),
             ]),
        Skin(id: "lapel", name: "Lapel", basis: "iPod shuffle, 4th generation (2010)", style: .keys, shape: .badge, finish: .metal, body: 0xE57FA6, bodyShade: 0xBC4F7B,
             control: 0xF6F6F5, controlText: 0x5B5E63, display: .virtualMono,
             backdrop: .init(pattern: .stripes, top: 0x5E7487, bottom: 0x3C4F60),
             colour: "Pink", paints: [
                 Paint("Silver", 0xD0D3D7),
                 Paint("Blue", 0x4B9BD0, on: .init(pattern: .plain, top: 0xE8D9BE, bottom: 0xC6B08A)),
                 Paint("Green", 0x8CC152),
                 Paint("Orange", 0xF08A3C),
                 Paint("Purple", 0x9A7CC0),
                 Paint("Yellow", 0xF0D040),
                 Paint("Slate", 0x3A3C41, control: 0x17181A, text: 0xE6E8EC, on: .init(pattern: .plain, top: 0xE8D9BE, bottom: 0xC6B08A)),
                 Paint("Red", 0xCB2333),
             ]),
        // Flash-memory players
        Skin(id: "halo", name: "Halo", basis: "SanDisk Sansa e200 (2006)", style: .mini, shape: .halo, finish: .gloss, body: 0x26282C, bodyShade: 0x0C0D0F,
             control: 0x191B1F, controlText: 0xD5DAE2, display: .sansa,
             backdrop: .init(pattern: .stripes, top: 0xAEB6C1, bottom: 0x7F8996), glow: 0x3FA9FF),
        Skin(id: "beacon", name: "Beacon", basis: "SanDisk Sansa Fuze (2008)", style: .classic, shape: .card, finish: .metal, body: 0x2D2F34, bodyShade: 0x141517,
             control: 0x17181B, controlText: 0xE4E7EB, display: .sansa,
             backdrop: .init(pattern: .dots, top: 0x6C8A94, bottom: 0x45616B), glow: 0x5BC0FF,
             colour: "Black", paints: [
                 Paint("Red", 0xA82331),
                 Paint("Blue", 0x2C5FA8, on: .init(pattern: .plain, top: 0xE8D9BE, bottom: 0xC6B08A)),
                 Paint("Pink", 0xE0709C),
                 Paint("Silver", 0xC4C8CE, on: .init(pattern: .plain, top: 0x9B2F3F, bottom: 0x5D1723)),
                 Paint("White", 0xF2F2F0, control: 0xE3E3DF, text: 0x2E3135, on: .init(pattern: .plain, top: 0x35507A, bottom: 0x1C2C49)),
             ]),
        Skin(id: "snippet", name: "Snippet", basis: "SanDisk Sansa Clip (2007)", style: .keys, shape: .clip, finish: .matte, body: 0x2B2C2F, bodyShade: 0x141517,
             control: 0x3A3C41, controlText: 0xE4E7EB, display: .clipDual,
             backdrop: .init(pattern: .rays, top: 0xE7B84B, bottom: 0xC98F24), glow: 0x3FA9FF,
             colour: "Black", paints: [
                 Paint("Red", 0xC0222F, control: 0x96151F, text: 0xFFFFFF),
                 Paint("Pink", 0xE8609A, control: 0xC23F76, text: 0xFFFFFF),
                 Paint("Blue", 0x74B8DE, control: 0x2F6C92, text: 0xFFFFFF),
                 Paint("Silver", 0xC4C8CE, control: 0x54585F, text: 0xFFFFFF, on: .init(pattern: .plain, top: 0x35507A, bottom: 0x1C2C49)),
             ]),
        Skin(id: "dash", name: "Dash", basis: "SanDisk Sansa c200 (2006)", style: .wide, shape: .tablet, finish: .gloss, body: 0x303338, bodyShade: 0x111215,
             control: 0xC3C8CF, controlText: 0x2A2D33, display: .sansa,
             backdrop: .init(pattern: .wood, top: 0x9A6A42, bottom: 0x684224),
             colour: "Black", paints: [
                 Paint("Red", 0xB82330),
                 Paint("Pink", 0xE884AC),
                 Paint("Blue", 0x3A78B8),
             ]),
        Skin(id: "zipper", name: "Zipper", basis: "SanDisk Clip Zip (2011)", style: .keys, shape: .zip, finish: .gloss, body: 0xC02637, bodyShade: 0x7C1220,
             control: 0x1E1F22, controlText: 0xF0F1F3, display: .sansaLight,
             backdrop: .init(pattern: .grid, top: 0xDADFE5, bottom: 0xB4BCC7),
             colour: "Red", paints: [
                 Paint("Black", 0x2B2C2F),
                 Paint("Grey", 0x767B83, on: .init(pattern: .plain, top: 0x9B2F3F, bottom: 0x5D1723)),
                 Paint("Purple", 0x6D459C),
                 Paint("Blue", 0x2A6FB5),
                 Paint("Orange", 0xEE7A28),
                 Paint("White", 0xF4F4F2, on: .init(pattern: .plain, top: 0x35507A, bottom: 0x1C2C49)),
                 Paint("Lime", 0x9BCB3A, on: .init(pattern: .plain, top: 0x46594A, bottom: 0x2E3D32)),
                 Paint("Teal", 0x2E9C9C, on: .init(pattern: .plain, top: 0xE8D9BE, bottom: 0xC6B08A)),
             ]),
        Skin(id: "sprint", name: "Sprint", basis: "SanDisk Clip Sport (2014)", style: .keys, shape: .sport, finish: .matte, body: 0x2A2C30, bodyShade: 0x17181B,
             control: 0xB6E03A, controlText: 0x26300A, display: .sansaLight,
             backdrop: .init(pattern: .stripes, top: 0xC4502E, bottom: 0x9C3719), edge: 0xB6E03A,
             colour: "Lime", paints: [
                 Paint("Black", 0x2A2C30, control: 0x4A4D53, text: 0xF0F2F5, edge: 0x4A4D53),
                 Paint("Red", 0x2A2C30, control: 0xD62F3A, text: 0xFFFFFF, edge: 0xD62F3A, on: .init(pattern: .plain, top: 0xB9BEC6, bottom: 0x7C838E)),
                 Paint("Yellow", 0x2A2C30, control: 0xF4D22E, text: 0x3A3000, edge: 0xF4D22E),
                 Paint("Blue", 0x2A2C30, control: 0x2F86CF, text: 0xFFFFFF, edge: 0x2F86CF),
                 Paint("Pink", 0x2A2C30, control: 0xF07AAA, text: 0x3F0E24, edge: 0xF07AAA),
             ]),
        Skin(id: "vista", name: "Vista", basis: "SanDisk Sansa View (2007)", style: .classic, shape: .vista, finish: .gloss, body: 0x1E2023, bodyShade: 0x08090A,
             control: 0x26292E, controlText: 0xDDE2E8, display: .sansa,
             backdrop: .init(pattern: .wood, top: 0xA98263, bottom: 0x75543A), glow: 0xF2F6FF, edge: 0xC4C9D0),
        Skin(id: "relay", name: "Relay", basis: "SanDisk Sansa Connect (2007)", style: .classic, shape: .connect, finish: .matte, body: 0x34373C, bodyShade: 0x1C1E21,
             control: 0x141518, controlText: 0xFFB37A, display: .sansa,
             backdrop: .init(pattern: .rays, top: 0x5F9E8F, bottom: 0x417A6D), glow: 0xFF7A2E),
        Skin(id: "glide", name: "Glide", basis: "SanDisk Sansa Fuze+ (2010)", style: .pad, shape: .fuzePlus, finish: .gloss, body: 0x2C6FB0, bodyShade: 0x153F6B,
             control: 0x10263D, controlText: 0xCFE6FF, display: .fuzeTiles,
             backdrop: .init(pattern: .dots, top: 0xF0C987, bottom: 0xDDA955),
             colour: "Blue", paints: [
                 Paint("Black", 0x26282C, control: 0x141518, text: 0xE0E2E6),
                 Paint("Purple", 0x633A8C, control: 0x3C1F59, text: 0xEBDDF8),
                 Paint("Red", 0xBC2230, control: 0x7E131E, text: 0xFFE9E6),
                 Paint("White", 0xF4F4F2, control: 0xDEDFE0, text: 0x55585E, on: .init(pattern: .plain, top: 0x35507A, bottom: 0x1C2C49)),
             ]),
        Skin(id: "shuttle", name: "Shuttle", basis: "SanDisk Sansa Express (2007)", style: .wide, shape: .plug, finish: .gloss, body: 0x2A2C31, bodyShade: 0x121316,
             control: 0xD0D4DA, controlText: 0x24262B, display: .expressDual,
             backdrop: .init(pattern: .stripes, top: 0x8FA6B5, bottom: 0x647E90)),
        Skin(id: "nugget", name: "Nugget", basis: "SanDisk Sansa m200 (2005)", style: .keys, shape: .chip, finish: .metal, body: 0x93A7BA, bodyShade: 0x5D7389,
             control: 0x22303D, controlText: 0xE3EDF6, display: .ice,
             backdrop: .init(pattern: .dots, top: 0x8C4A5E, bottom: 0x662F41),
             colour: "Slate Blue", paints: [
                 Paint("Blue", 0x3370B5),
                 Paint("Silver", 0xCDD0D4),
                 Paint("Black", 0x2B2C2F, control: 0x4A4D53, text: 0xF0F2F5, on: .init(pattern: .plain, top: 0xE8D9BE, bottom: 0xC6B08A)),
             ]),
        Skin(id: "chip", name: "Chip", basis: "SanDisk Sansa m250 (2005)", style: .keys, shape: .chip, finish: .metal, body: 0xB9BEC5, bodyShade: 0x878D95,
             control: 0xC5C9CE, controlText: 0x26292E, display: .ice,
             backdrop: .init(pattern: .grid, top: 0x4E7B74, bottom: 0x2D514C)),
        // Pocket sticks
        Skin(id: "flint", name: "Flint", basis: "Creative MuVo TX (2004)", style: .keys, shape: .muvo, finish: .matte, body: 0x2E3033, bodyShade: 0x17181A,
             control: 0x191B1F, controlText: 0xE8EBEF, display: .themed(.paper, .line),
             backdrop: .init(pattern: .plain, top: 0x35507A, bottom: 0x1C2C49),
             colour: "Black", paints: [
                 Paint("White", 0xE9EBEA, control: 0x2A2C30, text: 0xF0F2F5, on: .init(pattern: .stripes, top: 0x51606B, bottom: 0x35414A)),
             ]),
        Skin(id: "fizz", name: "Fizz", basis: "iriver T10 (2005)", style: .wide, shape: .stick, finish: .gloss, body: 0xF6A328, bodyShade: 0xCB7D12,
             control: 0xFFF6E6, controlText: 0x8A5200, display: .azure,
             backdrop: .init(pattern: .rays, top: 0x3BA7A0, bottom: 0x2A827C),
             colour: "Orange Yellow", paints: [
                 Paint("Cherry Red", 0xC4213A, control: 0xFFF0F2, text: 0x93162A),
                 Paint("Lime Green", 0x9CCB3A, control: 0xF7FCE9, text: 0x4F6E12, on: .init(pattern: .plain, top: 0x9B2F3F, bottom: 0x5D1723)),
             ]),
        // Round
        Skin(id: "pebble", name: "Pebble", basis: "Bang & Olufsen BeoSound 2 (2002)", style: .round, shape: .round, finish: .metal, body: 0xD9DCE0, bodyShade: 0x9BA1A8,
             control: 0xC3C8CE, controlText: 0x3B4046, display: .virtualMono,
             backdrop: .init(pattern: .dots, top: 0xE8DDC8, bottom: 0xCFBF9F)),
        Skin(id: "discus", name: "Discus", basis: "Philips eXpanium (2000)", style: .round, shape: .disc, finish: .metal, body: 0xD3D7DD, bodyShade: 0x9BA2AC,
             control: 0x3C4C7A, controlText: 0xF0F3FA, display: .disc,
             backdrop: .init(pattern: .grid, top: 0x5B4A8A, bottom: 0x352A57)),
        Skin(id: "maraca", name: "Maraca", basis: "SanDisk Sansa Shaker (2007)", style: .round, shape: .shaker, finish: .gloss, body: 0x4FA3DC, bodyShade: 0x2E78AE,
             control: 0xF6F8FA, controlText: 0x2A6A99, display: .virtualBlue,
             backdrop: .init(pattern: .rays, top: 0xF3CF7A, bottom: 0xDDAE48), glow: 0x3FA9FF,
             colour: "Blue", paints: [
                 Paint("Pink", 0xF08CB5, text: 0xB03A6C, on: .init(pattern: .rays, top: 0x3E9FB5, bottom: 0x27798C)),
             ]),
        Skin(id: "jellybean", name: "Jellybean", basis: "Sony Walkman Bean (2005)", style: .round, shape: .bean, finish: .gloss, body: 0xF08CB5, bodyShade: 0xC9558A,
             control: 0xFFF2F7, controlText: 0xA22E63, display: .bean,
             backdrop: .init(pattern: .stripes, top: 0xBFE3CF, bottom: 0x93C7AA),
             colour: "Pink", paints: [
                 Paint("Blue", 0x8FCDEB, control: 0xF0FAFF, text: 0x22678A, on: .init(pattern: .stripes, top: 0xF3B1A0, bottom: 0xDE8A78)),
                 Paint("White", 0xF8F7F3, control: 0xE6E4DD, text: 0x5E5C56, on: .init(pattern: .stripes, top: 0x7D8FC7, bottom: 0x596BA6)),
                 Paint("Black", 0x25262A, control: 0x3E4046, text: 0xF0F2F5),
             ]),
        Skin(id: "yolk", name: "Yolk", basis: "Sony Rolly (2007)", style: .round, shape: .egg, finish: .gloss, body: 0xFCFCFB, bodyShade: 0xDCDDDF,
             control: 0xE4E6E9, controlText: 0x4A4F56, display: .virtualBlue,
             backdrop: .init(pattern: .grid, top: 0x4C7FA8, bottom: 0x2F5C80), glow: 0x7A8CFF,
             colour: "White", paints: [
                 Paint("Black", 0x25262A, control: 0x3E4046, text: 0xF0F2F5),
                 Paint("Pink", 0xF2A3C0, control: 0xF8C2D5, text: 0x7C2A4C),
             ]),
        Skin(id: "dice", name: "Dice", basis: "MobiBLU DAH-1500i cube (2005)", style: .odd, shape: .cube, finish: .matte, body: 0x24262A, bodyShade: 0x101114,
             control: 0x3A3D43, controlText: 0xE6E9EE, display: .oled,
             backdrop: .init(pattern: .wood, top: 0x7A4A35, bottom: 0x4E2B1D),
             colour: "Black", paints: [
                 Paint("Blue", 0x3A78C2, control: 0x24528A, text: 0xFFFFFF),
                 Paint("Orange", 0xF08230, control: 0xC25F14, text: 0xFFFFFF),
                 Paint("Silver", 0xC9CDD2, control: 0x5A5E66, text: 0xFFFFFF),
             ]),
        Skin(id: "wristy", name: "Wristy", basis: "Casio WMP-1 (2000)", style: .odd, shape: .watch, finish: .metal, body: 0x5B6068, bodyShade: 0x2D3036,
             control: 0x1A1C20, controlText: 0xFFC46B, display: .themed(.green, .line),
             backdrop: .init(pattern: .plain, top: 0xD9A98A, bottom: 0xB57F60)),
        Skin(id: "prism", name: "Prism", basis: "iriver iFP-100 (2002)", style: .odd, shape: .prism, finish: .metal, body: 0xD5C7A6, bodyShade: 0xA8986F,
             control: 0x4B4432, controlText: 0xF4EBD3, display: .themed(.ice, .char),
             backdrop: .init(pattern: .rays, top: 0xF3B1A0, bottom: 0xDE8A78),
             colour: "Champagne", paints: [
                 Paint("White Pearl", 0xF1EFEA, control: 0x5C5E63, text: 0xFFFFFF),
                 Paint("Bright Silver", 0xCDD1D6, control: 0x44474D, text: 0xF4F5F7),
                 Paint("Gun Metal", 0x5A5F67, control: 0x26282C, text: 0xE8EBEF),
             ]),
        // Early touchscreens
        Skin(id: "slate", name: "Slate", basis: "iPod touch (2007)", style: .touch, shape: .touch1, finish: .gloss, body: 0x18191B, bodyShade: 0x050506,
             control: 0x1F2023, controlText: 0x9A9DA3, display: .iosLight,
             backdrop: .init(pattern: .plain, top: 0x9FB6C6, bottom: 0x5F7A8E), edge: 0xC4C9D0),
        Skin(id: "summit", name: "Summit", basis: "iPod touch, 4th generation (2010)", style: .touch, shape: .touch, finish: .gloss, body: 0xFAFAF9, bodyShade: 0xE0E1E2,
             control: 0xF0F0EF, controlText: 0x7A7D82, display: .iosDark,
             backdrop: .init(pattern: .rays, top: 0x6FA8C9, bottom: 0x4F87A9), edge: 0xC4C9D0,
             colour: "White", paints: [
                 Paint("Black", 0x18191B, control: 0x1F2023, text: 0x9A9DA3),
             ]),
        Skin(id: "reef", name: "Reef", basis: "iPod touch, 5th generation (2012)", style: .touch, shape: .tall, finish: .gloss, body: 0xFBFBFA, bodyShade: 0xE6E7E8,
             control: 0xF1F1F0, controlText: 0x7A7D82, display: .iosLight,
             backdrop: .init(pattern: .grid, top: 0xBFE0DC, bottom: 0x8FBDB8), edge: 0xF26B6B,
             colour: "Pink", paints: [
                 Paint("Yellow", 0xFBFBFA, edge: 0xF2C32E, on: .init(pattern: .stripes, top: 0x7A5FB0, bottom: 0x553E87)),
                 Paint("Blue", 0xFBFBFA, edge: 0x3FA7D6, on: .init(pattern: .plain, top: 0xE8D9BE, bottom: 0xC6B08A)),
                 Paint("Silver", 0xFBFBFA, edge: 0xBFC4CA, on: .init(pattern: .wood, top: 0x8A5A35, bottom: 0x54331C)),
                 Paint("Slate", 0x18191B, control: 0x1F2023, text: 0x9A9DA3, edge: 0x5A5F68, on: .init(pattern: .plain, top: 0xB9BEC6, bottom: 0x7C838E)),
                 Paint("Red", 0xFBFBFA, edge: 0xCB2333, on: .init(pattern: .plain, top: 0xB9BEC6, bottom: 0x7C838E)),
             ]),
        Skin(id: "facet", name: "Facet", basis: "Zune HD (2009)", style: .touch, shape: .slab, finish: .metal, body: 0x34363B, bodyShade: 0x16171A,
             control: 0x5A5E66, controlText: 0xF0F2F5, display: .metro,
             backdrop: .init(pattern: .wood, top: 0xC49A6C, bottom: 0x8A6238),
             colour: "Black", paints: [
                 Paint("Platinum", 0xB9BDC3, control: 0x7C8189, text: 0xFFFFFF),
                 Paint("Blue", 0x2F5F98),
                 Paint("Green", 0x7DA83A, control: 0x3F5A18, text: 0xFFFFFF),
                 Paint("Red", 0x9C2432),
             ]),
        Skin(id: "ripple", name: "Ripple", basis: "iPod nano, 7th generation (2012)", style: .touch, shape: .smallTouch, finish: .gloss, body: 0xFAFAFA, bodyShade: 0xE4E6E8,
             control: 0xF2F2F2, controlText: 0x6E7278, display: .iosLight,
             backdrop: .init(pattern: .dots, top: 0x2F6E73, bottom: 0x1A464B), edge: 0x3FA7D6,
             colour: "Blue", paints: [
                 Paint("Purple", 0xFAFAFA, edge: 0x9A7CC0),
                 Paint("Pink", 0xFAFAFA, edge: 0xEE6C93),
                 Paint("Yellow", 0xFAFAFA, edge: 0xF0D040),
                 Paint("Green", 0xFAFAFA, edge: 0x8CC152),
                 Paint("Silver", 0xFAFAFA, edge: 0xBFC4CA),
                 Paint("Slate", 0x18191B, control: 0x1F2023, text: 0x9A9DA3, edge: 0x5A5F68, on: .init(pattern: .plain, top: 0xE8D9BE, bottom: 0xC6B08A)),
                 Paint("Red", 0xFAFAFA, edge: 0xCB2333),
             ]),
        Skin(id: "memo", name: "Memo", basis: "Palm Zire 71 (2003)", style: .touch, shape: .organiser, finish: .metal, body: 0x4C7CBC, bodyShade: 0x2C5490,
             control: 0xB4B6C0, controlText: 0x23262E, display: .day,
             backdrop: .init(pattern: .wood, top: 0x7D4E32, bottom: 0x4C2C1A)),
        Skin(id: "cinema", name: "Cinema", basis: "Archos 605 WiFi (2007)", style: .touch, shape: .cinema, finish: .metal, body: 0x54575D, bodyShade: 0x2B2D31,
             control: 0x1D1F22, controlText: 0xE8EAEE, display: .night,
             backdrop: .init(pattern: .rays, top: 0xD8B46A, bottom: 0xAE863C)),
        Skin(id: "plectrum", name: "Plectrum", basis: "Cowon D2 (2006)", style: .touch, shape: .cowon, finish: .gloss, body: 0x1C1D20, bodyShade: 0x0A0A0C,
             control: 0x2A2C30, controlText: 0xE3E6EA, display: .azure,
             backdrop: .init(pattern: .wood, top: 0xB07B4C, bottom: 0x7B4F2A), edge: 0xA9AEB5,
             colour: "Black", paints: [
                 Paint("White", 0xF5F5F3, control: 0xE2E3E5, text: 0x55585E),
             ]),
        Skin(id: "stamp", name: "Stamp", basis: "iPod nano, 6th generation (2010)", style: .touch, shape: .stamp, finish: .metal, body: 0x4FA2C7, bodyShade: 0x2B7396,
             control: 0x17485F, controlText: 0xE4F5FC, display: .iosDark,
             backdrop: .init(pattern: .plain, top: 0xE8D9BE, bottom: 0xC6B08A),
             colour: "Blue", paints: [
                 Paint("Silver", 0xCDD0D4, on: .init(pattern: .plain, top: 0x9B2F3F, bottom: 0x5D1723)),
                 Paint("Graphite", 0x55585E),
                 Paint("Green", 0x86B94A),
                 Paint("Orange", 0xE98436),
                 Paint("Pink", 0xE0709C),
                 Paint("Red", 0xC2222F),
             ]),
    ]
}

extension Skin {
    /// Whether list rows on this player's display have room for a small sleeve.
    func showsRowArt(displayWidth width: Double, displayHeight height: Double) -> Bool {
        guard height >= 185, width >= 260, !display.monochrome else { return false }
        switch display.style {
        case .split, .tiles, .twist, .metro, .char, .line, .virtual, .dual: return false
        case .standard, .ios, .sansa: return true
        }
    }
}

/// Something to lay the player on, whichever player it is.
struct Surface: Equatable, Identifiable, Sendable {
    var id: String
    var name: String
    var backdrop: Skin.Backdrop

    static let all: [Surface] = [
        .init(id: "oak", name: "Oak", backdrop: .init(pattern: .wood, top: 0xC99C68, bottom: 0x9A7040)),
        .init(id: "walnut", name: "Walnut", backdrop: .init(pattern: .wood, top: 0x6B442C, bottom: 0x432818)),
        .init(id: "marble", name: "White Marble", backdrop: .init(pattern: .marble, top: 0xF2F1EE, bottom: 0xD9D8D6)),
        .init(id: "blackmarble", name: "Black Marble", backdrop: .init(pattern: .marble, top: 0x2E3034, bottom: 0x17181B)),
        .init(id: "concrete", name: "Concrete", backdrop: .init(pattern: .concrete, top: 0xB4B3AF, bottom: 0x8E8D89)),
        .init(id: "steel", name: "Brushed Steel", backdrop: .init(pattern: .steel, top: 0xC2C7CC, bottom: 0x8C9298)),
        .init(id: "leather", name: "Leather", backdrop: .init(pattern: .leather, top: 0x8C5230, bottom: 0x5E331B)),
        .init(id: "denim", name: "Denim", backdrop: .init(pattern: .denim, top: 0x44618C, bottom: 0x2B4165)),
        .init(id: "cork", name: "Cork", backdrop: .init(pattern: .cork, top: 0xC99B66, bottom: 0xA87A48)),
        .init(id: "felt", name: "Green Felt", backdrop: .init(pattern: .plain, top: 0x2F7D53, bottom: 0x1B5236)),
        .init(id: "charcoal", name: "Charcoal Felt", backdrop: .init(pattern: .plain, top: 0x4A4D53, bottom: 0x2B2D31)),
        .init(id: "cuttingmat", name: "Cutting Mat", backdrop: .init(pattern: .grid, top: 0x2C7F78, bottom: 0x1B5752)),
        .init(id: "gingham", name: "Picnic Cloth", backdrop: .init(pattern: .gingham, top: 0xF7F3EC, bottom: 0xE4DFD6)),
    ]
}

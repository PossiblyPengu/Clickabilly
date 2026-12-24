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

    /// What a case is made of.
    enum Finish: Sendable { case matte, gloss, metal }

    /// Whatever the player is lying on.
    struct Backdrop: Equatable, Sendable {
        enum Pattern: Sendable { case plain, stripes, dots, grid, wood, rays, marble, concrete, cork, leather, denim, steel, gingham }
        var pattern: Pattern
        var top: UInt32
        var bottom: UInt32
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
    }

    var id: String
    var name: String
    /// The real player it is modelled on.
    var basis: String
    var style: Style
    var body: UInt32
    var control: UInt32
    var controlText: UInt32
    var backdrop: Backdrop
    /// Colour of the rim, where it differs from the front.
    var edge: UInt32?
    /// Name of the colour it has now. Nil if the real player only came in one.
    var colour: String?
    var paints: [Paint] = []

    /// Its measured design.
    var blueprint: Blueprint { Blueprint.all[id]! }
    var firmware: Firmware { blueprint.firmware }
    var input: Device.Input { blueprint.input }
    /// Held sideways.
    var isSideways: Bool { blueprint.sideways }
    /// Whether it can stretch over a whole phone.
    var canFill: Bool { blueprint.fills }

    /// Every colour it comes in, or just itself.
    var colours: [Skin] {
        guard let first = Skin.all.first(where: { $0.id == id }) else { return [self] }
        return [first] + first.paints.map { paint in
            var skin = first
            skin.colour = paint.name
            skin.body = paint.body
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
        Skin(id: "pearl", name: "Pearl", basis: "iPod, 5th generation (2005)", style: .classic, body: 0xF6F5F1,
             control: 0xBFC3C8, controlText: 0xFFFFFF,
             backdrop: .init(pattern: .plain, top: 0x8FB8C9, bottom: 0x4B7488), edge: 0xC4C9D0,
             colour: "White", paints: [
                 Paint("Black", 0x101316, control: 0x262A2F, text: 0xE0E2E6),
             ]),
        Skin(id: "marathon", name: "Marathon", basis: "iPod classic (2007)", style: .classic, body: 0x4A4748,
             control: 0x1E1E1E, controlText: 0xDCDEE2,
             backdrop: .init(pattern: .wood, top: 0x8A5A35, bottom: 0x54331C), edge: 0xC4C9D0,
             colour: "Black", paints: [
                 Paint("Silver", 0xD6D7D8, control: 0xF6F8F9, text: 0x9A9DA1),
             ]),
        Skin(id: "encore", name: "Encore", basis: "iPod U2 Special Edition", style: .classic, body: 0x0D0B0C,
             control: 0xD40A24, controlText: 0xFFFFFF,
             backdrop: .init(pattern: .rays, top: 0xD9A441, bottom: 0xB5762A), edge: 0xC4C9D0),
        Skin(id: "ember", name: "Ember", basis: "iPod, 3rd generation (2003)", style: .classic, body: 0xF3F2EE,
             control: 0xF3F2EE, controlText: 0xE0402A,
             backdrop: .init(pattern: .stripes, top: 0x51606B, bottom: 0x35414A), edge: 0xC4C9D0),
        // Small metal wheels
        Skin(id: "sorbet", name: "Sorbet", basis: "iPod mini (2004)", style: .mini, body: 0xE487B0,
             control: 0xF1F1F0, controlText: 0x8B9296,
             backdrop: .init(pattern: .dots, top: 0xF7DDE4, bottom: 0xE9BCCB),
             colour: "Pink", paints: [
                 Paint("Green", 0x9ED058, on: .init(pattern: .grid, top: 0x2F5D50, bottom: 0x1D3F37)),
                 Paint("Blue", 0x68A9D6, on: .init(pattern: .stripes, top: 0xF1D9A7, bottom: 0xE0BC78)),
                 Paint("Gold", 0xCDAF60, on: .init(pattern: .wood, top: 0x5B3A29, bottom: 0x352016)),
                 Paint("Silver", 0xC2C6CA, on: .init(pattern: .plain, top: 0x35507A, bottom: 0x1C2C49)),
             ]),
        // Tall and thin
        Skin(id: "sliver", name: "Sliver", basis: "iPod nano, 1st generation (2005)", style: .mini, body: 0xFBFBFA,
             control: 0xBFC3C9, controlText: 0xFFFFFF,
             backdrop: .init(pattern: .dots, top: 0xE58C6A, bottom: 0xCB6A48), edge: 0xC4C9D0,
             colour: "White", paints: [
                 Paint("Black", 0x121416, control: 0x2A2D31, text: 0xE0E2E6, on: .init(pattern: .plain, top: 0xB9BEC6, bottom: 0x7C838E)),
             ]),
        Skin(id: "ribbon", name: "Ribbon", basis: "iPod nano, 4th generation (2008)", style: .mini, body: 0x7350C2,
             control: 0xF1F2F4, controlText: 0x8F9399,
             backdrop: .init(pattern: .rays, top: 0xF2C6D8, bottom: 0xDFA3BE),
             colour: "Purple", paints: [
                 Paint("Silver", 0xD6D6D7, control: 0x1D1E20, text: 0xF2F3F4, on: .init(pattern: .plain, top: 0x35507A, bottom: 0x1C2C49)),
                 Paint("Black", 0x545256, control: 0x1C1C1D, text: 0xE6E8EC),
                 Paint("Blue", 0x0F90D2),
                 Paint("Green", 0x74CB30),
                 Paint("Yellow", 0xEECA0C),
                 Paint("Orange", 0xF38622),
                 Paint("Pink", 0xF62098, on: .init(pattern: .rays, top: 0x5F9E8F, bottom: 0x417A6D)),
                 Paint("Red", 0xE50A22),
             ]),
        // Short and wide
        Skin(id: "locket", name: "Locket", basis: "iPod nano, 3rd generation (2007)", style: .classic, body: 0x6CBEC1,
             control: 0xF8FAFA, controlText: 0x868D93,
             backdrop: .init(pattern: .grid, top: 0xEDEFF2, bottom: 0xCDD4DD),
             colour: "Blue", paints: [
                 Paint("Silver", 0xC6CACC, on: .init(pattern: .plain, top: 0x9B2F3F, bottom: 0x5D1723)),
                 Paint("Black", 0x26282E, control: 0x1A1B1F, text: 0xE6E8EC),
                 Paint("Green", 0x9CCB9A),
                 Paint("Pink", 0xC63C85, on: .init(pattern: .rays, top: 0x5F9E8F, bottom: 0x417A6D)),
                 Paint("Red", 0xA01138),
             ]),
        // Touch pads
        Skin(id: "campfire", name: "Campfire", basis: "Zune 30 (2006)", style: .keys, body: 0x4F3322,
             control: 0x232426, controlText: 0xD9D3CB,
             backdrop: .init(pattern: .stripes, top: 0x7F9A6B, bottom: 0x5E7A4C),
             colour: "Brown", paints: [
                 Paint("Black", 0x232427),
                 Paint("White", 0xECECE7),
                 Paint("Pink", 0xEC7FAE),
                 Paint("Red", 0xC02A35),
             ]),
        Skin(id: "duet", name: "Duet", basis: "Zune 4 (2007)", style: .pad, body: 0x84853F,
             control: 0x74753A, controlText: 0xF4F2DC,
             backdrop: .init(pattern: .wood, top: 0xC49A6C, bottom: 0x94693E),
             colour: "Green", paints: [
                 Paint("Black", 0x222529, control: 0x1A1C1F, text: 0xE0E2E6),
                 Paint("Pink", 0xF7A3C4, control: 0xF090B6, text: 0x7A2F50, on: .init(pattern: .rays, top: 0x5F9E8F, bottom: 0x417A6D)),
                 Paint("Red", 0x99132F, control: 0x860F28, text: 0xFFE9E6),
             ]),
        // Touch strips
        Skin(id: "groove", name: "Groove", basis: "iriver H10 (2005)", style: .pad, body: 0x4A4F57,
             control: 0x47494E, controlText: 0xD5D8DC,
             backdrop: .init(pattern: .grid, top: 0x1F6F78, bottom: 0x124349),
             colour: "Grey", paints: [
                 Paint("Blue", 0x20406F, on: .init(pattern: .plain, top: 0xE8D9BE, bottom: 0xC6B08A)),
                 Paint("Red", 0xA31A28, control: 0xC9CBCE, text: 0x7E8287),
                 Paint("Silver", 0xB4B8C9, control: 0x44506A),
             ]),
        Skin(id: "marshmallow", name: "Marshmallow", basis: "Creative Zen Micro (2004)", style: .pad, body: 0xF4F5F6,
             control: 0xF4F5F6, controlText: 0x2F7FC8,
             backdrop: .init(pattern: .dots, top: 0x7D8FC7, bottom: 0x596BA6),
             colour: "White", paints: [
                 Paint("Black", 0x1B1B1D, control: 0x1B1B1D, text: 0x3FA0F0),
                 Paint("Silver", 0xBCBEC2, control: 0xBCBEC2, text: 0x2468AE),
                 Paint("Light Blue", 0x25A7DF, control: 0x25A7DF, text: 0x0F4F96, on: .init(pattern: .plain, top: 0xE8D9BE, bottom: 0xC6B08A)),
                 Paint("Dark Blue", 0x263F8C, control: 0x263F8C, text: 0x5DB4F5, on: .init(pattern: .plain, top: 0xE8D9BE, bottom: 0xC6B08A)),
                 Paint("Red", 0xCB1C2D, control: 0xCB1C2D, text: 0x7CC2F7),
                 Paint("Orange", 0xF38420, control: 0xF38420, text: 0x2B62A8),
                 Paint("Green", 0xA9D72B, control: 0xA9D72B, text: 0x1F74B8),
                 Paint("Purple", 0x4C2C8A, control: 0x4C2C8A, text: 0x5DB4F5, on: .init(pattern: .plain, top: 0xE8D9BE, bottom: 0xC6B08A)),
                 Paint("Pink", 0xF385AB, control: 0xF385AB, text: 0x2B62A8),
             ]),
        // Chunky keys
        Skin(id: "brick", name: "Brick", basis: "Archos Jukebox 6000 (2000)", style: .keys, body: 0xAEB6BF,
             control: 0xB4B9DE, controlText: 0x2C3346,
             backdrop: .init(pattern: .wood, top: 0xB98A5A, bottom: 0x85592F)),
        Skin(id: "trail", name: "Trail", basis: "Rio Cali (2003)", style: .keys, body: 0xE4E5E6,
             control: 0x7DBB3C, controlText: 0x16240A,
             backdrop: .init(pattern: .stripes, top: 0x46594A, bottom: 0x2E3D32)),
        Skin(id: "origin", name: "Origin", basis: "Diamond Rio PMP300 (1998)", style: .keys, body: 0x2A2B2D,
             control: 0xC5C9CE, controlText: 0x2A2C30,
             backdrop: .init(pattern: .grid, top: 0xB3423A, bottom: 0x7E2822),
             colour: "Black", paints: [
                 Paint("Teal", 0x2A9C9C),
             ]),
        Skin(id: "lapel", name: "Lapel", basis: "iPod shuffle, 4th generation (2010)", style: .keys, body: 0xD92C7E,
             control: 0xF6F6F5, controlText: 0x8D9196,
             backdrop: .init(pattern: .stripes, top: 0x5E7487, bottom: 0x3C4F60),
             colour: "Pink", paints: [
                 Paint("Silver", 0xBFC1C5, control: 0x1C1D1F, text: 0xF2F3F4),
                 Paint("Blue", 0x3870BD, on: .init(pattern: .plain, top: 0xE8D9BE, bottom: 0xC6B08A)),
                 Paint("Green", 0x7DAA2C),
                 Paint("Orange", 0xDD7D14),
                 Paint("Purple", 0xBC74BE),
                 Paint("Yellow", 0xCDCE3F),
                 Paint("Slate", 0x28303A, control: 0x14171B, text: 0xE6E8EC, on: .init(pattern: .plain, top: 0xE8D9BE, bottom: 0xC6B08A)),
                 Paint("Red", 0xD2222F),
             ]),
        // Flash-memory players
        Skin(id: "halo", name: "Halo", basis: "SanDisk Sansa e200 (2006)", style: .mini, body: 0x26282C,
             control: 0x191B1F, controlText: 0xD5DAE2,
             backdrop: .init(pattern: .stripes, top: 0xAEB6C1, bottom: 0x7F8996)),
        Skin(id: "beacon", name: "Beacon", basis: "SanDisk Sansa Fuze (2008)", style: .classic, body: 0x2D2F34,
             control: 0x17181B, controlText: 0xE4E7EB,
             backdrop: .init(pattern: .dots, top: 0x6C8A94, bottom: 0x45616B),
             colour: "Black", paints: [
                 Paint("Red", 0xA82331, control: 0xA82331),
                 Paint("Blue", 0x2C5FA8, control: 0x2C5FA8, on: .init(pattern: .plain, top: 0xE8D9BE, bottom: 0xC6B08A)),
                 Paint("Pink", 0xE0709C, control: 0xE0709C, text: 0x3A3D42),
                 Paint("Silver", 0xC4C8CE, control: 0xC4C8CE, text: 0x3A3D42, on: .init(pattern: .plain, top: 0x9B2F3F, bottom: 0x5D1723)),
             ]),
        Skin(id: "snippet", name: "Snippet", basis: "SanDisk Sansa Clip (2007)", style: .keys, body: 0x2B2C2F,
             control: 0x3A3C41, controlText: 0xE4E7EB,
             backdrop: .init(pattern: .rays, top: 0xE7B84B, bottom: 0xC98F24),
             colour: "Black", paints: [
                 Paint("Red", 0xB01E2C, control: 0x941520, text: 0xFFFFFF),
                 Paint("Pink", 0xE0538F, control: 0xBE3C73, text: 0xFFFFFF),
                 Paint("Blue", 0x4A58A9, control: 0x39458C, text: 0xFFFFFF),
                 Paint("Silver", 0xC4C8CE, control: 0x54585F, text: 0xFFFFFF, on: .init(pattern: .plain, top: 0x35507A, bottom: 0x1C2C49)),
             ]),
        Skin(id: "dash", name: "Dash", basis: "SanDisk Sansa c200 (2006)", style: .wide, body: 0x303338,
             control: 0xC3C8CF, controlText: 0x2A2D33,
             backdrop: .init(pattern: .wood, top: 0x9A6A42, bottom: 0x684224),
             colour: "Black", paints: [
                 Paint("Red", 0xB91C39),
                 Paint("Pink", 0xE884AC),
                 Paint("Blue", 0x3A78B8),
             ]),
        Skin(id: "zipper", name: "Zipper", basis: "SanDisk Clip Zip (2011)", style: .keys, body: 0xB2202B,
             control: 0x1E1F22, controlText: 0xF0F1F3,
             backdrop: .init(pattern: .grid, top: 0xDADFE5, bottom: 0xB4BCC7),
             colour: "Red", paints: [
                 Paint("Black", 0x2B2C2F),
                 Paint("Grey", 0x877B78, on: .init(pattern: .plain, top: 0x9B2F3F, bottom: 0x5D1723)),
                 Paint("Purple", 0x5B339C),
                 Paint("Blue", 0x2B50AE),
                 Paint("Orange", 0xE56E29),
                 Paint("White", 0xF4F4F2, on: .init(pattern: .plain, top: 0x35507A, bottom: 0x1C2C49)),
             ]),
        Skin(id: "sprint", name: "Sprint", basis: "SanDisk Clip Sport (2014)", style: .keys, body: 0x2A2C30,
             control: 0xA8D036, controlText: 0x26300A,
             backdrop: .init(pattern: .stripes, top: 0xC4502E, bottom: 0x9C3719), edge: 0xA8D036,
             colour: "Lime", paints: [
                 Paint("Black", 0x2A2C30, control: 0x4A4D53, text: 0xF0F2F5, edge: 0x4A4D53),
                 Paint("Red", 0x2A2C30, control: 0xD62F3A, text: 0xFFFFFF, edge: 0xD62F3A, on: .init(pattern: .plain, top: 0xB9BEC6, bottom: 0x7C838E)),
                 Paint("Yellow", 0x2A2C30, control: 0xF4D22E, text: 0x3A3000, edge: 0xF4D22E),
                 Paint("Blue", 0x2A2C30, control: 0x2B7FBB, text: 0xFFFFFF, edge: 0x2B7FBB),
                 Paint("Pink", 0x2A2C30, control: 0xE8437A, text: 0xFFFFFF, edge: 0xE8437A),
             ]),
        Skin(id: "vista", name: "Vista", basis: "SanDisk Sansa View (2007)", style: .classic, body: 0x1E2023,
             control: 0x26292E, controlText: 0xDDE2E8,
             backdrop: .init(pattern: .wood, top: 0xA98263, bottom: 0x75543A), edge: 0xC4C9D0),
        Skin(id: "relay", name: "Relay", basis: "SanDisk Sansa Connect (2007)", style: .mini, body: 0x34373C,
             control: 0x141518, controlText: 0xFFB37A,
             backdrop: .init(pattern: .rays, top: 0x5F9E8F, bottom: 0x417A6D)),
        Skin(id: "glide", name: "Glide", basis: "SanDisk Sansa Fuze+ (2010)", style: .pad, body: 0x3E63A6,
             control: 0x34548F, controlText: 0xCFE6FF,
             backdrop: .init(pattern: .dots, top: 0xF0C987, bottom: 0xDDA955),
             colour: "Blue", paints: [
                 Paint("Black", 0x26282C, control: 0x141518, text: 0xE0E2E6),
                 Paint("Purple", 0x5A318E, control: 0x4C2879, text: 0xEBDDF8),
                 Paint("Red", 0xB01D2D, control: 0x951724, text: 0xFFE9E6),
                 Paint("White", 0xF4F4F2, control: 0xDEDFE0, text: 0x55585E, on: .init(pattern: .plain, top: 0x35507A, bottom: 0x1C2C49)),
             ]),
        Skin(id: "shuttle", name: "Shuttle", basis: "SanDisk Sansa Express (2007)", style: .wide, body: 0x2A2C31,
             control: 0xD0D4DA, controlText: 0x24262B,
             backdrop: .init(pattern: .stripes, top: 0x8FA6B5, bottom: 0x647E90)),
        Skin(id: "nugget", name: "Nugget", basis: "SanDisk Sansa m200 (2005)", style: .wide, body: 0x3E6288,
             control: 0x22384F, controlText: 0xE3EDF6,
             backdrop: .init(pattern: .dots, top: 0x8C4A5E, bottom: 0x662F41),
             colour: "Slate Blue", paints: [
                 Paint("Blue", 0x28409A),
                 Paint("Silver", 0xBFC5C6),
             ]),
        Skin(id: "chip", name: "Chip", basis: "SanDisk Sansa m250 (2005)", style: .wide, body: 0x2B2C2F,
             control: 0x4A4D53, controlText: 0xF0F2F5,
             backdrop: .init(pattern: .plain, top: 0xE8D9BE, bottom: 0xC6B08A)),
        // Pocket sticks
        Skin(id: "flint", name: "Flint", basis: "Creative MuVo TX (2004)", style: .wide, body: 0x7F848B,
             control: 0xB9BEC5, controlText: 0x4A4E54,
             backdrop: .init(pattern: .plain, top: 0x35507A, bottom: 0x1C2C49),
             colour: "Silver", paints: [
                 Paint("Blue", 0x4160A6, control: 0x141517, text: 0xE8EBEF, on: .init(pattern: .wood, top: 0xB98A5A, bottom: 0x85592F)),
             ]),
        Skin(id: "fizz", name: "Fizz", basis: "iriver T10 (2005)", style: .wide, body: 0xF6BE14,
             control: 0xFFF6E6, controlText: 0x8A5200,
             backdrop: .init(pattern: .rays, top: 0x3BA7A0, bottom: 0x2A827C),
             colour: "Orange Yellow", paints: [
                 Paint("Cherry Red", 0xD42C48, control: 0xFFF0F2, text: 0x93162A),
                 Paint("Lime Green", 0xA8C257, control: 0xF7FCE9, text: 0x4F6E12, on: .init(pattern: .plain, top: 0x9B2F3F, bottom: 0x5D1723)),
             ]),
        // Round
        Skin(id: "pebble", name: "Pebble", basis: "Bang & Olufsen BeoSound 2 (2002)", style: .round, body: 0xD9DCE0,
             control: 0xC3C8CE, controlText: 0x3B4046,
             backdrop: .init(pattern: .dots, top: 0xE8DDC8, bottom: 0xCFBF9F)),
        Skin(id: "discus", name: "Discus", basis: "Philips eXpanium EXP3360 (2004)", style: .round, body: 0xD3D7DD,
             control: 0x3C4C7A, controlText: 0xF0F3FA,
             backdrop: .init(pattern: .grid, top: 0x5B4A8A, bottom: 0x352A57)),
        Skin(id: "maraca", name: "Maraca", basis: "SanDisk Sansa Shaker (2007)", style: .round, body: 0x2C5BBE,
             control: 0xF6F8FA, controlText: 0x2C5BBE,
             backdrop: .init(pattern: .rays, top: 0xF3CF7A, bottom: 0xDDAE48),
             colour: "Blue", paints: [
                 Paint("Pink", 0xCB4C96, text: 0xCB4C96, on: .init(pattern: .rays, top: 0x3E9FB5, bottom: 0x27798C)),
             ]),
        Skin(id: "jellybean", name: "Jellybean", basis: "Sony Walkman Bean (2005)", style: .round, body: 0xF08CB5,
             control: 0xFFF2F7, controlText: 0xA22E63,
             backdrop: .init(pattern: .stripes, top: 0xBFE3CF, bottom: 0x93C7AA),
             colour: "Pink", paints: [
                 Paint("Blue", 0x8FCDEB, control: 0xF0FAFF, text: 0x22678A, on: .init(pattern: .stripes, top: 0xF3B1A0, bottom: 0xDE8A78)),
                 Paint("White", 0xF8F7F3, control: 0xE6E4DD, text: 0x5E5C56, on: .init(pattern: .stripes, top: 0x7D8FC7, bottom: 0x596BA6)),
                 Paint("Black", 0x25262A, control: 0x3E4046, text: 0xF0F2F5),
             ]),
        Skin(id: "yolk", name: "Yolk", basis: "Sony Rolly (2007)", style: .round, body: 0xFCFCFB,
             control: 0xE4E6E9, controlText: 0x4A4F56,
             backdrop: .init(pattern: .grid, top: 0x4C7FA8, bottom: 0x2F5C80),
             colour: "White", paints: [
                 Paint("Black", 0x25262A, control: 0x3E4046, text: 0xF0F2F5),
                 Paint("Pink", 0xF2A3C0, control: 0xF8C2D5, text: 0x7C2A4C),
             ]),
        Skin(id: "dice", name: "Dice", basis: "MobiBLU DAH-1500i cube (2005)", style: .odd, body: 0x24262A,
             control: 0x3A3D43, controlText: 0xE6E9EE,
             backdrop: .init(pattern: .wood, top: 0x7A4A35, bottom: 0x4E2B1D),
             colour: "Black", paints: [
                 Paint("Silver", 0xC4C7CB, control: 0xF3F4F5, text: 0xA9AEB4, on: .init(pattern: .wood, top: 0xC58E5E, bottom: 0x8E5C35)),
                 Paint("Red", 0x86152F, control: 0xEDEBE6, text: 0xB9B5AD),
                 Paint("Blue", 0x3A78C2, control: 0xF1F3F5, text: 0xA9B4C2),
                 Paint("Orange", 0xF08230, control: 0xF5F1EC, text: 0xC4B3A2),
             ]),
        Skin(id: "wristy", name: "Wristy", basis: "Casio WMP-1 (2000)", style: .odd, body: 0x5B6068,
             control: 0x1A1C20, controlText: 0xFFC46B,
             backdrop: .init(pattern: .plain, top: 0xD9A98A, bottom: 0xB57F60),
             colour: "Black", paints: [
                 Paint("Grey", 0xB9BDC2, control: 0x1A1C20, text: 0x9FD0FF),
                 Paint("Camouflage", 0x2A2C2F, control: 0x1A1C20, text: 0xF08A2A, on: .init(pattern: .plain, top: 0x8C8A6A, bottom: 0x5E5D44)),
             ]),
        Skin(id: "prism", name: "Prism", basis: "iriver iFP-100 (2002)", style: .odd, body: 0xD5C7A6,
             control: 0x4B4432, controlText: 0xF4EBD3,
             backdrop: .init(pattern: .rays, top: 0xF3B1A0, bottom: 0xDE8A78),
             colour: "Champagne", paints: [
                 Paint("White Pearl", 0xF1EFEA, control: 0x5C5E63, text: 0xFFFFFF),
                 Paint("Bright Silver", 0xCDD1D6, control: 0x44474D, text: 0xF4F5F7),
                 Paint("Gun Metal", 0x5A5F67, control: 0x26282C, text: 0xE8EBEF),
             ]),
        // Early touchscreens
        Skin(id: "slate", name: "Slate", basis: "iPod touch (2007)", style: .touch, body: 0x18191B,
             control: 0x1F2023, controlText: 0x9A9DA3,
             backdrop: .init(pattern: .plain, top: 0x9FB6C6, bottom: 0x5F7A8E), edge: 0xC4C9D0),
        Skin(id: "summit", name: "Summit", basis: "iPod touch, 4th generation (2010)", style: .touch, body: 0xFAFAF9,
             control: 0xF0F0EF, controlText: 0x7A7D82,
             backdrop: .init(pattern: .rays, top: 0x6FA8C9, bottom: 0x4F87A9), edge: 0xC4C9D0,
             colour: "White", paints: [
                 Paint("Black", 0x18191B, control: 0x1F2023, text: 0x9A9DA3),
             ]),
        Skin(id: "reef", name: "Reef", basis: "iPod touch, 5th generation (2012)", style: .touch, body: 0xFBFBFA,
             control: 0xF1F1F0, controlText: 0x7A7D82,
             backdrop: .init(pattern: .grid, top: 0xBFE0DC, bottom: 0x8FBDB8), edge: 0xFA6A72,
             colour: "Pink", paints: [
                 Paint("Yellow", 0xFBFBFA, edge: 0xC9D437, on: .init(pattern: .stripes, top: 0x7A5FB0, bottom: 0x553E87)),
                 Paint("Blue", 0xFBFBFA, edge: 0x2FBBE0, on: .init(pattern: .plain, top: 0xE8D9BE, bottom: 0xC6B08A)),
                 Paint("Silver", 0xFBFBFA, edge: 0xC1C5C4, on: .init(pattern: .wood, top: 0x8A5A35, bottom: 0x54331C)),
                 Paint("Slate", 0x18191B, control: 0x1F2023, text: 0x9A9DA3, edge: 0x454D59, on: .init(pattern: .plain, top: 0xB9BEC6, bottom: 0x7C838E)),
                 Paint("Red", 0xFBFBFA, edge: 0xCB2333, on: .init(pattern: .plain, top: 0xB9BEC6, bottom: 0x7C838E)),
             ]),
        Skin(id: "facet", name: "Facet", basis: "Zune HD (2009)", style: .touch, body: 0x34363B,
             control: 0x5A5E66, controlText: 0xF0F2F5,
             backdrop: .init(pattern: .wood, top: 0xC49A6C, bottom: 0x8A6238),
             colour: "Black", paints: [
                 Paint("Platinum", 0xB9BDC3, control: 0x7C8189, text: 0xFFFFFF),
                 Paint("Blue", 0x2F5F98),
                 Paint("Green", 0x7DA83A, control: 0x3F5A18, text: 0xFFFFFF),
                 Paint("Red", 0x9C2432),
             ]),
        Skin(id: "ripple", name: "Ripple", basis: "iPod nano, 7th generation (2012)", style: .touch, body: 0xFAFAFA,
             control: 0xF2F2F2, controlText: 0x6E7278,
             backdrop: .init(pattern: .dots, top: 0x2F6E73, bottom: 0x1A464B), edge: 0x4FB2DB,
             colour: "Blue", paints: [
                 Paint("Purple", 0xFAFAFA, edge: 0x9A5A9C),
                 Paint("Pink", 0xFAFAFA, edge: 0xE2555C),
                 Paint("Yellow", 0xFAFAFA, edge: 0xC6C834),
                 Paint("Green", 0xFAFAFA, edge: 0x3FA671),
                 Paint("Silver", 0xFAFAFA, edge: 0xC6C7C8),
                 Paint("Slate", 0x18191B, control: 0x1F2023, text: 0x9A9DA3, edge: 0x4A494D, on: .init(pattern: .plain, top: 0xE8D9BE, bottom: 0xC6B08A)),
                 Paint("Red", 0xFAFAFA, edge: 0xCB2333),
             ]),
        Skin(id: "memo", name: "Memo", basis: "Palm Zire 71 (2003)", style: .touch, body: 0x3E6EB6,
             control: 0xB4B6C0, controlText: 0x23262E,
             backdrop: .init(pattern: .wood, top: 0x7D4E32, bottom: 0x4C2C1A)),
        Skin(id: "cinema", name: "Cinema", basis: "Archos 605 WiFi (2007)", style: .touch, body: 0xC4C4C3,
             control: 0x1D1F22, controlText: 0xE8EAEE,
             backdrop: .init(pattern: .rays, top: 0xD8B46A, bottom: 0xAE863C)),
        Skin(id: "plectrum", name: "Plectrum", basis: "Cowon D2 (2006)", style: .touch, body: 0x1C1D20,
             control: 0x2A2C30, controlText: 0xE3E6EA,
             backdrop: .init(pattern: .wood, top: 0xB07B4C, bottom: 0x7B4F2A), edge: 0xA9AEB5,
             colour: "Black", paints: [
                 Paint("White", 0xF5F5F3, control: 0xE2E3E5, text: 0x55585E),
             ]),
        Skin(id: "stamp", name: "Stamp", basis: "iPod nano, 6th generation (2010)", style: .touch, body: 0x4B9FD8,
             control: 0x17485F, controlText: 0xE4F5FC,
             backdrop: .init(pattern: .plain, top: 0xE8D9BE, bottom: 0xC6B08A),
             colour: "Blue", paints: [
                 Paint("Silver", 0xD2D3D6, on: .init(pattern: .plain, top: 0x9B2F3F, bottom: 0x5D1723)),
                 Paint("Graphite", 0x5A5A5C),
                 Paint("Green", 0xA3BE4B),
                 Paint("Orange", 0xEE9A2C),
                 Paint("Pink", 0xE36FA4),
                 Paint("Red", 0xC2222F),
             ]),
    ]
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

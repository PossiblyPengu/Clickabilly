/// How a device looks. Every skin drives the same PlayerModel.
/// Keep these original: no real product names, logos or exact replicas.
struct Skin: Equatable, Identifiable, Sendable {
    enum Layout: Sendable { case wheel, brick }

    var id: String
    var name: String
    var layout: Layout
    // Colours are 0xRRGGBB.
    var body: UInt32
    var bodyShade: UInt32
    var control: UInt32
    var controlText: UInt32
    var screen: UInt32
    var screenText: UInt32
    var highlight: UInt32
    var highlightText: UInt32
    var monochrome = false

    static let all: [Skin] = [
        Skin(id: "pearl", name: "Pearl", layout: .wheel,
             body: 0xF2F1EC, bodyShade: 0xCFCDC4, control: 0xFFFFFF, controlText: 0x8C8A84,
             screen: 0xFAFBFC, screenText: 0x15171A, highlight: 0x2F7FD6, highlightText: 0xFFFFFF),
        Skin(id: "midnight", name: "Midnight", layout: .wheel,
             body: 0x2B2D33, bodyShade: 0x121317, control: 0x16171B, controlText: 0xC9CCD4,
             screen: 0x0B0C0F, screenText: 0xEDEFF3, highlight: 0xE2703A, highlightText: 0x14100D),
        Skin(id: "brick", name: "Brick", layout: .brick,
             body: 0x3E5C76, bodyShade: 0x1D2D44, control: 0xD9DDE2, controlText: 0x1D2D44,
             screen: 0xA9B889, screenText: 0x1E2616, highlight: 0x1E2616, highlightText: 0xA9B889,
             monochrome: true),
    ]
}

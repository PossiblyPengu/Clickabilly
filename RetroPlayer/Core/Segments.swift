import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

/// Digits and letters made of bars, as on watches and early players.
extension Drawing {
    private static let bars: [Character: Int] = [
        "0": 0x3F, "1": 0x06, "2": 0xDB, "3": 0xCF, "4": 0xE6, "5": 0xED, "6": 0xFD, "7": 0x07, "8": 0xFF, "9": 0xEF, "-": 0xC0, "+": 0x12C0, "_": 0x08, "'": 0x400, "/": 0xC00, "*": 0x3FC0, "&": 0x2359, "(": 0x2400, ")": 0x900,
        "A": 0xF7, "B": 0x128F, "C": 0x39, "D": 0x120F, "E": 0xF9, "F": 0x71, "G": 0xBD, "H": 0xF6, "I": 0x1209, "J": 0x1E, "K": 0x2470, "L": 0x38, "M": 0x536, "N": 0x2136, "O": 0x3F, "P": 0xF3, "Q": 0x203F, "R": 0x20F3, "S": 0xED, "T": 0x1201, "U": 0x3E, "V": 0xC30, "W": 0x2836, "X": 0x2D00, "Y": 0x1500, "Z": 0xC09,
    ]

    /// The bars of one place, `w` by `h`, `t` thick. Seven bars, or all fourteen.
    private static func forms(_ bits: Int, _ x: Double, _ y: Double, _ w: Double, _ h: Double, _ t: Double) -> [Form] {
        let gap = t * 0.18, mid = y + h / 2, cx = x + w / 2, half = t / 2
        func level(_ left: Double, _ right: Double, _ at: Double) -> Form {
            .polygon([(left + gap, at), (left + gap + half, at - half), (right - gap - half, at - half), (right - gap, at), (right - gap - half, at + half), (left + gap + half, at + half)])
        }
        func upright(_ at: Double, _ top: Double, _ bottom: Double) -> Form {
            .polygon([(at, top + gap), (at + half, top + gap + half), (at + half, bottom - gap - half), (at, bottom - gap), (at - half, bottom - gap - half), (at - half, top + gap + half)])
        }
        func slope(_ x1: Double, _ y1: Double, _ x2: Double, _ y2: Double) -> Form {
            let s = half * 1.7
            return .polygon([(x1, y1), (x1 + (x2 > x1 ? s : -s), y1), (x2, y2 + (y2 > y1 ? -s : s)), (x2, y2), (x2 - (x2 > x1 ? s : -s), y2), (x1, y1 + (y2 > y1 ? s : -s))])
        }
        let l = x + half, r = x + w - half, top = y + half, low = y + h - half, inset = t * 0.3
        let all: [(Int, Form)] = [
            (0x1, level(l, r, top)), (0x2, upright(r, top, mid)), (0x4, upright(r, mid, low)), (0x8, level(l, r, low)), (0x10, upright(l, mid, low)), (0x20, upright(l, top, mid)),
            (0x40, level(l, cx, mid)), (0x80, level(cx, r, mid)), (0x100, slope(l + inset, top + inset, cx - half * 0.3, mid - half * 0.3)), (0x200, upright(cx, top + half, mid)), (0x400, slope(r - inset, top + inset, cx + half * 0.3, mid - half * 0.3)),
            (0x800, slope(l + inset, low - inset, cx - half * 0.3, mid + half * 0.3)), (0x1000, upright(cx, mid, low - half)), (0x2000, slope(r - inset, low - inset, cx + half * 0.3, mid + half * 0.3)),
        ]
        return all.filter { bits & $0.0 != 0 }.map(\.1)
    }

    /// Writes with bars from a top left corner, each place `width` wide. `ghost` faintly shows the bars that are off.
    mutating func segments(_ words: String, _ x: Double, _ y: Double, width: Double, height: Double, thick: Double, _ tint: Tint, ghost: Tint? = nil, letters: Bool = false) {
        var x = x
        for sign in words.uppercased().folding(options: .diacriticInsensitive, locale: nil) {
            if sign == ":" || sign == "." {
                // A colon stands between two places and takes little room.
                let dots = sign == ":" ? [0.3, 0.7] : [0.95]
                for dot in dots { fill(CGRect(x + thick * 0.2, y + height * dot - thick / 2, thick, thick), tint) }
                x += thick * 1.9
                continue
            }
            if let ghost { fill(Self.forms(letters ? 0x3FFF : 0xFF, x, y, width, height, thick), ghost) }
            fill(Self.forms(Self.bars[sign] ?? 0, x, y, width, height, thick), tint)
            x += width + thick * 0.8
        }
    }

    /// Draws a grid of dots in a place of its own.
    mutating func lcd(_ pixels: Pixels, _ rect: CGRect) { steps.append(.pixels(pixels, rect)) }
}

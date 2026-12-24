import Foundation

/// Pieces that several players' screens share.
extension Drawing {
    mutating func cover(_ rect: CGRect, lean: Double = 0) { steps.append(.cover(rect, lean: lean)) }

    /// Dots of a one-colour display, with the faint shadow they cast on the layer behind.
    mutating func lcd(_ dots: Pixels, shadow: Double = 0.16) {
        let area = CGRect(0, 0, Double(dots.width), Double(dots.height))
        if shadow > 0 {
            var under = dots
            under.inks = dots.inks.map { $0.faded(shadow) }
            steps.append(.pixels(under, area.offsetBy(dx: 0.45, dy: 0.55)))
        }
        steps.append(.pixels(dots, area))
    }

    /// The handle for moving through a song.
    mutating func diamond(at x: Double, _ y: Double, _ size: Double) {
        let form = Form.polygon([(x, y - size), (x + size, y), (x, y + size), (x - size, y)])
        fill(form, .down(form.bounds, 0xFFFFFF, 0xC9D2DA))
        stroke(form, 0x59636C, 1)
    }

    /// A row number, large, while racing through a list.
    mutating func badge(_ words: String, in area: CGRect, _ type: Typeface) {
        let box = CGRect(at: area.midX, area.midY, max(type.size * 2.2, Double(words.count) * type.size * 0.62 + type.size), type.size * 1.7)
        fill(.round(box, type.size * 0.3), Tint(0x15181C, 0.82))
        text(words, box, type, 0xFFFFFF, .centre)
    }

    /// Something this app has to say, along the bottom.
    mutating func banner(_ words: String, in area: CGRect, _ type: Typeface, back: Tint = Tint(0x15181C, 0.92), ink: Tint = 0xFFFFFF) {
        let lines = max((Double(words.count) * type.size * 0.52 / (area.width - type.size * 1.4)).rounded(.up), 1)
        let height = lines * type.size * 1.25 + type.size * 0.8
        let box = CGRect(area.minX, area.maxY - height, area.width, height)
        fill(box, back)
        text(words, box.insetBy(dx: type.size * 0.6, dy: 0), type, ink, .centre, .wrap)
    }
}

extension Pixels {
    mutating func badge(_ words: String, _ font: PixelFont) {
        let w = font.width(words) + 13, h = font.height + 6, x = (width - w) / 2, y = (height - h) / 2
        fill(x, y, w, h, 0)
        frame(x, y, w, h)
        frame(x + 1, y + 1, w - 2, h - 2)
        text(words, x + 7, y + 4, font)
    }

    mutating func banner(_ words: String, _ font: PixelFont) {
        let lines = words.wrapped(to: width - 8, font), h = lines.count * (font.height + 1) + 4
        fill(0, height - h, width, h, 0)
        fill(0, height - h, width, 1)
        for (line, words) in lines.enumerated() { text(words, in: 4, height - h + 3 + line * (font.height + 1), width - 8, font, .centre) }
    }
}

extension String {
    /// Splits at spaces so every line fits.
    func wrapped(to width: Int, _ font: PixelFont) -> [String] {
        var lines: [String] = []
        for word in split(whereSeparator: { $0 == " " || $0 == "\n" }) {
            if let last = lines.last, font.width(last + " " + word) <= width { lines[lines.count - 1] = last + " " + word } else { lines.append(String(word)) }
        }
        return lines
    }
}

extension Drawing {
    /// Stands in for a cover that is missing or on its way.
    mutating func plainCover(_ r: CGRect, for track: Track?) {
        let seed = (track?.album ?? "").unicodeScalars.reduce(UInt32(7)) { ($0 &* 31 &+ $1.value) % 9973 }
        let pairs: [(Tint, Tint)] = [(0x5B6C8F, 0x2B3550), (0xB4685A, 0x5C2A34), (0x5F9A84, 0x24504A), (0xC79A4E, 0x6E4420), (0x8A6BAE, 0x3D2A5E), (0x6A7078, 0x2E3238)]
        let (top, bottom) = pairs[Int(seed) % pairs.count]
        fill(r, .slant(r, top, bottom))
        fill(Sign.note(CGRect(at: r.midX - r.width * 0.02, r.midY, r.width * 0.36, r.height * 0.42)), .white(0.6))
    }
}

extension Firmware {
    /// For players without a display.
    static let none = Firmware(title: "Music", visible: 1, home: [Entry("Now Playing", .nowPlaying)]) { _ in Picture() }
}

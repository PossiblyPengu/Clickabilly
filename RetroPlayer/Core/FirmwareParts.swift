import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

/// Pieces that several players' screens share.
extension Drawing {
    mutating func cover(_ rect: CGRect, lean: Double = 0) { steps.append(.cover(rect, lean: lean)) }

    /// The signs for shuffle and repeat. The box is where the last of them goes, and the other stands before it.
    mutating func modes(_ now: Showing, _ rect: CGRect, _ tint: Tint) {
        var box = rect
        if now.repeatMode != .off {
            fill(now.repeatMode == .one ? Sign.loopOnce(box) : Sign.loop(box), tint)
            box = box.offsetBy(dx: -box.width * 1.35, dy: 0)
        }
        if now.shuffle { fill(Sign.shuffle(box), tint) }
    }

    /// A clock with hands beside the time and the day, or above them where there is no room.
    mutating func clock(_ now: Showing, in area: CGRect, _ bold: Typeface, _ plain: Typeface, ink: Tint, grey: Tint) {
        let lines = (now.message ?? now.clock).split(separator: "\n").map(String.init)
        let isWide = area.width > area.height * 1.15, radius = min(area.height * (isWide ? 0.3 : 0.2), area.width * 0.2)
        let x = isWide ? area.minX + area.width * 0.23 : area.midX, y = isWide ? area.midY : area.minY + area.height * 0.32
        // White by day, black by night.
        let isDay = (6..<18).contains(now.hour), back: Tint = isDay ? 0xFFFFFF : 0x1A1C1E, front: Tint = isDay ? 0x1A1C1E : 0xFFFFFF
        let face = Form.circle(x, y, radius)
        fill(face, .down(face.bounds, back.darker(isDay ? 0.02 : 0), back.lighter(0.12)))
        stroke(face, 0x8A8F94, radius * 0.06)
        func ray(_ turn: Double, from: Double, to: Double, _ width: Double, _ tint: Tint) {
            let a = turn * 2 * .pi, dx = sin(a), dy = -cos(a), w = radius * width / 2
            let near = (x + dx * radius * from, y + dy * radius * from), far = (x + dx * radius * to, y + dy * radius * to)
            fill(.polygon([(near.0 - dy * w, near.1 + dx * w), (far.0 - dy * w, far.1 + dx * w), (far.0 + dy * w, far.1 - dx * w), (near.0 + dy * w, near.1 - dx * w)]), tint)
        }
        for mark in 0..<12 { ray(Double(mark) / 12, from: 0.78, to: 0.9, mark % 3 == 0 ? 0.08 : 0.04, front) }
        ray((Double(now.hour % 12) + Double(now.minute) / 60) / 12, from: -0.12, to: 0.5, 0.1, front)
        ray((Double(now.minute) + Double(now.second) / 60) / 60, from: -0.12, to: 0.74, 0.07, front)
        ray(Double(now.second) / 60, from: -0.16, to: 0.78, 0.03, 0xD8352A)
        fill(.circle(x, y, radius * 0.07), 0xD8352A)
        let left = isWide ? area.minX + area.width * 0.47 : area.minX, width = area.maxX - left
        var top = isWide ? area.midY - bold.size * 0.7 - plain.size * 1.3 : y + radius + bold.size * 0.7
        for (index, line) in lines.enumerated() {
            let type = index == 0 ? bold : plain, height = type.size * 1.35
            text(line, CGRect(left, top, width, height), type, index == 0 ? ink : grey, isWide ? .leading : .centre)
            top += height
        }
    }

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
    /// The signs for shuffle and repeat, in a row that ends at the right.
    mutating func modes(_ now: Showing, right: Int, _ y: Int) {
        var x = right
        if now.repeatMode == .one {
            picture("..#. .##. ..#. ..#. .###", x - 4, y)
            x -= 5
        }
        if now.repeatMode != .off {
            picture(".#..... ######. .#....# #....#. .######", x - 7, y)
            x -= 10
        }
        if now.shuffle { picture("##...##.# ..#.#..## ...#...## ..#.#..## ##...##.#", x - 9, y) }
    }

    /// A padlock, 7 by 8 dots.
    mutating func lock(_ x: Int, _ y: Int) { picture("..###.. .#...#. .#...#. ####### ###.### ###.### ####### #######", x, y) }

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
        split(separator: "\n").flatMap { paragraph in
            var lines: [String] = []
            for word in paragraph.split(separator: " ") {
                if let last = lines.last, font.width(last + " " + word) <= width { lines[lines.count - 1] = last + " " + word } else { lines.append(String(word)) }
            }
            return lines
        }
    }
}

extension Drawing {
    /// Stands in for a cover that is missing or on its way.
    mutating func plainCover(_ r: CGRect, for album: String) {
        let seed = album.unicodeScalars.reduce(UInt32(7)) { ($0 &* 31 &+ $1.value) % 9973 }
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

extension Firmware {
    /// For narrow displays.
    static func short(_ value: String) -> String { value == "Always On" ? "On" : value }
}

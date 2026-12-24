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
            picture(".....#... .######.. #....#..# #.......# #..#....# ..######. ...#.....", x - 9, y - 1)
            x -= 11
        }
        if now.shuffle { picture(".......#.. ###..##### ...##..#.. ...##..... ...##..#.. ###..##### .......#..", x - 10, y - 1) }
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
        // A window in the middle, so that nothing behind it is left cut in half along its edge.
        let lines = words.wrapped(to: width - 16, font), w = min((lines.map(font.width).max() ?? 0) + 14, width), h = min(lines.count * (font.height + 1) + 7, height)
        let x = (width - w) / 2, y = (height - h) / 2
        fill(x - 1, y - 1, w + 2, h + 2, 0)
        frame(x, y, w, h, round: true)
        for (line, words) in lines.enumerated() { text(words, in: x + 4, y + 4 + line * (font.height + 1), w - 8, font, .centre) }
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

// MARK: Tuners

extension Drawing {
    /// The marks of a dial between two frequencies, hanging from the top of the box, or standing on its foot. Whole ones reach across.
    mutating func ruler(_ r: CGRect, from: Double, to: Double, each step: Double, long every: Int = 5, short: Double = 0.55, stands: Bool = false, _ tint: Tint, _ width: Double = 1) {
        for mark in Int((from / step - 0.001).rounded(.up))...Int((to / step + 0.001).rounded(.down)) {
            let x = r.minX + r.width * (Double(mark) * step - from) / (to - from), height = mark % every == 0 ? r.height : r.height * short
            fill(CGRect(x - width / 2, stands ? r.maxY - height : r.minY, width, height), tint)
        }
    }

    /// Numbers along a dial, each in the middle of its mark.
    mutating func numbers(_ r: CGRect, from: Double, to: Double, _ list: [Int], _ type: Typeface, _ tint: Tint) {
        for number in list { text("\(number)", CGRect(r.minX + r.width * (Double(number) - from) / (to - from) - 30, r.minY, 60, r.height), type, tint, .centre) }
    }

    /// Whether a station comes in: a dot with waves at both sides.
    mutating func waves(_ x: Double, _ y: Double, _ size: Double, _ tint: Tint) {
        fill(.circle(x, y, size * 0.13), tint)
        for radius in [0.42, 0.78] { for turn in [0.0, 180] {
            fill(.arc(x, y, inner: size * (radius - 0.09), outer: size * (radius + 0.09), from: turn - 48, to: turn + 48), tint)
        } }
    }

    /// A speaker that is crossed out.
    mutating func muted(_ r: CGRect, _ tint: Tint) {
        fill(Sign.speaker(r, waves: 0), tint)
        for (a, b) in [(r.minY + r.height * 0.24, r.maxY - r.height * 0.24), (r.maxY - r.height * 0.24, r.minY + r.height * 0.24)] {
            stroke(.path([.move(CGPoint(x: r.minX + r.width * 0.66, y: a)), .line(CGPoint(x: r.maxX, y: b))]), tint, r.height * 0.13)
        }
    }
}

extension Pixels {
    /// The same in dots, 13 by 5.
    mutating func waves(_ x: Int, _ y: Int, _ ink: UInt8 = 1) { picture(".#..#...#..#. #..#.....#..# #..#..#..#..# #..#.....#..# .#..#...#..#.", x, y, ink) }

    /// 7 by 7, beside a setting.
    mutating func gear(_ x: Int, _ y: Int, _ ink: UInt8 = 1) { picture("...#... .#####. .##.##. ##...## .##.##. .#####. ...#...", x, y, ink) }

    /// 9 by 7.
    mutating func muted(_ x: Int, _ y: Int, _ ink: UInt8 = 1) { picture("...#..... ..##.#.#. ####..#.. ####.#.#. ####..... ..##..... ...#.....", x, y, ink) }

    /// The marks of a dial from 87.5 to 108, and a needle.
    mutating func ruler(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ radio: Showing.Radio, _ ink: UInt8 = 1, needle: Bool = true) {
        for mark in 88...108 {
            let tall = mark % 4 == 0 ? h : h / 2, place = x + Int((Double(w - 1) * (Double(mark) - 87.5) / 20.5).rounded())
            fill(place, y + h - tall, 1, tall, ink)
        }
        if needle { fill(x + Int((Double(w - 1) * radio.share()).rounded()) - 1, y - 2, 3, h + 2, ink) }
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

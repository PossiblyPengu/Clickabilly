import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

extension Blueprint {
    static let trail = Blueprint(width: 65, height: 63.8, depth: 20, input: .keys, firmware: .cali, isLCD: true) { skin, d in
        let k = 0.1016, white: Tint = 0xE4E5E6
        func p(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x * k, y: y * k) }
        // The volume rocker lies over the shoulder, with power and hold down the other side.
        d.behind.fill(.round(CGRect(395 * k, -4 * k, 200 * k, 60 * k), 2.6), .slant(CGRect(395 * k, 0, 200 * k, 6), 0xC9CBCD, 0x6F7276))
        let power = Form.round(CGRect(94 * k, 96 * k, 60 * k, 44 * k), 1.4), hold = Form.round(CGRect(196 * k, 38 * k, 92 * k, 40 * k), 1.4)
        d.behind.turned(-40, about: power.bounds.centre) { $0.fill(power, 0x1A1B1D) }
        d.holdSwitch(hold.bounds, 0x2A2C30, dx: 1.5, dy: -0.75, angle: -26, reach: 1.6)
        // Rubber wraps the right side.
        let wing = Form.path([.move(p(330, 24)), .curve(p(440, 2), p(560, 10), p(596, 50)), .curve(p(640, 130), p(652, 330), p(622, 440)), .curve(p(608, 520), p(580, 562), p(548, 558)), .curve(p(500, 548), p(480, 556), p(430, 580)), .line(p(300, 400)), .close])
        d.body(wing, 0x1B1C1E, .matte, roll: 2.2)
        let shell = Form.path([.move(p(1, 336)), .curve(p(4, 176), p(130, 58), p(330, 23)), .curve(p(424, 6), p(548, 30), p(580, 84)), .curve(p(604, 140), p(590, 182), p(556, 206)), .curve(p(526, 230), p(530, 268), p(533, 336)),
                               .curve(p(532, 498), p(424, 628), p(265, 628)), .curve(p(106, 628), p(2, 500), p(1, 336)), .close])
        d.outline = shell
        d.art.group(blur: 0.8) { $0.fill(shell.moved(0.3, 0.6), .black(0.6)) }
        d.art.fill(shell, .slant(shell.bounds, white.lighter(0.7), white, white.darker(0.2)))
        d.art.stroke(shell, .slant(shell.bounds, .white(0.9), .black(0.35)), 0.3)
        d.art.group(clip: shell) { a in a.group(blur: 1.4) { $0.stroke(shell, .slant(shell.bounds, .white(0.6), .black(0.35)), 2.6) } }
        // A black ring round a porthole.
        let x = 266 * k, y = 336 * k
        d.art.fill(.circle(x, y, 24.4), .radial(Ink.stops([(0, 0x0E0F10), (0.74, 0x0B0B0C), (0.86, 0x3C3E41), (0.97, 0x55585B), (1, 0x2A2B2D)]), CGPoint(x: x, y: y), 24.4))
        let rim = Form.circle(280 * k, 335 * k, 17.8), glass = Form.circle(280 * k, 335 * k, 15.7)
        d.art.fill(rim, .slant(rim.bounds, 0x63666A, 0xA9ACB0, 0x7C7F83))
        d.art.fill(glass, .slant(glass.bounds, 0xAEB2B5, 0xD9DCDD, 0xF0F1F1))
        d.art.stroke(glass, .slant(glass.bounds, .black(0.55), .white(0.8)), 0.35)
        d.display(CGRect(at: 279 * k, 330 * k, 23.4, 15.9), pixels: (100, 68), bezel: CGRect(at: 279 * k, 330 * k, 23.4, 15.9), corner: 0.3, colour: 0xD2D6D7, sunk: false)
        d.lcdBack(0xD2D6D7)
        // Menu, and a stick that goes four ways and in.
        let menu = Form.round(d.at(366 * k, 95 * k, 9.4, 4.8), 2.4)
        d.raised(menu, 0xC4C6C8, height: 0.4)
        let sx = 503 * k, sy = 128 * k
        d.art.fill(.circle(sx, sy, 7.4), .down(d.at(sx, sy, 14.8, 14.8), white.darker(0.2), white.lighter(0.6)))
        let ink: Tint = 0x1B1C1E
        d.art.fill(Sign.pause(d.at(sx - 0.85, sy - 6, 1, 1.3)) + Sign.play(d.at(sx + 0.75, sy - 6, 1.4, 1.3)), ink)
        d.art.fill(CGRect(at: sx, sy + 6.1, 1.3, 1.3), ink)
        d.art.fill(Sign.rewind(d.at(sx - 5.9, sy, 2.9, 1.4)), ink)
        d.art.fill(Sign.forward(d.at(sx + 5.8, sy, 2.9, 1.4)), ink)
        d.art.fill(.circle(sx, sy, 3.6), 0x0E0F10)
        d.raised(.circle(sx, sy, 2.7), 0xD3D5D7, height: 0.7, shine: 0.8)
        d.key(menu, .menu, "Menu", reach: 1.8)
        d.compass(sx, sy, inner: 3, outer: 9, [(.up, "Play or pause, or up"), (.right, "Next"), (.down, "Stop, or down"), (.left, "Previous, or back")], repeats: true)
        d.key(.circle(sx, sy, 3.4), .select, "Stick", reach: 0)
        d.key(.rect(CGRect(38, -4, 9.6, 6)), .quieter, "Volume down", reach: 0.4, repeats: true, sinks: false)
        d.key(.rect(CGRect(48, -4, 13, 6)), .louder, "Volume up", reach: 0.4, repeats: true, sinks: false)
        d.key(.rect(CGRect(5, 6, 12, 8)), .power, "Turn the display off", sinks: false)
        d.shine(glass, 0.3, at: 0.35)
    }

    static let origin = Blueprint(width: 63.5, height: 89, depth: 16, input: .keys, firmware: .pioneer, isLCD: true, hasMenus: false) { skin, d in
        let w = 63.5, h = 89.0, tint = Tint(skin.body), rubber: Tint = 0x303234, white: Tint = 0xE9EAEC, x = 31.7, y = 50.2
        for left in [19.0, 30, 41.6] { d.edgeKey(CGRect(left, -1.2, 7, 2.4), Tint(0x1A1B1C)) }
        d.behind.fill(.round(CGRect(8, -0.5, w - 16, 3), 1), Tint(0x111213))
        d.body(.round(CGRect(0, 0, w, h), 4.2), tint, .matte, roll: 1.6)
        // The little door for a memory card.
        d.art.stroke(.path([.move(CGPoint(x: 41.4, y: h - 0.4)), .line(CGPoint(x: 41.4, y: 82.6)), .line(CGPoint(x: w - 0.4, y: 82.6))]), .black(0.55), 0.35)
        d.art.stroke(.path([.move(CGPoint(x: 41.75, y: h - 0.8)), .line(CGPoint(x: 41.75, y: 82.95)), .line(CGPoint(x: w - 0.6, y: 82.95))]), .white(0.16), 0.2)
        // A shiny black hood over the display, tucked under the ring.
        let hood = Form.path([.move(CGPoint(x: 13.6, y: 0.2)), .line(CGPoint(x: 52.6, y: 0.2)), .curve(CGPoint(x: 53.2, y: 12), CGPoint(x: 53.4, y: 24), CGPoint(x: 53.6, y: 36)), .line(CGPoint(x: 12, y: 36)), .curve(CGPoint(x: 12.4, y: 24), CGPoint(x: 13, y: 12), CGPoint(x: 13.6, y: 0.2)), .close])
        d.art.group(blur: 0.5) { $0.stroke(hood, .black(0.6), 0.9) }
        d.art.fill(hood, .down(hood.bounds, at: [(0, 0x2A2B2D), (0.12, 0x131415), (0.6, 0x0D0E0F), (1, 0x3A3B3D)]))
        d.art.stroke(hood, .slant(hood.bounds, .white(0.3), .black(0.5)), 0.2)
        d.art.text("DIGITAL", CGRect(at: x + 0.8, 3.5, 26, 3), Typeface(.neueBold, 2.4), white, .centre)
        let frame = Form.round(CGRect(15, 5.8, 36, 15.8), 0.9)
        d.art.fill(frame, .slant(frame.bounds, 0x55595A, 0x404444, 0x33373A))
        d.display(CGRect(17.6, 8.3, 31, 10.9), pixels: (170, 60), bezel: CGRect(17.1, 7.8, 32, 11.9), corner: 0.3, colour: 0x2B322D)
        d.lcdBack(0x8FA294)
        // The big metal ring, with rubber keys let into it.
        let ring = Form.joined(.circle(x, y, 24.2), .circle(x, y, 15.1))
        d.art.group(blur: 0.7) { $0.fill(.circle(x + 0.3, y + 0.5, 24.4), .black(0.6)) }
        d.art.fill(ring, .conic(Ink.stops([(0, 0xA8ABAD), (0.1, 0x86898C), (0.25, 0xA6A9AB), (0.4, 0xCACCCE), (0.55, 0xB5B8BA), (0.7, 0xD8DADB), (0.85, 0x95999B), (1, 0xA8ABAD)]), CGPoint(x: x, y: y)))
        d.art.stroke(.circle(x, y, 24.2), .slant(d.at(x, y, 48.4, 48.4), .white(0.9), .black(0.5)), 0.3)
        d.art.fill(.circle(x, y, 15.1), .slant(d.at(x, y, 30.2, 30.2), 0xE3E5E6, 0x8F9294))
        d.art.fill(.circle(x, y, 14.3), 0x0F0F11)
        for (from, to, key, label) in [(-131.0, -98.0, Device.Key.quieter, "Volume down"), (-82, -49, .louder, "Volume up"), (165, 195, .shuffle, "Random"), (121, 151, .repeats, "Repeat"), (77, 104, .repeats, "A to B: repeat")] {
            let form = Form.arc(x, y, inner: 17, outer: 22.6, from: from, to: to)
            d.art.stroke(form, .black(0.75), 0.9)
            d.raised(form, rubber, height: 0.35, shine: 0.2)
            d.key(form, key, label, reach: 1.4, repeats: key == .quieter || key == .louder)
        }
        func on(_ angle: Double, _ r: Double) -> CGPoint { CGPoint(x: x + cos(angle * .pi / 180) * r, y: y + sin(angle * .pi / 180) * r) }
        let less = on(-114.5, 19.8), more = on(-65.5, 19.8)
        d.art.turned(-24, about: less) { $0.fill(CGRect(at: less.x, less.y,  1.9, 0.45), .white(0.5)) }
        d.art.turned(24, about: more) { $0.fill([.rect(CGRect(at: more.x, more.y, 1.9, 0.45)), .rect(CGRect(at: more.x, more.y, 0.45, 1.9))], .white(0.5)) }
        // Silver again in the middle: one plate that rocks four ways.
        d.raised(.circle(x, y, 13.4), 0xC2C6CA, height: 0.9, shine: 0.6)
        d.art.fill(.circle(x, y, 13.2), .slant(d.at(x, y, 26.4, 26.4), 0x8F9499, 0xC9CDD0, 0xF2F3F4))
        for angle in [45.0, 135, 225, 315] {
            let a = on(angle, 5.2), b = on(angle, 10.6)
            d.art.stroke(.path([.move(CGPoint(x: a.x + 0.2, y: a.y + 0.25)), .line(CGPoint(x: b.x + 0.2, y: b.y + 0.25))]), .white(0.9), 0.9)
            d.art.stroke(.path([.move(a), .line(b)]), .black(0.5), 0.75)
        }
        let grey: Tint = 0x5E6368
        d.art.fill(Sign.playPause(d.at(x, y - 8.4, 3.6, 1.7)), grey)
        d.art.fill(Sign.rewind(d.at(x - 8.4, y, 3.2, 2)), grey)
        d.art.fill(Sign.forward(d.at(x + 8.4, y, 3.2, 2)), grey)
        d.art.stroke(.rect(d.at(x, y + 8.2, 1.8, 1.8)), grey, 0.4)
        d.compass(x, y, inner: 0, outer: 13.6, [(.play, "Play or pause"), (.next, "Next"), (.stop, "Stop"), (.previous, "Previous")])
        // What it says round the ring.
        let print = Typeface(.neueBold, 2.1)
        d.art.text("VOL", CGRect(at: x + 0.6, 23.7, 10, 2.6), Typeface(.neueMedium, 2), .white(0.75), .centre)
        d.art.turned(-86, about: CGPoint(x: 5, y: 50.4)) { $0.text("RANDOM", CGRect(at: 5, 50.4, 16, 3), print, white, .centre) }
        d.art.turned(44, about: CGPoint(x: 12.4, y: 69.4)) { $0.text("REPEAT", CGRect(at: 12.4, 69.4, 14, 3), print, white, .centre) }
        d.art.text("A", CGRect(at: x - 2.6, 77, 3, 3), print, white, .centre)
        d.art.text("B", CGRect(at: x + 2.6, 77, 3, 3), print, white, .centre)
        d.art.fill(CGRect(at: x, 77, 1.9, 0.3), white)
        for side in [-1.0, 1] { d.art.fill(.polygon([(x + side * 1.5, 77), (x + side * 0.7, 76.4), (x + side * 0.7, 77.6)]), white) }
        for (i, letter) in "DIGITAL STEREO".enumerated() {
            let p = on(38 - Double(i) * 4.7, 19.9)
            d.art.turned(128 - Double(i) * 4.7 - 180, about: p) { $0.text(String(letter), CGRect(at: p.x, p.y, 3, 3), Typeface(.neueMedium, 2), .black(0.42), .centre) }
        }
        d.shine(frame, 0.14, at: 0.6)
    }
}

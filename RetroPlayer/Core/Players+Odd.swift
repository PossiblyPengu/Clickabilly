import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

extension Blueprint {
    static let dice = Blueprint(width: 24, height: 72.6, depth: 8, input: .keys, firmware: .mobiblu) { skin, d in
        // A 24 mm cube with its three working sides rolled out one below the other: display, dial, and menu keys.
        let side = 24.0, step = 24.3, tint = Tint(skin.body), dial = Tint(skin.control), ink = Tint(skin.controlText), isDark = tint.brightness < 0.3
        d.behind.fill(CGRect(1, 1, side - 2, step * 3 - 2.4), 0x0B0B0C)
        d.body(.round(CGRect(0, 0, side, step * 3 - 0.3), 1.8), tint, .metal, roll: 0.4)
        for face in 0..<3 {
            // Folded from one strip of aluminium, so every side is rounded at the top and bottom.
            let r = CGRect(0, Double(face) * step, side, side), form = Form.round(r, 1.5)
            d.art.fill(form, .down(r, at: [(0, tint.darker(0.35)), (0.035, tint.lighter(0.4)), (0.1, tint.lighter(0.12)), (0.16, tint), (0.9, tint.darker(0.04)), (0.96, tint.darker(0.2)), (1, tint.darker(0.5))]))
            d.art.stroke(form, .black(0.35), 0.15)
            if face > 0 { d.art.fill(CGRect(1, Double(face) * step - 0.45, side - 2, 0.6), .black(0.75)) }
        }
        // The display's side is black glass in a thin rim.
        let glass = CGRect(1.5, 1.5, 21, 21)
        d.art.fill(.round(glass.insetBy(dx: -0.35, dy: -0.35), 2.8), .slant(glass, .black(0.5), .white(0.6)))
        d.display(CGRect(4.2, 3.6, 15.6, 11.7), pixels: (88, 66), bezel: glass, corner: 2.5, colour: 0x07090D, sunk: false)
        d.art.text("CUBE", CGRect(at: 12, 19, 14, 2.6), Typeface(.neueBold, 1.9), .white(0.5), .centre)
        // The dial: volume above and below, songs at the sides.
        let c = CGPoint(x: 12, y: step + 12), pale = dial.brightness > 0.6
        d.art.group(blur: 0.4) { $0.stroke(.circle(c.x, c.y, 8.8), .black(0.5), 0.6) }
        d.raised(.circle(c.x, c.y, 8.5), dial, height: 0.35, shine: 0.5)
        d.art.group(blur: 0.5) { $0.stroke(.circle(c.x, c.y, 8), pale ? .black(0.12) : .white(0.12), 0.7) }
        let mark: Tint = pale ? ink.darker(0.25) : ink
        d.art.fill(Sign.plus(CGRect(at: c.x, c.y - 6, 1.7, 1.7), 0.35), mark)
        d.art.fill(Sign.minus(CGRect(at: c.x, c.y + 6, 1.7, 1.7), 0.35), mark)
        d.art.fill(Sign.rewind(CGRect(at: c.x - 5.9, c.y, 2.2, 1.2)), mark)
        d.art.fill(Sign.forward(CGRect(at: c.x + 5.9, c.y, 2.2, 1.2)), mark)
        d.compass(c.x, c.y, inner: 3.6, outer: 8.7, [(.up, "Plus: volume up, or up"), (.right, "Next, or open"), (.down, "Minus: volume down, or down"), (.left, "Previous, or back")], repeats: true)
        let middle = Form.circle(c.x, c.y, 3.4)
        d.art.stroke(middle, .black(0.4), 0.25)
        d.raised(middle, dial.lighter(0.1), height: 0.3, shine: 0.6)
        d.art.fill(Sign.playPause(CGRect(at: c.x, c.y, 2.9, 1.3)), mark)
        d.key(middle, .play, "Play or pause, or open")
        // The other side: a pill with two keys in it.
        let pill = CGRect(3.8, step * 2 + 9, 16.4, 6)
        d.art.group(blur: 0.4) { $0.stroke(.round(pill, 3), .black(0.5), 0.6) }
        d.art.fill(.round(pill, 3), .slant(pill, dial.lighter(0.1), dial, dial.darker(0.1)))
        let round = Form.circle(7, step * 2 + 12, 2.1), bar = Form.round(CGRect(10.7, step * 2 + 10.1, 8.2, 3.8), 1.9)
        d.raised(round, dial.lighter(0.08), height: 0.3, shine: 0.6)
        d.raised(bar, dial.lighter(0.08), height: 0.3, shine: 0.6)
        d.art.text("A-B", CGRect(at: 7, step * 2 + 12, 4, 2), Typeface(.neueBold, 1.15), mark, .centre)
        d.art.text("MENU", CGRect(at: 14.8, step * 2 + 12, 8, 2.4), Typeface(.neueBold, 1.7), mark, .centre)
        d.key(round, .repeats, "A-B: repeat", reach: 1.6)
        d.key(bar, .menu, "Menu", reach: 1.4)
        d.shine(.round(glass, 2.5), isDark ? 0.12 : 0.16, at: 0.45)
    }

    static let wristy = Blueprint(width: 62, height: 60, depth: 19, input: .keys, firmware: .wristAudio, isLCD: true, hasMenus: false) { skin, d in
        // Measured from a photo taken straight on, from the middle of the face.
        let cx = 36.6, cy = 30.0, tint = Tint(skin.body), isPale = tint.brightness > 0.55, isCloth = skin.colour == "Camouflage"
        let resin: Tint = isPale ? 0x8C9096 : 0x2A2B2D, steel: Tint = isPale ? 0xC9CCCF : isCloth ? 0x2B2D2F : 0x77787A, lit = Tint(skin.controlText), black: Tint = 0x17181A
        func at(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: cx + x, y: cy + y) }
        func around(_ angle: Double, _ r: Double) -> CGPoint { at(cos(angle * .pi / 180) * r, sin(angle * .pi / 180) * r) }
        // The strap runs off both ways, past the edge of the screen.
        d.overhang = 120
        for flip in [-1.0, 1] {
            func r(_ x: Double, _ from: Double, _ width: Double, _ length: Double) -> CGRect { CGRect(cx + x, flip < 0 ? cy - from - length : cy + from, width, length) }
            let cloth = r(-13.5, 24, 27, 130), base: Tint = isCloth ? 0x5E6342 : isPale ? 0x6B6E74 : 0x232628
            d.behind.fill(cloth, .across(cloth, base.darker(0.35), base.lighter(0.08), base, base.darker(0.4)))
            if isCloth {
                d.behind.group(clip: .rect(cloth)) { a in
                    for spot in 0..<44 {
                        let u = Double((spot * 37) % 27) - 13, v = Double((spot * 53) % 130), s = 3 + Double(spot % 5)
                        a.turned(Double(spot * 41), about: CGPoint(x: cx + u, y: cy + flip * (24 + v))) { $0.fill(.oval(CGRect(at: cx + u, cy + flip * (24 + v), s * 1.7, s)), [Tint(0x2F3524), 0x8B8456, 0x3F2F22][spot % 3].faded(0.9)) }
                    }
                }
            }
            for x in [-12.4, 12.1] { for stitch in 0..<60 { d.behind.fill(r(x, 28 + Double(stitch) * 2.1, 0.3, 1.2), base.lighter(0.35).faded(0.8)) } }
            // Weave.
            for line in 0..<86 { d.behind.fill(r(-13.5, 25 + Double(line) * 1.5, 27, 0.25), .black(0.12)) }
            let pad = r(-15, 27.5, 30, 9.5), hard: Tint = isPale ? 0xAEB2B7 : 0x6E7276
            d.behind.group(blur: 1) { $0.fill(.round(pad.offsetBy(dx: 0.6, dy: 1.2), 3), .black(0.6)) }
            d.behind.fill(.round(pad, 3), .down(pad, at: [(0, hard.darker(0.3)), (0.2, hard.lighter(0.55)), (0.45, hard), (0.8, hard.darker(0.35)), (1, hard.darker(0.6))]))
            d.behind.stroke(.round(pad, 3), .black(0.5), 0.25)
        }
        // The plug for its headphones clips on at the left.
        let plug = Form.polygon([(2.4, 18), (6, 12.6), (15, 9.8), (19, 14), (19, 46), (14, 50.8), (9.6, 50.6), (2.2, 48.6), (0.8, 45)])
        d.behind.fill(plug, .across(CGRect(0.8, 10, 14, 40), black.lighter(0.1), black.lighter(0.25), black, black.darker(0.4)))
        d.behind.stroke(plug, .black(0.7), 0.3)
        let grip = Form.round(CGRect(5.4, 16, 7, 18), 1.8)
        d.behind.fill(grip, .slant(grip.bounds, 0x4A4D51, 0x26282B, 0x121314))
        d.behind.stroke(grip, .slant(grip.bounds, .white(0.35), .black(0.7)), 0.3)
        d.behind.fill(.circle(6.2, 46.4, 1.7), 0x050506)
        // An eight-sided resin case with a screw at each corner.
        let shape: [(Double, Double)] = [(-10.6, -28.6), (10.6, -28.6), (15, -23.4), (20.4, -19.6), (24.2, -12), (25, -4), (25, 5), (23.4, 13), (19.6, 19.8), (15, 23.4), (10.6, 28.6), (-10.6, 28.6), (-15, 23.4), (-19.8, 19.6), (-23.4, 13), (-24.4, 5), (-24.4, -4), (-23.4, -12), (-19.8, -19.6), (-15, -23.4)]
        d.body(.polygon(shape.map { (cx + $0.0, cy + $0.1) }), resin, .matte, roll: 1.6)
        for x in [-1.0, 1] { for y in [-1.0, 1] {
            let corner = Form.polygon([(12.5, 18.4), (17.4, 14.6), (21.4, 17.2), (16.6, 22)].map { (cx + $0.0 * x, cy + $0.1 * y) })
            d.art.fill(corner, .slant(corner.bounds, steel.lighter(0.3), steel, steel.darker(0.3)))
            d.art.stroke(corner, .black(0.4), 0.2)
            let screw = at(17.1 * x, 18.1 * y)
            d.art.fill(.circle(screw.x, screw.y, 1.6), .black(0.55))
            d.art.fill(.circle(screw.x, screw.y, 1.25), .slant(CGRect(at: screw.x, screw.y, 2.5, 2.5), 0xD9DCDF, 0x6D7175))
            d.art.turned(35 * x * y, about: screw) { $0.fill(CGRect(at: screw.x, screw.y, 1.9, 0.35), .black(0.7)) }
        } }
        // Its keys on the edge: light at the right, date below it.
        for (angle, key, label) in [(-4.0, Device.Key.light, "Light"), (27, .info, "Date and time")] {
            let form = Form.arc(cx, cy, inner: 23.4, outer: 26.2, from: angle - 7, to: angle + 7)
            d.raised(form, black.lighter(0.15), height: 0.4, shine: 0.3)
            d.key(form, key, label, reach: 3)
        }
        // A bright ring round a grey face.
        let ring = Form.circle(cx, cy, 21.8)
        d.art.group(blur: 0.8) { $0.stroke(ring, .black(0.6), 1) }
        d.art.fill(ring, .conic(Ink.stops([(0, steel.lighter(0.2)), (0.15, steel.darker(0.2)), (0.3, steel.lighter(0.55)), (0.5, steel.lighter(0.1)), (0.63, steel.lighter(0.75)), (0.8, steel), (1, steel.lighter(0.2))]), at(0, 0)))
        let face = Form.circle(cx, cy, 20.8)
        d.art.fill(face, .slant(face.bounds, steel.lighter(0.18), steel, steel.darker(0.16)))
        d.art.stroke(face, .slant(face.bounds, .black(0.5), .white(0.5)), 0.3)
        let print: Tint = isCloth ? lit : isPale ? 0x35383C : .black(0.8), big = Typeface(.neueBold, 1.9)
        d.curved("WRIST AUDIO PLAYER", cx, cy, 19.5, at: -122, big, print)
        d.curved("LIGHT ▴", cx, cy, 19.4, at: -2, big, print)
        d.curved("VOLUME ▾", cx, cy, 19.4, at: 151, big, print, inward: true)
        d.curved("DATE ▾", cx, cy, 19.4, at: 78, big, print, inward: true)
        // The window: an arch above, with a bay in its floor for the round keys.
        func window(_ r: Double, _ i: Double) -> Form {
            let left = around(180 + 16, r), right = around(-27, r)
            var path: [Form.Segment] = [.move(CGPoint(x: left.x + i * 0.2, y: cy - 0.4 - i)), .line(CGPoint(x: left.x, y: left.y))]
            let count = 6, step = (137.0) / Double(count), pull = 4.0 / 3 * tan(step * .pi / 720) * r
            for index in 0..<count {
                let a = 196 + Double(index) * step, b = a + step, p = around(a, r), q = around(b, r), u = a * .pi / 180, v = b * .pi / 180
                path.append(.curve(CGPoint(x: p.x - sin(u) * pull, y: p.y + cos(u) * pull), CGPoint(x: q.x + sin(v) * pull, y: q.y - cos(v) * pull), q))
            }
            path += [.line(CGPoint(x: right.x - 0.2, y: right.y + 0.6 - i * 0.3)), .line(at(9.6 - i * 0.4, -3.6 - i)), .curve(at(6.4, -3.6 - i), at(3.2 - i * 0.3, -1.6 - i), at(1.4 - i * 0.6, -0.4 - i)), .close]
            return .path(path)
        }
        let frame = window(18.7, 0), pane = window(17.7, 0.9)
        d.art.group(blur: 0.4) { $0.stroke(frame, .slant(frame.bounds, .black(0.7), .white(0.8)), 0.9) }
        d.art.fill(frame, 0x0B0C0D)
        // The display ends above the printed line at the bottom.
        let lcd = Tint(0xB3BEAF)
        d.art.group(clip: pane) { a in
            a.fill(.circle(cx + 1.4, cy, 16.4), .slant(pane.bounds, lcd.lighter(0.15), lcd, lcd.darker(0.08)))
            a.fill(CGRect(cx - 20, cy - 3.3, 24, 4), 0x0B0C0D)
        }
        d.curved("WATER RESISTANT", cx, cy, 16.9, at: -150, Typeface(.neueBold, 1.25), isPale ? 0x86B9F2 : isCloth ? lit : 0x4F86D9)
        d.art.text("MP3-32MB", CGRect(cx - 9.6, cy - 3.3, 9, 2.2), Typeface(.neueBold, 1.6), 0xF2C32E, .centre)
        d.glass = .init(frame: CGRect(cx - 14.6, cy - 16.6, 28, 13.3), pixels: CGSize(width: 280, height: 133))
        // MODE, two for the volume, and the round one for the songs.
        func capsule(_ form: Form, _ key: Device.Key, _ label: String, reach: Double = 0.6, repeats: Bool = false) {
            let box = form.bounds
            d.art.stroke(form, .slant(box, .black(0.6), .white(0.7)), 0.9)
            d.raised(form, black, height: 0.7, shine: 0.45)
            d.key(form, key, label, reach: reach, repeats: repeats)
        }
        capsule(.round(CGRect(at: cx - 8.1, cy + 4.3, 12, 3.7), 1.8), .info, "Mode: player or time")
        d.art.text("MODE", CGRect(at: cx - 8.1, cy + 4.3, 10, 3), Typeface(.neueBold, 2.3), isCloth ? lit : 0x5AA2EE, .centre)
        for (x, y, key, label, flip) in [(-9.3, 10.5, Device.Key.quieter, "Volume down", 1.0), (-1.9, 13.2, .louder, "Volume up", -1)] {
            capsule(.circle(cx + x, cy + y, 3), key, label, reach: 1, repeats: true)
            d.art.fill(Sign.speaker(CGRect(at: cx + x - 0.6, cy + y, 1.7, 2.2), waves: 0), .white(0.85))
            d.art.stroke(.path([.move(at(x + 0.8, y - 1.3)), .curve(at(x + 1.7, y - 0.5), at(x + 1.7, y + 0.5), at(x + 0.8, y + 1.3))]), .white(flip < 0 ? 0.85 : 0), 0.4)
        }
        let p = at(9.1, 6.4)
        capsule(.circle(p.x, p.y, 7.4), .shuffle, "Shuffle")
        d.parts.removeLast()
        d.art.fill(.circle(p.x, p.y, 7.2), .radial(Ink.stops([(0, 0x1C1D1F), (0.62, 0x17181A), (0.75, 0x35373A), (1, 0x141517)]), CGPoint(x: p.x - 0.8, y: p.y - 1), 7.6))
        for (from, to, key, label, sign) in [(-112.0, 8.0, Device.Key.next, "Next, or hold to search", true), (68, 188, .previous, "Previous, or hold to search", false)] {
            let quarter = Form.arc(p.x, p.y, inner: 4.7, outer: 7, from: from, to: to), mid = (from + to) / 2 * .pi / 180
            d.art.stroke(quarter, .slant(quarter.bounds, .white(0.45), .black(0.8)), 0.25)
            let spot = CGRect(at: p.x + cos(mid) * 5.85, p.y + sin(mid) * 5.85, 2, 1.2)
            d.art.fill(sign ? Sign.next(spot) : Sign.previous(spot), .white(0.85))
            d.key(quarter, key, label, reach: 0.4)
        }
        let play = Form.circle(p.x, p.y, 4.3)
        d.raised(play, black.lighter(0.06), height: 0.5, shine: 0.45)
        d.art.fill(Sign.play(CGRect(at: p.x - 1.5, p.y, 2, 2.3)), .white(0.92))
        d.art.fill(CGRect(at: p.x + 1.5, p.y, 1.8, 1.8), .white(0.92))
        d.key(play, .play, "Play or stop")
        d.shine(pane, 0.14, at: 0.4)
    }
}

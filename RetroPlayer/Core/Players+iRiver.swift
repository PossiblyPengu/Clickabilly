import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

extension Blueprint {
    static let groove = Blueprint(width: 54, height: 95.5, depth: 16, input: .pad, firmware: .h10) { skin, d in
        let w = 54.0, h = 95.5, tint = Tint(skin.body), dark: Tint = 0x232427, x = w / 2 + 0.6, plate = Tint(skin.control), isPale = plate.brightness > 0.6
        // The sides curve away, black between two bright edges.
        d.edgeKey(CGRect(-0.7, 11.5, 1.6, 9), 0x6B6F75)
        d.holdSwitch(CGRect(11.4, -0.6, 7, 1.4), 0x5C6066, dx: 1.5)
        for (top, length) in [(6.6, 12.0), (18.9, 12.6), (31.8, 12)] { d.edgeKey(CGRect(w - 0.9, top, 1.7, length), 0x5C6066) }
        d.body(.round(CGRect(0, 0, w, h), 2.4), dark, .gloss, roll: 1.4)
        for left in [0.0, w - 3.4] {
            let side = CGRect(left, 0.6, 3.4, h - 1.2)
            d.art.group(clip: d.outline) { a in
                a.fill(side, left == 0 ? .across(side, at: [(0, 0x08090A), (0.5, 0x3C3E43), (0.82, 0x101113), (0.84, 0xF3F4F5), (1, 0x9FA3A8)]) : .across(side, at: [(0, 0xF3F4F5), (0.16, 0x9FA3A8), (0.18, 0x2E3034), (0.55, 0x44474C), (1, 0x08090A)]))
            }
        }
        // The painted front.
        let front = Form.rect(CGRect(3.4, 0, w - 6.8, h - 4.2)), foot = CGRect(3.4, h - 4.2, w - 6.8, 4.2)
        d.art.fill(front, .slant(front.bounds, tint.lighter(0.3), tint.lighter(0.04), tint.darker(0.12)))
        d.art.fill(foot, .down(foot, tint.lighter(0.15), tint.darker(0.3)))
        d.art.fill(.polygon([(15, h), (16.6, h - 1.1), (w - 15.6, h - 1.1), (w - 14, h)]), 0x36383C)
        // A dark frame runs down round the strip like a T.
        let panel = Form.path([.move(CGPoint(x: 7.1, y: 4.2)), .line(CGPoint(x: 47.7, y: 4.2)), .line(CGPoint(x: 47.7, y: 47.4)), .line(CGPoint(x: x + 8.3, y: 47.4)), .line(CGPoint(x: x + 8.3, y: 78.4)),
                               .curve(CGPoint(x: x + 8.3, y: 88.4), CGPoint(x: x - 8.3, y: 88.4), CGPoint(x: x - 8.3, y: 78.4)), .line(CGPoint(x: x - 8.3, y: 47.4)), .line(CGPoint(x: 7.1, y: 47.4)), .close])
        d.art.stroke(panel.moved(0.15, 0.2), .slant(panel.bounds, .black(0.25), .white(0.8)), 0.9)
        d.art.fill(panel, isPale ? .slant(panel.bounds, plate.lighter(0.45), plate, plate.darker(0.18)) : .slant(panel.bounds, 0x8E9196, 0x3B3D41, 0x27292C))
        // The window lies deep, with bevelled sides.
        let outer = CGRect(10.4, 6.4, 33.8, 30.4), inner = CGRect(13.3, 7.8, 28, 27.6)
        d.art.fill(.polygon([(outer.minX, outer.minY), (outer.maxX, outer.minY), (inner.maxX, inner.minY), (inner.minX, inner.minY)]), 0x1D1E21)
        d.art.fill(.polygon([(outer.minX, outer.minY), (inner.minX, inner.minY), (inner.minX, inner.maxY), (outer.minX, outer.maxY)]), 0x3D3F43)
        d.art.fill(.polygon([(outer.maxX, outer.minY), (outer.maxX, outer.maxY), (inner.maxX, inner.maxY), (inner.maxX, inner.minY)]), 0x63666B)
        d.art.fill(.polygon([(outer.minX, outer.maxY), (inner.minX, inner.maxY), (inner.maxX, inner.maxY), (outer.maxX, outer.maxY)]), 0x85898E)
        d.display(CGRect(13.8, 8.1, 27, 27), pixels: (128, 128), bezel: inner, corner: 0.3)
        // Back on the left, on to the next thing on the right.
        for (left, key, label) in [(7.1, Device.Key.menu, "Back"), (35.8, .select, "Select")] {
            let form = Form.rect(CGRect(left, 43.1, 11.9, 4.2))
            d.art.fill(form, isPale ? .slant(form.bounds, plate.lighter(0.4), plate.darker(0.12)) : .slant(form.bounds, 0x55585D, 0x2C2E31))
            d.art.stroke(form, .black(0.9), 0.35)
            d.art.stroke(form.inset(0.35), .white(0.14), 0.16)
            let glyph = d.at(left + 5.9, 45.2, 2.6, 1.8), sign: Tint = isPale ? 0x3A3D41 : 0xE3E6EA
            if key == .menu { d.art.fill(Sign.arrowLeft(glyph), sign) } else { d.art.stroke(.circle(glyph.midX, glyph.midY, 0.75), sign, 0.4) }
            d.key(form, key, label, reach: 1.6)
        }
        // The strip.
        let slot = Form.round(CGRect(x - 6.7, 46.9, 13.4, 37.6), 6.5), strip = Form.round(CGRect(x - 5.9, 48, 11.8, 35.4), 5.8)
        d.art.fill(slot, isPale ? .down(slot.bounds, plate.darker(0.5), plate.lighter(0.3)) : .down(slot.bounds, 0x0A0A0B, 0x3D3F43))
        d.art.stroke(slot, .slant(slot.bounds, .white(0.35), .black(0.3), .white(0.6)), 0.25)
        let pad = isPale ? plate.lighter(0.35) : plate, ink = isPale ? Tint(skin.controlText) : pad.lighter(0.55)
        d.art.fill(strip, .slant(strip.bounds, pad.lighter(0.06), pad.darker(0.14)))
        d.art.fill(Sign.chevronUp(d.at(x, 52.7, 7, 2.2), 0.6), ink)
        d.art.fill(Sign.chevronDown(d.at(x, 78.7, 7, 2.2), 0.6), ink)
        for dot in 0..<5 {
            d.art.fill(.circle(x + 0.15, 58 + Double(dot) * 3.9 + 0.2, 0.62), isPale ? .white(0.7) : .black(0.35))
            d.art.fill(.circle(x, 58 + Double(dot) * 3.9, 0.6), ink)
        }
        d.parts.append(.init(form: slot, action: .pad([.up, nil, .down, nil], middle: nil), label: "Touch strip", reach: 1, sinks: false))
        d.key(.rect(CGRect(-3, 11, 4.2, 10)), .power, "Turn the display off", reach: 1, sinks: false)
        for (top, length, key, label) in [(6.6, 12.0, Device.Key.previous, "Previous"), (18.9, 12.6, .play, "Play or pause"), (31.8, 12, .next, "Next")] {
            d.key(.rect(CGRect(w - 1.6, top, 4.8, length)), key, label, reach: 1, sinks: false)
        }
        d.shine(.rect(outer), 0.1, at: 0.5)
    }

    static let prism = Blueprint(width: 80, height: 32, depth: 25, input: .keys, firmware: .ifp, isLCD: true) { skin, d in
        let w = 80.0, h = 32.0, tint = Tint(skin.body), isDark = tint.brightness < 0.45, ink: Tint = isDark ? 0xE8EBEE : 0x2B2D31
        // Three keys on the slope behind: play, sound, mode.
        for left in [17.0, 28.4, 39.8] { d.edgeKey(CGRect(left, -0.7, 7, 1.7), tint.lighter(0.1)) }
        // Seen from above, a three-sided bar shows its flat front and a little of two slopes.
        let form = Form.round(CGRect(0, 0, w, h), 2.6)
        d.body(form, tint, .metal, roll: 1.6)
        d.art.group(clip: form) { a in
            let top = CGRect(0, 0, w, 4.4), low = CGRect(0, h - 4.4, w, 4.4)
            a.fill(top, .down(top, at: [(0, tint.darker(0.35)), (0.35, tint.lighter(0.55)), (0.6, tint.darker(0.1)), (1, tint.darker(0.02))]))
            a.fill(low, .down(low, at: [(0, tint.darker(0.12)), (0.4, tint.lighter(0.35)), (0.7, tint.darker(0.25)), (1, tint.darker(0.55))]))
            // Seams at both end caps.
            for x in [5.2, 74.2] {
                a.fill(CGRect(x, 0, 0.3, h), .black(0.45))
                a.fill(CGRect(x + 0.3, 0, 0.25, h), .white(0.45))
            }
        }
        d.art.fill(.oval(d.at(12, 17, 0.8, 2.2)), 0x141517)
        d.art.turned(-90, about: CGPoint(x: 11.6, y: 12.6)) { $0.text("MIC", CGRect(at: 11.6, 12.6, 6, 2.2), Typeface(.neueMedium, 1.7), ink, .centre) }
        d.display(CGRect(19.8, 8.4, 28.6, 14.3), pixels: (128, 64), bezel: CGRect(17.6, 5.6, 33, 21.4), corner: 1.6, colour: isDark ? 0x17181B : 0x3A3C41)
        d.art.fill(.round(CGRect(19.2, 7.8, 29.8, 15.5), 0.5), 0x9FC0D8)
        d.lcdBack(0xA6C8E0)
        // The joystick in its dish.
        let x = 63.2, y = 16.0, dish = Form.circle(x, y, 9.6)
        d.art.fill(dish, .slant(dish.bounds, tint.darker(0.12), tint.lighter(0.35), tint.lighter(0.1)))
        d.art.stroke(dish, .slant(dish.bounds, .black(0.45), .white(0.8)), 0.3)
        d.art.fill(Sign.plus(d.at(x, y - 7.3, 2.4, 2.4), 0.55), ink)
        d.art.fill(Sign.minus(d.at(x, y + 7.3, 2.4, 2.4), 0.55), ink)
        d.art.fill(Sign.previous(d.at(x - 7.3, y, 2.4, 1.5)), ink)
        d.art.fill(Sign.next(d.at(x + 7.3, y, 2.4, 1.5)), ink)
        d.art.fill(.circle(x, y, 5.2), .slant(d.at(x, y, 10.4, 10.4), tint.darker(0.35), tint.darker(0.08)))
        d.raised(.circle(x, y, 4.1), tint.lighter(0.15), height: 0.8, shine: 0.7)
        for ring in [2.8, 1.6] { d.art.stroke(.circle(x, y, ring), .slant(d.at(x, y, ring * 2, ring * 2), .black(0.4), .white(0.6)), 0.25) }
        // The writing that goes round it.
        for (i, letter) in "NAVI·MENU·VOL".enumerated() {
            let a = -166.0 + Double(i) * 8.4, r = 11.2, p = CGPoint(x: x + cos(a * .pi / 180) * r, y: y + sin(a * .pi / 180) * r)
            d.art.turned(a + 90, about: p) { $0.text(String(letter), CGRect(at: p.x, p.y, 2.4, 2.4), Typeface(.neueBold, 1.55), ink, .centre) }
        }
        d.compass(x, y, inner: 4.3, outer: 11.5, [(.up, "Volume up, or up"), (.right, "Next, or open"), (.down, "Volume down, or down"), (.left, "Previous, or back")])
        d.key(.circle(x, y, 4.6), .select, "Navi and menu")
        for (left, key, label) in [(17.0, Device.Key.play, "Play or pause"), (39.8, .shuffle, "Mode: shuffle")] { d.key(.rect(CGRect(left - 0.5, -3.2, 8, 4.4)), key, label, reach: 1.4, sinks: false) }
        d.shine(.round(CGRect(17.6, 5.6, 33, 21.4), 1.6), 0.12, at: 0.6)
    }

    static let fizz = Blueprint(width: 85.8, height: 40.8, depth: 29.4, input: .keys, firmware: .t10) { skin, d in
        // Its lines are traced from the drawing in iriver's guide.
        let tint = Tint(skin.body), dark: Tint = 0x26282B, x = 58.35, y = 18.2
        // A chrome loop to hang it by, and the catch that holds its end.
        let loop = Form.traced("""
            M 77.96 12.52 C 78.48 12.21 78.74 12.31 79 12.39 C 80.83 13.05 82.14 13.57 83.19 14.25 C 85.28 15.76 86.11 18.27 85.33 21.15 C 83.45 27.42 80.31 33.7 \
            77.49 38.4 C 76.39 39.97 74.82 40.65 73.25 40.34 L 72.78 39.87 L 73.62 37.1 C 74.3 37.2 74.66 36.94 74.92 36.47 C 77.7 31.61 80.31 26.12 82.19 20.26 \
            C 82.66 18.8 82.19 17.49 81.09 16.81 C 80.05 16.23 79 15.92 78.01 15.66 L 77.38 15.29 Z
            """)
        let chrome = Ink.slant(loop.bounds, at: [(0, 0xF6F7F8), (0.28, 0x9EA3A9), (0.5, 0xFFFFFF), (0.72, 0x7D8288), (1, 0xD9DCDF)])
        d.behind.fill(loop, chrome)
        d.behind.stroke(loop, 0x4E5257, 0.25)
        let clip = Form.traced("""
            M 68.55 35.27 L 73.51 37.1 L 72.62 39.87 L 71.42 39.61 L 70.79 40.91 L 59.4 36.52 L 65.28 38.56 C 66.19 38.72 66.85 38.4 66.93 37.72 Z
            """)
        d.behind.fill(clip, .slant(clip.bounds, 0x55585D, 0x2B2D30, 0x151617))
        d.behind.stroke(clip, .black(0.6), 0.2)
        // Three keys along the hump: play and stop, A-B and record.
        for (left, top, angle) in [(50.46, 1.18, -8.5), (61.23, 1.54, 14), (71.11, 4.78, 24)] {
            let key = CGRect(at: left, top, 7.3, 2.6)
            d.behind.turned(angle, about: key.centre) { d in
                d.fill(.round(key, 0.9), .down(key, 0xF1F3F5, 0xAEB3B9, 0x6E7379))
                d.stroke(.round(key, 0.9), .black(0.45), 0.15)
            }
        }
        let form = Form.traced("""
            M 3.06 2.2 L 43.71 2.22 C 47.89 2.27 51.03 1.07 55.74 1.07 C 59.4 1.02 62.01 1.8 65.15 2.95 C 69.33 4.42 73.51 6.14 77.17 7.87 L 78.32 8.44 C 79 8.81 \
            79.26 9.39 79.16 10.04 L 78.77 12.31 L 77.96 15.66 C 76.91 20.1 75.34 24.29 74.04 26.64 L 69.33 35.32 L 67.5 37.62 C 66.85 38.4 66.19 38.72 65.28 \
            38.56 L 57.83 35.84 C 54.69 34.61 52.6 34.22 50.51 34.17 L 3.06 34.19 C 2.04 34.19 1.57 33.65 1.41 32.7 C 0.94 30.04 0 24.55 0 18.2 C 0 11.84 0.94 \
            6.35 1.41 3.69 C 1.57 2.74 2.04 2.2 3.06 2.2 Z
            """)
        d.body(form, dark, .gloss, roll: 2.6)
        // The coloured face, set between dark sides.
        let face = Form.traced("""
            M 1.41 6.27 L 51.16 6.17 C 53.64 6.17 55.21 4.94 58.3 4.94 C 62.01 4.94 64.62 6.25 66.45 7.66 C 67.24 8.34 68.02 8.86 68.81 9.23 L 77.12 13.05 C \
            77.43 13.2 77.43 13.36 77.36 13.62 L 76.07 18.01 C 74.82 22.98 73.51 25.59 71.68 28.73 L 68.6 34.33 C 68.49 34.53 68.39 34.53 68.18 34.43 L 60.44 \
            31.66 C 59.13 31.29 58.35 31.5 57.04 31.34 C 54.17 30.98 53.38 30.14 51.81 30.14 L 1.41 30.12 C 0.94 27.69 0.55 22.98 0.55 18.2 C 0.55 13.57 0.94 \
            8.86 1.41 6.27 Z
            """)
        d.art.group(blur: 0.5) { $0.stroke(face, .black(0.6), 0.9) }
        d.art.fill(face, .slant(face.bounds, tint.lighter(0.3), tint, tint.darker(0.14)))
        d.art.stroke(face, .slant(face.bounds, .white(0.7), .white(0.1), .black(0.3)), 0.25)
        let print = Typeface(.neueMedium, 1.8)
        d.art.fill(.round(d.at(6.35, 18.1, 0.7, 3.2), 0.35), .black(0.7))
        d.art.turned(-90, about: CGPoint(x: 8.6, y: 18.3)) { $0.text("MIC", CGRect(at: 8.6, 18.3, 7, 2.4), print, .black(0.6), .centre) }
        d.display(CGRect(14.1, 9.9, 24.6, 13), pixels: (128, 64), bezel: CGRect(11.4, 8.4, 30, 19.4), corner: 0.9, colour: 0x050506)
        d.art.fill(Sign.lock(d.at(65.96, 30.46, 2.1, 2.6)), .black(0.6))
        // Hold is a ring round the pad: turn its tab down to the padlock.
        var ring = Drawing()
        let hoop = Form.joined(.circle(x, y, 11.5), .circle(x, y, 8.16)), tab = Form.box(CGRect(x + 11.5 - 1.2, y - 2.5, 3.7, 5), 0.3, 1.1, 1.1, 0.3)
        let metal = Ink.slant(d.at(x, y, 23.0, 23.0), at: [(0, 0xDADCDE), (0.35, 0x9FA3A7), (0.6, 0xC3C6C9), (1, 0x7E8287)])
        ring.fill(tab, metal)
        ring.stroke(tab, .black(0.35), 0.15)
        ring.fill(hoop, metal)
        ring.stroke(.circle(x, y, 11.5), .slant(d.at(x, y, 23.0, 23.0), .white(0.8), .black(0.5)), 0.2)
        ring.fill(CGRect(x + 11.5 - 0.5, y - 2.4, 0.8, 4.8), 0xD5D8DC)
        for row in [-1.0, 0, 1] { for column in [0.0, 1] { ring.fill(.circle(x + 11.2 + column * 1.4, y + row * 1.5, 0.42), 0x3A3D41) } }
        d.parts.append(.init(form: .round(CGRect(x + 11.5 - 1.6, y - 4, 7, 15), 2),
                            action: .slide(.init(frame: CGRect(x + 10.4, y - 2.5, 3.7, 5), travel: .zero, orbit: .init(centre: CGPoint(x: x, y: y), turn: 30, art: ring), tint: 0xD5D8DC)), label: "Hold ring", reach: 0.4, sinks: false))
        // The pad inside it, and a small wheel in the middle.
        let pad = Form.circle(x, y, 8.16), ink: Tint = 0x26282B
        d.art.fill(pad, .slant(pad.bounds, 0xE6E8EA, 0xC6C9CC, 0xA4A8AC))
        d.art.stroke(pad, .slant(pad.bounds, .black(0.55), .white(0.6)), 0.35)
        d.art.fill(Sign.plus(d.at(x, y - 6.1, 2.4, 2.4), 0.6), ink)
        d.art.fill(Sign.minus(d.at(x, y + 6.1, 2.4, 2.4), 0.6), ink)
        d.art.fill(Sign.previous(d.at(x - 6.2, y, 2.6, 1.6)), ink)
        d.art.fill(Sign.next(d.at(x + 6.2, y, 2.6, 1.6)), ink)
        d.art.fill(.circle(x, y, 4.3), .slant(d.at(x, y, 8.6, 8.6), 0x8A8F95, 0xF2F3F4))
        d.raised(.circle(x, y, 3.4), 0xD6D9DD, height: 0.6, shine: 0.8)
        d.art.fill(Icon.settings.forms(d.at(x, y, 2.7, 2.7)), ink)
        d.compass(x, y, inner: 3.6, outer: 9, [(.up, "Volume up, or up"), (.right, "Next, or open"), (.down, "Volume down, or down"), (.left, "Previous, or back")])
        d.key(.circle(x, y, 3.7), .select, "Navi and menu")
        let names: [(Double, Double, Device.Key, String)] = [(50.46, 1.18, .play, "Play or pause"), (61.23, 1.54, .repeats, "A-B: repeat"), (71.11, 4.78, .home, "Main menu")]
        for (left, top, key, label) in names { d.key(.rect(d.at(left, top - 1, 8, 5)), key, label, reach: 1, sinks: false) }
        d.shine(.round(CGRect(11.4, 8.4, 30, 19.4), 0.9), 0.12, at: 0.6)
    }
}

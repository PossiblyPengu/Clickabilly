import Foundation

extension Blueprint {
    static let groove = Blueprint(width: 54, height: 95.5, depth: 16, input: .pad, firmware: .h10) { skin, d in
        let w = 54.0, h = 95.5, tint = Tint(skin.body), dark: Tint = 0x232427, x = w / 2 + 0.6
        // The sides curve away, black between two bright edges.
        d.edgeKey(CGRect(-0.7, 11.5, 1.6, 9), 0x6B6F75)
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
        d.art.fill(panel, .slant(panel.bounds, 0x8E9196, 0x3B3D41, 0x27292C))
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
            d.art.fill(form, .slant(form.bounds, 0x55585D, 0x2C2E31))
            d.art.stroke(form, .black(0.9), 0.35)
            d.art.stroke(form.inset(0.35), .white(0.14), 0.16)
            let glyph = d.at(left + 5.9, 45.2, 2.6, 1.8)
            if key == .menu { d.art.fill(Sign.back(CGRect(glyph.minX, glyph.minY, 1.3, 1.8)) + [.rect(CGRect(glyph.minX + 1.3, glyph.midY - 0.35, 1.3, 0.7))], 0xC9CDD2) } else { d.art.stroke(.circle(glyph.midX, glyph.midY, 0.75), 0xC9CDD2, 0.35) }
            d.key(form, key, label, reach: 1.6)
        }
        // The strip.
        let slot = Form.round(CGRect(x - 6.7, 46.9, 13.4, 37.6), 6.5), strip = Form.round(CGRect(x - 5.9, 48, 11.8, 35.4), 5.8)
        d.art.fill(slot, .down(slot.bounds, 0x0A0A0B, 0x3D3F43))
        d.art.stroke(slot, .slant(slot.bounds, .white(0.35), .black(0.3), .white(0.6)), 0.25)
        d.art.fill(strip, .slant(strip.bounds, 0x55575B, 0x3F4145))
        let ink: Tint = 0x0C0C0D
        d.art.fill(Sign.chevronUp(d.at(x, 52.7, 7, 2.2), 0.6), ink)
        d.art.fill(Sign.chevronDown(d.at(x, 78.7, 7, 2.2), 0.6), ink)
        for dot in 0..<5 {
            d.art.fill(.circle(x + 0.15, 58 + Double(dot) * 3.9 + 0.2, 0.62), .white(0.22))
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
        let tint = Tint(skin.body), white: Tint = 0xF4F5F6, x = 58.4, y = 22.8
        // A chrome loop to hang it by.
        let loop = Form.path([.move(CGPoint(x: 73, y: 13)), .curve(CGPoint(x: 78, y: 13), CGPoint(x: 84.4, y: 14.6), CGPoint(x: 84.6, y: 18)), .curve(CGPoint(x: 84.8, y: 23), CGPoint(x: 81.6, y: 29.4), CGPoint(x: 79.6, y: 33)),
                              .curve(CGPoint(x: 78.4, y: 35), CGPoint(x: 76, y: 35), CGPoint(x: 73, y: 34.6))])
        d.behind.stroke(loop, 0x4E5257, 3.2)
        d.behind.stroke(loop, .slant(CGRect(73, 13, 12, 22), at: [(0, 0xF6F7F8), (0.3, 0x9EA3A9), (0.5, 0xFFFFFF), (0.75, 0x7D8288), (1, 0xD9DCDF)]), 2.6)
        // Three keys stand on the hump.
        for (left, top) in [(45.4, 3.6), (54.6, 2.0), (63.8, 3.4)] { d.edgeKey(CGRect(left, top, 7, 3), 0xD9DCE0) }
        let form = Form.path([.move(CGPoint(x: 1.6, y: 12)), .curve(CGPoint(x: 1.8, y: 9.6), CGPoint(x: 3, y: 8.6), CGPoint(x: 6, y: 8.3)), .line(CGPoint(x: 38, y: 6.4)), .curve(CGPoint(x: 43, y: 6), CGPoint(x: 45, y: 4.6), CGPoint(x: 50, y: 4.2)),
                              .curve(CGPoint(x: 58, y: 3.4), CGPoint(x: 66, y: 4), CGPoint(x: 71, y: 6.6)), .curve(CGPoint(x: 76, y: 9.6), CGPoint(x: 79, y: 14.6), CGPoint(x: 78.6, y: 18.6)), .curve(CGPoint(x: 78, y: 25), CGPoint(x: 76, y: 31), CGPoint(x: 73.6, y: 36)),
                              .curve(CGPoint(x: 72.4, y: 38.6), CGPoint(x: 70, y: 39.4), CGPoint(x: 67, y: 39.4)), .line(CGPoint(x: 7, y: 38.6)), .curve(CGPoint(x: 3.6, y: 38.4), CGPoint(x: 2.4, y: 37.2), CGPoint(x: 1.6, y: 34)),
                              .curve(CGPoint(x: 0.2, y: 27), CGPoint(x: 0.2, y: 19), CGPoint(x: 1.6, y: 12)), .close])
        d.body(form, tint, .gloss, roll: 3)
        // The lower edge is a darker shell.
        d.art.group(clip: form) { a in
            let low = CGRect(0, 35, 80, 6)
            a.fill(low, .down(low, .black(0), .black(0.3)))
        }
        d.art.fill(.round(d.at(6.6, 21, 0.9, 3), 0.45), .black(0.7))
        d.art.turned(-90, about: CGPoint(x: 6.6, y: 27)) { $0.text("MIC", CGRect(at: 6.6, 27, 7, 2.4), Typeface(.neueMedium, 1.8), .black(0.6), .centre) }
        d.display(CGRect(14.2, 13.6, 25.4, 12.7), pixels: (128, 64), bezel: CGRect(11.2, 11.2, 31.2, 21), corner: 1.6, colour: 0x050506)
        // The pad: a white ring round a small wheel.
        let ring = Form.circle(x, y, 11.4)
        d.art.group(blur: 0.8) { $0.fill(ring.moved(0.5, 0.9), .black(0.35)) }
        d.art.fill(ring, .slant(ring.bounds, white.lighter(0.5), 0xDADDE0, 0xA5A9AE))
        d.art.stroke(ring, .slant(ring.bounds, .white(0.9), .black(0.4)), 0.3)
        let ink: Tint = 0x4A4E54
        d.art.fill(Sign.plus(d.at(x, y - 8.4, 2.8, 2.8), 0.6), ink)
        d.art.fill(Sign.minus(d.at(x, y + 8.4, 2.8, 2.8), 0.6), ink)
        d.art.fill(Sign.previous(d.at(x - 8.5, y, 2.7, 1.6)), ink)
        d.art.fill(Sign.next(d.at(x + 8.5, y, 2.7, 1.6)), ink)
        d.art.fill(.circle(x, y, 5.6), .slant(d.at(x, y, 11.2, 11.2), 0x8A8F95, 0xF2F3F4))
        d.raised(.circle(x, y, 4.4), 0xD6D9DD, height: 0.6, shine: 0.8)
        d.art.fill(Icon.settings.forms(d.at(x, y, 3.4, 3.4)), ink)
        // A small speaker grille of six holes.
        for row in [0.0, 1, 2] {
            let left = 73.2 - row * 0.4, top = 20.6 + row * 2
            d.art.fill(.circle(left, top, 0.5), .black(0.55))
            d.art.fill(.circle(left + 1.9, top, 0.5), .black(0.55))
        }
        d.compass(x, y, inner: 4.8, outer: 12.4, [(.up, "Volume up, or up"), (.right, "Next, or open"), (.down, "Volume down, or down"), (.left, "Previous, or back")])
        d.key(.circle(x, y, 5), .select, "Navi and menu")
        for (left, top, key, label) in [(45.4, 3.6, Device.Key.play, "Play or pause"), (54.6, 2.0, .shuffle, "A-B: shuffle"), (63.8, 3.4, .home, "Main menu")] {
            d.key(.rect(CGRect(left - 0.6, top - 2.6, 8.2, 5.4)), key, label, reach: 0.8, sinks: false)
        }
        d.shine(.round(CGRect(11.2, 11.2, 31.2, 21), 1.6), 0.12, at: 0.6)
    }
}

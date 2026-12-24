import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

extension Blueprint {
    static let marshmallow = Blueprint(width: 51, height: 84, depth: 19, input: .pad, firmware: .zenMicro, isLCD: true) { skin, d in
        let w = 51.0, h = 84.0, tint = Tint(skin.body), isPale = tint.brightness > 0.62, x = w / 2, lit = Tint(skin.controlText)
        // Push it one way for power, slide it the other to lock.
        d.holdSwitch(CGRect(7, -0.6, 8, 1.5), 0xD5D9DD, dx: 1.6, tap: .power)
        // A white tub, with the coloured front set into it under a clear edge.
        let form = Form.path([.move(CGPoint(x: 0.5, y: 7)), .curve(CGPoint(x: 0.7, y: 2.4), CGPoint(x: 2.6, y: 1), CGPoint(x: 7, y: 0.6)), .curve(CGPoint(x: 18, y: -0.2), CGPoint(x: 33, y: -0.2), CGPoint(x: w - 7, y: 0.6)),
                              .curve(CGPoint(x: w - 2.6, y: 1), CGPoint(x: w - 0.7, y: 2.4), CGPoint(x: w - 0.5, y: 7)), .curve(CGPoint(x: w + 0.2, y: 30), CGPoint(x: w + 0.2, y: 54), CGPoint(x: w - 0.5, y: h - 7)),
                              .curve(CGPoint(x: w - 0.7, y: h - 2.4), CGPoint(x: w - 2.6, y: h - 1), CGPoint(x: w - 7, y: h - 0.6)), .curve(CGPoint(x: 33, y: h + 0.2), CGPoint(x: 18, y: h + 0.2), CGPoint(x: 7, y: h - 0.6)),
                              .curve(CGPoint(x: 2.6, y: h - 1), CGPoint(x: 0.7, y: h - 2.4), CGPoint(x: 0.5, y: h - 7)), .curve(CGPoint(x: -0.2, y: 54), CGPoint(x: -0.2, y: 30), CGPoint(x: 0.5, y: 7)), .close])
        d.body(form, 0xF2F3F4, .gloss, roll: 1.8)
        let front = Form.round(CGRect(2.7, 2.5, w - 5.4, h - 5), 6)
        // Blue light leaks out all round the front.
        d.art.group(blur: 0.7) { $0.stroke(front, Tint(0x4BA3F2, 0.8), 1.5) }
        d.art.stroke(front, 0x5FAEEF, 0.7)
        d.art.fill(front, .slant(front.bounds, tint.lighter(0.1), tint, tint.darker(0.1)))
        d.art.stroke(front, .slant(front.bounds, .white(0.7), .white(0.1), .black(0.25)), 0.35)
        // The window.
        d.display(CGRect(6.9, 10.4, 37.2, 24.2), pixels: (160, 104), bezel: CGRect(5.6, 9, 39.8, 27), corner: 2.2, colour: 0x1B2733)
        d.art.fill(.round(CGRect(6.2, 9.6, 38.6, 25.8), 1.8), 0x9CCBF2)
        d.lcdBack(0xA9D4F7)
        // Four touch keys and a strip, marked by ridges in the front.
        func ridge(_ form: Form) {
            d.art.stroke(form.moved(0.15, 0.2), .white(isPale ? 0.9 : 0.35), 0.3)
            d.art.stroke(form, tint.darker(isPale ? 0.22 : 0.4), 0.26)
        }
        let plate = Form.round(CGRect(5.2, 40, w - 10.4, 38), 2.6)
        ridge(plate)
        for left in [5.2, x + 7.8] { ridge(.path([.move(CGPoint(x: left, y: 59.4)), .line(CGPoint(x: left + (x - 7.8 - 5.2), y: 59.4))])) }
        let strip = Form.round(CGRect(x - 7.8, 47.4, 15.6, 30.6), 2.8), inside = Form.round(CGRect(x - 6.4, 48.8, 12.8, 27.8), 1.8)
        d.art.fill(strip, .slant(strip.bounds, tint.lighter(0.05), tint.darker(0.03)))
        ridge(strip)
        d.art.fill(inside, .down(inside.bounds, tint.darker(0.07), tint.lighter(0.06)))
        ridge(inside)
        // Up, press and down, in the middle of the strip.
        d.art.fill(Sign.up(d.at(x, 61, 1.5, 1.5)), lit)
        d.art.fill(.circle(x, 62.9, 0.62), lit)
        d.art.fill(Sign.down(d.at(x, 64.8, 1.5, 1.5)), lit)
        for dot in [-9.8, 9.8] { d.art.fill(.circle(x + dot, 43.6, 0.55), tint.darker(0.35)) }
        // The signs glow through the front.
        d.art.group(blur: 0.7) { a in
            a.fill(.oval(CGRect(at: x, 43.7, 5, 3)), lit.faded(0.4))
            for (px, py) in [(11.4, 50.0), (w - 11.4, 50), (11.4, 69.4), (w - 11.4, 69.4)] { a.fill(.oval(CGRect(at: px, py, 5, 3.4)), lit.faded(0.35)) }
        }
        d.art.fill(Sign.playPause(d.at(x, 43.7, 4, 1.9)), lit)
        d.art.fill(Sign.previous(d.at(11.4, 50, 3.4, 1.8)), lit)
        d.art.fill(Sign.next(d.at(w - 11.4, 50, 3.4, 1.8)), lit)
        d.art.fill(Sign.returning(d.at(11.4, 69.4, 3.2, 2.2)), lit)
        let sheet = d.at(w - 11.2, 69.2, 3, 3)
        d.art.stroke(.rect(sheet), lit, 0.35)
        for line in 0..<3 { d.art.fill(CGRect(sheet.minX + 0.6, sheet.minY + 0.65 + Double(line) * 0.75, 1.8, 0.3), lit) }
        d.art.fill(Sign.down(CGRect(sheet.minX - 1.7, sheet.maxY - 1.1, 1.3, 1)), lit)
        d.key(.rect(CGRect(x - 8, 39.6, 16, 7.4)), .play, "Play or pause", sinks: false)
        d.key(.rect(CGRect(4, 44, 13, 15)), .previous, "Previous", sinks: false)
        d.key(.rect(CGRect(w - 17, 44, 13, 15)), .next, "Next", sinks: false)
        d.key(.rect(CGRect(4, 60, 13, 18)), .menu, "Back", sinks: false)
        d.key(.rect(CGRect(w - 17, 60, 13, 18)), .options, "Options", sinks: false)
        d.parts.append(.init(form: strip, action: .pad([nil, nil, nil, nil], middle: .select), label: "Touch strip", reach: 0.4, sinks: false))
        d.shine(front, isPale ? 0.25 : 0.12, at: 0.4)
    }

    static let flint = Blueprint(width: 74, height: 36.7, depth: 16, input: .keys, firmware: .muvo, isLCD: true) { skin, d in
        let w = 74.0, h = 36.7, sleeveTint = Tint(skin.body), tint = Tint(skin.control), isDark = tint.brightness < 0.4
        // The loop for a strap, on the sleeve's end.
        d.behind.stroke(.round(CGRect(w - 1.6, 3.4, 5, 7.4), 2.2), .slant(CGRect(w - 1.6, 3.4, 5, 7.4), 0xF2F4F6, 0x8D9298), 1.5)
        d.edgeKey(CGRect(52, h - 0.8, 13, 2), 0x55595F)
        for (left, width) in [(39.8, 11.4), (27.2, 11.6)] { d.edgeKey(CGRect(left, h - 0.7, width, 1.5), 0xB9BEC5) }
        for line in 0..<14 { d.behind.fill(CGRect(52.6 + Double(line) * 0.9, h - 0.3, 0.35, 1.3), .black(0.45)) }
        // A battery sleeve with a rounded end wraps round the player proper.
        let sleeve = Form.path([.move(CGPoint(x: w - 0.6, y: 0.4)), .line(CGPoint(x: 6, y: 0.4)), .curve(CGPoint(x: 1.6, y: 0.4), CGPoint(x: 0.4, y: 8), CGPoint(x: 0.2, y: 14)), .curve(CGPoint(x: 0.2, y: 24), CGPoint(x: 0.6, y: 36.2), CGPoint(x: 6, y: 36.3)),
                                .line(CGPoint(x: w - 0.6, y: 36.3)), .close])
        d.body(sleeve, sleeveTint, .metal, roll: 2.4)
        d.outline = .joined(sleeve)
        let seam = CGRect(3.6, 17.6, w - 5, 0.9)
        d.art.fill(.round(seam, 0.45), .down(seam, .black(0.45), .white(0.25)))
        let grip = Form.box(CGRect(42, 13.4, 23, 8.6), 2.6, 2.6, 0, 0)
        d.art.fill(grip, .down(grip.bounds, sleeveTint.lighter(0.08), sleeveTint.darker(0.06)))
        d.art.stroke(grip, .slant(grip.bounds, .white(0.4), .black(0.4)), 0.22)
        // The player itself, with a clear window.
        let face = Form.box(CGRect(18.8, 21.9, w - 18.6, h - 22), 0.6, 0.8, 1.2, 0.6)
        d.art.group(blur: 0.5) { $0.stroke(face, .black(0.6), 0.8) }
        d.art.fill(face, .slant(face.bounds, tint.lighter(isDark ? 0.16 : 0.55), tint.lighter(isDark ? 0.04 : 0.3), tint.lighter(isDark ? 0 : 0.05)))
        d.art.stroke(face, .slant(face.bounds, .white(isDark ? 0.4 : 0.9), .black(0.3)), 0.25)
        let window = Form.round(CGRect(20.6, 23.2, 42.6, 12), 1.2)
        d.art.fill(window, .slant(window.bounds, 0xFDFDFD, 0xECEEF0))
        d.art.stroke(window, .down(window.bounds, .black(0.5), .black(0.2)), 0.25)
        d.display(CGRect(24.4, 25.1, 24.6, 8.2), pixels: (96, 32), bezel: CGRect(23.7, 24.5, 26, 9.4), corner: 0.4, colour: 0x9AA79A)
        d.lcdBack(0xB4C2AE)
        for column in 0..<3 { for row in 0..<3 {
            let dot = Form.circle(54.4 + Double(column) * 3.4, 26 + Double(row) * 3.1, 0.7), isHole = column == 0 && row == 2
            d.art.fill(dot, isHole ? 0x111214 : 0xC9CDD1)
            d.art.stroke(dot, .black(isHole ? 0.9 : 0.35), 0.14)
        } }
        let button = Form.round(d.at(68, 29.2, 5.2, 8.4), 2.3)
        d.raised(button, 0xC9CED4, height: 0.5, shine: 0.7)
        d.art.turned(90, about: CGPoint(x: 68, y: 29.2)) { $0.fill(Sign.playPause(CGRect(at: 68, 29.2, 3.6, 1.9)), 0x3B3F45) }
        d.art.fill(Icon.power.forms(d.at(71.8, 24, 1.6, 1.6)), Tint(skin.controlText))
        d.key(button, .play, "Play or pause", reach: 2.4)
        // The scroller, which turns both ways and presses in, then louder and quieter.
        d.key(.rect(CGRect(51.6, h - 1.6, 4.4, 5)), .up, "Scroller back", reach: 0.8, repeats: true, sinks: false)
        d.key(.rect(CGRect(56.2, h - 1.6, 4.6, 5)), .select, "Scroller", reach: 0.8, sinks: false)
        d.key(.rect(CGRect(61, h - 1.6, 4.4, 5)), .down, "Scroller on", reach: 0.8, repeats: true, sinks: false)
        d.key(.rect(CGRect(39.8, h - 1.6, 11, 5)), .louder, "Volume up", reach: 0.8, repeats: true, sinks: false)
        d.key(.rect(CGRect(27.2, h - 1.6, 11.6, 5)), .quieter, "Volume down", reach: 0.8, repeats: true, sinks: false)
        d.shine(window, 0.16, at: 0.9)
    }
}

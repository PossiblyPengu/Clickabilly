import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

extension Blueprint {
    static let campfire = Blueprint(width: 61.3, height: 112.2, depth: 14.7, input: .keys, fills: true, firmware: .zunePad) { skin, d in
        let w = 61.3, up = d.extra * 0.34, low = d.extra * 0.66, tint = Tint(skin.body), isPale = tint.brightness > 0.6, x = w / 2
        // Hold and the headphones on top.
        d.holdSwitch(CGRect(30, -0.6, 9, 1.4), 0x2A2B2E, dx: 1.6, mark: 0xD8322A)
        // Two layers were moulded into one case: brown over see-through green, black over blue-green, and the rest over their own colour.
        let isBrown = skin.id == skin.key, isBlack = tint.brightness < 0.18
        d.body(.round(CGRect(0, 0, w, 112.2), 4.6), tint, .matte, roll: 1.8, rim: isBrown ? 0x76803E : isBlack ? 0x24484A : tint.lighter(isPale ? 0.4 : 0.22), rimWidth: 0.9)
        // One warm grey frame goes round the screen and on round the pad, like a keyhole. It was the same on every colour, and so was the black pad.
        let y = 87.2 + low, r = 15.2, frame = CGRect(4.6, 3 + up, 52.1, 68.6), foot = frame.maxY, top = y - 13.2, neck = 7.5
        let left = x - neck, right = x + neck
        let keyhole = Form.path([
            .move(CGPoint(x: frame.minX, y: frame.minY + 2)), .curve(CGPoint(x: frame.minX, y: frame.minY + 0.9), CGPoint(x: frame.minX + 0.9, y: frame.minY), CGPoint(x: frame.minX + 2, y: frame.minY)),
            .line(CGPoint(x: frame.maxX - 2, y: frame.minY)), .curve(CGPoint(x: frame.maxX - 0.9, y: frame.minY), CGPoint(x: frame.maxX, y: frame.minY + 0.9), CGPoint(x: frame.maxX, y: frame.minY + 2)),
            .line(CGPoint(x: frame.maxX, y: foot - 2)), .curve(CGPoint(x: frame.maxX, y: foot - 0.9), CGPoint(x: frame.maxX - 0.9, y: foot), CGPoint(x: frame.maxX - 2, y: foot)),
            .line(CGPoint(x: right + 1.2, y: foot)), .curve(CGPoint(x: right - 0.4, y: foot + 0.4), CGPoint(x: right - 0.4, y: top - 0.6), CGPoint(x: right, y: top)),
            .line(CGPoint(x: left, y: top)), .curve(CGPoint(x: left + 0.4, y: top - 0.6), CGPoint(x: left + 0.4, y: foot + 0.4), CGPoint(x: left - 1.2, y: foot)),
            .line(CGPoint(x: frame.minX + 2, y: foot)), .curve(CGPoint(x: frame.minX + 0.9, y: foot), CGPoint(x: frame.minX, y: foot - 0.9), CGPoint(x: frame.minX, y: foot - 2)), .close,
        ])
        let rim = Form.circle(x, y, r), box = CGRect(frame.minX, frame.minY, frame.width, y + r - frame.minY), metal = Ink.slant(box, 0x9A958A, 0x7C776E, 0x5E5A53)
        for form in [keyhole, rim] { d.art.stroke(form, .slant(box, .black(0.5), .white(isPale ? 0.8 : 0.3)), 0.5) }
        for form in [keyhole, rim] { d.art.fill(form, metal) }
        d.display(CGRect(8.15, 6.6 + up, 45, 60), pixels: (240, 320), bezel: CGRect(6.7, 5.1 + up, 47.9, 63), corner: 1, colour: 0x060607)
        // A shiny disc that clicks four ways and in the middle.
        let face = Form.circle(x, y, 12.3)
        d.art.group(blur: 0.4) { $0.stroke(face, .black(0.55), 0.8) }
        d.art.fill(face, .slant(face.bounds, 0x3E3F42, 0x1B1C1E, 0x0B0C0D))
        d.art.stroke(face, .slant(face.bounds, .white(0.4), .white(0.05), .black(0.4)), 0.25)
        d.art.group(clip: face) { a in
            a.fill(.oval(CGRect(x - 15, y - 21, 30, 20)), .down(CGRect(x - 15, y - 21, 30, 20), .white(0.02), .white(0.13)))
        }
        d.art.stroke(.circle(x, y, 5.1), .slant(d.at(x, y, 10.2, 10.2), .black(0.55), .white(0.28)), 0.2)
        d.compass(x, y, inner: 5.4, outer: 14.8, [(.up, "Up"), (.right, "Right"), (.down, "Down"), (.left, "Left")])
        d.key(.circle(x, y, 5.6), .select, "OK")
        // Its two keys are part of the case, with the signs pressed in.
        let ink: Tint = isPale ? tint.darker(0.42) : isBrown ? 0xB79F8B : isBlack ? 0x9A9DA1 : tint.lighter(0.55)
        for (cx, key, label) in [(8.9, Device.Key.menu, "Back"), (w - 8.9, .play, "Play or pause")] {
            let form = Form.circle(cx, y, 4.1)
            d.art.fill(form, .slant(form.bounds, tint.darker(0.12), tint.lighter(0.1)))
            d.art.stroke(form, .slant(form.bounds, .black(0.45), .white(isPale ? 0.8 : 0.3)), 0.3)
            d.art.fill(key == .menu ? Sign.arrowLeft(d.at(cx, y, 2.6, 2.4)) : Sign.playPause(d.at(cx, y, 3.4, 1.7)), ink)
            d.key(form, key, label, reach: 1.6)
        }
        if !d.fills { d.shine(.round(CGRect(6.7, 5.1 + up, 47.9, 63), 1), 0.09, at: 0.4) }
    }

    static let duet = Blueprint(width: 41.4, height: 91.5, depth: 8.5, input: .pad, fills: true, firmware: .zunePad) { skin, d in
        let w = 41.4, up = d.extra * 0.34, low = d.extra * 0.66, tint = Tint(skin.body), isPale = tint.brightness > 0.6, x = w / 2
        d.holdSwitch(CGRect(24, -0.6, 7, 1.4), 0x2A2B2E, dx: 1.5, mark: 0xD8322A)
        d.body(.round(CGRect(0, 0, w, 91.5), 3.2), tint, .matte, roll: 1.4)
        // Black glass over the top half, flush with the case.
        let glass = Form.box(CGRect(d.fills ? 0 : 0.7, d.fills ? 0 : 0.7, d.fills ? w : w - 1.4, 47.2 + up), d.fills ? 0 : 2.6, d.fills ? 0 : 2.6, 0, 0)
        d.art.fill(glass, .slant(glass.bounds, 0x1A1B1E, 0x070708, 0x040405))
        d.art.stroke(glass, .slant(glass.bounds, .white(0.28), .white(0.04)), 0.2)
        d.display(CGRect(7, 5 + up, 27.4, 36.5), pixels: (240, 320))
        // A touch pad with soft corners, in a metal ring.
        let y = 70.8 + low, pad = Form.round(d.at(x, y, 28, 28), 11.3), face = Form.round(d.at(x, y, 25.8, 25.8), 10.2)
        d.art.fill(pad, .conic(Ink.even([0xF1F2F3, 0x9DA1A6, 0xDFE1E3, 0x7D8186, 0xE9EAEC, 0xA3A7AC, 0xF1F2F3]), CGPoint(x: x, y: y)))
        d.art.stroke(pad, .slant(pad.bounds, .black(0.35), .white(0.4)), 0.2)
        let front = Tint(skin.control)
        d.art.fill(face, .slant(face.bounds, front.lighter(0.12), front, front.darker(0.22)))
        d.art.stroke(face, .slant(face.bounds, .black(0.55), .black(0.15), .white(0.3)), 0.28)
        d.parts.append(.init(form: face, action: .pad([.up, .right, .down, .left], middle: .select), label: "Touch pad", reach: 0.8, sinks: false))
        // Back and play sit at the pad's upper corners, with signs in outline.
        let ink = Tint(skin.controlText), keyY = y - 13.8
        for (cx, key, label) in [(x - 14, Device.Key.menu, "Back"), (x + 14, .play, "Play or pause")] {
            let form = Form.round(d.at(cx, keyY, 6.4, 6.4), 2.1)
            d.art.fill(form, .slant(form.bounds, tint.lighter(0.08), tint.darker(0.08)))
            d.art.stroke(form, .slant(form.bounds, .black(0.4), .white(isPale ? 0.6 : 0.22)), 0.22)
            let signs = key == .menu ? Sign.arrowLeft(d.at(cx, keyY, 2.7, 2.5)) : Sign.play(d.at(cx - 0.85, keyY, 1.6, 2.1)) + Sign.pause(d.at(cx + 1.15, keyY, 1.5, 2.1))
            for sign in signs { d.art.stroke(sign, ink, 0.24) }
            d.key(form, key, label, reach: 1.6)
        }
        d.shine(glass, 0.1, at: 0.9)
    }

    static let facet = Blueprint(width: 52.7, height: 102.1, depth: 8.9, input: .touch, fills: true, firmware: .zuneTouch) { skin, d in
        let w = 52.7, h = 102.1 + d.extra, tint = Tint(skin.body), foot = h - 14.3, x = w / 2
        d.edgeKey(CGRect(36, -0.5, 8, 1.2), tint.lighter(0.2))
        d.edgeKey(CGRect(-0.5, 17, 1.2, 8), tint.lighter(0.2))
        d.body(.round(CGRect(0, 0, w, 102.1), 2.6), tint, .metal, roll: 0.8, rim: tint.lighter(0.25), rimWidth: 0.35)
        // Brushed across.
        let metal = Form.box(CGRect(0.6, foot, w - 1.2, h - foot - 0.7), 0, 0, d.fills ? 0 : 2.1, d.fills ? 0 : 2.1)
        d.art.fill(metal, .across(CGRect(0, foot, w, 14), at: [(0, tint.darker(0.12)), (0.3, tint.lighter(0.22)), (0.55, tint), (0.8, tint.lighter(0.16)), (1, tint.darker(0.2))]))
        for i in 0..<16 { d.art.fill(CGRect(0.6, foot + Double(i) * 0.84, w - 1.2, 0.12), .black(i % 3 == 0 ? 0.07 : 0.03)) }
        // The glass dips into the foot, where the only key is.
        let e = d.fills ? 0 : 0.8
        let glass = Form.polygon([(e, e), (w - e, e), (w - e, foot), (x + 9.6, foot), (x + 7.4, foot + 3.4), (x - 7.4, foot + 3.4), (x - 9.6, foot), (e, foot)])
        d.art.fill(glass, .slant(glass.bounds, 0x0E0F11, 0x040405))
        d.art.stroke(glass, .slant(glass.bounds, .white(0.35), .white(0.08), .white(0.2)), 0.16)
        let top = 6.2 + d.extra * 0.4
        d.display(CGRect((w - 41.2) / 2, top, 41.2, 72.7), pixels: (272, 480))
        let home = Form.polygon([(x - 9, foot - 0.5), (x + 9, foot - 0.5), (x + 7, foot + 2.9), (x - 7, foot + 2.9)])
        d.art.fill(home, .down(home.bounds, 0x2A2C30, 0x0C0D0E))
        d.art.stroke(home, .down(home.bounds, .white(0.3), .black(0.6)), 0.16)
        d.key(home, .home, "Home", reach: 2)
        d.key(.rect(CGRect(-3, 16, 4, 10)), .play, "Play or pause", reach: 1, sinks: false)
        d.key(.rect(CGRect(35, -3, 10, 4)), .power, "Turn the display off", reach: 1, sinks: false)
        d.shine(glass, 0.07, at: 0.45)
    }
}

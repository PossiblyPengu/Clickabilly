import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

extension Blueprint {
    /// Where the labels sit on a click wheel, in shares of its radius, and how big they are. Measured from Apple's own pictures.
    private struct Labels {
        var menu = 0.838, skip = 0.8, play = 0.84, size = 1.0
        static let nanoFirst = Labels(menu: 0.828, skip: 0.76, play: 0.817, size: 1.13)
        static let nanoThird = Labels(menu: 0.831, skip: 0.78, play: 0.846, size: 1.2)
        static let nanoFourth = Labels(menu: 0.805, skip: 0.735, play: 0.811, size: 1.12)
        static let mini = Labels(menu: 0.846, skip: 0.812, play: 0.846, size: 1.18)
    }

    private static func labels(_ d: inout Device, _ x: Double, _ y: Double, _ radius: Double, _ tint: Tint, _ at: Labels) {
        let high = radius * 0.1 * at.size
        d.art.text("MENU", d.at(x, y - radius * at.menu, radius, radius * 0.3), Typeface(.neueBold, radius * 0.138 * at.size), tint, .centre)
        d.art.fill(Sign.previous(d.at(x - radius * at.skip, y, high * 1.95, high)), tint)
        d.art.fill(Sign.next(d.at(x + radius * at.skip, y, high * 1.95, high)), tint)
        d.art.fill(Sign.playPause(d.at(x, y + radius * at.play, high * 2.3, high)), tint)
    }

    private static func clickWheel(_ d: inout Device, _ skin: Skin, _ x: Double, _ y: Double, _ outer: Double, _ inner: Double, middle: Tint, dish: Bool = true, at: Labels = Labels()) {
        d.wheel(x, y, outer, inner, Tint(skin.control), middle: middle, dish: dish)
        labels(&d, x, y, outer, Tint(skin.controlText), at)
        d.parts.append(.init(form: .arc(x, y, inner: inner, outer: outer, from: 0, to: 359.99), action: .ring([.menu, .next, .play, .previous]), label: "Click wheel"))
        d.key(.circle(x, y, inner), .select, "Select")
    }

    /// Hold, at the left of the top edge.
    private static func hold(_ d: inout Device, _ width: Double) {
        d.holdSwitch(CGRect(width * 0.13, -0.8, width * 0.155, 1.6), 0xC9CCD0, dx: 1.6)
    }

    /// Keys on the edges of the iPod touch: Sleep on top and the volume at the left.
    private static func sides(_ d: inout Device, sleep: CGRect, louder: CGRect? = nil, quieter: CGRect? = nil, _ tint: Tint) {
        guard !d.fills else { return }
        let keys: [(CGRect?, Device.Key, String)] = [(sleep, .power, "Sleep"), (louder, .louder, "Volume up"), (quieter, .quieter, "Volume down")]
        for case (let frame?, let key, let label) in keys {
            d.edgeKey(frame, tint)
            d.key(.rect(frame.insetBy(dx: -0.6, dy: -0.6)), key, label, reach: 1.6, repeats: key != .power, sinks: false)
        }
    }

    // MARK: Full size

    static let pearl = Blueprint(width: 61.8, height: 103.5, depth: 11, fills: true, firmware: .podColour) { skin, d in
        let w = 61.8, up = d.extra * 0.34, low = d.extra * 0.62, tint = Tint(skin.body), isDark = tint.brightness < 0.4
        d.body(.round(CGRect(0, 0, w, 103.5), 6.2), tint, .gloss, roll: 1.1, rim: 0xC8CCD0, rimWidth: 0.55)
        d.display(CGRect(5.6, 5.7 + up, 50.6, 38), pixels: (320, 240), bezel: CGRect(4.6, 4.7 + up, 52.6, 40), corner: 1.6, colour: isDark ? 0x050506 : 0xB9BDC1)
        clickWheel(&d, skin, w / 2, 72.4 + low, 18.7, 6.9, middle: isDark ? 0x0A0E11 : tint, dish: false)
        hold(&d, w)
        if isDark { d.shine(d.outline, 0.13, at: 0.5) } else { d.shine(d.outline, 0.16, at: 0.5) }
    }

    static let marathon = Blueprint(width: 61.8, height: 103.5, depth: 10.5, fills: true, firmware: .podSplit) { skin, d in
        let w = 61.8, up = d.extra * 0.34, low = d.extra * 0.62, tint = Tint(skin.body)
        d.body(.round(CGRect(0, 0, w, 103.5), 6.2), tint, .metal, roll: 1.2, rim: 0xC8CCD0, rimWidth: 0.5)
        d.display(CGRect(5.6, 5.7 + up, 50.6, 38), pixels: (320, 240), bezel: CGRect(4.6, 4.7 + up, 52.6, 40), corner: 1.6)
        clickWheel(&d, skin, w / 2, 72.8 + low, 18.9, 6.9, middle: tint.brightness < 0.4 ? tint : 0xDDE0E3)
        hold(&d, w)
    }

    static let encore = Blueprint(width: 61, height: 103.5, depth: 14.5, fills: true, firmware: .podPhotoGrey, isLCD: true) { skin, d in
        let w = 61.0, up = d.extra * 0.34, low = d.extra * 0.62
        d.body(.round(CGRect(0, 0, w, 103.5), 6.4), Tint(skin.body), .gloss, roll: 2.2, rim: 0xC8CCD0, rimWidth: 0.45)
        d.display(CGRect(10.6, 7.5 + up, 39.8, 31.9), pixels: (160, 128), bezel: CGRect(9.6, 6.5 + up, 41.8, 33.9), corner: 1.4, colour: 0x0A0A0B)
        d.lcdBack(0xAEBFDA)
        clickWheel(&d, skin, w / 2, 70.8 + low, 21, 6.8, middle: Tint(skin.body), dish: false)
        hold(&d, w)
        d.shine(d.outline, 0.1, at: 0.4)
    }

    static let ember = Blueprint(width: 61, height: 104, depth: 15.7, fills: true, firmware: .podClassicGrey, isLCD: true) { skin, d in
        let w = 61.0, up = d.extra * 0.34, low = d.extra * 0.6, tint = Tint(skin.body), red = Tint(skin.controlText)
        d.body(.round(CGRect(0, 0, w, 104), 6.8), tint, .gloss, roll: 2.4, rim: 0xC8CCD0, rimWidth: 0.45)
        d.display(CGRect(11, 7.6 + up, 39, 31.2), pixels: (160, 128), bezel: CGRect(9.8, 6.4 + up, 41.4, 33.6), corner: 1.6, colour: 0x101114)
        d.lcdBack(0xAABAD2)
        hold(&d, w)
        // Four touch keys that light up red, moulded into the front.
        let keyY = 50.0 + up * 0.4 + low * 0.6
        let keys: [(Double, Device.Key, String)] = [(10.8, .previous, "Previous"), (24.3, .menu, "Menu"), (37.5, .play, "Play or pause"), (50.9, .next, "Next")]
        for (x, key, label) in keys {
            let form = Form.circle(x, keyY, 5.7), box = d.at(x, keyY, 5.4, 2.1)
            d.art.fill(form, .slant(form.bounds, tint.darker(0.05), tint.lighter(0.2)))
            d.art.stroke(form, .slant(form.bounds, .black(0.24), .white(0.9)), 0.5)
            switch key {
            case .previous: d.art.fill(Sign.previous(d.at(x, keyY, 3.3, 1.7)), red)
            case .next: d.art.fill(Sign.next(d.at(x, keyY, 3.3, 1.7)), red)
            case .play: d.art.fill(Sign.playPause(d.at(x, keyY, 3.9, 1.7)), red)
            default: d.art.text("MENU", box.insetBy(dx: -2, dy: -1), Typeface(.neueBold, 2.35), red, .centre)
            }
            d.key(form, key, label, sinks: false)
        }
        let y = 78.0 + low
        let ring = Form.circle(w / 2, y, 19.8), hub = Form.circle(w / 2, y, 7.5)
        d.art.fill(ring, .slant(ring.bounds, tint.darker(0.06), tint, tint.lighter(0.3)))
        d.art.stroke(ring, .slant(ring.bounds, .black(0.26), .white(0.95)), 0.6)
        d.art.fill(hub, .slant(hub.bounds, tint.lighter(0.3), tint.darker(0.04)))
        d.art.stroke(hub, .slant(hub.bounds, .white(0.9), .black(0.24)), 0.6)
        d.parts.append(.init(form: .arc(w / 2, y, inner: 7.5, outer: 19.8, from: 0, to: 359.99), action: .ring([nil, nil, nil, nil]), label: "Touch wheel", sinks: false))
        d.key(hub, .select, "Select")
        d.shine(d.outline, 0.16, at: 0.35)
    }

    // MARK: Small

    static let sorbet = Blueprint(width: 50.8, height: 91.4, depth: 12.7, firmware: .podMini, isLCD: true) { skin, d in
        let w = 50.8, tint = Tint(skin.body), h = 91.4
        // A flattened aluminium tube: the sides curve away and darken, the ends are cut square and capped in white.
        d.outline = .round(CGRect(0, 0, w, h), 1.4)
        let box = d.outline.bounds
        d.art.fill(d.outline, .across(box, at: [(0, tint.darker(0.62)), (0.035, tint.darker(0.4)), (0.09, tint.darker(0.12)), (0.17, tint.lighter(0.2)), (0.32, tint.lighter(0.06)),
                                                (0.68, tint), (0.84, tint.lighter(0.14)), (0.915, tint.darker(0.14)), (0.97, tint.darker(0.46)), (1, tint.darker(0.68))]))
        d.art.fill(CGRect(0.6, 0, w - 1.2, 0.5), .white(0.4))
        d.art.fill(CGRect(0.6, h - 0.5, w - 1.2, 0.5), .black(0.3))
        d.display(CGRect(8.9, 6.6, 33, 26.3), pixels: (138, 110), bezel: CGRect(8, 5.7, 34.8, 28.1), corner: 1.3, colour: 0x8E97A6)
        d.lcdBack(0xC3CEE4)
        clickWheel(&d, skin, w / 2, 62.6, 19.2, 6.35, middle: Tint(skin.control).darker(0.02), dish: false, at: .mini)
        hold(&d, w)
        d.shine(.round(CGRect(8, 5.7, 34.8, 28.1), 1.3), 0.12)
    }

    static let sliver = Blueprint(width: 40.6, height: 88.9, depth: 6.9, fills: true, firmware: .podSmallColour) { skin, d in
        let w = 40.6, up = d.extra * 0.3, low = d.extra * 0.62, tint = Tint(skin.body), isDark = tint.brightness < 0.4
        d.body(.round(CGRect(0, 0, w, 88.9), 3.7), tint, .gloss, roll: 0.9, rim: 0xC8CCD0, rimWidth: 0.4)
        d.display(CGRect(5.1, 5 + up, 30.4, 22.8), pixels: (176, 132), bezel: CGRect(4.5, 4.4 + up, 31.6, 24), corner: 0.8, colour: isDark ? 0x050506 : 0xC3C7CB)
        clickWheel(&d, skin, w / 2, 62.2 + low, 14.8, 6.3, middle: isDark ? 0x0B0D0F : tint, dish: false, at: .nanoFirst)
        hold(&d, w)
        d.shine(d.outline, isDark ? 0.12 : 0.18, at: 0.45)
    }

    static let locket = Blueprint(width: 52.3, height: 69.8, depth: 6.5, firmware: .podSplit) { skin, d in
        let w = 52.3, tint = Tint(skin.body)
        d.body(.round(CGRect(0, 0, w, 69.8), 6.2), tint, .metal, roll: 1, rim: 0xC8CCD0, rimWidth: 0.45)
        d.display(CGRect(6, 5.1, 40.4, 30.3), pixels: (320, 240), bezel: CGRect(4.4, 4.2, 43.6, 32.1), corner: 1.3)
        clickWheel(&d, skin, w / 2, 52.1, 13.3, 6.5, middle: tint, at: .nanoThird)
        // Along the bottom on this one, beside the dock connector.
        d.holdSwitch(CGRect(w * 0.12, 69, 6.8, 1.6), 0xC9CCD0, dx: 1.4)
    }

    static let ribbon = Blueprint(width: 38.7, height: 90.7, depth: 6.2, fills: true, firmware: .podTall, shake: .another) { skin, d in
        let w = 38.7, up = d.extra * 0.2, low = d.extra * 0.6, h = 90.7 + d.extra, tint = Tint(skin.body)
        // An oval tube of aluminium with curved glass.
        d.outline = d.fills ? .rect(CGRect(0, 0, w, h)) : .round(CGRect(0, 0, w, h), 0.9)
        let box = d.outline.bounds
        d.art.fill(d.outline, .across(box, at: [(0, tint.darker(0.42)), (0.05, tint.darker(0.16)), (0.16, tint.lighter(0.24)), (0.36, tint.lighter(0.05)), (0.7, tint),
                                                (0.86, tint.lighter(0.12)), (0.96, tint.darker(0.22)), (1, tint.darker(0.5))]))
        if !d.fills {
            d.art.fill(CGRect(0.4, 0, w - 0.8, 0.4), .white(0.45))
            d.art.fill(CGRect(0.4, h - 0.4, w - 0.8, 0.4), .black(0.3))
        }
        let window = CGRect(2.5, 3.2 + up, 33.7, 42.6)
        d.display(CGRect(4.25, 4.5 + up, 30.2, 40.2), pixels: (240, 320), bezel: window, corner: 1.2, sunk: false)
        clickWheel(&d, skin, w / 2, 67.1 + low, 14.4, 6.6, middle: tint, at: .nanoFourth)
        d.holdSwitch(CGRect(w * 0.1, -0.7, w * 0.13, 1.4), tint, dx: 1.3)
        d.shine(.round(window, 1.2), 0.13)
    }

    // MARK: Touchscreens

    /// The button under the screen: a dish with a rounded square in it.
    private static func home(_ d: inout Device, _ x: Double, _ y: Double, _ radius: Double, _ tint: Tint, _ ink: Tint) {
        let form = Form.circle(x, y, radius)
        d.art.fill(form, .down(form.bounds, tint.darker(0.35), tint, tint.lighter(0.16)))
        d.art.stroke(form, .down(form.bounds, .black(0.5), .white(0.3)), 0.2)
        d.art.stroke(.round(d.at(x, y, radius * 0.72, radius * 0.72), radius * 0.17), ink, 0.35)
        d.key(form, .home, "Home", reach: 1)
    }

    static let slate = Blueprint(width: 61.8, height: 110, depth: 8, input: .touch, fills: true, firmware: .touchFirst) { skin, d in
        let w = 61.8, h = 110 + d.extra
        if !d.fills {
            // A steel back that wraps round a black front.
            sides(&d, sleep: CGRect(7, -0.5, 8, 1.2), 0x1A1B1D)
            d.body(.round(CGRect(0, 0, w, h), 9), 0x3A3C3F, .gloss, roll: 0.8, rim: 0xB9BDC1, rimWidth: 0.7)
            d.art.fill(.round(CGRect(1.9, 1.9, w - 3.8, h - 3.8), 7.2), 0x08090A)
        } else { d.body(.rect(.zero), 0x08090A, .gloss) }
        d.display(CGRect(6.2, (h - 74) / 2 - (d.fills ? 0 : 0.4), 49.4, 74), pixels: (320, 480))
        home(&d, w / 2, h - 9.6 - d.extra * 0.2, 5, 0x101113, 0x9A9DA3)
    }

    static let summit = Blueprint(width: 58.9, height: 111, depth: 7.2, input: .touch, fills: true, firmware: .touchFourth) { skin, d in
        let w = 58.9, h = 111 + d.extra, tint = Tint(skin.body), isDark = tint.brightness < 0.4
        sides(&d, sleep: CGRect(w - 15, -0.5, 8.5, 1.2), louder: CGRect(-0.5, 17, 1.2, 9), quieter: CGRect(-0.5, 28, 1.2, 9), 0x9DA1A6)
        d.body(.round(CGRect(0, 0, w, h), 8.8), isDark ? 0x0B0C0D : tint, .gloss, roll: 0.5, rim: 0xC4C8CC, rimWidth: 0.5)
        d.display(CGRect(4.75, (h - 74.1) / 2, 49.4, 74.1), pixels: (320, 480), bezel: CGRect(4.5, (h - 74.6) / 2, 49.9, 74.6), corner: 0.2, sunk: false)
        lens(&d, w / 2, 8.9 + d.extra * 0.25, 1.1)
        home(&d, w / 2, h - 9.4 - d.extra * 0.2, 5, isDark ? 0x141517 : 0xF2F2F1, isDark ? 0x9A9DA3 : 0x9EA2A7)
        d.shine(d.outline, isDark ? 0.09 : 0.05, at: 0.5)
    }

    static let reef = Blueprint(width: 58.6, height: 123.4, depth: 6.1, input: .touch, fills: true, firmware: .touchFifth) { skin, d in
        let w = 58.6, h = 123.4 + d.extra, isDark = Tint(skin.body).brightness < 0.4, edge = Tint(skin.edge ?? skin.body)
        sides(&d, sleep: CGRect(w - 16, -0.5, 9, 1.2), louder: CGRect(-0.5, 18, 1.2, 6), quieter: CGRect(-0.5, 26, 1.2, 6), edge)
        // Coloured aluminium shows as a rim round the glass, with a polished edge.
        d.body(.round(CGRect(0, 0, w, h), 7.6), edge, .metal, roll: 0.5)
        if !d.fills { d.art.stroke(.round(CGRect(0.55, 0.55, w - 1.1, h - 1.1), 7.1), .slant(d.outline.bounds, .white(0.9), edge.lighter(0.3), .white(0.6)), 0.3) }
        let front = Form.round(d.fills ? CGRect(0, 0, w, h) : CGRect(1.1, 1.1, w - 2.2, h - 2.2), d.fills ? 0 : 6.6)
        d.art.fill(front, isDark ? Tint(0x0B0C0D) : 0xFAFAFA)
        d.art.stroke(front, .black(0.25), 0.12)
        d.display(CGRect(4.5, (h - 88.1) / 2, 49.6, 88.1), pixels: (320, 568), bezel: CGRect(4.3, (h - 88.5) / 2, 50, 88.5), corner: 0.2, sunk: false)
        lens(&d, w / 2, 8.2 + d.extra * 0.25, 1)
        home(&d, w / 2, h - 9 - d.extra * 0.2, 5, isDark ? 0x141517 : 0xF4F4F4, isDark ? 0x9A9DA3 : 0x9EA2A7)
        d.shine(front, isDark ? 0.08 : 0.04, at: 0.5)
    }

    private static func lens(_ d: inout Device, _ x: Double, _ y: Double, _ radius: Double) {
        let form = Form.circle(x, y, radius)
        d.art.fill(form, .radial(Ink.even([0x39465C, 0x10141C, 0x050608]), CGPoint(x: x - radius * 0.3, y: y - radius * 0.3), radius))
        d.art.stroke(form, .black(0.5), 0.15)
    }

    static let ripple = Blueprint(width: 39.6, height: 76.5, depth: 5.4, input: .touch, firmware: .nanoTall, shake: .another) { skin, d in
        let w = 39.6, h = 76.5, isDark = Tint(skin.body).brightness < 0.4, edge = Tint(skin.edge ?? skin.body)
        // Two volume keys with Play between them, on the left; Sleep on top.
        let sides: [(Double, Device.Key, String)] = [(13, .louder, "Volume up"), (19.2, .play, "Play or pause"), (25.4, .quieter, "Volume down")]
        for (y, key, label) in sides {
            d.edgeKey(CGRect(-0.6, y, 1.3, 5.6), edge)
            d.key(.rect(CGRect(-1.5, y - 0.3, 3, 6.2)), key, label, reach: 1, repeats: key != .play, sinks: false)
        }
        d.edgeKey(CGRect(27, -0.5, 6.4, 1.2), edge)
        d.key(.rect(CGRect(26, -1.5, 8.4, 3)), .power, "Sleep", reach: 1, sinks: false)
        d.body(.round(CGRect(0, 0, w, h), 2.6), edge, .metal, roll: 0.7)
        let front = Form.round(CGRect(1.9, 1.7, w - 3.8, h - 3.4), 1.3)
        d.art.fill(front, isDark ? Tint(0x101113) : 0xFAFAFA)
        d.art.stroke(front, .slant(front.bounds, .black(0.3), .white(0.7)), 0.18)
        d.display(CGRect(4.45, 5.6, 30.7, 55.2), pixels: (240, 432), bezel: CGRect(4.2, 5.35, 31.2, 55.7), corner: 0.2, sunk: false)
        let x = w / 2, y = 67.4, form = Form.circle(x, y, 3.5)
        d.art.fill(form, .down(form.bounds, isDark ? 0x050506 : 0xEDEDEE, isDark ? 0x26282B : 0xFFFFFF))
        d.art.stroke(form, .down(form.bounds, .black(0.28), .white(0.4)), 0.15)
        d.art.stroke(.circle(x, y, 1.35), isDark ? Tint(0x8D9197) : 0xB4B8BC, 0.28)
        d.key(form, .home, "Home", reach: 1.5)
        d.shine(front, isDark ? 0.1 : 0.05, at: 0.5)
    }

    static let stamp = Blueprint(width: 40.9, height: 37.5, depth: 8.8, input: .touch, firmware: .nanoSquare, shake: .another) { skin, d in
        let w = 40.9, h = 37.5, tint = Tint(skin.body)
        let keys: [(Double, Double, Device.Key, String)] = [(4.4, 4.4, .quieter, "Volume down"), (9.4, 4.4, .louder, "Volume up"), (32.4, 4.6, .power, "Sleep")]
        for (x, width, key, label) in keys {
            d.edgeKey(CGRect(x, -0.7, width, 1.4), tint)
            d.key(.rect(CGRect(x - 0.2, -1.8, width + 0.4, 3.2)), key, label, reach: 1.4, repeats: key != .power, sinks: false)
        }
        d.body(.round(CGRect(0, 0, w, h), 1.8), tint, .metal, roll: 1)
        let front = Form.round(CGRect(1.9, 1.7, w - 3.8, h - 3.4), 3.6)
        d.art.fill(front, 0x050506)
        d.art.stroke(front, .slant(front.bounds, .black(0.6), .white(0.5)), 0.2)
        d.display(CGRect(6.2, 4.9, 28.5, 28.5), pixels: (240, 240))
        d.shine(front, 0.1, at: 0.6)
    }

    // MARK: No display

    static let lapel = Blueprint(width: 31.6, height: 29, depth: 8.7, input: .keys, firmware: .none, hasMenus: false) { skin, d in
        let w = 31.6, h = 29.0, tint = Tint(skin.body), x = w / 2, y = 15.2, ring = Tint(skin.control), ink = Tint(skin.controlText)
        // Along the top: the switch, the light and the VoiceOver button.
        d.edgeKey(CGRect(20.8, -0.45, 5.6, 1.2), 0xD5D8DB)
        d.edgeKey(CGRect(12.2, -0.3, 3.4, 1), 0xD5D8DB)
        d.body(.round(CGRect(0, 0, w, h), 1.5), tint, .metal, roll: 0.9)
        let form = Form.circle(x, y, 12.45), hub = Form.circle(x, y, 7.4)
        d.art.fill(form, .slant(form.bounds, ring.lighter(0.05), ring, ring.darker(0.08)))
        d.art.stroke(form, .slant(form.bounds, .black(0.4), .white(0.5)), 0.25)
        d.art.group(blur: 0.5) { $0.stroke(hub, .black(0.35), 0.8) }
        d.art.fill(hub, .slant(hub.bounds, tint.lighter(0.14), tint, tint.darker(0.12)))
        d.art.stroke(hub, .slant(hub.bounds, .white(0.7), .black(0.3)), 0.18)
        d.art.fill(Sign.plus(d.at(x, y - 10.2, 2, 2), 0.45), ink)
        d.art.fill(Sign.minus(d.at(x, y + 10, 2, 2), 0.45), ink)
        d.art.fill(Sign.previous(d.at(x - 10.15, y, 2.8, 1.45)), ink)
        d.art.fill(Sign.next(d.at(x + 10.15, y, 2.8, 1.45)), ink)
        // Black on silver, white on slate, and light grey on the colours.
        let sign: Tint = ring.brightness < 0.4 ? (tint.brightness > 0.4 ? 0x1C1D1F : ink) : tint.brightness > 0.68 ? ink : 0xB4BABF
        d.art.fill(Sign.playPause(d.at(x, y, 4.6, 2.2)), sign)
        let quarter: [(Double, Device.Key, String)] = [(-135, .louder, "Volume up"), (-45, .next, "Next"), (45, .quieter, "Volume down"), (135, .previous, "Previous")]
        for (start, key, label) in quarter { d.key(.arc(x, y, inner: 7.4, outer: 12.45, from: start, to: start + 90), key, label, repeats: key == .louder || key == .quieter) }
        d.key(hub, .play, "Play or pause")
        d.key(.rect(CGRect(11, -2.2, 6, 3.4)), .speak, "Say the song", reach: 1.5, sinks: false)
    }
}

extension Device {
    /// The colour of a one-colour display with its light on.
    mutating func lcdBack(_ tint: Tint) {
        guard let glass else { return }
        art.fill(glass.frame, .slant(glass.frame, tint.lighter(0.1), tint, tint.darker(0.06)))
    }
}

import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

extension Device {
    /// Four keys round a middle, as quarters of a ring: up, right, down, left.
    mutating func compass(_ x: Double, _ y: Double, inner: Double, outer: Double, _ keys: [(Key, String)], repeats: Bool = true, sinks: Bool = true) {
        for (i, key) in keys.enumerated() {
            let start = Double(i) * 90 - 135
            self.key(.arc(x, y, inner: inner, outer: outer, from: start, to: start + 90), key.0, key.1, repeats: repeats && (key.0 == .up || key.0 == .down), sinks: sinks)
        }
    }
    /// A rocker on the long edge, louder at the top.
    mutating func rocker(x: Double, _ top: Double, _ length: Double, _ tint: Tint) {
        edgeKey(CGRect(x - 0.7, top, 1.4, length), tint)
        let out = x < size.width / 2 ? -3.0 : -1
        key(.rect(CGRect(x + out, top - 0.5, 4, length / 2 + 0.5)), .louder, "Volume up", reach: 1.2, repeats: true, sinks: false)
        key(.rect(CGRect(x + out, top + length / 2, 4, length / 2 + 0.5)), .quieter, "Volume down", reach: 1.2, repeats: true, sinks: false)
    }
    /// The same on an edge along the top, louder at the right.
    mutating func rocker(y: Double, _ left: Double, _ length: Double, _ tint: Tint) {
        edgeKey(CGRect(left, y - 0.7, length, 1.4), tint)
        let out = y < size.height / 2 ? -3.0 : -1
        key(.rect(CGRect(left - 0.5, y + out, length / 2 + 0.5, 4)), .quieter, "Volume down", reach: 1.2, repeats: true, sinks: false)
        key(.rect(CGRect(left + length / 2, y + out, length / 2 + 0.5, 4)), .louder, "Volume up", reach: 1.2, repeats: true, sinks: false)
    }
}

extension Blueprint {
    private static let blueLight: Tint = 0x2F9BFF

    // MARK: Wheels

    static let halo = Blueprint(width: 44, height: 89, depth: 13.2, input: .dial, firmware: .sansaTall) { skin, d in
        let w = 44.0, h = 89.0, tint = Tint(skin.body), ink = Tint(skin.controlText), x = w / 2, y = 67.0
        // Record on the left, the card slot on the right, Hold on top.
        d.edgeKey(CGRect(-0.5, 17, 1.2, 8), 0x2A2C30)
        d.holdSwitch(CGRect(13, -0.5, 7, 1.2), 0x3A3C41, dx: 1.5)
        d.body(.round(CGRect(0, 0, w, h), 6.6), tint, .gloss, roll: 2.2)
        // The front stands a little proud, with polished sides falling away from it.
        let front = Form.round(CGRect(2.9, 1.6, w - 5.8, h - 4.2), 4.6)
        d.art.group(blur: 0.5) { $0.stroke(front, .black(0.7), 0.9) }
        d.art.fill(front, .slant(front.bounds, tint.lighter(0.02), tint.darker(0.35), tint.darker(0.6)))
        d.art.stroke(front, .slant(front.bounds, .white(0.3), .white(0.04), .white(0.12)), 0.18)
        d.art.fill(CGRect(8, h - 1.5, w - 16, 0.35), .white(0.5))
        d.display(CGRect(7.2, 6.8, 29.6, 37), pixels: (176, 220), bezel: CGRect(6.8, 6.4, 30.4, 37.8), corner: 0.6, screenCorner: 0.4)
        // Four keys curve round the wheel.
        for i in 0..<4 {
            let from = Double(i) * 90 - 90 - (i % 2 == 0 ? 40 : 38), form = Form.arc(x, y, inner: 11, outer: 15.1, from: from, to: from + (i % 2 == 0 ? 80 : 76))
            d.art.fill(form, .slant(form.bounds, tint.lighter(0.1), tint.darker(0.3)))
            d.art.stroke(form, .slant(form.bounds, .white(0.22), .black(0.5)), 0.2)
        }
        d.art.sansaPlay(d.at(x, y - 13.1, 2.7, 1.4), ink)
        d.art.sansaSkip(d.at(x - 13, y, 2.8, 1.4), ink, back: true)
        d.art.sansaSkip(d.at(x + 13, y, 2.8, 1.4), ink, back: false)
        d.art.sansaLines(d.at(x + 0.2, y + 13.1, 3.2, 2), ink)
        // The wheel: ribbed, see-through rubber, lit from below.
        let ring = Form.arc(x, y, inner: 7.9, outer: 10.3, from: 0, to: 359.99), circle = Form.circle(x, y, 9.1)
        d.art.group(blur: 1.3) { $0.stroke(circle, Tint(0x2A6CFF, 0.8), 3.4) }
        d.art.stroke(circle, .conic(Ink.even([0x3D74FF, 0x2B55E8, 0x4E86FF, 0x9CC4FF, 0x6FA2FF, 0x3D74FF]), CGPoint(x: x, y: y)), 2.4)
        for i in 0..<72 {
            let a = Double(i) * .pi / 36
            d.art.stroke(.path([.move(CGPoint(x: x + cos(a) * 8.1, y: y + sin(a) * 8.1)), .line(CGPoint(x: x + cos(a) * 10.1, y: y + sin(a) * 10.1))]), Tint(0x10256E, 0.35), 0.16)
        }
        d.art.stroke(.circle(x, y, 8), .white(0.35), 0.16)
        d.art.stroke(.circle(x, y, 10.25), .white(0.25), 0.16)
        let hub = Form.circle(x, y, 7.8)
        d.art.fill(hub, .radial(Ink.even([0x1B1C1F, 0x0C0D0E, 0x2C2E33]), CGPoint(x: x - 1.5, y: y - 2.2), 11))
        d.art.stroke(hub, .black(0.7), 0.25)
        d.compass(x, y, inner: 11.2, outer: 15.6, [(.play, "Play or pause"), (.right, "Next"), (.options, "Options"), (.left, "Previous")])
        d.parts.append(.init(form: ring, action: .ring([nil, nil, nil, nil]), label: "Scroll wheel", reach: 0.8, sinks: false))
        d.key(hub, .select, "Select")
        // Power, which is also the way back to the main menu.
        let button = Form.circle(8.2, 80.2, 2.1)
        d.art.fill(button, .slant(button.bounds, tint.lighter(0.14), tint.darker(0.3)))
        d.art.stroke(button, .slant(button.bounds, .white(0.3), .black(0.5)), 0.16)
        d.art.fill(Icon.power.forms(d.at(8.2, 80.2, 2.1, 2.1)), ink)
        d.art.text("menu", d.at(8.2, 83.4, 8, 2), Typeface(.round, 1.6), ink.faded(0.85), .centre)
        d.key(button, .home, "Main menu", reach: 1.6)
        d.shine(front, 0.1, at: 0.4)
    }

    static let beacon = Blueprint(width: 48, height: 78, depth: 8.3, input: .dial, firmware: .sansaWide) { skin, d in
        let w = 48.0, h = 78.0, tint = Tint(skin.body), isDark = tint.brightness < 0.45, ink: Tint = isDark ? 0xC8CCD2 : 0x3A3D42, x = w / 2, y = 57.6
        // Push it up for power, or slide it down to hold.
        d.holdSwitch(CGRect(w - 0.7, 66, 1.3, 7), 0x3A3C41, dy: 1.6, tap: .power, reach: 2)
        d.rocker(x: w, 44, 13, 0x4A4D53)
        // Its top and bottom bow outwards a little.
        let form = Form.path([.move(CGPoint(x: 0, y: 4)), .curve(CGPoint(x: 0, y: 1.8), CGPoint(x: 1.2, y: 1.1), CGPoint(x: 3.2, y: 0.8)), .curve(CGPoint(x: 16, y: -0.3), CGPoint(x: 32, y: -0.3), CGPoint(x: w - 3.2, y: 0.8)),
                              .curve(CGPoint(x: w - 1.2, y: 1.1), CGPoint(x: w, y: 1.8), CGPoint(x: w, y: 4)), .line(CGPoint(x: w, y: h - 4)),
                              .curve(CGPoint(x: w, y: h - 1.8), CGPoint(x: w - 1.2, y: h - 1.1), CGPoint(x: w - 3.2, y: h - 0.8)), .curve(CGPoint(x: 32, y: h + 0.3), CGPoint(x: 16, y: h + 0.3), CGPoint(x: 3.2, y: h - 0.8)),
                              .curve(CGPoint(x: 1.2, y: h - 1.1), CGPoint(x: 0, y: h - 1.8), CGPoint(x: 0, y: h - 4)), .close])
        d.body(form, isDark && tint.brightness < 0.25 ? Tint(0x17181A) : tint, .gloss, roll: 1.5)
        d.display(CGRect(5.1, 5.7, 37.8, 30.2), pixels: (220, 176), bezel: CGRect(4.2, 4.8, 39.6, 32), corner: 0.8, screenCorner: 0.3)
        // A smooth wheel, sunk in a lit ring. It and its middle are matt, in the colour of the case.
        let wheel = Form.circle(x, y, 12.5), matt = Tint(skin.control)
        d.art.fill(.circle(x, y, 13.6), .down(.init(at: x, y, 27, 27), .black(0.5), .black(0.1)))
        d.glow(.circle(x, y, 13), blueLight, 0.65)
        d.art.fill(wheel, .slant(wheel.bounds, matt.lighter(0.1), matt.darker(0.04), matt.darker(0.24)))
        d.art.stroke(wheel, .slant(wheel.bounds, .white(0.35), .black(0.6)), 0.2)
        let hub = Form.circle(x, y, 3.5)
        // The middle button stands proud of the wheel: it catches the light at the top and throws a shadow below.
        d.art.fill(.circle(x, y + 0.45, 3.85), .black(isDark ? 0.45 : 0.22))
        d.art.fill(.circle(x, y + 0.2, 3.7), .black(isDark ? 0.5 : 0.28))
        d.art.fill(hub, .down(hub.bounds, matt.lighter(isDark ? 0.24 : 0.3), matt.lighter(0.05), matt.darker(0.2)))
        d.art.stroke(hub, .down(hub.bounds, .white(isDark ? 0.45 : 0.75), .black(0.45)), 0.22)
        d.art.sansaPlay(d.at(x, 43.2, 2.7, 1.3), ink)
        d.art.sansaSkip(d.at(9, y, 2.9, 1.3), ink, back: true)
        d.art.sansaSkip(d.at(39, y, 2.9, 1.3), ink, back: false)
        d.art.sansaLines(d.at(x, 72.2, 2.6, 1.7), ink)
        d.parts.append(.init(form: .arc(x, y, inner: 3.6, outer: 13, from: 0, to: 359.99), action: .ring([.play, .right, .options, .left]), label: "Scroll wheel", reach: 1.4))
        d.key(hub, .select, "Select", reach: 1.4)
        d.art.fill(Sign.house(d.at(39.4, 41.6, 2.1, 1.9)), ink)
        let home = Form.circle(39.4, 46.4, 2.9)
        d.art.fill(home, .slant(home.bounds, .white(0.12), .black(0.3)))
        d.art.stroke(home, .slant(home.bounds, .black(0.55), .white(0.35)), 0.2)
        d.key(home, .home, "Main menu", reach: 1.6)
        d.shine(form, isDark ? 0.1 : 0.16, at: 0.4)
    }

    static let vista = Blueprint(width: 49.5, height: 109, depth: 8.7, input: .dial, firmware: .sansaVideo) { skin, d in
        let w = 49.5, h = 109.0, tint = Tint(skin.body), x = w / 2, y = 85.2
        d.rocker(x: 0, 71, 13, 0x3A3C41)
        d.holdSwitch(CGRect(w - 0.7, 70, 1.3, 8), 0x3A3C41, dy: 1.6, tap: .power)
        let form = Form.path([.move(CGPoint(x: 0.4, y: 5)), .curve(CGPoint(x: 0.4, y: 2), CGPoint(x: 2, y: 1.1), CGPoint(x: 4.6, y: 0.8)), .curve(CGPoint(x: 18, y: -0.3), CGPoint(x: 32, y: -0.3), CGPoint(x: w - 4.6, y: 0.8)),
                              .curve(CGPoint(x: w - 2, y: 1.1), CGPoint(x: w - 0.4, y: 2), CGPoint(x: w - 0.4, y: 5)), .curve(CGPoint(x: w + 0.2, y: 40), CGPoint(x: w + 0.2, y: 70), CGPoint(x: w - 0.4, y: h - 6)),
                              .curve(CGPoint(x: w - 0.6, y: h - 1.6), CGPoint(x: w - 3, y: h - 0.8), CGPoint(x: w - 6, y: h - 0.4)), .curve(CGPoint(x: 32, y: h + 0.2), CGPoint(x: 18, y: h + 0.2), CGPoint(x: 6, y: h - 0.4)),
                              .curve(CGPoint(x: 3, y: h - 0.8), CGPoint(x: 0.6, y: h - 1.6), CGPoint(x: 0.4, y: h - 6)), .curve(CGPoint(x: -0.2, y: 70), CGPoint(x: -0.2, y: 40), CGPoint(x: 0.4, y: 5)), .close])
        d.body(form, tint, .gloss, roll: 2.4)
        d.display(CGRect(6.4, 7.6, 36.7, 48.9), pixels: (240, 320), bezel: CGRect(5.7, 6.9, 38.1, 50.3), corner: 0.8, screenCorner: 0.2)
        d.art.fill(.circle(x, y, 13.8), .black(0.45))
        d.glow(.circle(x, y, 12.6), 0x18A4F5, 1.5)
        // The matt wheel lies well inside the ring of light.
        d.art.fill(.circle(x, y, 11.9), .black(0.75))
        let wheel = Form.circle(x, y, 11.6)
        d.art.fill(wheel, .slant(wheel.bounds, 0x3A3C40, 0x2A2B2E, 0x1C1D1F))
        d.art.stroke(wheel, .slant(wheel.bounds, .white(0.25), .black(0.7)), 0.2)
        /// A glossy dome that stands out of the case, with the light on its upper half.
        func dome(_ x: Double, _ y: Double, _ radius: Double) -> Form {
            let form = Form.circle(x, y, radius), light = CGRect(at: x, y - radius * 0.42, radius * 1.45, radius * 0.86)
            d.art.fill(.circle(x, y + radius * 0.07, radius * 1.1), .black(0.7))
            d.art.fill(form, .down(form.bounds, 0x4A4D52, 0x1B1C1F, 0x070708))
            d.art.fill(.oval(light), .down(light, .white(0.5), .white(0.03)))
            d.art.stroke(form, .down(form.bounds, .white(0.4), .black(0.5)), 0.18)
            return form
        }
        let hub = dome(x, y, 3.6)
        let lit: Tint = 0x2C9FE0
        d.art.sansaPlay(d.at(x, 68.4, 2.9, 1.5), lit)
        d.art.sansaLines(d.at(x, 102, 2.8, 1.9), lit)
        d.art.fill(Sign.house(d.at(36.2, 67.8, 2.2, 2)), lit)
        d.parts.append(.init(form: .arc(x, y, inner: 3.7, outer: 13.2, from: 0, to: 359.99), action: .ring([.play, .right, .options, .left]), label: "Scroll wheel", reach: 1.2))
        d.key(hub, .select, "Select", reach: 1.4)
        let home = dome(40.6, 71.2, 2.9)
        d.key(home, .home, "Main menu", reach: 1.6)
        d.shine(form, 0.1, at: 0.4)
    }

    static let relay = Blueprint(width: 52, height: 91, depth: 16, input: .dial, firmware: .sansaRadio) { skin, d in
        let w = 52.0, h = 91.0, x = 26.4, y = 74.4, tint: Tint = 0x1A1B1E, ink = Tint(0xD6DADF)
        d.holdSwitch(CGRect(38.5, 5.1, 7, 1.8), 0x3A3C41, dx: 1.5, tap: .power)
        // Volume, on the left where the case bulges.
        for (top, key, label) in [(19.5, Device.Key.louder, "Volume up"), (32.0, .quieter, "Volume down")] {
            d.edgeKey(CGRect(-0.2, top, 1.8, 11), 0x35373B)
            d.key(.rect(CGRect(-2.6, top, 4.4, 11)), key, label, reach: 1, repeats: true, sinks: false)
        }
        // The aerial stands up in a corner.
        let form = Form.path([.move(CGPoint(x: 3.2, y: 5)), .curve(CGPoint(x: 3.4, y: 1.6), CGPoint(x: 5, y: 1.2), CGPoint(x: 8, y: 0.8)), .curve(CGPoint(x: 13, y: 0.1), CGPoint(x: 18, y: 0), CGPoint(x: 21.5, y: 0.2)),
                              .curve(CGPoint(x: 24.4, y: 0.5), CGPoint(x: 24.6, y: 5.6), CGPoint(x: 28, y: 5.8)), .line(CGPoint(x: 45, y: 6.4)), .curve(CGPoint(x: 48.8, y: 6.6), CGPoint(x: 49.8, y: 7.6), CGPoint(x: 50, y: 11)),
                              .curve(CGPoint(x: 51.2, y: 34), CGPoint(x: 52, y: 62), CGPoint(x: 51.2, y: 83)), .curve(CGPoint(x: 50.8, y: 89), CGPoint(x: 46, y: 89.8), CGPoint(x: 42, y: 90.2)),
                              .curve(CGPoint(x: 32, y: 91), CGPoint(x: 20, y: 91), CGPoint(x: 10, y: 90.2)), .curve(CGPoint(x: 5, y: 89.8), CGPoint(x: 1.6, y: 88.6), CGPoint(x: 1.2, y: 82)),
                              .curve(CGPoint(x: 0.2, y: 60), CGPoint(x: 1.8, y: 30), CGPoint(x: 3.2, y: 5)), .close])
        d.body(form, tint, .gloss, roll: 2.6)
        d.outline = form
        d.display(CGRect(9.5, 10.4, 33.9, 45.2), pixels: (240, 320), bezel: CGRect(8.9, 9.8, 35.1, 46.4), corner: 0.4)
        // One curved strip is two keys.
        let strip = Form.path([.move(CGPoint(x: 9, y: 58.4)), .line(CGPoint(x: 43.6, y: 58.4)), .line(CGPoint(x: 43.6, y: 63.4)), .curve(CGPoint(x: 37, y: 61.2), CGPoint(x: 34, y: 60.2), CGPoint(x: 26.4, y: 60.2)),
                               .curve(CGPoint(x: 19, y: 60.2), CGPoint(x: 15, y: 61.2), CGPoint(x: 9, y: 63.4)), .close])
        d.art.fill(strip, .slant(strip.bounds, 0x3A3D42, 0x202225))
        d.art.stroke(strip, .slant(strip.bounds, .white(0.4), .black(0.5)), 0.2)
        for dot in [(14.5, 60.4), (17.8, 59.9), (35, 59.9), (38.3, 60.4)] { d.art.fill(.circle(dot.0, dot.1, 0.35), .black(0.5)) }
        d.key(.rect(CGRect(9, 57.6, 15, 6)), .options, "Left key", reach: 0.6)
        d.key(.rect(CGRect(28.8, 57.6, 15, 6)), .menu, "Right key", reach: 0.6)
        d.glow(.circle(x, y, 13.1), 0x35A8F0, 1)
        let wheel = Form.circle(x, y, 12.3)
        d.art.fill(wheel, .slant(wheel.bounds, 0x3C3E43, 0x26282B, 0x1A1B1D))
        d.art.stroke(wheel, .slant(wheel.bounds, .white(0.3), .black(0.6)), 0.25)
        for i in 0..<9 {
            let a = Double(i) * .pi * 2 / 9 - .pi / 2 + 0.35, dot = Form.circle(x + cos(a) * 8.8, y + sin(a) * 8.8, 0.7)
            d.art.fill(dot, .black(0.6))
            d.art.stroke(dot.moved(0.12, 0.14), .white(0.2), 0.14)
        }
        d.art.stroke(.circle(x, y, 5.5), .black(0.5), 0.35)
        d.raised(.circle(x, y, 4.6), 0x35373C, height: 0.5, shine: 0.5)
        d.art.fill(Sign.house(d.at(x, 58.9 + 0.2, 2.3, 2.1)), ink)
        d.art.sansaSkip(d.at(10.3, y, 3.4, 1.7), ink, back: true)
        d.art.sansaSkip(d.at(42.6, y, 3.4, 1.7), ink, back: false)
        d.art.sansaPlay(d.at(x, 88.9, 3, 1.4), ink)
        d.parts.append(.init(form: .arc(x, y, inner: 5, outer: 13.2, from: 0, to: 359.99), action: .ring([.home, .right, .play, .left]), label: "Thumb wheel", reach: 1))
        d.key(.circle(x, y, 4.8), .select, "Select")
        d.shine(form, 0.08, at: 0.35)
    }

    // MARK: Clips

    static let snippet = Blueprint(width: 34.5, height: 55, depth: 16.5, input: .keys, firmware: .sansaGlow) { skin, d in
        let w = 34.5, h = 55.0, tint = Tint(skin.body), isDark = tint.brightness < 0.5, ink: Tint = isDark ? 0xF2F4F6 : 0x2E3034, x = w / 2, y = 39.4
        d.rocker(x: w, 15, 13, 0xB9BDC2)
        d.holdSwitch(CGRect(-0.5, 19, 1.2, 9), 0xB9BDC2, dy: 1.6, tap: .power)
        // Straight sides with bowed ends.
        let form = Form.path([.move(CGPoint(x: 0.2, y: 4.6)), .curve(CGPoint(x: 0.2, y: 3), CGPoint(x: 0.8, y: 2.6), CGPoint(x: 2.2, y: 2.2)), .curve(CGPoint(x: 11, y: -0.7), CGPoint(x: 23.5, y: -0.7), CGPoint(x: w - 2.2, y: 2.2)),
                              .curve(CGPoint(x: w - 0.8, y: 2.6), CGPoint(x: w - 0.2, y: 3), CGPoint(x: w - 0.2, y: 4.6)), .line(CGPoint(x: w - 0.2, y: h - 4.6)),
                              .curve(CGPoint(x: w - 0.2, y: h - 3), CGPoint(x: w - 0.8, y: h - 2.6), CGPoint(x: w - 2.2, y: h - 2.2)), .curve(CGPoint(x: 23.5, y: h + 0.7), CGPoint(x: 11, y: h + 0.7), CGPoint(x: 2.2, y: h - 2.2)),
                              .curve(CGPoint(x: 0.8, y: h - 2.6), CGPoint(x: 0.2, y: h - 3), CGPoint(x: 0.2, y: h - 4.6)), .close])
        d.body(form, tint, .gloss, roll: 1.8)
        d.display(CGRect(6.7, 7, 21.2, 10.6), pixels: (128, 64), bezel: CGRect(6.1, 6.4, 22.4, 11.8), corner: 0.5, colour: 0x020203)
        d.art.fill(.circle(x, y, 11.8), .black(0.18))
        d.glow(.circle(x, y, 11.3), blueLight, 0.6)
        let pad = Form.circle(x, y, 10.9)
        d.art.fill(pad, .slant(pad.bounds, tint.lighter(0.03), tint.darker(0.16), tint.darker(0.32)))
        let hub = Form.circle(x, y, 4.5)
        d.art.fill(hub, .slant(hub.bounds, tint.lighter(0.06), tint.darker(0.2)))
        d.art.stroke(hub, .black(0.6), 0.28)
        d.art.stroke(.circle(x + 0.12, y + 0.15, 4.75), .white(0.14), 0.16)
        d.art.sansaPlay(d.at(x, y - 7.3, 2.4, 1.2), ink)
        d.art.sansaSkip(d.at(x - 7.5, y, 2.7, 1.2), ink, back: true)
        d.art.sansaSkip(d.at(x + 7.5, y, 2.7, 1.2), ink, back: false)
        d.art.sansaLines(d.at(x, y + 7.4, 2.1, 1.7), ink)
        d.compass(x, y, inner: 4.6, outer: 11.6, [(.up, "Up, or play and pause"), (.right, "Next"), (.down, "Down, or options"), (.left, "Previous")])
        d.key(hub, .select, "Select")
        d.art.fill(Sign.house(d.at(28, 23.2, 2, 1.8)), ink)
        let home = Form.circle(28, 27.2, 2.4)
        d.art.fill(home, .slant(home.bounds, tint.darker(0.05), tint.darker(0.2)))
        d.art.stroke(home, .black(0.6), 0.25)
        d.key(home, .home, "Main menu", reach: 1.8)
        d.shine(form, isDark ? 0.12 : 0.2, at: 0.35)
    }

    static let zipper = Blueprint(width: 36.9, height: 57.4, depth: 14.5, input: .keys, firmware: .sansaZip) { skin, d in
        let w = 36.9, h = 57.4, tint = Tint(skin.body), x = w / 2, isBlack = tint.brightness < 0.25, plate: Tint = isBlack ? 0x232427 : 0xE9EAEC, ink: Tint = isBlack ? 0xD8DBDF : 0x8D9197
        // A quick press of the power key locks the others.
        d.edgeKey(CGRect(13, -0.5, 11, 1.2), tint)
        d.key(.rect(CGRect(12.4, -1.4, 12.2, 2.6)), .hold, "Lock", reach: 1.8, sinks: false)
        d.rocker(x: 0, 14, 16, tint)
        d.body(.round(CGRect(0, 0, w, h), 5.8), tint, .gloss, roll: 1.6)
        // Its front is one shallow tray: colour above, white below.
        let lower = Form.box(CGRect(1.5, 37.8, w - 3, h - 39.3), 0, 0, 4.6, 4.6)
        d.art.fill(lower, .slant(lower.bounds, plate.lighter(0.3), plate, plate.darker(0.1)))
        d.art.stroke(lower, .down(lower.bounds, .black(0.35), .white(0.4)), 0.2)
        d.display(CGRect(7.4, 5.6, 22.1, 22.1), pixels: (96, 96), bezel: CGRect(6.4, 4.6, 24.1, 24.1), corner: 2.2, screenCorner: 0.4)
        d.raised(.round(CGRect(5.2, 35.3, 6.4, 5.1), 1), plate, height: 0.35, shine: 0.6)
        d.art.fill(Sign.returning(d.at(8.4, 37.85, 3, 1.9)), isBlack ? ink : 0x4A4E54)
        d.raised(.round(d.at(x, 46.8, 10.7, 3.2), 0.9), isBlack ? 0xF0F1F2 : plate, height: 0.35, shine: 0.7)
        d.art.sansaPlay(d.at(x, 40.8, 2.4, 1.1), ink)
        d.art.sansaSkip(d.at(8.1, 46.8, 2.8, 1.2), ink, back: true)
        d.art.sansaSkip(d.at(w - 8.1, 46.8, 2.8, 1.2), ink, back: false)
        d.art.sansaLines(d.at(x, 52.8, 2.2, 1.6), ink)
        d.key(.round(CGRect(5.2, 35.3, 6.4, 5.1), 1), .menu, "Back", reach: 1.2)
        d.key(.round(CGRect(12.4, 38.8, 12, 5.6), 1), .up, "Up, or play and pause", repeats: true)
        d.key(.round(CGRect(2.4, 42.3, 9.6, 9), 1), .left, "Previous")
        d.key(.round(CGRect(24.9, 42.3, 9.6, 9), 1), .right, "Next")
        d.key(.round(CGRect(12.4, 49.6, 12, 5.6), 1), .down, "Down, or options", repeats: true)
        d.key(.round(d.at(x, 46.8, 10.7, 3.2), 0.9), .select, "Select", reach: 0.8)
        d.shine(.round(CGRect(6.4, 4.6, 24.1, 24.1), 2.2), 0.1, at: 0.5)
    }

    static let sprint = Blueprint(width: 44.5, height: 65.8, depth: 16.8, input: .keys, firmware: .sansaSport) { skin, d in
        let w = 44.5, h = 65.8, tint = Tint(skin.body), trim = Tint(skin.control), x = w / 2, ink: Tint = 0xE8EAED
        d.rocker(x: 0, 16, 19, tint)
        d.body(.round(CGRect(0, 0, w, h), 9.6), tint, .matte, roll: 2)
        // A coloured band round a black front.
        let band = Form.round(CGRect(0.9, 0.9, w - 1.8, h - 1.8), 9), front = Form.round(CGRect(2.7, 2.7, w - 5.4, h - 5.4), 7.6)
        d.art.fill(band, .slant(band.bounds, trim.lighter(0.25), trim, trim.darker(0.25)))
        d.art.fill(front, .slant(front.bounds, 0x202124, 0x121315, 0x0A0B0C))
        d.art.stroke(front, .slant(front.bounds, .black(0.7), .white(0.2)), 0.25)
        d.display(CGRect(7.3, 5.4, 29.9, 29.9), pixels: (128, 128), bezel: CGRect(6.9, 5, 30.7, 30.7), corner: 0.6)
        d.art.fill(CGRect(2.9, 45, w - 5.8, 0.25), .black(0.8))
        d.art.fill(CGRect(2.9, 45.25, w - 5.8, 0.18), .white(0.18))
        d.raised(.oval(d.at(9.6, 45, 9.4, 5.6)), 0x1C1D20, height: 0.35, shine: 0.3)
        d.art.fill(Sign.returning(d.at(9.6, 45, 3.5, 2.1)), ink)
        d.raised(.oval(d.at(x, 54.6, 16.2, 5)), trim, height: 0.4, shine: 0.5)
        d.art.sansaPlay(d.at(x, 48.6, 2.8, 1.3), ink)
        d.art.sansaSkip(d.at(8.8, 54.6, 3.1, 1.4), ink, back: true)
        d.art.sansaSkip(d.at(w - 8.8, 54.6, 3.1, 1.4), ink, back: false)
        d.art.sansaLines(d.at(x, 60, 2.6, 1.8), ink)
        d.key(.oval(d.at(9.6, 45, 9.4, 5.6)), .menu, "Back", reach: 1)
        d.key(.round(CGRect(15, 46, 14.5, 5.6), 1), .up, "Up, or play and pause", repeats: true)
        d.key(.round(CGRect(3.4, 49, 10, 10), 1), .left, "Previous")
        d.key(.round(CGRect(31, 49, 10, 10), 1), .right, "Next")
        d.key(.round(CGRect(15, 57.6, 14.5, 5.2), 1), .down, "Down, or options", repeats: true)
        d.key(.oval(d.at(x, 54.6, 16.2, 5)), .select, "Select")
        d.shine(front, 0.08, at: 0.45)
    }

    // MARK: Touch pad

    static let glide = Blueprint(width: 51.6, height: 97, depth: 8.1, input: .pad, firmware: .sansaPlus) { skin, d in
        let w = 51.6, h = 97.0, tint = Tint(skin.body), isPale = tint.brightness > 0.7, x = w / 2, y = 77.1, ink: Tint = isPale ? 0x6A6E75 : .white()
        // The volume at the left, and power in the middle of the top.
        d.rocker(x: 0, 16.5, 19.4, 0xD0D4D8)
        d.edgeKey(CGRect(20, -0.7, 12, 1.5), 0xD0D4D8)
        d.key(.rect(CGRect(19.4, -1.6, 13.2, 3)), .power, "Turn the display off", reach: 1.8, sinks: false)
        // Very round corners on sides that bow outwards.
        let form = Form.path([.move(CGPoint(x: 0.5, y: 11)), .curve(CGPoint(x: 0.8, y: 4), CGPoint(x: 4.4, y: 1.4), CGPoint(x: 10.5, y: 0.8)), .curve(CGPoint(x: 20, y: -0.2), CGPoint(x: w - 20, y: -0.2), CGPoint(x: w - 10.5, y: 0.8)),
                              .curve(CGPoint(x: w - 4.4, y: 1.4), CGPoint(x: w - 0.8, y: 4), CGPoint(x: w - 0.5, y: 11)), .curve(CGPoint(x: w + 0.2, y: 36), CGPoint(x: w + 0.2, y: 60), CGPoint(x: w - 0.5, y: h - 11)),
                              .curve(CGPoint(x: w - 0.8, y: h - 4), CGPoint(x: w - 4.4, y: h - 1.4), CGPoint(x: w - 10.5, y: h - 0.8)), .curve(CGPoint(x: w - 20, y: h + 0.2), CGPoint(x: 20, y: h + 0.2), CGPoint(x: 10.5, y: h - 0.8)),
                              .curve(CGPoint(x: 4.4, y: h - 1.4), CGPoint(x: 0.8, y: h - 4), CGPoint(x: 0.5, y: h - 11)), .curve(CGPoint(x: -0.2, y: 60), CGPoint(x: -0.2, y: 36), CGPoint(x: 0.5, y: 11)), .close])
        d.body(form, tint, .gloss, roll: 2.4)
        let front = form.inset(1.7)
        d.art.fill(front, isPale ? .down(front.bounds, 0xFFFFFF, 0xEDEEEF) : tint.brightness < 0.2 ? .down(front.bounds, 0x0D0E10, 0x08090A) : .slant(front.bounds, tint.lighter(0.08), tint, tint.darker(0.12)))
        d.art.stroke(front, .slant(front.bounds, .white(0.35), .white(0.05), .white(0.2)), 0.2)
        d.display(CGRect(7.3, 10.4, 37, 49.3), pixels: (240, 320), bezel: CGRect(5.6, 8.6, 40.4, 52.9), corner: 0.8, colour: 0x08090A, sunk: false)
        // Signs that light up under the glass: a cross whose arms taper from the middle, which is left open.
        for (dx, dy, far) in [(-1.0, 0.0, 11.3), (1, 0, 11.3), (0, -1, 11.1), (0, 1, 11.1)] {
            let near = 2.1, wide = 0.62, thin = 0.16
            d.art.fill(.polygon([(x + dx * near + dy * wide, y + dy * near + dx * wide), (x + dx * far + dy * thin, y + dy * far + dx * thin),
                                 (x + dx * far - dy * thin, y + dy * far - dx * thin), (x + dx * near - dy * wide, y + dy * near - dx * wide)]), ink.faded(0.92))
        }
        d.art.fill(Sign.returning(d.at(10.3, 64.8, 3.6, 2.2)), ink)
        d.art.sansaPlay(d.at(w - 10.3, 64.8, 3.2, 1.8), ink)
        d.parts.append(.init(form: .round(CGRect(5, 68.2, w - 10, 23.6), 6), action: .pad([.up, .right, .down, .left], middle: .select), label: "Touch pad", sinks: false))
        d.key(.round(CGRect(3.6, 61.2, 14, 7), 2), .menu, "Back", reach: 0.4, sinks: false)
        d.key(.round(CGRect(w - 17.6, 61.2, 14, 7), 2), .play, "Play or pause", reach: 0.4, sinks: false)
        d.shine(front, isPale ? 0.05 : 0.09, at: 0.45)
    }

    // MARK: Lying down

    /// A lit square between four keys, as on the c200 and the Express. `band` is how wide its blue edge is, and `far` where the signs are.
    private static func square(_ d: inout Device, _ x: Double, _ y: Double, _ middle: Double, band: Double, far: (Double, Double), outer: Double, _ ink: Tint) {
        let core = Form.round(d.at(x, y, middle, middle), middle * 0.15), edge = Form.round(d.at(x, y, middle + band * 2, middle + band * 2), middle * 0.15 + band)
        d.art.group(blur: band) { $0.stroke(edge, Tint(0x3AA9F0, 0.55), band) }
        d.art.fill(edge, .slant(edge.bounds, 0x5CC0F2, 0x2E97DC))
        d.art.group(blur: 0.25) { $0.fill(core.moved(0.05, 0.3), .black(0.5)) }
        d.art.fill(core, .slant(core.bounds, 0xFFFFFF, 0xF3F7FA, 0xDCE5EC))
        d.art.sansaPlay(d.at(x, y - far.1, 1.95, 1), ink)
        d.art.sansaSkip(d.at(x - far.0, y, 2.2, 1), ink, back: true)
        d.art.sansaSkip(d.at(x + far.0, y, 2.2, 1), ink, back: false)
        d.art.sansaLines(d.at(x, y + far.1 + 0.3, 2.7, 1.8), ink)
        d.compass(x, y, inner: middle * 0.55, outer: outer, [(.up, "Up, or play and pause"), (.right, "Next"), (.down, "Down, or options"), (.left, "Previous")])
        d.key(core, .select, "Select")
    }

    static let dash = Blueprint(width: 79, height: 34, depth: 14, input: .keys, firmware: .sansaShort) { skin, d in
        let w = 79.0, h = 34.0, tint = Tint(skin.body), isPale = tint.brightness > 0.55, ink: Tint = tint.brightness < 0.25 ? 0x62ACD0 : .white(0.95)
        d.rocker(y: 0, 16, 14, 0x2A2C30)
        d.holdSwitch(CGRect(48, -0.6, 8, 1.4), 0x3A3C41, dx: 1.6)
        let form = Form.path([.move(CGPoint(x: 0.3, y: 6)), .curve(CGPoint(x: 0.4, y: 2), CGPoint(x: 2.6, y: 0.8), CGPoint(x: 6, y: 0.6)), .curve(CGPoint(x: 28, y: -0.2), CGPoint(x: 51, y: -0.2), CGPoint(x: w - 6, y: 0.6)),
                              .curve(CGPoint(x: w - 2.6, y: 0.8), CGPoint(x: w - 0.4, y: 2), CGPoint(x: w - 0.3, y: 6)), .curve(CGPoint(x: w + 0.1, y: 13), CGPoint(x: w + 0.1, y: 21), CGPoint(x: w - 0.3, y: h - 6)),
                              .curve(CGPoint(x: w - 0.4, y: h - 2), CGPoint(x: w - 2.6, y: h - 0.8), CGPoint(x: w - 6, y: h - 0.6)), .curve(CGPoint(x: 51, y: h + 0.2), CGPoint(x: 28, y: h + 0.2), CGPoint(x: 6, y: h - 0.6)),
                              .curve(CGPoint(x: 2.6, y: h - 0.8), CGPoint(x: 0.4, y: h - 2), CGPoint(x: 0.3, y: h - 6)), .curve(CGPoint(x: -0.1, y: 21), CGPoint(x: -0.1, y: 13), CGPoint(x: 0.3, y: 6)), .close])
        d.body(form, tint, .gloss, roll: 1.9)
        d.display(CGRect(8.2, 7.4, 32.4, 19.6), pixels: (132, 80), bezel: CGRect(7.6, 6.8, 33.6, 20.8), corner: 0.6, screenCorner: 0.3)
        // A raised track goes most of the way round the square, and stops short to leave a corner for the power key.
        let x = 62.4, y = 16.4, track = Form.path([
            .move(CGPoint(x: x + 7.5, y: y + 3.6)), .line(CGPoint(x: x + 7.5, y: y - 6.3)), .curve(CGPoint(x: x + 7.5, y: y - 7.3), CGPoint(x: x + 7, y: y - 7.8), CGPoint(x: x + 6, y: y - 7.8)),
            .line(CGPoint(x: x - 6, y: y - 7.8)), .curve(CGPoint(x: x - 7, y: y - 7.8), CGPoint(x: x - 7.5, y: y - 7.3), CGPoint(x: x - 7.5, y: y - 6.3)),
            .line(CGPoint(x: x - 7.5, y: y + 5.9)), .curve(CGPoint(x: x - 7.5, y: y + 6.9), CGPoint(x: x - 7, y: y + 7.3), CGPoint(x: x - 6, y: y + 7.3)),
            .line(CGPoint(x: x + 3.8, y: y + 7.3)), .line(CGPoint(x: x + 3.8, y: y + 10.1)), .line(CGPoint(x: x - 6.6, y: y + 10.1)),
            .curve(CGPoint(x: x - 9.2, y: y + 10.1), CGPoint(x: x - 10.3, y: y + 8.8), CGPoint(x: x - 10.3, y: y + 6.3)), .line(CGPoint(x: x - 10.3, y: y - 6.4)),
            .curve(CGPoint(x: x - 10.3, y: y - 9.2), CGPoint(x: x - 9, y: y - 10.5), CGPoint(x: x - 6.4, y: y - 10.5)), .line(CGPoint(x: x + 6.4, y: y - 10.5)),
            .curve(CGPoint(x: x + 9, y: y - 10.5), CGPoint(x: x + 10.2, y: y - 9.2), CGPoint(x: x + 10.2, y: y - 6.4)), .line(CGPoint(x: x + 10.2, y: y + 3.6)), .close,
        ])
        d.art.group(blur: 0.3) { $0.stroke(track.moved(0.1, 0.2), .black(0.4), 0.4) }
        d.art.fill(track, .slant(track.bounds, tint.lighter(0.09), tint.darker(0.12)))
        d.art.stroke(track, .slant(track.bounds, .white(0.42), .white(0.06), .white(0.25)), 0.16)
        square(&d, x, y, 7.5, band: 0.6, far: (5.85, 5.75), outer: 11.6, ink)
        let button = Form.round(d.at(x + 8, y + 7.75, 4.6, 4.6), 0.9)
        d.art.fill(button, .slant(button.bounds, tint.lighter(0.1), tint.darker(0.35)))
        d.art.stroke(button, .slant(button.bounds, .white(0.4), .black(0.5)), 0.2)
        d.art.fill(Icon.power.forms(d.at(x + 8, y + 7.75, 2.4, 2.4)), .white(0.95))
        d.art.text("menu", d.at(x + 8, y + 12, 9, 2.4), Typeface(.round, 1.7), ink, .centre)
        d.key(button, .home, "Main menu", reach: 1)
        d.shine(form, isPale ? 0.2 : 0.1, at: 0.42)
    }

    static let shuttle = Blueprint(width: 77, height: 25, depth: 16, input: .keys, firmware: .sansaExpress) { skin, d in
        let w = 77.0, h = 25.0, tint = Tint(skin.body), ink: Tint = 0xE4E7EB, y = 12.4
        d.rocker(y: h, 56, 13, 0x9DA1A6)
        d.holdSwitch(CGRect(w - 0.8, 9, 1.5, 6.6), 0x9DA1A6, dy: 1.5)
        d.body(.round(CGRect(0, 0, w, h), 2.6), tint, .gloss, roll: 1.4)
        // The cap over the USB plug, held by a thin line of shadow.
        d.art.fill(CGRect(13.6, 0, 0.35, h), .black(0.75))
        d.art.fill(CGRect(13.95, 0, 0.25, h), .white(0.25))
        d.art.fill(.round(CGRect(0.8, 9.4, 1.4, 6), 0.7), .black(0.6))
        d.display(CGRect(26, 6.6, 22, 11), pixels: (128, 64), bezel: CGRect(25.4, 6, 23.2, 12.2), corner: 0.4, colour: 0x020203)
        let block = Form.round(d.at(64.8, y, 20.4, 20.4), 3.4)
        d.art.group(blur: 0.4) { $0.stroke(block, .black(0.5), 0.8) }
        d.art.fill(block, .slant(block.bounds, tint.lighter(0.08), tint.darker(0.25)))
        d.art.stroke(block, .slant(block.bounds, .white(0.4), .white(0.05), .white(0.2)), 0.2)
        square(&d, 64.8, y, 7.6, band: 1.2, far: (7.2, 6.8), outer: 12, ink)
        d.shine(d.outline, 0.1, at: 0.42)
    }

    static let nugget = Blueprint(width: 78, height: 37, depth: 18, input: .keys, firmware: .sansaPlain, isLCD: true) { skin, d in
        let w = 78.0, h = 37.0, tint = Tint(skin.body), x = 58.0, y = 18.4
        // Keys along the top: power and menu, then a long rocker for the volume. Hold is along the bottom.
        for (left, width) in [(7.8, 6.6), (20.4, 14)] { d.edgeKey(CGRect(left, left < 10 ? 1.6 : 1.2, width, 1.8), 0xD5D9DE) }
        d.key(.rect(CGRect(6.6, -1.4, 9, 5)), .home, "Main menu", reach: 1, sinks: false)
        d.key(.rect(CGRect(20.4, -1.8, 7, 5)), .louder, "Volume up", reach: 1, repeats: true, sinks: false)
        d.key(.rect(CGRect(27.4, -1.8, 7, 5)), .quieter, "Volume down", reach: 1, repeats: true, sinks: false)
        d.holdSwitch(CGRect(20.5, h - 2.8, 9, 1.9), 0xD5D9DE, dx: 1.6, reach: 2.4)
        // A waist between the display and a flared end.
        let form = Form.path([.move(CGPoint(x: 1.6, y: 6)), .curve(CGPoint(x: 2.2, y: 2.6), CGPoint(x: 3.4, y: 2.2), CGPoint(x: 6, y: 2.2)), .line(CGPoint(x: 34, y: 2.4)), .curve(CGPoint(x: 41, y: 2.4), CGPoint(x: 42, y: 0.2), CGPoint(x: 49, y: 0.2)),
                              .line(CGPoint(x: 73, y: 0.2)), .curve(CGPoint(x: 75.6, y: 0.2), CGPoint(x: 76.2, y: 0.8), CGPoint(x: 76.6, y: 3)), .curve(CGPoint(x: 78.4, y: 13), CGPoint(x: 78.4, y: 24), CGPoint(x: 76.6, y: 34)),
                              .curve(CGPoint(x: 76.2, y: 36.2), CGPoint(x: 75.6, y: 36.8), CGPoint(x: 73, y: 36.8)), .line(CGPoint(x: 49, y: 36.8)), .curve(CGPoint(x: 42, y: 36.8), CGPoint(x: 41, y: 34.6), CGPoint(x: 34, y: 34.6)),
                              .line(CGPoint(x: 6, y: 34.8)), .curve(CGPoint(x: 3.4, y: 34.8), CGPoint(x: 2.2, y: 34.4), CGPoint(x: 1.6, y: 31)), .curve(CGPoint(x: 0, y: 23), CGPoint(x: 0, y: 14), CGPoint(x: 1.6, y: 6)), .close])
        d.body(form, tint, .metal, roll: 2.6)
        // A white face between coloured sides.
        let face = Form.path([.move(CGPoint(x: 4.4, y: 8)), .curve(CGPoint(x: 4.8, y: 6.4), CGPoint(x: 5.4, y: 6.2), CGPoint(x: 7, y: 6.2)), .line(CGPoint(x: 34, y: 6.4)), .curve(CGPoint(x: 41, y: 6.4), CGPoint(x: 43, y: 3.4), CGPoint(x: 49, y: 3.4)),
                              .line(CGPoint(x: 72, y: 3.2)), .curve(CGPoint(x: 73.4, y: 3.2), CGPoint(x: 73.6, y: 3.8), CGPoint(x: 73.8, y: 5)), .curve(CGPoint(x: 75, y: 13), CGPoint(x: 75, y: 24), CGPoint(x: 73.8, y: 32)),
                              .curve(CGPoint(x: 73.6, y: 33.2), CGPoint(x: 73.4, y: 33.8), CGPoint(x: 72, y: 33.8)), .line(CGPoint(x: 49, y: 33.6)), .curve(CGPoint(x: 43, y: 33.6), CGPoint(x: 41, y: 30.6), CGPoint(x: 34, y: 30.6)),
                              .line(CGPoint(x: 7, y: 30.8)), .curve(CGPoint(x: 5.4, y: 30.8), CGPoint(x: 4.8, y: 30.6), CGPoint(x: 4.4, y: 29)), .curve(CGPoint(x: 3.2, y: 22), CGPoint(x: 3.2, y: 15), CGPoint(x: 4.4, y: 8)), .close])
        d.art.fill(face, .slant(face.bounds, 0xFFFFFF, 0xF1F2F2, 0xDDDFE1))
        d.art.stroke(face, .slant(face.bounds, .black(0.35), .black(0.1), .black(0.3)), 0.2)
        d.display(CGRect(9.2, 11.5, 28, 14), pixels: (128, 64), bezel: CGRect(8.2, 10.4, 30, 16.2), corner: 1.1, colour: 0x1A2430)
        d.art.fill(.round(CGRect(8.6, 10.8, 29.2, 15.4), 0.8), 0x2F8DE4)
        d.lcdBack(0x2F8DE4)
        // Four slanting bars between the keys.
        for i in 0..<4 {
            d.art.turned(Double(i) * 90 + 45, about: CGPoint(x: x, y: y)) { a in
                let bar = Form.round(CGRect(x + 4.6, y - 0.55, 11.4, 1.1), 0.55)
                a.fill(bar, .down(bar.bounds, tint.darker(0.35), tint))
            }
        }
        d.art.fill(.circle(x, y, 5), .slant(d.at(x, y, 10, 10), tint.lighter(0.1), tint.darker(0.3)))
        d.raised(.circle(x, y, 3.8), 0xF4F5F5, height: 0.4, shine: 0.8)
        let ink: Tint = 0x8A939C
        d.art.sansaPlay(d.at(x, y - 9.7, 3.4, 1.5), ink)
        d.art.sansaSkip(d.at(x - 10.6, y, 3.2, 1.5), ink, back: true)
        d.art.sansaSkip(d.at(x + 10.6, y, 3.2, 1.5), ink, back: false)
        d.art.text("REPEAT / AB", d.at(x, y + 9.8, 16, 2.6), Typeface(.neueMedium, 1.7), ink, .centre)
        d.compass(x, y, inner: 5, outer: 15.5, [(.up, "Up, or play and pause"), (.right, "Next"), (.down, "Down, or repeat"), (.left, "Previous")])
        d.key(.circle(x, y, 4), .select, "Select", reach: 0.5)
    }

    // MARK: No display

    static let maraca = Blueprint(width: 38, height: 69, depth: 30, input: .keys, firmware: .none, hasMenus: false, shake: .another) { skin, d in
        let w = 38.0, h = 69.0, tint = Tint(skin.body), white: Tint = 0xF6F7F8, x = w / 2
        // A drum with a waist, seen from the side.
        func edge(_ y: Double) -> Double { let t = (y - 34.5) / 34.5; return 4.6 * (1 - t * t) }
        func slice(_ top: Double, _ bottom: Double, bow: Double = 1.6) -> Form {
            let steps = stride(from: 0.0, through: 1, by: 0.1).map { top + (bottom - top) * $0 }
            var path: [Form.Segment] = [.move(CGPoint(x: edge(top), y: top)), .curve(CGPoint(x: w * 0.3, y: top - bow), CGPoint(x: w * 0.7, y: top - bow), CGPoint(x: w - edge(top), y: top))]
            path += steps.dropFirst().map { .line(CGPoint(x: w - edge($0), y: $0)) }
            path.append(.curve(CGPoint(x: w * 0.7, y: bottom - bow), CGPoint(x: w * 0.3, y: bottom - bow), CGPoint(x: edge(bottom), y: bottom)))
            path += steps.reversed().dropFirst().map { .line(CGPoint(x: edge($0), y: $0)) }
            return .path(path + [.close])
        }
        func paint(_ form: Form, _ tint: Tint, _ d: inout Drawing) {
            let pale = tint.brightness > 0.7
            d.fill(form, .across(CGRect(1, 0, w - 2, h), at: [(0, tint.darker(pale ? 0.28 : 0.45)), (0.12, tint.darker(0.08)), (0.26, tint.lighter(pale ? 0.8 : 0.35)), (0.42, tint), (0.8, tint.darker(0.06)), (1, tint.darker(pale ? 0.32 : 0.55))]))
        }
        let whole = slice(2.6, h - 0.8)
        d.outline = whole
        d.art.fill(.oval(CGRect(edge(2.6), 0.2, w - 2 * edge(2.6), 5)), .slant(CGRect(0, 0, w, 5), tint.darker(0.1), tint.darker(0.35)))
        paint(slice(2.6, 5), tint, &d.art)
        paint(slice(5, 15.4), white, &d.art)
        paint(slice(15.4, 55), tint, &d.art)
        paint(slice(55, 65.6), white, &d.art)
        paint(slice(65.6, h - 0.8), tint, &d.art)
        for y in [5.0, 15.4, 55, 65.6] {
            d.art.stroke(.path([.move(CGPoint(x: edge(y), y: y)), .curve(CGPoint(x: w * 0.3, y: y - 1.6), CGPoint(x: w * 0.7, y: y - 1.6), CGPoint(x: w - edge(y), y: y))]), .black(0.3), 0.18)
        }
        let ink = tint.darker(0.05)
        d.art.fill(Sign.minus(d.at(x - 12, 10.2, 2.6, 2.6), 0.6), ink)
        d.art.fill(Sign.plus(d.at(x + 12, 10.2, 2.8, 2.8), 0.6), ink)
        d.art.fill(Sign.previous(d.at(x - 12, 60, 3.6, 1.8)), ink)
        d.art.fill(Sign.next(d.at(x + 12, 60, 3.6, 1.8)), ink)
        // A lit ring round a key in the case's own colour.
        d.glow(.circle(x, 46, 4.4), 0x4FC9D8, 0.95)
        let button = Form.circle(x, 46, 3.8)
        d.art.fill(button, .slant(button.bounds, tint.darker(0.05), tint.darker(0.28)))
        d.art.fill(Sign.playPause(d.at(x, 46, 3.4, 2)), .white())
        d.key(.rect(CGRect(0, 3.4, w / 2, 12)), .quieter, "Volume down", repeats: true, sinks: false)
        d.key(.rect(CGRect(w / 2, 3.4, w / 2, 12)), .louder, "Volume up", repeats: true, sinks: false)
        d.key(.rect(CGRect(0, 53.6, w / 2, 13)), .previous, "Previous", sinks: false)
        d.key(.rect(CGRect(w / 2, 53.6, w / 2, 13)), .next, "Next", sinks: false)
        d.key(button, .play, "Play or pause", reach: 1.4)
    }
}

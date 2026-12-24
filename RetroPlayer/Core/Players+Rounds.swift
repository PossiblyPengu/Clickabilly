import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

/// Discs, beans, eggs and cubes.
extension Blueprint {
    static let pebble = Blueprint(width: 73, height: 73, depth: 23, input: .keys, firmware: .none, hasMenus: false) { skin, d in
        // Measured from its guide: 36.5 out from the middle, with a square bite for the headphones.
        let c = 36.5, tint = Tint(skin.body), bite = CGPoint(x: c + 18.7, y: c + 13.8)
        func on(_ angle: Double, _ r: Double) -> CGPoint { CGPoint(x: c + cos(angle * .pi / 180) * r, y: c + sin(angle * .pi / 180) * r) }
        // The circle, walked round in short arcs from one end of the bite to the other.
        func edge(_ r: Double, _ inset: Double) -> Form {
            let corner = CGPoint(x: bite.x - inset, y: bite.y - inset)
            let from = acos((corner.x + 1.6 - c) / r) * 180 / .pi, to = 360 + asin((corner.y - 1.6 - c) / r) * 180 / .pi
            var steps: [Form.Segment] = [.move(on(from + 2.6, r))]
            let count = 24, step = (to - from - 5.2) / Double(count), pull = 4.0 / 3 * tan(step * .pi / 720) * r
            for index in 0..<count {
                let a = from + 2.6 + Double(index) * step, b = a + step, p = on(a, r), q = on(b, r), u = a * .pi / 180, v = b * .pi / 180
                steps.append(.curve(CGPoint(x: p.x - sin(u) * pull, y: p.y + cos(u) * pull), CGPoint(x: q.x + sin(v) * pull, y: q.y - cos(v) * pull), q))
            }
            let far = sqrt(r * r - (corner.y - c) * (corner.y - c)) + c, low = sqrt(r * r - (corner.x - c) * (corner.x - c)) + c
            steps += [.curve(CGPoint(x: far + 0.3, y: corner.y - 0.4), CGPoint(x: far - 0.4, y: corner.y), CGPoint(x: far - 2, y: corner.y)), .line(CGPoint(x: corner.x + 1, y: corner.y)),
                      .curve(CGPoint(x: corner.x + 0.3, y: corner.y), CGPoint(x: corner.x, y: corner.y + 0.3), CGPoint(x: corner.x, y: corner.y + 1)), .line(CGPoint(x: corner.x, y: low - 2)),
                      .curve(CGPoint(x: corner.x, y: low - 0.4), CGPoint(x: corner.x - 0.4, y: low + 0.3), on(from + 2.6, r)), .close]
            return .path(steps)
        }
        // The black underside shows in the bite, with the socket in it.
        d.behind.fill(.circle(c, c, 35.4), 0x232426)
        let socket = CGPoint(x: c + 25.8, y: c + 16)
        d.behind.fill(.round(CGRect(at: socket.x, socket.y, 5, 4), 1), 0x0B0B0C)
        d.body(edge(36.5, 0), tint, .metal, roll: 0.8)
        let dome = edge(36.5, 0)
        // Polished steel, dished in the middle: dark near the keys, bright at the shoulder.
        d.art.fill(dome, .radial(Ink.stops([(0, 0x9DA1A6), (0.55, 0xAEB2B7), (0.7, 0xD9DCDF), (0.84, 0xFAFBFB), (0.93, 0xEDEFF0), (0.98, 0xB4B8BC), (1, 0x85898E)]), CGPoint(x: c, y: c), 36.5))
        d.art.group(clip: dome) { a in
            a.fill(.circle(c, c, 36.5), .conic(Ink.stops([(0, .white(0)), (0.08, .black(0.12)), (0.18, .white(0)), (0.34, .white(0.25)), (0.5, .black(0.05)), (0.6, .white(0.45)), (0.72, .white(0)), (0.86, .black(0.1)), (1, .white(0))]), CGPoint(x: c, y: c)))
            a.group(blur: 0.5) { $0.stroke(edge(35.2, 1.3), .white(0.8), 0.6) }
        }
        d.art.stroke(dome, .slant(dome.bounds, .white(0.7), .black(0.55)), 0.35)
        // The rubber keypad: GO, a ring for songs and lists, and a ring for the volume.
        let rubber: Tint = 0x2C2A2B, slot: Tint = 0x0E0D0E, ink: Tint = 0xF3F3F3
        d.art.fill(.circle(c, c, 20.7), .slant(CGRect(at: c, c, 41.4, 41.4), 0x3A3B3D, 0xF0F1F2))
        let pad = Form.circle(c, c, 20.2)
        d.art.fill(pad, .radial(Ink.stops([(0, rubber.lighter(0.3)), (0.55, rubber.lighter(0.22)), (0.8, rubber.lighter(0.1)), (1, rubber.darker(0.25))]), CGPoint(x: c, y: c - 3), 22))
        d.art.stroke(pad, slot, 0.5)
        func cut(_ angle: Double, _ from: Double, _ to: Double, _ width: Double) { d.art.stroke(.path([.move(on(angle, from)), .line(on(angle, to))]), slot, width) }
        for angle in [-135.0, -45, 62.7, 117.3] { cut(angle, 11.7, 20.2, 0.35) }
        for angle in [45.0, 135, 225, 315] { cut(angle, 4.2, 11.7, 0.9) }
        d.art.stroke(.circle(c, c, 11.7), slot, 0.5)
        d.art.fill(.circle(c, c, 4.2), .radial(Ink.even([0x7A7879, 0x3A3839]), CGPoint(x: c, y: c - 1), 5))
        d.art.stroke(.circle(c, c, 4.2), slot, 0.5)
        d.art.text("GO", CGRect(at: c, c, 8, 3.4), Typeface(.round, 2.7), ink, .centre)
        d.art.fill(Sign.chevronUp(CGRect(at: c, c - 15.9, 2.9, 1.7), 0.45), ink)
        d.art.fill(Sign.chevronDown(CGRect(at: c, c + 16.3, 2.9, 1.7), 0.45), ink)
        d.art.fill(Sign.up(CGRect(at: c, c - 9.8, 2.7, 1.4)), ink)
        d.art.fill(Sign.down(CGRect(at: c, c + 9.6, 2.7, 1.4)), ink)
        d.art.fill(Sign.rewind(CGRect(at: c - 9.3, c, 2.8, 2.2)), ink)
        d.art.fill(Sign.forward(CGRect(at: c + 9.5, c, 2.8, 2.2)), ink)
        d.key(.arc(c, c, inner: 11.9, outer: 20.2, from: -134, to: -46), .louder, "Volume up", reach: 0.6, repeats: true)
        d.key(.arc(c, c, inner: 11.9, outer: 20.2, from: 63.5, to: 116.5), .quieter, "Volume down", reach: 0.6, repeats: true)
        d.key(.arc(c, c, inner: 4.4, outer: 11.6, from: -134, to: -46), .next, "Next song")
        d.key(.arc(c, c, inner: 4.4, outer: 11.6, from: 46, to: 134), .previous, "Previous song")
        d.key(.arc(c, c, inner: 4.4, outer: 11.6, from: -44, to: 44), .nextList, "Next playlist")
        d.key(.arc(c, c, inner: 4.4, outer: 11.6, from: 136, to: 224), .previousList, "Previous playlist")
        d.key(.circle(c, c, 4.2), .play, "Go: play or pause", reach: 0.6)
    }

    static let discus = Blueprint(width: 130, height: 130, depth: 28, input: .keys, firmware: .expanium, isLCD: true, hasMenus: false) { skin, d in
        // Laid out in shares of its radius, as its guide draws it from above.
        let c = 65.0, silver = Tint(skin.body), dark: Tint = 0x4A5058, blue = Tint(skin.control)
        func x(_ share: Double) -> Double { c + share * c }
        d.body(.circle(c, c, c), dark, .matte, roll: 2.6)
        // Its lid: a wide polished rim round a gently domed middle.
        let lid = Form.circle(c, c, 61.6)
        d.art.group(blur: 1.2) { $0.stroke(lid, .black(0.6), 1.6) }
        d.art.fill(lid, .conic(Ink.stops([(0, silver.darker(0.08)), (0.12, silver.darker(0.2)), (0.25, silver), (0.38, silver.lighter(0.5)), (0.5, silver.darker(0.12)), (0.62, silver.lighter(0.65)), (0.75, silver), (0.88, silver.lighter(0.35)), (1, silver.darker(0.08))]), CGPoint(x: c, y: c)))
        let dome = Form.circle(c, c, 54.6)
        d.art.group(blur: 0.8) { $0.stroke(dome, .slant(dome.bounds, .black(0.4), .white(0.9)), 1.2) }
        d.art.fill(dome, .slant(dome.bounds, silver.lighter(0.5), silver.lighter(0.12), silver.darker(0.1)))
        d.art.group(clip: dome) { a in a.fill(.circle(c - 20, c - 30, 70), .radial(Ink.stops([(0, .white(0.5)), (0.6, .white(0.08)), (1, .white(0))]), CGPoint(x: c - 20, y: c - 30), 70)) }
        // Where it opens.
        d.art.fill(.round(CGRect(at: c, 127.2, 26, 1.6), 0.8), .black(0.45))
        d.curved("OPEN ▸", c, c, 59.8, at: 48, Typeface(.neueBold, 2.4), .black(0.55), inward: true)
        d.curved("LINE OUT / PHONES", c, c, 59.8, at: 90, Typeface(.neueMedium, 2), .black(0.5), inward: true)
        // A round window with keys along its edge.
        let wx = x(0.28), wy = x(-0.37), ring = Form.circle(wx, wy, 24.6)
        d.art.group(blur: 1) { $0.fill(ring.moved(0.6, 1), .black(0.4)) }
        d.art.fill(ring, .slant(ring.bounds, silver.lighter(0.6), silver.darker(0.05), silver.darker(0.28)))
        d.art.stroke(ring, .slant(ring.bounds, .white(0.8), .black(0.4)), 0.3)
        let lens = Form.circle(x(0.26), x(-0.40), 19.4), lx = x(0.26), ly = x(-0.40)
        d.art.fill(lens, .slant(lens.bounds, 0x1D2126, 0x353B43))
        d.art.stroke(lens, .slant(lens.bounds, .black(0.7), .white(0.6)), 0.5)
        d.display(CGRect(lx - 14.5, ly - 9.8, 29, 19.2), pixels: (290, 192), bezel: CGRect(lx - 15.1, ly - 10.4, 30.2, 20.4), corner: 1.2, colour: 0x101214)
        d.lcdBack(0xB4C1B2)
        d.art.text("MP3-CD PLAYBACK", CGRect(at: lx, ly + 12.6, 26, 2.6), Typeface(.neueBold, 1.8), .white(0.65), .centre)
        for (index, item) in [("ESP", Device.Key.speak, "Says the song"), ("PROG", .options, "Program: choose music"), ("DISPLAY", .info, "Display"), ("MODE", .shuffle, "Mode: shuffle")].enumerated() {
            let from = -84.0 + Double(index) * 28, key = Form.arc(wx, wy, inner: 20.9, outer: 24, from: from, to: from + 25)
            d.raised(key, blue, height: 0.4, shine: 0.4)
            d.curved(item.0, wx, wy, 22.4, at: from + 12.5, Typeface(.neueBold, item.0.count > 5 ? 1.7 : 1.9), Tint(skin.controlText), spacing: 0.98)
            d.key(key, item.1, item.2, reach: 2.4)
        }
        // A round pad: Play in the middle, five keys about it.
        let px = x(-0.34), py = x(-0.43), pad = Form.circle(px, py, 15.4)
        d.art.group(blur: 1) { $0.fill(pad.moved(0.6, 1), .black(0.4)) }
        d.art.fill(.circle(px, py, 16.2), .slant(CGRect(at: px, py, 32.4, 32.4), silver.darker(0.35), silver.lighter(0.6)))
        for (from, to, key, label, sign) in [(-152.0, -92.0, Device.Key.previous, "Previous, or hold to search", 0), (-88, -28, .next, "Next, or hold to search", 1), (-24, 40, .nextList, "Album up", 2), (44, 108, .previousList, "Album down", 3), (112, 204, .stop, "Stop", 4)] {
            let form = Form.arc(px, py, inner: 9.8, outer: 15.2, from: from, to: to), mid = (from + to) / 2 * .pi / 180
            let sx = px + cos(mid) * 12.5, sy = py + sin(mid) * 12.5
            d.raised(form, blue, height: 0.5, shine: 0.4)
            let forms: [Form] = switch sign {
            case 0: Sign.previous(CGRect(at: sx, sy, 3.4, 2.6))
            case 1: Sign.next(CGRect(at: sx, sy, 3.4, 2.6))
            case 2: Sign.plus(CGRect(at: sx, sy, 3, 3), 0.75)
            case 3: Sign.minus(CGRect(at: sx, sy, 3, 3), 0.75)
            default: [.rect(CGRect(at: sx, sy, 2.6, 2.6))]
            }
            d.art.fill(forms, Tint(skin.controlText))
            d.key(form, key, label)
        }
        let play = Form.circle(px, py, 9.2)
        d.raised(play, silver.lighter(0.2), height: 0.8, shine: 0.6)
        d.art.fill(Sign.playPause(CGRect(at: px, py, 7, 3.6)), blue)
        d.key(play, .play, "Play or pause")
        let bass = Form.circle(x(-0.19), x(-0.105), 3.9)
        d.raised(bass, silver.lighter(0.2), height: 0.6, shine: 0.6)
        d.art.text("DBB", CGRect(at: x(-0.19), x(-0.105), 8, 3), Typeface(.neueBold, 2), blue, .centre)
        d.key(bass, .shuffle, "Shuffle", reach: 2)
        // Volume on the front edge.
        d.curved("VOL", c, c, 59.8, at: 130, Typeface(.neueBold, 2.4), .black(0.55), inward: true)
        for (from, to, key, label, mark) in [(134.0, 146.0, Device.Key.quieter, "Volume down", "−"), (114, 126, .louder, "Volume up", "+")] {
            let form = Form.arc(c, c, inner: 62.2, outer: 65.6, from: from, to: to)
            d.raised(form, 0x23272C, height: 0.5, shine: 0.3)
            d.curved(mark, c, c, 63.9, at: (from + to) / 2, Typeface(.neueBold, 3), .white(0.85), inward: true)
            d.key(form, key, label, reach: 5, repeats: true)
        }
        d.shine(lens, 0.2, at: 0.45)
    }

    static let jellybean = Blueprint(width: 68.2, height: 28.8, depth: 26, input: .keys, firmware: .bean) { skin, d in
        // Traced from its guide: the side with the display, a black window let into a coloured bean.
        let k = 68.2 / 1065, tint = Tint(skin.body), isDark = tint.brightness < 0.3
        func p(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: (x - 70) * k, y: (y - 60) * k) }
        let bean = Form.path([
            .move(p(70, 296)), .curve(p(72, 160), p(190, 66), p(420, 63)), .curve(p(560, 58), p(700, 60), p(830, 64)),
            .curve(p(1010, 70), p(1135, 170), p(1135, 300)), .curve(p(1135, 430), p(1040, 505), p(900, 509)),
            .curve(p(790, 510), p(720, 484), p(590, 484)), .curve(p(470, 484), p(400, 506), p(300, 506)),
            .curve(p(160, 504), p(74, 410), p(70, 296)), .close,
        ])
        // The eye for its strap, and the cap over the plug.
        d.behind.fill(.round(CGRect(-1.4, 11.4, 3, 7.6), 1.2), .across(CGRect(-1.4, 11.4, 3, 7.6), 0x8D9196, 0xE4E6E8, 0x7D8186))
        d.body(bean, tint, .gloss, roll: 3.4)
        d.art.group(clip: bean) { a in
            a.group(blur: 1.6) { $0.fill(.oval(CGRect(8, 23.4, 26, 2.4)), .white(isDark ? 0.3 : 0.6)) }
            a.group(blur: 1.2) { $0.fill(.oval(CGRect(52, 25, 9, 1.8)), .white(isDark ? 0.25 : 0.5)) }
        }
        let window = Form.path([
            .move(p(142, 232)), .curve(p(140, 120), p(200, 84), p(330, 82)), .curve(p(520, 76), p(760, 80), p(890, 92)),
            .curve(p(1010, 104), p(1094, 170), p(1090, 236)), .curve(p(1086, 306), p(1040, 372), p(960, 366)),
            .curve(p(840, 352), p(780, 340), p(700, 336)), .curve(p(540, 330), p(400, 346), p(266, 356)),
            .curve(p(190, 356), p(144, 310), p(142, 232)), .close,
        ])
        d.art.group(blur: 0.5) { $0.stroke(window, .slant(window.bounds, .black(0.6), .white(0.5)), 0.8) }
        d.art.fill(window, .down(window.bounds, 0x2B2D31, 0x0D0E10, 0x08090A))
        d.display(CGRect(6.6, 6.6, 31.4, 5.3), pixels: (118, 20), colour: 0x060708, sunk: false)
        let ink: Tint = 0xC9CDD1
        d.art.fill(.circle(33.6, 3.35, 0.45), ink)
        d.art.text("DISP/", CGRect(34.3, 2.1, 6, 2.5), Typeface(.neueMedium, 1.75), ink)
        d.art.fill(.round(CGRect(38.9, 2.85, 1.9, 0.9), 0.45), ink)
        d.art.text("MENU", CGRect(41.1, 2.1, 6, 2.5), Typeface(.neueMedium, 1.75), ink)
        d.art.text("REPEAT/SOUND", CGRect(29, 15, 13.6, 2.4), Typeface(.neueMedium, 1.5), ink, .trailing)
        // Two small keys on the window's edges, and one with a folder on it.
        for (y, key, label) in [(3.2, Device.Key.info, "Display, or hold for the menu"), (16.4, .repeats, "Repeat")] {
            let form = Form.round(CGRect(at: 47.9, y, 2.9, 2.4), 1.1)
            d.raised(form, 0x6C7076, height: 0.4, shine: 0.5)
            d.key(form, key, label, reach: 1.8)
        }
        let folder = Form.circle(42.9, 9.1, 3.1)
        d.art.stroke(.circle(42.9, 9.1, 3.5), .slant(CGRect(at: 42.9, 9.1, 7, 7), .black(), .white(0.3)), 0.4)
        d.raised(folder, 0x3B3E43, height: 0.5, shine: 0.45)
        d.art.stroke(.polygon([(41.5, 8.1), (42.5, 8.1), (42.9, 8.6), (44.3, 8.6), (44.3, 10.3), (41.5, 10.3)]), ink, 0.25)
        d.key(folder, .menu, "Folder: search, or back", reach: 0.8)
        // The jog stick: rocks four ways and presses in.
        let c = CGPoint(x: 56.4, y: 9.9)
        d.art.fill(.circle(c.x, c.y, 8.7), .slant(CGRect(at: c.x, c.y, 17.4, 17.4), 0x050506, 0x3A3D42))
        let knob = Form.circle(c.x, c.y, 8.1)
        d.raised(knob, 0x4B4F55, height: 0.8, shine: 0.5)
        d.art.fill(.circle(c.x, c.y, 7.2), .radial(Ink.stops([(0, 0x3A3D42), (0.7, 0x54585E), (1, 0x63676D)]), CGPoint(x: c.x, y: c.y + 1), 7.6))
        d.art.stroke(Form.circle(c.x, c.y, 2.5), .slant(CGRect(at: c.x, c.y, 5, 5), .black(0.6), .white(0.35)), 0.3)
        d.art.fill(Sign.play(CGRect(at: c.x - 0.8, c.y, 1.2, 1.4)), ink)
        d.art.fill(CGRect(at: c.x + 0.8, c.y, 1.1, 1.1), ink)
        d.art.fill(Sign.chevronUp(CGRect(at: c.x, c.y - 5.4, 2, 1.1), 0.35), ink)
        d.art.fill(Sign.chevronDown(CGRect(at: c.x, c.y + 5.4, 2, 1.1), 0.35), ink)
        for (side, sign) in [(-1.0, "−"), (1, "+")] {
            d.art.text("VOL", CGRect(at: c.x + side * 5.1, c.y - 0.7, 4, 2), Typeface(.neueBold, 1.35), ink, .centre)
            d.art.text(sign, CGRect(at: c.x + side * 5.1, c.y + 0.9, 3, 2.4), Typeface(.neueBold, 2), ink, .centre)
        }
        d.compass(c.x, c.y, inner: 2.6, outer: 8.4, [(.up, "Up: previous"), (.right, "Right: louder, or open"), (.down, "Down: next"), (.left, "Left: quieter, or back")], repeats: true)
        d.key(.circle(c.x, c.y, 2.6), .play, "Play or stop")
        d.shine(window, 0.16, at: 0.42)
    }

    static let yolk = Blueprint(width: 65, height: 104, depth: 62, input: .keys, firmware: .rolly, isLCD: true, hasMenus: false, shake: .shuffle) { skin, d in
        // Stood on end, as it is held: an arm, a shoulder, a wheel, its middle, and the same again.
        let w = 65.0, h = 104.0, tint = Tint(skin.body), isDark = tint.brightness < 0.4
        let egg = Form.path([
            .move(CGPoint(x: 32.5, y: 0)), .curve(CGPoint(x: 47, y: 0), CGPoint(x: 58, y: 10), CGPoint(x: 62, y: 26)), .line(CGPoint(x: w, y: 26.4)), .line(CGPoint(x: w, y: 34)),
            .curve(CGPoint(x: 63.4, y: 46), CGPoint(x: 63.4, y: 58), CGPoint(x: w, y: 70)), .line(CGPoint(x: w, y: 77.6)), .line(CGPoint(x: 62, y: 78)),
            .curve(CGPoint(x: 58, y: 94), CGPoint(x: 47, y: h), CGPoint(x: 32.5, y: h)), .curve(CGPoint(x: 18, y: h), CGPoint(x: 7, y: 94), CGPoint(x: 3, y: 78)), .line(CGPoint(x: 0, y: 77.6)), .line(CGPoint(x: 0, y: 70)),
            .curve(CGPoint(x: 1.6, y: 58), CGPoint(x: 1.6, y: 46), CGPoint(x: 0, y: 34)), .line(CGPoint(x: 0, y: 26.4)), .line(CGPoint(x: 3, y: 26)),
            .curve(CGPoint(x: 7, y: 10), CGPoint(x: 18, y: 0), CGPoint(x: 32.5, y: 0)), .close,
        ])
        d.body(egg, tint, .gloss, roll: 0.6)
        /// Light falls across it as on any barrel.
        func barrel(_ r: CGRect, _ tint: Tint) -> Ink {
            .across(r, at: [(0, tint.darker(isDark ? 0.5 : 0.42)), (0.07, tint.darker(isDark ? 0.2 : 0.2)), (0.24, tint.lighter(isDark ? 0.32 : 0.9)), (0.42, tint.lighter(isDark ? 0.1 : 0.4)), (0.7, tint.darker(0.05)), (0.92, tint.darker(0.26)), (1, tint.darker(0.45))])
        }
        d.art.fill(egg, barrel(CGRect(0, 0, w, h), tint))
        d.art.group(clip: egg) { a in
            // The ends round off, and the arms are separate from the shoulders.
            for (y, flip) in [(0.0, 1.0), (h, -1)] {
                let end = CGRect(0, flip > 0 ? 0 : h - 27, w, 27)
                a.fill(end, flip > 0 ? .down(end, at: [(0, .black(0.28)), (0.3, .black(0.02)), (1, .black(0))]) : .down(end, at: [(0, .black(0)), (0.6, .black(0.08)), (1, .black(0.45))]))
                let seam = Form.path([.move(CGPoint(x: 0, y: y + flip * 12)), .curve(CGPoint(x: 18, y: y + flip * 17.4), CGPoint(x: 47, y: y + flip * 17.4), CGPoint(x: w, y: y + flip * 12))])
                a.stroke(seam, .black(0.45), 0.45)
                a.stroke(seam.moved(0, 0.45), .white(isDark ? 0.2 : 0.8), 0.3)
            }
        }
        // Each wheel, a little wider than the rest, with a rubber edge.
        for top in [26.0, 69.6] {
            let wheel = CGRect(0, top, w, 8.4), tyre: Tint = isDark ? 0x55585D : 0xB3B6BA
            d.art.group(blur: 0.9) { $0.fill(wheel.offsetBy(dx: 0, dy: 1), .black(0.4)) }
            d.art.fill(.round(wheel, 1.2), barrel(wheel, tyre))
            d.art.fill(CGRect(0.3, top + 1.5, w - 0.6, 0.25), .black(0.35))
            d.art.fill(CGRect(0.3, top + 6.7, w - 0.6, 0.25), .black(0.35))
            d.art.stroke(.round(wheel, 1.2), .black(0.4), 0.25)
        }
        // Where its side lamps shine out, and the Play button in its own lit ring.
        for y in [34.1, 69.9] { d.art.fill(.round(CGRect(2, y - 0.5, 61, 1), 0.5), isDark ? .white(0.16) : .black(0.12)) }
        let button = CGRect(at: 32.5, 52, 14.4, 8)
        d.art.fill(.round(button.insetBy(dx: -1.2, dy: -1.2), 5.2), isDark ? 0x3A3C40 : 0xDDDFE2)
        d.raised(.round(button, 4), isDark ? tint.lighter(0.2) : 0xF4F5F6, height: 0.6, shine: 0.7)
        d.art.fill(.circle(32.5, 52, 0.9), isDark ? .white(0.4) : .black(0.18))
        d.glass = .init(frame: CGRect(0, 0, w, h), pixels: CGSize(width: 650, height: 1040))
        d.key(.round(button, 4), .play, "Play: press twice and shake to shuffle", reach: 3)
        d.parts.append(.init(form: .round(CGRect(0, 26, w, 8.4), 1.2), action: .band([.previous, .next, .previousList, .nextList]), label: "Upper wheel: turn it an eighth for another song, a quarter for another playlist", reach: 4))
        d.parts.append(.init(form: .round(CGRect(0, 69.6, w, 8.4), 1.2), action: .band([.quieter, .louder]), label: "Lower wheel: volume", reach: 4))
        d.gloss.group(blur: 1.4) { $0.fill(.round(CGRect(13, 37, 5, 30), 2.5), .white(isDark ? 0.22 : 0.75)) }
        d.gloss.group(blur: 1.6) { $0.fill(.oval(CGRect(17, 5, 11, 5)), .white(isDark ? 0.3 : 0.85)) }
    }
}

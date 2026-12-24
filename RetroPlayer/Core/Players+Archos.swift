import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

extension Blueprint {
    static let brick = Blueprint(width: 82.6, height: 115, depth: 34, input: .keys, firmware: .jukebox, isLCD: true) { skin, d in
        let w = 82.6, h = 115.0, steel = Tint(skin.body), rubber: Tint = 0x235097, panel = Tint(skin.control), print = Tint(skin.controlText)
        // An aluminium box: a tube down each side and a plate between them.
        d.body(.round(CGRect(4, 3.4, w - 8, h - 6.8), 3), steel, .metal, roll: 1)
        for (left, width) in [(4.0, 20.2), (62.8, 15.8)] {
            let tube = CGRect(left, 22, width, h - 44)
            d.art.fill(tube, .across(tube, at: [(0, 0x2E3238), (0.1, 0x8F969E), (0.3, 0xF4F6F8), (0.42, 0xDCE0E4), (0.62, 0xA4ABB3), (0.85, 0xDDE1E5), (0.95, 0x9198A0), (1, 0x33373D)]))
            d.art.stroke(.rect(tube), .black(0.5), 0.3)
        }
        let plate = Form.round(CGRect(24.2, 3.8, 38.6, h - 7.6), 0.8)
        d.art.group(blur: 0.8) { $0.stroke(plate, .black(0.55), 1) }
        d.art.fill(plate, .slant(plate.bounds, 0xF7F8F9, 0xDDE0E3, 0xB9BEC4))
        d.art.stroke(plate, .slant(plate.bounds, .white(0.9), .black(0.4)), 0.3)
        // Two small lights: red for trouble, green for power.
        for (x, tint) in [(38.0, Tint(0xB5262B)), (44.4, 0x2C9A3F)] {
            d.art.fill(.circle(x, 21.9, 1.4), 0x3A3E44)
            d.art.fill(.circle(x, 21.9, 1), .radial(Ink.even([tint.lighter(0.55), tint, tint.darker(0.4)]), CGPoint(x: x - 0.3, y: 21.6), 1.2))
        }
        // A pale see-through panel, with the window in it.
        let blue = Form.rect(CGRect(24.8, 25.6, 34.4, 63))
        d.art.fill(blue, .slant(blue.bounds, panel.lighter(0.3), panel, panel.darker(0.08)))
        d.art.stroke(blue, .slant(blue.bounds, .black(0.5), .white(0.5)), 0.3)
        d.art.text("ERROR", CGRect(at: 36, 27.9, 12, 2.4), Typeface(.neueBold, 1.7), print, .centre)
        d.art.text("POWER", CGRect(at: 47, 27.9, 12, 2.4), Typeface(.neueBold, 1.7), print, .centre)
        d.display(CGRect(26.4, 31.4, 31.2, 20.5), pixels: (70, 46), bezel: CGRect(25.3, 30.2, 33.4, 22.9), corner: 0.6, colour: 0x15211C)
        d.lcdBack(0x6FB08F)
        d.art.text("MP3 Player", CGRect(at: 42, 56.6, 30, 2.6), Typeface(.neueBold, 2.3), print, .centre)
        d.art.text("Data Storage", CGRect(at: 42, 59.8, 30, 2.6), Typeface(.neueBold, 2.3), print, .centre)
        // A round pad that rocks four ways, and two keys at its left.
        let x = 45.2, y = 75.0, pad = Form.circle(x, y, 12.6), ink: Tint = 0x565B62
        d.art.fill(.circle(x, y, 13.3), panel.darker(0.42))
        d.raised(pad, 0xD9DDE1, height: 1, shine: 0.6)
        d.art.fill(.circle(x, y, 11.6), .slant(d.at(x, y, 23.2, 23.2), 0xBDC3C9, 0xE4E7EA, 0xFBFCFC))
        d.art.fill(Sign.playPause(d.at(x, y - 8.4, 4, 1.9)), ink)
        d.art.fill(Sign.minus(d.at(x - 8.6, y, 2.8, 2.8), 0.6), ink)
        d.art.fill(Sign.plus(d.at(x + 8.6, y, 2.8, 2.8), 0.6), ink)
        d.art.stroke(.rect(d.at(x, y + 8.4, 2.4, 2.4)), ink, 0.45)
        d.compass(x, y, inner: 0, outer: 13, [(.play, "Play, or open"), (.right, "Plus: next"), (.stop, "Stop, or back"), (.left, "Minus: previous")], repeats: true)
        for (top, words, key, label) in [(68.4, "ON", Device.Key.on, "On: then plus or minus for the volume"), (81.8, "MENU", .home, "Menu")] {
            let form = Form.circle(26.9, top, 4.2)
            d.art.fill(.circle(26.9, top, 4.8), panel.darker(0.42))
            d.raised(form, 0xD9DDE1, height: 0.8, shine: 0.6)
            d.art.text(words, CGRect(at: 26.9, top, 8, 2.6), Typeface(.neueBold, 1.8), ink, .centre)
            d.key(form, key, label, reach: 2.2)
        }
        d.art.text("USB HARD DISK", CGRect(at: 43.5, 95.4, 34, 3), Typeface(.neueBold, 2), 0x8A9098, .centre)
        // Blue rubber bumpers on all four corners.
        for (left, top) in [(0.0, 0.0), (59.4, 0), (0, h - 27), (59.4, h - 27)] {
            let r = CGRect(left, top, 23.2, 27), form = Form.round(r, 5.4)
            d.art.group(blur: 1) { $0.fill(form.moved(0.5, 1), .black(0.45)) }
            d.art.fill(form, .across(r, at: [(0, rubber.darker(0.4)), (0.22, rubber.lighter(0.12)), (0.45, rubber.lighter(0.25)), (0.75, rubber), (1, rubber.darker(0.45))]))
            d.art.group(clip: form) { a in a.group(blur: 1.6) { $0.stroke(form, .slant(r, .white(0.35), .black(0.6)), 3) } }
            d.art.stroke(form, .black(0.45), 0.25)
        }
        d.shine(.rect(CGRect(25.3, 30.2, 33.4, 22.9)), 0.16, at: 0.6)
    }

    static let cinema = Blueprint(width: 122, height: 82, depth: 15, input: .touch, firmware: .archos605) { skin, d in
        let w = 122.0, h = 82.0, tint = Tint(skin.body), face = 104.6
        let form = Form.round(CGRect(0, 0, w, h), 3.2)
        d.body(form, tint, .metal, roll: 1.2)
        // The window has a bright bevel round it.
        let rim = Form.round(CGRect(3.6, 3.2, 98.8, 61.6), 1.6)
        d.art.fill(rim, .slant(rim.bounds, 0xF5F5F4, 0xDBDBDA, 0xF9F9F8))
        d.art.stroke(rim, .slant(rim.bounds, .black(0.25), .white(0.8)), 0.25)
        d.display(CGRect(5.9, 5.8, 93.6, 56.2), pixels: (800, 480), bezel: CGRect(5.1, 4.9, 95.4, 58), corner: 0.8)
        for row in 0..<3 { for slot in 0..<6 {
            let r = CGRect(83.4 + Double(slot) * 2.9 + (row == 1 ? 1.2 : 0), 73.4 + Double(row) * 1.9, 2, 0.95)
            d.art.fill(.round(r, 0.47), 0x26272A)
            d.art.stroke(.round(r.offsetBy(dx: 0.08, dy: 0.1), 0.47), .white(0.6), 0.1)
        } }
        // One tall strip of keys down the right side.
        let strip = Form.round(CGRect(face, 0, w - face, h), 2.6), box = strip.bounds
        d.art.group(blur: 0.8) { $0.fill(CGRect(face - 1, 1, 1.4, h - 2), .black(0.6)) }
        d.art.fill(strip, .slant(box, 0xFAFAF9, 0xE9E9E8, 0xCFCFCE))
        d.art.stroke(strip, .slant(box, .white(), .black(0.35)), 0.3)
        d.art.fill(CGRect(face, 1.6, 0.4, h - 3.2), 0x3D3F42)
        let grey: Tint = 0x6C6F73, rows = [0.0, 13, 23.8, 33, 42.8, 52.7, 62.4], left = 109.2, right = 117.2
        for y in rows.dropFirst() {
            d.art.fill(CGRect(face + 0.4, y, w - face - 0.4, 0.22), .black(0.4))
            d.art.fill(CGRect(face + 0.4, y + 0.22, w - face - 0.4, 0.22), .white(0.9))
        }
        func middle(_ row: Int) -> Double { (rows[row] + rows[row + 1]) / 2 }
        let cross = d.at(left, 7.4, 2.8, 2.8)
        d.art.stroke(.rect(cross), grey, 0.3)
        d.art.stroke(.path([.move(CGPoint(x: cross.minX + 0.6, y: cross.minY + 0.6)), .line(CGPoint(x: cross.maxX - 0.6, y: cross.maxY - 0.6)), .move(CGPoint(x: cross.maxX - 0.6, y: cross.minY + 0.6)), .line(CGPoint(x: cross.minX + 0.6, y: cross.maxY - 0.6))]), grey, 0.35)
        d.art.text("OK", CGRect(at: right, 7.4, 8, 4), Typeface(.neueBold, 3.3), 0x8CC22A, .centre)
        for (at, flip) in [(CGPoint(x: left, y: middle(1)), 1.0), (CGPoint(x: left, y: middle(3)), -1)] {
            for shift in [0.0, 0.9] {
                let s = shift * flip
                d.art.stroke(.path([.move(CGPoint(x: at.x - 1.2 * flip + s, y: at.y - 0.6 * flip - s)), .line(CGPoint(x: at.x + 0.7 * flip + s, y: at.y - 0.6 * flip - s)), .line(CGPoint(x: at.x + 0.7 * flip + s, y: at.y + 1.2 * flip - s))]), grey, 0.35)
            }
        }
        d.art.fill(Sign.up(d.at(right, middle(1) + 1.6, 1.9, 1.4)), grey)
        d.art.fill(Sign.back(d.at(left + 0.6, middle(2), 1.4, 1.9)), grey)
        d.art.fill(Sign.play(d.at(right, middle(2), 1.4, 1.9)), grey)
        d.art.fill(Sign.down(d.at(right, middle(3) - 1.2, 1.9, 1.4)), grey)
        d.art.stroke(.round(d.at(left + 0.4, middle(4) - 0.4, 2.2, 1.7), 0.3), grey, 0.35)
        d.art.fill(.round(d.at(left - 0.5, middle(4) + 0.5, 2.2, 1.7), 0.3), grey)
        d.art.text("menu", CGRect(at: right - 0.4, middle(4), 9, 3.4), Typeface(.neue, 2.7), grey, .centre)
        for step in 0..<5 { let tall = 0.7 + Double(step) * 0.38; d.art.stroke(.round(CGRect(face + 4.6 + Double(step) * 1.9, middle(5) + 1 - tall, 1.4, tall), 0.25), grey, 0.22) }
        func key(_ row: Int, _ x: Double, _ width: Double, _ key: Device.Key, _ label: String, repeats: Bool = false) {
            d.key(.rect(CGRect(x, rows[row] + 0.3, width, rows[row + 1] - rows[row] - 0.6)), key, label, repeats: repeats)
        }
        let half = (w - face) / 2
        key(0, face + 0.5, half - 0.5, .menu, "Exit")
        key(0, face + half, half, .select, "OK: open, play or pause")
        key(1, face + 0.5, half - 0.5, .next, "Up fast, or next")
        key(1, face + half, half, .up, "Up", repeats: true)
        key(2, face + 0.5, half - 0.5, .left, "Left")
        key(2, face + half, half, .right, "Right")
        key(3, face + 0.5, half - 0.5, .previous, "Down fast, or previous")
        key(3, face + half, half, .down, "Down", repeats: true)
        key(4, face + 0.5, half - 0.5, .playing, "Tab: library or playing screen")
        key(4, face + half, half, .options, "Menu")
        key(5, face + 0.5, half - 0.5, .quieter, "Volume down", repeats: true)
        key(5, face + half, half, .louder, "Volume up", repeats: true)
        d.shine(.round(CGRect(5.1, 4.9, 95.4, 58), 0.8), 0.07, at: 0.55)
    }
}

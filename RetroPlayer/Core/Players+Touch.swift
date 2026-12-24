import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

/// Touchscreens that weren't Apple's.
extension Blueprint {
    static let plectrum = Blueprint(width: 78, height: 55.4, depth: 16.6, input: .touch, firmware: .cowon) { skin, d in
        let w = 78.0, h = 55.4, tint = Tint(skin.body), silver: Tint = 0xBFC2C5, isDark = tint.brightness < 0.5
        // Power and hold slide, then minus, M and plus, on the top edge.
        d.holdSwitch(CGRect(12.6, -1, 13.6, 1.8), 0xA5A8AC, dx: 1.8, tap: .power)
        for (left, width) in [(52.0, 5.6), (58.6, 5.6), (65.2, 5.6)] { d.edgeKey(CGRect(left, -1, width, 1.6), 0xA5A8AC) }
        d.body(.round(CGRect(0, 0, w, h), 3.2), silver, .metal, roll: 1.4)
        // The front is one pane, wrapped over at the left; a metal strip closes it at the right.
        let pane = Form.box(CGRect(0.9, 0.5, 70.8, h - 1), 2.7, 0.6, 0.6, 2.7), box = pane.bounds
        d.art.fill(pane, .slant(box, tint.lighter(isDark ? 0.14 : 0), tint, tint.darker(isDark ? 0.3 : 0.05)))
        d.art.group(clip: pane) { a in a.group(blur: 0.9) { $0.stroke(pane, .slant(box, .white(isDark ? 0.35 : 0.9), .black(0.4)), 1.2) } }
        d.art.stroke(pane, .black(0.5), 0.25)
        d.display(CGRect(11.2, 6.4, 51, 38.2), pixels: (320, 240), bezel: CGRect(9.9, 5.1, 53.6, 40.8), corner: 0.9, colour: isDark ? 0x050506 : 0x1A1B1D)
        let strip = CGRect(71.9, 1.2, 5.2, h - 2.4)
        d.art.fill(strip, .across(strip, at: [(0, 0x85898D), (0.18, 0xE9EBED), (0.5, 0xCFD2D5), (0.85, 0xA0A4A8), (1, 0x797D81)]))
        d.art.fill(CGRect(71.7, 0.6, 0.35, h - 1.2), .black(0.7))
        // Where the plectrum that is its stylus and stand hooks on.
        let slot = Form.round(CGRect(73.1, 38, 2.6, 14.4), 1.2)
        d.art.fill(slot, 0x121315)
        d.art.stroke(slot.moved(0.1, 0.15), .white(0.7), 0.2)
        d.art.fill(.circle(74.4, 8, 0.7), 0x2A2C2F)
        for (left, width, key, label) in [(50.4, 7.4, Device.Key.quieter, "Volume down"), (57.8, 7.2, .home, "Menu"), (65, 7.4, .louder, "Volume up")] {
            d.key(.rect(CGRect(left, -1, width, 3.6)), key, label, reach: 3, repeats: key == .quieter || key == .louder)
        }
        for (x, sign) in [(54.8, Sign.minus(CGRect(at: 54.8, 2.7, 1.6, 1.6), 0.35)), (68, Sign.plus(CGRect(at: 68, 2.7, 1.6, 1.6), 0.35))] where x > 0 { d.art.fill(sign, isDark ? .white(0.45) : .black(0.4)) }
        d.art.text("M", CGRect(at: 61.4, 2.7, 4, 2.4), Typeface(.neueBold, 1.8), isDark ? .white(0.45) : .black(0.4), .centre)
        d.shine(pane, isDark ? 0.09 : 0.05, at: 0.5)
    }

    static let memo = Blueprint(width: 73.7, height: 114.3, depth: 17, input: .touch, firmware: .palmOS, tray: .init(rise: 17) { skin, d in
        // The back half, in silver, with the shutter button at its foot.
        let w = 73.7, silver: Tint = 0xB9BDC3, x = 36.85, y = 104.4
        let form = Form.path([
            .move(CGPoint(x: 5, y: 6)), .line(CGPoint(x: 68.7, y: 6)), .curve(CGPoint(x: 72, y: 34), CGPoint(x: 72, y: 74), CGPoint(x: w - 0.5, y: 101)),
            .curve(CGPoint(x: 73.4, y: 106.4), CGPoint(x: 72, y: 108.4), CGPoint(x: 67.6, y: 109.8)), .curve(CGPoint(x: 50, y: 115.6), CGPoint(x: 23.7, y: 115.6), CGPoint(x: 6.1, y: 109.8)),
            .curve(CGPoint(x: 1.7, y: 108.4), CGPoint(x: 0.3, y: 106.4), CGPoint(x: 0.5, y: 101)), .curve(CGPoint(x: 1.7, y: 74), CGPoint(x: 1.7, y: 34), CGPoint(x: 5, y: 6)), .close,
        ])
        d.body(form, silver, .metal, roll: 2)
        let dip = Form.path([.move(CGPoint(x: x - 15, y: 92)), .line(CGPoint(x: x + 15, y: 92)), .curve(CGPoint(x: x + 14, y: 105), CGPoint(x: x + 13, y: 109.4), CGPoint(x: x + 8, y: 109.4)), .line(CGPoint(x: x - 8, y: 109.4)),
                             .curve(CGPoint(x: x - 13, y: 109.4), CGPoint(x: x - 14, y: 105), CGPoint(x: x - 15, y: 92)), .close])
        d.art.fill(dip, .down(dip.bounds, silver.darker(0.34), silver.darker(0.1)))
        d.art.stroke(dip, .slant(dip.bounds, .black(0.35), .white(0.6)), 0.3)
        let button = Form.round(CGRect(at: x, y, 12.4, 6), 2.6), ink: Tint = 0x3A3D42
        d.raised(button, 0xD5D8DC, height: 0.8, shine: 0.7)
        d.art.fill(.joined(.round(CGRect(at: x, y + 0.2, 4.4, 2.9), 0.5), .circle(x, y + 0.3, 0.95)), ink)
        d.art.fill([.circle(x, y + 0.3, 0.55), .rect(CGRect(at: x, y - 1.5, 1.5, 0.6))], ink)
        d.key(button, .shutter, "Shutter", reach: 3)
        d.key(.rect(CGRect(4, 97, 14, 14)), .camera, "Slide the front down to close the camera", reach: 1, sinks: false)
        d.key(.rect(CGRect(w - 18, 97, 14, 14)), .camera, "Slide the front down to close the camera", reach: 1, sinks: false)
    }) { skin, d in
        let w = 73.7, h = 114.3, tint = Tint(skin.body), silver: Tint = 0xC6C9CC
        // Straight at the top, round at the bottom like a smile.
        let form = Form.path([
            .move(CGPoint(x: 5, y: 1.4)), .curve(CGPoint(x: 24, y: -0.4), CGPoint(x: 49.7, y: -0.4), CGPoint(x: 68.7, y: 1.4)),
            .curve(CGPoint(x: 72, y: 1.8), CGPoint(x: 73.2, y: 3.4), CGPoint(x: 73.4, y: 7)), .curve(CGPoint(x: 72.4, y: 34), CGPoint(x: 72.4, y: 74), CGPoint(x: w, y: 101)),
            .curve(CGPoint(x: 73.8, y: 106.4), CGPoint(x: 72.4, y: 108.4), CGPoint(x: 68, y: 109.8)), .curve(CGPoint(x: 50, y: 115.6), CGPoint(x: 23.7, y: 115.6), CGPoint(x: 5.7, y: 109.8)),
            .curve(CGPoint(x: 1.3, y: 108.4), CGPoint(x: -0.1, y: 106.4), CGPoint(x: 0, y: 101)), .curve(CGPoint(x: 1.3, y: 74), CGPoint(x: 1.3, y: 34), CGPoint(x: 0.3, y: 7)),
            .curve(CGPoint(x: 0.5, y: 3.4), CGPoint(x: 1.7, y: 1.8), CGPoint(x: 5, y: 1.4)), .close,
        ])
        d.body(form, tint, .metal, roll: 2.2)
        // A plain silver disc where the maker's name was.
        d.art.fill(.circle(35.8, 7.4, 3.4), .slant(CGRect(at: 35.8, 7.4, 6.8, 6.8), 0xF4F5F6, 0xC2C6CA, 0x8E9398))
        d.art.stroke(.circle(35.8, 7.4, 3.4), .slant(CGRect(at: 35.8, 7.4, 6.8, 6.8), .black(0.4), .white(0.7)), 0.25)
        d.art.fill(CGRect(48.5, 0.7, 12, 0.7), .black(0.35))
        // The touchscreen goes on below the display, where letters were written.
        let well = CGRect(8.8, 13, 57.2, 80.4)
        d.art.group(blur: 0.8) { $0.stroke(.round(well.insetBy(dx: -0.6, dy: -0.6), 1.4), .slant(well, .black(0.55), .white(0.5)), 1) }
        d.display(CGRect(9.7, 13.9, 56, 56.5), pixels: (320, 320), bezel: well, corner: 1, colour: 0x6B717B)
        let pad = CGRect(9.7, 70.9, 56, 21.8), grey: Tint = 0x6B717B
        d.art.fill(pad, .down(pad, grey.lighter(0.08), grey.darker(0.12)))
        for (x, y, tall) in [(18.4, 71.6, 20.4), (57, 71.6, 20.4)] { d.art.fill(CGRect(x, y, 0.16, tall), .white(0.28)) }
        for (x, y) in [(40.3, 71.6), (40.3, 90.4)] { d.art.fill(CGRect(x, y, 0.16, 1.6), .white(0.45)) }
        d.art.text("ABC", CGRect(19.4, 89.8, 8, 2.4), Typeface(.neue, 1.7), .white(0.6))
        d.art.text("123", CGRect(48.2, 89.8, 8, 2.4), Typeface(.neue, 1.7), .white(0.6), .trailing)
        for (x, y, key, label) in [(13.6, 76.4, Device.Key.home, "Home"), (13.6, 86.6, .options, "Menu"), (61.6, 76.4, .playing, "Star: now playing"), (61.6, 86.6, .fourth, "Find: all songs")] {
            let circle = Form.circle(x, y, 3.75)
            d.art.fill(circle, 0xE3E5E8)
            let ink = grey.darker(0.2)
            switch key {
            case .home: d.art.fill(Sign.house(CGRect(at: x, y - 0.1, 4.6, 4.3)), ink)
            case .options:
                d.art.fill(CGRect(at: x, y - 1.5, 4.4, 1.2), ink)
                d.art.fill(CGRect(at: x + 0.5, y + 0.8, 3, 3), ink)
                for line in 0..<3 { d.art.fill(CGRect(at: x + 0.5, y + Double(line) * 0.85, 2.2, 0.3), 0xE3E5E8) }
            case .playing: d.art.fill(Sign.star(CGRect(at: x, y, 5, 5)), ink)
            default:
                d.art.stroke(.circle(x + 0.6, y - 0.7, 1.4), ink, 0.55)
                d.art.stroke(.path([.move(CGPoint(x: x - 0.5, y: y + 0.4)), .line(CGPoint(x: x - 2.2, y: y + 2.1))]), ink, 0.8)
            }
            d.key(circle, key, label, reach: 1.6)
        }
        // Four keys, and a stick that rocks four ways and presses in.
        for (x, key, label) in [(12.9, Device.Key.first, "Date book: playlists"), (22.7, .second, "Address book: artists"), (51.1, .third, "Photos: albums"), (60.9, .fourth, "Notes: songs")] {
            let r = CGRect(at: x, 104.6, 8.6, 6.8), form = Form.round(r, 1.7), ink = tint.darker(0.35)
            d.art.fill(.round(r.insetBy(dx: -0.35, dy: -0.35), 2), tint.darker(0.5))
            d.raised(form, silver.lighter(0.25), height: 0.5, shine: 0.6)
            switch key {
            case .first:
                d.art.stroke(.circle(x - 1.8, 104.9, 1.3), ink, 0.35)
                for column in 0..<3 { for row in 0..<2 { d.art.fill(CGRect(at: x + 0.4 + Double(column) * 1.1, 104 + Double(row) * 1.1, 0.7, 0.7), ink) } }
            case .second:
                d.art.stroke(.round(CGRect(at: x, 104.7, 5, 3.8), 0.3), ink, 0.35)
                d.art.fill(.circle(x - 1.1, 104.1, 0.6), ink)
                d.art.fill(CGRect(at: x - 1.1, 105.5, 1.7, 0.9), ink)
                for line in 0..<3 { d.art.fill(CGRect(at: x + 1.2, 103.9 + Double(line) * 0.8, 1.6, 0.25), ink) }
            case .third:
                d.art.stroke(.round(CGRect(at: x, 104.7, 5, 3.8), 0.3), ink, 0.35)
                d.art.fill(.polygon([(x - 2, 106.2), (x - 0.6, 104.2), (x + 0.3, 105.4), (x + 1, 104.6), (x + 2.1, 106.2)]), ink)
            default:
                d.art.stroke(.path([.move(CGPoint(x: x - 2.4, y: 105.4)), .curve(CGPoint(x: x - 2, y: 102.4), CGPoint(x: x + 0.6, y: 102.8), CGPoint(x: x - 0.6, y: 105)), .curve(CGPoint(x: x - 1, y: 106.4), CGPoint(x: x + 0.4, y: 106.4), CGPoint(x: x + 2.4, y: 103))]), ink, 0.45)
            }
            d.key(form, key, label, reach: 1.4)
        }
        let c = CGPoint(x: 37, y: 104.6)
        d.art.fill(.circle(c.x, c.y, 6.6), .radial(Ink.stops([(0, tint.darker(0.62)), (0.6, tint.darker(0.45)), (0.9, tint.darker(0.12)), (1, tint.lighter(0.12))]), CGPoint(x: c.x, y: c.y - 0.6), 6.6))
        d.art.stroke(.circle(c.x, c.y, 6.6), .slant(CGRect(at: c.x, c.y, 13, 13), .black(0.4), .white(0.5)), 0.25)
        let stick = Form.circle(c.x, c.y, 2.9)
        d.raised(stick, silver, height: 1.1, shine: 0.7)
        d.art.fill(.circle(c.x, c.y, 2.1), .radial(Ink.stops([(0, 0xFFFFFF), (0.5, 0xD6D9DC), (1, 0x969BA0)]), CGPoint(x: c.x - 0.7, y: c.y - 0.8), 2.6))
        d.compass(c.x, c.y, inner: 2.9, outer: 7.2, [(.up, "Up"), (.right, "Right"), (.down, "Down"), (.left, "Left")], repeats: true)
        d.key(stick, .select, "Select")
        // Pushing up here opens the camera.
        let lip = CGRect(at: c.x, 111.9, 15, 1.1)
        for row in [-0.9, 0, 0.9] { d.art.fill(.round(CGRect(at: c.x, 111.6 + row, 13 - abs(row) * 2, 0.4), 0.2), .down(lip, .black(0.35), .white(0.25))) }
        d.key(.round(CGRect(at: c.x, 111.8, 26, 4.4), 2), .camera, "Slide up to open the camera, or down to close it", reach: 1.4)
        d.shine(.rect(CGRect(9.7, 13.9, 56, 56.5)), 0.05, at: 0.5)
    }
}

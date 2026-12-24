import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

/// The pictures of SanDisk's main menus, drawn for this app in the same spirit: brushed steel, orange leather and glass.
extension Drawing {
    mutating func sansa(_ icon: Icon, _ r: CGRect) {
        let k = r.width / 100, x = r.minX, y = r.minY
        func b(_ left: Double, _ top: Double, _ w: Double, _ h: Double) -> CGRect { CGRect(x + left * k, y + top * k, w * k, h * k) }
        func p(_ points: [(Double, Double)]) -> Form { .polygon(points.map { (x + $0.0 * k, y + $0.1 * k) }) }
        func c(_ cx: Double, _ cy: Double, _ radius: Double) -> Form { .circle(x + cx * k, y + cy * k, radius * k) }
        let steel: [Tint] = [0xF2F7F7, 0xB9C9C9, 0x7F9696], leather: (Tint, Tint) = (0xD06A32, 0x8A3312)
        func metal(_ rect: CGRect) -> Ink { .slant(rect, steel[0], steel[1], steel[2]) }
        // What it stands on shines a little.
        group(alpha: 0.35, blur: 3 * k) { $0.fill(.oval(b(16, 88, 68, 14)), 0x0B5E8C) }
        switch icon {
        case .music, .songs:
            let disc = b(38, 2, 62, 62)
            turned(-24, about: disc.centre, scale: (1, 0.72)) { d in
                d.fill(.oval(disc), .slant(disc, at: [(0, 0xF4FAFA), (0.35, 0xC4D8D8), (0.5, 0xF2FAF4), (0.62, 0xA9C4C0), (1, 0xDCEBEA)]))
                d.fill(.arc(disc.midX, disc.midY, inner: 12 * k, outer: 30 * k, from: -52, to: -18), Tint(0xC9E65A, 0.75))
                d.fill(.arc(disc.midX, disc.midY, inner: 12 * k, outer: 30 * k, from: 118, to: 150), Tint(0x7FE0A0, 0.6))
                d.stroke(.oval(disc.insetBy(dx: 0.8 * k, dy: 0.8 * k)), .white(0.8), 1.2 * k)
                d.fill(.circle(disc.midX, disc.midY, 11 * k), 0xE6F1F1)
                d.fill(.circle(disc.midX, disc.midY, 5 * k), 0x6FBFE4)
            }
            // Headphones, seen from the side.
            let band = Form.arc(x + 36 * k, y + 46 * k, inner: 25 * k, outer: 33 * k, from: 168, to: 376)
            fill(band, .across(band.bounds, 0xE9F0F0, 0x8FA2A4, 0x5E7074))
            stroke(band, .white(0.5), 0.8 * k)
            fill(.oval(b(42, 48, 28, 44)), .slant(b(42, 48, 28, 44), 0x4C5A5E, 0x1C2224))
            fill(.oval(b(3, 48, 36, 48)), .slant(b(3, 48, 36, 48), 0x5B696C, 0x181D1F))
            fill(.oval(b(2, 56, 26, 32)), metal(b(2, 56, 26, 32)))
            fill(.oval(b(7, 62, 16, 20)), .slant(b(7, 62, 16, 20), leather.0, leather.1))
        case .videos:
            let film = b(54, 58, 34, 42)
            fill(.path([.move(CGPoint(x: x + 56 * k, y: y + 60 * k)), .curve(CGPoint(x: x + 74 * k, y: y + 66 * k), CGPoint(x: x + 98 * k, y: y + 58 * k), CGPoint(x: x + 94 * k, y: y + 72 * k)),
                        .curve(CGPoint(x: x + 90 * k, y: y + 82 * k), CGPoint(x: x + 76 * k, y: y + 82 * k), CGPoint(x: x + 90 * k, y: y + 96 * k)),
                        .line(CGPoint(x: x + 66 * k, y: y + 98 * k)), .curve(CGPoint(x: x + 52 * k, y: y + 84 * k), CGPoint(x: x + 66 * k, y: y + 78 * k), CGPoint(x: x + 62 * k, y: y + 72 * k)), .close]),
                 .slant(film, 0xE08A54, 0xA84A1C, 0xD87C48))
            let reel = b(4, 4, 80, 80)
            turned(-14, about: reel.centre, scale: (1, 0.86)) { d in
                d.fill(.oval(reel.offsetBy(dx: 1 * k, dy: 7 * k)), .slant(reel, 0xA7B8B8, 0x5F7676))
                d.fill(.oval(reel), .slant(reel, 0xF6FAFA, 0xBECCCC, 0xE4ECEC))
                d.stroke(.oval(reel.insetBy(dx: k, dy: k)), .white(0.8), 1.2 * k)
                for i in 0..<6 {
                    let a = Double(i) * .pi / 3 + 0.3, hole = Form.circle(reel.midX + cos(a) * 25 * k, reel.midY + sin(a) * 25 * k, 8.6 * k)
                    d.fill(hole, .slant(hole.bounds, leather.1, leather.0))
                    d.stroke(hole, 0x7F9494, 0.9 * k)
                }
                d.fill(.circle(reel.midX, reel.midY, 5 * k), 0x6E8484)
            }
        case .photos:
            let print = p([(12, 62), (62, 52), (100, 82), (46, 99)])
            fill(print, .white())
            fill(p([(20, 64), (61, 56), (90, 80), (47, 93)]), .slant(b(20, 56, 70, 40), 0xE39A62, 0x7A2C10))
            fill(p([(47, 93), (90, 80), (74, 67), (60, 76), (50, 70), (36, 80)]), Tint(0x4A1808, 0.6))
            fill(.round(b(48, 3, 26, 14), 3 * k), metal(b(48, 3, 26, 14)))
            fill(.round(b(6, 12, 84, 56), 7 * k), .slant(b(6, 12, 84, 56), 0xF4F8F8, 0xB4C6C6, 0x8BA2A2))
            stroke(.round(b(6, 12, 84, 56), 7 * k), .white(0.6), 1.2 * k)
            fill(.round(b(12, 18, 15, 9), 2 * k), 0xE8F6F8)
            fill(c(48, 42, 23), .slant(b(25, 19, 46, 46), 0xE9F0F0, 0x71888A))
            fill(c(48, 42, 16.5), .radial(Ink.even([0x7FC4D8, 0x1C4A5C, 0x0B1C24]), CGPoint(x: x + 43 * k, y: y + 36 * k), 20 * k))
            fill(c(43, 36, 4), .white(0.75))
            fill(c(78, 24, 4), 0x5C7476)
        case .radio, .podcasts:
            fill(.joined(.round(b(8, 4, 84, 30), 5 * k), .round(b(14, 11, 72, 30), 3 * k)), .down(b(8, 4, 84, 30), leather.0, leather.1))
            let box = b(2, 20, 96, 72)
            fill(.round(box, 8 * k), .slant(box, 0xEAF2F2, 0xAFC2C2, 0x84A0A0))
            stroke(.round(box, 8 * k), .white(0.6), 1.2 * k)
            fill(.round(b(16, 27, 62, 12), 2 * k), .down(b(16, 27, 62, 12), 0x3F5A3A, 0x8FA64A))
            fill(b(52, 28, 1.6, 10), 0xE8672A)
            fill(c(35, 66, 21), .slant(b(14, 45, 42, 42), 0x4C6464, 0x93AAAA))
            for ring in [17.0, 13, 9, 5] { stroke(c(35, 66, ring), Tint(0xDCE8E8, 0.55), 1.3 * k) }
            for spot in [(77.0, 55.0, 11.0), (77, 78, 8)] { fill(c(spot.0, spot.1, spot.2), metal(b(spot.0 - spot.2, spot.1 - spot.2, spot.2 * 2, spot.2 * 2))) }
        case .voice:
            fill(.oval(b(22, 78, 60, 18)), .down(b(22, 78, 60, 18), 0xF2F8F8, 0x7E9A9A))
            fill(b(50, 52, 5, 34), .across(b(50, 52, 5, 34), 0xE6EFEF, 0x6F8888))
            turned(38, about: CGPoint(x: x + 50 * k, y: y + 40 * k)) { d in
                d.fill(.box(b(40, 28, 20, 46), 2 * k, 2 * k, 6 * k, 6 * k), .across(b(40, 28, 20, 46), leather.0, 0xE58A4E, leather.1))
                d.fill(b(38, 24, 24, 7), metal(b(38, 24, 24, 7)))
                d.fill(c(50, 14, 14), .radial(Ink.even([0xD6E2E2, 0x6D8080, 0x2E3A3C]), CGPoint(x: x + 45 * k, y: y + 8 * k), 20 * k))
                for line in -2...2 { d.fill(b(38, 13 + Double(line) * 4.6, 24, 0.9), .black(0.25)) }
            }
            stroke(.arc(x + 52.5 * k, y + 48 * k, inner: 12 * k, outer: 14 * k, from: 20, to: 170), 0x8FA6A6, 2 * k)
        case .settings:
            let plate = b(5, 5, 90, 88)
            fill(.round(plate, 6 * k), .slant(plate, 0xE4EEEE, 0x9DB4B4, 0x7C9696))
            stroke(.round(plate, 6 * k), .white(0.65), 1.4 * k)
            for (i, at) in [52.0, 28, 44, 16].enumerated() {
                let cx = 19 + Double(i) * 20.5
                fill(b(cx - 1.8, 12, 3.6, 56), .across(b(cx - 1.8, 12, 3.6, 56), 0x4C6464, 0xA9BEBE))
                fill(.round(b(cx - 8, at, 16, 9), 1.4 * k), .down(b(cx - 8, at, 16, 9), 0xFFFFFF, 0x8CA2A2))
                fill(b(cx - 8, at + 4, 16, 1), .black(0.35))
            }
            fill(.round(b(12, 76, 76, 9), 4 * k), .down(b(12, 76, 76, 9), leather.0, 0x9A4018))
            for i in 0..<4 { fill(c(19 + Double(i) * 20.5, 80.5, 2), 0x4A1C08) }
        default:
            // A small player with a green arrow.
            let body = b(18, 14, 46, 82)
            fill(.round(body, 7 * k), .slant(body, 0x6E9EA0, 0x1E4448))
            stroke(.round(body, 7 * k), .white(0.5), 1.2 * k)
            fill(b(24, 21, 34, 34), .slant(b(24, 21, 34, 34), 0xD6F2F2, 0x7CB8BC))
            stroke(c(41, 75, 11), 0x5FD0F0, 2.4 * k)
            let arrow = p([(48, 4), (96, 30), (48, 56)])
            fill(arrow, .down(b(48, 4, 48, 52), 0xA8F07A, 0x2E9A1E))
            stroke(arrow, 0x1C6A12, 1.6 * k)
        }
    }

    /// Half green, half white, as SanDisk's colour players had it.
    fileprivate mutating func sansaBattery(_ r: CGRect, _ now: Showing) {
        let shell = CGRect(r.minX + r.width * 0.06, r.minY, r.width * 0.94, r.height)
        fill(.round(CGRect(r.minX, r.minY + r.height * 0.25, r.width * 0.12, r.height * 0.5), r.height * 0.1), 0xEAF0F2)
        fill(.round(shell, r.height * 0.2), 0x16242C)
        let inner = shell.insetBy(dx: r.height * 0.12, dy: r.height * 0.12)
        fill(inner, .down(inner, 0xFFFFFF, 0xC2CBCF))
        let level = inner.width * max(now.battery, 0.08), charge = CGRect(inner.maxX - level, inner.minY, level, inner.height)
        fill(charge, now.battery < 0.15 ? .down(charge, 0xF6A08C, 0xC22A14) : .down(charge, 0x9BE84E, 0x3FA41A))
    }

    /// ">❙❙" the way SanDisk printed it: thin lines and no filling.
    mutating func sansaPlay(_ r: CGRect, _ tint: Tint) {
        let t = r.height * 0.17
        fill(Sign.chevron(CGRect(r.minX, r.minY, r.width * 0.46, r.height), t * 1.5), tint)
        fill(CGRect(r.minX + r.width * 0.64, r.minY, t, r.height), tint)
        fill(CGRect(r.minX + r.width * 0.86, r.minY, t, r.height), tint)
    }
    mutating func sansaSkip(_ r: CGRect, _ tint: Tint, back: Bool) {
        let t = r.height * 0.17
        let draw: (inout Drawing) -> Void = { d in
            for i in 0..<2 { d.fill(Sign.chevron(CGRect(r.minX + Double(i) * r.width * 0.42, r.minY, r.width * 0.42, r.height), t * 1.5), tint) }
            d.fill(CGRect(r.maxX - t, r.minY, t, r.height), tint)
        }
        if back { turned(180, about: r.centre, draw) } else { draw(&self) }
    }
    /// Lines that get shorter: the menu of things to do.
    mutating func sansaLines(_ r: CGRect, _ tint: Tint) {
        for line in 0..<4 {
            let inset = [0, 0.18, 0.36, 0.36][line] * r.width
            fill(CGRect(r.minX + inset, r.minY + Double(line) * r.height * 0.28, r.width - inset, r.height * 0.14), tint)
        }
    }
}

/// The software of SanDisk's players.
extension Firmware {
    private static func settings(_ title: String = "Settings", _ icon: Icon = .settings) -> Entry {
        Entry(title, .menu([Entry("Shuffle", .shuffle), Entry("Repeat", .repeats), Entry("Backlight", .backlight), Entry("Key Beep", .clicker), Entry("Clickabilly", .app)]), icon)
    }
    private static func music(_ title: String = "Music", artist: String = "Artists", genre: String? = "Genres") -> Entry {
        Entry(title, .menu([Entry("Now Playing", .nowPlaying), Entry("Shuffle All", .shuffleSongs), Entry(artist, .artists), Entry("Albums", .albums), Entry("Songs", .songs)]
            + (genre.map { [Entry($0, .empty("No genres"))] } ?? []) + [Entry("Playlists", .playlists)]), .music)
    }

    // MARK: Blue, 2005 to 2008

    private struct Blue {
        var width, height: Double
        /// Heights of the title and of the clock below.
        var bar, foot: Double
        var row: Double
        var type: Double
        /// The picture that is chosen, and its neighbours before and after.
        var main: CGRect
        var around: [(Int, CGRect)]
        var name: CGRect
        var body: CGRect { CGRect(0, bar, width, height - bar - foot) }
    }

    private static func water(_ d: inout Drawing, _ r: CGRect, _ light: Bool = false) {
        d.fill(r, .slant(r, at: [(0, light ? 0x7CCDF2 : 0x2FA6DE), (0.4, light ? 0xA9DFF7 : 0x6FC9F0), (0.75, light ? 0x7ED0F4 : 0xA2DDF6), (1, 0x4FBCEC)]))
        // A wave of deeper blue rises to the right.
        let wave = Form.path([.move(CGPoint(x: r.minX, y: r.minY + r.height * 0.86)),
                              .curve(CGPoint(x: r.minX + r.width * 0.45, y: r.minY + r.height * 0.76), CGPoint(x: r.minX + r.width * 0.8, y: r.minY + r.height * 0.62), CGPoint(x: r.maxX, y: r.minY + r.height * 0.4)),
                              .line(CGPoint(x: r.maxX, y: r.maxY)), .line(CGPoint(x: r.minX, y: r.maxY)), .close])
        d.fill(wave, .down(CGRect(r.minX, r.minY + r.height * 0.4, r.width, r.height * 0.6), Tint(0x35B4EC, 0.55), Tint(0x1CA8E8, 0.95)))
    }

    /// The title above, and the clock below, or the battery above where there is no room for that.
    private static func head(_ d: inout Drawing, _ s: Blue, _ now: Showing, _ title: String, _ dark: Bool = false) {
        let r = CGRect(0, 0, s.width, s.bar)
        d.fill(r, dark ? .down(r, at: [(0, 0x4A4A4A), (0.12, 0x2B2B2B), (0.5, 0x141414), (1, 0x050505)]) : .down(r, at: [(0, 0x0E77B8), (0.45, 0x0B8BD0), (1, 0x0C9ADF)]))
        if !dark { d.fill(CGRect(0, s.bar * 0.14, s.width, s.bar * 0.2), .white(0.12)) }
        d.text(title, CGRect(s.type * 0.9, 0, s.width - s.type * 4, s.bar), Typeface(.helveticaBold, s.type), .white(), .leading)
        guard now.page == .playing else { return }
        d.modes(now, CGRect(s.width - s.type * (s.foot > 0 ? 2.1 : 3.7), s.bar * 0.28, s.type * 1.2, s.bar * 0.42), .white(0.9))
    }

    private static func foot(_ d: inout Drawing, _ s: Blue, _ now: Showing) {
        guard s.foot > 0 else { return s.bar > 0 ? d.sansaBattery(CGRect(s.width - s.type * 1.9, s.bar * 0.24, s.type * 1.5, s.bar * 0.5), now) : () }
        let r = CGRect(0, s.height - s.foot, s.width, s.foot)
        d.fill(r, .down(r, at: [(0, 0x9DB8C4), (0.1, 0x7C9CAB), (0.5, 0x557B8D), (1, 0x3F6779)]))
        d.stroke(.round(r.insetBy(dx: 0.8, dy: 0.8), 3), .white(0.28), 0.8)
        d.text(now.clock.lowercased(), CGRect(s.type * 0.95, r.minY, s.width / 2, s.foot), Typeface(.helveticaBold, s.type * 0.95), .white(), .leading)
        if now.isPlaying, now.page != .playing { d.fill(Sign.play(CGRect(s.width - s.type * 3.1, r.midY - s.type * 0.32, s.type * 0.6, s.type * 0.64)), .white(0.85)) }
        d.sansaBattery(CGRect(s.width - s.type * 2.1, r.midY - s.type * 0.38, s.type * 1.6, s.type * 0.76), now)
    }

    private static func blue(_ s: Blue, home: [Entry], playing: @escaping (Showing, inout Drawing, CGRect) -> Void) -> Firmware {
        let visible = Int(s.body.height / s.row)
        return Firmware(title: "", visible: visible, home: home, screen: { now in
            var d = Drawing()
            let words = Typeface(.helveticaBold, s.type), all = CGRect(0, 0, s.width, s.height), ink: Tint = 0x10202C
            if now.page == .home, now.message == nil {
                water(&d, all)
                let count = now.rows.count
                for (step, r) in s.around + [(0, s.main)] {
                    let index = ((now.selection + step) % count + count) % count
                    if step != 0, count < 3, now.selection + step != index { continue }
                    if let icon = now.rows[index].icon { d.sansa(icon, r) }
                }
                let title = now.rows[now.selection].title
                d.text(title, s.name, Typeface(.helveticaBold, s.type * 1.12), 0x0E3A5C, .trailing)
                let arrow = CGRect(s.name.maxX + s.type * 0.28, s.name.midY - s.type * 0.38, s.type * 0.4, s.type * 0.76)
                d.fill(Sign.play(arrow), .white(0.9))
                d.stroke(Sign.play(arrow)[0], 0x3F9ACB, 0.6)
                foot(&d, s, now)
                if s.foot == 0 { d.sansaBattery(CGRect(s.width - s.type * 1.9, s.type * 0.35, s.type * 1.5, s.type * 0.7), now) }
            } else if now.page == .playing, now.track != nil {
                playing(now, &d, s.body)
                head(&d, s, now, "Music")
                foot(&d, s, now)
            } else {
                let isPlain = now.page == .menu && now.title != "Music", body = s.body
                if isPlain {
                    d.fill(all, .slant(body, 0xF4F4F4, 0xDADADA, 0xB2B2B2))
                    d.fill(.path([.move(CGPoint(x: 0, y: body.maxY)), .curve(CGPoint(x: s.width * 0.4, y: body.minY + body.height * 0.85), CGPoint(x: s.width * 0.8, y: body.minY + body.height * 0.6), CGPoint(x: s.width, y: body.minY + body.height * 0.45)),
                                  .line(CGPoint(x: s.width, y: body.maxY)), .close]), .black(0.07))
                } else {
                    water(&d, all, true)
                }
                let scrolls = now.rows.count > visible, w = scrolls ? s.width - s.type * 0.6 : s.width
                if scrolls {
                    let track = CGRect(w, body.minY, s.width - w, body.height)
                    d.fill(track, .across(track, 0x0A5E8E, 0x1F8FC6))
                    let length = max(track.height * Double(visible) / Double(now.rows.count), 10)
                    d.fill(CGRect(w + 1, track.minY + (track.height - length) * Double(now.top) / Double(max(now.rows.count - visible, 1)), track.width - 1, length), 0x0A1218)
                }
                if let message = now.message ?? (now.page == .playing ? "Nothing playing" : nil) {
                    d.text(message, body.insetBy(dx: s.type, dy: 4), words, ink, .centre, .wrap)
                }
                for (line, entry) in now.window(visible).enumerated() where now.message == nil {
                    let r = CGRect(0, body.minY + (body.height - Double(visible) * s.row) / 2 + Double(line) * s.row, w, s.row)
                    let type = Typeface(.helveticaBold, entry.isSelected ? s.type * 1.14 : s.type), left = s.type * 0.95
                    if entry.isSelected {
                        d.fill(r, isPlain ? .down(r, 0xFFFFFF, 0xF4F4F4) : .down(r, .white(0.98), Tint(0xEAF6FD, 0.95), Tint(0xCDEAFA, 0.95)))
                        let h = s.row * 0.42, pale: Tint = isPlain ? 0xB4B9BD : 0x74C0E6
                        d.fill(Sign.back(CGRect(2, r.midY - h / 2, h * 0.5, h)), pale)
                        if entry.row.opens { d.fill(Sign.play(CGRect(w - 2 - h * 0.5, r.midY - h / 2, h * 0.5, h)), pale) }
                    }
                    let said = s.foot > 0 ? entry.row.value : short(entry.row.value), value = said.isEmpty ? 0 : s.width * (said.count > 7 ? 0.46 : 0.36)
                    let mark = entry.row.isCurrent ? s.type : 0
                    if mark > 0 { d.fill(Sign.play(CGRect(left, r.midY - s.type * 0.32, s.type * 0.55, s.type * 0.64)), 0x2C8A1C) }
                    d.text(entry.row.title, CGRect(left + mark, r.minY, w - left * 1.9 - mark - value, s.row), type, ink, .leading, entry.isSelected ? .slide : .cut)
                    if value > 0 { d.text(said, CGRect(w - value - left, r.minY, value, s.row), type, ink, .trailing) }
                }
                head(&d, s, now, now.title, isPlain)
                foot(&d, s, now)
            }
            if let place = now.racing { d.badge("\(place)", in: s.body, Typeface(.helveticaBold, s.type * 1.9)) }
            if let notice = now.notice { d.banner(notice, in: CGRect(0, 0, s.width, s.height), Typeface(.helveticaBold, s.type * 0.86)) }
            var picture = Picture()
            picture.drawing = d
            return picture
        }).with {
            $0.hidesNowPlaying = true
            $0.wrapsHome = true
        }
    }

    private static let blueHome: [Entry] = [music(artist: "Artist", genre: "Genre"), Entry("FM Radio", .radio, .radio), Entry("Photo", .empty("No photos"), .photos), settings(),
                                            Entry("Voice", .empty("No recordings"), .voice), Entry("Video", .empty("No videos"), .videos)]

    /// The panel with the bar, the times and what it is doing.
    private static func deck(_ d: inout Drawing, _ r: CGRect, _ now: Showing, _ size: Double, orange: Bool) {
        d.fill(r, .slant(r, 0xEAF7FD, 0xFFFFFF, 0xD5EEFA))
        d.stroke(.rect(r.insetBy(dx: 1, dy: 1)), .white(0.9), 1)
        let words = Typeface(.helveticaBold, size), ink: Tint = 0x10202C
        let bar = CGRect(r.minX + size * 0.75, r.minY + r.height * 0.24, r.width - size * 1.5, max(size * 0.62, 5)), share = now.volume ?? now.fraction
        d.fill(bar, 0x050608)
        let full = CGRect(bar.minX, bar.minY, bar.width * share, bar.height).insetBy(dx: 0.6, dy: 0.6)
        if full.width > 1 {
            if now.volume != nil { d.fill(full, .down(full, 0x9FDCFA, 0x1C8ACB)) }
            else if orange { d.fill(full, .down(full, 0xFFC95A, 0xE58E10)) }
            else {
                let tip = min(full.height * 0.6, full.width)
                d.group(clip: .polygon([(full.minX, full.minY), (full.maxX - tip, full.minY), (full.maxX, full.midY), (full.maxX - tip, full.maxY), (full.minX, full.maxY)])) {
                    $0.fill(full, .across(bar, at: [(0, 0xD864D0), (0.32, 0xB9A08C), (0.5, 0x7FD04A), (1, 0x5CC02C)]))
                }
            }
        }
        d.stroke(.rect(bar), Tint(0x7DA8BC), 0.6)
        let below = CGRect(bar.minX, bar.maxY + 1, bar.width, r.maxY - bar.maxY - 2)
        if now.volume != nil {
            d.fill(Sign.speaker(CGRect(below.minX, below.midY - size * 0.4, size, size * 0.8), waves: 0), ink)
            d.text("Volume", below, words, ink, .centre)
            d.fill(Sign.speaker(CGRect(below.maxX - size, below.midY - size * 0.4, size, size * 0.8), waves: 3), ink)
            return
        }
        if now.isScrubbing { d.diamond(at: bar.minX + bar.width * share, bar.midY, size * 0.5) }
        d.text(now.played, below, words, ink)
        d.text(now.total, below, words, ink, .trailing)
        let sign = CGRect(at: below.midX, below.midY, size * 0.72, size * 0.72)
        d.fill(now.isPlaying ? Sign.play(sign) : Sign.pause(sign), 0x2E9A22)
    }

    private static func counter(_ d: inout Drawing, _ r: CGRect, _ now: Showing, _ size: Double, _ ink: Tint, _ side: Drawing.Side = .centre) {
        guard let place = now.place, let count = now.count else { return }
        let words = "\(place)/\(count)", w = Double(words.count) * size * 0.58, x = side == .centre ? r.midX - w / 2 : r.minX + size * 0.8, h = size * 0.7
        d.fill(Sign.back(CGRect(x - size * 0.75, r.midY - h / 2, h * 0.5, h)), ink.faded(0.55))
        d.text(words, CGRect(x, r.minY, w, r.height), Typeface(.helveticaBold, size), ink, .centre)
        d.fill(Sign.play(CGRect(x + w + size * 0.4, r.midY - h / 2, h * 0.5, h)), ink.faded(0.55))
    }

    /// Their tuners: the frequency on water, and the dial on the light panel where the position bar is in a song.
    private static func tuner(_ s: Blue, panel: CGRect, size: Double, _ keys: [Device.Key: Device.Key] = [:]) -> Tuner {
        Tuner(byPresets: false, keys: keys) { now in
            guard let radio = now.radio else { return Picture() }
            var d = Drawing()
            let ink: Tint = 0x10202C, body = s.body, isShort = s.height < 100, t = s.type
            let small = Typeface(.helveticaBold, isShort ? t * 0.86 : t * 0.95), line = t * (isShort ? 1.35 : 1.5), left = t * 0.7
            water(&d, CGRect(0, 0, s.width, s.height), true)
            // The preset and what comes in, and on the short one those stand beside the number.
            let above = CGRect(left, body.minY + (isShort ? 2 : t * 0.3), s.width - left * 2, line)
            d.text(isShort ? radio.preset.map { "P\($0)" } ?? "" : radio.place ?? "", CGRect(above.minX, above.minY, above.width - t * 2, line), small, ink)
            if radio.isMuted { d.muted(CGRect(above.maxX - t * 1.2, above.midY - t * 0.45, t * 1.2, t * 0.9), ink) }
            else if radio.isStereo { d.waves(above.maxX - t * 0.8, above.midY, t * 0.86, ink) }
            let isLow = isShort || s.width > s.height, lines = isLow ? 1.0 : 2, names = panel.minY - lines * line - t * (isShort ? 0 : 0.35), top = isShort ? body.minY : above.maxY
            let big = min((names - top) * (isShort ? 1.05 : 0.86), s.width * 0.25), middle = (top + names) / 2, wide = Double(radio.written.count) * big * 0.556 - big * 0.278
            let start = (s.width - wide - t * 2.2) / 2
            d.text(radio.written, CGRect(start, middle - big * 0.6, wide + big, big * 1.2), Typeface(.helveticaBold, big), ink)
            d.text("MHz", CGRect(start + wide + t * 0.35, middle + big * 0.36 - t * 0.86, t * 3, t * 1.2), Typeface(.helveticaBold, t * 0.86), ink)
            if isLow { d.text(radio.words, CGRect(left, names, s.width - left * 2, line), small, ink, .centre, .slide) } else {
                d.text(radio.title, CGRect(left, names, s.width - left * 2, line), Typeface(.helveticaBold, t * 1.06), ink, .centre, .slide)
                d.text(radio.artist, CGRect(left, names + line, s.width - left * 2, line), small, ink, .centre, .slide)
            }
            if now.volume != nil { deck(&d, panel, now, size, orange: true) } else {
                d.fill(panel, .slant(panel, 0xEAF7FD, 0xFFFFFF, 0xD5EEFA))
                d.stroke(.rect(panel.insetBy(dx: 1, dy: 1)), .white(0.9), 1)
                let dial = CGRect(size, panel.minY + panel.height * 0.2, s.width - size * 2, panel.height * 0.34)
                d.ruler(dial, from: 87.5, to: 108, each: 1, long: 4, ink, 1)
                d.numbers(CGRect(dial.minX, dial.maxY, dial.width, panel.maxY - dial.maxY - 1), from: 87.5, to: 108, [88, 92, 96, 100, 104, 108], Typeface(.helveticaBold, size * 0.72), ink)
                for spot in radio.presets { d.fill(.circle(dial.minX + dial.width * (Double(spot) / 10 - 87.5) / 20.5, dial.minY - 1.6, 1.3), 0x1C8ACB) }
                let x = dial.minX + dial.width * radio.share()
                d.fill(CGRect(x - 1.2, dial.minY - 3, 2.4, dial.height + 4), 0xE8720C)
                d.fill(.polygon([(x - 4, dial.minY - 5), (x + 4, dial.minY - 5), (x, dial.minY + 1)]), 0xE8720C)
            }
            head(&d, s, now, "FM Radio")
            foot(&d, s, now)
            if let notice = now.notice { d.banner(notice, in: CGRect(0, 0, s.width, s.height), Typeface(.helveticaBold, s.type * 0.86)) }
            return Picture(drawing: d)
        }
    }

    private static let tall = Blue(width: 176, height: 220, bar: 22, foot: 22, row: 24.4, type: 13.6, main: CGRect(4, 58, 80, 80),
                                     around: [(-2, CGRect(103, -22, 34, 34)), (2, CGRect(100, 184, 36, 36)), (-1, CGRect(48, 8, 40, 40)), (1, CGRect(46, 146, 40, 40))],
                                     name: CGRect(82, 86, 80, 24))
    static let sansaTall = blue(tall, home: blueHome) { now, d, body in
        water(&d, CGRect(0, 0, 176, 220), true)
        let words = Typeface(.helveticaBold, 14.4), ink: Tint = 0x10202C
        for (line, name) in [now.track?.artist, now.track?.album, now.track?.title].enumerated() {
            d.text(name ?? "", CGRect(6, 56 + Double(line) * 22, 164, 21), words, ink, .centre, .slide)
        }
        counter(&d, CGRect(6, 24, 100, 20), now, 12.6, ink, .leading)
        deck(&d, CGRect(0, 152, 176, 46), now, 13, orange: false)
    }.with { $0.tuner = tuner(tall, panel: CGRect(0, 152, 176, 46), size: 13, [.select: .nextPreset]) }

    private static let wide = Blue(width: 220, height: 176, bar: 21, foot: 21, row: 22.2, type: 13.2, main: CGRect(12, 34, 86, 86),
                                     around: [(-2, CGRect(126, -20, 34, 34)), (2, CGRect(118, 140, 34, 34)), (-1, CGRect(74, 2, 36, 36)), (1, CGRect(72, 114, 36, 36))],
                                     name: CGRect(110, 66, 92, 24))
    static let sansaWide = blue(wide, home: blueHome) { now, d, body in
        d.fill(CGRect(0, 0, 220, 176), .down(body, 0x3E9CC4, 0x1D7BA8))
        d.fill(CGRect(8, 29, 64, 64), .white(0.85))
        d.cover(CGRect(9.5, 30.5, 61, 61))
        let words = Typeface(.helveticaBold, 13.2)
        for (line, name) in [now.track?.artist, now.track?.album, now.track?.title].enumerated() {
            d.text(name ?? "", CGRect(80, 28 + Double(line) * 19.5, 134, 19), words, .white(), .leading, .slide)
        }
        counter(&d, CGRect(80, 89, 134, 19), now, 12, .white())
        deck(&d, CGRect(0, 111, 220, 44), now, 12.6, orange: true)
    }.with { $0.tuner = tuner(wide, panel: CGRect(0, 111, 220, 44), size: 12.6) }

    private static let upright = Blue(width: 240, height: 320, bar: 30, foot: 26, row: 29, type: 17, main: CGRect(10, 134, 118, 118),
                                      around: [(-2, CGRect(146, 6, 52, 52)), (2, CGRect(152, 292, 50, 50)), (-1, CGRect(82, 62, 64, 64)), (1, CGRect(92, 246, 52, 52))],
                                      name: CGRect(110, 186, 106, 30))
    static let sansaVideo = blue(upright, home: [music(), Entry("Video", .empty("No videos"), .videos), Entry("Photo", .empty("No photos"), .photos), Entry("Radio", .radio, .radio),
                                        Entry("Voice", .empty("No recordings"), .voice), settings()]) { now, d, body in
        d.fill(CGRect(0, 0, 240, 320), .down(body, 0x2C89B4, 0x4FA6C8, 0x2A86B0))
        let words = Typeface(.helveticaBold, 16)
        d.text(now.track?.artist ?? "", CGRect(10, 36, 220, 21), words, .white(), .centre, .slide)
        d.text(now.track?.album ?? "", CGRect(10, 57, 220, 21), Typeface(.helveticaBold, 14.5), .white(), .centre, .slide)
        d.text(now.track?.title ?? "", CGRect(10, 78, 220, 23), Typeface(.helveticaBold, 18), .white(), .centre, .slide)
        d.fill(CGRect(68, 108, 104, 104), .white(0.75))
        d.cover(CGRect(71, 111, 98, 98))
        counter(&d, CGRect(10, 214, 220, 22), now, 14, .white())
        deck(&d, CGRect(0, 238, 240, 56), now, 15.5, orange: true)
    }.with { $0.tuner = tuner(upright, panel: CGRect(0, 238, 240, 56), size: 15.5) }

    /// The short, wide display of the c200, without a clock.
    private static let squat = Blue(width: 132, height: 80, bar: 15.5, foot: 0, row: 16, type: 10.6, main: CGRect(6, 12, 60, 60), around: [], name: CGRect(56, 30, 60, 20))
    static let sansaShort = blue(squat, home: [music(artist: "Artist", genre: "Genre"), Entry("Photo", .empty("No photos"), .photos), Entry("FM", .radio, .radio),
                                        Entry("Voice", .empty("No recordings"), .voice), settings()]) { now, d, body in
        water(&d, CGRect(0, 0, 132, 80), true)
        let words = Typeface(.helveticaBold, 10.8), ink: Tint = 0x10202C
        for (line, name) in [now.track?.artist, now.track?.title].enumerated() {
            d.text(name ?? "", CGRect(5, 18 + Double(line) * 14.5, 122, 14), words, ink, .centre, .slide)
        }
        deck(&d, CGRect(0, 49, 132, 31), now, 10, orange: false)
    }.with {
        $0.playingKeys = [.up: .play, .down: .options]
        $0.showsVolume = true
        $0.tuner = tuner(squat, panel: CGRect(0, 53, 132, 27), size: 10)
    }

    // MARK: Yellow and blue, 2007

    /// 128 by 64 glowing dots. The top quarter is yellow, the rest blue.
    private static func glow(home: [Entry]) -> Firmware {
        Firmware(title: "", visible: 3, home: home, screen: { now in
            var picture = Picture()
            var led = Pixels(128, 64, [0xFFD91F, 0x2E9BF5])
            let bold = PixelFont.bold12, small = PixelFont.bold10
            func battery() {
                led.frame(110, 2, 16, 10)
                led.fill(108, 5, 2, 4)
                led.fill(124 - Int(12 * now.battery + 0.5), 4, Int(12 * now.battery + 0.5), 6)
            }
            func speaker(_ x: Int, _ y: Int) { led.picture("...# ..## #### #### #### ..## ...#", x, y, 2) }
            if now.page == .home, now.message == nil {
                battery()
                let row = now.rows[min(now.selection, now.rows.count - 1)]
                let art = switch row.icon {
                case .radio?: """
                    #......#..#............. .#....#..#.............. ..#.#..#................ ...#..#................. ...######################.. ..#......................#. .#........................# \
                    .#..################....# .#..#..............#....# .#..################....# .#........................# .#....#####......###.....# .#..##.....##...#...#....# .#..#..###..#...#.#.#....# .#.#..#...#..#..#...#....# \
                    .#.#..#...#..#...###.....# .#.#..#...#..#...........# .#..#..###..#....###.....# .#..##.....##...#...#....# .#....#####......###.....# .#........................# ..########################.
                    """
                case .voice?: """
                    .................####... ................#....##. ...............#..#.#..# ...............#.#.#.#.# ...............#..#.#..# ................##.#..#. ...............#..##.#.. ..............#....##... \
                    .............#....#..... ............#....#...... ...........#....#....... ..........#....#........ .........#....#......... ........#....#.......... .......#....#........... ......#....#............ .....#....#............. \
                    ....#....#.............. ...#...##............... ..#..##................. .###.................... ##......................
                    """
                case .settings?: """
                    ########################## #........................# #...##....##....##....##..# #...##....##....##....##..# #...##....##..######..##..# #...##....##..######..##..# #...##..######..##....##..# #.######.######..##....##..# #.######..##....##..######.# \
                    #...##....##....##..######.# #...##....##....##....##..# #...##....##....##....##..# #...##....##....##....##..# #...##....##....##....##..# #...##....##....##....##..# #...##....##....##....##..# #........................# ##########################
                    """
                case .app?, .nowPlaying?, .person?: """
                    ..################.. .#................#. .#..############..#. .#..#..........#..#. .#..#..........#..#. .#..#..........#..#. .#..#..........#..#. .#..############..#. .#................#. .#......####......#. \
                    .#....##....##....#. .#...#........#...#. .#...#...##...#...#. .#...#...##...#...#. .#...#........#...#. .#....##....##....#. .#......####......#. .#................#. ..################..
                    """
                default: """
                    ..............########.. .........#####.......#.. .........#.......####.#.. .........#..#####...#.#.. .........####.......#.#.. .........#..........#.#.. .........#..........#.#.. .........#..........#.#.. \
                    .........#..........#.#.. .........#.......####.#.. ......####......######... .....#####.....######... ....######......####.... ....#####............... .....###................
                    """
                }
                let rows = PixelFont.rows(art.replacingOccurrences(of: "\n", with: " "))
                led.picture(rows.joined(separator: " "), 10 + (28 - (rows.map(\.count).max() ?? 28)) / 2, 17 + (46 - rows.count) / 2, 2)
                led.picture("#... ##.. ###. #### ###. ##.. #...", 121, 36, 2)
                led.text(row.title, in: 42, 34, 76, bold, .trailing, 2)
            } else if now.page == .playing, let track = now.track {
                led.modes(now, right: 27, 5)
                if let place = now.place, let count = now.count { led.text(String(format: "%03d/%03d", place, count), in: 24, 2, 74, bold, .centre) }
                battery()
                if led.text(track.artist, in: 2, 17, 124, bold, .centre, 2, slide: now.age) { picture.isMoving = true }
                if led.text(track.title + " / " + track.album, in: 2, 32, 124, bold, .centre, 2, slide: now.age) { picture.isMoving = true }
                if let volume = now.volume {
                    speaker(6, 52)
                    led.frame(16, 51, 96, 9, 2)
                    led.fill(18, 53, Int(92 * volume), 5, 2)
                    led.text("\(Int(volume * 20 + 0.5))", 115, 50, small, 2)
                } else {
                    if now.isPlaying { led.picture("##..... ####... ######. ####### ######. ####... ##.....", 3, 52, 2) } else { led.picture("##.##*7", 3, 52, 2) }
                    let time = now.played, w = bold.width(time), bar = 128 - w - 22
                    led.frame(14, 51, bar, 9, 2)
                    led.fill(16, 53, max(Int(Double(bar - 4) * now.fraction), 1), 5, 2)
                    if now.isScrubbing { led.fill(15 + Int(Double(bar - 4) * now.fraction), 49, 3, 13, 2) }
                    led.text(time, 128 - w, 50, bold, 2)
                }
            } else {
                led.text(now.page == .playing ? "Music" : now.title, in: 1, 2, 104, bold)
                battery()
                if let message = now.message ?? (now.page == .playing ? "Nothing playing" : nil) {
                    message.wrapped(to: 122, bold).enumerated().forEach { led.text($1, in: 3, 20 + $0 * 14, 122, bold, .centre, 2) }
                } else {
                    let scrolls = now.rows.count > 3, w = scrolls ? 124 : 128
                    for (line, entry) in now.window(3).enumerated() {
                        let y = 16 + line * 16, value = entry.row.value.isEmpty ? 0 : bold.width(entry.row.value) + 4
                        if entry.row.isCurrent { led.picture("#.. ##. ### ##. #..", 4, y + 5, 2) }
                        let left = entry.row.isCurrent && !entry.isSelected ? 10 : 10
                        if led.text(entry.row.title, in: left, y + 2, w - left - 11 - value, bold, .leading, 2, slide: entry.isSelected ? now.age : nil) { picture.isMoving = true }
                        if value > 0 { led.text(entry.row.value, in: w - value - 9, y + 2, value, bold, .trailing, 2) }
                        if entry.isSelected {
                            led.picture("...# ..## .### #### .### ..## ...#", 2, y + 4, 2)
                            if entry.row.opens || value > 0 { led.picture("#... ##.. ###. #### ###. ##.. #...", w - 6, y + 4, 2) }
                            led.invert(0, y, w, 15, 2)
                        }
                    }
                    if scrolls {
                        let length = max(46 * 3 / now.rows.count, 5)
                        led.fill(126, 17, 1, 46, 2)
                        led.fill(125, 17 + (46 - length) * now.top / max(now.rows.count - 3, 1), 3, length, 2)
                    }
                }
            }
            if let place = now.racing { led.badge("\(place)", bold) }
            if let notice = now.notice { led.banner(notice, small) }
            picture.drawing.fill(CGRect(0, 0, 128, 64), 0x020203)
            picture.drawing.group(alpha: 0.45, blur: 1.1) { $0.steps.append(.pixels(led, CGRect(0, 0, 128, 64))) }
            picture.drawing.steps.append(.pixels(led, CGRect(0, 0, 128, 64)))
            return picture
        }).with {
            $0.hidesNowPlaying = true
            $0.wrapsHome = true
            $0.playingKeys = [.up: .play, .down: .options]
            $0.showsVolume = true
        }
    }

    /// The Clip's. The number is in blue, below a yellow line with the preset.
    private static let glowTuner = Tuner(byPresets: false, keys: [.select: .nextPreset]) { now in
        guard let radio = now.radio else { return Picture() }
        var picture = Picture(), led = Pixels(128, 64, [0xFFD91F, 0x2E9BF5])
        let bold = PixelFont.bold12, small = PixelFont.bold10
        led.text(radio.place ?? "FM Radio", in: 2, 2, 84, bold)
        if radio.isMuted { led.muted(90, 4) } else if radio.isStereo { led.waves(88, 5) }
        led.frame(110, 2, 16, 10)
        led.fill(108, 5, 2, 4)
        led.fill(124 - Int(12 * now.battery + 0.5), 4, Int(12 * now.battery + 0.5), 6)
        let number = PixelFont.bold16.width(radio.written), left = (128 - number - bold.width("FM") - bold.width("MHz") - 10) / 2
        led.text("FM", left, 21, bold, 2)
        led.text(radio.written, left + bold.width("FM") + 5, 17, .bold16, 2)
        led.text("MHz", left + bold.width("FM") + number + 10, 21, bold, 2)
        picture.isMoving = led.text(radio.words, in: 2, 35, 124, bold, .centre, 2, slide: now.age)
        if let volume = now.volume {
            led.picture("...# ..## #### #### #### ..## ...#", 6, 52, 2)
            led.frame(16, 51, 96, 9, 2)
            led.fill(18, 53, Int(92 * volume), 5, 2)
            led.text("\(Int(volume * 20 + 0.5))", 115, 50, small, 2)
        } else { led.ruler(3, 53, 122, 10, radio, 2) }
        if let notice = now.notice { led.banner(notice, small) }
        picture.drawing.fill(CGRect(0, 0, 128, 64), 0x020203)
        picture.drawing.group(alpha: 0.45, blur: 1.1) { $0.steps.append(.pixels(led, CGRect(0, 0, 128, 64))) }
        picture.drawing.steps.append(.pixels(led, CGRect(0, 0, 128, 64)))
        return picture
    }

    static let sansaGlow = glow(home: [music(), Entry("Radio", .radio, .radio), Entry("Voice", .empty("No recordings"), .voice), settings()]).with { $0.tuner = glowTuner }
    /// The Express, whose middle key opened the presets instead of picking the next.
    static let sansaExpress = sansaGlow.with { $0.tuner?.keys = [:] }

    // MARK: Black on blue, 2005

    /// The m200, with plain lists of words.
    static let sansaPlain = Firmware(title: "Main Menu", visible: 3, home: [
        music(), Entry("Voice", .empty("No recordings")), Entry("FM", .radio), settings(),
    ]) { now in
        var picture = Picture()
        var lcd = Pixels(128, 64, [0x07131E])
        let words = PixelFont.bold12, small = PixelFont.plain10
        if now.page == .playing, let track = now.track {
            // The state in a box, the artist and the song, then a bar between two times.
            lcd.frame(3, 2, 12, 12)
            if now.isPlaying { lcd.picture("#.... ###.. ##### ###.. #....", 7, 5) } else { lcd.picture("##.##*6", 6, 5) }
            if lcd.text(track.artist, in: 18, 1, 108, words, .centre, slide: now.age) { picture.isMoving = true }
            if lcd.text(track.title, in: 2, 15, 124, words, .centre, slide: now.age) { picture.isMoving = true }
            let time = now.volume == nil ? now.played : "Vol", rest = now.volume.map { "\(Int($0 * 20 + 0.5))" } ?? now.left
            let a = small.width(time) + 3, c = small.width(rest) + 3
            lcd.text(time, 2, 32, small)
            lcd.text(rest, in: 128 - c, 32, c, small)
            let w = 128 - a - c - 6
            lcd.frame(a + 2, 33, w, 8)
            lcd.fill(a + 2, 33, Int(Double(w) * (now.volume ?? now.fraction)), 8)
            if now.isScrubbing { lcd.fill(a + 1 + Int(Double(w) * now.fraction), 31, 3, 12) }
            lcd.fill(0, 47, 128, 1)
            lcd.frame(3, 52, 18, 9)
            lcd.fill(21, 54, 2, 5)
            lcd.fill(5, 54, Int(14 * now.battery + 0.5), 5)
            if let place = now.place, let count = now.count { lcd.text("\(place)/\(count)", in: 30, 51, 68, small, .centre) }
            lcd.modes(now, right: 123, 54)
        } else {
            lcd.text(now.page == .playing ? "Music" : now.title, in: 2, 1, 124, words, .centre)
            lcd.fill(0, 14, 128, 1)
            if let message = now.message ?? (now.page == .playing ? "Nothing playing" : nil) {
                message.wrapped(to: 122, small).enumerated().forEach { lcd.text($1, in: 3, 20 + $0 * 13, 122, small, .centre) }
            }
            for (line, entry) in now.window(3).enumerated() where now.message == nil {
                let y = 16 + line * 16, value = entry.row.value.isEmpty ? 0 : words.width(entry.row.value) + 3
                if lcd.text(entry.row.title, in: 6, y + 2, 112 - value, words, slide: entry.isSelected ? now.age : nil) { picture.isMoving = true }
                if value > 0 { lcd.text(entry.row.value, in: 122 - value, y + 2, value, words, .trailing) }
                if entry.row.isCurrent { lcd.picture("#... ##.. ###. #### ###. ##.. #...", 119, y + 4) }
                if entry.isSelected { lcd.invert(0, y, 125, 15) }
            }
            if now.rows.count > 3 {
                let length = max(46 * 3 / now.rows.count, 5)
                lcd.fill(126, 16 + (46 - length) * now.top / max(now.rows.count - 3, 1), 2, length)
            }
        }
        if let place = now.racing { lcd.badge("\(place)", words) }
        if let notice = now.notice { lcd.banner(notice, small) }
        picture.drawing.lcd(lcd)
        return picture
    }.with {
        $0.hidesNowPlaying = true
        $0.playingKeys = [.up: .play, .down: .repeats]
        $0.showsVolume = true
        $0.tuner = Tuner(title: "FM", byPresets: false, keys: [.down: .options, .select: .nextPreset]) { now in
            guard let radio = now.radio else { return Picture() }
            var picture = Picture(), lcd = Pixels(128, 64, [0x07131E])
            let words = PixelFont.bold12, small = PixelFont.plain10
            lcd.text("FM", 3, 1, words)
            if radio.isMuted { lcd.muted(58, 4) } else if radio.isStereo { lcd.waves(57, 5) }
            lcd.text(radio.preset.map { "P" + String(format: "%02d", $0) } ?? "", in: 90, 1, 35, words, .trailing)
            let number = PixelFont.bold16.width(radio.written), left = (128 - number - small.width("MHz") - 4) / 2
            lcd.text(radio.written, left, 14, .bold16)
            lcd.text("MHz", left + number + 4, 19, small)
            picture.isMoving = lcd.text(radio.words, in: 2, 32, 124, small, .centre, slide: now.age)
            lcd.fill(0, 47, 128, 1)
            if let volume = now.volume {
                lcd.text("Vol", 2, 51, small)
                lcd.frame(24, 52, 82, 8)
                lcd.fill(24, 52, Int(82 * volume), 8)
                lcd.text("\(Int(volume * 20 + 0.5))", in: 108, 51, 18, small, .trailing)
            } else { lcd.ruler(3, 53, 122, 9, radio) }
            if let notice = now.notice { lcd.banner(notice, small) }
            picture.drawing.lcd(lcd)
            return picture
        }
    }

    // MARK: Big colourful cards, 2010 to 2014

    private struct Cards {
        var width, height: Double
        var type: Double
        /// Names in small letters.
        var isLower: Bool
        var row: Double
        var bar: Double
    }

    private static func shade(_ icon: Icon?) -> Tint {
        switch icon {
        case .music?: 0xE07F08
        case .radio?: 0x8F9A12
        case .notes?, .podcasts?: 0x0F8038
        case .voice?: 0x12A09C
        case .folder?: 0x07A8B0
        case .clock?: 0x8B1284
        case .videos?: 0xA01C1C
        case .photos?: 0x2A5CA8
        default: 0x9C1448
        }
    }

    private static func status(_ d: inout Drawing, _ s: Cards, _ now: Showing, _ left: String, _ ink: Tint = .white()) {
        let h = s.type * 0.62, y = s.type * 0.32
        d.text(left, CGRect(s.type * 0.35, 0, s.width * 0.5, y * 2 + h), Typeface(.helveticaBold, s.type * 0.92), ink, .leading)
        let r = CGRect(s.width - s.type * 1.6, y, s.type * 1.15, h)
        d.stroke(.rect(r), .white(0.95), 1)
        d.fill(CGRect(r.maxX, r.midY - h * 0.2, 1.6, h * 0.4), .white(0.95))
        d.fill(CGRect(r.minX + 1, r.minY + 1, (r.width - 2) * now.battery, h - 2), now.battery < 0.15 ? 0xE2391F : 0x43C81C)
        if now.track != nil { d.fill(now.isPlaying ? Sign.play(CGRect(r.minX - s.type * 0.95, y, h * 0.85, h)) : Sign.pause(CGRect(r.minX - s.type * 0.95, y, h * 0.75, h)), ink) }
        d.modes(now, CGRect(r.minX - s.type * 2.3, y, h * 1.6, h), ink)
    }

    /// A card with a picture and the name above, and arrows to its neighbours.
    private static func card(_ d: inout Drawing, _ s: Cards, _ row: Showing.Row, _ now: Showing) {
        let tint = shade(row.icon), all = CGRect(0, 0, s.width, s.height)
        d.fill(all, .slant(all, tint.lighter(0.1), tint, tint.darker(0.25)))
        let words = s.isLower ? row.title.lowercased() : row.title
        let big = min(s.width * 0.2, s.width * 1.5 / Double(max(words.count, 1)))
        d.text(words, CGRect(0, s.height * 0.13, s.width, s.height * 0.2), Typeface(.roundBold, big), .white(), .centre)
        let side = s.width * 0.56, r = CGRect(at: s.width / 2, s.height * 0.355 + side / 2, side, side)
        if row.icon == .music, now.track != nil {
            d.group(alpha: 0.4, blur: 2) { $0.fill(r.offsetBy(dx: 2, dy: 2), .black()) }
            d.cover(r)
        } else {
            let form = Form.round(r, side * 0.12)
            d.fill(form, .down(r, .white(0.75), Tint(tint.lighter(0.45).hex, 0.9)))
            d.stroke(form, .white(0.7), 1.4)
            let ink: Tint = row.icon == .settings || row.icon == .voice ? 0x6A6E74 : tint.darker(0.1)
            d.fill((row.icon ?? .music).forms(r.insetBy(dx: side * 0.17, dy: side * 0.17)), ink)
        }
        let h = s.width * 0.12, y = r.midY - h / 2
        d.fill(Sign.chevron(CGRect(s.width - s.width * 0.1, y, h * 0.5, h), h * 0.2), .white(0.95))
        d.turned(180, about: CGPoint(x: s.width * 0.075, y: r.midY)) { $0.fill(Sign.chevron(CGRect(s.width * 0.05, y, h * 0.5, h), h * 0.2), .white(0.95)) }
    }

    private static func cards(_ s: Cards, home: [Entry], isGrey: Bool, playing: @escaping (Showing, inout Drawing) -> Void) -> Firmware {
        let visible = Int((s.height - s.bar) / s.row)
        return Firmware(title: "", visible: visible, home: home, screen: { now in
            var d = Drawing()
            let words = Typeface(.helveticaBold, s.type), all = CGRect(0, 0, s.width, s.height)
            if now.page == .home, now.message == nil {
                card(&d, s, now.rows[min(now.selection, now.rows.count - 1)], now)
                status(&d, s, now, now.clock)
            } else if now.page == .playing, now.track != nil {
                playing(now, &d)
            } else {
                let ink: Tint = isGrey ? 0x3A3C40 : .white(), head = CGRect(0, 0, s.width, s.bar)
                d.fill(all, isGrey ? .down(all, 0xF6F6F6, 0xD2D4D7) : .down(all, 0x2F35B0, 0x2A2FA2))
                d.fill(head, isGrey ? .down(head, 0xFFFFFF, 0xE4E5E7) : .down(head, 0x1D1F68, 0x23267C))
                d.text(now.page == .playing ? "Music" : now.title, CGRect(s.type * 0.5, s.bar * 0.12, s.width - s.type * 2.6, s.bar * 0.88), Typeface(isGrey ? .helveticaBold : .roundBold, s.type * (isGrey ? 1.12 : 1.4)), isGrey ? 0x3A3C40 : .white(), .leading)
                let r = CGRect(s.width - s.type * 1.6, s.type * 0.34, s.type * 1.15, s.type * 0.56)
                d.stroke(.rect(r), isGrey ? 0x55585E : .white(), 1)
                d.fill(CGRect(r.minX + 1, r.minY + 1, (r.width - 2) * now.battery, r.height - 2), 0x43C81C)
                if let message = now.message ?? (now.page == .playing ? "Nothing playing" : nil) {
                    d.text(message, CGRect(6, s.bar, s.width - 12, s.height - s.bar), words, ink, .centre, .wrap)
                }
                for (line, entry) in now.window(visible).enumerated() where now.message == nil {
                    let r = CGRect(0, s.bar + Double(line) * s.row, s.width, s.row), value = entry.row.value.isEmpty ? 0 : s.width * 0.36
                    if entry.isSelected {
                        d.fill(r, isGrey ? .down(r, 0xB9BBBF, 0xA2A5AA) : .down(r, 0xF59A1C, 0xE27F06))
                    }
                    let left = s.type * 0.5, icon = s.type * 0.5
                    if entry.row.isCurrent { d.fill(Sign.play(CGRect(left, r.midY - s.type * 0.32, icon, s.type * 0.64)), ink) }
                    else if entry.row.opens { d.fill(.polygon([(left, r.midY - s.type * 0.36), (left + icon * 0.6, r.midY - s.type * 0.36), (left + icon, r.midY - s.type * 0.12), (left + icon, r.midY + s.type * 0.36), (left, r.midY + s.type * 0.36)]), ink) }
                    let start = entry.row.opens || entry.row.isCurrent ? left + icon + s.type * 0.3 : left
                    d.text(entry.row.title, CGRect(start, r.minY, s.width - start - left - value, s.row), words, ink, .leading, entry.isSelected ? .slide : .cut)
                    if value > 0 { d.text(short(entry.row.value), CGRect(s.width - value - left, r.minY, value, s.row), words, ink, .trailing) }
                }
                if now.rows.count > visible {
                    let h = s.height - s.bar, length = max(h * Double(visible) / Double(now.rows.count), 8)
                    d.fill(CGRect(s.width - 2, s.bar + (h - length) * Double(now.top) / Double(max(now.rows.count - visible, 1)), 2, length), ink.faded(0.7))
                }
            }
            if let volume = now.volume {
                let r = CGRect(s.width * 0.1, s.height * 0.4, s.width * 0.8, s.type * 2)
                d.fill(.round(r, s.type * 0.4), Tint(0x101114, 0.88))
                d.fill(Sign.speaker(CGRect(r.minX + s.type * 0.5, r.midY - s.type * 0.45, s.type, s.type * 0.9), waves: 2), .white())
                let bar = CGRect(r.minX + s.type * 1.9, r.midY - s.type * 0.2, r.width - s.type * 2.4, s.type * 0.4)
                d.fill(bar, .white(0.25))
                d.fill(CGRect(bar.minX, bar.minY, bar.width * volume, bar.height), .white())
            }
            if let place = now.racing { d.badge("\(place)", in: all, Typeface(.helveticaBold, s.type * 1.8)) }
            if let notice = now.notice { d.banner(notice, in: all, Typeface(.helveticaBold, s.type * 0.9)) }
            var picture = Picture()
            picture.drawing = d
            return picture
        }).with {
            $0.hidesNowPlaying = true
            $0.wrapsHome = true
            $0.playingKeys = [.up: .play, .down: .options]
            $0.homeKeys = [.left: .up, .right: .down, .up: .play, .down: .options]
            $0.showsVolume = true
        }
    }

    /// The tuners of the Clip Zip and the Clip Sport: the radio's own card, with the frequency where its picture was.
    private static func tuner(_ s: Cards, _ keys: [Device.Key: Device.Key]) -> Tuner {
        Tuner(byPresets: false, keys: keys) { now in
            guard let radio = now.radio else { return Picture() }
            var d = Drawing()
            let all = CGRect(0, 0, s.width, s.height), tint = shade(.radio), t = s.type, w = s.width, h = s.height
            d.fill(all, .slant(all, tint.lighter(0.1), tint, tint.darker(0.25)))
            status(&d, s, now, radio.preset.map { "Preset \($0)" } ?? (s.isLower ? "radio" : "Radio"))
            let big = w * 0.32, middle = h * 0.36
            d.text(radio.written, CGRect(0, middle - big * 0.65, w, big * 1.3), Typeface(.roundBold, big), .white(), .centre)
            d.text("FM", CGRect(t * 0.5, middle + big * 0.5, w * 0.4, t * 1.3), Typeface(.helveticaBold, t * 0.86), .white(0.85))
            d.text("MHz", CGRect(w * 0.5, middle + big * 0.5, w * 0.5 - t * 0.5, t * 1.3), Typeface(.helveticaBold, t * 0.86), .white(0.85), .trailing)
            if radio.isMuted { d.muted(CGRect(at: w / 2, middle + big * 0.5 + t * 0.65, t * 1.2, t * 0.9), .white()) }
            else if radio.isStereo { d.waves(w / 2, middle + big * 0.5 + t * 0.65, t * 0.8, .white()) }
            d.text(radio.words, CGRect(t * 0.4, h * 0.655, w - t * 0.8, t * 1.4), Typeface(.helveticaBold, t), .white(), .centre, .slide)
            let strip = CGRect(0, h * 0.82, w, h * 0.18), dial = CGRect(t * 0.8, strip.minY + strip.height * 0.18, w - t * 1.6, strip.height * 0.6)
            d.fill(strip, .black(0.4))
            if let volume = now.volume {
                d.fill(Sign.speaker(CGRect(t * 0.4, strip.midY - t * 0.4, t * 0.9, t * 0.8), waves: 2), .white())
                let bar = CGRect(t * 1.7, strip.midY - t * 0.2, w - t * 2.2, t * 0.4)
                d.fill(bar, .white(0.25))
                d.fill(CGRect(bar.minX, bar.minY, bar.width * volume, bar.height), .white())
            } else {
                d.ruler(dial, from: 87.5, to: 108, each: 1, long: 4, stands: true, .white(0.8), 0.9)
                d.fill(CGRect(dial.minX + dial.width * radio.share() - 1, dial.minY - 1.5, 2, dial.height + 3), 0xFF9A1C)
            }
            if let notice = now.notice { d.banner(notice, in: all, Typeface(.helveticaBold, s.type * 0.9)) }
            return Picture(drawing: d)
        }
    }

    static let zipHome: [Entry] = [music(), Entry("Radio", .radio, .radio), Entry("Books", .empty("No books"), .notes), Entry("Voice", .empty("No recordings"), .voice),
                                   Entry("Card", .empty("No card"), .folder), Entry("Sport", .empty("No timers"), .clock), settings()]

    static let sansaZip: Firmware = {
        let s = Cards(width: 96, height: 96, type: 10.6, isLower: true, row: 15, bar: 20)
        return cards(s, home: zipHome, isGrey: true) { now, d in
            // The cover fills the top, and the words lie on black.
            d.fill(CGRect(0, 0, 96, 96), 0x0A0A0B)
            d.cover(CGRect(0, -8, 96, 96))
            let top = CGRect(0, 0, 96, 12), low = CGRect(0, 62, 96, 34)
            d.fill(top, Tint(0x000000, 0.55))
            d.fill(low, .down(low, at: [(0, Tint(0, 0.75)), (0.2, Tint(0, 0.9)), (1, Tint(0, 1))]))
            status(&d, s, now, now.played)
            d.fill(CGRect(0, 64.5, 96, 1.2), .white(0.45))
            d.fill(CGRect(0, 64.5, 96 * now.fraction, 1.2), .white())
            d.fill(.circle(96 * now.fraction, 65, now.isScrubbing ? 3.4 : 2.1), .white())
            d.text(now.track?.artist ?? "", CGRect(3, 68, 90, 13), Typeface(.helveticaBold, 10.4), .white(), .leading, .slide)
            d.text((now.track?.title ?? "") + " / " + (now.track?.album ?? ""), CGRect(3, 81, 90, 13), Typeface(.helveticaBold, 10.4), .white(), .leading, .slide)
        }.with { $0.tuner = tuner(s, [.select: .nextPreset]) }
    }()

    static let sansaSport: Firmware = {
        let s = Cards(width: 128, height: 128, type: 13.4, isLower: false, row: 18.2, bar: 36)
        return cards(s, home: [music(), Entry("Radio", .radio, .radio), Entry("Books", .empty("No books"), .notes), Entry("Card", .empty("No card"), .photos),
                               Entry("Folders", .empty("No folders"), .folder), Entry("Sport", .empty("No timers"), .clock), settings()], isGrey: false) { now, d in
            d.fill(CGRect(0, 0, 128, 128), 0xE88400)
            d.fill(CGRect(0, 0, 128, 15), .black(0.12))
            status(&d, s, now, now.place.flatMap { place in now.count.map { "\(place)/\($0)" } } ?? "")
            d.group(alpha: 0.4, blur: 1.6) { $0.fill(CGRect(30.5, 23.5, 72, 72), .black()) }
            d.cover(CGRect(28, 21, 72, 72))
            d.fill(CGRect(0, 99, 128, 1.3), .white(0.5))
            d.fill(CGRect(0, 99, 128 * now.fraction, 1.3), .white())
            d.fill(.circle(128 * now.fraction, 99.6, now.isScrubbing ? 4 : 2.4), .white())
            let words = Typeface(.helveticaBold, 11.4)
            d.text(Showing.time(now.elapsed, digits: 2), CGRect(3, 101, 60, 13), words, .white())
            d.text(Showing.time(now.duration, digits: 2), CGRect(65, 101, 60, 13), words, .white(), .trailing)
            d.text((now.track?.artist ?? "") + "/" + (now.track?.title ?? ""), CGRect(3, 113, 122, 14), words, .white(), .centre, .slide)
        }.with { $0.tuner = tuner(s, [.select: .nextPreset]) }
    }()

    /// The Fuze+: names slide past along the top, over a lit wall of dots.
    static let sansaPlus: Firmware = {
        func wall(_ d: inout Drawing, _ tint: Tint) {
            d.fill(CGRect(0, 0, 240, 320), .radial(Ink.even([tint.lighter(0.12), tint.darker(0.15), tint.darker(0.75), 0x080303]), CGPoint(x: 120, y: 160), 210))
            for x in stride(from: 0.0, to: 240, by: 8) { d.fill(CGRect(x, 0, 1.4, 320), .black(0.16)) }
            for y in stride(from: 0.0, to: 320, by: 8) { d.fill(CGRect(0, y, 240, 1.4), .black(0.16)) }
        }
        func top(_ d: inout Drawing, _ now: Showing) {
            d.text(now.clock, CGRect(8, 3, 90, 18), Typeface(.helveticaBold, 13), .white())
            d.sansaBattery(CGRect(207, 7, 25, 11), now)
            if now.track != nil { d.fill(now.isPlaying ? Sign.play(CGRect(190, 7, 9, 11)) : Sign.pause(CGRect(190, 7, 8, 11)), .white()) }
            d.modes(now, CGRect(165, 7, 17, 11), .white())
        }
        let row = 33.0, bar = 60.0
        return Firmware(title: "", visible: 7, home: [music(), Entry("Video", .empty("No videos"), .videos), Entry("Photo", .empty("No photos"), .photos), Entry("Radio", .radio, .radio),
                                                      Entry("Books", .empty("No books"), .notes), Entry("Voice", .empty("No recordings"), .voice), settings()], screen: { now in
            var d = Drawing()
            let big = Typeface(.roundBold, 34)
            if now.page == .home, now.message == nil {
                let index = min(now.selection, now.rows.count - 1), item = now.rows[index], other = now.rows[(index + 1) % now.rows.count]
                wall(&d, item.icon == .music ? 0xE0621A : shade(item.icon))
                let name = item.title.lowercased()
                d.text(name, CGRect(48, 26, 220, 44), big, .white(), .leading)
                d.text(other.title.lowercased(), CGRect(62 + Double(name.count) * 18, 26, 300, 44), big, .white(0.3), .leading)
                let r = CGRect(48, 84, 144, 144)
                if item.icon == .music, now.track != nil {
                    d.group(alpha: 0.6, blur: 5) { $0.fill(r.insetBy(dx: -3, dy: -3), .black()) }
                    d.cover(r)
                    d.text(now.track?.artist ?? "", CGRect(20, 236, 200, 20), Typeface(.helveticaBold, 14), .white(), .centre)
                    d.text(now.track?.title ?? "", CGRect(20, 255, 200, 20), Typeface(.helveticaBold, 14), .white(), .centre)
                } else {
                    d.fill(.round(r, 16), .down(r, .white(0.8), .white(0.45)))
                    d.fill((item.icon ?? .music).forms(r.insetBy(dx: 26, dy: 26)), shade(item.icon).darker(0.2))
                }
                for dot in now.rows.indices { d.fill(.circle(120 + (Double(dot) - Double(now.rows.count - 1) / 2) * 12, 296, dot == index ? 3.6 : 2.2), .white(dot == index ? 1 : 0.5)) }
            } else if now.page == .playing, now.track != nil {
                wall(&d, 0xE0621A)
                let r = CGRect(38, 32, 164, 164)
                d.group(alpha: 0.6, blur: 5) { $0.fill(r.insetBy(dx: -3, dy: -3), .black()) }
                d.cover(r)
                d.text(now.track?.title ?? "", CGRect(12, 204, 216, 26), Typeface(.roundBold, 20), .white(), .centre, .slide)
                d.text(now.track?.artist ?? "", CGRect(12, 229, 216, 20), Typeface(.helveticaBold, 14), .white(0.9), .centre, .slide)
                d.text(now.track?.album ?? "", CGRect(12, 247, 216, 20), Typeface(.helvetica, 14), .white(0.75), .centre, .slide)
                let line = CGRect(16, 278, 208, 5)
                d.fill(.round(line, 2.5), .white(0.25))
                d.fill(.round(CGRect(16, 278, max(208 * now.fraction, 5), 5), 2.5), .white())
                d.fill(.circle(16 + 208 * now.fraction, 280.5, now.isScrubbing ? 9 : 6), .white())
                d.text(now.played, CGRect(16, 288, 80, 20), Typeface(.helveticaBold, 13), .white())
                if let place = now.place, let count = now.count { d.text("\(place)/\(count)", CGRect(80, 288, 80, 20), Typeface(.helveticaBold, 13), .white(0.8), .centre) }
                d.text(now.total, CGRect(144, 288, 80, 20), Typeface(.helveticaBold, 13), .white(), .trailing)
            } else {
                d.fill(CGRect(0, 0, 240, 320), .down(CGRect(0, 0, 240, 320), 0x2A2A2C, 0x0A0A0B))
                d.text(now.page == .playing ? "music" : now.title.lowercased(), CGRect(12, 22, 216, 36), Typeface(.roundBold, 26), .white(), .leading)
                if let message = now.message ?? (now.page == .playing ? "Nothing playing" : nil) { d.text(message, CGRect(16, 80, 208, 120), Typeface(.helveticaBold, 16), .white(0.9), .centre, .wrap) }
                for (line, entry) in now.window(7).enumerated() where now.message == nil {
                    let r = CGRect(0, bar + Double(line) * row, 240, row), value = entry.row.value.isEmpty ? 0.0 : 90
                    if entry.isSelected { d.fill(r, .down(r, 0xF08A2C, 0xC24E0C)) }
                    if entry.row.isCurrent { d.fill(Sign.play(CGRect(12, r.midY - 6, 10, 12)), .white()) }
                    let left = entry.row.isCurrent ? 28.0 : 12
                    d.text(entry.row.title, CGRect(left, r.minY, 222 - left - value, row), Typeface(.helveticaBold, 16.5), .white(), .leading, entry.isSelected ? .slide : .cut)
                    if value > 0 { d.text(entry.row.value, CGRect(136, r.minY, 90, row), Typeface(.helveticaBold, 15), .white(0.8), .trailing) }
                    else if entry.row.opens { d.fill(Sign.chevron(CGRect(222, r.midY - 6, 7, 12), 3), .white(0.7)) }
                    d.fill(CGRect(0, r.maxY - 1, 240, 1), .white(0.08))
                }
                if now.rows.count > 7 {
                    let length = max(231 * 7 / Double(now.rows.count), 16)
                    d.fill(CGRect(236, bar + (231 - length) * Double(now.top) / Double(max(now.rows.count - 7, 1)), 3, length), .white(0.6))
                }
            }
            top(&d, now)
            if let volume = now.volume {
                let r = CGRect(20, 130, 200, 44)
                d.fill(.round(r, 8), Tint(0x101114, 0.9))
                d.fill(Sign.speaker(CGRect(32, 143, 20, 18), waves: 2), .white())
                d.fill(CGRect(62, 149, 144, 6), .white(0.25))
                d.fill(CGRect(62, 149, 144 * volume, 6), .white())
            }
            if let place = now.racing { d.badge("\(place)", in: CGRect(0, 60, 240, 231), Typeface(.helveticaBold, 26)) }
            if let notice = now.notice { d.banner(notice, in: CGRect(0, 0, 240, 320), Typeface(.helveticaBold, 14)) }
            var picture = Picture()
            picture.drawing = d
            return picture
        }).with {
            $0.hidesNowPlaying = true
            $0.wrapsHome = true
            $0.homeKeys = [.left: .up, .right: .down]
            $0.playingKeys = [.up: .louder, .down: .quieter]
            $0.tuner = Tuner(title: "Radio") { now in
                guard let radio = now.radio else { return Picture() }
                var d = Drawing()
                wall(&d, shade(.radio))
                d.text("radio", CGRect(16, 24, 200, 36), Typeface(.roundBold, 26), .white(0.55), .leading)
                d.text(radio.place ?? "", CGRect(92, 26, 132, 36), Typeface(.helveticaBold, 14), .white(), .trailing)
                d.text(radio.written, CGRect(0, 72, 240, 92), Typeface(.roundBold, 76), .white(), .centre)
                d.text("FM", CGRect(16, 156, 80, 22), Typeface(.helveticaBold, 16), .white(0.8))
                d.text("MHz", CGRect(144, 156, 80, 22), Typeface(.helveticaBold, 16), .white(0.8), .trailing)
                if radio.isMuted { d.muted(CGRect(at: 120, 167, 24, 18), .white()) } else if radio.isStereo { d.waves(120, 167, 17, .white()) }
                d.text(radio.title, CGRect(12, 190, 216, 27), Typeface(.roundBold, 20), .white(), .centre, .slide)
                d.text(radio.artist, CGRect(12, 215, 216, 20), Typeface(.helveticaBold, 14), .white(0.85), .centre, .slide)
                let dial = CGRect(16, 256, 208, 24)
                d.fill(CGRect(0, 246, 240, 58), .black(0.4))
                d.ruler(dial, from: 87.5, to: 108, each: 0.5, long: 8, short: 0.45, .white(0.85), 1.2)
                d.numbers(CGRect(16, 281, 208, 18), from: 87.5, to: 108, [88, 92, 96, 100, 104, 108], Typeface(.helveticaBold, 12), .white(0.85))
                for spot in radio.presets { d.fill(.circle(16 + 208 * (Double(spot) / 10 - 87.5) / 20.5, 252, 1.8), 0xF6A03C) }
                d.fill(.round(CGRect(16 + 208 * radio.share() - 1.5, 249, 3, 33), 1.5), 0xFF8A1C)
                top(&d, now)
                if let volume = now.volume {
                    let r = CGRect(20, 130, 200, 44)
                    d.fill(.round(r, 8), Tint(0x101114, 0.9))
                    d.fill(Sign.speaker(CGRect(32, 143, 20, 18), waves: 2), .white())
                    d.fill(CGRect(62, 149, 144, 6), .white(0.25))
                    d.fill(CGRect(62, 149, 144 * volume, 6), .white())
                }
                if let notice = now.notice { d.banner(notice, in: CGRect(0, 0, 240, 320), Typeface(.helveticaBold, 14)) }
                return Picture(drawing: d)
            }
        }
    }()

    // MARK: The Connect, 2007

    /// The song is always above; the menu is a wheel of round pictures along the bottom.
    static let sansaRadio = Firmware(title: "", visible: 6, home: [
        Entry("My Music", .menu([Entry("Now Playing", .nowPlaying), Entry("Shuffle All", .shuffleSongs), Entry("Artists", .artists), Entry("Albums", .albums), Entry("Songs", .songs), Entry("Playlists", .playlists)]), .songs),
        Entry("Internet Radio", .radio, .radio), Entry("Photos", .empty("No photos"), .photos), Entry("Friends", .empty("Nobody nearby"), .person), settings(),
    ]) { now in
        var d = Drawing()
        let deep: Tint = 0x0F2F5C, all = CGRect(0, 0, 240, 320)
        func ball(_ r: CGRect, _ icon: Icon?, _ isMain: Bool) {
            if isMain {
                d.group(blur: 9) { $0.fill(.oval(r.insetBy(dx: -7, dy: -7)), 0x4A2FE8) }
                d.fill(.oval(r.insetBy(dx: -4, dy: -4)), .down(r, 0xFFFFFF, 0xB9C6D4))
            } else { d.fill(.oval(r.insetBy(dx: -3, dy: -3)), .down(r, 0xFFFFFF, 0x8A97A4)) }
            d.fill(.oval(r), .down(r, at: isMain ? [(0, 0x1E7AD0), (0.5, 0x2FA4EC), (1, 0x8FE0FA)] : [(0, 0x6E8EA6), (1, 0xC6DCE8)]))
            let inner = r.insetBy(dx: r.width * 0.22, dy: r.height * 0.2)
            d.fill((icon ?? .music).forms(inner.offsetBy(dx: 0, dy: 1.5)), .black(0.35))
            d.fill((icon ?? .music).forms(inner), .white())
            d.group(clip: .oval(r)) { $0.fill(.oval(CGRect(r.minX - r.width * 0.2, r.minY - r.height * 0.55, r.width * 1.4, r.height)), .white(0.28)) }
        }
        func bar(_ y: Double) {
            let r = CGRect(16, y, 208, 7), share = now.volume ?? now.fraction
            d.fill(.round(r, 3.5), 0x1A1030)
            d.stroke(.round(r, 3.5), 0x5A3A9A, 1)
            d.fill(.round(CGRect(17, y + 1.2, max(206 * share, 5), 4.6), 2.3), .down(r, 0xFFD87A, 0xE58E10))
            let x = 16 + 208 * share
            d.fill(.circle(x, y + 3.5, now.isScrubbing ? 11 : 8.5), .down(CGRect(x - 9, y - 5, 18, 18), 0xFFE08A, 0xD98A0C))
            d.stroke(.circle(x, y + 3.5, now.isScrubbing ? 11 : 8.5), 0x3A2208, 1.4)
            d.fill(now.volume != nil ? Sign.speaker(CGRect(x - 5, y - 1.5, 10, 10), waves: 1) : now.isPlaying ? Sign.play(CGRect(x - 3, y - 1.5, 8, 10)) : Sign.pause(CGRect(x - 4, y - 1, 8, 9)), 0x3A2208)
        }
        func head(_ words: String) {
            let r = CGRect(0, 0, 240, 22)
            d.fill(r, .down(r, 0xD6DEE4, 0x98A4AE))
            d.text(words, CGRect(8, 0, 170, 22), Typeface(.humanist, 14), 0x10202C)
            d.fill(CGRect(176, 2, 1, 18), .black(0.25))
            if now.shuffle { d.fill(Sign.shuffle(CGRect(212, 6, 19, 10)), 0x10202C) }
            d.fill(now.repeatMode == .one ? Sign.loopOnce(CGRect(184, 6, 21, 10)) : Sign.loop(CGRect(184, 6, 18, 10)), .black(now.repeatMode == .off ? 0.2 : 0.85))
        }
        let sky = Ink.down(all, at: [(0, 0x3E8ECB), (0.6, 0x67AEDD), (1, 0x9FCDE4)])
        if now.page == .home, now.message == nil {
            d.fill(all, sky)
            head(now.track == nil ? "" : now.isPlaying ? "Now Playing" : "Paused")
            d.text(now.track?.title ?? "", CGRect(8, 48, 226, 36), Typeface(.humanist, 28), deep, .leading, .slide)
            d.text(now.track?.artist ?? "", CGRect(8, 82, 226, 26), Typeface(.humanist, 21), deep, .leading, .slide)
            if now.track != nil {
                d.text(now.track?.album ?? "", CGRect(8, 112, 226, 22), Typeface(.humanist, 16), deep.faded(0.8), .leading, .slide)
                d.fill(CGRect(0, 150, 240, 1), .white(0.35))
                bar(158)
                d.fill(CGRect(0, 173, 240, 1), .white(0.35))
            }
            let hill = Form.oval(CGRect(-70, 206, 380, 260))
            d.fill(hill, .down(CGRect(0, 206, 240, 114), 0xE9EEF2, 0x9FB0BC))
            d.stroke(hill, .white(0.9), 2)
            let count = now.rows.count, index = min(now.selection, count - 1)
            if count > 2 {
                ball(CGRect(10, 236, 46, 46), now.rows[(index - 1 + count) % count].icon, false)
                ball(CGRect(184, 236, 46, 46), now.rows[(index + 1) % count].icon, false)
            }
            ball(CGRect(80, 194, 80, 80), now.rows[index].icon, true)
            let title = now.rows[index].title, w = max(Double(title.count) * 9 + 26, 90), pill = CGRect(at: 120, 297, w, 26)
            d.fill(.round(pill, 13), .white())
            d.fill(.round(pill.insetBy(dx: 2, dy: 2), 11), .down(pill, 0xFFD25A, 0xF09A18))
            d.text(title, pill, Typeface(.humanist, 16), 0x1A1208, .centre)
        } else if now.page == .playing, now.track != nil {
            d.fill(all, sky)
            head(now.place.flatMap { place in now.count.map { "\(place) of \($0)" } } ?? "Now Playing")
            d.fill(CGRect(57, 33, 126, 126), .white(0.8))
            d.cover(CGRect(60, 36, 120, 120))
            d.text(now.track?.title ?? "", CGRect(8, 166, 226, 32), Typeface(.humanist, 25), deep, .leading, .slide)
            d.text(now.track?.artist ?? "", CGRect(8, 197, 226, 25), Typeface(.humanist, 19), deep, .leading, .slide)
            d.text(now.track?.album ?? "", CGRect(8, 221, 226, 22), Typeface(.humanist, 15), deep.faded(0.8), .leading, .slide)
            bar(254)
            d.text(now.played, CGRect(12, 268, 90, 20), Typeface(.humanist, 14), deep)
            d.text(now.left, CGRect(138, 268, 90, 20), Typeface(.humanist, 14), deep, .trailing)
        } else if now.page == .radio, let radio = now.radio {
            // Internet radio had no frequencies: the station, its song, and nothing to wind forward.
            d.fill(all, sky)
            head(radio.isSeeking ? "Searching" : radio.isMuted ? "Paused" : radio.artist == "Tuning in…" ? "Connecting" : "On Air")
            d.fill(CGRect(57, 33, 126, 126), .white(0.8))
            if radio.isMuted || now.track == nil || radio.artist.isEmpty || radio.artist == "Tuning in…" {
                let art = CGRect(60, 36, 120, 120)
                d.fill(art, .slant(art, 0x8FE0FA, 0x2FA4EC, 0x1E5AA8))
                d.fill(Icon.radio.forms(art.insetBy(dx: 26, dy: 26)), .white(0.92))
            } else { d.cover(CGRect(60, 36, 120, 120)) }
            d.text(radio.station ?? "No station", CGRect(8, 166, 226, 32), Typeface(.humanist, 25), deep, .leading, .slide)
            d.text(radio.title == radio.station ?? "No station" ? "" : radio.title, CGRect(8, 197, 226, 25), Typeface(.humanist, 19), deep, .leading, .slide)
            d.text(radio.artist, CGRect(8, 221, 226, 22), Typeface(.humanist, 15), deep.faded(0.8), .leading, .slide)
            if now.volume != nil { bar(258) } else if let preset = radio.preset {
                d.text("\(preset) of \(radio.presets.count)", CGRect(8, 252, 224, 22), Typeface(.humanist, 15), deep.faded(0.8), .leading)
            }
        } else {
            d.fill(all, .white())
            let r = CGRect(0, 0, 240, 28)
            d.fill(r, .down(r, 0xE4E8EB, 0xBAC2C8))
            d.text(now.page == .playing ? "My Music" : now.title, r, Typeface(.humanist, 16), 0x16202A, .centre)
            if let message = now.message ?? (now.page == .playing ? "Nothing playing" : nil) { d.text(message, CGRect(16, 80, 208, 120), Typeface(.humanist, 17), 0x16202A, .centre, .wrap) }
            for (line, entry) in now.window(6).enumerated() where now.message == nil {
                let r = CGRect(0, 28 + Double(line) * 45, 240, 45)
                if entry.isSelected { d.fill(r, .down(r, 0x2F86DC, 0x1A64B8)) }
                let ink: Tint = entry.isSelected ? .white() : 0x16202A, square = CGRect(6, r.minY + 6, 33, 33)
                let hasPicture = now.page == .list
                if hasPicture {
                    d.fill(square, 0x9AA2A9)
                    if let art = entry.row.art { d.steps.append(.image(art, square)) } else { d.fill(Sign.note(square.insetBy(dx: 9, dy: 8)), .white(0.85)) }
                }
                let left = hasPicture ? 48.0 : 12, value = entry.row.value.isEmpty ? 0.0 : 90
                let hasDetail = !entry.row.detail.isEmpty
                d.text(entry.row.title, CGRect(left, r.minY + (hasDetail ? 3 : 0), 224 - left - value, hasDetail ? 22 : 45), Typeface(.humanist, 17), ink, .leading, entry.isSelected ? .slide : .cut)
                if hasDetail { d.text(entry.row.detail, CGRect(left, r.minY + 23, 224 - left, 18), Typeface(.humanist, 13), ink.faded(0.7)) }
                if value > 0 { d.text(entry.row.value, CGRect(136, r.minY, 92, 45), Typeface(.humanist, 16), ink, .trailing) }
                if entry.row.isCurrent { d.fill(Sign.play(CGRect(224, r.midY - 6, 9, 12)), ink) }
                d.fill(CGRect(0, r.maxY - 1, 240, 1), 0xD9DDE0)
            }
        }
        // What the two keys under the display do, with the battery and the radio waves between.
        if now.page != .home || now.message != nil {
            let foot = CGRect(0, 298, 240, 22)
            d.fill(foot, .down(foot, 0xC9D0D5, 0x96A1A9))
            for (words, r, side) in [("Options", CGRect(0, 298, 84, 22), Drawing.Side.centre), ("Back", CGRect(156, 298, 84, 22), .centre)] {
                d.fill(.box(r, side == .centre && r.minX == 0 ? 0 : 10, r.minX == 0 ? 10 : 0, 0, 0), 0x5E6A73)
                d.text(words, r, Typeface(.humanist, 14), .white(), side)
            }
            d.stroke(.rect(CGRect(98, 304, 18, 10)), 0x2A343C, 1.2)
            d.fill(CGRect(116, 307, 2, 4), 0x2A343C)
            d.fill(CGRect(99.5, 305.5, 15 * now.battery, 7), 0x2A343C)
            for i in 0..<4 { d.fill(CGRect(124 + Double(i) * 5, 313 - Double(i + 1) * 2.6, 3.4, Double(i + 1) * 2.6), 0x2A343C) }
        }
        if let place = now.racing { d.badge("\(place)", in: all, Typeface(.humanist, 26)) }
        if let notice = now.notice { d.banner(notice, in: CGRect(0, 0, 240, 298), Typeface(.humanist, 14)) }
        var picture = Picture()
        picture.drawing = d
        return picture
    }.with {
        $0.hidesNowPlaying = true
        $0.wrapsHome = true
        $0.showsVolume = true
        $0.tuner = Tuner(title: "Internet Radio", list: "Internet Radio", listsFirst: true)
    }
}

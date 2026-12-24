import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

/// The software of the iPods with a click wheel.
extension Firmware {
    /// The sleep timer sat under Clock at first, and with the alarms from 2007.
    private static func extras(_ clocks: [Entry]) -> Entry {
        Entry("Extras", .menu(clocks + [Entry("Contacts", .empty("No contacts")), Entry("Calendar", .empty("No calendars")), Entry("Notes", .empty("No notes")), Entry("Games", .empty("No games"))]))
    }
    private static let clock = Entry("Clock", .menu([Entry("Date & Time", .clock), Entry("Alarm Clock", .empty("No alarm is set")), Entry("Sleep Timer", .sleepTimer)]))
    private static let clocks = [Entry("Clocks", .clock), Entry("Alarms", .menu([Entry("Create Alarm", .empty("Alarms are in your phone's Clock app")), Entry("Sleep Timer", .sleepTimer)]))]
    private static let volumeLimit = Entry("Volume Limit", .volumeLimit)
    private static func settings(_ more: [Entry] = []) -> Entry {
        Entry("Settings", .menu([Entry("Shuffle", .shuffle), Entry("Repeat", .repeats)] + more + [Entry("Backlight", .backlight), Entry("Clicker", .clicker), Entry("Clickabilly", .app)]))
    }
    private static let sleeves = Entry("Cover Flow", .covers)
    private static let songs: [Entry] = [Entry("Playlists", .playlists), Entry("Artists", .artists), Entry("Albums", .albums), Entry("Songs", .songs)]

    // MARK: One colour

    private static func grey(_ font: PixelFont, width: Int, height: Int, title barHeight: Int, row rowHeight: Int, title: String, home: [Entry], ink: Tint, small: Bool = false) -> Firmware {
        let visible = (height - barHeight) / rowHeight
        return Firmware(title: title, visible: visible, home: home) { now in
            var picture = Picture()
            var lcd = Pixels(width, height, [ink])
            // Title, battery and a line below.
            let textY = (barHeight - 1 - font.ascent) / 2
            if now.isPlaying { lcd.picture("##..... ####... ######. ####### ######. ####... ##.....", small ? 11 : 7, textY + 1) }
            else if now.track != nil { lcd.picture("##.##*7", small ? 11 : 7, textY + 1) }
            if now.isHeld { lcd.lock(small ? 22 : 18, textY + 1) }
            lcd.text(now.title, in: 28, textY, width - 56, font, .centre)
            lcd.frame(width - 24, textY, 19, 10)
            lcd.fill(width - 5, textY + 3, 1, 4)
            if small {
                lcd.fill(width - 22, textY + 2, Int(15 * now.battery + 0.5), 6)
            } else {
                for bar in 0..<max(Int((now.battery * 4).rounded(.up)), 0) { lcd.fill(width - 22 + bar * 4, textY + 2, 3, 6) }
            }
            lcd.fill(0, barHeight - 1, width, 1)

            if now.page == .playing, let track = now.track {
                let x = small ? 9 : 10, w = width - 2 * x
                let y = barHeight + (small ? 4 : 5), step = small ? 17 : 19
                if let place = now.place, let count = now.count { lcd.text("\(place) of \(count)", x, y, font) }
                lcd.modes(now, right: width - x , y + 2)
                for (line, words) in [track.title, track.artist, track.album].prefix(small ? 2 : 3).enumerated() {
                    if lcd.text(words, in: x, y + step * (line + 1) - (small ? 0 : 2), w, font, .centre, slide: now.age) { picture.isMoving = true }
                }
                // The bar shows the volume for a moment after it changes.
                let barY = height - (small ? 32 : 31), timeY = height - (small ? 17 : 17)
                let share = now.volume ?? now.fraction
                lcd.frame(x, barY, w, 9, round: true)
                if now.isScrubbing, now.volume == nil {
                    lcd.fill(x + 2, barY + 4, w - 4, 1)
                    lcd.picture("..#.. .###. ##### .###. ..#..", x + 1 + Int(Double(w - 7) * share), barY + 2)
                } else {
                    lcd.fill(x + 1, barY + 1, Int(Double(w - 2) * share), 7)
                }
                if now.volume != nil {
                    lcd.picture("...# ..## #### #### #### ..## ...#", x, timeY + 1)
                    lcd.picture("...#..#.. ..##...#. ####.#..# ####..#.# ####.#..# ..##...#. ...#..#..", x + w - 9, timeY + 1)
                } else {
                    lcd.text(now.played, x, timeY, font)
                    lcd.text(now.left, in: x + w / 2, timeY, w / 2, font, .trailing)
                }
            } else if let message = now.message ?? (now.page == .playing ? "Nothing playing" : nil) {
                message.wrapped(to: width - 12, font).enumerated().forEach { lcd.text($1, in: 6, barHeight + 12 + $0 * (font.height + 2), width - 12, font, .centre) }
            } else {
                let scrolls = now.rows.count > visible, w = scrolls ? width - 9 : width
                for (line, entry) in now.window(visible).enumerated() {
                    let y = barHeight + line * rowHeight, end = entry.row.opens ? 18 : 8
                    let shown = entry.row.value.isEmpty ? entry.row.title : "\(entry.row.title)"
                    let valueWidth = entry.row.value.isEmpty ? 0 : font.width(entry.row.value) + 6
                    if lcd.text(shown, in: 6, y + (rowHeight - font.ascent) / 2, w - 6 - end - valueWidth, font, slide: entry.isSelected ? now.age : nil) { picture.isMoving = true }
                    if valueWidth > 0 { lcd.text(entry.row.value, in: w - valueWidth - 8, y + (rowHeight - font.ascent) / 2, valueWidth, font, .trailing) }
                    if entry.row.opens { lcd.picture("##... .##.. ..##. ...## ..##. .##.. ##...", w - 12, y + (rowHeight - 7) / 2) }
                    if entry.row.isCurrent { lcd.picture("...#.. ..##.# ####.# ..##.# ...#..", w - 12, y + (rowHeight - 5) / 2) }
                    if entry.isSelected { lcd.invert(0, y, w, rowHeight) }
                }
                if scrolls {
                    let track = height - barHeight - 1, length = max(track * visible / now.rows.count, 6)
                    lcd.frame(width - 8, barHeight - 1, 8, track + 2)
                    lcd.fill(width - 6, barHeight + 1 + (track - 3 - length) * now.top / max(now.rows.count - visible, 1), 4, length)
                }
            }
            if let place = now.racing { lcd.badge("\(place)", font) }
            if let notice = now.notice { lcd.banner(notice, font) }
            picture.drawing.lcd(lcd)
            return picture
        }.with { $0.hidesNowPlaying = true }
    }

    /// 1 to 4 lines of grey-blue dots: the iPods of 2003 and 2004.
    static let podClassicGrey = grey(.menu, width: 160, height: 128, title: 21, row: 18, title: "iPod",
                                     home: [Entry("Playlists", .playlists), Entry("Browse", .menu([Entry("Artists", .artists), Entry("Albums", .albums), Entry("Songs", .songs)])),
                                            extras([clock]), settings(), Entry("Now Playing", .nowPlaying)], ink: 0x20244A)
    static let podPhotoGrey = grey(.menu, width: 160, height: 128, title: 21, row: 18, title: "iPod",
                                   home: [Entry("Music", .menu(songs)), extras([clock]), settings(), Entry("Shuffle Songs", .shuffleSongs), Entry("Now Playing", .nowPlaying)], ink: 0x20244A)
    static let podMini = grey(.mini, width: 138, height: 110, title: 20, row: 18, title: "iPod mini",
                              home: [Entry("Playlists", .playlists), Entry("Browse", .menu([Entry("Artists", .artists), Entry("Albums", .albums), Entry("Songs", .songs)])),
                                     extras([clock]), settings(), Entry("Now Playing", .nowPlaying)], ink: 0x23264C, small: true)

    // MARK: Colour, 2005

    private static func battery(_ d: inout Drawing, _ r: CGRect, _ now: Showing) {
        let shell = CGRect(r.minX, r.minY, r.width - 2.5, r.height)
        d.fill(CGRect(r.maxX - 2.5, r.minY + r.height * 0.28, 2, r.height * 0.44), 0x7A8086)
        d.fill(shell, .down(shell, 0xD8DCDF, 0xFFFFFF))
        let level = CGRect(shell.minX, shell.minY, shell.width * max(now.battery, 0.06), shell.height)
        d.fill(level, now.battery < 0.15 ? .down(level, 0xF08A80, 0xC8281C, 0xE85A4C) : .down(level, 0x8FD07C, 0x3FA32E, 0x7CCB62))
        d.stroke(.rect(shell.insetBy(dx: 0.5, dy: 0.5)), 0x6B7176, 1)
    }

    private static func playSign(_ d: inout Drawing, _ r: CGRect, _ now: Showing) {
        guard now.track != nil else { return }
        if now.isPlaying {
            let form = Sign.play(r)[0]
            d.fill(form, .down(r, 0x8CC8F2, 0x3C93DA))
            d.stroke(form, 0x2F74B4, 0.6)
        } else {
            d.fill(Sign.pause(r.insetBy(dx: 1, dy: 0)), 0x4C9BDD)
        }
    }

    /// The bars made of soft blue stripes.
    private static func stripes(_ d: inout Drawing, _ r: CGRect, _ share: Double) {
        d.fill(r, .down(r, at: [(0, 0xC9CDD0), (0.12, 0xE9ECEE), (0.5, 0xFFFFFF), (0.85, 0xFFFFFF), (1, 0xCDD1D4)]))
        let full = CGRect(r.minX, r.minY, r.width * share, r.height)
        guard full.width > 0.5 else { return }
        d.group(clip: .rect(full)) { d in
            d.fill(full, .down(full, at: [(0, 0x3E8CCB), (0.25, 0x74B6E6), (0.6, 0x3F97DB), (1, 0x86C6EF)]))
            var x = r.minX
            while x < full.maxX { d.fill(CGRect(x, r.minY, 1.4, r.height), .white(0.16)); x += 3 }
        }
    }

    /// `scale` is 1 on the full-size iPods, with 320 by 240 pixels.
    private static func colour(_ width: Double, _ height: Double, bar: Double, row: Double, type size: Double, home: [Entry], scale: Double, playing: @escaping (Showing, inout Drawing) -> Void) -> Firmware {
        let visible = Int((height - bar) / row)
        return Firmware(title: "iPod", visible: visible, home: home) { now in
            var picture = Picture(), d = Drawing()
            let words = Typeface(.humanist, size)
            d.fill(CGRect(0, 0, width, height), .down(CGRect(0, 0, width, height), 0xFDFDFD, 0xF1F2F3))
            let top = CGRect(0, 0, width, bar)
            d.fill(top, .down(top, at: [(0, 0xF4F8FA), (0.45, 0xDCE7ED), (0.55, 0xD2DFE7), (1, 0xBACBD6)]))
            d.fill(CGRect(0, bar - 1, width, 1), 0x8B9DAA)
            playSign(&d, CGRect(5 * scale, bar * 0.24, 12 * scale, bar * 0.48), now)
            battery(&d, CGRect(width - 30 * scale, bar * 0.27, 25 * scale, bar * 0.44), now)
            if now.isHeld { d.fill(Sign.lock(CGRect(22 * scale, bar * 0.2, 10 * scale, bar * 0.54)), 0x4A5056) }
            d.text(now.title, CGRect(34 * scale, 0, width - 68 * scale, bar), words, 0x1A1C1E, .centre)
            let body = CGRect(0, bar, width, height - bar)
            if now.page == .playing, now.track != nil {
                playing(now, &d)
            } else if now.isClock {
                d.clock(now, in: body.insetBy(dx: 6 * scale, dy: 0), Typeface(.humanist, size * 1.1), Typeface(.humanist, size * 0.78), ink: 0x1A1C1E, grey: 0x5E6469)
            } else if let message = now.message ?? (now.page == .playing ? "Nothing is playing" : nil) {
                d.text(message, body.insetBy(dx: 20 * scale, dy: 10 * scale), words, 0x3A3E42, .centre, .wrap)
            } else {
                let scrolls = now.rows.count > visible, w = scrolls ? width - 13 * scale : width
                for (line, entry) in now.window(visible).enumerated() {
                    let r = CGRect(0, bar + Double(line) * row, w, row)
                    if entry.isSelected { d.fill(r, .down(r, at: [(0, 0x5DB2EA), (0.5, 0x3A94DC), (1, 0x2A78C4)])) }
                    let tint: Tint = entry.isSelected ? 0xFFFFFF : 0x1A1C1E
                    let end = entry.row.opens || entry.row.isCurrent ? 22 * scale : 8 * scale
                    let value = breadth(entry.row.value, size)
                    d.text(entry.row.title, CGRect(8 * scale, r.minY, w - 8 * scale - end - value, row), words, tint, .leading, entry.isSelected ? .slide : .cut)
                    if value > 0 { d.text(entry.row.value, CGRect(w - value - 8 * scale, r.minY, value, row), words, tint, .trailing) }
                    if entry.row.isCurrent { d.fill(Sign.speaker(CGRect(w - 20 * scale, r.minY + row * 0.28, 12 * scale, row * 0.44), waves: 2), tint) }
                    else if entry.row.opens { d.fill(Sign.chevron(CGRect(w - 15 * scale, r.minY + row * 0.28, 7 * scale, row * 0.44), 2.6 * scale), tint) }
                }
                if scrolls {
                    let track = CGRect(w, bar, width - w, height - bar)
                    d.fill(track, .across(track, 0xB9C0C6, 0xF2F4F5, 0xFFFFFF))
                    let length = max(track.height * Double(visible) / Double(now.rows.count), 14)
                    let knob = CGRect(w + 1, bar + (track.height - length) * Double(now.top) / Double(max(now.rows.count - visible, 1)), track.width - 1, length)
                    d.fill(knob, .across(knob, 0x86C6EF, 0x3F97DB, 0x74B6E6))
                }
            }
            if let place = now.racing { d.badge("\(place)", in: body, Typeface(.humanist, size * 2)) }
            if let notice = now.notice { d.banner(notice, in: body, Typeface(.humanist, size * 0.85)) }
            picture.drawing = d
            return picture
        }.with { $0.hidesNowPlaying = true }
    }

    static let podColour = colour(320, 240, bar: 25, row: 24, type: 18.5,
                                  home: [Entry("Music", .menu(songs)), Entry("Photos", .empty("No photos")), Entry("Videos", .empty("No videos")), extras([clock]), settings([volumeLimit]),
                                         Entry("Shuffle Songs", .shuffleSongs), Entry("Now Playing", .nowPlaying)], scale: 1) { now, d in
        let words = Typeface(.humanist, 18.5), ink: Tint = 0x1A1C1E
        if let place = now.place, let count = now.count { d.text("\(place) of \(count)", CGRect(16, 33, 200, 24), words, ink) }
        d.modes(now, CGRect(284, 38, 20, 14), 0x4C9BDD)
        d.cover(CGRect(16, 66, 100, 100))
        for (line, name) in [now.track?.title, now.track?.artist, now.track?.album].enumerated() {
            d.text(name ?? "", CGRect(132, 73 + Double(line) * 29, 176, 26), words, ink, .leading, .slide)
        }
        let bar = CGRect(16, 182, 288, 15)
        if let volume = now.volume {
            stripes(&d, CGRect(42, 182, 234, 15), volume)
            d.fill(Sign.speaker(CGRect(18, 181, 18, 16), waves: 0), 0x6B7176)
            d.fill(Sign.speaker(CGRect(283, 181, 20, 16), waves: 3), 0x6B7176)
        } else {
            stripes(&d, bar, now.fraction)
            if now.isScrubbing { d.diamond(at: bar.minX + bar.width * now.fraction, bar.midY, 9) }
            d.text(now.played, CGRect(16, 204, 100, 26), words, ink)
            d.text(now.left, CGRect(204, 204, 100, 26), words, ink, .trailing)
        }
    }

    static let podSmallColour = colour(176, 132, bar: 20, row: 18.6, type: 14,
                                       home: [Entry("Music", .menu(songs)), Entry("Photos", .empty("No photos")), extras([clock]), settings([volumeLimit]), Entry("Shuffle Songs", .shuffleSongs),
                                              Entry("Now Playing", .nowPlaying)], scale: 0.72) { now, d in
        let words = Typeface(.humanist, 13.5), ink: Tint = 0x1A1C1E
        if let place = now.place, let count = now.count { d.text("\(place) of \(count)", CGRect(8, 22, 110, 16), words, ink) }
        d.modes(now, CGRect(153, 25, 14, 10), 0x4C9BDD)
        d.cover(CGRect(8, 41, 50, 50))
        for (line, name) in [now.track?.title, now.track?.artist, now.track?.album].enumerated() {
            d.text(name ?? "", CGRect(64, 40 + Double(line) * 17, 106, 17), words, ink, .leading, .slide)
        }
        let bar = CGRect(8, 98, 160, 10)
        if let volume = now.volume {
            stripes(&d, CGRect(26, 98, 122, 10), volume)
            d.fill(Sign.speaker(CGRect(10, 97, 12, 12), waves: 0), 0x6B7176)
            d.fill(Sign.speaker(CGRect(153, 97, 14, 12), waves: 3), 0x6B7176)
        } else {
            stripes(&d, bar, now.fraction)
            if now.isScrubbing { d.diamond(at: bar.minX + bar.width * now.fraction, bar.midY, 6.5) }
            d.text(now.played, CGRect(8, 111, 70, 17), words, ink)
            d.text(now.left, CGRect(98, 111, 70, 17), words, ink, .trailing)
        }
    }

    // MARK: Split screen, 2007

    private static func greyBar(_ d: inout Drawing, _ r: CGRect) {
        d.fill(r, .down(r, at: [(0, 0xEDEEEF), (0.5, 0xCFD1D3), (1, 0xA9ACAF)]))
        d.fill(CGRect(r.minX, r.maxY - 1, r.width, 1), 0x8A8D90)
    }
    private static let highlight: [(Double, Tint)] = [(0, 0x63B4E4), (0.5, 0x3C93D2), (1, 0x2E78BC)]

    /// How wide a setting's value gets.
    private static func breadth(_ value: String, _ size: Double) -> Double { value.isEmpty ? 0 : Double(value.count) * size * 0.52 + (value.hasSuffix("%") ? size * 0.5 : 0) + 6 }

    private static func isFlowing(_ now: Showing) -> Bool { now.isCovers && abs((now.flow ?? Double(now.selection)) - Double(now.selection)) > 0.004 }

    /// Album sleeves on a shiny floor, the chosen one facing you. Measured from the picture in Apple's guide.
    private static func sleeves(_ d: inout Drawing, _ now: Showing) {
        let flow = now.flow ?? Double(now.selection), middle = Int(flow.rounded())
        let near = now.rows.indices.filter { abs($0 - middle) <= 5 }.sorted { abs(Double($0) - flow) > abs(Double($1) - flow) }
        func place(_ index: Int) -> (CGRect, Double) {
            let away = Double(index) - flow, turn = min(abs(away), 1), out = turn * 83 + max(abs(away) - 1, 0) * 28
            let box = CGRect(at: 160 + (away < 0 ? -out : out), 105, 128 - 84 * turn, 128 + 6 * turn)
            return (box, (away < 0 ? 0.27 : -0.27) * turn)
        }
        for index in near {
            let (box, lean) = place(index), row = now.rows[index]
            d.turned(0, about: CGPoint(x: box.midX, y: box.maxY - box.height * abs(lean) / 2), scale: (1, -1)) { $0.steps.append(.image(row.art, box, lean: lean, name: row.title)) }
        }
        let floor = CGRect(0, 140, 320, 100)
        d.fill(floor, .down(floor, at: [(0, .white(0.62)), (0.62, .white(1)), (1, .white(1))]))
        for index in near {
            let (box, lean) = place(index), row = now.rows[index]
            d.steps.append(.image(row.art, box, lean: lean, name: row.title))
        }
        guard now.rows.indices.contains(now.selection) else { return }
        let row = now.rows[now.selection]
        d.text(row.title, CGRect(20, 190, 280, 20), Typeface(.helveticaBold, 15.5), 0x141414, .centre, .slide)
        d.text(row.detail, CGRect(20, 209, 280, 18), Typeface(.helvetica, 14.5), 0x141414, .centre, .slide)
    }

    static let podSplit = Firmware(title: "iPod", visible: 8,
                                   home: [Entry("Music", .menu([sleeves] + songs)), Entry("Videos", .empty("No videos")), Entry("Photos", .empty("No photos")), Entry("Podcasts", .empty("No podcasts")),
                                          extras(clocks), settings([volumeLimit]), Entry("Shuffle Songs", .shuffleSongs), Entry("Now Playing", .nowPlaying)]) { now in
        var d = Drawing()
        let words = Typeface(.helveticaBold, 15.5), small = Typeface(.helveticaBold, 13.5), ink: Tint = 0x141414
        d.fill(CGRect(0, 0, 320, 240), 0xFFFFFF)
        let isMenu = (now.page == .home || now.page == .menu) && !now.isClock
        let w = isMenu ? 160.0 : 320.0
        if now.page == .playing, now.track != nil {
            // The cover stands at a slight angle on a shiny floor.
            d.cover(CGRect(14, 40, 138, 138), lean: 0.09)
            d.group(alpha: 0.26) { d in
                d.turned(0, about: CGPoint(x: 83, y: 179.5), scale: (1, -1)) { $0.cover(CGRect(14, 40, 138, 138), lean: 0.09) }
            }
            let floor = CGRect(0, 179, 166, 40)
            d.fill(floor, .down(floor, .white(0.25), .white(1)))
            d.fill(CGRect(0, 218, 320, 22), 0xFFFFFF)
            let x = 166.0
            d.text(now.track?.title ?? "", CGRect(x, 48, 146, 20), words, ink, .leading, .slide)
            d.text(now.track?.artist ?? "", CGRect(x, 70, 146, 18), Typeface(.helvetica, 14), 0x5E6063, .leading, .slide)
            d.text(now.track?.album ?? "", CGRect(x, 89, 146, 18), Typeface(.helvetica, 14), 0x5E6063, .leading, .slide)
            if let place = now.place, let count = now.count { d.text("\(place) of \(count)", CGRect(x, 128, 146, 18), Typeface(.helvetica, 14), 0x5E6063) }
            d.modes(now, CGRect(292, 27, 18, 12), 0x4C9BDD)
            let bar = now.volume == nil ? CGRect(52, 217, 212, 12) : CGRect(38, 217, 244, 12)
            d.fill(.round(bar, 2), .down(bar, 0xC4C7CA, 0xF4F5F6))
            let share = CGRect(bar.minX, bar.minY, bar.width * (now.volume ?? now.fraction), bar.height)
            if share.width > 1 { d.fill(share, .down(share, at: [(0, 0x9FD3F2), (0.48, 0x57A9E0), (0.52, 0x3B93D4), (1, 0x7CC3EE)])) }
            d.stroke(.round(bar, 2), 0x9A9DA0, 0.8)
            if now.volume != nil {
                d.fill(Sign.speaker(CGRect(18, 216, 14, 14), waves: 0), 0x6B7176)
                d.fill(Sign.speaker(CGRect(290, 216, 16, 14), waves: 3), 0x6B7176)
            } else {
                if now.isScrubbing { d.diamond(at: bar.minX + bar.width * now.fraction, bar.midY, 8) }
                d.text(now.played, CGRect(4, 213, 44, 20), small, ink, .trailing)
                d.text(now.left, CGRect(268, 213, 48, 20), small, ink)
            }
        } else if now.isCovers, now.message == nil {
            sleeves(&d, now)
        } else if now.isClock {
            d.clock(now, in: CGRect(6, 24, 308, 200), Typeface(.helveticaBold, 19), Typeface(.helvetica, 14), ink: ink, grey: 0x5E6063)
        } else if let message = now.message ?? (now.page == .playing ? "Nothing is playing" : nil) {
            d.text(message, CGRect(10, 40, w - 20, 150), words, 0x55585B, .centre, .wrap)
        } else {
            let row = isMenu ? 25.0 : 27.0, visible = 8, scrolls = now.rows.count > visible
            let end = scrolls ? w - 10 : w
            for (line, entry) in now.window(visible).enumerated() {
                let r = CGRect(0, 20 + Double(line) * row, end, isMenu ? 23 : row)
                if entry.isSelected { d.fill(r, .down(r, at: highlight)) }
                let tint: Tint = entry.isSelected ? 0xFFFFFF : ink
                let room = entry.row.opens || entry.row.isCurrent ? 20.0 : 6
                let value = breadth(entry.row.value, 13.5)
                d.text(entry.row.title, CGRect(6, r.minY, end - 6 - room - value, r.height), words, tint, .leading, entry.isSelected ? .slide : .cut)
                if value > 0 { d.text(entry.row.value, CGRect(end - value - 6, r.minY, value, r.height), Typeface(.helvetica, 13.5), tint, .trailing) }
                if entry.row.isCurrent { d.fill(Sign.speaker(CGRect(end - 18, r.midY - 5, 12, 10), waves: 2), tint) }
                else if entry.row.opens, entry.isSelected || !isMenu { d.fill(Sign.chevron(CGRect(end - 14, r.midY - 5.5, 7, 11), 2.8), tint) }
            }
            if scrolls {
                let track = CGRect(end, 20, 10, 220), length = max(220 * Double(visible) / Double(now.rows.count), 16)
                d.fill(track, .across(track, 0xD3D6D9, 0xF6F7F8))
                let knob = CGRect(end + 1, 20 + (220 - length) * Double(now.top) / Double(max(now.rows.count - visible, 1)), 8, length)
                d.fill(.round(knob, 4), .across(knob, 0x8CCBF0, 0x3F97DB))
            }
        }
        if isMenu {
            // Covers drift past on the right.
            let side = CGRect(160, 0, 160, 240)
            d.group(clip: .rect(side)) { d in
                d.fill(side, .down(side, 0x3A3F45, 0x15181B))
                if now.track != nil { d.cover(CGRect(150 - sin(now.age / 9) * 26, -8 - cos(now.age / 11) * 6, 256, 256)) }
                else { d.fill(Sign.note(CGRect(205, 80, 70, 80)), .white(0.18)) }
                let edge = CGRect(160, 0, 14, 240)
                d.fill(edge, .across(edge, .black(0.45), .black(0)))
            }
        }
        let top = CGRect(0, 0, w, 20)
        greyBar(&d, top)
        d.text(now.title, isMenu ? CGRect(6, 0, w - 60, 20) : CGRect(60, 0, 200, 20), Typeface(.helveticaBold, 14), ink, isMenu ? .leading : .centre)
        playSign(&d, CGRect(w - 46, 4, 10, 11), now)
        if now.isHeld { d.fill(Sign.lock(CGRect(w - 60, 3.5, 9, 12)), 0x3E4246) }
        battery(&d, CGRect(w - 30, 4.5, 26, 11), now)
        if let place = now.racing { d.badge("\(place)", in: CGRect(0, 20, w, 220), Typeface(.helveticaBold, 34)) }
        if let notice = now.notice { d.banner(notice, in: CGRect(0, 20, 320, 220), small) }
        return Picture(drawing: d, isMoving: isMenu && now.track != nil || isFlowing(now))
    }.with { $0.hidesNowPlaying = true }

    // MARK: Tall, 2008

    static let podTall = Firmware(title: "iPod", visible: 9,
                                  home: [Entry("Music", .menu([sleeves] + songs)), Entry("Videos", .empty("No videos")), Entry("Photos", .empty("No photos")), Entry("Podcasts", .empty("No podcasts")),
                                         extras(clocks), settings([volumeLimit]), Entry("Shuffle Songs", .shuffleSongs), Entry("Now Playing", .nowPlaying)], screen: { now in
        var d = Drawing()
        let words = Typeface(.helveticaBold, 19), ink: Tint = 0x141414
        d.fill(CGRect(0, 0, 240, 320), 0xFFFFFF)
        if now.isCovers, now.message == nil {
            // This one is held sideways for it.
            d.turned(90, about: CGPoint(x: 120, y: 120)) { d in
                sleeves(&d, now)
                greyBar(&d, CGRect(0, 0, 320, 20))
                d.text(now.title, CGRect(60, 0, 200, 20), Typeface(.helveticaBold, 14), ink, .centre)
                playSign(&d, CGRect(274, 4, 10, 11), now)
                battery(&d, CGRect(290, 4.5, 26, 11), now)
                if let notice = now.notice { d.banner(notice, in: CGRect(0, 20, 320, 220), Typeface(.helveticaBold, 13.5)) }
            }
            return Picture(drawing: d, isMoving: isFlowing(now))
        }
        if now.page == .playing, now.track != nil {
            d.fill(CGRect(0, 0, 240, 320), 0x000000)
            d.cover(CGRect(0, 20, 240, 240))
            let panel = CGRect(0, 254, 240, 66)
            d.fill(panel, .down(panel, at: [(0, .black(0.55)), (0.2, .black(0.86)), (1, .black(0.95))]))
            d.text(now.track?.title ?? "", CGRect(8, 258, 224, 20), Typeface(.helveticaBold, 16), 0xFFFFFF, .centre, .slide)
            d.text(now.track?.artist ?? "", CGRect(8, 277, 224, 17), Typeface(.helvetica, 13), 0xD6D8DA, .centre, .slide)
            let bar = now.volume == nil ? CGRect(48, 300, 144, 8) : CGRect(34, 300, 172, 8)
            d.fill(bar, .down(bar, 0x4A4D50, 0xF0F1F2, 0xFFFFFF))
            let share = CGRect(bar.minX, bar.minY, bar.width * (now.volume ?? now.fraction), bar.height)
            d.fill(share, .down(share, 0xA9D8F5, 0x4FA6E2, 0x86C9F1))
            if now.volume != nil {
                d.fill(Sign.speaker(CGRect(16, 298, 12, 12), waves: 0), 0xE6E8EA)
                d.fill(Sign.speaker(CGRect(212, 298, 14, 12), waves: 3), 0xE6E8EA)
            } else {
                if now.isScrubbing { d.diamond(at: bar.minX + bar.width * now.fraction, bar.midY, 7) }
                d.text(now.played, CGRect(4, 295, 40, 18), Typeface(.helveticaBold, 12), 0xFFFFFF, .trailing)
                d.text(now.left, CGRect(196, 295, 42, 18), Typeface(.helveticaBold, 12), 0xFFFFFF)
            }
            let top = CGRect(0, 0, 240, 20)
            d.fill(top, .down(top, 0x5A5D60, 0x1C1E20))
            d.text(now.title, CGRect(50, 0, 140, 20), Typeface(.helveticaBold, 13), 0xF2F3F4, .centre)
            d.modes(now, CGRect(now.shuffle && now.repeatMode != .off ? 28 : 7, 5, 15, 10), 0xD9DBDD)
        } else {
            // Covers fill the space under a short menu.
            let isMenu = now.page == .home || now.page == .menu
            if now.isClock {
                d.clock(now, in: CGRect(10, 24, 220, 286), Typeface(.helveticaBold, 22), Typeface(.helvetica, 16), ink: ink, grey: 0x5E6063)
            } else if let message = now.message ?? (now.page == .playing ? "Nothing is playing" : nil) {
                d.text(message, CGRect(14, 60, 212, 180), words, 0x55585B, .centre, .wrap)
            } else {
                let row = isMenu ? 32.0 : 33.0, visible = 9, scrolls = now.rows.count > visible, end = scrolls ? 230.0 : 240
                for (line, entry) in now.window(visible).enumerated() {
                    let r = CGRect(0, 20 + Double(line) * row, end, row)
                    if entry.isSelected { d.fill(r, .down(r, at: highlight)) }
                    let tint: Tint = entry.isSelected ? 0xFFFFFF : ink
                    let room = entry.row.opens || entry.row.isCurrent ? 26.0 : 8, value = breadth(entry.row.value, 16)
                    d.text(entry.row.title, CGRect(8, r.minY, end - 8 - room - value, row), words, tint, .leading, entry.isSelected ? .slide : .cut)
                    if value > 0 { d.text(entry.row.value, CGRect(end - value - 8, r.minY, value, row), Typeface(.helvetica, 16), tint, .trailing) }
                    if entry.row.isCurrent { d.fill(Sign.speaker(CGRect(end - 22, r.midY - 6, 15, 12), waves: 2), tint) }
                    else if entry.row.opens { d.fill(Sign.chevron(CGRect(end - 17, r.midY - 7, 9, 14), 3.4), entry.isSelected ? 0xFFFFFF : 0x8A8D90) }
                }
                if scrolls {
                    let track = CGRect(end, 20, 10, 300), length = max(300 * Double(visible) / Double(now.rows.count), 18)
                    d.fill(track, .across(track, 0xD3D6D9, 0xF6F7F8))
                    let knob = CGRect(end + 1, 20 + (300 - length) * Double(now.top) / Double(max(now.rows.count - visible, 1)), 8, length)
                    d.fill(.round(knob, 4), .across(knob, 0x8CCBF0, 0x3F97DB))
                }
                let below = 20 + Double(now.rows.count) * row
                if isMenu, below < 260, now.track != nil {
                    let strip = CGRect(0, below, 240, 320 - below)
                    d.group(clip: .rect(strip)) { $0.cover(CGRect(0, below - (240 - strip.height) / 2, 240, 240)) }
                }
            }
            greyBar(&d, CGRect(0, 0, 240, 20))
            d.text(now.title, CGRect(50, 0, 140, 20), Typeface(.helveticaBold, 14), ink, .centre)
        }
        playSign(&d, CGRect(194, 4.5, 10, 11), now)
        if now.isHeld { d.fill(Sign.lock(CGRect(179, 4, 9, 12)), now.page == .playing && now.track != nil ? 0xE6E8EA : 0x3E4246) }
        battery(&d, CGRect(209, 4.5, 26, 11), now)
        if let place = now.racing { d.badge("\(place)", in: CGRect(0, 20, 240, 300), Typeface(.helveticaBold, 40)) }
        if let notice = now.notice { d.banner(notice, in: CGRect(0, 20, 240, 300), Typeface(.helveticaBold, 14)) }
        return Picture(drawing: d)
    }, visibleHome: 9).with { $0.hidesNowPlaying = true }
}

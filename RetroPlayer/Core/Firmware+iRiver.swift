import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

/// The software of three iriver players.
extension Firmware {
    // MARK: H10, 2005

    private struct Scene { var name: String; var icon: Icon; var top, bottom: Tint }

    private static func scene(_ title: String) -> Scene {
        switch title {
        case "FM Radio": Scene(name: "FM RADIO", icon: .radio, top: 0x9AD08A, bottom: 0x1F6B4A)
        case "Recordings": Scene(name: "RECORD", icon: .voice, top: 0xF2B08A, bottom: 0x8E2F2B)
        case "Photo": Scene(name: "PHOTO", icon: .photos, top: 0xF3D78A, bottom: 0xA9681C)
        case "Text": Scene(name: "TEXT", icon: .notes, top: 0xD9C7F0, bottom: 0x5B4390)
        case "Browser": Scene(name: "BROWSER", icon: .folder, top: 0xBFE3E0, bottom: 0x23707A)
        case "Settings": Scene(name: "SETTING", icon: .settings, top: 0xD5DAE0, bottom: 0x4A5562)
        default: Scene(name: "MUSIC", icon: .music, top: 0xC4E2F8, bottom: 0x1E5C9E)
        }
    }

    /// A picture that fades into rings of light, with the name standing on its side.
    private static func poster(_ d: inout Drawing, _ scene: Scene) {
        let all = CGRect(0, 0, 128, 128)
        d.fill(all, .slant(all, scene.top.lighter(0.5), scene.top, scene.bottom))
        d.stroke(.circle(30, 112, 58), .white(0.22), 5)
        d.stroke(.circle(84, 24, 46), .white(0.18), 3)
        d.stroke(.oval(CGRect(18, 84, 96, 38)), .white(0.3), 6)
        for (r, strength) in [(CGRect(50, 6, 54, 58), 0.42), (CGRect(28, 66, 42, 44), 0.34)] {
            d.fill(scene.icon.forms(r), scene.bottom.darker(0.25).faded(strength))
            d.fill(scene.icon.forms(r.offsetBy(dx: -1, dy: -1)), .white(0.22))
        }
        let size = min(34, 128 / Double(scene.name.count) * 1.5)
        d.turned(90, about: CGPoint(x: 110, y: 64)) { d in
            let line = CGRect(at: 110, 64, 136, 40)
            d.text(scene.name, line.offsetBy(dx: 1.4, dy: -1.2), Typeface(.helveticaBold, size), .black(0.35), .centre)
            d.text(scene.name, line, Typeface(.helveticaBold, size), .white(0.94), .centre)
        }
    }

    private static func h10Battery(_ d: inout Drawing, _ x: Double, _ y: Double, _ now: Showing, _ ink: Tint) {
        d.stroke(.round(CGRect(x, y, 17, 8), 2), ink, 1.2)
        d.fill(CGRect(x - 2, y + 2.5, 2, 3), ink)
        for bar in 0..<3 where now.battery > Double(bar) * 0.3 + 0.04 { d.fill(CGRect(x + 12 - Double(bar) * 4.2, y + 2, 3, 4), ink) }
    }

    static let h10 = Firmware(title: "", visible: 7, home: [
        Entry("Music", .menu([Entry("Artists", .artists), Entry("Albums", .albums), Entry("Genres", .empty("No genres")), Entry("Titles", .songs), Entry("Playlists", .playlists)]), .music),
        Entry("FM Radio", .radio, .radio), Entry("Recordings", .empty("No recordings"), .voice), Entry("Photo", .empty("No photos"), .photos),
        Entry("Text", .empty("No text files"), .notes), Entry("Browser", .menu([Entry("Now Playing", .nowPlaying), Entry("Shuffle All", .shuffleSongs)]), .folder),
        Entry("Settings", .menu([Entry("Shuffle", .shuffle), Entry("Repeat", .repeats), Entry("Key Tone", .clicker), Entry("Backlight", .backlight), Entry("Clickabilly", .app)]), .settings),
    ], screen: { now in
        var d = Drawing()
        let all = CGRect(0, 0, 128, 128), words = Typeface(.round, 12.4)
        if now.page == .home, now.message == nil {
            let row = now.rows[min(now.selection, now.rows.count - 1)]
            poster(&d, scene(row.title))
            for (line, entry) in now.window(7).enumerated() {
                let r = CGRect(3, 4 + Double(line) * 17.7, 11, 11)
                if entry.isSelected { d.fill(.round(r.insetBy(dx: -1.5, dy: -1.5), 1.5), 0x10202E) }
                d.fill((entry.row.icon ?? .music).forms(r), entry.isSelected ? .white() : Tint(0x1B2B3A, 0.62))
                if entry.isSelected {
                    // Dots lead to the name.
                    for dot in 0..<22 { d.fill(CGRect(17 + Double(dot) * 3.3, r.midY - 0.9, 1.8, 1.8), .white()) }
                    d.fill(Sign.play(CGRect(89, r.midY - 4, 5, 8)), .white())
                }
            }
        } else if now.page == .menu, now.message == nil {
            poster(&d, scene(now.title))
            for (line, entry) in now.window(6).enumerated() {
                let r = CGRect(0, 19 + Double(line) * 17.8, 128, 17.8)
                if entry.isSelected {
                    d.fill(r, .across(r, at: [(0, 0x2B3440), (0.55, Tint(0x2B3440, 0.75)), (1, Tint(0x2B3440, 0))]))
                    d.fill(CGRect(0, r.minY, 128, 1), .across(r, .white(0.4), .white(0)))
                }
                let ink: Tint = entry.isSelected ? .white() : 0x14202C
                d.text(entry.row.title, CGRect(4, r.minY, 78, r.height), Typeface(.round, 13), ink)
                d.text(short(entry.row.value), CGRect(54, r.minY, 42, r.height), Typeface(.roundBold, 11), entry.isSelected ? .white() : 0x14202C, .trailing)
            }
        } else if now.page == .playing, let track = now.track {
            d.fill(all, .down(all, 0x9FB4C8, 0x61788F, 0x7B92A8))
            d.stroke(.circle(20, 20, 60), .white(0.1), 5)
            d.stroke(.circle(120, 110, 50), .white(0.1), 7)
            d.text(now.clock, CGRect(5, 2, 70, 15), Typeface(.roundBold, 11.5), 0x0E1822)
            h10Battery(&d, 104, 5, now, 0x0E1822)
            // A raised card with the names.
            let card = CGRect(4, 21, 120, 48)
            d.group(blur: 1.4) { $0.fill(.round(card.offsetBy(dx: 1, dy: 2), 2), .black(0.45)) }
            d.fill(.round(card, 2), .down(card, 0xF4F7FA, 0xC9D5E0))
            d.stroke(.round(card, 2), .white(0.8), 0.8)
            d.text(track.artist, CGRect(8, 27, 112, 17), words, 0x14202C, .centre, .slide)
            d.text(track.title, CGRect(8, 45, 112, 17), words, 0x14202C, .centre, .slide)
            if let volume = now.volume {
                // A dial with the number in the middle.
                let x = 64.0, y = 99.0
                d.group(blur: 1.5) { $0.fill(.circle(x + 1, y + 1.5, 24), .black(0.45)) }
                d.fill(.circle(x, y, 24), .slant(CGRect(at: x, y, 48, 48), 0xF6F8FA, 0xA9B8C6))
                for tick in 0...40 {
                    let share = Double(tick) / 40, a = (135 + share * 270) * .pi / 180, isOn = share <= volume
                    d.stroke(.path([.move(CGPoint(x: x + cos(a) * 17.5, y: y + sin(a) * 17.5)), .line(CGPoint(x: x + cos(a) * 22, y: y + sin(a) * 22))]), isOn ? 0x1E62B0 : Tint(0x51606E, 0.4), 1.5)
                }
                d.fill(.circle(x, y, 15.5), .slant(CGRect(at: x, y, 31, 31), 0x4E6276, 0x8DA0B2))
                d.text("\(Int(volume * 40 + 0.5))", CGRect(at: x, y, 31, 18), Typeface(.roundBold, 14), .white(), .centre)
            } else {
                let ink: Tint = 0xF5F8FB
                if let place = now.place, let count = now.count { d.text(String(format: "%03d", place) + "|" + String(format: "%03d", count), CGRect(6, 76, 60, 12), Typeface(.roundBold, 9.5), 0x0E1822) }
                let badge = CGRect(82, 78, 18, 8.5)
                d.fill(.round(badge, 2.5), 0x14202C)
                d.text("MP3", badge, Typeface(.roundBold, 6.8), .white(), .centre)
                if now.repeatMode != .off { d.fill(now.repeatMode == .one ? Sign.loopOnce(CGRect(102, 79, 11, 7)) : Sign.loop(CGRect(103, 79, 9, 7)), 0x14202C) }
                if now.shuffle { d.fill(Sign.shuffle(CGRect(114, 79, 10, 7)), 0x14202C) }
                let bar = CGRect(5, 90, 118, 11)
                d.fill(.round(bar, 2.5), .down(bar, 0x3F5264, 0x8699AB))
                d.stroke(.round(bar, 2.5), .down(bar, .black(0.4), .white(0.5)), 1)
                let full = CGRect(7, 92, max(114 * now.fraction, 4), 7)
                d.fill(.round(full, 2), .down(full, 0xFFFFFF, 0xA7BACB))
                if now.isScrubbing { d.fill(.round(CGRect(at: 7 + 114 * now.fraction, 95.5, 4, 15), 1.5), .down(bar, 0xFFFFFF, 0x9FB3C5)) }
                d.fill(now.isPlaying ? Sign.play(CGRect(43, 107, 5, 8)) : Sign.pause(CGRect(42, 107, 6, 8)), 0x0E1822)
                d.text(Showing.time(now.elapsed, digits: 2) + "|" + Showing.time(now.duration, digits: 2), CGRect(50, 104, 73, 14), Typeface(.roundBold, 11.5), ink, .trailing)
            }
        } else {
            let head = CGRect(0, 0, 128, 19)
            d.fill(all, .down(all, 0x6F859A, 0x8A9FB3))
            d.fill(head, .down(head, 0x5A7086, 0x7D93A8))
            d.text(now.page == .playing ? "Music" : now.title, CGRect(5, 0, 118, 19), Typeface(.roundBold, 12.5), .white(), .leading, .slide)
            let page = CGRect(3, 20, 115, 105)
            d.fill(page, .down(page, 0xF4F7F9, 0xD9E2EA))
            if let message = now.message ?? (now.page == .playing ? "Nothing playing" : nil) {
                d.text(message, page.insetBy(dx: 6, dy: 20), words, 0x14202C, .centre, .wrap)
            }
            for (line, entry) in now.window(7).enumerated() where now.message == nil {
                let r = CGRect(3, 20 + Double(line) * 15, 115, 15), box = CGRect(16, r.minY + 0.5, 101, 14)
                let icon: Icon = entry.row.opens ? (now.title == "Artists" ? .person : .folder) : .music
                d.fill(icon.forms(CGRect(5.5, r.minY + 3, 9, 9)), entry.row.isCurrent ? 0x1E62B0 : 0x33414E)
                if entry.isSelected {
                    d.fill(box, .down(box, 0x3C4B5A, 0x66798B))
                    d.stroke(.rect(box), 0x1C2834, 0.8)
                }
                d.text(entry.row.title, CGRect(19, r.minY, 95, 15), words, entry.isSelected ? .white() : 0x14202C, .leading, entry.isSelected ? .slide : .cut)
            }
            let track = CGRect(121, 21, 4, 103)
            d.fill(track, .across(track, 0x3F5264, 0x5C7185))
            if now.rows.count > 7 {
                let length = max(103 * 7 / Double(now.rows.count), 10)
                d.fill(CGRect(120.5, 21 + (103 - length) * Double(now.top) / Double(max(now.rows.count - 7, 1)), 5, length), .across(track, 0xFFFFFF, 0xB9C8D6))
            }
        }
        if let place = now.racing { d.badge("\(place)", in: all, Typeface(.roundBold, 22)) }
        if let notice = now.notice { d.banner(notice, in: all, Typeface(.roundBold, 10.5)) }
        var picture = Picture()
        picture.drawing = d
        return picture
    }).with {
        $0.hidesNowPlaying = true
        $0.wrapsHome = true
        // Play goes from the presets to tuning by hand and back.
        $0.tuner = Tuner(keys: [.play: .tuning]) { now in
            guard let radio = now.radio else { return Picture() }
            var d = Drawing()
            let all = CGRect(0, 0, 128, 128), ink: Tint = 0x0E1822
            d.fill(all, .down(all, 0x9FB4C8, 0x61788F, 0x7B92A8))
            d.stroke(.circle(20, 20, 60), .white(0.1), 5)
            d.stroke(.circle(120, 110, 50), .white(0.1), 7)
            d.text(now.clock, CGRect(5, 2, 60, 15), Typeface(.roundBold, 11.5), ink)
            d.text("FM", CGRect(66, 2, 30, 15), Typeface(.roundBold, 11.5), ink, .centre)
            h10Battery(&d, 104, 5, now, ink)
            d.text(radio.isMuted ? "MUTE" : radio.isStereo ? "STEREO" : "", CGRect(5, 18, 60, 13), Typeface(.roundBold, 9.5), ink)
            if radio.byPresets {
                let badge = CGRect(62, 20.5, 34, 9)
                d.fill(.round(badge, 2.5), ink)
                d.text("PRESET", badge, Typeface(.roundBold, 7), .white(), .centre)
                d.text(radio.preset.map { String(format: "CH%02d", $0) } ?? "", CGRect(94, 18, 30, 13), Typeface(.roundBold, 9), ink, .trailing)
            }
            // The number in a box with a double edge.
            let box = CGRect(20, 34, 88, 28)
            d.fill(.round(box, 5), .down(box, .white(0.42), .white(0.12)))
            d.stroke(.round(box, 5), ink, 1.6)
            d.stroke(.round(box.insetBy(dx: 2.4, dy: 2.4), 3.5), ink.faded(0.6), 0.8)
            d.text(radio.written, box, Typeface(.roundBold, 24), ink, .centre)
            d.text(radio.title, CGRect(5, 64, 118, 15), Typeface(.round, 12), ink, .centre, .slide)
            let panel = CGRect(5, 82, 118, 26)
            d.group(blur: 1.4) { $0.fill(.round(panel.offsetBy(dx: 1, dy: 1.6), 3), .black(0.4)) }
            d.fill(.round(panel, 3), .down(panel, 0x24323F, 0x4B6074))
            d.stroke(.round(panel, 3), .white(0.55), 0.9)
            if let volume = now.volume {
                d.fill(Sign.speaker(CGRect(10, 90, 11, 10), waves: 2), .white())
                d.fill(CGRect(26, 92.5, 72, 5), .white(0.25))
                d.fill(CGRect(26, 92.5, 72 * volume, 5), .white())
                d.text("\(Int(volume * 40 + 0.5))", CGRect(98, 88, 22, 14), Typeface(.roundBold, 10), .white(), .trailing)
            } else {
                let dial = CGRect(11, 95, 106, 9)
                d.ruler(dial, from: 87.5, to: 108, each: 0.5, long: 4, short: 0.55, stands: true, .white(0.92), 0.8)
                let x = dial.minX + dial.width * radio.share()
                d.fill(.polygon([(x - 3.6, 86), (x + 3.6, 86), (x, 93.5)]), 0xFFC23A)
            }
            d.text("87.5", CGRect(6, 110, 40, 14), Typeface(.roundBold, 10.5), ink)
            d.text("108", CGRect(82, 110, 40, 14), Typeface(.roundBold, 10.5), ink, .trailing)
            if let notice = now.notice { d.banner(notice, in: all, Typeface(.roundBold, 10.5)) }
            return Picture(drawing: d)
        }
    }

    // MARK: iFP-100, 2002

    /// Four lines, 128 by 64. Pictures in rings choose what it does, and folders hold the rest.
    static let ifp = Firmware(title: "", visible: 4, home: [
        Entry("MP3", .menu([Entry("Playlists", .playlists), Entry("Albums", .albums), Entry("Artists", .artists), Entry("Songs", .songs)]), .music),
        Entry("FM", .radio, .radio), Entry("VOICE", .empty("No recordings"), .voice),
        Entry("MENU", .menu([Entry("Shuffle", .shuffle), Entry("Repeat", .repeats), Entry("Beep", .clicker), Entry("Backlight", .backlight), Entry("Clickabilly", .app)]), .settings),
    ], screen: { now in
        var picture = Picture()
        var lcd = Pixels(128, 64, [0x101820])
        let words = PixelFont.bold12, small = PixelFont.plain10
        let folder = ".####...... #....#..... #.#######.. #.#......## #.#.......# ##.......#. #.......#.. ########..."
        func battery() {
            lcd.frame(110, 1, 17, 9)
            lcd.fill(108, 4, 2, 3)
            for bar in 0..<4 where now.battery > Double(bar) * 0.24 + 0.04 { lcd.fill(123 - bar * 4, 3, 3, 5) }
        }
        if now.page == .home, now.message == nil {
            battery()
            for (slot, row) in now.rows.prefix(4).enumerated() {
                let x = 16 + slot * 32
                // A ring, thirteen dots from the middle.
                for dy in -13...13 { for dx in -13...13 {
                    let far = dx * dx + dy * dy
                    if far <= 182, far > 150 || slot == now.selection { lcd[x + dx, 31 + dy] = 1 }
                } }
                let art = switch row.icon {
                case .radio?: "#...........# .#.........#. ..#.......#.. ...#.....#... .###########. .#.........#. .#.##.####.#. .#.##......#. .#.##.####.#. .#.........#. .###########."
                case .voice?: ".....###..... ....#...#.... ....#...#.... ....#...#.... .#..#...#..#. .#..#...#..#. .#...###...#. ..#.......#.. ...#######... ......#...... ...#######..."
                case .settings?: "......#...... ..#..#.#..#.. ...##...##... ..#.......#.. .#...###...#. #....#.#....# .#...###...#. ..#.......#.. ...##...##... ..#..#.#..#.. ......#......"
                default: "....######### ....#.......# ....######### ....#.......# ....#.......# ....#.......# ....#.......# .####....#### #####...##### #####...##### .###.....###."
                }
                for (line, dots) in PixelFont.rows(art).enumerated() { for (column, dot) in dots.enumerated() where dot == "#" { lcd[x - 6 + column, 26 + line] = slot == now.selection ? 0 : 1 } }
                lcd.text(row.title, in: x - 16, 49, 32, small, .centre)
            }
        } else if now.page == .playing, let track = now.track {
            // Number and time, then two boxes with names, then what kind of file it is.
            lcd.text(String(format: "%03d", now.place ?? 1), 4, 0, .fixed13)
            lcd.text(Showing.time(now.elapsed, digits: 2), 36, 0, .fixed13)
            if now.isScrubbing { lcd.invert(35, 0, 42, 13) }
            lcd.text((now.shuffle ? "S" : "") + (now.repeatMode == .one ? "1" : now.repeatMode == .all ? "A" : ""), 78, 1, small)
            if !now.isPlaying { lcd.picture("##.##*8", 99, 1) }
            battery()
            lcd.frame(1, 14, 126, 16)
            lcd.picture(folder, 4, 18)
            if lcd.text(track.album, in: 18, 16, 106, words, slide: now.age) { picture.isMoving = true }
            lcd.frame(1, 30, 126, 16)
            lcd.frame(4, 32, 11, 12)
            lcd.picture("..##### ..##### ..#...# ..#...# ###.### ###.###", 6, 35)
            if lcd.text("\(track.artist) - \(track.title)", in: 18, 32, 106, words, slide: now.age) { picture.isMoving = true }
            if let volume = now.volume {
                lcd.text("VOL", 2, 50, words)
                lcd.text(String(format: "%02d", Int(volume * 40 + 0.5)), in: 104, 50, 22, words, .trailing)
                for step in 0..<18 { let h = 2 + step * 12 / 18; step < Int(volume * 18 + 0.5) ? lcd.fill(30 + step * 4, 62 - h, 3, h) : lcd.fill(30 + step * 4, 61, 3, 1) }
            } else {
                for (x, w, name) in [(1, 24, "MP3"), (26, 24, "44K"), (51, 24, "320")] {
                    lcd.frame(x, 48, w, 14, round: true)
                    lcd.text(name, in: x, 50, w, small, .centre)
                }
                // Its trace of the sound: here it moves with the seconds.
                lcd.frame(77, 48, 50, 14)
                for x in 0..<48 {
                    let t = Double(x), beat = now.elapsed.rounded(.down)
                    let y = now.isPlaying ? sin(t * 0.55 + beat * 1.7) * 2.6 + sin(t * 0.21 + beat * 2.3) * 2.4 : 0
                    lcd[78 + x, 55 + Int(y.rounded())] = 1
                }
            }
        } else {
            // A folder and what is in it, joined by lines.
            lcd.picture(folder, 2, 2)
            lcd.text((now.page == .playing ? "MP3" : now.title), in: 16, 0, 108, words)
            if let message = now.message ?? (now.page == .playing ? "NO FILE" : nil) {
                message.wrapped(to: 120, words).enumerated().forEach { lcd.text($1, in: 4, 24 + $0 * 13, 120, words, .centre) }
            }
            for (line, entry) in now.window(3).enumerated() where now.message == nil {
                let y = 15 + line * 16, said = short(entry.row.value), value = said.isEmpty ? 0 : words.width(said) + 3
                for dot in stride(from: y - 3, to: y + 8, by: 2) { lcd.fill(6, dot, 1, 1) }
                lcd.fill(8, y + 7, 3, 1)
                if entry.row.opens { lcd.picture(folder, 12, y + 3) } else if value > 0 { lcd.gear(14, y + 4) } else { lcd.picture("..###### ..###### ..#....# ..#....# ..#....# ###..### ###..###", 13, y + 4) }
                if lcd.text(entry.row.title, in: 26, y + 2, 94 - value, words, slide: entry.isSelected ? now.age : nil) { picture.isMoving = true }
                if value > 0 { lcd.text(said, in: 122 - value, y + 2, value, words, .trailing) }
                if entry.isSelected { lcd.invert(24, y, 100, 15) }
            }
            if now.rows.count > 3 {
                let length = max(48 * 3 / now.rows.count, 5)
                lcd.fill(126, 15 + (48 - length) * now.top / max(now.rows.count - 3, 1), 2, length)
            }
        }
        if let place = now.racing { lcd.badge("\(place)", words) }
        if let notice = now.notice { lcd.banner(notice, small) }
        picture.drawing.lcd(lcd)
        return picture
    }).with {
        $0.visible = 3
        $0.playingKeys = [.up: .louder, .down: .quieter, .select: .menu]
        $0.homeKeys = [.left: .up, .right: .down]
        $0.wrapsHome = true
        $0.showsVolume = true
        // Pressing the switch goes from tuning by hand to the presets and back.
        $0.tuner = Tuner(title: "FM", keys: [.select: .tuning, .shuffle: .presets]) { now in
            guard let radio = now.radio else { return Picture() }
            var picture = Picture(), lcd = Pixels(128, 64, [0x101820])
            let words = PixelFont.bold12, small = PixelFont.plain10
            if radio.isMuted { lcd.muted(1, 2) } else if radio.isStereo { lcd.waves(1, 3) }
            picture.isMoving = lcd.text(radio.words, in: 17, 1, 88, small, .leading, slide: now.age)
            lcd.frame(110, 1, 17, 9)
            lcd.fill(108, 4, 2, 3)
            for bar in 0..<4 where now.battery > Double(bar) * 0.24 + 0.04 { lcd.fill(123 - bar * 4, 3, 3, 5) }
            let wide = PixelFont.bold16.width(radio.written)
            lcd.text(radio.written, 14, 20, .bold16)
            lcd.text("MHz", 17 + wide, 25, small)
            if radio.byPresets {
                lcd.fill(88, 17, 37, 11)
                lcd.text("PRESET", in: 88, 18, 37, small, .centre, 0)
                lcd.text(radio.preset.map { String(format: "CH%02d", $0) } ?? "CH--", in: 88, 30, 37, words, .centre)
                lcd.frame(87, 16, 39, 28)
            }
            if let volume = now.volume {
                lcd.text("VOL", 2, 50, words)
                lcd.text(String(format: "%02d", Int(volume * 40 + 0.5)), in: 104, 50, 22, words, .trailing)
                for step in 0..<18 { let h = 2 + step * 12 / 18; step < Int(volume * 18 + 0.5) ? lcd.fill(30 + step * 4, 62 - h, 3, h) : lcd.fill(30 + step * 4, 61, 3, 1) }
            } else {
                // A row of ticks, and an arrow above the place.
                for mark in 0...41 { let tall = mark % 5 == 1 ? 6 : 3; lcd.fill(2 + mark * 3, 62 - tall, 1, tall) }
                lcd.picture("##### .###. ..#..", Int((123 * radio.share()).rounded()), 51)
            }
            if let notice = now.notice { lcd.banner(notice, small) }
            picture.drawing.lcd(lcd)
            return picture
        }
    }

    // MARK: T10, 2005

    /// 128 by 64 again, in colour, on pinstripes.
    static let t10 = Firmware(title: "", visible: 3, home: [
        Entry("MUSIC", .menu([Entry("Playlists", .playlists), Entry("Albums", .albums), Entry("Artists", .artists), Entry("Songs", .songs)]), .music),
        Entry("BROWSER", .menu([Entry("Now Playing", .nowPlaying), Entry("Shuffle All", .shuffleSongs)]), .folder), Entry("FM RADIO", .radio, .radio),
        Entry("RECORDING", .empty("No recordings"), .voice), Entry("SETTINGS", .menu([Entry("Shuffle", .shuffle), Entry("Repeat", .repeats), Entry("Key Tone", .clicker), Entry("Backlight", .backlight), Entry("Clickabilly", .app)]), .settings),
    ], screen: { now in
        var d = Drawing()
        let all = CGRect(0, 0, 128, 64), bold = Typeface(.roundBold, 12)
        func stripes(_ light: Tint, _ dark: Tint) {
            d.fill(all, .across(all, light, dark))
            for x in stride(from: 1.0, to: 128, by: 4) { d.fill(CGRect(x, 0, 2, 64), .black(0.13)) }
        }
        if now.page == .home, now.message == nil {
            // One big picture for each thing it does, with the name across a corner.
            let row = now.rows[min(now.selection, now.rows.count - 1)]
            let shades: [Icon: (Tint, Tint)] = [.music: (0xFF9A2E, 0xE2570C), .folder: (0x7CC6F2, 0x1B6DB8), .radio: (0xB5DE5A, 0x4F9A1C), .voice: (0xF58AA8, 0xC02B58), .settings: (0xB9C3CE, 0x5C6A7A)]
            let (light, dark) = shades[row.icon ?? .music] ?? (0xFF9A2E, 0xE2570C)
            stripes(light, dark)
            let art = CGRect(12, 3, 52, 52)
            for (dx, dy, tint) in [(1.5, 2, Tint.black(0.28)), (0, 0, dark.darker(0.25)), (-1.2, -1.2, .white(0.95))] { d.fill((row.icon ?? .music).forms(art.offsetBy(dx: dx, dy: dy)), tint) }
            for dot in 0..<now.rows.count { d.fill(.circle(80 + Double(dot) * 10, 15, dot == now.selection ? 3.4 : 1.8), .white(dot == now.selection ? 1 : 0.7)) }
            let type = Typeface(.helveticaBold, row.title.count > 8 ? 16 : 18)
            for (dx, dy) in [(-1.0, 0.0), (1, 0), (0, -1), (0, 1), (1, 1), (-1, 1)] { d.text(row.title, CGRect(20 + dx, 40 + dy, 104, 22), type, dark.darker(0.5), .trailing) }
            d.text(row.title, CGRect(20, 40, 104, 22), type, .white(), .trailing)
        } else if now.page == .playing, let track = now.track {
            stripes(0x5B6E86, 0x27323F)
            d.text(now.clock, CGRect(3, 0, 50, 13), Typeface(.roundBold, 10.5), .white())
            for (x, name, isOn) in [(63.0, "S", now.shuffle), (75, now.repeatMode == .one ? "1" : "A", now.repeatMode != .off)] {
                let r = CGRect(x, 2.5, 9, 8.5)
                d.stroke(.round(r, 1.5), .white(isOn ? 0.95 : 0.3), 1)
                d.text(name, r, Typeface(.roundBold, 7), .white(isOn ? 0.95 : 0.3), .centre)
            }
            h10Battery(&d, 108, 3, now, .white())
            d.text(track.title, CGRect(4, 14, 120, 18), Typeface(.roundBold, 14), .white(), .centre, .slide)
            if let volume = now.volume {
                d.fill(.circle(12, 50, 9), .white(0.2))
                d.stroke(.circle(12, 50, 9), .white(0.9), 1)
                d.fill(Sign.speaker(CGRect(at: 12, 50, 9, 8), waves: 1), .white())
                d.text("VOLUME", CGRect(28, 33, 60, 12), Typeface(.roundBold, 9), .white(0.85))
                d.text("\(Int(volume * 40 + 0.5))", CGRect(90, 32, 34, 13), bold, .white(), .trailing)
            } else {
                d.text(track.artist, CGRect(28, 33, 38, 12), Typeface(.round, 9), .white(0.8), .leading, .cut)
                d.text(Showing.time(now.elapsed, digits: 2) + "|" + Showing.time(now.duration, digits: 2), CGRect(60, 32, 64, 14), Typeface(.roundBold, 11), .white(), .trailing)
                d.fill(.circle(12, 50, 9), .white(0.2))
                d.stroke(.circle(12, 50, 9), .white(0.9), 1)
                d.fill(now.isPlaying ? Sign.play(CGRect(at: 13, 50, 7, 8)) : Sign.pause(CGRect(at: 12, 50, 7, 8)), .white())
            }
            let bar = CGRect(27, 48, 97, 8), share = now.volume ?? now.fraction
            d.fill(.round(bar, 3), .black(0.45))
            d.stroke(.round(bar, 3), .white(0.6), 0.8)
            let full = CGRect(28.5, 49.5, max(94 * share, 3), 5)
            d.fill(.round(full, 2), .down(full, 0xFFD38A, 0xF08A12))
            if now.isScrubbing { d.fill(.circle(28.5 + 94 * share, bar.midY, 5), .white()) }
        } else {
            stripes(0x55677D, 0x2B3745)
            d.fill(Icon.folder.forms(CGRect(3, 2.5, 10, 10)), .white())
            d.text(now.page == .playing ? "MUSIC" : now.title, CGRect(16, 0, 108, 15), Typeface(.roundBold, 11.5), .white(), .leading, .slide)
            if let message = now.message ?? (now.page == .playing ? "No file" : nil) { d.text(message, CGRect(6, 18, 116, 40), bold, .white(), .centre, .wrap) }
            for (line, entry) in now.window(3).enumerated() where now.message == nil {
                let r = CGRect(14, 16 + Double(line) * 15.6, 106, 15), ink: Tint = entry.isSelected ? 0x1C2733 : .white()
                d.fill((entry.row.opens ? Icon.folder : entry.row.value.isEmpty ? .music : .settings).forms(CGRect(2, r.minY + 3, 9.5, 9.5)), entry.row.isCurrent ? 0xFFB347 : .white(0.9))
                if entry.isSelected {
                    d.fill(r, .down(r, 0xFFFFFF, 0xC5D0DB))
                    d.stroke(.rect(r), .white(), 0.6)
                }
                let value = entry.row.value.isEmpty ? 0.0 : 42
                d.text(entry.row.title, CGRect(17, r.minY, 100 - value, 15), bold, ink, .leading, entry.isSelected ? .slide : .cut)
                if value > 0 { d.text(short(entry.row.value), CGRect(118 - value, r.minY, value, 15), Typeface(.roundBold, 11), ink, .trailing) }
            }
            if now.rows.count > 3 {
                let length = max(46 * 3 / Double(now.rows.count), 7)
                d.fill(CGRect(123.5, 16, 2, 46), .white(0.25))
                d.fill(CGRect(123, 16 + (46 - length) * Double(now.top) / Double(max(now.rows.count - 3, 1)), 3, length), .white())
            }
        }
        if let place = now.racing { d.badge("\(place)", in: all, Typeface(.roundBold, 18)) }
        if let notice = now.notice { d.banner(notice, in: all, Typeface(.roundBold, 9.5)) }
        var picture = Picture()
        picture.drawing = d
        return picture
    }).with {
        $0.hidesNowPlaying = true
        $0.playingKeys = [.up: .louder, .down: .quieter, .select: .menu]
        $0.homeKeys = [.left: .up, .right: .down]
        $0.wrapsHome = true
        $0.showsVolume = true
        // Pressing the switch goes from tuning by hand to the presets and back.
        $0.tuner = Tuner(title: "FM RADIO", keys: [.select: .tuning]) { now in
            guard let radio = now.radio else { return Picture() }
            var d = Drawing()
            let all = CGRect(0, 0, 128, 64), small = Typeface(.roundBold, 9)
            d.fill(all, .across(all, 0x5B6E86, 0x27323F))
            for x in stride(from: 1.0, to: 128, by: 4) { d.fill(CGRect(x, 0, 2, 64), .black(0.13)) }
            d.text(now.clock, CGRect(3, 0, 50, 13), Typeface(.roundBold, 10.5), .white())
            if radio.isMuted { d.muted(CGRect(at: 68, 6.5, 11, 9), .white()) } else if radio.isStereo { d.waves(68, 6.5, 8, .white()) }
            h10Battery(&d, 108, 3, now, .white())
            d.text(radio.written, CGRect(24, 11, 80, 22), Typeface(.roundBold, 20), .white(), .centre)
            d.text(radio.title, CGRect(4, 31, 120, 12), Typeface(.round, 10), .white(0.9), .centre, .slide)
            if radio.byPresets {
                d.text("PRESET", CGRect(4, 41.5, 60, 11), small, .white(0.9))
                d.text(radio.preset.map { String(format: "CH %02d", $0) } ?? "", CGRect(64, 41.5, 60, 11), small, .white(0.9), .trailing)
            }
            // A bead on a wire, which shows the volume while that changes.
            let line = CGRect(26, 56, 76, 2.4), share = now.volume ?? radio.share(), x = line.minX + line.width * share
            d.text(now.volume == nil ? "87.5" : "VOL", CGRect(2, 51, 24, 12), Typeface(.roundBold, 8.5), .white())
            d.text(now.volume.map { "\(Int($0 * 40 + 0.5))" } ?? "108", CGRect(102, 51, 24, 12), Typeface(.roundBold, 8.5), .white(), .trailing)
            d.fill(.round(line, 1.2), .white(0.85))
            d.fill(.circle(x, line.midY, 4), .down(CGRect(at: x, line.midY, 8, 8), 0xFFD38A, 0xF08A12))
            d.stroke(.circle(x, line.midY, 4), .white(), 1)
            if let notice = now.notice { d.banner(notice, in: all, Typeface(.roundBold, 9.5)) }
            return Picture(drawing: d)
        }
    }
}

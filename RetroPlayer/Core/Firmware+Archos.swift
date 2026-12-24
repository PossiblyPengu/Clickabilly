import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

/// The software of two Archos players.
extension Firmware {
    // MARK: Jukebox 6000, 2000

    /// Two lines of eleven letters, with fixed signs above and below. Folders open like those on a computer.
    static let jukebox = Firmware(title: "", visible: 1, home: [
        Entry("Playlists", .playlists), Entry("Albums", .albums), Entry("Artists", .artists), Entry("Songs", .songs), Entry("Shuffle", .shuffle),
        Entry("Settings", .menu([Entry("Repeat", .repeats), Entry("Beep", .clicker), Entry("Backlight", .backlight), Entry("Clickabilly", .app)])),
    ], screen: { now in
        var picture = Picture()
        var lcd = Pixels(70, 46, [0x0B2A22, Tint(0x0B2A22, 0.07)])
        let words = PixelFont.dots
        // Every place for a letter shows faintly, as on the real thing.
        for line in 0..<2 { for place in 0..<11 { lcd.fill(3 + place * 6, 14 + line * 10, 5, 8, 2) } }
        // Battery, what it is doing, and the volume.
        lcd.frame(2, 3, 15, 7)
        lcd.fill(17, 5, 1, 3)
        for bar in 0..<4 where now.battery > Double(bar) * 0.25 + 0.03 { lcd.fill(4 + bar * 3, 5, 2, 3) }
        if now.track != nil, now.isPlaying || Int(now.age * 2) % 2 == 0 { lcd.picture("#.... ##... ###.. ####. ###.. ##... #....", 25, 3) }
        if now.track == nil || now.page != .playing { lcd.picture(".###. ##### ##### ##### .###.", 33, 4) }
        if now.isScrubbing { lcd.picture("#..#.. ##.##. ###### ##.##. #..#..", 32, 4) }
        lcd.text("Vol", 42, 3, .dots)
        for bar in 0..<6 where bar < Int((now.volume ?? now.level) * 6 + 0.9) { lcd.fill(59 + bar * 2, 9 - bar - 1, 1, bar + 2) }
        /// Eleven letters, moving along a letter at a time if there are more.
        func line(_ words: String, _ row: Int, slides: Bool = true) {
            var letters = Array(words.folding(options: .diacriticInsensitive, locale: nil))
            if letters.count > 11, slides {
                letters += Array("   ")
                let step = max(Int((now.age - 1.5) * 3), 0) % letters.count
                letters = Array(letters[step...] + letters[..<step])
                picture.isMoving = true
            }
            for (place, letter) in letters.prefix(11).enumerated() { lcd.text(String(letter), 3 + place * 6, 14 + row * 10, .dots) }
        }
        func pad(_ words: String, _ count: Int) -> String { String(repeating: " ", count: max(count - words.count, 0)) + words }
        if let notice = now.notice {
            line(notice, 0)
        } else if now.page == .playing, let track = now.track {
            line("\(track.title) - \(track.artist)", 0)
            if let volume = now.volume { line("Volume" + pad("\(Int(volume * 100 + 0.5))", 5), 1) } else {
                line((now.shuffle ? "SHF" : now.repeatMode == .one ? "SGL" : now.repeatMode == .all ? "ALL" : "NRM") + pad("\(now.place ?? 1)", 3) + pad(now.played, 5), 1)
            }
            lcd.frame(38, 36, 31, 10, round: true)
            lcd.text("AUDIO", 40, 37, .dots)
        } else {
            if let message = now.message ?? (now.page == .playing ? "No song" : nil) { line(message, 0) } else {
                let row = now.rows.isEmpty ? Showing.Row(title: "") : now.rows[min(now.selection, now.rows.count - 1)]
                line(row.title, 0)
                // What kind of file it is, which one of how many, and how deep in folders.
                if row.opens { lcd.picture(".##... ###### ###### ###### ######", 3, 26) } else if row.value.isEmpty { lcd.picture("..#### ..#### ..#..# ..#..# .##.## .##.##", 3, 26) }
                line(row.value.isEmpty ? "  " + pad("\(now.racing ?? now.selection + 1)", 3) + "/" + "\(now.rows.count)" : row.value, 1, slides: false)
            }
            if now.page == .menu, now.title == "Settings" {
                lcd.frame(38, 36, 31, 10, round: true)
                lcd.text("PARAM", 40, 37, .dots)
            }
        }
        picture.drawing.lcd(lcd)
        return picture
    }).with {
        $0.menuKeys = [.left: .up, .right: .down, .play: .select]
        $0.showsVolume = true
    }

    // MARK: 605 WiFi, 2007

    private static let orange: Tint = 0xFFB81C
    private static func sunny(_ r: CGRect) -> Ink { .down(r, 0xFFE21A, 0xFF9A0E) }
    private static func steel(_ r: CGRect) -> Ink { .slant(r, 0xD9DCDF, 0x6B6E73, 0x2C2E31) }

    /// Its pictures: grey things with something orange on them.
    private static func archos(_ d: inout Drawing, _ name: String, _ r: CGRect) {
        let s = r.width / 100, x = r.minX, y = r.minY
        func at(_ px: Double, _ py: Double, _ w: Double, _ h: Double) -> CGRect { CGRect(x + px * s, y + py * s, w * s, h * s) }
        func p(_ px: Double, _ py: Double) -> (Double, Double) { (x + px * s, y + py * s) }
        d.group(blur: 3 * s) { $0.fill(.oval(at(12, 88, 76, 12)), .black(0.35)) }
        switch name {
        case "Video":
            let film = Form.polygon([p(4, 26), p(78, 18), p(80, 84), p(6, 92)])
            d.fill(film, .slant(at(4, 18, 76, 74), 0x5A5D61, 0x17181A))
            d.fill(.polygon([p(16, 32), p(68, 27), p(69, 78), p(17, 84)]), .slant(at(16, 27, 54, 57), 0xF7F8F9, 0x8D9196, 0x3A3C40))
            for hole in 0..<6 { for side in [7.0, 71] { d.fill(.round(at(side, 30 + Double(hole) * 9.6 - side * 0.07, 6, 5.5), 1.4 * s), .white(0.92)) } }
            d.fill(.polygon([p(60, 2), p(100, 24), p(63, 48)]), sunny(at(60, 2, 40, 46)))
        case "Music":
            d.stroke(.path([.move(CGPoint(x: x + 16 * s, y: y + 62 * s)), .curve(CGPoint(x: x + 12 * s, y: y - 2 * s), CGPoint(x: x + 86 * s, y: y - 2 * s), CGPoint(x: x + 82 * s, y: y + 62 * s))]), steel(at(10, 10, 80, 60)), 8 * s)
            for side in [8.0, 68] { d.fill(.round(at(side, 52, 24, 38), 10 * s), steel(at(side, 52, 24, 38))) }
            d.fill(Sign.note(at(52, 4, 42, 50)), 0xFFB414)
        case "Photo":
            for (dx, tilt) in [(-22.0, -8.0), (22, 8), (0, 0)] {
                d.turned(tilt, about: CGPoint(x: x + (50 + dx) * s, y: y + 52 * s)) { d in
                    let card = at(26 + dx, 16, 48, 66)
                    d.fill(.round(card, 2 * s), .slant(card, 0xB9BDC1, 0x55585C, 0x35373A))
                    d.fill(at(31 + dx, 21, 38, 46), sunny(at(31 + dx, 21, 38, 46)))
                }
            }
        case "Files":
            d.fill(.polygon([p(8, 22), p(38, 18), p(44, 30), p(90, 26), p(92, 46), p(8, 48)]), .slant(at(8, 18, 84, 30), 0xF5F6F7, 0x9A9EA3))
            d.fill(.polygon([p(4, 42), p(97, 38), p(90, 86), p(10, 92)]), .slant(at(4, 38, 93, 54), 0x85888D, 0x4A4C50, 0x3A3C3F))
            d.fill(.polygon([p(42, 22), p(66, 20), p(68, 60), p(43, 62)]), sunny(at(42, 20, 26, 42)))
        case "Portal", "Web":
            let ball = at(12, 18, 72, 72)
            d.fill(.oval(ball), .slant(ball, 0xF1F2F3, 0x8C9095, 0x222427))
            for shift in [-20.0, 0, 20] { d.stroke(.oval(CGRect(at: ball.midX, ball.midY, 10 * s + abs(shift) * 2.4 * s, 72 * s)), .black(0.22), 1.6 * s) }
            d.fill(CGRect(ball.minX, ball.midY - s, ball.width, 2 * s), .black(0.22))
            if name == "Portal" { d.fill(.polygon([p(44, 6), p(96, 2), p(92, 42), p(60, 44), p(48, 56), p(48, 44)]), sunny(at(44, 2, 52, 54))) } else {
                for (top, left) in [(34.0, 40.0), (49, 32), (64, 44)] { d.fill(.round(at(left, top, 62, 8), 4 * s), sunny(at(left, top, 62, 8))) }
            }
        case "Recorder":
            d.fill(.polygon([p(4, 24), p(90, 18), p(90, 72), p(4, 76)]), .slant(at(4, 18, 86, 58), 0xC9CCD0, 0x44464A, 0x26282B))
            d.fill(.polygon([p(12, 31), p(80, 26), p(80, 64), p(12, 67)]), sunny(at(12, 26, 68, 41)))
            d.fill(.polygon([p(36, 75), p(62, 73), p(64, 86), p(84, 84), p(82, 91), p(14, 95), p(16, 88), p(36, 87)]), 0x303235)
            d.fill(.circle(x + 82 * s, y + 24 * s, 21 * s), sunny(at(61, 3, 42, 42)))
            d.text("8:00", at(60, 12, 44, 24), Typeface(.neueBold, 18 * s), 0x2A2106, .centre)
        default:
            for tooth in 0..<8 { d.turned(Double(tooth) * 45, about: CGPoint(x: x + 50 * s, y: y + 52 * s)) { $0.fill(.round(at(42, 10, 16, 20), 3 * s), 0xFFB414) } }
            d.fill(.joined(.circle(x + 50 * s, y + 52 * s, 32 * s), .circle(x + 50 * s, y + 52 * s, 13 * s)), sunny(at(18, 20, 64, 64)))
        }
    }

    /// Its letters are tall and narrow.
    private static func tall(_ d: inout Drawing, _ words: String, _ rect: CGRect, _ size: Double, _ tint: Tint = .white(), _ side: Drawing.Side = .leading, slides: Bool = false, face: Typeface.Face = .helveticaBold) {
        let squeeze = 0.82
        d.turned(0, about: CGPoint(x: rect.minX, y: rect.midY), scale: (squeeze, 1)) {
            $0.text(words, CGRect(rect.minX, rect.minY, rect.width / squeeze, rect.height), Typeface(face, size), tint, side, slides ? .slide : .cut)
        }
    }

    static let archos605 = Firmware(title: "Home", visible: 9, home: [
        Entry("Video", .empty("No videos"), .videos),
        Entry("Music", .menu([Entry("Artist", .artists, .artists), Entry("Album", .albums, .albums), Entry("Title", .songs, .songs), Entry("Genre", .empty("No genres"), .genres), Entry("Year", .empty("No years"), .calendar), Entry("Playlist", .playlists, .playlists), Entry("Shuffle All", .shuffleSongs, .shuffle)]), .music),
        Entry("Photo", .empty("No photos"), .photos), Entry("Files", .playlists, .folder), Entry("Portal", .empty("The content portal has closed"), .store),
        Entry("Web", .empty("No browser plug-in"), .web), Entry("Recorder", .empty("Nothing scheduled"), .clock),
        Entry("Settings", .menu([Entry("Shuffle", .shuffle, .shuffle), Entry("Repeat", .repeats, .repeats), Entry("Key Clicks", .clicker, .sound), Entry("Backlight", .backlight, .power), Entry("Clickabilly", .app, .app)]), .settings),
    ], screen: { now in
        var d = Drawing(), picture = Picture()
        let w = 800.0, h = 480.0, all = CGRect(0, 0, w, h)
        let isHome = now.page == .home && now.message == nil
        d.fill(all, isHome ? .down(all, 0x1669D8, 0x1B73E2, 0x0F5CC4) : .down(all, 0x0B3F96, 0x0A347F, 0x08295F))
        if isHome {
            d.fill(.path([.move(CGPoint(x: 0, y: 330)), .curve(CGPoint(x: 240, y: 200), CGPoint(x: 500, y: 200), CGPoint(x: 800, y: 60)), .line(CGPoint(x: 800, y: 200)), .curve(CGPoint(x: 560, y: 330), CGPoint(x: 260, y: 290), CGPoint(x: 0, y: 420)), .close]), .white(0.045))
        }
        // Along the top: where you are on a blue tab, how it is doing on a black one, and a way out.
        let bar = CGRect(0, 0, w, 38)
        d.fill(bar, .down(bar, 0x2A66C8, 0x0D3C8E))
        d.fill(CGRect(0, 37, w, 2), 0x2F74DC)
        let tabs = CGRect(4, 5, 30, 28)
        d.fill(.round(tabs, 5), .down(tabs, 0x3C4A63, 0x0C1422))
        d.fill(.round(CGRect(14, 10, 14, 11), 1.5), .white(now.canGoBack ? 0.9 : 0.3))
        d.fill(.round(CGRect(9, 15, 14, 11), 1.5), 0x18243A)
        d.stroke(.round(CGRect(9, 15, 14, 11), 1.5), .white(now.canGoBack ? 0.9 : 0.3), 1.6)
        let here: Icon = now.page == .playing || now.page != .home ? .music : .podcasts
        if now.page == .home {
            d.fill([.polygon([(62, 7), (80, 21), (44, 21)]), .rect(CGRect(49, 20, 26, 12))], orange)
            d.fill(CGRect(57, 23, 10, 9), 0x0D3C8E)
        } else { d.fill(here.forms(CGRect(48, 7, 26, 24)), orange) }
        tall(&d, now.page == .playing ? "Play Music" : now.title, CGRect(86, 2, 420, 33), 21, slides: true)
        let state = Form.box(CGRect(546, 0, 214, 36), 0, 0, 9, 9)
        d.fill(state, .down(state.bounds, 0x05070B, 0x2B313D))
        d.fill(.polygon([(566, 27), (598, 11), (598, 27)]), .across(CGRect(566, 10, 32, 18), 0xB36B06, 0xFFC22E))
        d.fill(Sign.speaker(CGRect(556, 9, 13, 18), waves: 0), 0xC98614)
        d.fill(.round(CGRect(620, 11, 38, 16), 2), 0x4A4F59)
        d.fill(CGRect(622, 13, 34 * now.battery, 12), .down(CGRect(622, 13, 34, 12), 0xFFF3D8, 0xFFB42A))
        d.fill(CGRect(658, 15, 3, 8), 0x4A4F59)
        tall(&d, now.clock, CGRect(672, 2, 78, 32), 21, .white(), .trailing)
        let out = CGRect(765, 4, 30, 30)
        d.fill(.round(out, 4), .down(out, 0x3C4A63, 0x0C1422))
        d.stroke(.round(out.insetBy(dx: 4, dy: 4), 2), .white(now.canGoBack ? 0.95 : 0.35), 2)
        for (a, b) in [((773.0, 12.0), (787.0, 26.0)), ((787, 12), (773, 26))] { d.stroke(.path([.move(CGPoint(x: a.0, y: a.1)), .line(CGPoint(x: b.0, y: b.1))]), .white(now.canGoBack ? 0.95 : 0.35), 2.6) }
        picture.targets.append(.init(area: CGRect(750, 0, 50, 50), action: .key(.menu), label: "Back"))
        picture.targets.append(.init(area: CGRect(0, 0, 250, 46), action: now.page == .playing ? .key(.menu) : .nowPlaying, label: now.page == .playing ? "Back to the library" : "Now Playing"))
        // Small black tabs down the right for what else can be done here.
        func side(_ slot: Int, of count: Int, _ label: String, _ action: Target.Action, _ draw: (inout Drawing, CGRect) -> Void) {
            let r = CGRect(764, 440 - Double(count - slot) * 56, 40, 50)
            d.fill(.round(r, 7), .down(r, 0x3A4150, 0x04060A))
            draw(&d, CGRect(at: 783, r.midY, 26, 26))
            picture.targets.append(.init(area: r.insetBy(dx: -8, dy: -3), action: action, label: label))
        }
        let foot = CGRect(764, 444, 40, 40)
        d.fill(.round(foot, 6), .down(foot, 0x3A4150, 0x04060A))
        d.text("menu", CGRect(764, 448, 38, 22), Typeface(.neue, 13), .white(0.75), .centre)
        let gear: (inout Drawing, CGRect) -> Void = { archos(&$0, "", $1.insetBy(dx: -3, dy: -3)) }
        if isHome {
            for (index, row) in now.rows.enumerated() where index < 8 {
                let isChosen = index == now.selection, size = isChosen ? 138.0 : 104
                let x = 98 + Double(index % 4) * 192, y = 120 + Double(index / 4) * 206
                archos(&d, row.title, CGRect(at: x, y + (isChosen ? 4 : 0), size, size))
                if isChosen { tall(&d, row.title, CGRect(at: x, y + 92, 180, 32), 25, .white(), .centre) }
                picture.targets.append(.init(area: CGRect(at: x, y + 12, 186, 190), action: .row(index), label: row.title))
            }
            if now.track != nil {
                side(1, of: 2, "Resume", .nowPlaying) { d, r in
                    d.fill(Sign.play(r.insetBy(dx: 4, dy: 2)), orange)
                }
            }
        } else if now.page == .playing, let track = now.track {
            let left = 72.0, line: Tint = .white(0.55)
            d.fill(Sign.star(CGRect(left - 14, 53, 27, 27)), .white())
            tall(&d, track.artist, CGRect(102, 50, 330, 34), 28, slides: true)
            d.fill(CGRect(56, 104, 376, 2), line)
            d.fill(.joined(.circle(left, 134, 11), .circle(left, 134, 3.6)), .white())
            tall(&d, track.album, CGRect(102, 119, 330, 30), 22, slides: true)
            d.fill(Sign.note(CGRect(left - 11, 153, 22, 23)), .white())
            tall(&d, track.title, CGRect(102, 149, 330, 30), 22, slides: true)
            d.fill(CGRect(56, 206, 376, 2), line)
            d.fill(Icon.folder.forms(CGRect(left - 13, 226, 24, 24)), orange)
            d.fill(Sign.shuffle(CGRect(100, 230, 30, 17)), .white(now.shuffle ? 0.95 : 0.3))
            picture.targets.append(.init(area: CGRect(86, 212, 62, 52), action: .key(.shuffle), label: "Shuffle"))
            d.fill(now.repeatMode == .one ? Sign.loopOnce(CGRect(396, 229, 32, 18)) : Sign.loop(CGRect(396, 229, 30, 18)), .white(now.repeatMode == .off ? 0.3 : 0.95))
            picture.targets.append(.init(area: CGRect(380, 212, 62, 52), action: .key(.repeats), label: "Repeat"))
            if let place = now.place, let count = now.count { tall(&d, "Track : \(place)/\(count)", CGRect(150, 223, 226, 30), 21, .white(0.75)) }
            d.fill(CGRect(56, 268, 376, 2), line)
            let art = CGRect(451, 56, 290, 290)
            d.fill(art.insetBy(dx: -2, dy: -2), 0x03070F)
            d.cover(art)
            // Volume, upright at the left.
            let well = CGRect(12, 98, 16, 262), level = now.volume ?? now.level
            for (y, count) in [(76.0, 5), (374, 2)] { for step in 0..<5 { d.fill(CGRect(8 + Double(step) * 5, y - Double(step) * 2, 3.4, 6 + Double(step) * 2), .white(step < count ? 0.9 : 0.35)) } }
            d.fill(.round(well, 3), 0x05080F)
            d.fill(CGRect(14, well.maxY - 2 - 258 * level, 12, 258 * level), .across(well, 0xFFE05A, 0xF09A08))
            picture.targets.append(.init(area: CGRect(0, 88, 46, 282), action: .volume, label: "Volume", inset: 10))
            // The songs on either side.
            for (x, other, sign, key, label) in [(72.0, now.before, Sign.previous(CGRect(84, 384, 18, 22)), Device.Key.previous, "Previous"), (416, now.after, Sign.next(CGRect(428, 384, 18, 22)), .next, "Next")] {
                let r = CGRect(x, 362, 336, 66)
                d.fill(.round(r, 5), .down(r, 0x202939, 0x03060C))
                d.fill(sign, orange)
                if let other {
                    d.fill(Sign.star(CGRect(x + 48, 371, 21, 21)), .white(0.75))
                    tall(&d, other.artist, CGRect(x + 78, 367, 250, 28), 20)
                    d.fill(Sign.note(CGRect(x + 49, 401, 17, 19)), .white(0.75))
                    tall(&d, other.title, CGRect(x + 78, 396, 250, 28), 20)
                }
                picture.targets.append(.init(area: r, action: .key(key), label: label))
            }
            // Along the bottom.
            let button = CGRect(8, 422, 52, 52)
            d.fill(.round(button, 6), .down(button, 0x2C3546, 0x04070D))
            d.fill(now.isPlaying ? Sign.pause(CGRect(at: 34, 448, 26, 32)) : Sign.play(CGRect(at: 36, 448, 28, 32)), sunny(CGRect(20, 432, 28, 32)))
            picture.targets.append(.init(area: CGRect(0, 412, 70, 68), action: .key(.play), label: "Play or pause"))
            tall(&d, Showing.long(now.elapsed).dropFirst().description, CGRect(76, 446, 90, 28), 20, .white(), .trailing)
            tall(&d, Showing.long(now.duration).dropFirst().description, CGRect(666, 446, 86, 28), 20, .white(), .trailing)
            for (x, sign) in [(172.0, Sign.back(CGRect(180, 453, 9, 14))), (634, Sign.play(CGRect(643, 453, 9, 14)))] {
                d.fill(.round(CGRect(x, 446, 27, 28), 4), .down(CGRect(x, 446, 27, 28), 0x3A4252, 0x070A11))
                d.fill(sign, .white(0.9))
            }
            let line2 = CGRect(210, 451, 414, 18), full = CGRect(210, 451, 414 * now.fraction, 18)
            d.fill(line2, .down(line2, 0x02040A, 0x2A3342))
            d.fill(full, .down(full, 0xFFE05A, 0xF09A08))
            if now.isScrubbing { d.fill(.round(CGRect(at: full.maxX, 460, 9, 28), 3), .white()) }
            picture.targets.append(.init(area: CGRect(200, 436, 434, 44), action: .scrub, label: "Position", inset: 10))
        } else {
            let area = CGRect(4, 46, 468, 428)
            if let message = now.message ?? (now.page == .playing ? "Nothing is playing" : nil) {
                d.text(message, area.insetBy(dx: 30, dy: 120), Typeface(.helveticaBold, 24), .white(0.9), .centre, .wrap)
            } else {
                let rows = now.rows, selection = now.selection, isPeople = now.title == "Artist"
                picture.scroller = Scroller(area: area, rowHeight: 47) { index in
                    var d = Drawing()
                    guard rows.indices.contains(index) else { return d }
                    let row = rows[index], r = CGRect(0, 1, 466, 43), isChosen = index == selection
                    d.fill(.round(r, 5), isChosen ? .down(r, at: [(0, 0x4A5160), (0.3, 0x11141B), (1, 0x010204)]) : .down(r, at: [(0, 0x2A5AAE), (0.12, 0x0F3580), (1, 0x072153)]))
                    let spot = CGRect(11, 9, 28, 28)
                    let icon = row.icon ?? (isPeople ? .extras : row.opens ? .folder : .music)
                    if icon == .artists || icon == .extras { d.fill(Sign.star(spot), .white(0.95)) } else { d.fill(icon.forms(spot), row.isCurrent ? orange : .white(0.95)) }
                    let room = row.value.isEmpty ? 398.0 : 270
                    tall(&d, row.title, CGRect(54, 1, room, 43), 27)
                    if !row.value.isEmpty { tall(&d, row.value, CGRect(310, 1, 144, 43), 23, orange, .trailing) }
                    return d
                }
            }
            // A scroll bar with its two buttons, and a panel about the chosen row.
            let rail = CGRect(480, 48, 30, 426)
            d.fill(.round(rail, 5), .across(rail, 0x04070E, 0x18202E))
            for (y, sign) in [(48.0, Sign.up(CGRect(488, 59, 14, 9))), (444, Sign.down(CGRect(488, 455, 14, 9)))] {
                d.fill(.round(CGRect(480, y, 30, 30), 5), .down(CGRect(480, y, 30, 30), 0x3A4252, 0x070A11))
                d.fill(sign, .white(0.9))
            }
            if now.rows.count > 9 {
                let length = max(360 * 9 / Double(now.rows.count), 26), y = 81 + (360 - length) * Double(now.selection) / Double(max(now.rows.count - 1, 1))
                d.fill(.round(CGRect(482, y, 26, length), 4), .across(rail, 0x57606F, 0x2A313E))
            }
            let panel = CGRect(528, 46, 224, 428), plate = CGRect(538, 56, 204, 204)
            d.fill(.round(panel, 6), .down(panel, 0x20262F, 0x04060A))
            d.fill(plate, .down(plate, 0x4B4F56, 0x25282D))
            let row = now.rows.indices.contains(now.selection) ? now.rows[now.selection] : nil
            let icon = row?.icon ?? (row?.opens == false ? .music : .folder)
            d.fill((icon == .artists ? .music : icon).forms(plate.insetBy(dx: 40, dy: 40)), .down(plate, 0xFFFFFF, 0xC3C6CA))
            if let art = row?.art { d.steps.append(.image(art, plate)) }
            if let row {
                tall(&d, row.title, CGRect(540, 270, 200, 28), 20, slides: true)
                if !row.detail.isEmpty { tall(&d, row.detail, CGRect(540, 298, 200, 28), 18, .white(0.7), slides: true) }
            }
            tall(&d, "\(now.rows.count) \(now.rows.count == 1 ? "title" : "titles")", CGRect(540, 438, 200, 28), 18, .white(0.7))
            side(1, of: 2, "Home", .key(.home)) { d, r in
                d.fill([.polygon([(r.midX, r.minY + 1), (r.maxX, r.midY), (r.minX, r.midY)]), .rect(CGRect(r.minX + 4, r.midY, r.width - 8, r.height / 2 - 1))], orange)
            }
        }
        if isHome { side(2, of: 2, "Settings", .row(7), gear) }
        if let place = now.racing { d.badge("\(place)", in: all, Typeface(.helveticaBold, 60)) }
        if let notice = now.notice { d.banner(notice, in: all, Typeface(.helveticaBold, 24)) }
        picture.drawing = d
        return picture
    }).with {
        $0.playingKeys = [.select: .play, .up: .louder, .down: .quieter]
        $0.menuKeys = [.next: .pageUp, .previous: .pageDown]
        $0.homeKeys = [.left: .up, .right: .down]
        $0.homeColumns = 4
    }
}

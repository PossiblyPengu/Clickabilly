import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

/// The software of players with little to show.
extension Firmware {
    // MARK: Philips eXpanium EXP3360, 2004

    /// Album, track and time in bars, and a line of dots that runs past.
    static let expanium = Firmware(title: "", visible: 1, home: [Entry("Playlists", .playlists)], screen: { now in
        var d = Drawing(), picture = Picture()
        let ink: Tint = 0x171C1A, off = ink.faded(0.05)
        func small(_ words: String, _ x: Double, _ y: Double, _ w: Double, on: Bool = true, side: Drawing.Side = .leading) {
            d.text(words, CGRect(x, y, w, 15), Typeface(.neueBold, 11), on ? ink : ink.faded(0.07), side)
        }
        // What kind of disc it is.
        for (index, kind) in ["CD", "MP3", "WMA"].enumerated() {
            let r = CGRect(10 + Double(index) * 36, 6, 32, 15)
            if index == 1 { d.fill(.round(r, 3), ink) }
            d.text(kind, r, Typeface(.neueBold, 11), index == 1 ? 0xB9C4B8 : ink.faded(0.07), .centre)
        }
        d.stroke(.rect(CGRect(248, 8, 28, 11)), ink, 1.6)
        d.fill(CGRect(276, 11, 3, 5), ink)
        for cell in 0..<3 where now.battery > Double(cell) * 0.3 + 0.04 { d.fill(CGRect(251 + Double(cell) * 8, 10.5, 6.4, 6), ink) }
        small("ALBUM", 12, 26, 50)
        small("TRACK", 84, 26, 50)
        let place = String(format: "%03d", now.place ?? 0)
        d.segments("01", 12, 43, width: 25, height: 46, thick: 6, ink, ghost: off)
        d.segments(now.track == nil ? "---" : place, 84, 43, width: 25, height: 46, thick: 6, ink, ghost: off)
        let time = now.track == nil ? "--:--" : Showing.time(now.elapsed, digits: 2)
        if now.isPlaying || now.track == nil || Int(now.age * 2) % 2 == 0 { d.segments(time, 187, 53, width: 18, height: 36, thick: 4.6, ink, ghost: off) }
        // Album, artist, title or file name, whichever the Display key picked.
        var dots = Pixels(72, 9, [ink, ink.faded(0.045)])
        for cell in 0..<12 { dots.fill(cell * 6, 1, 5, 7, 2) }
        var words = "NO DISC", slides = true
        if let notice = now.notice { words = notice } else if let volume = now.volume { (words, slides) = ("VOLUME " + String(format: "%5d", Int(volume * 20 + 0.5)), false) } else if let track = now.track {
            let artist = track.artist, title = track.title
            words = [title, artist, track.album, "\(artist) - \(title).mp3"][now.info % 4]
        }
        if words.count > 12, slides {
            let letters = Array(words + "   "), step = max(Int((now.age - 1.5) * 3.4), 0) % letters.count
            words = String(letters[step...] + letters[..<step])
            picture.isMoving = true
        }
        for (cell, letter) in words.folding(options: .diacriticInsensitive, locale: nil).prefix(12).enumerated() { dots.text(String(letter), cell * 6, 1, .dots) }
        d.lcd(dots, CGRect(10, 103, 270, 33.75))
        small("SHUFFLE", 10, 150, 60, on: now.shuffle)
        small(now.repeatMode == .one ? "REPEAT 1" : "REPEAT ALL", 74, 150, 76, on: now.repeatMode != .off)
        small("ESP", 156, 150, 34)
        small("RESUME", 188, 150, 56, on: false)
        small("DBB", 248, 150, 34, on: false)
        d.fill(now.isPlaying ? Sign.play(CGRect(12, 171, 9, 10)) : Sign.pause(CGRect(12, 171, 9, 10)), now.track == nil ? .clear : ink)
        d.fill(CGRect(30, 175, 250, 1.6), ink.faded(0.1))
        d.fill(CGRect(30, 173.5, 250 * now.fraction, 4.6), ink)
        picture.drawing = d
        return picture
    }).with { $0.steps = .album }

    // MARK: Sony NW-E305, 2005

    /// One line of white dots under black glass.
    static let bean = Firmware(title: "", visible: 1, home: [
        Entry("Artist", .artists), Entry("Album", .albums), Entry("Track", .songs), Entry("Playlist", .playlists), Entry("Shuffle All", .shuffleSongs), Entry("FM", .radio),
        Entry("Setting", .menu([Entry("Shuffle", .shuffle), Entry("Repeat", .repeats), Entry("Beep", .clicker), Entry("Backlight", .backlight), Entry("Clickabilly", .app)])),
    ], screen: { now in
        var picture = Picture(), oled = Pixels(118, 20, [0xE9F4FF])
        let y = 4
        func say(_ words: String, _ x: Int, _ width: Int) { picture.isMoving = oled.text(words, in: x, y, width, .plain12, slide: now.age) || picture.isMoving }
        if let notice = now.notice { say(notice, 1, 116) } else if let volume = now.volume, now.page == .playing {
            oled.text("VOL", 1, y, .plain12)
            for bar in 0..<30 { bar < Int(volume * 30 + 0.5) ? oled.fill(26 + bar * 2, 5, 1, 10) : oled.fill(26 + bar * 2, 13, 1, 2) }
            oled.text("\(Int(volume * 31 + 0.5))", in: 92, y, 25, .plain12, .trailing)
        } else if now.page == .playing {
            guard let track = now.track else {
                oled.text("No Track", 1, y, .plain12)
                picture.drawing.lcd(oled, shadow: 0)
                return picture
            }
            let blinks = !now.isPlaying && Int(now.age * 2) % 2 == 1
            switch now.info % 4 {
            case 0:
                if !blinks { oled.picture(now.isPlaying ? "...###### ...###### ...#....# ...#....# ...#....# .###..### ####.#### ####.#### .##...##." : "##.## ##.## ##.## ##.## ##.## ##.## ##.## ##.##", 1, 5) }
                say(track.title, 12, 105)
            case 1:
                oled.picture(".####. .####. .####. ..##.. ###### ###### ###### ######", 1, 6)
                say(track.artist, 11, 106)
            case 2:
                oled.picture(".####. #....# #.##.# #.##.# #....# .####.", 1, 7)
                say(track.album, 11, 106)
            default:
                oled.text(String(format: "%03d/%03d", now.place ?? 1, now.count ?? 1), 1, y, .plain12)
                oled.text(now.played, in: 60, y, 57, .plain12, .trailing)
            }
            if now.isScrubbing { oled.fill(0, 19, Int(118 * now.fraction), 1) }
        } else if let message = now.message { say(message, 1, 116) } else {
            let row = now.rows[min(now.selection, now.rows.count - 1)]
            if row.opens || now.page == .home { oled.picture("###.... ####### #.....# #.....# #.....# #######", 1, 7) } else if row.value.isEmpty { oled.picture("...###### ...###### ...#....# ...#....# ...#....# .###..### ####.#### ####.#### .##...##.", 1, 5) }
            let room = row.value.isEmpty ? 100 : 62
            say(row.title, 12, room - 1)
            oled.text(row.value, in: 70, y, 40, .plain12, .trailing)
            if now.selection > 0 { oled.picture("..#.. .###. #####", 113, 4) }
            if now.selection < now.rows.count - 1 { oled.picture("##### .###. ..#..", 113, 13) }
        }
        picture.drawing.lcd(oled, shadow: 0)
        return picture
    }).with {
        $0.playingKeys = [.up: .previous, .down: .next, .right: .louder, .left: .quieter]
        $0.menuKeys = [.play: .select]
        $0.wrapsHome = true
        $0.showsVolume = true
        $0.tuner = Tuner(title: "FM") { now in
            guard let radio = now.radio else { return Picture() }
            var picture = Picture(), oled = Pixels(118, 20, [0xE9F4FF])
            let words = PixelFont.plain12, y = 4
            if let notice = now.notice { picture.isMoving = oled.text(notice, in: 1, y, 116, words, slide: now.age) } else if let volume = now.volume {
                oled.text("VOL", 1, y, words)
                for bar in 0..<30 { bar < Int(volume * 30 + 0.5) ? oled.fill(26 + bar * 2, 5, 1, 10) : oled.fill(26 + bar * 2, 13, 1, 2) }
                oled.text("\(Int(volume * 31 + 0.5))", in: 92, y, 25, words, .trailing)
            } else if now.info % 2 == 0 {
                // An aerial, the frequency and the preset.
                oled.picture("#..#..# #..#..# .#.#.#. ..###.. ...#... ...#... ...#... ...#... ...#...", 1, 5)
                if !radio.isMuted || Int(now.age * 2) % 2 == 0 { oled.text(radio.written + "MHz", 12, y, words) }
                picture.isMoving = radio.isMuted
                oled.text(radio.preset.map { String(format: "P%02d", $0) } ?? "", in: 90, y, 27, words, .trailing)
            } else { picture.isMoving = oled.text(radio.words, in: 1, y, 116, words, slide: now.age) }
            picture.drawing.lcd(oled, shadow: 0)
            return picture
        }
    }

    // MARK: Sony Rolly, 2007

    /// Nothing but lamps, drawn over the whole of it in tenths of a millimetre.
    static let rolly = Firmware(title: "", visible: 1, home: [Entry("Playlists", .playlists)], screen: { now in
        var picture = Picture()
        guard now.track != nil else { return picture }
        // Light blue as a rule, purple while shuffling, orange while it waits for a shake.
        let tint: Tint = now.isArmed ? 0xFF9A2E : now.shuffle ? 0xB067FF : 0x7FD4FF
        let beat = now.isPlaying ? 0.72 + 0.28 * abs(sin(now.elapsed * 2.6)) : 0.35
        for y in [341.0, 699] {
            let band = CGRect(26, y - 5, 598, 10)
            picture.drawing.group(blur: 16) { $0.fill(.round(band.insetBy(dx: 0, dy: -10), 14), tint.faded(0.6 * beat)) }
            picture.drawing.fill(.round(band, 5), .across(band, tint.faded(0.4 * beat), tint.lighter(0.35).faded(beat), tint.lighter(0.6).faded(beat), tint.lighter(0.35).faded(beat), tint.faded(0.4 * beat)))
        }
        let ring = Form.round(CGRect(at: 325, 520, 158, 94), 47)
        picture.drawing.group(blur: 9) { $0.stroke(ring, tint.faded(0.75 * beat), 13) }
        picture.drawing.stroke(ring, tint.lighter(0.45).faded(0.4 + 0.6 * beat), 6)
        picture.isMoving = now.isPlaying
        return picture
    })

    // MARK: mobiBLU DAH-1500i, 2005

    /// Blue letters in the upper half of black glass.
    static let mobiblu = Firmware(title: "", visible: 5, home: [
        Entry("Navigation", .playlists), Entry("Artist", .artists), Entry("Album", .albums), Entry("Song", .songs), Entry("Shuffle", .shuffleSongs), Entry("FM Tuner", .radio),
        Entry("Setting", .menu([Entry("Repeat", .repeats), Entry("Shuffle", .shuffle), Entry("Beep", .clicker), Entry("Light", .backlight), Entry("Clickabilly", .app)])),
    ], screen: { now in
        var picture = Picture(), oled = Pixels(88, 66, [0x48A9F5, 0x05070C])
        /// Dark letters on a lit label.
        func badge(_ words: String, _ x: Int, _ y: Int) -> Int {
            let width = PixelFont.bold10.width(words) + 5
            oled.fill(x + 1, y, width - 2, 11)
            oled.fill(x, y + 1, width, 9)
            oled.text(words, x + 3, y + 1, .bold10, 2)
            return x + width + 2
        }
        func battery(_ x: Int, _ y: Int) {
            oled.frame(x + 2, y, 15, 9)
            oled.fill(x, y + 3, 2, 3)
            for cell in 0..<3 where now.battery > Double(cell) * 0.3 + 0.04 { oled.fill(x + 12 - cell * 4, y + 2, 3, 5) }
        }
        if let notice = now.notice {
            oled.frame(0, 18, 88, 26, round: true)
            picture.isMoving = oled.text(notice, in: 4, 25, 80, .plain12, .centre, slide: now.age)
        } else if now.page == .playing, let track = now.track {
            oled.picture("...#. ..##. ####. ####. ####. ..##. ...#.", 1, 2)
            oled.text("\(Int((now.volume ?? now.level) * 32 + 0.5))", in: 7, 1, 12, .plain10)
            oled.picture(now.isPlaying ? "#.... ##... ###.. ####. ###.. ##... #...." : "##.## ##.## ##.## ##.## ##.## ##.## ##.##", 23, 2)
            _ = badge(now.shuffle ? "SHF" : now.repeatMode == .one ? "R-1" : now.repeatMode == .all ? "R-A" : "NOR", 32, 0)
            battery(70, 1)
            if let volume = now.volume {
                oled.text("VOLUME", in: 0, 16, 88, .bold10, .centre)
                oled.frame(4, 28, 80, 6)
                oled.fill(5, 29, Int(78 * volume), 4)
            } else { picture.isMoving = oled.text(track.title, in: 1, 17, 86, .fixed13, slide: now.age) }
            _ = badge("NOR", badge("MP3", 0, 37), 37)
            oled.text(String(format: "%03d", now.place ?? 1), in: 60, 38, 27, .plain10, .trailing)
            oled.text("160K", 0, 53, .plain10)
            oled.text(Showing.long(now.elapsed), in: 24, 53, 42, .plain10, .centre)
            oled.text(String(format: "%03d", now.count ?? 1), in: 66, 53, 21, .plain10, .trailing)
            if now.isScrubbing { oled.fill(0, 64, Int(88 * now.fraction), 2) }
        } else if let message = now.message ?? (now.page == .playing ? "No file" : nil) {
            battery(70, 1)
            picture.isMoving = oled.text(message, in: 2, 27, 84, .plain12, .centre, slide: now.age)
        } else {
            for (line, item) in now.window(5).enumerated() {
                let y = line * 13 + 1
                if item.isSelected { oled.fill(0, y, 84, 12) }
                let ink: UInt8 = item.isSelected ? 2 : 1, room = item.row.value.isEmpty ? 80 : 50
                let slides = oled.text(item.row.title, in: 2, y, room, .plain12, .leading, ink, slide: item.isSelected ? now.age : nil)
                picture.isMoving = picture.isMoving || slides
                oled.text(short(item.row.value), in: 52, y, 30, .plain12, .trailing, ink)
            }
            if now.rows.count > 5 {
                oled.fill(86, 0, 1, 66)
                let length = max(66 * 5 / now.rows.count, 6)
                oled.fill(85, (66 - length) * now.selection / max(now.rows.count - 1, 1), 3, length)
            }
        }
        if now.page == .playing || !picture.isMoving { picture.drawing.group(alpha: 0.35, blur: 1.4) { $0.lcd(oled, shadow: 0) } }
        picture.drawing.lcd(oled, shadow: 0)
        return picture
    }).with {
        $0.menuKeys = [.play: .select]
        $0.tuner = Tuner(title: "FM Tuner", keys: [.repeats: .presets]) { now in
            guard let radio = now.radio else { return Picture() }
            var picture = Picture(), oled = Pixels(88, 66, [0x48A9F5, 0x05070C])
            let small = PixelFont.plain10
            oled.picture("...#. ..##. ####. ####. ####. ..##. ...#.", 1, 2)
            oled.text("\(Int((now.volume ?? now.level) * 32 + 0.5))", in: 7, 1, 12, small)
            oled.fill(25, 0, 17, 11)
            oled.text("FM", 28, 1, .bold10, 2)
            if radio.isMuted { oled.muted(48, 2) } else if radio.isStereo { oled.waves(47, 3) }
            oled.frame(72, 1, 15, 9)
            oled.fill(70, 4, 2, 3)
            for cell in 0..<3 where now.battery > Double(cell) * 0.3 + 0.04 { oled.fill(82 - cell * 4, 3, 3, 5) }
            let wide = PixelFont.bold16.width(radio.written), left = (88 - wide - small.width("MHz") - 3) / 2
            oled.text(radio.written, left, 13, .bold16)
            oled.text("MHz", left + wide + 3, 18, small)
            picture.isMoving = oled.text(now.notice ?? radio.words, in: 1, 31, 86, .plain12, .centre, slide: now.age)
            oled.text(radio.preset.map { String(format: "CH%02d", $0) } ?? "", 1, 45, small)
            oled.text(radio.isSeeking ? "SCAN" : "", in: 40, 45, 47, small, .trailing)
            if let volume = now.volume {
                oled.frame(1, 58, 86, 7)
                oled.fill(2, 59, Int(84 * volume), 5)
            } else { oled.ruler(2, 59, 84, 7, radio) }
            if !picture.isMoving { picture.drawing.group(alpha: 0.35, blur: 1.4) { $0.lcd(oled, shadow: 0) } }
            picture.drawing.lcd(oled, shadow: 0)
            return picture
        }
    }

    // MARK: Casio WMP-1, 2000

    /// Watch digits, with a line for the title. Its corner is cut away for the keys, so everything keeps to the left below.
    static let wristAudio = Firmware(title: "", visible: 1, home: [Entry("Playlists", .playlists)], screen: { now in
        var d = Drawing(), picture = Picture()
        let ink: Tint = 0x15201E, off = ink.faded(0.05)
        d.fill(CGRect(2, 91, 274, 1.6), ink.faded(0.75))
        let isPlayer = now.info % 2 == 0
        // The way it plays, in four little labels.
        for (words, x, on) in [("RANDOM", 74.0, now.shuffle), (now.repeatMode == .one ? "RPT 1" : "REPEAT", 114, now.repeatMode != .off), ("INTRO", 153, false), ("MP3", 188, true)] where isPlayer {
            let r = CGRect(x, 22, 36, 11)
            if on { d.fill(.round(r, 2), ink) }
            d.text(words, r, Typeface(.neueBold, 7.4), on ? 0xA9B7A6 : ink.faded(0.08), .centre)
        }
        if isPlayer {
            let place = now.track == nil ? "--" : String(format: "%02d", (now.place ?? 1) % 100)
            d.segments(place, 64, 42, width: 23, height: 41, thick: 5.4, ink, ghost: off)
            let whole = max(Int(now.elapsed), 0)
            d.segments(now.track == nil ? "-" : "\(whole / 60 % 10)", 154, 42, width: 23, height: 41, thick: 5.4, ink, ghost: off)
            if now.isPlaying || Int(now.age * 2) % 2 == 0 { d.segments(now.track == nil ? "--" : String(format: "%02d", whole % 60), 190, 55, width: 16, height: 28, thick: 4, ink, ghost: off) }
        } else {
            d.segments(now.clock.count < 5 ? " " + now.clock : now.clock, 62, 42, width: 23, height: 41, thick: 5.4, ink, ghost: off)
            d.segments(String(format: "%02d", now.second), 192, 55, width: 16, height: 28, thick: 4, ink, ghost: off)
        }
        /// The bottom line: up to eight letters made of bars.
        func line(_ words: String, _ x: Double, _ places: Int) {
            var letters = Array(words.folding(options: .diacriticInsensitive, locale: nil).filter { $0 != ":" && $0 != "." })
            if letters.count > places {
                letters += Array("   ")
                let step = max(Int((now.age - 1.5) * 3.4), 0) % letters.count
                letters = Array(letters[step...] + letters[..<step])
                picture.isMoving = true
            }
            d.segments(String(letters.prefix(places)), x, 100, width: 14.6, height: 25, thick: 2.7, ink, letters: true)
        }
        if !isPlayer {
            d.segments(now.weekday, 14, 100, width: 22, height: 25, thick: 4.2, ink, letters: true)
            d.segments(now.date, 82, 100, width: 14, height: 25, thick: 3.2, ink)
        } else if let notice = now.notice { line(notice, 42, 7) } else if let volume = now.volume {
            line("VOL " + String(format: "%2d", Int(volume * 15 + 0.5)), 40, 7)
        } else {
            // A small picture that dances along.
            var dots = Pixels(8, 8, [ink])
            for column in 0..<8 {
                let tall = now.isPlaying ? Int(4 + 3.6 * sin(now.elapsed * (2.2 + Double(column % 3)) + Double(column) * 1.7)) : 1
                dots.fill(column, 8 - tall, 1, tall)
            }
            d.lcd(dots, CGRect(10, 100, 25, 25))
            if let track = now.track { line("\(track.title) - \(track.artist)", 42, 7) } else { line("NO SONG", 42, 7) }
        }
        if now.isLit { d.steps.insert(contentsOf: glowSteps, at: 0) }
        picture.drawing = d
        return picture
    })

    /// The blue-green light behind the watch's display.
    private static var glowSteps: [Drawing.Step] {
        var light = Drawing()
        light.group(blur: 14) { $0.fill(.polygon([(20, 60), (70, 14), (150, 0), (230, 24), (276, 78), (214, 96), (170, 132), (0, 132), (2, 96)]), Tint(0x3CE6D2, 0.85)) }
        return light.steps
    }
}

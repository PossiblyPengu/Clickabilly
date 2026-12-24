import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

/// The software of two Rio players.
extension Firmware {
    // MARK: Cali, 2003

    /// Black on silver, 100 by 68. Menus are tabs with a pointed end.
    static let cali = Firmware(title: "Main Menu", visible: 4, home: [
        Entry("Play Music", .menu([Entry("Play All", .shuffleSongs), Entry("Play Track", .songs), Entry("Artists", .artists), Entry("Albums", .albums), Entry("Playlists", .playlists)])),
        Entry("Tuner", .radio), Entry("Stopwatch", .empty("00:00.0")),
        Entry("Settings", .menu([Entry("Shuffle", .shuffle), Entry("Repeat", .repeats), Entry("Backlight", .backlight), Entry("Key Beep", .clicker), Entry("Clickabilly", .app)])), Entry("About", .app),
    ], screen: { now in
        var picture = Picture()
        var lcd = Pixels(100, 68, [0x14161A])
        let words = PixelFont.plain12, bold = PixelFont.bold12
        if now.page == .playing, let track = now.track {
            // Rising bars for the volume, then what is switched on.
            for bar in 0..<7 { let h = 1 + bar; bar < Int((now.volume ?? now.level) * 7 + 0.5) ? lcd.fill(1 + bar * 3, 9 - h, 2, h) : lcd.fill(1 + bar * 3, 8, 2, 1) }
            if now.shuffle { lcd.picture("..####.#. .#....##. .#...###. ......... .###...#. .##....#. .#.####..", 37, 1) }
            if now.repeatMode != .off { lcd.picture(".#..... ######. .#....# #....#. .######", 61, 2) }
            if now.repeatMode == .one { lcd.picture(".# ## .# .# .#", 70, 2) }
            lcd.picture("########. ......... .######.. ......... ########. ......... .#####...", 48, 1)
            lcd.frame(79, 1, 15, 8, round: true)
            lcd.fill(94, 3, 2, 4)
            lcd.fill(81, 3, Int(11 * now.battery + 0.5), 4)
            if let volume = now.volume {
                lcd.text("Volume", in: 0, 16, 100, .bold16, .centre)
                lcd.text("\(Int(volume * 20 + 0.5))", in: 0, 33, 100, .bold16, .centre)
            } else {
                if lcd.text(track.title, in: 2, 11, 96, .bold14, .centre, slide: now.age) { picture.isMoving = true }
                if lcd.text(track.artist, in: 2, 26, 96, words, .centre, slide: now.age) { picture.isMoving = true }
                if lcd.text(track.album, in: 2, 37, 96, words, .centre, slide: now.age) { picture.isMoving = true }
            }
            // Solid as far as it has played, then dotted.
            let head = 1 + Int(97 * now.fraction)
            lcd.fill(1, 51, head, 2)
            for x in stride(from: head + 3, to: 99, by: 2) { lcd.fill(x, 51, 1, 1) }
            lcd.picture("### .#. .#. .#. .#. ###", head - 1, 49)
            if now.isScrubbing { lcd.fill(head - 1, 48, 3, 8) }
            lcd.text(now.played, in: 2, 55, 34, words, .trailing)
            if now.isPlaying { lcd.picture("#... ##.. ###. #### #### ###. ##.. #...", 44, 57) } else { lcd.picture("##.##*8", 44, 57) }
            if let place = now.place, let count = now.count { lcd.text("\(place)/\(count)", in: 54, 55, 44, words, .leading) }
        } else {
            func tab(_ x: Int, _ y: Int, _ height: Int, filled: Bool) {
                let half = height / 2
                for row in 0..<height {
                    let cut = max(abs(row - half) - 1, 0)
                    if filled { lcd.fill(x + cut, y + row, 100 - x - cut, 1) } else {
                        lcd.fill(x + cut, y + row, row == 0 || row == height - 1 ? 100 - x - cut : 1, 1)
                    }
                }
            }
            tab(0, 0, 14, filled: false)
            lcd.text(now.page == .playing ? "Now Playing" : now.title, in: 7, 1, 91, bold)
            if let message = now.message ?? (now.page == .playing ? "No music" : nil) {
                let lines = message.wrapped(to: 90, words), top = lines.count > 3 ? 15 : 28
                lines.enumerated().forEach { lcd.text($1, in: 4, top + $0 * (lines.count > 3 ? 12 : 13), 92, words, .centre) }
            }
            for (line, entry) in now.window(4).enumerated() where now.message == nil {
                let y = 15 + line * 13, x = entry.isSelected ? 8 : 13, said = short(entry.row.value), value = said.isEmpty ? 0 : words.width(said) + 3
                tab(x, y, 13, filled: entry.isSelected)
                let ink: UInt8 = entry.isSelected ? 0 : 1
                if lcd.text(entry.row.title, in: x + 7, y + 1, 90 - x - value, entry.isSelected ? bold : words, .leading, ink, slide: entry.isSelected ? now.age : nil) { picture.isMoving = true }
                if value > 0 { lcd.text(said, in: 98 - value, y + 1, value, words, .trailing, ink) }
            }
            if now.top + 4 < now.rows.count { lcd.picture("####### .#####. ..###.. ...#...", 1, 61) }
            if now.top > 0 { lcd.picture("...#... ..###.. .#####. #######", 1, 18) }
        }
        if let place = now.racing { lcd.badge("\(place)", .bold14) }
        if let notice = now.notice { lcd.banner(notice, .plain10) }
        picture.drawing.lcd(lcd)
        return picture
    }).with {
        // The stick pressed up plays, and pressed down stops.
        $0.playingKeys = [.up: .play, .down: .stop, .menu: .home]
        $0.hidesNowPlaying = true
        $0.showsVolume = true
        // Pressing the stick goes from tuning by hand to the presets and back.
        $0.tuner = Tuner(title: "Tuner", byPresets: false, keys: [.select: .tuning]) { now in
            guard let radio = now.radio else { return Picture() }
            var picture = Picture(), lcd = Pixels(100, 68, [0x14161A])
            let small = PixelFont.plain10
            for bar in 0..<7 { let h = 1 + bar; bar < Int((now.volume ?? now.level) * 7 + 0.5) ? lcd.fill(1 + bar * 3, 9 - h, 2, h) : lcd.fill(1 + bar * 3, 8, 2, 1) }
            if radio.isStereo { lcd.waves(32, 2) }
            if radio.isMuted { lcd.muted(56, 1) } else { lcd.picture("...#... ..##..# ####.#. ####.#. ####.#. ..##..# ...#...", 56, 1) }
            lcd.frame(79, 1, 15, 8, round: true)
            lcd.fill(94, 3, 2, 4)
            lcd.fill(81, 3, Int(11 * now.battery + 0.5), 4)
            if radio.byPresets {
                // A strip of boxes, with the chosen one filled.
                let first = min(max((radio.preset ?? 1) - 3, 0), max(radio.presets.count - 5, 0))
                for slot in 0..<5 where first + slot < radio.presets.count {
                    let number = first + slot + 1
                    lcd.frame(2 + slot * 19, 12, 20, 13)
                    lcd.text("\(number)", in: 3 + slot * 19, 14, 18, small, .centre)
                    if number == radio.preset { lcd.invert(3 + slot * 19, 13, 18, 11) }
                }
            } else {
                for (slot, number) in [88, 93, 98, 103, 108].enumerated() { lcd.text("\(number)", in: 4 + slot * 20 - 6, 11, 20, small, .centre) }
                lcd.fill(3, 25, 94, 1)
                for tick in 0...20 { lcd.fill(3 + Int(Double(tick) * 4.65), 22, 1, 3) }
                lcd.picture("####### .#####. ..###.. ...#...", Int((93 * radio.share(88, 108)).rounded()), 21)
            }
            let number = radio.written + "0", wide = PixelFont.bold16.width(number), left = (100 - wide - small.width("MHz") - 2) / 2
            lcd.text(number, left, 25, .bold16)
            lcd.text("MHz", left + wide + 2, 30, small)
            picture.isMoving = lcd.text(radio.words, in: 2, 41, 96, small, .centre, slide: now.age)
            lcd.fill(1, 53, 98, 1)
            lcd.text(radio.isSeeking ? "SEARCH" : radio.byPresets ? "PRESET" : "MANUAL", in: 0, 55, 100, .plain12, .centre)
            if let notice = now.notice { lcd.banner(notice, small) }
            picture.drawing.lcd(lcd)
            return picture
        }
    }

    // MARK: PMP300, 1998

    /// A track number and the time. That is all it could tell.
    static let pioneer = Firmware(title: "Music", visible: 1, home: [Entry("Now Playing", .nowPlaying)], screen: { now in
        var d = Drawing()
        let ink: Tint = 0x10150F, ghost: Tint = .black(0.045), small = Typeface(.neueBold, 7.5)
        // Labels printed on the glass, dark when they apply.
        func label(_ words: String, _ x: Double, _ y: Double, _ isOn: Bool, _ width: Double = 40) { d.text(words, CGRect(x, y, width, 9), small, isOn ? ink : ghost) }
        label("TRACK", 6, 5, true)
        label("NORMAL", 36, 5, true)
        label("RANDOM", 73, 5, now.shuffle)
        label(now.repeatMode == .one ? "RPT 1" : "RPT ALL", 109, 5, now.repeatMode != .off)
        d.stroke(.round(CGRect(143, 6, 17, 7.5), 1), ink, 1)
        d.fill(CGRect(160, 8, 1.6, 3.5), ink)
        d.fill(CGRect(144.8, 7.8, 13.4 * now.battery, 4), ink)
        let hasTrack = now.track != nil
        if let volume = now.volume {
            label("VOL", 6, 42, true)
            d.segments(String(format: "%02d", Int(volume * 20 + 0.5)), 116, 20, width: 17, height: 34, thick: 4.2, ink, ghost: ghost)
            for step in 0..<20 where step < Int(volume * 20 + 0.5) { d.fill(CGRect(8 + Double(step) * 5, 38 - Double(step) * 0.8, 3.2, 3 + Double(step) * 0.8), ink) }
        } else {
            d.segments(String(format: "%02d", (now.place ?? (hasTrack ? 1 : 0)) % 100), 6, 18, width: 17, height: 36, thick: 4.2, ink, ghost: ghost)
            if now.isPlaying { d.fill(Sign.play(CGRect(52, 40, 9, 12)), ink) } else if hasTrack { d.fill(Sign.pause(CGRect(52, 40, 9, 12)), ink) }
            let seconds = now.isPlaying || hasTrack ? Int(now.elapsed) : 0
            d.segments(String(format: "%02d:%02d", seconds / 60 % 100, seconds % 60), 70, 18, width: 17, height: 36, thick: 4.2, ink, ghost: ghost)
        }
        var picture = Picture()
        picture.drawing = d
        return picture
    }).with { $0.showsVolume = true }
}

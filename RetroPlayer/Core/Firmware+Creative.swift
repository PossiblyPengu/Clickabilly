import Foundation

/// The software of two Creative players.
extension Firmware {
    // MARK: Zen Micro, 2004

    /// Black on blue, 160 by 104: a title, a rule and five rows.
    static let zenMicro = Firmware(title: "Menu", visible: 5, home: [
        Entry("Music Library", .menu([Entry("Playlists", .playlists), Entry("Albums", .albums), Entry("Artists", .artists), Entry("Genres", .empty("No genres")), Entry("All Tracks", .songs), Entry("DJ", .shuffleSongs)])),
        Entry("Now Playing", .nowPlaying), Entry("Play Mode", .menu([Entry("Shuffle", .shuffle), Entry("Repeat", .repeats)])), Entry("FM Radio", .radio),
        Entry("Extras", .menu([Entry("Clock", .clock), Entry("Calendar", .empty("Nothing planned"))])),
        Entry("System", .menu([Entry("Button Click", .clicker), Entry("Backlight", .backlight), Entry("Clickabilly", .app)])),
    ]) { now in
        var picture = Picture()
        var lcd = Pixels(160, 104, [0x061426])
        let words = PixelFont.plain12, small = PixelFont.plain10
        func header(_ title: String) {
            lcd.text(title, in: 4, 2, 116, words)
            // A cell with three bars.
            lcd.frame(136, 4, 19, 10)
            lcd.fill(134, 7, 2, 4)
            for bar in 0..<3 where now.battery > Double(bar) * 0.3 + 0.04 { lcd.fill(150 - bar * 5, 6, 3, 6) }
            lcd.fill(0, 17, 160, 1)
        }
        if now.page == .playing, let track = now.track {
            header("Now Playing")
            if now.isPlaying { lcd.picture("#.... ##... ###.. ####. ##### ####. ###.. ##... #....", 5, 21) } else { lcd.picture("##.##*9", 5, 21) }
            if let place = now.place, let count = now.count { lcd.text("\(place) of \(count)", 14, 19, words) }
            lcd.modes(now, right: 154, 23)
            for (line, name) in [track.title, track.album, track.artist].enumerated() {
                if lcd.text(name, in: 4, 34 + line * 15, 152, words, .centre, slide: now.age) { picture.isMoving = true }
            }
            if let volume = now.volume {
                lcd.text("Volume", 5, 90, words)
                lcd.text("\(Int(volume * 25 + 0.5))", in: 120, 90, 35, words, .trailing)
                lcd.frame(4, 82, 152, 6)
                lcd.fill(4, 82, Int(152 * volume), 6)
            } else {
                lcd.fill(4, 85, 152, 1)
                lcd.fill(4, 82, Int(152 * now.fraction), 6)
                if now.isScrubbing { lcd.fill(3 + Int(150 * now.fraction), 79, 3, 12) }
                lcd.text(Showing.long(now.elapsed), 5, 90, words)
                lcd.text("-" + Showing.long(now.duration - now.elapsed), in: 90, 90, 65, words, .trailing)
            }
        } else {
            header(now.page == .playing ? "Now Playing" : now.title)
            if let message = now.message ?? (now.page == .playing ? "Nothing playing" : nil) {
                message.wrapped(to: 146, words).enumerated().forEach { lcd.text($1, in: 7, 36 + $0 * 15, 146, words, .centre) }
            }
            for (line, entry) in now.window(5).enumerated() where now.message == nil {
                let y = 19 + line * 17, value = entry.row.value.isEmpty ? 0 : words.width(entry.row.value) + 4
                if lcd.text(entry.row.title, in: 5, y + 2, 134 - value, words, slide: entry.isSelected ? now.age : nil) { picture.isMoving = true }
                if value > 0 { lcd.text(entry.row.value, in: 146 - value, y + 2, value, words, .trailing) }
                if entry.row.isCurrent { lcd.picture("....# ...## ####. ####. ####. ...## ....#", 141, y + 5) }
                if entry.isSelected {
                    if entry.row.opens { lcd.picture("#.... ##... ###.. ####. ##### ####. ###.. ##... #....", 143, y + 4) }
                    lcd.invert(1, y, 149, 16)
                }
            }
            if now.rows.count > 5 {
                for y in stride(from: 20, to: 103, by: 2) { lcd.fill(155, y, 1, 1) }
                let length = max(83 * 5 / now.rows.count, 8), y = 19 + (84 - length) * now.top / max(now.rows.count - 5, 1)
                lcd.fill(153, y, 5, length, 0)
                lcd.frame(153, y, 5, length)
            }
        }
        if let place = now.racing { lcd.badge("\(place)", .bold16) }
        if let notice = now.notice { lcd.banner(notice, small) }
        picture.drawing.lcd(lcd)
        return picture
    }.with {
        $0.hidesNowPlaying = true
        // Play goes from the presets to tuning by hand and back.
        $0.tuner = Tuner(keys: [.play: .tuning]) { now in
            guard let radio = now.radio else { return Picture() }
            var picture = Picture(), lcd = Pixels(160, 104, [0x061426])
            let words = PixelFont.plain12, small = PixelFont.plain10
            lcd.text("FM Radio", 4, 2, words)
            lcd.frame(136, 4, 19, 10)
            lcd.fill(134, 7, 2, 4)
            for bar in 0..<3 where now.battery > Double(bar) * 0.3 + 0.04 { lcd.fill(150 - bar * 5, 6, 3, 6) }
            lcd.fill(0, 17, 160, 1)
            if radio.isMuted { lcd.muted(144, 22) } else if radio.isStereo { lcd.text("STEREO", in: 100, 20, 55, small, .trailing) }
            if radio.byPresets, let preset = radio.preset { lcd.text("Preset \(preset)", 5, 20, small) }
            let number = radio.written + "0", wide = PixelFont.bold16.width(number), left = (160 - wide - small.width("FM") - small.width("MHz") - 8) / 2
            lcd.text("FM", left, 42, small)
            lcd.text(number, left + small.width("FM") + 4, 37, .bold16)
            lcd.text("MHz", left + small.width("FM") + wide + 8, 42, small)
            if let volume = now.volume {
                lcd.text("Volume", 5, 90, words)
                lcd.text("\(Int(volume * 25 + 0.5))", in: 120, 90, 35, words, .trailing)
                lcd.frame(4, 82, 152, 6)
                lcd.fill(4, 82, Int(152 * volume), 6)
            } else {
                // The name of a preset, and below it what is on.
                for (line, name) in [radio.title, radio.artist].enumerated() where radio.byPresets || radio.station == nil {
                    if lcd.text(name, in: 4, 62 + line * 15, 152, words, .centre, slide: now.age) { picture.isMoving = true }
                }
            }
            if let notice = now.notice { lcd.banner(notice, small) }
            picture.drawing.lcd(lcd)
            return picture
        }
    }

    // MARK: MuVo TX, 2004

    private static func muvoIcon(_ icon: Icon?) -> String {
        switch icon {
        case .shuffle?: ".....#####..... ...###...###... ..##.......##.. .##.........##. .#...........#. ##.....#.....## #.....##......# #....#####....# #.....##.#...## ##.....#.##..#. .#.......#.##.. .##......#..... ..##....##..... ...##..##...... ....####......."
        case .settings?: ".......#....... ..##..###..##.. ..####...####.. ...#.......#... .##...###...##. .#...#...#...#. ##..#.....#..## #...#.....#...# ##..#.....#..## .#...#...#...#. .##...###...##. ...#.......#... ..####...####.. ..##..###..##.. .......#......."
        case .radio?: "#.....#.#.....# .#.#...#...#.#. #.#.#.#.#.#.#.# #.#.#..#..#.#.# #.#.#.###.#.#.# .#.#..#.#..#.#. ......#.#...... .....##.##..... .....#...#..... .....#####..... ....#.....#.... ....#.....#.... ...#########... ...#.......#... ..##.......##.."
        case .voice?: ".....#####..... ....#.#.#.#.... ....##.#.##.... ....#.#.#.#.... ....##.#.##.... ....#.#.#.#.... ..#.##.#.##.#.. ..#.#######.#.. ..#..#####..#.. ...#.......#... ....#######.... .......#....... .......#....... ....#######.... ..............."
        case .app?: "...#########... ..#.........#.. ..#.#######.#.. ..#.#.....#.#.. ..#.#.....#.#.. ..#.#.....#.#.. ..#.#######.#.. ..#.........#.. ..#...###...#.. ..#..#...#..#.. ..#..#.#.#..#.. ..#..#...#..#.. ..#...###...#.. ..#.........#.. ...#########..."
        default: ".........##.... .........#.##.. .........#...#. .........#....# .........#....# .........#...#. ...#####.#..#.. ..#....#.#..... ..#.....##..... ..#......#..... ...##...##..... ..##.#####..... .#..#.......... .#..#.......... ..##..........."
        }
    }

    /// A strip of a display, 96 by 32: four pictures at a time and the name of one below.
    static let muvo = Firmware(title: "", visible: 2, home: [
        Entry("Music", .menu([Entry("Playlists", .playlists), Entry("Albums", .albums), Entry("Artists", .artists), Entry("All Songs", .songs)]), .music),
        Entry("Play Mode", .menu([Entry("Shuffle", .shuffle), Entry("Repeat", .repeats)]), .shuffle), Entry("Settings", .menu([Entry("Key Click", .clicker), Entry("Backlight", .backlight), Entry("Clickabilly", .app)]), .settings),
        Entry("FM Radio", .radio, .radio), Entry("Voice", .empty("No recordings"), .voice),
    ], screen: { now in
        var picture = Picture()
        var lcd = Pixels(96, 32, [0x0B1712])
        let words = PixelFont.plain12
        func arrows(_ y: Int) {
            lcd.picture("....# ...## ..### .#### ..### ...## ....#", 1, y, 1)
            lcd.picture("#.... ##... ###.. ####. ###.. ##... #....", 90, y, 1)
        }
        if now.page == .home, now.message == nil {
            let first = min(max(now.selection - 1, 0), max(now.rows.count - 4, 0))
            for slot in 0..<4 where now.rows.indices.contains(first + slot) {
                lcd.picture(muvoIcon(now.rows[first + slot].icon), slot * 24 + 4, 2)
                if first + slot == now.selection { lcd.invert(slot * 24, 0, 24, 19) }
            }
            lcd.text(now.rows[min(now.selection, now.rows.count - 1)].title, in: 8, 20, 80, words, .centre)
            arrows(23)
        } else if now.page == .playing, let track = now.track {
            if let volume = now.volume {
                lcd.text("Volume", 2, 2, words)
                lcd.text("\(Int(volume * 25 + 0.5))", in: 60, 2, 34, words, .trailing)
                for bar in 0..<24 { lcd.fill(bar * 4, bar < Int(volume * 24 + 0.5) ? 18 : 27, 3, bar < Int(volume * 24 + 0.5) ? 12 : 3) }
            } else {
                if now.isPlaying { lcd.picture("#.... ##... ###.. ####. ##### ####. ###.. ##... #....", 0, 4) } else { lcd.picture("##.##*9", 0, 4) }
                let time = Showing.long(now.elapsed)
                lcd.text(time, 8, 0, .bold14)
                if now.isScrubbing { lcd.invert(7, 0, PixelFont.bold14.width(time) + 2, 16) }
                lcd.frame(81, 3, 14, 8)
                lcd.fill(80, 5, 1, 4)
                for bar in 0..<3 where now.battery > Double(bar) * 0.3 + 0.04 { lcd.fill(91 - bar * 4, 5, 2, 4) }
                if now.shuffle { lcd.picture("##...#. ..#.### ..##.#. ##..###", 86, 13) }
                if now.repeatMode != .off { lcd.picture(now.repeatMode == .one ? ".####.# #.##.## #.##.#. .####.." : ".####.# #....## #....#. .####..", 77, 13) }
                lcd.picture("....## ....#.# ....#.. ....#.. .####.. #####.. .###...", 1, 21)
                if lcd.text("\(track.title) - \(track.artist)", in: 10, 19, 86, words, slide: now.age) { picture.isMoving = true }
            }
        } else if let message = now.message ?? (now.page == .playing ? "No track" : nil) {
            message.wrapped(to: 92, .plain10).prefix(2).enumerated().forEach { lcd.text($1, in: 2, 4 + $0 * 13, 92, .plain10, .centre) }
        } else {
            for (line, entry) in now.window(2).enumerated() {
                let y = line * 16, said = short(entry.row.value), value = said.isEmpty ? 0 : words.width(said) + 3
                if value > 0 { lcd.gear(1, y + 4) } else if !entry.row.opens { lcd.picture("....## ....#.# ....#.. ....#.. .####.. #####.. .###...", 1, y + 4) } else { lcd.picture(".##..... #..##### #......# #......# #......# ########", 1, y + 4) }
                if lcd.text(entry.row.title, in: 12, y + 2, 80 - value, words, slide: entry.isSelected ? now.age : nil) { picture.isMoving = true }
                if value > 0 { lcd.text(said, in: 93 - value, y + 2, value, words, .trailing) }
                if entry.isSelected { lcd.invert(0, y, 95, 16) }
            }
            if now.rows.count > 2 {
                let length = max(64 / now.rows.count, 4)
                lcd.fill(95, (32 - length) * now.top / max(now.rows.count - 2, 1), 1, length)
            }
        }
        if let place = now.racing { lcd.badge("\(place)", .bold12) }
        if let notice = now.notice {
            lcd.fill(0, 0, 96, 32, 0)
            notice.wrapped(to: 92, .plain10).prefix(2).enumerated().forEach { lcd.text($1, in: 2, 4 + $0 * 13, 92, .plain10, .centre) }
        }
        picture.drawing.lcd(lcd)
        return picture
    }).with {
        // The scroller is all there is: it turns, and pressing it opens the menu. Play also goes back.
        $0.playingKeys = [.up: .previous, .down: .next, .select: .home]
        $0.menuKeys = [.play: .menu]
        $0.showsVolume = true
        $0.tuner = Tuner { now in
            guard let radio = now.radio else { return Picture() }
            var picture = Picture(), lcd = Pixels(96, 32, [0x0B1712])
            let small = PixelFont.plain10
            if let volume = now.volume {
                lcd.text("Volume", 2, 2, .plain12)
                lcd.text("\(Int(volume * 25 + 0.5))", in: 60, 2, 34, .plain12, .trailing)
                for bar in 0..<24 { lcd.fill(bar * 4, bar < Int(volume * 24 + 0.5) ? 18 : 27, 3, bar < Int(volume * 24 + 0.5) ? 12 : 3) }
            } else {
                let wide = PixelFont.bold16.width(radio.written)
                lcd.text(radio.written, 1, 0, .bold16)
                lcd.text("MHz", wide + 4, 5, small)
                lcd.text(radio.preset.map { String(format: "%02d", $0) } ?? "--", in: 78, 0, 17, .bold12, .trailing)
                if radio.isMuted { lcd.muted(64, 5) }
                lcd.fill(0, 17, 96, 1)
                picture.isMoving = lcd.text(radio.words, in: 1, 19, 94, .plain12, .leading, slide: now.age)
            }
            if let notice = now.notice {
                lcd.fill(0, 0, 96, 32, 0)
                notice.wrapped(to: 92, small).prefix(2).enumerated().forEach { lcd.text($1, in: 2, 4 + $0 * 13, 92, small, .centre) }
            }
            picture.drawing.lcd(lcd)
            return picture
        }
    }
}

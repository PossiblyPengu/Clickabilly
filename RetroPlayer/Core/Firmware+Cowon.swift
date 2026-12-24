import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

extension Firmware {
    // MARK: Cowon D2, 2006

    private static let slate: Tint = 0x6E7F87, pencil: Tint = 0x6B6E72

    /// A grey button with a hard shadow at its right and below.
    private static func plate(_ d: inout Drawing, _ r: CGRect, _ alpha: Double = 1) {
        d.group(alpha: alpha) { d in
            d.fill(CGRect(r.minX + 1.5, r.minY + 1.5, r.width, r.height), .black(0.42))
            d.fill(r, .down(r, at: [(0, 0xF7F7F8), (0.35, 0xE3E4E6), (1, 0xC3C5C8)]))
            d.stroke(.rect(r), 0x9FA2A6, 0.8)
            d.stroke(.rect(r.insetBy(dx: 0.9, dy: 0.9)), .white(0.7), 0.6)
        }
    }

    /// The eight pictures of its main menu.
    private static func cowonIcon(_ d: inout Drawing, _ name: String, _ r: CGRect) {
        let s = r.width / 48, x = r.minX, y = r.minY
        func at(_ px: Double, _ py: Double, _ w: Double, _ h: Double) -> CGRect { CGRect(x + px * s, y + py * s, w * s, h * s) }
        let tile = Form.round(r, 4 * s)
        d.group(blur: 1.2 * s) { $0.fill(tile.moved(0.6 * s, 1.2 * s), .black(0.45)) }
        func rainbow(_ cx: Double, _ cy: Double, _ radius: Double) {
            d.fill(.circle(x + cx * s, y + cy * s, radius * s), .conic(Ink.stops([(0, 0xE9EDF0), (0.12, 0xBFC6CC), (0.3, 0xF6F8F9), (0.5, 0xB7E3C8), (0.58, 0xF4E6A6), (0.66, 0xF2B7C4), (0.74, 0xBBD3F1), (0.85, 0xE3E7EA), (1, 0xE9EDF0)]), CGPoint(x: x + cx * s, y: y + cy * s)))
        }
        switch name {
        case "Music":
            d.fill(tile, .down(r, 0xFFFFFF, 0xD9DBDE))
            d.group(clip: .rect(at(4, 4, 40, 19))) { _ in }
            var disc = Drawing()
            swap(&disc, &d)
            rainbow(24, 23, 17.5)
            swap(&disc, &d)
            d.group(clip: .rect(at(4, 4, 40, 19.5))) { $0.add(disc) }
            d.group(clip: .rect(at(4, 4, 40, 19.5))) { $0.fill(.circle(x + 24 * s, y + 23 * s, 8 * s), 0x1B1C1F); $0.fill(.circle(x + 24 * s, y + 23 * s, 4 * s), 0xE6E8EA) }
            for (slot, sign) in [Sign.back(at(9.5, 32.6, 3, 4)), Sign.play(at(22.5, 32.6, 3.4, 4)), Sign.play(at(35.5, 32.6, 3, 4))].enumerated() {
                d.fill(at(5.5 + Double(slot) * 12.6, 29.5, 11.4, 10), .down(at(0, 29.5, 10, 10), 0x5B5E63, 0x101113))
                d.fill(sign, .white(0.9))
            }
        case "Video":
            d.fill(tile, .down(r, 0x7A6BC0, 0x4B3D93))
            d.group(clip: tile) { d in
                d.fill(at(0, 0, 48, 13), 0xF4F5F6)
                for stripe in 0..<7 { d.fill(.polygon([(x + Double(stripe * 8 - 4) * s, y), (x + Double(stripe * 8) * s, y), (x + Double(stripe * 8 + 4) * s, y + 6 * s), (x + Double(stripe * 8) * s, y + 6 * s)]), 0x17181A) }
                for stripe in 0..<7 { d.fill(.polygon([(x + Double(stripe * 8) * s, y + 7 * s), (x + Double(stripe * 8 + 4) * s, y + 7 * s), (x + Double(stripe * 8) * s, y + 13 * s), (x + Double(stripe * 8 - 4) * s, y + 13 * s)]), 0x17181A) }
                d.fill(.circle(x + 33 * s, y + 34 * s, 19 * s), .slant(at(14, 15, 38, 38), 0xFFFFFF, 0xC9CCD0))
                for angle in stride(from: -90.0, to: 270, by: 90) { d.fill(.circle(x + (33 + cos(angle * .pi / 180) * 10.5) * s, y + (34 + sin(angle * .pi / 180) * 10.5) * s, 4.6 * s), 0x7A4B35) }
                d.fill(.circle(x + 33 * s, y + 34 * s, 3 * s), 0xE1E3E6)
            }
        case "Picture":
            d.fill(tile, .down(r, 0x6F7278, 0x4C4F55))
            d.fill(.box(at(0, 40, 48, 8), 0, 0, 4 * s, 4 * s), .down(at(0, 40, 48, 8), 0xF3F4F5, 0xA9ACB0))
            for (radius, tint) in [(15.0, Tint(0x2A2B2E)), (12, 0x55585D), (10, 0x0F1013), (6, 0x33264A), (3, 0x5B4B8C)] { d.fill(.circle(x + 24 * s, y + 20 * s, radius * s), tint) }
            d.fill(.oval(at(18, 13, 6, 4)), .white(0.55))
        case "Text":
            d.fill(tile, .down(r, 0xD9A866, 0xB98343))
            d.fill(at(5, 5, 37, 41), 0xFDFDFC)
            for line in 0..<7 { d.fill(at(8, 13 + Double(line) * 4.6, 31, 0.5), 0xC9CED4) }
            d.fill(at(11, 5, 0.6, 41), 0xE79A9A)
            d.fill(.round(at(14, 0, 20, 7), 1.5 * s), .down(at(14, 0, 20, 7), 0x3D3F44, 0x141517))
            d.turned(-32, about: CGPoint(x: x + 34 * s, y: y + 20 * s)) { $0.fill(.round(at(24, 17.5, 22, 6), 1 * s), 0xEE8420); $0.fill(.polygon([(x + 24 * s, y + 17.5 * s), (x + 24 * s, y + 23.5 * s), (x + 18 * s, y + 20.5 * s)]), 0x8E9196) }
        case "FM Radio":
            d.fill(tile, .down(r, 0xFAFAFA, 0xD3D5D8))
            d.fill(at(4, 4, 40, 9), .down(at(4, 4, 40, 9), 0xB79B84, 0xD8C3B0))
            for tick in 0..<12 { d.fill(at(7 + Double(tick) * 3, 7, 0.5, 3), 0x6B5140) }
            d.fill(at(23.3, 3, 1.4, 11), 0xE02A2A)
            d.fill(.circle(x + 24 * s, y + 31 * s, 12.6 * s), 0xE9EBED)
            d.stroke(.arc(x + 24 * s, y + 31 * s, inner: 11.4 * s, outer: 12 * s, from: 180, to: 260), 0x35B6E4, 1 * s)
            d.fill(.circle(x + 24 * s, y + 31 * s, 10 * s), .slant(at(14, 21, 20, 20), 0x9A9DA2, 0x4A4C50))
            for side in [3.0, 38] { for hole in 0..<5 { d.fill(.circle(x + (side + Double(hole % 3) * 2.6) * s, y + (28 + Double(hole / 3) * 3.4) * s, 0.8 * s), 0x6D7075) } }
        case "Record":
            d.fill(tile, .down(r, 0xD5D7DA, 0xA9ACB1))
            for row in 0..<8 where row < 3 || row > 4 { for column in 0..<10 { d.fill(.circle(x + (3 + Double(column) * 4.7) * s, y + (3 + Double(row) * 6) * s, 1.1 * s), 0x7B7E83) } }
            d.fill(at(0, 14, 48, 20), .across(at(0, 14, 48, 20), 0x0B0B0C, 0x4A4B4F, 0xE8E9EB, 0x4A4B4F, 0x0B0B0C))
            d.fill(.circle(x + 24 * s, y + 24 * s, 6.6 * s), .slant(at(17, 17, 14, 14), 0xF05050, 0xB01212))
            d.text("R", at(17.4, 18, 13.2, 12), Typeface(.neueBold, 9 * s), .white(), .centre)
        case "Utilities":
            d.fill(.box(at(6, 1, 40, 40), 3 * s, 3 * s, 2 * s, 2 * s), .down(r, 0x7CC1F1, 0x3C8FD8))
            d.fill(at(6, 3, 30, 34), 0xF1F3F5)
            d.fill(at(9, 7, 26, 6), 0x17181A)
            for key in 0..<8 { d.fill(.round(at(10 + Double(key % 4) * 6.4, 16 + Double(key / 4) * 5, 4.6, 3.4), 0.8 * s), 0xB9C0C7) }
            d.fill(.box(at(1, 24, 46, 24), 2 * s, 2 * s, 3 * s, 3 * s), .down(at(1, 24, 46, 24), 0x68B4EE, 0x1E74CB))
        default:
            d.fill(tile, .down(r, 0x55575B, 0x1D1E20))
            for (cx, cy) in [(5.0, 5.0), (43, 5), (5, 43), (43, 43)] { d.fill(.circle(x + cx * s, y + cy * s, 2 * s), 0xC9CCD0) }
            for tooth in 0..<12 { d.turned(Double(tooth) * 30, about: CGPoint(x: x + 24 * s, y: y + 24 * s)) { $0.fill(at(21, 5, 6, 10), 0xE7E9EB) } }
            d.fill(.joined(.circle(x + 24 * s, y + 24 * s, 15 * s), .circle(x + 24 * s, y + 24 * s, 7 * s)), .slant(r, 0xFBFBFC, 0xAEB2B7))
            d.stroke(.circle(x + 24 * s, y + 24 * s, 3.4 * s), 0xDFE1E4, 1.6 * s)
        }
    }

    static let cowon = Firmware(title: "", visible: 5, home: [
        Entry("Music", .menu([Entry("Playlists", .playlists, .folder), Entry("Artists", .artists, .folder), Entry("Albums", .albums, .folder), Entry("Songs", .songs, .folder), Entry("Shuffle All", .shuffleSongs, .music)]), .music),
        Entry("Video", .empty("No video files"), .videos), Entry("Picture", .empty("No pictures"), .photos), Entry("Text", .empty("No text files"), .notes),
        Entry("FM Radio", .radio, .radio), Entry("Record", .empty("No recordings"), .voice), Entry("Utilities", .menu([Entry("Clickabilly", .app, .app)]), .calculator),
        Entry("Settings", .menu([Entry("Shuffle", .shuffle, .shuffle), Entry("Repeat", .repeats, .shuffle), Entry("Beep", .clicker, .settings), Entry("Backlight", .backlight, .power), Entry("Clickabilly", .app, .app)]), .settings),
    ], screen: { now in
        var d = Drawing(), picture = Picture()
        let all = CGRect(0, 0, 320, 240)
        d.fill(all, .down(all, at: [(0, 0xFFFFFF), (0.2, 0xF2F3F4), (1, 0xBFC0C2)]))
        // Time, volume, lock and battery.
        d.text(now.clock, CGRect(7, 2, 80, 20), Typeface(.neueMedium, 16), slate)
        d.fill(.polygon([(233, 10), (237.5, 10), (244.5, 4.5), (244.5, 19.5), (237.5, 14.5), (233, 14.5)]), .white())
        d.stroke(.polygon([(233, 9.7), (237.5, 9.7), (244.5, 4.5), (244.5, 19.5), (237.5, 14.5), (233, 14.5)]), slate, 1)
        d.text("\(Int((now.volume ?? now.level) * 50 + 0.5))", CGRect(248, 2, 22, 20), Typeface(.neueMedium, 15), slate)
        d.stroke(.round(CGRect(273.5, 11, 10, 8.5), 1), slate, 1)
        d.stroke(.path([.move(CGPoint(x: 275.5, y: 11)), .line(CGPoint(x: 275.5, y: 8)), .curve(CGPoint(x: 275.5, y: 4.2), CGPoint(x: 281.5, y: 4.2), CGPoint(x: 281.5, y: 8)), .line(CGPoint(x: 281.5, y: 11))]), slate, 1)
        d.stroke(.rect(CGRect(294.5, 7.5, 19, 9)), slate, 1)
        d.fill(CGRect(292, 10, 2, 4), slate)
        d.fill(CGRect(296.5 + 15 * (1 - now.battery), 9.5, 15 * now.battery, 5), slate)
        /// The buttons along the bottom.
        func button(_ slot: Int, _ words: String, _ action: Target.Action, _ draw: (inout Drawing, CGRect) -> Void) {
            let r = CGRect(5 + Double(slot) * 80, 211, 69, 32)
            plate(&d, r)
            draw(&d, CGRect(at: r.minX + 14, 225, 15, 15))
            d.text(words, CGRect(r.minX + 23, 216, 44, 18), Typeface(.neueBold, 7.6), 0x55585C, .centre)
            picture.targets.append(.init(area: r.insetBy(dx: -4, dy: -3), action: action, label: words.capitalized))
        }
        func folder(_ d: inout Drawing, _ r: CGRect) { d.stroke(.polygon([(r.minX, r.minY + 1), (r.minX + 5, r.minY + 1), (r.minX + 7, r.minY + 4), (r.maxX, r.minY + 4), (r.maxX, r.maxY), (r.minX, r.maxY)]), pencil, 1.3) }
        func big(_ d: inout Drawing, _ r: CGRect) { d.text("M", r.insetBy(dx: -4, dy: -3), Typeface(.neueMedium, 18), pencil, .centre) }
        func gear(_ d: inout Drawing, _ r: CGRect) { d.fill(Icon.settings.forms(r.insetBy(dx: -1, dy: -1)), pencil) }
        func cross(_ d: inout Drawing, _ r: CGRect) { d.stroke(.path([.move(CGPoint(x: r.minX + 1, y: r.minY + 1)), .line(CGPoint(x: r.maxX - 1, y: r.maxY - 1)), .move(CGPoint(x: r.maxX - 1, y: r.minY + 1)), .line(CGPoint(x: r.minX + 1, y: r.maxY - 1))]), pencil, 2.4) }
        func tally(_ place: Int, _ count: Int, _ y: Double) { d.text("[" + String(format: "%04d", place) + "/" + String(format: "%04d", count) + "]", CGRect(230, y, 85, 11), Typeface(.neue, 8), slate, .trailing) }
        if now.page == .home, now.message == nil {
            for (index, row) in now.rows.enumerated() where index < 8 {
                let x = 40 + Double(index % 4) * 80, y = 77 + Double(index / 4) * 100, isChosen = index == now.selection, size = isChosen ? 58.0 : 48
                if isChosen {
                    let box = Form.round(CGRect(at: x, y, 58, 58), 6)
                    d.group(blur: 1.6) { $0.fill(box.moved(1, 1.6), .black(0.4)) }
                }
                cowonIcon(&d, row.title, CGRect(at: x, y, size, size))
                d.text(row.title, CGRect(at: x, y + 42, 82, 17), Typeface(.neue, 12.5), 0x5F6266, .centre)
                picture.targets.append(.init(area: CGRect(at: x, y + 8, 78, 94), action: .row(index), label: row.title))
            }
        } else if now.page == .playing, let track = now.track {
            if let place = now.place, let count = now.count { tally(place, count, 25) }
            let frame = CGRect(20, 38, 94, 94)
            d.fill(frame, .white())
            d.cover(frame.insetBy(dx: 1, dy: 1))
            d.stroke(.rect(frame), 0x3E5F7D, 0.9)
            for (y, tint) in [(50.0, Tint(0x8CC21F)), (68, 0x3E9BE8), (86, 0x55585C)] {
                switch y {
                case 50:
                    d.fill(.circle(134, y, 7), .slant(CGRect(at: 134, y, 14, 14), tint.lighter(0.3), tint.darker(0.15)))
                    d.stroke(.circle(134, y, 2.6), .white(), 1.4)
                case 68: d.fill(Icon.person.forms(CGRect(at: 135, y, 15, 15)), tint)
                default: d.fill(Sign.note(CGRect(at: 134, y, 12, 13)), tint)
                }
            }
            // Title, artist, album.
            for (y, name) in [(50.0, track.title), (68, track.artist), (86, track.album)] { d.text(name, CGRect(146, y - 10, 166, 20), Typeface(.neue, 13.5), 0x595C60, .leading, .slide) }
            for (slot, x) in [127.0, 170, 213].enumerated() {
                let r = CGRect(x, 109, 40, 17)
                d.stroke(.rect(r), 0x8C8F93, 0.9)
                d.stroke(.rect(r.insetBy(dx: 1, dy: 1)), .white(0.6), 0.6)
                switch slot {
                case 0: d.fill(Sign.loop(CGRect(at: x + 20, 117.5, 13, 8)), pencil.faded(now.repeatMode == .off ? 0.4 : 1))
                case 1: d.fill(Sign.shuffle(CGRect(at: x + 20, 117.5, 16, 8)), pencil.faded(now.shuffle ? 1 : 0.4))
                default: d.text(now.repeatMode == .one ? "1" : "All", r, Typeface(.neueBold, 10), pencil, .centre)
                }
            }
            picture.targets.append(.init(area: CGRect(168, 101, 44, 34), action: .key(.shuffle), label: "Shuffle"))
            picture.targets.append(.init(area: CGRect(124, 101, 44, 34), action: .key(.repeats), label: "Repeat"))
            // Whether it plays, with its meters at both sides.
            if now.isPlaying {
                d.stroke(Sign.play(CGRect(at: 162, 146, 12, 14))[0], pencil, 1)
                for side in 0..<2 { for column in 0..<28 { for row in 0..<4 {
                    let t = now.elapsed.rounded(.down), loud = Int(20 + 8 * sin(t * 2.1 + Double(side)) + 0.5)
                    let place = side == 0 ? 27 - column : column
                    d.fill(CGRect((side == 0 ? 35 : 200) + Double(column) * 3, 140 + Double(row) * 3.2, 1.7, 1.3), pencil.faded(place < loud ? 0.75 : 0.28))
                } } }
            } else { for x in [157.0, 163.5] { d.stroke(.rect(CGRect(x, 139, 3.4, 14)), pencil, 0.9) } }
            let bar = CGRect(20.5, 158.5, 279, 11), full = CGRect(21, 159, 278 * now.fraction, 10)
            d.fill(bar, .down(bar, 0xC9CBCD, 0xDCDEDF))
            d.stroke(.rect(bar), 0xAEB1B4, 0.8)
            d.fill(full, .down(full, 0xFFC93A, 0xF29A0A))
            if now.isScrubbing { d.fill(CGRect(at: full.maxX, 164, 3, 17), pencil) }
            picture.targets.append(.init(area: CGRect(10, 147, 300, 32), action: .scrub, label: "Position", inset: 11))
            d.text(Showing.long(now.elapsed), CGRect(23, 171, 90, 18), Typeface(.neueMedium, 15), slate)
            d.text(Showing.long(now.duration), CGRect(208, 171, 90, 18), Typeface(.neueMedium, 15), slate, .trailing)
            // The state of its sound settings.
            for (slot, pair) in [("320KB", "44KH"), ("NOR", ""), ("BBE+", "0"), ("M3B", "0"), ("3DS", "0"), ("STE", "0"), ("MPE", "OFF")].enumerated() {
                let x = 43 + Double(slot) * 40.5
                d.text(pair.0, CGRect(at: x, 197, 38, 8), Typeface(.neueMedium, 6.6), 0x7A7D81, .centre)
                d.text(pair.1, CGRect(at: x, 205, 38, 8), Typeface(.neueMedium, 6.6), 0x7A7D81, .centre)
                if slot == 1 { for tick in 0..<5 { d.fill(CGRect(x - 8 + Double(tick) * 3.6, 203, 1.8, 4), 0xF2A01E) } }
                if slot > 0 { d.fill(CGRect(x - 20.5, 193, 0.8, 14), 0x9A9DA1) }
            }
            // Buttons that come up at a touch and fade away.
            let fresh = now.isPlaying ? min(max(5 - now.age, 0), 1) : 1.0
            for (r, sign, key, label) in [(CGRect(4, 83, 37, 45), Sign.rewind(CGRect(at: 22, 105, 18, 11)), Device.Key.previous, "Previous"), (CGRect(138, 83, 52, 45), now.isPlaying ? Sign.pause(CGRect(at: 164, 105, 12, 13)) : Sign.play(CGRect(at: 165, 105, 12, 14)), .play, "Play or pause"), (CGRect(279, 83, 37, 45), Sign.forward(CGRect(at: 298, 105, 18, 11)), .next, "Next")] {
                if fresh > 0 {
                    plate(&d, r, 0.72 * fresh)
                    d.fill(sign, Tint(0x66696D, fresh))
                }
                picture.targets.append(.init(area: key == .play ? CGRect(116, 38, 152, 62) : key == .previous ? CGRect(0, 40, 114, 100) : CGRect(270, 40, 50, 100), action: .key(key), label: label))
            }
            picture.targets.append(.init(area: CGRect(118, 128, 90, 24), action: .key(.play), label: "Play or pause"))
            button(0, "BROWSER", .key(.menu), folder)
            button(1, "SETTINGS", .key(.options), gear)
            button(2, "MENU", .key(.home), big)
            button(3, "CLOSE", .key(.menu), cross)
        } else if now.page == .radio, let radio = now.radio {
            // It named the country in the second box, which has the station now.
            for (r, words) in [(CGRect(158, 36, 70, 21), radio.isMuted ? "MUTE" : radio.isStereo ? "STEREO" : "MONO"), (CGRect(232, 36, 83, 21), radio.isSeeking ? "Scanning" : radio.station ?? "")] {
                d.fill(r, .down(r, 0xE9EAEC, 0xDCDEE0))
                d.stroke(.rect(r), 0xB9BCBF, 0.8)
                d.text(words, r.insetBy(dx: 4, dy: 0), Typeface(.neue, 11.5), 0x55585C, .centre, .slide)
            }
            if let preset = radio.preset {
                d.text(String(format: "[%02d/%02d]", preset, radio.presets.count), CGRect(39, 77, 56, 12), Typeface(.neueMedium, 7.5), 0x3E4246, .centre)
                let r = CGRect(43, 91, 49, 29)
                plate(&d, r, 0.85)
                d.text(String(format: "CH %02d", preset), r, Typeface(.neue, 12), 0x55585C, .centre)
            }
            // Raised silver numbers.
            for (words, r, size) in [(radio.written + "0", CGRect(92, 80, 146, 56), 44.0), ("MHz", CGRect(237, 104, 41, 24), 15)] {
                d.group(blur: 0.9) { $0.text(words, r.offsetBy(dx: 1.5, dy: 1.8), Typeface(.helveticaBold, size), .black(0.6), .centre) }
                d.text(words, r.offsetBy(dx: -0.8, dy: -0.8), Typeface(.helveticaBold, size), .white(), .centre)
                d.text(words, r.offsetBy(dx: 0.5, dy: 0.5), Typeface(.helveticaBold, size), 0xA9ADB2, .centre)
                d.text(words, r, Typeface(.helveticaBold, size), 0xD5D8DC, .centre)
            }
            for (r, sign, key, label) in [(CGRect(4, 91, 36, 43), Sign.rewind(CGRect(at: 22, 112, 17, 10)), Device.Key.previous, "Previous"), (CGRect(280, 91, 36, 43), Sign.forward(CGRect(at: 298, 112, 17, 10)), .next, "Next")] {
                plate(&d, r)
                d.fill(sign, 0x66696D)
                picture.targets.append(.init(area: r.insetBy(dx: -4, dy: -10), action: .key(key), label: label))
            }
            picture.targets.append(.init(area: CGRect(94, 74, 184, 60), action: .key(.play), label: "Mute"))
            // The band in green with a tick for every step of a fifth, and grey where it ends.
            let bar = CGRect(20, 137, 280, 24), band = CGRect(28, 137.6, 264, 22.8), middle = CGRect(28, 145, 264, 8)
            d.fill(bar, .down(bar, 0xE9EAEC, 0xD3D5D8))
            d.fill(band, .down(band, 0xB4E23A, 0x9FD321))
            d.fill(CGRect(band.minX, 148.6, band.width, 0.9), 0x5F6C3A)
            d.ruler(middle, from: 87.5, to: 108, each: 0.25, long: 4, short: 0.55, stands: false, 0x5F6C3A, 0.7)
            d.stroke(.rect(bar), 0x9DA0A4, 0.9)
            d.fill(CGRect(band.minX + band.width * radio.share() - 1.3, 137.6, 2.6, 22.8), 0xE01B1B)
            picture.targets.append(.init(area: CGRect(28, 134, 264, 34), action: .dial(-20.5), label: "Frequency"))
            d.text("87.50", CGRect(20, 164, 60, 18), Typeface(.neueMedium, 14), slate)
            d.text("108.00", CGRect(240, 164, 60, 18), Typeface(.neueMedium, 14), slate, .trailing)
            d.text(radio.title, CGRect(76, 165, 168, 17), Typeface(.neue, 13), 0x595C60, .centre, .slide)
            d.text(radio.artist, CGRect(76, 181, 168, 16), Typeface(.neue, 11.5), slate, .centre, .slide)
            button(0, "PRESET", .key(.presets)) { d, r in d.waves(r.midX, r.midY, 9, pencil) }
            button(1, radio.byPresets ? "ON PRESET" : "MANUAL", .key(.tuning)) { d, r in d.fill(Sign.list(r.insetBy(dx: 1, dy: 2)), pencil) }
            button(2, "MENU", .key(.home), big)
            button(3, "CLOSE", .key(.menu), cross)
        } else {
            let head = CGRect(5, 24, 309, 20)
            d.fill(head, .white(0.35))
            d.stroke(.rect(head), .black(0.09), 0.8)
            d.fill(.polygon([(12, 30), (17, 30), (18.5, 32), (25, 32), (25, 34), (14, 34), (12, 39)]), pencil)
            d.fill(.polygon([(15, 35), (28, 35), (24.5, 40), (12, 40)]), pencil)
            d.text(now.title.uppercased(), CGRect(33, 24, 190, 20), Typeface(.neue, 12.5), 0x55585C, .leading, .slide)
            if now.message == nil { tally(now.selection + 1, now.rows.count, 33) }
            let area = CGRect(19, 46, 240, 162)
            if let message = now.message ?? (now.page == .playing ? "No file is playing" : nil) {
                d.text(message, CGRect(30, 90, 220, 60), Typeface(.neue, 14), 0x5F6266, .centre, .wrap)
            } else {
                let rows = now.rows, selection = now.selection
                picture.scroller = Scroller(area: area, rowHeight: 32.4) { index in
                    var d = Drawing()
                    guard rows.indices.contains(index) else { return d }
                    let row = rows[index], ink: Tint = 0x5B5E62
                    if index == selection { d.fill(CGRect(0, 0, 240, 29), .down(CGRect(0, 0, 240, 29), 0xB4EBEE, 0x9CDDE2)) }
                    let icon = CGRect(7, 7.5, 13, 14)
                    if row.opens || row.icon == .folder { d.fill(Icon.folder.forms(icon), 0x6B6E72) } else { d.fill((row.icon ?? .music).forms(icon), row.isCurrent ? 0xF08A12 : ink) }
                    d.text(row.title, CGRect(26, 0, row.value.isEmpty ? 208 : 142, 29), Typeface(.neue, 13.5), ink)
                    d.text(row.value, CGRect(150, 0, 84, 29), Typeface(.neueMedium, 12), 0x2C8790, .trailing)
                    d.fill(CGRect(0, 30, 240, 0.9), 0x7D8084)
                    d.fill(CGRect(0, 31, 240, 0.7), .white(0.7))
                    return d
                }
            }
            d.fill(CGRect(10, 48, 0.9, 157), 0xA7AAAD)
            if now.rows.count > 5 {
                let length = max(150 * 5 / Double(now.rows.count), 16), r = CGRect(6, 50 + (150 - length) * Double(now.selection) / Double(max(now.rows.count - 1, 1)), 9, length)
                d.fill(r, 0xE4E5E7)
                d.stroke(.rect(r), 0x85888C, 0.9)
            }
            for (slot, item) in [("Page up", Device.Key.pageUp), ("Open", .select), ("Back", .menu), ("Page down", .pageDown)].enumerated() {
                let r = CGRect(270, 49 + Double(slot) * 41.7, 44, 31), x = r.midX, y = r.midY
                plate(&d, r)
                switch slot {
                case 0: for shift in [-3.4, 2.2] { d.fill(Sign.chevronUp(CGRect(at: x, y + shift, 11, 5), 1.7), pencil) }
                case 1: d.fill(Sign.chevron(CGRect(at: x, y, 6, 11), 1.7), pencil)
                case 2: d.turned(180, about: CGPoint(x: x, y: y)) { $0.fill(Sign.chevron(CGRect(at: x, y, 6, 11), 1.7), pencil) }
                default: for shift in [-2.2, 3.4] { d.fill(Sign.chevronDown(CGRect(at: x, y + shift, 11, 5), 1.7), pencil) }
                }
                picture.targets.append(.init(area: r.insetBy(dx: -6, dy: -4), action: .key(item.1), label: item.0))
            }
            button(0, "BROWSER", .key(.menu), folder)
            button(1, "SETTINGS", .key(.options), gear)
            button(2, "MENU", .key(.home), big)
            if now.track != nil { button(3, "PLAYING", .nowPlaying) { d, r in d.fill(Sign.play(r.insetBy(dx: 2, dy: 1)), pencil) } }
        }
        if let place = now.racing { d.badge("\(place)", in: all, Typeface(.neueBold, 34)) }
        if let notice = now.notice { d.banner(notice, in: all, Typeface(.neueMedium, 12)) }
        picture.drawing = d
        return picture
    }).with {
        $0.homeColumns = 4
        $0.homeKeys = [.left: .up, .right: .down]
        $0.tuner = Tuner(list: "Preset List")
    }
}

import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

extension Firmware {
    // MARK: Palm Zire 71, 2003

    private static let palmBlue: Tint = 0x0E62CB

    /// Its one typeface, plain or bold. Sizes are for the 160 by 160 grid that everything is laid out on.
    private static func palm(_ d: inout Drawing, _ words: String, _ rect: CGRect, _ size: Double = 9.4, _ tint: Tint = 0x000000, _ side: Drawing.Side = .leading, bold: Bool = false, slides: Bool = false) {
        for shift in bold ? [-0.22, 0.22] : [0] { d.text(words, rect.offsetBy(dx: shift, dy: 0), Typeface(.humanist, size), tint, side, slides ? .slide : .cut) }
    }

    /// A white button with round corners and a thin outline.
    private static func palmButton(_ d: inout Drawing, _ words: String, _ rect: CGRect) {
        d.fill(.round(rect, 3), .white())
        d.stroke(.round(rect, 3), .black(), 0.7)
        palm(&d, words, rect, 9.4, .black(), .centre)
    }

    /// Small tilted pictures, each on a blue plate.
    private static func palmIcon(_ d: inout Drawing, _ name: String, _ x: Double, _ y: Double) {
        d.fill(.oval(CGRect(at: x, y + 4.6, 23, 11)), .down(CGRect(at: x, y + 4.6, 23, 11), 0x4B88B8, 0x1F5480))
        let ink: Tint = 0x23262C
        func card(_ tint: Tint, _ w: Double = 13, _ h: Double = 13, tilt: Double = -6, _ draw: (inout Drawing) -> Void = { _ in }) {
            d.turned(tilt, about: CGPoint(x: x, y: y)) { d in
                d.fill(.round(CGRect(at: x + 0.9, y + 0.7, w, h), 1), .black(0.45))
                d.fill(.round(CGRect(at: x, y - 0.5, w, h), 1), tint)
                d.stroke(.round(CGRect(at: x, y - 0.5, w, h), 1), ink, 0.7)
                draw(&d)
            }
        }
        func lines(_ d: inout Drawing, from left: Double = -3, _ rows: [Double], _ width: Double = 7, _ tint: Tint = 0x3E444C) { for row in rows { d.fill(CGRect(x + left, y + row, width, 0.8), tint) } }
        switch name {
        case "Address":
            card(0xF6F1DF, 14, 12) { d in
                d.fill(CGRect(x - 7, y - 6.5, 2.4, 12), 0xB23A33)
                d.fill(.circle(x - 1.4, y - 2, 1.7), 0xCB8E5A)
                d.fill(.oval(CGRect(x - 3.8, y + 0.2, 5, 4)), 0x3E6FB0)
                lines(&d, from: 2.4, [-3, -0.8, 1.4], 3.6)
            }
        case "Calc":
            card(0xE8ECF0, 13, 13) { d in
                for (dx, dy, words) in [(-3.0, -3.6, "+"), (3, -3.6, "−"), (-3, 2.6, "×"), (3, 2.6, "=")] {
                    d.fill(.round(CGRect(at: x + dx, y + dy, 5, 5), 0.8), dx * dy > 0 ? 0x5B80B4 : 0xFFFFFF)
                    d.text(words, CGRect(at: x + dx, y + dy, 6, 6), Typeface(.neueBold, 5.4), dx * dy > 0 ? .white() : ink, .centre)
                }
            }
        case "Card Info":
            card(0x4C5562, 10, 13, tilt: 8) { d in
                d.fill(CGRect(x - 3.4, y - 5.4, 6.8, 2.4), 0xE7C56A)
                d.fill(.circle(x, y + 1.6, 3), 0x2E77C9)
                d.text("i", CGRect(at: x, y + 1.6, 5, 5), Typeface(.neueBold, 5), .white(), .centre)
            }
        case "Date Book":
            card(0xFFFFFF, 14, 12) { d in
                d.fill(CGRect(x - 7, y - 6.5, 14, 2.6), 0x3D74B8)
                for column in 0..<4 { for row in 0..<3 { d.fill(CGRect(x - 5 + Double(column) * 3, y - 2.6 + Double(row) * 2.6, 1.8, 1.5), 0x8FA0B4) } }
                d.fill(.circle(x - 4.6, y + 4, 3.8), .white())
                d.stroke(.circle(x - 4.6, y + 4, 3.8), ink, 0.7)
                d.stroke(.path([.move(CGPoint(x: x - 4.6, y: y + 1.6)), .line(CGPoint(x: x - 4.6, y: y + 4)), .line(CGPoint(x: x - 2.8, y: y + 4))]), ink, 0.7)
            }
        case "Expense":
            card(0x7FA052, 14, 11, tilt: 6) { d in
                d.fill(CGRect(x - 6, y - 5.4, 12, 3), 0xD8E6B8)
                d.text("$", CGRect(at: x, y + 1.4, 9, 9), Typeface(.neueBold, 8), 0xF3E08B, .centre)
            }
        case "HotSync":
            for (from, to, tint) in [(200.0, 350.0, Tint(0xC8372D)), (20, 170, 0x2C67B5)] {
                d.fill(.arc(x, y, inner: 3.6, outer: 7, from: from, to: to), tint)
                let end = to * .pi / 180
                d.turned(to, about: CGPoint(x: x + cos(end) * 5.3, y: y + sin(end) * 5.3)) { $0.fill(.polygon([(x + cos(end) * 5.3 - 3.4, y + sin(end) * 5.3 - 0.4), (x + cos(end) * 5.3 + 3.4, y + sin(end) * 5.3 - 0.4), (x + cos(end) * 5.3, y + sin(end) * 5.3 + 3.6)]), tint) }
            }
        case "Memo Pad":
            card(0xFFFFFF, 11, 13) { d in
                for hole in 0..<4 { d.fill(CGRect(x - 4.4 + Double(hole) * 2.6, y - 8, 1.1, 3), ink) }
                lines(&d, [-3, -0.6, 1.8], 6.4)
            }
        case "Music":
            card(0x2B3A7A, 13, 13) { $0.fill(Sign.note(CGRect(at: x, y - 0.6, 8, 9)), 0x9BE64A) }
        case "Note Pad":
            card(0xE8D77A, 12, 13) { d in
                d.stroke(.path([.move(CGPoint(x: x - 3, y: y + 1)), .curve(CGPoint(x: x - 4, y: y - 6), CGPoint(x: x + 4, y: y - 5), CGPoint(x: x, y: y + 1)), .curve(CGPoint(x: x - 1, y: y + 4), CGPoint(x: x - 3, y: y + 2), CGPoint(x: x + 3, y: y + 3))]), ink, 0.9)
                d.stroke(.path([.move(CGPoint(x: x + 8, y: y - 5)), .line(CGPoint(x: x + 2, y: y + 3))]), 0xB6532E, 1.6)
            }
        case "Photos":
            card(0xC49A5B, 15, 11) { d in
                let r = CGRect(at: x, y - 0.5, 11.4, 7.6)
                d.fill(r, .down(r, 0x9CCBEF, 0xE7F3FB))
                d.fill(.polygon([(r.minX, r.maxY), (r.minX + 4, r.minY + 3), (r.minX + 7, r.maxY - 1.6), (r.minX + 9, r.minY + 4), (r.maxX, r.maxY)]), 0x4E7B45)
            }
        case "Prefs":
            card(0xF4F6F8, 13, 12) { d in
                for row in 0..<3 { d.stroke(.rect(CGRect(x - 4.8, y - 4.6 + Double(row) * 3.2, 1.8, 1.8)), 0x2C67B5, 0.6) }
                lines(&d, from: -1.4, [-4.2, -1, 2.2], 6)
            }
        default:
            card(0xFFFFFF, 11, 13) { d in
                for row in 0..<3 { d.stroke(.path([.move(CGPoint(x: x - 4, y: y - 3.6 + Double(row) * 3.4)), .line(CGPoint(x: x - 3, y: y - 2.6 + Double(row) * 3.4)), .line(CGPoint(x: x - 1.4, y: y - 5 + Double(row) * 3.4))]), 0xC8372D, 0.8) }
                lines(&d, from: 0, [-3.8, -0.4, 3], 4)
            }
        }
    }

    static let palmOS = Firmware(title: "All", visible: 9, home: [
        Entry("Address", .empty("No addresses")), Entry("Calc", .empty("0")), Entry("Card Info", .empty("No card in the slot")),
        Entry("Date Book", .empty("No events today")), Entry("Expense", .empty("No expenses")), Entry("HotSync", .empty("Put the handheld in its cradle")),
        Entry("Memo Pad", .empty("No memos")), Entry("Music", .menu([Entry("Songs", .songs), Entry("Playlists", .playlists), Entry("Artists", .artists), Entry("Albums", .albums), Entry("Random Play", .shuffleSongs)])), Entry("Note Pad", .empty("No notes")),
        Entry("Photos", .empty("No photos")), Entry("Prefs", .menu([Entry("Random Play", .shuffle), Entry("Repeat", .repeats), Entry("System Sound", .clicker), Entry("Auto-off", .backlight), Entry("Clickabilly", .app)])), Entry("To Do List", .empty("Nothing to do")),
    ], screen: { now in
        // Everything is laid out on 160 by 160 and drawn at twice that.
        var inner = Drawing(), picture = Picture()
        let blue = palmBlue, all = CGRect(0, 0, 160, 160)
        func target(_ rect: CGRect, _ action: Target.Action, _ label: String, inset: Double = 0) {
            picture.targets.append(.init(area: CGRect(rect.minX * 2, rect.minY * 2, rect.width * 2, rect.height * 2), action: action, label: label, inset: inset * 2))
        }
        if now.page == .home, now.message == nil {
            inner.fill(all, 0xFFFCE0)
            inner.fill(.box(CGRect(1, 1, 33, 13.4), 1.5, 1.5, 0, 0), 0x2C6C99)
            palm(&inner, now.clock, CGRect(2, 1, 31, 13), 9.6, .white(), .centre, bold: true)
            inner.fill(CGRect(1, 14.2, 158, 1.4), 0x2C6C99)
            let cell = CGRect(53, 3, 30, 8.4)
            inner.fill(.round(cell, 1.6), 0x15171C)
            inner.fill(CGRect(83, 5, 1.8, 4.4), 0x15171C)
            inner.fill(.round(CGRect(54.4, 4.4, 27.2 * max(now.battery, 0.06), 5.6), 0.8), .down(cell, 0xA9C6EE, 0x3E66C4))
            inner.fill(Sign.down(CGRect(136, 6, 6.4, 3.6)), .black())
            palm(&inner, "All", CGRect(144, 1, 14, 13), 9.4)
            for (index, row) in now.rows.enumerated() where index < 12 {
                let x = 25.5 + Double(index % 3) * 50, y = 30 + Double(index / 3) * 34.6
                palmIcon(&inner, row.title, x, y)
                if index == now.selection { inner.fill(.round(CGRect(at: x, y + 16.4, Double(row.title.count) * 4.6 + 6, 9.6), 2), 0x2C6C99) }
                palm(&inner, row.title, CGRect(at: x, y + 16.2, 50, 10), 9.2, index == now.selection ? .white() : .black(), .centre)
                target(CGRect(at: x, y + 5, 48, 34), .row(index), row.title)
            }
            inner.fill(Sign.up(CGRect(152, 19, 6, 4)), .black())
            inner.fill(Sign.down(CGRect(152, 153, 6, 4)), .black())
            inner.fill(CGRect(154, 24, 2, 128), 0x6C6F78)
        } else if now.page == .playing {
            // The player, as its manual shows it: a green display over blue controls.
            let deep: Tint = 0x33309C, ring: Tint = 0x050A3C
            inner.fill(all, .white())
            inner.fill(CGRect(2, 1, 158, 14.5), deep)
            inner.fill(.circle(9, 8.2, 3.6), .radial(Ink.even([.white(), 0x6FB2FF, 0x2B6FE0]), CGPoint(x: 9, y: 8.2), 3.8))
            palm(&inner, "Music", CGRect(19, 1.4, 40, 13.6), 7.4, .white(), bold: true)
            palm(&inner, "Player", CGRect(40, 1.4, 40, 13.6), 7.4, 0x6FA4FF, bold: true)
            inner.fill(.round(CGRect(3.4, 17, 155.4, 65), 1.2), 0x66FF00)
            if let track = now.track {
                palm(&inner, track.title, CGRect(13, 18.4, 142, 14), 13, .black(), bold: true, slides: true)
                palm(&inner, track.artist, CGRect(13, 33, 142, 14), 13, .black(), slides: true)
                palm(&inner, track.album, CGRect(13, 47, 142, 14), 13, .black(), slides: true)
                palm(&inner, "\(now.played) | \(Showing.time(now.duration))", CGRect(90, 68, 66, 12), 10, .black(), .trailing)
            } else { palm(&inner, "No song", CGRect(13, 18.4, 142, 14), 13, .black(), bold: true) }
            inner.fill(CGRect(2, 84, 158, 59.6), .down(CGRect(2, 100, 158, 44), 0x3C74DC, 0x2A5CC8))
            inner.fill(.box(CGRect(2, 84, 158, 19.6), 0, 0, 5, 5), deep)
            func round(_ d: inout Drawing, _ x: Double, _ y: Double, _ r: Double, _ tint: Tint) {
                d.fill(.circle(x, y, r), ring)
                d.fill(.circle(x, y, r - 1.7), .slant(CGRect(at: x, y, r * 2, r * 2), tint.lighter(0.4), tint, tint.darker(0.15)))
            }
            let glass: Tint = 0x4F86DA, violet: Tint = 0x4C62EE
            round(&inner, 14.6, 70.4, 8.9, 0x5678C8)
            palm(&inner, "i", CGRect(at: 14.6, 70.2, 10, 12), 11, 0x14205A, .centre, bold: true)
            target(CGRect(at: 14.6, 70.4, 26, 24), .key(.options), "Song details")
            // Where it is in the song.
            let along = 6 + 101 * now.fraction
            inner.fill(CGRect(2, 92.8, 107.4, 1.4), 0x04051F)
            inner.fill(.circle(along, 93.5, now.isScrubbing ? 5.8 : 4.7), .radial(Ink.even([0xA9C6FF, 0x4E86FF, 0x2B5BE0]), CGPoint(x: along - 1, y: 92), 6))
            target(CGRect(0, 84, 114, 19), .scrub, "Position", inset: 6)
            round(&inner, 126, 93.5, 9.2, now.repeatMode == .off ? violet : 0x7CC4FF)
            inner.stroke(.path([.move(CGPoint(x: 129, y: 90.4)), .curve(CGPoint(x: 121, y: 86.4), CGPoint(x: 118.6, y: 98.4), CGPoint(x: 126, y: 98.2)), .curve(CGPoint(x: 128, y: 98.2), CGPoint(x: 129.6, y: 97), CGPoint(x: 130, y: 95))]), ring, 1.5)
            inner.fill(.polygon([(127.4, 86.8), (131.6, 89.6), (127.6, 92.4)]), ring)
            if now.repeatMode == .one { palm(&inner, "1", CGRect(at: 124.6, 93.6, 6, 8), 7, ring, .centre, bold: true) }
            target(CGRect(at: 126, 93.5, 21, 20), .key(.repeats), "Repeat")
            round(&inner, 147, 93.5, 9.2, now.shuffle ? 0x7CC4FF : violet)
            for (dx, top, tall) in [(-3.4, -1.2, 5.0), (-0.7, -4, 5), (2, -1.8, 5.8)] { inner.fill(CGRect(147 + dx, 93.5 + top, 1.5, tall), ring) }
            target(CGRect(at: 147, 93.5, 21, 20), .key(.shuffle), "Random play")
            // Play with its tail, stop, and the pair for the songs on either side.
            inner.fill(.round(CGRect(20, 116.6, 27.6, 12.8), 6.4), ring)
            round(&inner, 19.5, 123, 15.2, glass)
            inner.fill(now.isPlaying ? Sign.pause(CGRect(at: 19.5, 123, 8.6, 10.6)) : Sign.play(CGRect(at: 20.6, 123, 8.4, 11.4)), ring)
            target(CGRect(at: 23, 123, 42, 38), .key(.play), "Play or pause")
            round(&inner, 64.5, 123, 12.6, glass)
            inner.fill(CGRect(at: 64.5, 123, 7.6, 7.6), ring)
            target(CGRect(at: 64.5, 123, 32, 38), .key(.stop), "Stop")
            inner.fill(.polygon([(94, 111), (107.2, 115.4), (120, 111), (120, 135), (107.2, 130.6), (94, 135)]), ring)
            round(&inner, 94.6, 123, 12.6, glass)
            round(&inner, 120, 123, 12.6, glass)
            inner.fill(CGRect(90.2, 119, 1.6, 8), ring)
            inner.fill(Sign.back(CGRect(92, 118.8, 6.4, 8.4)), ring)
            inner.fill(CGRect(122.8, 119, 1.6, 8), ring)
            inner.fill(Sign.play(CGRect(116.4, 118.8, 6.4, 8.4)), ring)
            target(CGRect(81, 104, 26, 38), .key(.previous), "Previous song")
            target(CGRect(107, 104, 26, 38), .key(.next), "Next song")
            round(&inner, 147, 123, 9.2, violet)
            inner.fill(Sign.speaker(CGRect(at: 147, 123, 10, 8), waves: 1), ring)
            target(CGRect(at: 147, 123, 26, 38), .key(.on), "Volume")
            if let volume = now.volume {
                // A slider drops down out of the loudspeaker.
                let box = CGRect(139, 34, 17, 78)
                inner.fill(.round(box, 3), ring)
                inner.fill(.round(box.insetBy(dx: 1.4, dy: 1.4), 2), 0x3C74DC)
                inner.fill(CGRect(146.8, 41, 1.4, 64), 0x04051F)
                inner.fill(.circle(147.5, 105 - 64 * volume, 4.7), .radial(Ink.even([0xA9C6FF, 0x4E86FF, 0x2B5BE0]), CGPoint(x: 146.5, y: 103.5 - 64 * volume), 6))
                target(box.insetBy(dx: -8, dy: 0), .volume, "Volume", inset: 7)
            }
            palmButton(&inner, "Songs", CGRect(3, 146, 36.6, 12.6))
            palmButton(&inner, "Playlists", CGRect(43, 146, 47.6, 12.6))
            target(CGRect(0, 143, 41, 17), .tab(0), "Songs")
            target(CGRect(41, 143, 52, 17), .tab(1), "Playlists")
        } else {
            inner.fill(all, .white())
            let tab = min(Double(now.title.count) * 5.4 + 8, 130)
            inner.fill(.box(CGRect(1, 1, tab, 13), 2.4, 2.4, 0, 0), blue)
            palm(&inner, now.title, CGRect(4, 0.6, tab - 5, 13), 9.8, .white(), bold: true, slides: true)
            inner.fill(CGRect(1, 13.4, 158, 1.4), blue)
            if now.message != nil || now.rows.isEmpty {
                inner.text(now.message ?? "", CGRect(16, 46, 128, 60), Typeface(.humanist, 10.4), .black(), .centre, .wrap)
            } else {
                let rows = now.rows, selection = now.selection
                picture.scroller = Scroller(area: CGRect(2, 34, 298, 252), rowHeight: 28) { index in
                    var d = Drawing()
                    guard rows.indices.contains(index) else { return d }
                    let row = rows[index], isChosen = index == selection, ink: Tint = isChosen ? .white() : .black()
                    if isChosen { d.fill(CGRect(0, 1, 298, 26), blue) }
                    let words = row.detail.isEmpty || row.opens ? row.title : "\(row.detail) — \(row.title)"
                    palm(&d, words, CGRect(5, 0, row.value.isEmpty ? 288 : 196, 28), 20, ink, bold: row.isCurrent)
                    palm(&d, row.value, CGRect(200, 0, 92, 28), 20, ink, .trailing)
                    return d
                }
                if rows.count > 9 {
                    inner.fill(Sign.up(CGRect(152, 18, 6, 4)), .black())
                    inner.fill(Sign.down(CGRect(152, 138, 6, 4)), .black())
                    inner.fill(CGRect(154, 23, 2, 114), 0x9FA3AB)
                    let length = max(114 * 9 / Double(rows.count), 8)
                    inner.fill(CGRect(153.4, 23 + (114 - length) * Double(selection) / Double(max(rows.count - 1, 1)), 3.2, length), .black())
                }
            }
            palmButton(&inner, "Done", CGRect(3, 146, 30, 12.6))
            target(CGRect(0, 143, 35, 17), .key(.menu), "Done")
            if now.track != nil {
                palmButton(&inner, "Now Playing", CGRect(37, 146, 62, 12.6))
                target(CGRect(35, 143, 66, 17), .nowPlaying, "Now Playing")
            }
            if now.rows.count > 9 {
                for (x, sign, key, label) in [(125.0, Sign.up(CGRect(at: 125, 152.2, 7, 4.4)), Device.Key.pageUp, "Page up"), (142, Sign.down(CGRect(at: 142, 152.2, 7, 4.4)), .pageDown, "Page down")] {
                    palmButton(&inner, "", CGRect(at: x, 152.3, 14, 12.6))
                    inner.fill(sign, .black())
                    target(CGRect(at: x, 151.5, 17, 17), .key(key), label)
                }
            }
        }
        if let place = now.racing { inner.badge("\(place)", in: all, Typeface(.humanist, 24)) }
        if let notice = now.notice {
            // Alerts slide up from the bottom in a box with a blue lid.
            let box = CGRect(2, 118, 156, 40)
            inner.fill(.round(box, 3), .white())
            inner.stroke(.round(box, 3), blue, 1.6)
            inner.fill(.box(CGRect(2, 118, 156, 12), 3, 3, 0, 0), blue)
            palm(&inner, "Music", CGRect(2, 118, 156, 12), 9.4, .white(), .centre, bold: true)
            inner.text(notice, CGRect(10, 131, 140, 26), Typeface(.humanist, 9.6), .black(), .centre, .wrap)
        }
        picture.drawing.turned(0, about: .zero, scale: (2, 2)) { $0.add(inner) }
        return picture
    }).with {
        $0.homeColumns = 3
        $0.homeKeys = [.left: .up, .right: .down]
        $0.tabs = [Entry("Songs", .songs), Entry("Playlists", .playlists)]
        $0.launches = [.first: Entry("Playlists", .playlists), .second: Entry("Artists", .artists), .third: Entry("Albums", .albums), .fourth: Entry("Songs", .songs)]
        $0.playingKeys = [.select: .play]
    }
}

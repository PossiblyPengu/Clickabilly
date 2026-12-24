import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

/// The software of the Zunes: words instead of pictures, and lots of black.
extension Firmware {
    /// How wide each letter of their typeface is, so that words can stand in a row.
    private static let widths: [Character: Double] = [
        "a": 0.51, "b": 0.59, "c": 0.46, "d": 0.59, "e": 0.52, "f": 0.31, "g": 0.59, "h": 0.57, "i": 0.24, "j": 0.24, "k": 0.5, "l": 0.24, "m": 0.86,
        "n": 0.57, "o": 0.59, "p": 0.59, "q": 0.59, "r": 0.35, "s": 0.42, "t": 0.34, "u": 0.57, "v": 0.48, "w": 0.72, "x": 0.46, "y": 0.48, "z": 0.45, " ": 0.27,
    ]
    private static func wide(_ words: String, _ size: Double) -> Double { words.reduce(0) { $0 + (widths[$1] ?? 0.55) } * size }

    private static let zuneTabs = [Entry("albums", .albums, .albums), Entry("artists", .artists, .artists), Entry("playlists", .playlists, .playlists), Entry("songs", .songs, .songs)]
    private static let zuneSettings = Entry("settings", .menu([Entry("shuffle", .shuffle), Entry("repeat", .repeats), Entry("sounds", .clicker), Entry("backlight", .backlight), Entry("clickabilly", .app)]), .settings)

    /// The kinds of music in a row. The chosen one comes first and the rest run off the edge.
    private static func twist(_ d: inout Drawing, _ now: Showing, _ y: Double, _ size: Double, left: Double) -> [(Int, CGRect)] {
        guard let tab = now.tab else { return [] }
        var x = left, spots: [(Int, CGRect)] = []
        for step in 0..<zuneTabs.count {
            let index = (tab + step) % zuneTabs.count, name = zuneTabs[index].title, w = wide(name, size)
            d.text(name, CGRect(x, y, w + size, size * 1.35), Typeface(step == 0 ? .round : .roundLight, size), .white(step == 0 ? 1 : 0.42))
            spots.append((index, CGRect(x - size * 0.2, y, w + size * 0.4, size * 1.35)))
            x += w + size * 0.42
        }
        return spots
    }

    /// The cover, huge and dim, behind everything.
    private static func backdrop(_ d: inout Drawing, _ all: CGRect, _ now: Showing, _ strength: Double) {
        d.fill(all, .down(all, 0x17181B, 0x060607))
        guard now.track != nil else { return }
        d.group(clip: .rect(all), alpha: strength) { d in
            d.group(blur: 7) { $0.cover(CGRect(at: all.midX, all.midY, all.height * 1.1, all.height * 1.1)) }
        }
        d.fill(all, .down(all, at: [(0, .black(0.35)), (0.5, .black(0.1)), (1, .black(0.6))]))
    }

    private static func battery(_ d: inout Drawing, _ r: CGRect, _ now: Showing, _ ink: Tint) {
        d.stroke(.rect(r), ink, 1)
        d.fill(CGRect(r.maxX + 0.5, r.midY - r.height * 0.2, 1.5, r.height * 0.4), ink)
        d.fill(CGRect(r.minX + 2, r.minY + 2, (r.width - 4) * now.battery, r.height - 4), ink)
    }

    /// The stretch of the band around the chosen place, which stays under a line in the middle.
    private static func strip(_ d: inout Drawing, _ r: CGRect, _ radio: Showing.Radio, span: Double, size: Double) {
        let middle = Double(radio.frequency) / 10, from = max(middle - span / 2, 87.5), to = min(middle + span / 2, 107.9), each = r.width / span
        let left = r.midX + (from - middle) * each, part = CGRect(left, r.minY, (to - from) * each, r.height)
        d.ruler(CGRect(part.minX, part.minY, part.width, r.height * 0.42), from: from, to: to, each: 0.2, long: 5, short: 0.5, .white(0.6), 1.2)
        d.numbers(CGRect(part.minX, r.minY + r.height * 0.48, part.width, r.height * 0.52), from: from, to: to, (87...108).filter { Double($0) >= from && Double($0) <= to }, Typeface(.round, size), .white(0.7))
        for spot in radio.presets where Double(spot) / 10 >= from && Double(spot) / 10 <= to {
            d.fill(.circle(r.midX + (Double(spot) / 10 - middle) * each, r.minY - 4, size * 0.17), .white(0.85))
        }
        d.fill(CGRect(r.midX - 1, r.minY - 9, 2, r.height * 0.42 + 13), 0xF07A1C)
    }

    // MARK: With a pad, 2006 to 2008

    /// The older Zune got the same software as the newer one a year later.
    static let zunePad = Firmware(title: "", visible: 7, home: [
        Entry("music", .albums, .music), Entry("videos", .empty("no videos"), .videos), Entry("pictures", .empty("no pictures"), .photos), Entry("social", .empty("nobody nearby"), .social),
        Entry("radio", .radio, .radio), Entry("podcasts", .empty("no podcasts"), .podcasts), Entry("marketplace", .empty("the marketplace has closed"), .store), zuneSettings,
    ]) { now in
        var d = Drawing()
        let all = CGRect(0, 0, 240, 320), small = Typeface(.round, 13)
        if now.page == .home, now.message == nil {
            backdrop(&d, all, now, 0.4)
            for (line, entry) in now.window(7).enumerated() {
                let y = 8 + Double(line) * 39.5, off = abs(entry.index - now.selection)
                let shade = entry.isSelected ? 1 : max(0.62 - Double(off) * 0.08, 0.24)
                d.text(entry.row.title, CGRect(18, y, 222, 39.5), Typeface(entry.isSelected ? .round : .roundLight, entry.isSelected ? 35 : 32), .white(shade))
            }
            if let track = now.track {
                d.fill(now.isPlaying ? Sign.play(CGRect(18, 300, 7, 9)) : Sign.pause(CGRect(18, 300, 7, 9)), .white(0.8))
                d.text("\(track.title)  \(track.artist)", CGRect(31, 295, 168, 19), small, .white(0.7), .leading, .slide)
            }
            battery(&d, CGRect(208, 300, 18, 9), now, .white(0.7))
        } else if now.page == .playing, let track = now.track {
            backdrop(&d, all, now, 0.55)
            d.text(track.artist.uppercased(), CGRect(16, 9, 208, 17), Typeface(.roundBold, 13), .white(0.75), .leading, .slide)
            d.text(track.title, CGRect(16, 24, 210, 33), Typeface(.round, 24), .white(), .leading, .slide)
            let art = CGRect(16, 63, 182, 182)
            d.group(blur: 5) { $0.fill(art.offsetBy(dx: 0, dy: 2), .black(0.6)) }
            d.cover(art)
            if let volume = now.volume {
                // The volume stands beside the picture.
                d.fill(Sign.plus(CGRect(at: 218, 84, 13, 13), 2), .white(0.95))
                d.text("\(Int(volume * 20 + 0.5))", CGRect(200, 135, 36, 38), Typeface(.roundLight, 27), .white(), .centre)
                d.fill(Sign.minus(CGRect(at: 218, 224, 13, 13), 2), .white(0.95))
            }
            d.text(track.album, CGRect(16, 250, 208, 18), Typeface(.round, 14), .white(0.7), .leading, .slide)
            let bar = CGRect(16, 280, 208, 4), x = bar.minX + bar.width * now.fraction
            d.fill(bar, .white(0.25))
            d.fill(CGRect(bar.minX, bar.minY, bar.width * now.fraction, 4), .white(0.95))
            if now.isScrubbing { d.fill(CGRect(x - 2, bar.minY - 5, 4, 14), .white()) }
            d.text(now.played, CGRect(16, 288, 60, 20), small, .white(0.85))
            d.text(now.left, CGRect(164, 288, 60, 20), small, .white(0.85), .trailing)
            let half = Double((now.shuffle ? 1 : 0) + (now.repeatMode == .off ? 0 : 1)) * 11, sign = CGRect(at: 120 - half, 298, 9, 11)
            d.fill(now.isPlaying ? Sign.play(sign) : Sign.pause(sign), .white(0.85))
            d.modes(now, CGRect(at: 120 + half, 298, 16, 10), .white(0.85))
        } else {
            backdrop(&d, all, now, 0.25)
            if now.tab != nil, !now.canGoBack { _ = twist(&d, now, 3, 27, left: 16) }
            else { d.text(now.title.lowercased(), CGRect(16, 3, 212, 36), Typeface(.round, 25), .white(), .leading, .slide) }
            if let message = now.message ?? (now.page == .playing ? "nothing is playing" : nil) {
                d.text(message.lowercased(), CGRect(16, 70, 206, 120), Typeface(.roundLight, 25), .white(0.75), .leading, .wrap)
            }
            for (line, entry) in now.window(7).enumerated() where now.message == nil {
                let r = CGRect(0, 46 + Double(line) * 38.5, 240, 38.5), row = entry.row, hasMore = entry.isSelected && !row.detail.isEmpty
                if entry.isSelected { d.fill(r, .across(r, at: [(0, .white(0.26)), (0.7, .white(0.12)), (1, .white(0.02))])) }
                var x = 16.0
                if row.art != nil, now.tab == 0, !now.canGoBack {
                    d.steps.append(.image(row.art, CGRect(16, r.minY + 3, 32, 32), name: row.title))
                    x = 57
                }
                if row.isCurrent { d.fill(Sign.play(CGRect(5, r.midY - 4.5, 6.5, 9)), .white(0.95)) }
                let value = row.value.isEmpty ? 0.0 : 86
                let type = Typeface(entry.isSelected ? .round : .roundLight, entry.isSelected ? 21.5 : 20)
                d.text(row.title, CGRect(x, r.minY + (hasMore ? 0 : 5), 230 - x - value, hasMore ? 25 : 28), type, .white(entry.isSelected ? 1 : 0.62), .leading, entry.isSelected ? .slide : .cut)
                if hasMore { d.text(row.detail, CGRect(x, r.minY + 22, 230 - x, 15), Typeface(.round, 12), .white(0.75), .leading, .cut) }
                if value > 0 { d.text(row.value.lowercased(), CGRect(230 - value, r.minY + 5, value, 28), Typeface(.roundLight, 18), .white(entry.isSelected ? 0.95 : 0.55), .trailing) }
            }
            if now.rows.count > 7 {
                let length = max(262 * 7 / Double(now.rows.count), 14)
                d.fill(CGRect(236, 50 + (262 - length) * Double(now.top) / Double(max(now.rows.count - 7, 1)), 2, length), .white(0.55))
            }
        }
        if let place = now.racing { d.badge("\(place)", in: all, Typeface(.roundLight, 44)) }
        if let notice = now.notice { d.banner(notice, in: all, Typeface(.round, 14)) }
        var picture = Picture()
        picture.drawing = d
        return picture
    }.with {
        $0.tabs = zuneTabs
        $0.twists = true
        $0.playingKeys = [.up: .louder, .down: .quieter]
        $0.tuner = Tuner(title: "radio", list: "presets") { now in
            guard let radio = now.radio else { return Picture() }
            var d = Drawing()
            let all = CGRect(0, 0, 240, 320), small = Typeface(.round, 13)
            backdrop(&d, all, now, 0.3)
            d.text("RADIO", CGRect(16, 9, 120, 17), Typeface(.roundBold, 13), .white(0.75))
            d.text(radio.station?.lowercased() ?? "", CGRect(90, 9, 134, 17), small, .white(0.75), .trailing)
            // The number hangs in the dark, with the band running past below it.
            d.text(radio.written, CGRect(0, 62, 240, 96), Typeface(.roundLight, 80), .white(radio.isMuted ? 0.5 : 1), .centre)
            strip(&d, CGRect(0, 172, 240, 34), radio, span: 4.4, size: 13)
            d.text(radio.title.lowercased(), CGRect(16, 224, 208, 28), Typeface(.round, 20), .white(), .leading, .slide)
            d.text(radio.artist.lowercased(), CGRect(16, 249, 208, 20), Typeface(.round, 14), .white(0.7), .leading, .slide)
            if let volume = now.volume {
                let bar = CGRect(16, 282, 170, 4)
                d.fill(bar, .white(0.25))
                d.fill(CGRect(bar.minX, bar.minY, bar.width * volume, 4), .white(0.95))
                d.text("\(Int(volume * 20 + 0.5))", CGRect(188, 268, 36, 32), Typeface(.roundLight, 24), .white(), .trailing)
            }
            let sign = CGRect(16, 300, 8, 10)
            d.fill(radio.isMuted ? Sign.pause(sign) : Sign.play(sign), .white(0.85))
            d.text(radio.isSeeking ? "seeking" : radio.isStereo ? "stereo" : "", CGRect(31, 295, 120, 19), small, .white(0.7))
            battery(&d, CGRect(208, 300, 18, 9), now, .white(0.7))
            if let notice = now.notice { d.banner(notice, in: all, Typeface(.round, 14)) }
            return Picture(drawing: d)
        }
    }

    // MARK: With a touchscreen, 2009

    static let zuneTouch = Firmware(title: "", visible: 99, home: [
        Entry("music", .albums, .music), Entry("videos", .empty("no videos"), .videos), Entry("pictures", .empty("no pictures"), .photos), Entry("radio", .radio, .radio),
        Entry("marketplace", .empty("the marketplace has closed"), .store), Entry("social", .empty("nobody is around"), .social), Entry("internet", .empty("no connection"), .web), zuneSettings,
    ]) { now in
        var d = Drawing(), picture = Picture()
        let w = 272.0, h = 480.0, all = CGRect(0, 0, w, h)
        d.fill(all, 0x000000)
        if now.page == .home, now.message == nil {
            for (index, row) in now.rows.enumerated() {
                let y = 20 + Double(index) * 54
                if index == 0 {
                    d.stroke(.circle(33, y + 28, 15), .white(), 2)
                    d.fill(Sign.play(CGRect(28.5, y + 21, 12, 14)), .white())
                } else {
                    // What was opened lately, as tiny pictures.
                    let tints: [Tint] = [0xF0592B, 0xEC008C, 0x7E3F98, 0x1C9AD6, 0xF7941D, 0x8DC63F]
                    let r = CGRect(23, y + 17, 20, 20), tint = tints[index % tints.count]
                    if row.icon == .photos, now.track != nil { d.cover(r) } else {
                        d.fill(r, .slant(r, tint.darker(0.1), tint.darker(0.5)))
                        for form in (row.icon ?? .music).forms(r.insetBy(dx: 4, dy: 4)) { d.fill(form, .white(0.9)) }
                    }
                }
                d.text(row.title, CGRect(58, y, 212, 54), Typeface(.roundLight, 38), .white(0.96))
                picture.targets.append(.init(area: CGRect(8, y, w - 16, 54), action: .row(index), label: row.title))
            }
            if let track = now.track {
                d.text("\(track.title)  \(track.artist)", CGRect(58, h - 26, 150, 18), Typeface(.round, 12), .white(0.6), .leading, .slide)
                d.fill(now.isPlaying ? Sign.play(CGRect(27, h - 22, 9, 10)) : Sign.pause(CGRect(27, h - 22, 9, 10)), .white(0.75))
                picture.targets.append(.init(area: CGRect(8, h - 34, 200, 34), action: .nowPlaying, label: "Now Playing"))
            }
            d.text(now.clock, CGRect(200, h - 26, 38, 18), Typeface(.round, 11.5), .white(0.6), .trailing)
            battery(&d, CGRect(244, h - 21.5, 16, 8), now, .white(0.6))
        } else if now.page == .playing, let track = now.track {
            backdrop(&d, all, now, 0.7)
            d.fill(all, .black(0.35))
            d.text(track.artist.uppercased(), CGRect(24, 14, 232, 16), Typeface(.roundBold, 12.5), .white(0.95), .leading, .slide)
            d.text(track.title, CGRect(24, 27, 236, 28), Typeface(.round, 20), .white(), .leading, .slide)
            d.text(track.album, CGRect(24, 52, 236, 18), Typeface(.round, 13), .white(0.65), .leading, .slide)
            // The controls that come up at a touch.
            d.text("\(Int((now.volume ?? now.level) * 40 + 0.5))", CGRect(60, 88, 72, 52), Typeface(.roundLight, 40), .white(), .trailing)
            d.fill(Sign.plus(CGRect(at: 152, 115, 24, 24), 4), .white())
            d.stroke(.circle(136, 226, 35), .white(), 3)
            d.fill(now.isPlaying ? Sign.pause(CGRect(at: 136, 226, 19, 28)) : Sign.play(CGRect(at: 139, 226, 25, 30)), .white())
            d.fill(Sign.previous(CGRect(at: 48, 226, 30, 17)), .white())
            d.fill(Sign.next(CGRect(at: 224, 226, 30, 17)), .white())
            d.fill(Sign.minus(CGRect(at: 136, 336, 24, 24), 4), .white())
            let bar = CGRect(24, 414, 224, 3), x = bar.minX + bar.width * now.fraction
            d.text(now.played, CGRect(24, 392, 60, 18), Typeface(.round, 12.5), .white(0.85))
            d.text(now.left, CGRect(188, 392, 60, 18), Typeface(.round, 12.5), .white(0.85), .trailing)
            d.fill(bar, .white(0.28))
            d.fill(CGRect(bar.minX, bar.minY, x - bar.minX, 3), .white())
            d.fill(.circle(x, bar.midY, 4), .white())
            d.fill(Sign.shuffle(CGRect(24, 445, 22, 14)), .white(now.shuffle ? 1 : 0.4))
            d.text(now.shuffle ? "SHUFFLE ON" : "SHUFFLE OFF", CGRect(54, 442, 100, 20), Typeface(.roundBold, 10.5), .white(now.shuffle ? 1 : 0.5))
            d.fill(now.repeatMode == .one ? Sign.loopOnce(CGRect(151, 445, 24, 14)) : Sign.loop(CGRect(151, 445, 22, 14)), .white(now.repeatMode == .off ? 0.4 : 1))
            d.text("EXIT", CGRect(200, 442, 48, 20), Typeface(.roundBold, 10.5), .white(), .trailing)
            picture.targets += [
                .init(area: CGRect(100, 78, 100, 74), action: .key(.louder), label: "Volume up"), .init(area: CGRect(94, 300, 84, 72), action: .key(.quieter), label: "Volume down"),
                .init(area: CGRect(94, 184, 84, 84), action: .key(.play), label: "Play or pause"), .init(area: CGRect(10, 190, 76, 72), action: .key(.previous), label: "Previous"),
                .init(area: CGRect(186, 190, 76, 72), action: .key(.next), label: "Next"), .init(area: CGRect(12, 396, 248, 34), action: .scrub, label: "Position", inset: 12),
                .init(area: CGRect(14, 434, 128, 40), action: .key(.shuffle), label: "Shuffle"), .init(area: CGRect(142, 434, 42, 40), action: .key(.repeats), label: "Repeat"), .init(area: CGRect(180, 434, 84, 40), action: .key(.menu), label: "Back"),
            ]
        } else {
            let isTop = now.tab != nil && !now.canGoBack, top = isTop ? 112.0 : 84, area = CGRect(0, top, w, h - top)
            if let message = now.message ?? (now.page == .playing ? "nothing is playing" : nil) {
                d.text(message.lowercased(), CGRect(20, 130, 230, 140), Typeface(.roundLight, 27), .white(0.75), .leading, .wrap)
            } else {
                let rows = now.rows, isAlbums = now.tab == 0 && !now.canGoBack
                picture.scroller = Scroller(area: area, rowHeight: 55) { index in
                    var d = Drawing()
                    guard rows.indices.contains(index) else { return d }
                    let row = rows[index], x = isAlbums ? 76.0 : 20, right = row.value.isEmpty ? 252.0 : 166
                    if isAlbums { d.steps.append(.image(row.art, CGRect(20, 4, 46, 46), name: row.title)) }
                    if row.isCurrent { d.fill(Sign.play(CGRect(6, 17, 8, 11)), 0xEC008C) }
                    d.text(row.title, CGRect(x, row.detail.isEmpty ? 11 : 3, right - x, 32), Typeface(.roundLight, 25), .white(0.97))
                    if !row.detail.isEmpty { d.text(row.detail, CGRect(x, 33, right - x, 17), Typeface(.round, 13), .white(0.55)) }
                    if !row.value.isEmpty { d.text(row.value.lowercased(), CGRect(150, 11, 102, 32), Typeface(.roundLight, 20), 0xEC4AA8, .trailing) }
                    return d
                }
            }
            // The name of the place, too big for the display.
            let name = isTop ? "music" : now.title.lowercased()
            d.fill(CGRect(0, 0, w, top), 0x000000)
            d.text(name, CGRect(12, -30, 900, 106), Typeface(.roundLight, isTop ? 96 : 72), .white(0.34))
            if isTop {
                for (index, spot) in twist(&d, now, 72, 24, left: 20) { picture.targets.append(.init(area: spot.insetBy(dx: 0, dy: -4), action: .tab(index), label: zuneTabs[index].title)) }
            }
            picture.targets.append(.init(area: CGRect(0, 0, w, isTop ? 66 : 80), action: .key(.menu), label: "Back"))
            picture.over.fill(CGRect(0, top - 5, w, 14), .down(CGRect(0, top - 5, w, 14), .black(1), .black(0)))
            picture.over.fill(CGRect(0, h - 26, w, 26), .down(CGRect(0, h - 26, w, 26), .black(0), .black(0.9)))
        }
        if let notice = now.notice { picture.over.banner(notice, in: all, Typeface(.round, 14)) }
        picture.drawing = d
        return picture
    }.with {
        $0.tabs = zuneTabs
        $0.tuner = Tuner(title: "radio", list: "presets") { now in
            guard let radio = now.radio else { return Picture() }
            var d = Drawing(), picture = Picture()
            let w = 272.0, h = 480.0, all = CGRect(0, 0, w, h)
            backdrop(&d, all, now, 0.45)
            d.text("radio", CGRect(12, -30, 900, 106), Typeface(.roundLight, 72), .white(0.34))
            d.text(radio.written, CGRect(0, 92, w, 118), Typeface(.roundLight, 96), .white(radio.isMuted ? 0.5 : 1), .centre)
            d.text(radio.title, CGRect(24, 204, 224, 30), Typeface(.round, 21), .white(), .leading, .slide)
            d.text(radio.artist, CGRect(24, 231, 224, 20), Typeface(.round, 14), .white(0.65), .leading, .slide)
            strip(&d, CGRect(0, 278, w, 44), radio, span: 3.6, size: 15)
            picture.targets.append(.init(area: CGRect(0, 258, w, 78), action: .dial(3.6), label: "Frequency"))
            d.stroke(.circle(136, 378, 27), .white(), 2.4)
            d.fill(radio.isMuted ? Sign.play(CGRect(at: 138, 378, 19, 23)) : Sign.pause(CGRect(at: 136, 378, 15, 21)), .white())
            d.fill(Sign.previous(CGRect(at: 56, 378, 28, 16)), .white())
            d.fill(Sign.next(CGRect(at: 216, 378, 28, 16)), .white())
            d.text("PRESETS", CGRect(24, 442, 100, 20), Typeface(.roundBold, 10.5), .white())
            d.text(radio.station?.uppercased() ?? "", CGRect(24, 80, 224, 18), Typeface(.roundBold, 12.5), .white(0.8), .leading, .slide)
            d.text("EXIT", CGRect(200, 442, 48, 20), Typeface(.roundBold, 10.5), .white(), .trailing)
            if let volume = now.volume {
                let bar = CGRect(24, 424, 190, 3)
                d.fill(bar, .white(0.28))
                d.fill(CGRect(bar.minX, bar.minY, bar.width * volume, 3), .white())
                d.text("\(Int(volume * 40 + 0.5))", CGRect(214, 408, 34, 30), Typeface(.roundLight, 22), .white(), .trailing)
            }
            picture.targets += [
                .init(area: CGRect(0, 0, w, 66), action: .key(.menu), label: "Back"), .init(area: CGRect(94, 344, 84, 68), action: .key(.play), label: "Play or pause"),
                .init(area: CGRect(12, 344, 80, 68), action: .key(.previous), label: "Previous station"), .init(area: CGRect(180, 344, 80, 68), action: .key(.next), label: "Next station"),
                .init(area: CGRect(10, 434, 90, 40), action: .key(.presets), label: "Presets"), .init(area: CGRect(180, 434, 84, 40), action: .key(.menu), label: "Back"),
            ]
            if let notice = now.notice { picture.over.banner(notice, in: all, Typeface(.round, 14)) }
            picture.drawing = d
            return picture
        }
    }
}

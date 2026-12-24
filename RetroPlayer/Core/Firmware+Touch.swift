import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

/// The software of the touchscreen iPods. Sizes are in points, as on the first of them.
extension Firmware {
    private static func status(_ d: inout Drawing, _ w: Double, _ h: Double, _ now: Showing, ink: Tint, back: Ink?, label: String?) {
        let bar = CGRect(0, 0, w, h)
        if let back { d.fill(bar, back) }
        let type = Typeface(.helveticaBold, h * 0.68)
        if let label { d.text(label, CGRect(5, 0, 60, h), type, ink) }
        d.text(now.clock, bar, type, ink, .centre)
        let cell = CGRect(w - h * 1.36, h * 0.27, h * 1.05, h * 0.46)
        d.stroke(.round(cell, 1.5), ink, 1)
        d.fill(CGRect(cell.maxX + 1, cell.minY + cell.height * 0.3, 1.5, cell.height * 0.4), ink)
        let inside = cell.insetBy(dx: 1.6, dy: 1.6)
        d.fill(CGRect(inside.minX, inside.minY, inside.width * now.battery, inside.height), now.isCharging ? 0x6CC644 : now.battery < 0.2 ? 0xE0402A : ink)
        if now.track != nil {
            let r = CGRect(cell.minX - h * 0.78, h * 0.28, h * 0.44, h * 0.44)
            d.fill(now.isPlaying ? Sign.play(r) : Sign.pause(r.insetBy(dx: r.width * 0.1, dy: 0)), ink)
        }
    }

    /// A round knob on a thin bar.
    private static func slider(_ d: inout Drawing, _ r: CGRect, _ share: Double, knob: Double, silver: Bool = false) {
        let bar = CGRect(r.minX, r.midY - 3, r.width, 6), x = r.minX + r.width * share
        d.fill(.round(bar, 3), .down(bar, 0x9DA2A8, 0xF4F5F6))
        d.stroke(.round(bar, 3), .black(0.4), 0.7)
        let full = CGRect(r.minX, bar.minY, max(x - r.minX, 6), 6)
        d.fill(.round(full, 3), .down(full, 0x2F62B4, 0x86B4EC))
        let ball = Form.circle(x, r.midY, knob)
        d.fill(ball.moved(0, 1), .black(0.35))
        d.fill(ball, silver ? .conic(Ink.even([0xF6F7F8, 0xB9BDC1, 0xF6F7F8, 0xB9BDC1, 0xF6F7F8, 0xB9BDC1, 0xF6F7F8]), ball.bounds.centre) : .down(ball.bounds, 0xC9CDD2, 0xFFFFFF))
        d.stroke(ball, .black(0.35), 0.7)
    }

    private static func droplets(_ d: inout Drawing, _ r: CGRect) {
        d.fill(r, .down(r, at: [(0, 0x5F8A97), (0.3, 0x9FB6BB), (0.62, 0xB9BDBF), (1, 0x85898C)]))
        var seed: UInt64 = 88172645463325252
        func random() -> Double { seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17; return Double(seed % 1000) / 1000 }
        for _ in 0..<70 {
            let size = 2 + pow(random(), 3) * 11, x = r.minX + random() * r.width, y = r.minY + random() * r.height
            let drop = CGRect(at: x, y, size * 2, size * (1.9 + random() * 0.5))
            d.fill(.oval(drop), .linear(Ink.even([.black(0.22), .white(0.05), .white(0.34)]), CGPoint(x: drop.minX, y: drop.minY), CGPoint(x: drop.maxX, y: drop.maxY)))
            d.stroke(.oval(drop), .black(0.16), 0.5)
        }
    }

    // MARK: iPod touch

    private enum Era { case first, fourth, sixth }

    private static let musicTabs: [Entry] = [Entry("Playlists", .playlists, .playlists), Entry("Artists", .artists, .artists), Entry("Songs", .songs, .songs), Entry("Albums", .albums, .albums)]
    private static let touchSettings = Entry("Settings", .menu([Entry("Sounds", .clicker), Entry("Shuffle", .shuffle), Entry("Repeat", .repeats), Entry("Volume Limit", .volumeLimit), Entry("Sleep Timer", .sleepTimer), Entry("Auto-Lock", .autoLock), Entry("Clickabilly", .app)]), .settings)

    private static func phone(_ era: Era, height: Double) -> Firmware {
        // The first had no camera.
        let camera = era == .first ? [] : [Entry("Camera", .camera, .camera)]
        let home = [Entry("Calendar", .empty("No events"), .calendar), Entry("Contacts", .empty("No contacts"), .contacts), Entry("Clock", .clock, .clock)] + camera + [
                    Entry("Calculator", .empty("Nothing to add up"), .calculator), Entry("Notes", .empty("No notes"), .notes), touchSettings, Entry("Clickabilly", .app, .app),
                    Entry("Shuffle", .shuffleSongs, .shuffle),
                    Entry("Music", .playlists, .music), Entry("Videos", .empty("No videos"), .videos), Entry("Photos", .empty("No photos"), .photos), Entry("Store", .empty("The store has closed"), .store)]
        var firmware = Firmware(title: "", visible: 99, home: home) { now in
            var d = Drawing(), picture = Picture()
            let w = 320.0, all = CGRect(0, 0, w, height), playing = now.page == .playing && now.track != nil
            if now.page == .home {
                if era == .first { d.fill(all, 0x000000) } else { droplets(&d, all) }
                let dockCount = min(4, now.rows.count), top = now.rows.count - dockCount
                // The dock: a grey mesh at first, then a glass shelf.
                let dock = CGRect(0, height - 91, w, 91)
                if era == .first {
                    d.fill(dock, .down(dock, at: [(0, 0x8E9196), (0.5, 0x6B6E73), (0.51, 0x5D6065), (1, 0x7C7F84)]))
                } else {
                    let shelf = Form.polygon([(18, height - 52), (302, height - 52), (320, height - 8), (0, height - 8)])
                    d.fill(shelf, .down(shelf.bounds, .white(0.34), .white(0.55)))
                    d.fill(CGRect(0, height - 8, w, 8), .white(0.28))
                }
                for (index, row) in now.rows.enumerated() {
                    let inDock = index >= top, column = inDock ? Double(index - top) : Double(index % 4), line = inDock ? 0 : Double(index / 4)
                    let gap = inDock ? (w - Double(dockCount) * 76) / 2 : 8, icon = CGRect(gap + 9.5 + column * 76, inDock ? height - 83 : 32 + line * 88, 57, 57)
                    (row.icon ?? .app).button(&d, icon, gloss: era != .sixth || row.icon != .calendar)
                    let label = CGRect(icon.midX - 38, icon.maxY + 3, 76, 14)
                    d.text(row.title, label.offsetBy(dx: 0, dy: 1), Typeface(.helveticaBold, 11), .black(0.7), .centre)
                    d.text(row.title, label, Typeface(.helveticaBold, 11), 0xFFFFFF, .centre)
                    picture.targets.append(.init(area: icon.insetBy(dx: -8, dy: -8), action: .row(index), label: row.title))
                }
                d.fill(.circle(155, height - 102, 3), .white(0.95))
                d.fill(.circle(166, height - 102, 3), .white(0.4))
                status(&d, w, 20, now, ink: 0xE8EAEC, back: .flat(era == .first ? 0x000000 : .black(0.35)), label: "iPod")
            } else if playing, let track = now.track {
                let side = 320.0, silver = era == .sixth
                d.fill(all, 0x000000)
                d.cover(CGRect(0, 64, side, side))
                let nav = CGRect(0, 20, w, 44)
                d.fill(nav, silver ? .down(nav, 0xF7F8F9, 0xB4B9BF) : .down(nav, at: [(0, 0x5C5F63), (0.5, 0x2B2D30), (0.51, 0x131416), (1, 0x000000)]))
                let ink: Tint = silver ? 0x3C4148 : 0xFFFFFF, grey: Tint = silver ? 0x6B7178 : 0xA5A9AE
                d.text(track.artist, CGRect(60, 22, 200, 13), Typeface(.helveticaBold, 11.5), grey, .centre, .slide)
                d.text(track.title, CGRect(60, 34.5, 200, 15), Typeface(.helveticaBold, 12.5), ink, .centre, .slide)
                d.text(track.album, CGRect(60, 49, 200, 13), Typeface(.helveticaBold, 11.5), grey, .centre, .slide)
                arrow(&d, CGRect(6, 27, 40, 30), silver ? 0x8E959D : 0x2A2C2F)
                d.fill(Sign.back(CGRect(17, 35, 12, 14)) + [.rect(CGRect(27, 39.5, 10, 5))], 0xFFFFFF)
                let list = CGRect(276, 27, 38, 30)
                d.fill(.round(list, 5), .down(list, (silver ? Tint(0x8E959D) : 0x2A2C2F).lighter(0.25), silver ? 0x8E959D : 0x101113))
                d.stroke(.round(list, 5), .black(0.55), 1)
                d.fill(Sign.list(CGRect(287, 36, 16, 13)), 0xFFFFFF)
                // Tapping the cover shows where the song is.
                if now.isScrubbing {
                    let strip = CGRect(0, 64, w, 62)
                    d.fill(strip, .black(0.68))
                    d.text(now.played, CGRect(4, 71, 44, 16), Typeface(.helveticaBold, 13), 0xFFFFFF, .trailing)
                    d.text(now.left, CGRect(272, 71, 46, 16), Typeface(.helveticaBold, 13), 0xFFFFFF)
                    slider(&d, CGRect(58, 71, 204, 16), now.fraction, knob: 7)
                    if let place = now.place, let count = now.count { d.text("\(place) of \(count)", CGRect(100, 94, 120, 16), Typeface(.helveticaBold, 12), 0xC9CCD0, .centre) }
                    d.fill(Sign.shuffle(CGRect(282, 101, 22, 14)), now.shuffle ? 0x5AA5F2 : 0xFFFFFF)
                    d.fill(now.repeatMode == .one ? Sign.loopOnce(CGRect(16, 101, 25, 14)) : Sign.loop(CGRect(16, 101, 22, 14)), now.repeatMode == .off ? 0xFFFFFF : 0x5AA5F2)
                    picture.targets.append(.init(area: CGRect(48, 60, 224, 36), action: .scrub, label: "Position", inset: 10))
                    picture.targets.append(.init(area: CGRect(270, 92, 50, 34), action: .key(.shuffle), label: "Shuffle"))
                    picture.targets.append(.init(area: CGRect(0, 92, 50, 34), action: .key(.repeats), label: "Repeat"))
                }
                let panelTop = min(height - 96, 384), panel = CGRect(0, panelTop, w, height - panelTop)
                d.fill(panel, silver ? .down(panel, 0xFBFCFC, 0xC4C8CD) : .down(panel, at: [(0, Tint(0x55585C, 0.9)), (0.24, Tint(0x232527, 0.92)), (0.25, Tint(0x0A0B0C, 0.95)), (1, 0x000000)]))
                let middle = panelTop + (height - panelTop) * 0.31, low = panelTop + (height - panelTop) * 0.72
                let ball = era == .fourth || era == .first ? 9.5 : 10.5
                d.fill(Sign.previous(CGRect(at: 80, middle, 32, 17)), ink)
                d.fill(now.isPlaying ? Sign.pause(CGRect(at: 160, middle, 18, 23)) : Sign.play(CGRect(at: 162, middle, 22, 24)), ink)
                d.fill(Sign.next(CGRect(at: 240, middle, 32, 17)), ink)
                slider(&d, CGRect(26, low - 8, 268, 16), now.volume ?? now.level, knob: ball, silver: silver)
                picture.targets += [
                    .init(area: CGRect(0, 20, 56, 44), action: .key(.menu), label: "Back"), .init(area: CGRect(270, 20, 50, 44), action: .key(.menu), label: "Track list"),
                    .init(area: CGRect(0, now.isScrubbing ? 126 : 64, w, panelTop - (now.isScrubbing ? 126 : 64)), action: .key(.select), label: "Show position"),
                    .init(area: CGRect(40, middle - 24, 80, 48), action: .key(.previous), label: "Previous"), .init(area: CGRect(120, middle - 24, 80, 48), action: .key(.play), label: "Play or pause"),
                    .init(area: CGRect(200, middle - 24, 80, 48), action: .key(.next), label: "Next"), .init(area: CGRect(14, low - 20, 292, 40), action: .volume, label: "Volume", inset: 12),
                ]
                status(&d, w, 20, now, ink: 0xE8EAEC, back: .flat(0x000000), label: "iPod")
            } else {
                let isMusic = now.tab != nil, bottom = isMusic ? height - 49 : height
                let area = CGRect(0, 64, w, bottom - 64)
                if isMusic {
                    d.fill(area, 0xFFFFFF)
                } else {
                    // Settings sit in rounded groups on pinstripes.
                    d.fill(area, 0xC5CCD4)
                    var x = 0.0
                    while x < w { d.fill(CGRect(x, 64, 5, area.height), Tint(0xCBD2D8)); x += 7 }
                }
                if now.isClock {
                    d.clock(now, in: area, Typeface(.helveticaBold, 28), Typeface(.helvetica, 18), ink: 0x4C566C, grey: 0x7D838A)
                } else if let message = now.message ?? (now.page == .playing ? "Nothing is playing" : nil) {
                    d.text(message, CGRect(30, 120, 260, 180), Typeface(.helveticaBold, 18), 0x7D838A, .centre, .wrap)
                } else if isMusic {
                    let rows = now.rows, row = 44.0
                    picture.scroller = Scroller(area: area, rowHeight: row) { index in
                        var d = Drawing()
                        guard rows.indices.contains(index) else { return d }
                        let entry = rows[index], art = entry.art != nil && entry.opens
                        if art { d.steps.append(.image(entry.art, CGRect(0, 0, 43, 43), name: entry.title)) }
                        let x = art ? 52.0 : 10, room = entry.opens ? 34.0 : entry.isCurrent ? 38 : 12
                        if entry.isCurrent { d.fill(Sign.speaker(CGRect(w - 28, 14, 18, 15), waves: 2), 0x3B78D8) }
                        if entry.detail.isEmpty {
                            d.text(entry.title, CGRect(x, 0, w - x - room, row), Typeface(.helveticaBold, 20), 0x000000)
                        } else {
                            d.text(entry.title, CGRect(x, 2, w - x - room, 22), Typeface(.helveticaBold, 17), 0x000000)
                            d.text(entry.detail, CGRect(x, 23, w - x - room, 17), Typeface(.helvetica, 13.5), 0x7F7F7F)
                        }
                        if entry.opens { d.fill(Sign.chevron(CGRect(w - 20, 16, 8, 13), 3), 0x9A9DA2) }
                        d.fill(CGRect(0, row - 1, w, 1), 0xE0E0E0)
                        return d
                    }
                } else {
                    let rows = now.rows, row = 44.0
                    picture.scroller = Scroller(area: area, rowHeight: row, draw: { index in
                        var d = Drawing()
                        guard rows.indices.contains(index) else { return d }
                        let entry = rows[index], isFirst = index == 0, isLast = index == rows.count - 1
                        let form = Form.box(CGRect(10, 0, 300, row), isFirst ? 9 : 0, isFirst ? 9 : 0, isLast ? 9 : 0, isLast ? 9 : 0)
                        d.fill(form, 0xF9FAFA)
                        d.stroke(form, 0xA9ADB2, 1)
                        d.text(entry.title, CGRect(20, 0, 190, row), Typeface(.helveticaBold, 17), 0x000000)
                        d.text(entry.value, CGRect(170, 0, 130, row), Typeface(.helvetica, 17), 0x385487, .trailing)
                        if entry.opens { d.fill(Sign.chevron(CGRect(290, 16, 8, 13), 3), 0x7F8288) }
                        return d
                    }, header: 16)
                }
                let nav = CGRect(0, 20, w, 44)
                d.fill(nav, era == .sixth && isMusic ? .down(nav, 0xF7F8F9, 0xB4B9BF) : .down(nav, at: [(0, 0xCDD5DF), (0.03, 0xB0BCCD), (0.5, 0x889BB3), (0.51, 0x8195AF), (1, 0x6D84A2)]))
                d.fill(CGRect(0, 63, w, 1), 0x2D3642)
                let ink: Tint = era == .sixth && isMusic ? 0x4A5058 : 0xFFFFFF
                if ink == 0xFFFFFF { d.text(now.title, CGRect(74, 19, 172, 44), Typeface(.helveticaBold, 20), .black(0.4), .centre) }
                d.text(now.title, CGRect(74, 20, 172, 44), Typeface(.helveticaBold, 20), ink, .centre)
                let shade: Tint = era == .sixth && isMusic ? 0x8E959D : 0x56708F
                let isTop = now.tab != nil && now.page == .list && !now.canGoBack
                if !isTop {
                    arrow(&d, CGRect(6, 27, 58, 30), shade)
                    d.text(now.page == .menu ? "Home" : "Back", CGRect(14, 27, 48, 30), Typeface(.helveticaBold, 12), 0xFFFFFF, .centre)
                    picture.targets.append(.init(area: CGRect(0, 20, 72, 44), action: .key(.menu), label: "Back"))
                }
                if now.track != nil {
                    // Points on to Now Playing.
                    let r = CGRect(248, 27, 66, 30), form = Form.polygon([(r.minX, r.minY), (r.maxX - 11, r.minY), (r.maxX, r.midY), (r.maxX - 11, r.maxY), (r.minX, r.maxY)])
                    d.fill(form, .down(r, shade.lighter(0.28), shade))
                    d.stroke(form, .black(0.4), 1)
                    d.text("Now\nPlaying", CGRect(248, 27, 56, 30), Typeface(.helveticaBold, 11), 0xFFFFFF, .centre, .wrap)
                    picture.targets.append(.init(area: CGRect(244, 20, 76, 44), action: .nowPlaying, label: "Now Playing"))
                }
                if isMusic {
                    let bar = CGRect(0, height - 49, w, 49)
                    d.fill(bar, .down(bar, at: [(0, 0x434343), (0.5, 0x1E1E1E), (0.51, 0x000000), (1, 0x000000)]))
                    for (index, tab) in musicTabs.enumerated() {
                        let r = CGRect(Double(index) * 80, bar.minY, 80, 49), isOn = now.tab == index
                        if isOn { d.fill(.round(r.insetBy(dx: 3, dy: 3), 4), .white(0.16)) }
                        let glyph = CGRect(at: r.midX, r.minY + 19, 26, 26)
                        for form in tab.icon?.forms(glyph) ?? [] { d.fill(form, isOn ? .down(glyph, 0xCFE4FB, 0x2C7FE0) : .down(glyph, 0xA6A6A6, 0x6E6E6E)) }
                        d.text(tab.title, CGRect(r.minX, r.maxY - 14, 80, 12), Typeface(.helveticaBold, 10), isOn ? 0xFFFFFF : 0x9A9A9A, .centre)
                        picture.targets.append(.init(area: r, action: .tab(index), label: tab.title))
                    }
                }
                status(&d, w, 20, now, ink: era == .first ? 0x2B2F34 : 0x2B2F34, back: .down(CGRect(0, 0, w, 20), 0xF2F4F6, 0xB9C1CA), label: "iPod")
            }
            if let notice = now.notice { picture.over.banner(notice, in: CGRect(0, 0, w, now.page == .home ? height - 108 : now.tab == nil ? height : height - 49), Typeface(.helveticaBold, 14)) }
            picture.drawing = d
            return picture
        }
        firmware.tabs = musicTabs
        firmware.lens = era == .first ? nil : era == .fourth ? touchLens : tallTouchLens
        return firmware
    }

    /// A button that points left.
    private static func arrow(_ d: inout Drawing, _ r: CGRect, _ tint: Tint) {
        let form = Form.polygon([(r.minX, r.midY), (r.minX + 12, r.minY), (r.maxX - 3, r.minY), (r.maxX, r.minY + 3), (r.maxX, r.maxY - 3), (r.maxX - 3, r.maxY), (r.minX + 12, r.maxY)])
        d.fill(form, .down(r, tint.lighter(0.28), tint))
        d.stroke(form, .black(0.45), 1)
    }

    static let touchFirst = phone(.first, height: 480)
    static let touchFourth = phone(.fourth, height: 480)
    static let touchFifth = phone(.sixth, height: 568)

    // MARK: iPod nano, 7th generation

    static let nanoTall: Firmware = {
        let list: [Entry] = [Entry("Playlists", .playlists, .playlists), Entry("Artists", .artists, .artists), Entry("Albums", .albums, .albums), Entry("Songs", .songs, .songs), Entry("Shuffle Songs", .shuffleSongs, .shuffle)]
        return Firmware(title: "", visible: 99, home: [Entry("Music", .menu(list), .music), Entry("Videos", .empty("No videos"), .videos), Entry("Podcasts", .empty("No podcasts"), .podcasts),
                                                       Entry("Photos", .empty("No photos"), .photos), Entry("Radio", .radio, .radio), Entry("Clock", .clock, .clock),
                                                       touchSettings, Entry("Clickabilly", .app, .app)]) { now in
            var d = Drawing(), picture = Picture()
            let w = 240.0, h = 432.0
            if now.page == .home {
                let all = CGRect(0, 0, w, h)
                // Silver ones had a darker grey, or the names would not show.
                let metal = Tint(now.casing ?? 0xFFFFFF), paper: Tint = metal.brightness > 0.7 && metal.isGrey ? 0xA4A6A6 : metal
                d.fill(all, .down(all, paper.lighter(0.1), paper.darker(0.12)))
                // Pages of six, swiped sideways.
                let pages = (now.rows.count + 5) / 6, page = min(now.selection / 6, max(pages - 1, 0))
                for dot in 0..<pages { d.fill(.circle(120 + (Double(dot) - Double(pages - 1) / 2) * 13, 422, 3.4), dot == page ? .white(1) : .black(0.4)) }
                for (index, row) in now.rows.enumerated() where index / 6 == page {
                    let place = index % 6, r = CGRect(at: 63 + Double(place % 2) * 114, 80 + Double(place / 2) * 126, 88, 88)
                    (row.icon ?? .app).button(&d, r, round: true, gloss: false)
                    d.text(row.title, CGRect(r.midX - 57, r.maxY + 3, 114, 22), Typeface(.helveticaBold, 17), .black(0.35), .centre)
                    d.text(row.title, CGRect(r.midX - 57, r.maxY + 2, 114, 22), Typeface(.helveticaBold, 17), 0xFFFFFF, .centre)
                    picture.targets.append(.init(area: r.insetBy(dx: -12, dy: -12), action: .row(index), label: row.title))
                }
                status(&d, w, 26, now, ink: 0xFFFFFF, back: nil, label: nil)
            } else if now.page == .playing, let track = now.track {
                d.fill(CGRect(0, 0, w, h), 0xFFFFFF)
                d.cover(CGRect(0, 26, w, w))
                let bar = CGRect(12, 291, 216, 12), ink: Tint = 0x1A1C1E
                d.text(now.played, CGRect(8, 270, 60, 16), Typeface(.helvetica, 12.5), 0x55595E)
                d.text(now.left, CGRect(172, 270, 60, 16), Typeface(.helvetica, 12.5), 0x55595E, .trailing)
                slider(&d, bar, now.fraction, knob: 8)
                d.text(track.title, CGRect(12, 308, 216, 22), Typeface(.helveticaBold, 17), ink, .centre, .slide)
                d.text(track.artist, CGRect(12, 329, 216, 18), Typeface(.helvetica, 14), 0x6B6F74, .centre, .slide)
                d.fill(Sign.previous(CGRect(at: 58, 369, 34, 18)), ink)
                d.fill(now.isPlaying ? Sign.pause(CGRect(at: 120, 369, 20, 25)) : Sign.play(CGRect(at: 122, 369, 24, 26)), ink)
                d.fill(Sign.next(CGRect(at: 182, 369, 34, 18)), ink)
                d.fill(Sign.speaker(CGRect(14, 403, 12, 12), waves: 0), 0x7D8187)
                d.fill(Sign.speaker(CGRect(210, 403, 16, 12), waves: 2), 0x7D8187)
                slider(&d, CGRect(36, 402, 166, 14), now.volume ?? now.level, knob: 8)
                nanoBar(&d, w, now, title: "", back: true, &picture)
                picture.targets += [
                    .init(area: CGRect(4, 276, 232, 32), action: .scrub, label: "Position", inset: 8), .init(area: CGRect(28, 346, 60, 46), action: .key(.previous), label: "Previous"),
                    .init(area: CGRect(90, 346, 60, 46), action: .key(.play), label: "Play or pause"), .init(area: CGRect(152, 346, 60, 46), action: .key(.next), label: "Next"),
                    .init(area: CGRect(24, 393, 190, 34), action: .volume, label: "Volume", inset: 12),
                ]
            } else {
                d.fill(CGRect(0, 0, w, h), 0xFFFFFF)
                let rows = now.rows, row = 59.0
                if now.isClock {
                    d.clock(now, in: CGRect(10, 40, 220, 380), Typeface(.helveticaBold, 26), Typeface(.helvetica, 17), ink: 0x2B2F34, grey: 0x7D838A)
                } else if let message = now.message ?? (now.page == .playing ? "Nothing is playing" : nil) {
                    d.text(message, CGRect(16, 120, 208, 160), Typeface(.helveticaBold, 19), 0x7D838A, .centre, .wrap)
                } else {
                    picture.scroller = Scroller(area: CGRect(0, 26, w, h - 26), rowHeight: row) { index in
                        var d = Drawing()
                        guard rows.indices.contains(index) else { return d }
                        let entry = rows[index]
                        var x = 9.0
                        if entry.opens, entry.art != nil { d.steps.append(.image(entry.art, CGRect(0, 0, 58, 58), name: entry.title)); x = 66 }
                        else if let icon = entry.icon { d.fill(icon.forms(CGRect(9, 17, 25, 25)), 0x7F868E); x = 44 }
                        let room = entry.opens || entry.isCurrent ? 28.0 : 8, value = entry.value.isEmpty ? 0 : 70.0
                        d.text(entry.title, CGRect(x, entry.detail.isEmpty ? 0 : 8, w - x - room - value, entry.detail.isEmpty ? row : 24), Typeface(.helveticaBold, 19), 0x141414)
                        d.text(entry.detail, CGRect(x, 31, w - x - room, 20), Typeface(.helvetica, 15.5), 0x7D8187)
                        d.text(entry.value, CGRect(w - 80, 0, 70, row), Typeface(.helvetica, 17), 0x385487, .trailing)
                        if entry.isCurrent { d.fill(Sign.speaker(CGRect(w - 27, 21, 18, 16), waves: 2), 0x3C4046) }
                        else if entry.opens { d.fill(Sign.chevron(CGRect(w - 18, 22, 9, 15), 3), 0x9A9DA2) }
                        d.fill(CGRect(0, row - 1, w, 1), 0xDADCDE)
                        return d
                    }
                }
                nanoBar(&d, w, now, title: now.title, back: true, &picture)
            }
            if let notice = now.notice { picture.over.banner(notice, in: CGRect(0, 0, w, h), Typeface(.helveticaBold, 15)) }
            picture.drawing = d
            return picture
        }.with {
            $0.pageSize = 6
            $0.tuner = Tuner(title: "Radio", list: "Local Stations") { now in
                guard let radio = now.radio else { return Picture() }
                var d = Drawing(), picture = Picture()
                let w = 240.0, h = 432.0, all = CGRect(0, 0, w, h)
                night(&d, all)
                // The top is as dark as the song's own screen, with the names from the broadcast.
                let head = CGRect(0, 0, w, 96)
                d.fill(head, .down(head, at: [(0, 0x3A3D40), (0.3, 0x1C1E20), (1, 0x0C0D0F)]))
                d.fill(CGRect(0, 95, w, 1), .white(0.14))
                status(&d, w, 26, now, ink: 0xFFFFFF, back: nil, label: nil)
                d.fill(Sign.back(CGRect(9, 7, 9, 12)), .white(0.9))
                d.text(radio.artist, CGRect(10, 27, 220, 19), Typeface(.helvetica, 14.5), 0xB9BDC2, .centre, .slide)
                d.text(radio.title, CGRect(10, 45, 220, 22), Typeface(.helveticaBold, 17), 0xFFFFFF, .centre, .slide)
                d.text(radio.station ?? "", CGRect(10, 67, 220, 19), Typeface(.helvetica, 14.5), 0xB9BDC2, .centre, .slide)
                huge(&d, radio, CGRect(0, 150, w, 110), 84)
                if let volume = now.volume {
                    d.fill(Sign.speaker(CGRect(14, 121, 12, 12), waves: 0), 0xE6E8EA)
                    d.fill(Sign.speaker(CGRect(210, 121, 16, 12), waves: 2), 0xE6E8EA)
                    slider(&d, CGRect(36, 119, 166, 16), volume, knob: 8, silver: true)
                }
                star(&d, CGRect(12, 292, 22, 22), radio)
                info(&d, CGRect(204, 292, 22, 22))
                strip(&d, CGRect(0, 324, w, 48), radio, span: 2.4, size: 14)
                let foot = CGRect(0, 372, w, 60)
                d.fill(foot, .down(foot, 0x2A2C2F, 0x0B0C0D))
                chrome(&d, Sign.previous(CGRect(at: 48, 402, 34, 18)), CGRect(at: 48, 402, 34, 18))
                let stop = CGRect(at: 120, 402, 21, 21)
                chrome(&d, radio.isMuted ? Sign.play(CGRect(at: 122, 402, 22, 24)) : [.rect(stop)], stop)
                chrome(&d, Sign.next(CGRect(at: 192, 402, 34, 18)), CGRect(at: 192, 402, 34, 18))
                picture.targets = [
                    .init(area: CGRect(0, 0, 60, 60), action: .key(.menu), label: "Back"), .init(area: CGRect(190, 278, 50, 44), action: .key(.presets), label: "Stations"),
                    .init(area: CGRect(0, 324, w, 48), action: .dial(2.4), label: "Frequency"), .init(area: CGRect(10, 376, 72, 54), action: .key(.previous), label: "Previous station"),
                    .init(area: CGRect(84, 376, 72, 54), action: .key(.play), label: "Play or stop"), .init(area: CGRect(158, 376, 72, 54), action: .key(.next), label: "Next station"),
                ]
                if let notice = now.notice { picture.over.banner(notice, in: all, Typeface(.helveticaBold, 15)) }
                picture.drawing = d
                return picture
            }
        }
    }()

    // MARK: Radio on both nanos

    /// Dark blue with a glow in the middle.
    private static func night(_ d: inout Drawing, _ r: CGRect) {
        d.fill(r, 0x04070D)
        d.fill(r, .radial(Ink.even([0x16497F, 0x0B2546, 0x050B16, 0x04070D]), CGPoint(x: r.midX, y: r.minY + r.height * 0.6), r.width * 0.78))
    }

    /// The frequency in shaded white, standing on glass.
    private static func huge(_ d: inout Drawing, _ radio: Showing.Radio, _ r: CGRect, _ most: Double) {
        // From 100 up there is one more digit to fit beside the "FM".
        let size = min(most, r.width * (radio.written.count > 4 ? 0.32 : 1))
        let type = Typeface(.helveticaBold, size), wide = (Double(radio.written.count) * 0.556 - 0.278) * size, left = r.midX - wide / 2 - size * 0.14
        let line = CGRect(left, r.minY, wide + size, r.height), tint: Tint = radio.isMuted ? 0x9AA3AD : 0xF2F4F6
        d.group(clip: .rect(CGRect(r.minX, r.midY + size * 0.38, r.width, size * 0.4)), alpha: 0.16) { d in
            d.turned(0, about: CGPoint(x: r.midX, y: r.midY + size * 0.37), scale: (1, -1)) { $0.text(radio.written, line, type, tint) }
        }
        d.text(radio.written, line.offsetBy(dx: 0, dy: 1.5), type, .black(0.6))
        d.text(radio.written, line, type, tint)
        d.group(clip: .rect(CGRect(r.minX, r.minY, r.width, r.height * 0.5))) { $0.text(radio.written, line, type, .white()) }
        d.text("FM", CGRect(left + wide + size * 0.06, r.midY + size * 0.12, size * 0.5, size * 0.26), Typeface(.helveticaBold, size * 0.2), 0xDDE1E6)
    }

    private static func chrome(_ d: inout Drawing, _ forms: [Form], _ r: CGRect) { for form in forms { d.fill(form, .down(r, 0xFFFFFF, 0xB9BDC2)) } }

    /// Lit when the station is one of the presets.
    private static func star(_ d: inout Drawing, _ r: CGRect, _ radio: Showing.Radio) {
        d.fill(Sign.star(r), radio.preset == nil ? .down(r, 0x8A9096, 0x565B61) : .down(r, 0x9AD2F8, 0x3E9BE0))
    }

    private static func info(_ d: inout Drawing, _ r: CGRect) {
        d.fill(.oval(r), .down(r, 0xC9CDD2, 0x7D838A))
        d.text("i", r, Typeface(.helveticaBold, r.height * 0.72), 0x1C1F23, .centre)
    }

    /// The strip that a finger pulls past the red needle. A yellow triangle marks each station.
    private static func strip(_ d: inout Drawing, _ r: CGRect, _ radio: Showing.Radio, span: Double, size: Double) {
        let middle = Double(radio.frequency) / 10, from = max(middle - span / 2, 87.5), to = min(middle + span / 2, 107.9), each = r.width / span
        d.fill(r, .across(r, at: [(0, 0x050505), (0.5, 0x2F2B26), (1, 0x050505)]))
        d.fill(CGRect(r.minX, r.minY, r.width, 1), .white(0.16))
        let part = CGRect(r.midX + (from - middle) * each, r.minY, (to - from) * each, r.height)
        d.numbers(CGRect(part.minX, r.minY + 2, part.width, r.height * 0.42), from: from, to: to, (88...107).filter { Double($0) >= from && Double($0) <= to }, Typeface(.helveticaBold, size), .white(0.85))
        d.ruler(CGRect(part.minX, r.minY + r.height * 0.5, part.width, r.height * 0.4), from: from, to: to, each: 0.2, long: 5, short: 0.6, stands: true, .white(0.45), 1.2)
        for spot in radio.presets where Double(spot) / 10 >= from && Double(spot) / 10 <= to {
            let x = r.midX + (Double(spot) / 10 - middle) * each
            d.fill(.polygon([(x - size * 0.34, r.maxY - 1), (x + size * 0.34, r.maxY - 1), (x, r.maxY - size * 0.62)]), 0xF7C52E)
        }
        d.fill(CGRect(r.midX - 1.2, r.minY + 2, 2.4, r.height - 4), .down(r, 0xFF5A3C, 0xC81E10))
        // The strip lies on a drum, so its ends are in the dark.
        d.fill(r, .across(r, at: [(0, .black(0.75)), (0.22, .black(0)), (0.78, .black(0)), (1, .black(0.75))]))
    }

    private static func nanoBar(_ d: inout Drawing, _ w: Double, _ now: Showing, title: String, back: Bool, _ picture: inout Picture) {
        let bar = CGRect(0, 0, w, 26)
        d.fill(bar, .down(bar, 0xF3F4F5, 0xC9CCCF))
        d.fill(CGRect(0, 25, w, 1), 0x8F9499)
        d.fill(Sign.chevron(CGRect(8, 7, 7, 12), 2.6).map { $0 }, .clear)
        d.text(title, CGRect(10, 0, 150, 26), Typeface(.helveticaBold, 15.5), 0x2B2F34)
        let play = CGRect(w - 53, 7, 11, 12)
        if now.track != nil { d.fill(now.isPlaying ? Sign.play(play) : Sign.pause(play), 0x4C9BDD) }
        let cell = CGRect(w - 34, 7, 26, 12)
        d.fill(cell, 0xE6E8EA)
        let level = CGRect(cell.minX, cell.minY, cell.width * now.battery, cell.height)
        d.fill(level, .down(level, 0x9BD67F, 0x4FA436))
        d.stroke(.rect(cell), 0x5F656B, 1)
        d.fill(CGRect(cell.maxX + 1, 10.5, 2, 5), 0x5F656B)
    }

    // MARK: iPod nano, 6th generation

    static let nanoSquare = Firmware(title: "", visible: 99, home: [
        Entry("Playlists", .playlists, .playlists), Entry("Now Playing", .nowPlaying, .nowPlaying), Entry("Artists", .artists, .artists), Entry("Songs", .songs, .songs),
        Entry("Radio", .radio, .radio), Entry("Albums", .albums, .albums), Entry("Photos", .empty("No photos"), .photos), touchSettings,
        Entry("Clock", .clock, .clock), Entry("Podcasts", .empty("No podcasts"), .podcasts), Entry("Shuffle", .shuffleSongs, .shuffle), Entry("Clickabilly", .app, .app),
    ]) { now in
        var d = Drawing(), picture = Picture()
        let w = 240.0, all = CGRect(0, 0, 240, 240)
        if now.page == .home {
            // Pages of four, swiped sideways: `top` counts pages.
            droplets(&d, all)
            let pages = (now.rows.count + 3) / 4, page = min(now.selection / 4, max(pages - 1, 0))
            for (index, row) in now.rows.enumerated() where index / 4 == page {
                let place = index % 4, r = CGRect(at: 64 + Double(place % 2) * 112, 67 + Double(place / 2) * 102, 78, 78)
                (row.icon ?? .app).button(&d, r)
                d.text(row.title, CGRect(r.midX - 56, r.maxY + 3, 112, 19), Typeface(.helveticaBold, 14.5), .black(0.6), .centre)
                d.text(row.title, CGRect(r.midX - 56, r.maxY + 2, 112, 19), Typeface(.helveticaBold, 14.5), 0xFFFFFF, .centre)
                picture.targets.append(.init(area: r.insetBy(dx: -10, dy: -6), action: .row(index), label: row.title))
            }
            for dot in 0..<pages { d.fill(.circle(120 + (Double(dot) - Double(pages - 1) / 2) * 13, 232, 3.4), dot == page ? .white(1) : .black(0.45)) }
            status(&d, w, 24, now, ink: 0xFFFFFF, back: nil, label: nil)
        } else if now.page == .playing, let track = now.track {
            d.cover(all)
            // Everything lies over the cover.
            d.fill(all, .black(0.5))
            d.text(track.artist, CGRect(8, 6, 224, 20), Typeface(.helvetica, 16), 0xFFFFFF, .centre, .slide)
            d.text(track.title, CGRect(8, 25, 224, 20), Typeface(.helveticaBold, 16), 0xFFFFFF, .centre, .slide)
            d.text(track.album, CGRect(8, 44, 224, 20), Typeface(.helvetica, 16), 0xFFFFFF, .centre, .slide)
            func chrome(_ forms: [Form], _ r: CGRect) { for form in forms { d.fill(form, .down(r, 0xFFFFFF, 0xB9BDC2)) } }
            let left = CGRect(at: 42, 118, 42, 26), middle = CGRect(at: 120, 118, 30, 38), right = CGRect(at: 198, 118, 42, 26)
            chrome(Sign.previous(left), left)
            chrome(now.isPlaying ? Sign.pause(middle) : Sign.play(middle), middle)
            chrome(Sign.next(right), right)
            if now.volume != nil {
                d.fill(Sign.speaker(CGRect(16, 188, 14, 14), waves: 0), 0xFFFFFF)
                d.fill(Sign.speaker(CGRect(208, 188, 18, 14), waves: 2), 0xFFFFFF)
                slider(&d, CGRect(40, 187, 158, 16), now.volume ?? 0, knob: 9)
            } else {
                d.text(now.played, CGRect(8, 164, 60, 16), Typeface(.helveticaBold, 13), 0xFFFFFF)
                d.text(now.left, CGRect(172, 164, 60, 16), Typeface(.helveticaBold, 13), 0xFFFFFF, .trailing)
                slider(&d, CGRect(18, 187, 204, 16), now.fraction, knob: 9)
            }
            d.fill(Sign.shuffle(CGRect(205, 215, 22, 14)), now.shuffle ? 0x6DB4F5 : .white(0.7))
            d.fill(now.repeatMode == .one ? Sign.loopOnce(CGRect(109, 215, 25, 14)) : Sign.loop(CGRect(109, 215, 22, 14)), now.repeatMode == .off ? .white(0.7) : 0x6DB4F5)
            d.fill(Sign.back(CGRect(14, 214, 11, 14)), .white(0.85))
            picture.targets = [
                .init(area: CGRect(0, 204, 60, 36), action: .key(.menu), label: "Back"), .init(area: CGRect(180, 204, 60, 36), action: .key(.shuffle), label: "Shuffle"),
                .init(area: CGRect(84, 204, 72, 36), action: .key(.repeats), label: "Repeat"),
                .init(area: CGRect(4, 76, 76, 84), action: .key(.previous), label: "Previous"), .init(area: CGRect(82, 76, 76, 84), action: .key(.play), label: "Play or pause"),
                .init(area: CGRect(160, 76, 76, 84), action: .key(.next), label: "Next"), now.volume == nil ? .init(area: CGRect(8, 172, 224, 32), action: .scrub, label: "Position", inset: 10)
                    : .init(area: CGRect(28, 172, 182, 32), action: .volume, label: "Volume", inset: 12),
            ]
        } else {
            d.fill(all, 0xFFFFFF)
            let rows = now.rows, row = 48.0
            if now.isClock {
                d.clock(now, in: CGRect(10, 44, 220, 192), Typeface(.helveticaBold, 21), Typeface(.helvetica, 14.5), ink: 0x2B2F34, grey: 0x7D838A)
            } else if let message = now.message ?? (now.page == .playing ? "Nothing is playing" : nil) {
                d.text(message, CGRect(16, 60, 208, 150), Typeface(.helveticaBold, 18), 0x7D838A, .centre, .wrap)
            } else {
                picture.scroller = Scroller(area: CGRect(0, 40, w, 200), rowHeight: row) { index in
                    var d = Drawing()
                    guard rows.indices.contains(index) else { return d }
                    let entry = rows[index], art = entry.opens && entry.art != nil, x = art ? 56.0 : 9, room = entry.isCurrent ? 30.0 : 8
                    if art { d.steps.append(.image(entry.art, CGRect(0, 0, 47, 47), name: entry.title)) }
                    d.text(entry.title, CGRect(x, entry.detail.isEmpty ? 0 : 5, w - x - room - (entry.value.isEmpty ? 0 : 74), entry.detail.isEmpty ? row : 22), Typeface(.helveticaBold, 18), 0x141414)
                    d.text(entry.detail, CGRect(x, 25, w - x - room, 18), Typeface(.helvetica, 14), 0x7D8187)
                    d.text(entry.value, CGRect(w - 80, 0, 71, row), Typeface(.helvetica, 16), 0x385487, .trailing)
                    if entry.isCurrent { d.fill(Sign.speaker(CGRect(w - 27, 17, 17, 15), waves: 2), 0x3B78D8) }
                    d.fill(CGRect(0, row - 1, w, 1), 0xDADCDE)
                    return d
                }
            }
            let bar = CGRect(0, 0, w, 40)
            d.fill(bar, .down(bar, at: [(0, 0xB0BCCD), (0.5, 0x889BB3), (0.51, 0x8195AF), (1, 0x6D84A2)]))
            d.text(now.title, CGRect(44, 0, 152, 40), Typeface(.helveticaBold, 18), 0xFFFFFF, .centre)
            d.fill(Sign.back(CGRect(14, 12, 12, 16)), 0xFFFFFF)
            picture.targets.append(.init(area: CGRect(0, 0, 48, 42), action: .key(.menu), label: "Back"))
            if now.track != nil {
                d.fill(Icon.nowPlaying.forms(CGRect(207, 9, 22, 22)), 0xFFFFFF)
                picture.targets.append(.init(area: CGRect(192, 0, 48, 42), action: .nowPlaying, label: "Now Playing"))
            }
        }
        if let notice = now.notice { picture.over.banner(notice, in: all, Typeface(.helveticaBold, 14)) }
        picture.drawing = d
        return picture
    }.with {
        $0.pageSize = 4
        $0.tuner = Tuner(title: "Radio", list: "Local Stations") { now in
            guard let radio = now.radio else { return Picture() }
            var d = Drawing(), picture = Picture()
            let all = CGRect(0, 0, 240, 240), hasControls = now.info % 2 == 1
            night(&d, all)
            // At first only the number. A tap puts the controls there.
            if hasControls {
                let line = CGRect(0, 14, 240, 38), wide = (Double(radio.written.count) * 0.556 - 0.278) * 33
                d.text(radio.written, line.offsetBy(dx: -8, dy: 0), Typeface(.helveticaBold, 33), 0xFFFFFF, .centre)
                d.text("FM", CGRect(114 + wide / 2, 32, 30, 14), Typeface(.helveticaBold, 11.5), 0xDDE1E6)
                d.text(radio.words, CGRect(8, 54, 224, 19), Typeface(.helvetica, 15), 0xB9BDC2, .centre, .slide)
                let left = CGRect(at: 48, 112, 38, 22), middle = CGRect(at: 120, 112, 30, 30), right = CGRect(at: 192, 112, 38, 22)
                chrome(&d, Sign.previous(left), left)
                chrome(&d, radio.isMuted ? Sign.play(middle.insetBy(dx: 1, dy: 0)) : [.rect(middle.insetBy(dx: 2, dy: 2))], middle)
                chrome(&d, Sign.next(right), right)
                strip(&d, CGRect(0, 152, 240, 50), radio, span: 2.4, size: 15)
                picture.targets = [
                    .init(area: CGRect(0, 0, 240, 76), action: .key(.info), label: "Hide the controls"), .init(area: CGRect(0, 152, 240, 50), action: .dial(2.4), label: "Frequency"),
                    .init(area: CGRect(6, 78, 78, 72), action: .key(.previous), label: "Previous station"), .init(area: CGRect(84, 78, 72, 72), action: .key(.play), label: "Play or stop"),
                    .init(area: CGRect(156, 78, 78, 72), action: .key(.next), label: "Next station"),
                ]
            } else {
                d.text(radio.artist, CGRect(8, 14, 224, 20), Typeface(.helvetica, 16), 0xB9BDC2, .centre, .slide)
                d.text(radio.title, CGRect(8, 33, 224, 22), Typeface(.helveticaBold, 17), 0xFFFFFF, .centre, .slide)
                d.text(radio.station ?? "", CGRect(8, 54, 224, 19), Typeface(.helvetica, 15), 0xB9BDC2, .centre, .slide)
                huge(&d, radio, CGRect(0, 78, 240, 110), 88)
                picture.targets = [.init(area: CGRect(0, 0, 240, 200), action: .key(.info), label: "Show the controls")]
            }
            if let volume = now.volume {
                d.fill(CGRect(0, 176, 240, 30), .black(0.72))
                d.fill(Sign.speaker(CGRect(16, 184, 14, 14), waves: 0), 0xFFFFFF)
                d.fill(Sign.speaker(CGRect(208, 184, 18, 14), waves: 2), 0xFFFFFF)
                slider(&d, CGRect(40, 183, 158, 16), volume, knob: 9, silver: true)
            }
            star(&d, CGRect(46, 211, 21, 21), radio)
            d.fill(Sign.back(CGRect(14, 214, 11, 14)), .white(0.85))
            for (dot, isOn) in [(0.0, !hasControls), (1, hasControls)] { d.fill(.circle(114 + dot * 12, 222, 2.8), .white(isOn ? 1 : 0.35)) }
            info(&d, CGRect(209, 211, 21, 21))
            picture.targets += [.init(area: CGRect(0, 202, 44, 38), action: .key(.menu), label: "Back"), .init(area: CGRect(190, 202, 50, 38), action: .key(.presets), label: "Stations")]
            if let notice = now.notice { picture.over.banner(notice, in: all, Typeface(.helveticaBold, 14)) }
            picture.drawing = d
            return picture
        }
    }
}

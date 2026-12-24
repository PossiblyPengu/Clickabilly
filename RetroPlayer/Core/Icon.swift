import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

/// Pictures for menu entries, drawn for this app.
enum Icon: String, CaseIterable, Sendable {
    case music, videos, photos, podcasts, radio, voice, settings, nowPlaying, playlists, albums, songs, artists, shuffle, extras, folder, power, app, store, social, genres,
         clock, calendar, contacts, notes, calculator, person, more, web, camera, repeats, sound

    /// In one colour, to fit a box.
    func forms(_ r: CGRect) -> [Form] {
        func box(_ x: Double, _ y: Double, _ w: Double, _ h: Double) -> CGRect { CGRect(r.minX + r.width * x, r.minY + r.height * y, r.width * w, r.height * h) }
        let s = r.width
        switch self {
        case .music, .songs: return Sign.note(box(0.14, 0.06, 0.72, 0.88))
        case .videos:
            // A strip of film, with its holes.
            var film: [Form] = [.round(box(0.03, 0.12, 0.94, 0.76), s * 0.05), .rect(box(0.25, 0.2, 0.5, 0.27)), .rect(box(0.25, 0.53, 0.5, 0.27))]
            for left in [0.09, 0.83] { for hole in 0..<4 { film.append(.rect(box(left, 0.19 + Double(hole) * 0.17, 0.08, 0.1))) } }
            return [.joined(film)]
        case .photos: return [.joined(.rect(box(0.04, 0.14, 0.92, 0.72)), .rect(box(0.12, 0.22, 0.76, 0.56))), .polygon([(r.minX + s * 0.16, r.minY + r.height * 0.74), (r.minX + s * 0.4, r.minY + r.height * 0.4), (r.minX + s * 0.56, r.minY + r.height * 0.6), (r.minX + s * 0.68, r.minY + r.height * 0.48), (r.minX + s * 0.84, r.minY + r.height * 0.74)]), .oval(box(0.62, 0.27, 0.14, 0.14))]
        case .podcasts:
            let x = r.midX, y = r.minY + r.height * 0.4
            return [.circle(x, y, s * 0.11), .round(box(0.4, 0.55, 0.2, 0.42), s * 0.08), .arc(x, y, inner: s * 0.2, outer: s * 0.27, from: 130, to: 410), .arc(x, y, inner: s * 0.35, outer: s * 0.42, from: 125, to: 415)]
        case .radio:
            let x = r.midX, y = r.minY + r.height * 0.3
            let foot = Double(r.maxY), near = s * 0.13, far = s * 0.22, thin = s * 0.04
            let mast: [(Double, Double)] = [(x - thin, y), (x + thin, y), (x + far, foot), (x + near, foot), (x, y + s * 0.2), (x - near, foot), (x - far, foot)]
            var forms: [Form] = [.circle(x, y, s * 0.07), .polygon(mast)]
            for inner in [s * 0.17, s * 0.3] {
                for from in [-45.0, 135] { forms.append(.arc(x, y, inner: inner, outer: inner + s * 0.06, from: from, to: from + 90)) }
            }
            return forms
        case .voice:
            return [.round(box(0.36, 0.02, 0.28, 0.54), s * 0.14), .arc(r.midX, r.minY + r.height * 0.42, inner: s * 0.23, outer: s * 0.3, from: 0, to: 180), .rect(box(0.465, 0.7, 0.07, 0.2)), .rect(box(0.3, 0.9, 0.4, 0.07))]
        case .settings:
            let teeth = (0..<32).map { i -> (Double, Double) in
                let a = (Double(i / 4) + [-0.24, -0.15, 0.15, 0.24][i % 4]) * .pi / 4, d = i % 4 == 1 || i % 4 == 2 ? 0.49 : 0.375
                return (r.midX + cos(a) * s * d, r.midY + sin(a) * s * d)
            }
            return [.joined(.polygon(teeth), .circle(r.midX, r.midY, s * 0.16))]
        case .nowPlaying: return [.joined(.circle(r.midX, r.midY, s * 0.47), .circle(r.midX, r.midY, s * 0.39))] + Sign.play(box(0.38, 0.28, 0.34, 0.44))
        case .playlists: return [(0.1, 0.94), (0.3, 0.94), (0.5, 0.42), (0.7, 0.42)].map { .rect(box(0.03, $0.0, $0.1, 0.09)) } + Sign.note(box(0.54, 0.47, 0.42, 0.49))
        case .albums: return [.joined(.rect(box(0.2, 0.04, 0.76, 0.76)), .circle(r.minX + s * 0.58, r.minY + r.height * 0.42, s * 0.25), .circle(r.minX + s * 0.58, r.minY + r.height * 0.42, s * 0.08)), .polygon([(r.minX + s * 0.04, r.minY + r.height * 0.2), (r.minX + s * 0.13, r.minY + r.height * 0.2), (r.minX + s * 0.13, r.minY + r.height * 0.87), (r.minX + s * 0.8, r.minY + r.height * 0.87), (r.minX + s * 0.8, r.minY + r.height * 0.96), (r.minX + s * 0.04, r.minY + r.height * 0.96)])]
        case .artists:
            // Somebody at a microphone.
            return person(box(0.32, 0.04, 0.68, 0.92)) + [.round(box(0.05, 0.2, 0.16, 0.25), s * 0.08), .rect(box(0.105, 0.49, 0.05, 0.4)), .round(box(0, 0.89, 0.26, 0.07), s * 0.03)]
        case .person, .contacts, .social: return person(box(0.08, 0.03, 0.84, 0.93))
        case .shuffle: return Sign.shuffle(box(0.04, 0.2, 0.92, 0.6))
        case .extras: return Sign.star(r)
        case .folder:
            func at(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: r.minX + s * x, y: r.minY + r.height * y) }
            return [.path([.move(at(0.09, 0.14)), .line(at(0.36, 0.14)), .curve(at(0.41, 0.14), at(0.42, 0.25), at(0.47, 0.25)), .line(at(0.91, 0.25)), .curve(at(0.94, 0.25), at(0.96, 0.27), at(0.96, 0.3)),
                           .line(at(0.96, 0.81)), .curve(at(0.96, 0.84), at(0.94, 0.86), at(0.91, 0.86)), .line(at(0.09, 0.86)), .curve(at(0.06, 0.86), at(0.04, 0.84), at(0.04, 0.81)),
                           .line(at(0.04, 0.19)), .curve(at(0.04, 0.16), at(0.06, 0.14), at(0.09, 0.14)), .close])]
        case .power: return [.arc(r.midX, r.midY, inner: s * 0.32, outer: s * 0.42, from: -50, to: 230), .rect(box(0.45, 0.04, 0.1, 0.42))]
        case .app: return [.joined(.round(box(0.2, 0.02, 0.6, 0.96), s * 0.08), .rect(box(0.28, 0.1, 0.44, 0.3)), .circle(r.midX, r.minY + r.height * 0.68, s * 0.2), .circle(r.midX, r.minY + r.height * 0.68, s * 0.07))]
        case .store: return [.joined(.circle(r.midX, r.midY, s * 0.47), .circle(r.midX, r.midY, s * 0.4))] + Sign.note(box(0.29, 0.25, 0.39, 0.46))
        case .genres:
            // A guitar.
            let low = (r.minX + s * 0.29, r.minY + r.height * 0.71)
            return [.joined(.circle(low.0, low.1, s * 0.25), .circle(low.0, low.1, s * 0.075)), .circle(r.minX + s * 0.49, r.minY + r.height * 0.51, s * 0.17),
                    Sign.band([(r.minX + s * 0.52, r.minY + r.height * 0.48), (r.minX + s * 0.86, r.minY + r.height * 0.14)], s * 0.08),
                    Sign.band([(r.minX + s * 0.83, r.minY + r.height * 0.17), (r.minX + s * 0.97, r.minY + r.height * 0.03)], s * 0.15)]
        case .clock: return [.joined(.circle(r.midX, r.midY, s * 0.47), .circle(r.midX, r.midY, s * 0.39)), .rect(box(0.46, 0.2, 0.08, 0.34)), .rect(box(0.46, 0.46, 0.28, 0.08))]
        case .calendar:
            var forms: [Form] = [.joined(.round(box(0.06, 0.1, 0.88, 0.84), s * 0.06), .rect(box(0.14, 0.34, 0.72, 0.52)))]
            for left in [0.22, 0.44, 0.66] { for top in [0.42, 0.62] { forms.append(.rect(box(left, top, 0.12, 0.12))) } }
            return forms
        case .notes: return [.joined(.rect(box(0.1, 0.06, 0.8, 0.88)), .rect(box(0.18, 0.26, 0.64, 0.6)))] + (0..<4).map { .rect(box(0.24, 0.34 + Double($0) * 0.13, 0.52, 0.04)) }
        case .calculator:
            var parts: [Form] = [.round(box(0.12, 0.03, 0.76, 0.94), s * 0.07), .rect(box(0.21, 0.12, 0.58, 0.18))]
            for row in 0..<4 { for column in 0..<3 { parts.append(.rect(box(0.21 + Double(column) * 0.215, 0.38 + Double(row) * 0.135, 0.15, 0.085))) } }
            return [.joined(parts)]
        case .camera:
            let lens = (r.midX, r.minY + r.height * 0.55)
            return [.box(box(0.33, 0.13, 0.34, 0.14), s * 0.05, s * 0.05, 0, 0), .joined(.round(box(0.03, 0.24, 0.94, 0.62), s * 0.08), .circle(lens.0, lens.1, s * 0.24), .circle(lens.0, lens.1, s * 0.16))]
        case .repeats: return Sign.loop(box(0.05, 0.24, 0.9, 0.52))
        case .sound: return Sign.speaker(box(0.06, 0.2, 0.86, 0.6), waves: 3)
        case .more: return (0..<3).map { .circle(r.minX + s * (0.2 + 0.3 * Double($0)), r.midY, s * 0.09) }
        case .web:
            // A globe: the rim, two meridians, and the lines across, cut to fit.
            func ring(_ wide: Double, _ thick: Double) -> Form { .joined(.oval(CGRect(at: r.midX, r.midY, s * wide, s * 0.94)), .oval(CGRect(at: r.midX, r.midY, s * (wide - thick * 2), s * (0.94 - thick)))) }
            let across = [-0.23, 0, 0.23].map { y -> Form in
                let half = (0.44 * 0.44 - y * y).squareRoot() * s
                return .rect(CGRect(at: r.midX, r.midY + y * s, half * 2, s * 0.05))
            }
            return [ring(0.94, 0.07), ring(0.46, 0.05), .rect(CGRect(at: r.midX, r.midY, s * 0.05, s * 0.88))] + across
        }
    }

    /// Head and shoulders.
    private func person(_ r: CGRect) -> [Form] {
        func at(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: r.minX + r.width * x, y: r.minY + r.height * y) }
        let head = CGRect(at: r.midX, r.minY + r.height * 0.285, min(r.width, r.height) * 0.47, r.height * 0.57)
        return [.oval(head), .path([.move(at(0, 1)), .curve(at(0, 0.8), at(0.05, 0.75), at(0.2, 0.7)), .curve(at(0.3, 0.665), at(0.34, 0.65), at(0.36, 0.59)),
                                    .curve(at(0.45, 0.665), at(0.55, 0.665), at(0.64, 0.59)), .curve(at(0.66, 0.65), at(0.7, 0.665), at(0.8, 0.7)), .curve(at(0.95, 0.75), at(1, 0.8), at(1, 1)), .close])]
    }

    /// The ones that were little scenes rather than a white sign, drawn over the whole button. False if this is not one of them.
    private func scene(_ d: inout Drawing, _ r: CGRect) -> Bool {
        let u = r.width / 100
        func b(_ x: Double, _ y: Double, _ w: Double, _ h: Double) -> CGRect { CGRect(r.minX + x * u, r.minY + y * u, w * u, h * u) }
        func p(_ x: Double, _ y: Double) -> (Double, Double) { (r.minX + x * u, r.minY + y * u) }
        switch self {
        case .calendar:
            // Today, on a pad with a red head.
            let now = Date(), calendar = Calendar.current, head = b(0, 0, 100, 29)
            d.fill(r, .down(r, 0xFFFFFF, 0xF6F6F6, 0xE2E3E5))
            d.fill(head, .down(head, 0xE0564A, 0xB3261E))
            d.fill(b(0, 28, 100, 1.4), .black(0.35))
            d.text(calendar.weekdaySymbols[calendar.component(.weekday, from: now) - 1], b(4, 5, 92, 20), Typeface(.helveticaBold, 15.5 * u), .white(), .centre)
            d.text("\(calendar.component(.day, from: now))", b(0, 32, 100, 64), Typeface(.helveticaBold, 60 * u), 0x26282B, .centre)
        case .clock:
            d.fill(r, .down(r, 0x4A4D52, 0x0A0B0C))
            let (x, y) = p(50, 50), face = Form.circle(x, y, 41 * u)
            d.fill(face, .down(face.bounds, 0xFFFFFF, 0xDFE2E5))
            d.stroke(face, .down(face.bounds, 0x77797D, 0xC9CBCE), 2.4 * u)
            for hour in 0..<12 {
                let a = Double(hour) * .pi / 6, long = hour % 3 == 0 ? 9.0 : 5
                d.fill(Sign.band([(x + cos(a) * (36 - long) * u, y + sin(a) * (36 - long) * u), (x + cos(a) * 36 * u, y + sin(a) * 36 * u)], (hour % 3 == 0 ? 3.6 : 2) * u), 0x232528)
            }
            for (turn, long, thick) in [(-0.86, 20.0, 5.0), (0.86, 31, 3.8)] {
                d.fill(Sign.band([(x - sin(turn) * 6 * u, y + cos(turn) * 6 * u), (x + sin(turn) * long * u, y - cos(turn) * long * u)], thick * u), 0x17181A)
            }
            d.fill(.circle(x, y, 4 * u), 0x17181A)
        case .photos:
            // A sunflower against the sky.
            d.fill(r, .down(r, 0x3E8FD8, 0x9FD3F3))
            let (x, y) = p(50, 50)
            d.fill(Sign.band([p(50, 60), p(46, 84), p(48, 104)], 6 * u), 0x4C8A2A)
            for (count, long, wide, shift, tints) in [(15, 45.0, 8.5, 0.0, (Tint(0xF3A712), Tint(0xD9820A))), (15, 39, 8, 0.21, (0xFFD93B, 0xF4AE16))] {
                for i in 0..<count {
                    let a = Double(i) * 2 * .pi / Double(count) + shift, c = cos(a) * u, s = sin(a) * u
                    func at(_ out: Double, _ side: Double) -> CGPoint { CGPoint(x: x + c * out - s * side, y: y + s * out + c * side) }
                    d.fill(.path([.move(at(12, 0)), .curve(at(18, wide), at(long * 0.72, wide), at(long, 0)), .curve(at(long * 0.72, -wide), at(18, -wide), at(12, 0)), .close]), i % 2 == 0 ? tints.0 : tints.1)
                }
            }
            d.fill(.circle(x, y, 17 * u), .radial(Ink.even([0x8A5A22, 0x4E2C0C, 0x2E1806]), CGPoint(x: x - 3 * u, y: y - 4 * u), 20 * u))
            for (ring, count) in [(5.0, 6), (9.5, 11), (14, 16)] {
                for i in 0..<count { let a = Double(i) * 2 * .pi / Double(count) + ring; d.fill(.circle(x + cos(a) * ring * u, y + sin(a) * ring * u, 1.1 * u), Tint(0xD9A24A, 0.7)) }
            }
        case .notes:
            let head = b(0, 0, 100, 21)
            d.fill(r, .down(r, 0xFFF7BE, 0xF8E27A))
            for line in 0..<7 { d.fill(b(0, 33 + Double(line) * 10.5, 100, 1.3), Tint(0x9C8A4A, 0.55)) }
            d.fill(b(15, 21, 1.1, 79), Tint(0xC8483A, 0.6))
            d.fill(b(17.6, 21, 1.1, 79), Tint(0xC8483A, 0.6))
            d.fill(head, .down(head, 0x8A5530, 0x5B3318))
            d.fill(b(0, 21, 100, 2.6), .down(b(0, 21, 100, 2.6), .black(0.35), .clear))
            for stitch in 0..<12 { d.fill(b(3 + Double(stitch) * 8.3, 15.6, 4.6, 1.3), Tint(0xE2B98A, 0.8)) }
        case .calculator:
            for (i, tints) in [(Tint(0x6E6A66), Tint(0x3C3936)), (0x6E6A66, 0x3C3936), (0x6E6A66, 0x3C3936), (0xF7A23B, 0xD96A0B)].enumerated() {
                let cell = b(Double(i % 2) * 50, Double(i / 2) * 50, 50, 50), inner = cell.insetBy(dx: 0.8 * u, dy: 0.8 * u)
                d.fill(cell, 0x1E1C1A)
                d.fill(inner, .down(inner, tints.0, tints.1))
            }
            func sign(_ x: Double, _ y: Double, _ turn: Double) { let c = cos(turn) * 11, s = sin(turn) * 11; d.fill(Sign.band([p(x - c, y - s), p(x + c, y + s)], 5.4 * u), .white()) }
            sign(27, 28, 0); sign(27, 28, .pi / 2)
            sign(73, 28, 0)
            sign(27, 72, .pi / 4); sign(27, 72, -.pi / 4)
            sign(73, 67.5, 0); sign(73, 77, 0)
        case .settings:
            d.fill(r, .down(r, 0xD5D8DB, 0x878C92))
            for (x, y, size, light, dark) in [(82.0, 22.0, 44.0, Tint(0x9A9FA5), Tint(0x5E6369)), (20, 86, 48, 0x9A9FA5, 0x5E6369), (48, 50, 72, 0x5B6066, 0x24272B)] {
                let gear = b(x - size / 2, y - size / 2, size, size)
                d.fill(Icon.settings.forms(gear.offsetBy(dx: 0, dy: 1.8 * u)), .white(0.45))
                d.fill(Icon.settings.forms(gear), .down(gear, light, dark))
                d.stroke(.circle(gear.midX, gear.midY, size * 0.27 * u), .white(0.2), 1.2 * u)
            }
        case .contacts:
            // A leather address book with its tabs.
            d.fill(r, .down(r, 0xC08A54, 0x7E4E24))
            for (i, tint) in [Tint(0xD9574A), 0xE9A83A, 0x7BB24A, 0x4E93CC].enumerated() { d.fill(b(89, 14 + Double(i) * 19, 11, 15), .down(b(89, 14 + Double(i) * 19, 11, 15), tint, tint.darker(0.2))) }
            d.fill(b(0, 0, 13, 100), .across(b(0, 0, 13, 100), 0x5E3716, 0x8B5A2E))
            d.fill(b(13, 0, 1.4, 100), .black(0.3))
            let body = b(24, 20, 56, 62)
            d.fill(person(body.offsetBy(dx: 0, dy: 1.6 * u)), .white(0.28))
            d.fill(person(body), .down(body, 0x6B3F1A, 0x4A290E))
        case .videos:
            // A clapperboard.
            d.fill(r, .down(r, 0x7CC4F6, 0x1F63C6))
            func bars(_ d: inout Drawing, _ y: Double, _ lean: Double) {
                let stick = b(17, y, 66, 13)
                d.fill(stick, .down(stick, 0xFFFFFF, 0xD5DEE8))
                d.group(clip: .rect(stick)) { d in
                    for i in 0..<5 { let x = 14 + Double(i) * 16.5; d.fill(.polygon([p(x + max(lean, 0), y), p(x + 8 + max(lean, 0), y), p(x + 8 + max(-lean, 0), y + 13), p(x + max(-lean, 0), y + 13)]), 0x23303F) }
                }
            }
            d.turned(-14, about: CGPoint(x: r.minX + 19 * u, y: r.minY + 36 * u)) { bars(&$0, 24, 6) }
            bars(&d, 38, -6)
            let board = b(17, 51, 66, 32)
            d.fill(board, .down(board, 0xFFFFFF, 0xC9D5E2))
            for line in [60.0, 71] { d.fill(b(23, line, 54, 1.8), Tint(0x23303F, 0.45)) }
            d.fill(b(49, 61, 1.8, 10), Tint(0x23303F, 0.45))
        default: return false
        }
        return true
    }

    /// Colours of its button, top and bottom.
    private var colours: (Tint, Tint) {
        switch self {
        case .music: (0xF9B233, 0xE8590C)
        case .videos: (0x6FB7F2, 0x1E62C8)
        case .photos: (0x6FD0F5, 0x1480C9)
        case .podcasts: (0xC68BE8, 0x7A2BB0)
        case .radio: (0x7D8FA8, 0x2C3B52)
        case .settings, .calculator, .camera: (0xA9AEB4, 0x4C5157)
        case .playlists: (0x8CC8F5, 0x2E7FD0)
        case .songs: (0xF7D54A, 0xE09A12)
        case .artists: (0xF9CF4F, 0xE59A17)
        case .albums: (0x9CD66B, 0x3F9427)
        case .nowPlaying: (0xC9CDD1, 0x83888E)
        case .genres: (0xF08A8A, 0xBE2A2F)
        case .shuffle: (0xC68BE8, 0x7A2BB0)
        case .store: (0xD08BF0, 0x8427B8)
        case .clock: (0x3A3D42, 0x0E0F11)
        case .calendar: (0xFFFFFF, 0xDADDE0)
        case .contacts, .person, .social: (0xC79A62, 0x8A5A2C)
        case .notes: (0xFCEB9A, 0xF0CE4C)
        case .app: (0x49C2B4, 0x12776F)
        default: (0xB4BAC0, 0x5F656C)
        }
    }

    /// As a glossy button, the way touchscreens of the time drew them.
    func button(_ d: inout Drawing, _ r: CGRect, round: Bool = false, gloss: Bool = true) {
        let form = round ? Form.oval(r) : .round(r, r.width * 0.175), (light, dark) = colours
        d.fill(form.moved(0, r.height * 0.03), .black(0.35))
        d.fill(form, .down(r, light, dark))
        let inner = r.insetBy(dx: r.width * 0.2, dy: r.height * 0.2)
        if self == .camera {
            // A lens let into metal, without the shine that the rest have.
            d.fill(form, .down(r, 0xC9CCD0, 0x8B8E93))
            d.stroke(.circle(r.midX, r.midY, r.width * 0.335), .down(r, .black(0.4), .white(0.7)), r.width * 0.02)
            d.lens(r.midX, r.midY, r.width * 0.33)
        } else {
            var picture = Drawing()
            if scene(&picture, r) { d.group(clip: form) { $0.add(picture) } } else {
                d.fill(forms(inner.offsetBy(dx: 0, dy: r.height * 0.015)), .black(0.22))
                d.fill(forms(inner), .white())
            }
        }
        if gloss, ![.camera, .photos, .notes, .settings, .calendar, .contacts].contains(self) {
            d.group(clip: form) { d in
                let shine = CGRect(r.minX - r.width * 0.3, r.minY - r.height * 0.62, r.width * 1.6, r.height * 1.12)
                d.fill(.oval(shine), .down(CGRect(r.minX, r.minY, r.width, r.height * 0.5), .white(0.5), .white(0.14)))
            }
        }
        d.stroke(form.inset(r.width * 0.008), .down(r, .white(0.6), .white(0.05)), r.width * 0.016)
    }
}

import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

/// Pictures for menu entries, drawn for this app.
enum Icon: String, CaseIterable, Sendable {
    case music, videos, photos, podcasts, radio, voice, settings, nowPlaying, playlists, albums, songs, artists, shuffle, extras, folder, power, app, store, social, genres,
         clock, calendar, contacts, notes, calculator, person, more, web, camera

    /// In one colour, to fit a box.
    func forms(_ r: CGRect) -> [Form] {
        func box(_ x: Double, _ y: Double, _ w: Double, _ h: Double) -> CGRect { CGRect(r.minX + r.width * x, r.minY + r.height * y, r.width * w, r.height * h) }
        let s = r.width
        switch self {
        case .music, .songs: return Sign.note(box(0.14, 0.06, 0.72, 0.88))
        case .videos:
            return [.joined(.round(box(0.02, 0.14, 0.96, 0.72), s * 0.06), .rect(box(0.26, 0.24, 0.48, 0.24)), .rect(box(0.26, 0.54, 0.48, 0.24)))] .map { $0 }
                .enumerated().map { $0.element }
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
                let a = (Double(i) + 0.5) * .pi / 16, d = i / 2 % 2 == 0 ? 0.48 : 0.36
                return (r.midX + cos(a) * s * d, r.midY + sin(a) * s * d)
            }
            return [.joined(.polygon(teeth), .circle(r.midX, r.midY, s * 0.16))]
        case .nowPlaying: return [.joined(.circle(r.midX, r.midY, s * 0.47), .circle(r.midX, r.midY, s * 0.39))] + Sign.play(box(0.38, 0.28, 0.34, 0.44))
        case .playlists: return (0..<4).map { .rect(box(0.02, 0.14 + Double($0) * 0.2, $0 < 2 ? 0.9 : 0.5, 0.1)) } + Sign.note(box(0.58, 0.44, 0.4, 0.5))
        case .albums: return [.joined(.rect(box(0.2, 0.04, 0.76, 0.76)), .circle(r.minX + s * 0.58, r.minY + r.height * 0.42, s * 0.25), .circle(r.minX + s * 0.58, r.minY + r.height * 0.42, s * 0.08)), .polygon([(r.minX + s * 0.04, r.minY + r.height * 0.2), (r.minX + s * 0.13, r.minY + r.height * 0.2), (r.minX + s * 0.13, r.minY + r.height * 0.87), (r.minX + s * 0.8, r.minY + r.height * 0.87), (r.minX + s * 0.8, r.minY + r.height * 0.96), (r.minX + s * 0.04, r.minY + r.height * 0.96)])]
        case .artists:
            return [.oval(box(0.5, 0.06, 0.32, 0.4)), .box(box(0.34, 0.56, 0.62, 0.4), s * 0.2, s * 0.2, 0, 0), .round(box(0.02, 0.3, 0.3, 0.12), s * 0.05), .rect(box(0.14, 0.4, 0.06, 0.56))]
        case .person, .contacts, .social: return [.oval(box(0.3, 0.04, 0.4, 0.46)), .box(box(0.1, 0.58, 0.8, 0.38), s * 0.28, s * 0.28, 0, 0)]
        case .shuffle: return Sign.shuffle(box(0.04, 0.2, 0.92, 0.6))
        case .extras: return Sign.star(r)
        case .folder: return [.box(box(0.04, 0.16, 0.4, 0.2), s * 0.05, s * 0.05, 0, 0), .round(box(0.04, 0.28, 0.92, 0.58), s * 0.05)]
        case .power: return [.arc(r.midX, r.midY, inner: s * 0.32, outer: s * 0.42, from: -50, to: 230), .rect(box(0.45, 0.04, 0.1, 0.42))]
        case .app: return [.joined(.round(box(0.2, 0.02, 0.6, 0.96), s * 0.08), .rect(box(0.28, 0.1, 0.44, 0.3)), .circle(r.midX, r.minY + r.height * 0.68, s * 0.2), .circle(r.midX, r.minY + r.height * 0.68, s * 0.07))]
        case .store: return [.joined(.circle(r.midX, r.midY, s * 0.47), .circle(r.midX, r.midY, s * 0.4))] + Sign.note(box(0.3, 0.24, 0.4, 0.5))
        case .genres: return [.circle(r.minX + s * 0.3, r.minY + r.height * 0.72, s * 0.24), .circle(r.minX + s * 0.46, r.minY + r.height * 0.52, s * 0.16), .polygon([(r.minX + s * 0.48, r.minY + r.height * 0.44), (r.minX + s * 0.86, r.minY + r.height * 0.04), (r.minX + s * 0.96, r.minY + r.height * 0.14), (r.minX + s * 0.56, r.minY + r.height * 0.52)])]
        case .clock: return [.joined(.circle(r.midX, r.midY, s * 0.47), .circle(r.midX, r.midY, s * 0.39)), .rect(box(0.46, 0.2, 0.08, 0.34)), .rect(box(0.46, 0.46, 0.28, 0.08))]
        case .calendar:
            var forms: [Form] = [.joined(.round(box(0.06, 0.1, 0.88, 0.84), s * 0.06), .rect(box(0.14, 0.34, 0.72, 0.52)))]
            for left in [0.22, 0.44, 0.66] { for top in [0.42, 0.62] { forms.append(.rect(box(left, top, 0.12, 0.12))) } }
            return forms
        case .notes: return [.joined(.rect(box(0.1, 0.06, 0.8, 0.88)), .rect(box(0.18, 0.26, 0.64, 0.6)))] + (0..<4).map { .rect(box(0.24, 0.34 + Double($0) * 0.13, 0.52, 0.04)) }
        case .calculator: return [.joined(.round(box(0.1, 0.04, 0.8, 0.92), s * 0.08), .rect(box(0.2, 0.14, 0.6, 0.18)))].map { $0 }
        case .camera: return [.joined(.circle(r.midX, r.midY, s * 0.48), .circle(r.midX, r.midY, s * 0.38)), .joined(.circle(r.midX, r.midY, s * 0.33), .circle(r.midX, r.midY, s * 0.2)), .circle(r.midX, r.midY, s * 0.13)]
        case .more: return (0..<3).map { .circle(r.minX + s * (0.2 + 0.3 * Double($0)), r.midY, s * 0.09) }
        case .web: return [.joined(.circle(r.midX, r.midY, s * 0.47), .circle(r.midX, r.midY, s * 0.4)), .rect(box(0.06, 0.46, 0.88, 0.07)), .rect(box(0.465, 0.06, 0.07, 0.88))]
        }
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
        let ink: Tint = self == .calendar ? 0xC02A22 : self == .notes ? 0x8A5A2C : 0xFFFFFF
        if self == .camera {
            // A lens let into metal, without the shine that the rest have.
            d.fill(form, .down(r, 0xC9CCD0, 0x8B8E93))
            d.stroke(.circle(r.midX, r.midY, r.width * 0.335), .down(r, .black(0.4), .white(0.7)), r.width * 0.02)
            d.lens(r.midX, r.midY, r.width * 0.33)
        } else {
            d.fill(forms(inner.offsetBy(dx: 0, dy: r.height * 0.015)), .black(0.22))
            d.fill(forms(inner), ink)
        }
        if gloss, self != .camera {
            d.group(clip: form) { d in
                let shine = CGRect(r.minX - r.width * 0.3, r.minY - r.height * 0.62, r.width * 1.6, r.height * 1.12)
                d.fill(.oval(shine), .down(CGRect(r.minX, r.minY, r.width, r.height * 0.5), .white(0.5), .white(0.14)))
            }
        }
        d.stroke(form.inset(r.width * 0.008), .down(r, .white(0.6), .white(0.05)), r.width * 0.016)
    }
}

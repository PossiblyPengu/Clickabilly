import Foundation

/// Discs, beans, eggs and cubes.
extension Blueprint {
    static let pebble = Blueprint(width: 73, height: 73, depth: 23, input: .keys, firmware: .none, hasMenus: false) { skin, d in
        // Measured from its guide: 36.5 out from the middle, with a square bite for the headphones.
        let c = 36.5, tint = Tint(skin.body), bite = CGPoint(x: c + 18.7, y: c + 13.8)
        func on(_ angle: Double, _ r: Double) -> CGPoint { CGPoint(x: c + cos(angle * .pi / 180) * r, y: c + sin(angle * .pi / 180) * r) }
        // The circle, walked round in short arcs from one end of the bite to the other.
        func edge(_ r: Double, _ inset: Double) -> Form {
            let corner = CGPoint(x: bite.x - inset, y: bite.y - inset)
            let from = acos((corner.x + 1.6 - c) / r) * 180 / .pi, to = 360 + asin((corner.y - 1.6 - c) / r) * 180 / .pi
            var steps: [Form.Segment] = [.move(on(from + 2.6, r))]
            let count = 24, step = (to - from - 5.2) / Double(count), pull = 4.0 / 3 * tan(step * .pi / 720) * r
            for index in 0..<count {
                let a = from + 2.6 + Double(index) * step, b = a + step, p = on(a, r), q = on(b, r), u = a * .pi / 180, v = b * .pi / 180
                steps.append(.curve(CGPoint(x: p.x - sin(u) * pull, y: p.y + cos(u) * pull), CGPoint(x: q.x + sin(v) * pull, y: q.y - cos(v) * pull), q))
            }
            let far = sqrt(r * r - (corner.y - c) * (corner.y - c)) + c, low = sqrt(r * r - (corner.x - c) * (corner.x - c)) + c
            steps += [.curve(CGPoint(x: far + 0.3, y: corner.y - 0.4), CGPoint(x: far - 0.4, y: corner.y), CGPoint(x: far - 2, y: corner.y)), .line(CGPoint(x: corner.x + 1, y: corner.y)),
                      .curve(CGPoint(x: corner.x + 0.3, y: corner.y), CGPoint(x: corner.x, y: corner.y + 0.3), CGPoint(x: corner.x, y: corner.y + 1)), .line(CGPoint(x: corner.x, y: low - 2)),
                      .curve(CGPoint(x: corner.x, y: low - 0.4), CGPoint(x: corner.x - 0.4, y: low + 0.3), on(from + 2.6, r)), .close]
            return .path(steps)
        }
        // The black underside shows in the bite, with the socket in it.
        d.behind.fill(.circle(c, c, 35.4), 0x232426)
        let socket = CGPoint(x: c + 25.8, y: c + 16)
        d.behind.fill(.round(CGRect(at: socket.x, socket.y, 5, 4), 1), 0x0B0B0C)
        d.body(edge(36.5, 0), tint, .metal, roll: 0.8)
        let dome = edge(36.5, 0)
        // Polished steel, dished in the middle: dark near the keys, bright at the shoulder.
        d.art.fill(dome, .radial(Ink.stops([(0, 0x9DA1A6), (0.55, 0xAEB2B7), (0.7, 0xD9DCDF), (0.84, 0xFAFBFB), (0.93, 0xEDEFF0), (0.98, 0xB4B8BC), (1, 0x85898E)]), CGPoint(x: c, y: c), 36.5))
        d.art.group(clip: dome) { a in
            a.fill(.circle(c, c, 36.5), .conic(Ink.stops([(0, .white(0)), (0.08, .black(0.12)), (0.18, .white(0)), (0.34, .white(0.25)), (0.5, .black(0.05)), (0.6, .white(0.45)), (0.72, .white(0)), (0.86, .black(0.1)), (1, .white(0))]), CGPoint(x: c, y: c)))
            a.group(blur: 0.5) { $0.stroke(edge(35.2, 1.3), .white(0.8), 0.6) }
        }
        d.art.stroke(dome, .slant(dome.bounds, .white(0.7), .black(0.55)), 0.35)
        // The rubber keypad: GO, a ring for songs and lists, and a ring for the volume.
        let rubber: Tint = 0x2C2A2B, slot: Tint = 0x0E0D0E, ink: Tint = 0xF3F3F3
        d.art.fill(.circle(c, c, 20.7), .slant(CGRect(at: c, c, 41.4, 41.4), 0x3A3B3D, 0xF0F1F2))
        let pad = Form.circle(c, c, 20.2)
        d.art.fill(pad, .radial(Ink.stops([(0, rubber.lighter(0.3)), (0.55, rubber.lighter(0.22)), (0.8, rubber.lighter(0.1)), (1, rubber.darker(0.25))]), CGPoint(x: c, y: c - 3), 22))
        d.art.stroke(pad, slot, 0.5)
        func cut(_ angle: Double, _ from: Double, _ to: Double, _ width: Double) { d.art.stroke(.path([.move(on(angle, from)), .line(on(angle, to))]), slot, width) }
        for angle in [-135.0, -45, 62.7, 117.3] { cut(angle, 11.7, 20.2, 0.35) }
        for angle in [45.0, 135, 225, 315] { cut(angle, 4.2, 11.7, 0.9) }
        d.art.stroke(.circle(c, c, 11.7), slot, 0.5)
        d.art.fill(.circle(c, c, 4.2), .radial(Ink.even([0x7A7879, 0x3A3839]), CGPoint(x: c, y: c - 1), 5))
        d.art.stroke(.circle(c, c, 4.2), slot, 0.5)
        d.art.text("GO", CGRect(at: c, c, 8, 3.4), Typeface(.round, 2.7), ink, .centre)
        d.art.fill(Sign.chevronUp(CGRect(at: c, c - 15.9, 2.9, 1.7), 0.45), ink)
        d.art.fill(Sign.chevronDown(CGRect(at: c, c + 16.3, 2.9, 1.7), 0.45), ink)
        d.art.fill(Sign.up(CGRect(at: c, c - 9.8, 2.7, 1.4)), ink)
        d.art.fill(Sign.down(CGRect(at: c, c + 9.6, 2.7, 1.4)), ink)
        d.art.fill(Sign.rewind(CGRect(at: c - 9.3, c, 2.8, 2.2)), ink)
        d.art.fill(Sign.forward(CGRect(at: c + 9.5, c, 2.8, 2.2)), ink)
        d.key(.arc(c, c, inner: 11.9, outer: 20.2, from: -134, to: -46), .louder, "Volume up", reach: 0.6, repeats: true)
        d.key(.arc(c, c, inner: 11.9, outer: 20.2, from: 63.5, to: 116.5), .quieter, "Volume down", reach: 0.6, repeats: true)
        d.key(.arc(c, c, inner: 4.4, outer: 11.6, from: -134, to: -46), .next, "Next song")
        d.key(.arc(c, c, inner: 4.4, outer: 11.6, from: 46, to: 134), .previous, "Previous song")
        d.key(.arc(c, c, inner: 4.4, outer: 11.6, from: -44, to: 44), .nextList, "Next playlist")
        d.key(.arc(c, c, inner: 4.4, outer: 11.6, from: 136, to: 224), .previousList, "Previous playlist")
        d.key(.circle(c, c, 4.2), .play, "Go: play or pause", reach: 0.6)
    }
}

import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

/// How cases, keys and glass are drawn. The lamp is at the top left.
extension Device {
    /// The case: its colour, edges that curve away, and a rim where another material shows.
    /// `roll` is how many millimetres of the edge curve away.
    mutating func body(_ form: Form, _ tint: Tint, _ finish: Skin.Finish, roll: Double = 1.6, rim: Tint? = nil, rimWidth: Double = 0.5) {
        let form = fills ? Form.rect(CGRect(origin: .zero, size: size)) : form
        outline = form
        let box = form.bounds, isPale = tint.brightness > 0.6, fills = fills
        let front = rim == nil || fills ? form : form.inset(rimWidth)
        if let rim, !fills {
            art.fill(form, .slant(box, at: [(0, rim.lighter(0.65)), (0.2, rim), (0.45, rim.darker(0.28)), (0.55, rim.lighter(0.45)), (0.8, rim.darker(0.2)), (1, rim.darker(0.5))]))
        }
        switch finish {
        case .matte: art.fill(front, .slant(box, tint.lighter(0.05), tint, tint.darker(isPale ? 0.08 : 0.2)))
        case .gloss: art.fill(front, .slant(box, tint.lighter(isPale ? 0.3 : 0.1), tint, tint.darker(isPale ? 0.05 : 0.15)))
        case .metal:
            art.fill(front, .slant(box, tint.lighter(0.16), tint, tint.darker(0.16)))
            // Blasted aluminium scatters light in a broad band.
            art.fill(front, .across(box, at: [(0, .black(0.08)), (0.1, .white(0.05)), (0.35, .white(0.05)), (0.75, .black(0.02)), (1, .black(0.12))]))
        }
        guard !fills else { return }
        art.group(clip: front) { d in
            d.group(blur: roll * 0.5) { d in
                d.stroke(front, .slant(box, at: [(0, .white(isPale ? 0.9 : 0.5)), (0.3, .white(0.06)), (0.6, .black(0.08)), (1, .black(isPale ? 0.32 : 0.6))]), roll * 1.5)
            }
            d.stroke(front, .slant(box, at: [(0, .white(isPale ? 0.95 : 0.55)), (0.35, .white(0.12)), (0.7, .white(0.04)), (1, .white(0.22))]), 0.22)
        }
    }

    /// A display behind its window: the frame round it, then the glass itself.
    mutating func display(_ frame: CGRect, pixels: (Double, Double), bezel: CGRect? = nil, corner: Double = 1, colour: Tint = 0x08090A, sunk: Bool = true, screenCorner: Double = 0) {
        if let bezel {
            let form = Form.round(bezel, corner)
            art.fill(form, colour)
            if sunk {
                art.stroke(form, .down(bezel, .black(0.55), .white(0.45)), 0.3)
            } else {
                art.stroke(form, .slant(bezel, .white(0.25), .black(0.3)), 0.2)
            }
        }
        glass = Glass(frame: frame, pixels: CGSize(width: pixels.0, height: pixels.1), corner: screenCorner)
    }

    /// One diagonal reflection across a shiny front, as of a window, fading out downwards.
    mutating func shine(_ form: Form, _ strength: Double = 0.1, at place: Double = 0.42) {
        let box = form.bounds, h = box.height * min(place * 2, 1)
        gloss.group(clip: form) { d in
            d.fill(.polygon([(box.minX + box.width * 0.16, box.minY), (box.maxX, box.minY), (box.maxX, box.minY + h), (box.minX + box.width * 0.97, box.minY + h)]),
                   .down(CGRect(box.minX, box.minY, box.width, h), at: [(0, .white(strength)), (0.45, .white(strength * 0.6)), (1, .white(0))]))
        }
    }

    /// A ring set flush in the case.
    mutating func wheel(_ x: Double, _ y: Double, _ outer: Double, _ inner: Double, _ tint: Tint, middle: Tint, dish: Bool = true) {
        let ring = Form.circle(x, y, outer), hub = Form.circle(x, y, inner), box = ring.bounds, core = hub.bounds
        art.fill(ring, .slant(box, tint.lighter(0.06), tint, tint.darker(0.05)))
        art.stroke(ring, .down(box, .black(0.32), .white(0.4)), 0.22)
        art.fill(hub, dish ? .down(core, middle.darker(0.1), middle, middle.lighter(0.12)) : .slant(core, middle.lighter(0.12), middle, middle.darker(0.06)))
        art.stroke(hub, .down(core, .black(0.35), .white(0.35)), 0.22)
    }

    /// A key that stands proud of the case.
    mutating func raised(_ form: Form, _ tint: Tint, height: Double = 0.6, shine: Double = 0.35) {
        let box = form.bounds
        art.group(blur: height * 0.7) { $0.fill(form.moved(height * 0.5, height * 0.9), .black(0.42)) }
        art.fill(form, .slant(box, tint.lighter(0.12), tint, tint.darker(0.14)))
        art.group(clip: form) { d in
            d.group(blur: height * 0.5) { $0.stroke(form, .slant(box, .white(shine), .white(0), .black(0.35)), height * 1.6) }
        }
        art.stroke(form, .black(0.28), 0.14)
    }

    /// A key level with the case, seen only by the gap round it.
    mutating func flush(_ form: Form, _ tint: Tint?, gap: Double = 0.2) {
        if let tint { art.fill(form, .slant(form.bounds, tint.lighter(0.08), tint, tint.darker(0.08))) }
        art.stroke(form, .black(0.38), gap)
        art.stroke(form.moved(gap * 0.7, gap * 0.8), .white(0.22), gap * 0.6)
    }

    /// A lit ring, glowing onto what is around it.
    mutating func glow(_ form: Form, _ tint: Tint, _ width: Double) {
        art.group(blur: width * 1.8) { $0.stroke(form, tint.faded(0.75), width * 2) }
        art.stroke(form, tint, width)
        art.stroke(form, tint.lighter(0.6), width * 0.4)
    }

    /// Writes round a circle, with the tops of the letters outwards, or inwards along the bottom. `angle` is where the middle goes.
    mutating func curved(_ words: String, _ x: Double, _ y: Double, _ radius: Double, at angle: Double, _ type: Typeface, _ tint: Tint, inward: Bool = false, spacing: Double = 1.08) {
        func room(_ letter: Character) -> Double {
            let wide: Double = switch letter {
            case "I", "1", ".", "'": 0.3
            case " ": 0.34
            case "M", "W": 0.86
            case "E", "F", "L", "S", "T", "J", "P": 0.6
            default: 0.7
            }
            return wide * type.size * spacing
        }
        let whole = words.reduce(0) { $0 + room($1) }
        var along = -whole / 2
        for letter in words {
            let half = room(letter) / 2, turn = (along + half) / radius * 180 / .pi
            let place = inward ? angle - turn : angle + turn, radians = place * .pi / 180
            let at = CGPoint(x: x + cos(radians) * radius, y: y + sin(radians) * radius)
            art.turned(place + (inward ? -90 : 90), about: at) {
                $0.text(String(letter), CGRect(at: at.x, at.y, type.size * 1.6, type.size * 1.5), type, tint, .centre)
            }
            along += half * 2
        }
    }

    /// Key along an edge, such as a volume rocker, of which only a sliver shows from above.
    mutating func edgeKey(_ rect: CGRect, _ tint: Tint) {
        guard !fills else { return }
        let form = Form.round(rect, min(rect.width, rect.height) * 0.45)
        behind.fill(form, .slant(rect, tint.lighter(0.4), tint, tint.darker(0.45)))
        behind.stroke(form, .black(0.35), 0.12)
    }

    func at(_ x: Double, _ y: Double, _ w: Double, _ h: Double) -> CGRect { CGRect(at: x, y, w, h) }
}

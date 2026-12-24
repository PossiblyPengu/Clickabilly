import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

/// A colour as 0xRRGGBB, perhaps see-through.
struct Tint: Hashable, Sendable, ExpressibleByIntegerLiteral {
    var hex: UInt32
    var alpha: Double

    init(_ hex: UInt32, _ alpha: Double = 1) {
        self.hex = hex
        self.alpha = alpha
    }
    init(integerLiteral hex: UInt32) { self.init(hex) }

    static func white(_ alpha: Double = 1) -> Tint { Tint(0xFFFFFF, alpha) }
    static func black(_ alpha: Double = 1) -> Tint { Tint(0x000000, alpha) }
    static let clear = Tint(0, 0)

    func faded(_ alpha: Double) -> Tint { Tint(hex, self.alpha * alpha) }

    func mixed(with other: Tint, _ amount: Double) -> Tint {
        let mix = [16, 8, 0].reduce(UInt32(0)) { sum, shift in
            let a = Double(hex >> UInt32(shift) & 0xFF), b = Double(other.hex >> UInt32(shift) & 0xFF)
            return sum | UInt32(min(max(a + (b - a) * amount, 0), 255)) << UInt32(shift)
        }
        return Tint(mix, alpha + (other.alpha - alpha) * amount)
    }
    func lighter(_ amount: Double) -> Tint { mixed(with: 0xFFFFFF, amount) }
    func darker(_ amount: Double) -> Tint { mixed(with: 0x000000, amount) }

    /// How bright it looks, from 0 to 1.
    var brightness: Double {
        (0.299 * Double(hex >> 16 & 0xFF) + 0.587 * Double(hex >> 8 & 0xFF) + 0.114 * Double(hex & 0xFF)) / 255
    }

    /// Whether it has hardly any colour in it.
    var isGrey: Bool {
        let parts = [hex >> 16 & 0xFF, hex >> 8 & 0xFF, hex & 0xFF]
        return parts.max()! - parts.min()! < 12
    }
}

/// An outline to fill or stroke. Holes are cut wherever a path covers itself twice.
enum Form: Equatable, Sendable {
    enum Segment: Equatable, Sendable {
        case move(CGPoint), line(CGPoint), curve(CGPoint, CGPoint, CGPoint), close
    }
    case rect(CGRect)
    case round(CGRect, Double)
    case oval(CGRect)
    case path([Segment])

    static func circle(_ x: Double, _ y: Double, _ radius: Double) -> Form {
        .oval(CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2))
    }

    static func polygon(_ points: [(Double, Double)]) -> Form {
        .path(points.enumerated().map { $0 == 0 ? .move(CGPoint(x: $1.0, y: $1.1)) : .line(CGPoint(x: $1.0, y: $1.1)) } + [.close])
    }

    /// A slice of a ring. Angles are in degrees, clockwise from the right.
    static func arc(_ x: Double, _ y: Double, inner: Double, outer: Double, from start: Double, to end: Double) -> Form {
        func curve(_ radius: Double, _ a: Double, _ b: Double) -> [Segment] {
            let pieces = max(Int((abs(b - a) / 60).rounded(.up)), 1), step = (b - a) / Double(pieces) * .pi / 180
            let k = 4 / 3 * tan(step / 4) * radius
            return (0..<pieces).map { i in
                let p = a * .pi / 180 + step * Double(i), q = p + step
                return .curve(CGPoint(x: x + cos(p) * radius - sin(p) * k, y: y + sin(p) * radius + cos(p) * k),
                              CGPoint(x: x + cos(q) * radius + sin(q) * k, y: y + sin(q) * radius - cos(q) * k),
                              CGPoint(x: x + cos(q) * radius, y: y + sin(q) * radius))
            }
        }
        func point(_ radius: Double, _ angle: Double) -> CGPoint {
            CGPoint(x: x + cos(angle * .pi / 180) * radius, y: y + sin(angle * .pi / 180) * radius)
        }
        return .path([.move(point(outer, start))] + curve(outer, start, end) + [.line(point(inner, end))] + curve(inner, end, start) + [.close])
    }

    /// A box whose corners can differ, going clockwise from the top left.
    static func box(_ rect: CGRect, _ topLeft: Double, _ topRight: Double, _ bottomRight: Double, _ bottomLeft: Double) -> Form {
        let k = 0.4477, l = rect.minX, r = rect.maxX, t = rect.minY, b = rect.maxY
        return .path([
            .move(CGPoint(x: l + topLeft, y: t)), .line(CGPoint(x: r - topRight, y: t)),
            .curve(CGPoint(x: r - topRight * k, y: t), CGPoint(x: r, y: t + topRight * k), CGPoint(x: r, y: t + topRight)),
            .line(CGPoint(x: r, y: b - bottomRight)),
            .curve(CGPoint(x: r, y: b - bottomRight * k), CGPoint(x: r - bottomRight * k, y: b), CGPoint(x: r - bottomRight, y: b)),
            .line(CGPoint(x: l + bottomLeft, y: b)),
            .curve(CGPoint(x: l + bottomLeft * k, y: b), CGPoint(x: l, y: b - bottomLeft * k), CGPoint(x: l, y: b - bottomLeft)),
            .line(CGPoint(x: l, y: t + topLeft)),
            .curve(CGPoint(x: l, y: t + topLeft * k), CGPoint(x: l + topLeft * k, y: t), CGPoint(x: l + topLeft, y: t)), .close,
        ])
    }

    private var segments: [Segment] {
        switch self {
        case .path(let segments): return segments
        case .rect(let r): return Form.polygon([(r.minX, r.minY), (r.maxX, r.minY), (r.maxX, r.maxY), (r.minX, r.maxY)]).segments
        case .round(let r, let radius): return Form.box(r, radius, radius, radius, radius).segments
        case .oval(let r): return Form.box(r, 0, 0, 0, 0).isEmptyBox ? [] : Form.ellipse(r)
        }
    }
    private var isEmptyBox: Bool { bounds.width <= 0 || bounds.height <= 0 }

    private static func ellipse(_ r: CGRect) -> [Segment] {
        let k = 0.2239, w = r.width, h = r.height
        func p(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: r.minX + w * x, y: r.minY + h * y) }
        return [.move(p(0.5, 0)), .curve(p(1 - k, 0), p(1, k), p(1, 0.5)), .curve(p(1, 1 - k), p(1 - k, 1), p(0.5, 1)),
                .curve(p(k, 1), p(0, 1 - k), p(0, 0.5)), .curve(p(0, k), p(k, 0), p(0.5, 0)), .close]
    }

    /// Several outlines as one. Where they overlap, they cut holes in each other.
    static func joined(_ forms: Form...) -> Form { .path(forms.flatMap(\.segments)) }
    static func joined(_ forms: [Form]) -> Form { .path(forms.flatMap(\.segments)) }
    /// From the letters M, L, C and Z, each followed by its points, for shapes traced from a drawing.
    static func traced(_ words: String) -> Form {
        var segments: [Segment] = [], letter: Substring = "", numbers: [Double] = []
        func point(_ index: Int) -> CGPoint { CGPoint(x: numbers[index * 2], y: numbers[index * 2 + 1]) }
        for word in words.split(whereSeparator: \.isWhitespace) {
            if let number = Double(word) { numbers.append(number) } else { (letter, numbers) = (word, []) }
            switch (letter, numbers.count) {
            case ("M", 2): segments.append(.move(point(0)))
            case ("L", 2): segments.append(.line(point(0)))
            case ("C", 6): segments.append(.curve(point(0), point(1), point(2)))
            case ("Z", _): segments.append(.close)
            default: break
            }
        }
        return .path(segments)
    }

    var bounds: CGRect {
        switch self {
        case .rect(let rect), .round(let rect, _), .oval(let rect): return rect
        case .path(let segments):
            let points = segments.flatMap { segment -> [CGPoint] in
                switch segment {
                case .move(let p), .line(let p): [p]
                case .curve(let a, let b, let c): [a, b, c]
                case .close: []
                }
            }
            guard let first = points.first else { return .zero }
            return points.dropFirst().reduce(CGRect(origin: first, size: .zero)) { $0.union(CGRect(origin: $1, size: .zero)) }
        }
    }

    /// The same outline, smaller all round. Paths are scaled about their middle, which is close enough for rims.
    func inset(_ by: Double) -> Form {
        switch self {
        case .rect(let rect): return .rect(rect.insetBy(dx: by, dy: by))
        case .round(let rect, let radius): return .round(rect.insetBy(dx: by, dy: by), max(radius - by, 0))
        case .oval(let rect): return .oval(rect.insetBy(dx: by, dy: by))
        case .path:
            let box = bounds
            guard box.width > by * 2, box.height > by * 2 else { return self }
            return mapped { CGPoint(x: box.midX + ($0.x - box.midX) * (box.width - by * 2) / box.width,
                                    y: box.midY + ($0.y - box.midY) * (box.height - by * 2) / box.height) }
        }
    }

    func moved(_ x: Double, _ y: Double) -> Form {
        switch self {
        case .rect(let rect): .rect(rect.offsetBy(dx: x, dy: y))
        case .round(let rect, let radius): .round(rect.offsetBy(dx: x, dy: y), radius)
        case .oval(let rect): .oval(rect.offsetBy(dx: x, dy: y))
        case .path: mapped { CGPoint(x: $0.x + x, y: $0.y + y) }
        }
    }

    private func mapped(_ change: (CGPoint) -> CGPoint) -> Form {
        guard case .path(let segments) = self else { return self }
        return .path(segments.map {
            switch $0 {
            case .move(let p): .move(change(p))
            case .line(let p): .line(change(p))
            case .curve(let a, let b, let c): .curve(change(a), change(b), change(c))
            case .close: .close
            }
        })
    }
}

/// What an outline is filled with.
enum Ink: Equatable, Sendable {
    struct Stop: Equatable, Sendable {
        var place: Double
        var tint: Tint
    }
    case flat(Tint)
    case linear([Stop], CGPoint, CGPoint)
    case radial([Stop], CGPoint, Double)
    /// Turns round a point, starting at the right.
    case conic([Stop], CGPoint)

    static func even(_ tints: [Tint]) -> [Stop] {
        tints.enumerated().map { Stop(place: Double($0) / Double(max(tints.count - 1, 1)), tint: $1) }
    }
    static func stops(_ stops: [(Double, Tint)]) -> [Stop] { stops.map { Stop(place: $0.0, tint: $0.1) } }
    static func down(_ rect: CGRect, _ tints: Tint...) -> Ink {
        .linear(even(tints), CGPoint(x: rect.midX, y: rect.minY), CGPoint(x: rect.midX, y: rect.maxY))
    }
    static func down(_ rect: CGRect, at list: [(Double, Tint)]) -> Ink {
        .linear(stops(list), CGPoint(x: rect.midX, y: rect.minY), CGPoint(x: rect.midX, y: rect.maxY))
    }
    static func across(_ rect: CGRect, _ tints: Tint...) -> Ink {
        .linear(even(tints), CGPoint(x: rect.minX, y: rect.midY), CGPoint(x: rect.maxX, y: rect.midY))
    }
    static func across(_ rect: CGRect, at list: [(Double, Tint)]) -> Ink {
        .linear(stops(list), CGPoint(x: rect.minX, y: rect.midY), CGPoint(x: rect.maxX, y: rect.midY))
    }
    /// From the top left to the bottom right, the way the lamp shines.
    static func slant(_ rect: CGRect, _ tints: Tint...) -> Ink {
        .linear(even(tints), CGPoint(x: rect.minX, y: rect.minY), CGPoint(x: rect.maxX, y: rect.maxY))
    }
    static func slant(_ rect: CGRect, at list: [(Double, Tint)]) -> Ink {
        .linear(stops(list), CGPoint(x: rect.minX, y: rect.minY), CGPoint(x: rect.maxX, y: rect.maxY))
    }
}

struct Typeface: Equatable, Sendable {
    enum Face: String, CaseIterable, Sendable {
        case helvetica, helveticaBold, neue, neueLight, neueMedium, neueBold
        /// Close to what colour iPods used before 2007.
        case humanist
        /// Close to what the Zune used.
        case round, roundLight, roundBold
    }
    var face: Face
    var size: Double

    init(_ face: Face, _ size: Double) {
        self.face = face
        self.size = size
    }
}

/// A picture as a list of things to draw, so the same player can be drawn on a phone and checked without one.
struct Drawing: Equatable, Sendable {
    enum Side: Sendable { case leading, centre, trailing }
    /// What to do with words that don't fit.
    enum Overflow: Sendable { case cut, slide, wrap }

    indirect enum Step: Equatable, Sendable {
        case fill(Form, Ink)
        case stroke(Form, Ink, Double)
        /// Centred between the top and bottom of the box.
        case text(String, CGRect, Typeface, Tint, Side, Overflow)
        /// The cover of the current song. A lean makes the right edge shorter, as if turned away.
        case cover(CGRect, lean: Double)
        /// Another cover, such as of an album in a list. A lean below zero makes the left edge the shorter one.
        case image(URL?, CGRect, lean: Double = 0, name: String = "")
        case pixels(Pixels, CGRect)
        case group([Step], clip: Form?, alpha: Double, blur: Double)
        /// Turned by degrees about a point, then scaled about it.
        case turned([Step], Double, CGPoint, Double, Double)
    }

    var steps: [Step] = []

    mutating func fill(_ form: Form, _ ink: Ink) { steps.append(.fill(form, ink)) }
    mutating func fill(_ form: Form, _ tint: Tint) { steps.append(.fill(form, .flat(tint))) }
    mutating func fill(_ rect: CGRect, _ tint: Tint) { steps.append(.fill(.rect(rect), .flat(tint))) }
    mutating func fill(_ rect: CGRect, _ ink: Ink) { steps.append(.fill(.rect(rect), ink)) }
    mutating func fill(_ forms: [Form], _ tint: Tint) { forms.forEach { fill($0, tint) } }
    mutating func fill(_ forms: [Form], _ ink: Ink) { forms.forEach { fill($0, ink) } }
    mutating func stroke(_ form: Form, _ ink: Ink, _ width: Double) { steps.append(.stroke(form, ink, width)) }
    mutating func stroke(_ form: Form, _ tint: Tint, _ width: Double) { steps.append(.stroke(form, .flat(tint), width)) }
    mutating func text(_ words: String, _ rect: CGRect, _ type: Typeface, _ tint: Tint, _ side: Side = .leading, _ overflow: Overflow = .cut) {
        if !words.isEmpty { steps.append(.text(words, rect, type, tint, side, overflow)) }
    }
    mutating func group(clip: Form? = nil, alpha: Double = 1, blur: Double = 0, _ draw: (inout Drawing) -> Void) {
        var inner = Drawing()
        draw(&inner)
        steps.append(.group(inner.steps, clip: clip, alpha: alpha, blur: blur))
    }
    mutating func turned(_ degrees: Double, about point: CGPoint, scale: (Double, Double) = (1, 1), _ draw: (inout Drawing) -> Void) {
        var inner = Drawing()
        draw(&inner)
        steps.append(.turned(inner.steps, degrees, point, scale.0, scale.1))
    }
    mutating func add(_ other: Drawing) { steps += other.steps }
}

extension CGRect {
    init(_ x: Double, _ y: Double, _ width: Double, _ height: Double) { self.init(x: x, y: y, width: width, height: height) }
    /// A box around a point.
    init(at x: Double, _ y: Double, _ width: Double, _ height: Double) { self.init(x: x - width / 2, y: y - height / 2, width: width, height: height) }
    var centre: CGPoint { CGPoint(x: midX, y: midY) }
}

/// The little signs on keys and screens, drawn to fit a box.
enum Sign {
    static func play(_ r: CGRect) -> [Form] { [.polygon([(r.minX, r.minY), (r.maxX, r.midY), (r.minX, r.maxY)])] }
    static func back(_ r: CGRect) -> [Form] { [.polygon([(r.maxX, r.minY), (r.minX, r.midY), (r.maxX, r.maxY)])] }
    /// An arrow with a short tail, pointing left.
    static func arrowLeft(_ r: CGRect) -> [Form] {
        let head = r.minX + r.width * 0.55, half = r.height * 0.19
        return [.polygon([(r.minX, r.midY), (head, r.minY), (head, r.midY - half), (r.maxX, r.midY - half), (r.maxX, r.midY + half), (head, r.midY + half), (head, r.maxY)])]
    }
    static func up(_ r: CGRect) -> [Form] { [.polygon([(r.midX, r.minY), (r.maxX, r.maxY), (r.minX, r.maxY)])] }
    static func down(_ r: CGRect) -> [Form] { [.polygon([(r.minX, r.minY), (r.maxX, r.minY), (r.midX, r.maxY)])] }
    static func pause(_ r: CGRect) -> [Form] {
        [.rect(CGRect(r.minX, r.minY, r.width * 0.36, r.height)), .rect(CGRect(r.maxX - r.width * 0.36, r.minY, r.width * 0.36, r.height))]
    }
    static func forward(_ r: CGRect) -> [Form] {
        play(CGRect(r.minX, r.minY, r.width / 2, r.height)) + play(CGRect(r.midX, r.minY, r.width / 2, r.height))
    }
    static func rewind(_ r: CGRect) -> [Form] {
        back(CGRect(r.minX, r.minY, r.width / 2, r.height)) + back(CGRect(r.midX, r.minY, r.width / 2, r.height))
    }
    static func next(_ r: CGRect) -> [Form] {
        let bar = r.width * 0.12
        return forward(CGRect(r.minX, r.minY, r.width - bar, r.height)) + [.rect(CGRect(r.maxX - bar, r.minY, bar, r.height))]
    }
    static func previous(_ r: CGRect) -> [Form] {
        let bar = r.width * 0.12
        return rewind(CGRect(r.minX + bar, r.minY, r.width - bar, r.height)) + [.rect(CGRect(r.minX, r.minY, bar, r.height))]
    }
    static func playPause(_ r: CGRect) -> [Form] {
        play(CGRect(r.minX, r.minY, r.width * 0.46, r.height)) + pause(CGRect(r.minX + r.width * 0.62, r.minY, r.width * 0.38, r.height))
    }
    static func chevron(_ r: CGRect, _ thick: Double) -> [Form] {
        [.polygon([(r.minX, r.minY), (r.minX + thick, r.minY), (r.maxX, r.midY), (r.minX + thick, r.maxY), (r.minX, r.maxY), (r.maxX - thick, r.midY)])]
    }
    static func chevronUp(_ r: CGRect, _ thick: Double) -> [Form] {
        [.polygon([(r.minX, r.maxY), (r.midX, r.minY), (r.maxX, r.maxY), (r.maxX, r.maxY + thick), (r.midX, r.minY + thick), (r.minX, r.maxY + thick)])]
    }
    static func chevronDown(_ r: CGRect, _ thick: Double) -> [Form] {
        [.polygon([(r.minX, r.minY), (r.midX, r.maxY), (r.maxX, r.minY), (r.maxX, r.minY - thick), (r.midX, r.maxY - thick), (r.minX, r.minY - thick)])]
    }
    static func plus(_ r: CGRect, _ thick: Double) -> [Form] {
        [.rect(CGRect(r.minX, r.midY - thick / 2, r.width, thick)), .rect(CGRect(r.midX - thick / 2, r.minY, thick, r.height))]
    }
    static func minus(_ r: CGRect, _ thick: Double) -> [Form] { [.rect(CGRect(r.minX, r.midY - thick / 2, r.width, thick))] }
    static func house(_ r: CGRect) -> [Form] {
        let m = r.minY + r.height * 0.48
        return [.polygon([(r.midX, r.minY), (r.maxX, m), (r.maxX - r.width * 0.15, m), (r.maxX - r.width * 0.15, r.maxY), (r.midX + r.width * 0.1, r.maxY),
                          (r.midX + r.width * 0.1, r.maxY - r.height * 0.3), (r.midX - r.width * 0.1, r.maxY - r.height * 0.3), (r.midX - r.width * 0.1, r.maxY),
                          (r.minX + r.width * 0.15, r.maxY), (r.minX + r.width * 0.15, m), (r.minX, m)])]
    }
    /// An arrow that turns back on itself.
    static func returning(_ r: CGRect) -> [Form] {
        let t = r.height * 0.2, x = r.minX + r.width * 0.42, y = r.minY + r.height * 0.36
        return [.polygon([(r.minX, y), (x, r.minY), (x, y - t / 2), (r.maxX, y - t / 2), (r.maxX, r.maxY), (r.maxX - t, r.maxY), (r.maxX - t, y + t / 2),
                          (x, y + t / 2), (x, r.minY + r.height * 0.72)])]
    }
    /// Lines of a menu.
    static func list(_ r: CGRect) -> [Form] {
        (0..<4).map { .rect(CGRect(r.minX, r.minY + Double($0) * r.height * 0.28, r.width, r.height * 0.14)) }
    }
    /// Two quavers under one beam, as a single outline, so that it stays even when it is see-through.
    static func note(_ r: CGRect) -> [Form] {
        let tilt = -0.384, a = 16.0, b = 11.0, reach = 15.4, start = 0.271, stem = 5.6
        func at(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: r.minX + x / 82 * r.width, y: r.minY + y / 100 * r.height) }
        // Clockwise round a leaning head, from the outside of its stem to the inside.
        func head(_ cx: Double, _ cy: Double) -> [Form.Segment] {
            let end = start + 2 * .pi - acos((reach - stem) / reach), pieces = 5, step = (end - start) / Double(pieces), k = 4 / 3 * tan(step / 4)
            func point(_ t: Double) -> (Double, Double) { (cx + a * cos(t) * cos(tilt) - b * sin(t) * sin(tilt), cy + a * cos(t) * sin(tilt) + b * sin(t) * cos(tilt)) }
            func pull(_ t: Double) -> (Double, Double) { (-a * sin(t) * cos(tilt) - b * cos(t) * sin(tilt), -a * sin(t) * sin(tilt) + b * cos(t) * cos(tilt)) }
            return (0..<pieces).map { i in
                let t = start + Double(i) * step, u = t + step, p = point(t), q = point(u), m = pull(t), n = pull(u)
                return .curve(at(p.0 + m.0 * k, p.1 + m.1 * k), at(q.0 - n.0 * k, q.1 - n.1 * k), at(q.0, q.1))
            }
        }
        let left = 2 * reach, right = 82.0, slope = 14 / (right - left + stem), beam = 17.0
        func top(_ x: Double) -> Double { (right - x) * slope }
        return [.path([.move(at(left - stem, top(left - stem))), .line(at(right, 0)), .line(at(right, 73))] + head(right - reach, 76)
            + [.line(at(right - stem, top(right - stem) + beam)), .line(at(left, top(left) + beam)), .line(at(left, 85))] + head(reach, 88) + [.close])]
    }
    /// A line of even thickness through some points.
    static func band(_ points: [(Double, Double)], _ thick: Double) -> Form {
        func normal(_ i: Int) -> (Double, Double) {
            let (p, q) = (points[i], points[i + 1]), long = max(hypot(q.0 - p.0, q.1 - p.1), 0.0001)
            return (-(q.1 - p.1) / long, (q.0 - p.0) / long)
        }
        let sides = points.indices.map { i -> (Double, Double) in
            let a = normal(max(i - 1, 0)), b = normal(min(i, points.count - 2)), x = a.0 + b.0, y = a.1 + b.1, size = max(x * x + y * y, 0.4)
            return (x / size * thick, y / size * thick)
        }
        return .polygon(zip(points, sides).map { ($0.0 + $1.0, $0.1 + $1.1) } + zip(points, sides).reversed().map { ($0.0 - $1.0, $0.1 - $1.1) })
    }
    /// Two arrows that swap places, one passing under the other.
    static func shuffle(_ r: CGRect) -> [Form] {
        let t = r.height * 0.17, w = r.width, h = r.height, x = r.minX, y = r.minY
        let low = y + h * 0.8, high = y + h * 0.2, from = x + w * 0.24, to = x + w * 0.58, end = x + w * 0.76
        func along(_ share: Double) -> (Double, Double) { (from + (to - from) * share, low + (high - low) * share) }
        return [band([(x, high), (from, high), (to, low), (end, low)], t), band([(x, low), (from, low), along(0.27)], t), band([along(0.73), (to, high), (end, high)], t)]
            + [high, low].flatMap { play(CGRect(x + w * 0.74, $0 - h * 0.2, w * 0.26, h * 0.4)) }
    }
    static func loop(_ r: CGRect) -> [Form] {
        let t = r.height * 0.17, a = r.width * 0.3
        return [.polygon([(r.minX, r.midY), (r.minX, r.minY + r.height * 0.15), (r.maxX - a, r.minY + r.height * 0.15), (r.maxX - a, r.minY - t * 0.6), (r.maxX, r.minY + r.height * 0.15 + t / 2),
                          (r.maxX - a, r.minY + r.height * 0.15 + t * 1.6), (r.maxX - a, r.minY + r.height * 0.15 + t), (r.minX + t, r.minY + r.height * 0.15 + t), (r.minX + t, r.midY)]),
                .polygon([(r.maxX, r.midY), (r.maxX, r.maxY - r.height * 0.15), (r.minX + a, r.maxY - r.height * 0.15), (r.minX + a, r.maxY + t * 0.6), (r.minX, r.maxY - r.height * 0.15 - t / 2),
                          (r.minX + a, r.maxY - r.height * 0.15 - t * 1.6), (r.minX + a, r.maxY - r.height * 0.15 - t), (r.maxX - t, r.maxY - r.height * 0.15 - t), (r.maxX - t, r.midY)])]
    }
    /// The same with a 1, for one song over and over.
    static func loopOnce(_ r: CGRect) -> [Form] {
        let one = CGRect(r.maxX - r.width * 0.2, r.minY, r.width * 0.2, r.height)
        return loop(CGRect(r.minX, r.minY, r.width * 0.74, r.height)) + [.polygon([
            (one.minX, one.minY + r.height * 0.22), (one.midX, one.minY + r.height * 0.06), (one.maxX, one.minY + r.height * 0.06), (one.maxX, one.maxY - r.height * 0.06),
            (one.midX, one.maxY - r.height * 0.06), (one.midX, one.minY + r.height * 0.3), (one.minX, one.minY + r.height * 0.36)])]
    }
    /// A closed padlock.
    static func lock(_ r: CGRect) -> [Form] {
        let body = CGRect(r.minX, r.minY + r.height * 0.45, r.width, r.height * 0.55)
        return [.round(body, r.width * 0.12), .arc(r.midX, body.minY + r.height * 0.02, inner: r.width * 0.21, outer: r.width * 0.36, from: -180, to: 0)]
    }
    /// A loudspeaker, with up to three waves coming out of it.
    static func speaker(_ r: CGRect, waves: Int) -> [Form] {
        let w = r.width * 0.45
        return [.polygon([(r.minX, r.minY + r.height * 0.3), (r.minX + w * 0.45, r.minY + r.height * 0.3), (r.minX + w, r.minY), (r.minX + w, r.maxY),
                          (r.minX + w * 0.45, r.maxY - r.height * 0.3), (r.minX, r.maxY - r.height * 0.3)])]
            + (0..<waves).map { i in
                let radius = r.width * (0.2 + 0.17 * Double(i))
                return .arc(r.minX + w * 0.95, r.midY, inner: radius, outer: radius + r.width * 0.07, from: -42, to: 42)
            }
    }
    static func star(_ r: CGRect) -> [Form] {
        [.polygon((0..<10).map { i in
            let a = Double(i) * .pi / 5 - .pi / 2, d = i.isMultiple(of: 2) ? 0.5 : 0.21
            return (r.midX + cos(a) * r.width * d, r.midY + sin(a) * r.height * d)
        })]
    }
}

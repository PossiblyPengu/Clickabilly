import SwiftUI

/// The table top, seen from straight above.
struct BackdropView: View {
    let backdrop: Skin.Backdrop

    var body: some View {
        LinearGradient(colors: [Color(hex: backdrop.top), Color(hex: backdrop.bottom)],
                       startPoint: .top, endPoint: .bottom)
            .overlay { Canvas { context, size in draw(in: &context, size: size) } }
            .overlay {
                // A lamp up and to the left.
                RadialGradient(colors: [.white.opacity(0.2), .clear, .black.opacity(0.4)],
                               center: UnitPoint(x: 0.25, y: 0.2), startRadius: 20, endRadius: 760)
            }
            .accessibilityHidden(true)
    }

    private func draw(in context: inout GraphicsContext, size: CGSize) {
        let light = GraphicsContext.Shading.color(.white.opacity(0.1))
        let dark = GraphicsContext.Shading.color(.black.opacity(0.13))
        switch backdrop.pattern {
        case .plain:
            // Felt: a scatter of tiny fibres.
            var random = Speckle()
            for fibre in 0..<2500 {
                let spot = CGRect(x: random.next() * size.width, y: random.next() * size.height, width: 2.5, height: 1.2)
                context.fill(Path(ellipseIn: spot), with: fibre.isMultiple(of: 2) ? light : dark)
            }
        case .stripes:
            for x in stride(from: -size.height, to: size.width, by: 44) {
                var stripe = Path()
                stripe.move(to: CGPoint(x: x, y: size.height))
                stripe.addLine(to: CGPoint(x: x + size.height, y: 0))
                context.stroke(stripe, with: light, lineWidth: 15)
            }
        case .dots:
            for (row, y) in stride(from: 12.0, to: size.height, by: 26).enumerated() {
                for x in stride(from: row.isMultiple(of: 2) ? 12.0 : 27, to: size.width, by: 30) {
                    context.fill(Path(ellipseIn: CGRect(x: x - 4, y: y - 4, width: 8, height: 8)),
                                 with: .color(.white.opacity(0.28)))
                }
            }
        case .grid:
            var lines = Path()
            for x in stride(from: 0, to: size.width, by: 32) {
                lines.move(to: CGPoint(x: x, y: 0))
                lines.addLine(to: CGPoint(x: x, y: size.height))
            }
            for y in stride(from: 0, to: size.height, by: 32) {
                lines.move(to: CGPoint(x: 0, y: y))
                lines.addLine(to: CGPoint(x: size.width, y: y))
            }
            context.stroke(lines, with: .color(.gray.opacity(0.28)), lineWidth: 1)
        case .wood:
            let plank = 118.0
            for (index, x) in stride(from: 0, to: size.width, by: plank).enumerated() {
                if index.isMultiple(of: 2) {
                    context.fill(Path(CGRect(x: x, y: 0, width: plank, height: size.height)), with: .color(.black.opacity(0.06)))
                }
                for line in 1..<9 {
                    let start = x + Double(line) * plank / 9
                    let bend = Double((line * 7 + index * 5) % 9) - 4
                    var grain = Path()
                    grain.move(to: CGPoint(x: start, y: 0))
                    grain.addCurve(to: CGPoint(x: start, y: size.height),
                                   control1: CGPoint(x: start + bend, y: size.height * 0.35),
                                   control2: CGPoint(x: start - bend, y: size.height * 0.7))
                    context.stroke(grain, with: .color(.black.opacity(0.07)), lineWidth: line.isMultiple(of: 3) ? 2 : 1)
                }
                context.fill(Path(CGRect(x: x, y: 0, width: 2, height: size.height)), with: dark)
            }
        case .rays:
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            for ray in 0..<14 {
                var path = Path()
                path.move(to: center)
                path.addArc(center: center, radius: hypot(size.width, size.height), startAngle: .degrees(Double(ray) * 360 / 14),
                            endAngle: .degrees((Double(ray) + 0.5) * 360 / 14), clockwise: false)
                path.closeSubpath()
                context.fill(path, with: light)
            }
        case .marble: marble(in: &context, size: size)
        case .concrete:
            blotches(in: &context, size: size, count: 46, widest: 190, opacity: 0.09)
            speckles(in: &context, size: size, count: 1400, sizes: 0.8...2.2, shades: [.black.opacity(0.16), .white.opacity(0.18)])
            speckles(in: &context, size: size, count: 45, sizes: 2.5...5, shades: [.black.opacity(0.22)])
        case .cork:
            speckles(in: &context, size: size, count: 1500, sizes: 4...13, shades: [.white.opacity(0.13), .black.opacity(0.07), .orange.opacity(0.1)])
            speckles(in: &context, size: size, count: 900, sizes: 1.5...5, shades: [Color(hex: 0x4A2B12).opacity(0.5), Color(hex: 0x7A4E25).opacity(0.45)])
        case .leather: leather(in: &context, size: size)
        case .denim: denim(in: &context, size: size)
        case .steel:
            var random = Speckle()
            for y in stride(from: 0, to: size.height, by: 1.5) {
                let shade: Color = random.next() < 0.5 ? .white.opacity(random.next() * 0.16) : .black.opacity(random.next() * 0.1)
                context.fill(Path(CGRect(x: 0, y: y, width: size.width, height: 1)), with: .color(shade))
            }
        case .gingham:
            let check = 34.0, red = GraphicsContext.Shading.color(Color(hex: 0xC4252F).opacity(0.5))
            for x in stride(from: 0, to: size.width, by: check * 2) {
                context.fill(Path(CGRect(x: x, y: 0, width: check, height: size.height)), with: red)
            }
            for y in stride(from: 0, to: size.height, by: check * 2) {
                context.fill(Path(CGRect(x: 0, y: y, width: size.width, height: check)), with: red)
            }
            var threads = Path()
            for y in stride(from: 0, to: size.height, by: 3) { threads.addRect(CGRect(x: 0, y: y, width: size.width, height: 1)) }
            context.fill(threads, with: .color(.white.opacity(0.13)))
        }
    }

    private var isDark: Bool { [16, 8, 0].reduce(0) { $0 + Int(backdrop.top >> UInt32($1) & 0xFF) } < 380 }

    /// Soft clouds of light and dark.
    private func blotches(in context: inout GraphicsContext, size: CGSize, count: Int, widest: Double, opacity: Double) {
        context.drawLayer { layer in
            layer.addFilter(.blur(radius: widest * 0.2))
            var random = Speckle()
            for index in 0..<count {
                let width = widest * (0.4 + 0.6 * random.next())
                let spot = CGRect(x: random.next() * size.width - width / 2, y: random.next() * size.height - width / 2,
                                  width: width, height: width * (0.4 + 0.5 * random.next()))
                layer.fill(Path(ellipseIn: spot), with: .color((index.isMultiple(of: 2) ? Color.white : .black).opacity(opacity)))
            }
        }
    }

    private func speckles(in context: inout GraphicsContext, size: CGSize, count: Int, sizes: ClosedRange<Double>, shades: [Color]) {
        var random = Speckle()
        var paths = shades.map { _ in Path() }
        for index in 0..<count {
            let width = sizes.lowerBound + (sizes.upperBound - sizes.lowerBound) * random.next()
            paths[index % shades.count].addEllipse(in: CGRect(x: random.next() * size.width, y: random.next() * size.height,
                                                              width: width, height: width * (0.45 + 0.5 * random.next())))
        }
        for (path, shade) in zip(paths, shades) { context.fill(path, with: .color(shade)) }
    }

    private func marble(in context: inout GraphicsContext, size: CGSize) {
        blotches(in: &context, size: size, count: 26, widest: 260, opacity: isDark ? 0.05 : 0.045)
        let ink: Color = isDark ? .white : Color(hex: 0x5B6068)
        var random = Speckle()
        for vein in 0..<13 {
            // Each vein wanders diagonally across.
            let along = (Double(vein) + random.next()) / 13 * (size.width + size.height)
            var point = along < size.height ? CGPoint(x: -10, y: size.height - along) : CGPoint(x: along - size.height, y: -10)
            var path = Path()
            path.move(to: point)
            while point.y < size.height, point.x < size.width {
                let next = CGPoint(x: point.x + 26 + (random.next() - 0.3) * 44, y: point.y + 22 + random.next() * 46)
                path.addQuadCurve(to: next, control: CGPoint(x: point.x + (random.next() - 0.3) * 40, y: (point.y + next.y) / 2))
                point = next
            }
            let isMain = vein.isMultiple(of: 4)
            context.drawLayer { layer in
                layer.addFilter(.blur(radius: isMain ? 5 : 3))
                layer.stroke(path, with: .color(ink.opacity(isMain ? 0.24 : 0.12)), lineWidth: isMain ? 9 : 4)
            }
            context.stroke(path, with: .color(ink.opacity((isMain ? 0.3 : 0.16) * (isDark ? 0.7 : 1))), lineWidth: isMain ? 1.4 : 0.7)
        }
    }

    /// Rows of small, uneven pebbles.
    private func leather(in context: inout GraphicsContext, size: CGSize) {
        var random = Speckle()
        var creases = Path(), shine = Path()
        for (row, y) in stride(from: -4.0, to: size.height, by: 6.5).enumerated() {
            for x in stride(from: row.isMultiple(of: 2) ? -4.0 : 0, to: size.width, by: 8) {
                let pebble = CGRect(x: x + random.next() * 2.5, y: y + random.next() * 2, width: 6 + random.next() * 2.5, height: 4.5 + random.next() * 2)
                creases.addEllipse(in: pebble)
                shine.addEllipse(in: CGRect(x: pebble.minX + 1.5, y: pebble.minY + 1, width: 2.4, height: 1.4))
            }
        }
        context.stroke(creases, with: .color(.black.opacity(0.2)), lineWidth: 1)
        context.fill(shine, with: .color(.white.opacity(0.13)))
        blotches(in: &context, size: size, count: 18, widest: 240, opacity: 0.05)
    }

    /// Fine diagonal threads, with the odd thicker one.
    private func denim(in context: inout GraphicsContext, size: CGSize) {
        var twill = Path()
        for x in stride(from: -size.height, to: size.width, by: 4.5) {
            twill.move(to: CGPoint(x: x, y: size.height))
            twill.addLine(to: CGPoint(x: x + size.height, y: 0))
        }
        context.stroke(twill, with: .color(.white.opacity(0.17)), style: StrokeStyle(lineWidth: 1.5, dash: [5, 1.5]))
        var random = Speckle()
        for thread in 0..<240 {
            let streak = CGRect(x: random.next() * size.width, y: random.next() * size.height, width: 1.2, height: 20 + random.next() * 90)
            context.fill(Path(streak), with: .color(thread.isMultiple(of: 3) ? .black.opacity(0.1) : .white.opacity(0.08)))
        }
    }
}

/// Repeatable random numbers from 0 to 1, so a surface looks the same every time it is drawn.
private struct Speckle {
    private var seed: UInt64 = 7

    mutating func next() -> Double {
        seed = seed &* 6364136223846793005 &+ 1442695040888963407
        return Double(seed >> 40) / Double(1 << 24)
    }
}

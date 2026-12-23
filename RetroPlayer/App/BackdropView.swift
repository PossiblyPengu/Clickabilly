import SwiftUI

/// The table top, seen square on. TableTilt puts it in perspective.
struct BackdropView: View {
    let backdrop: Skin.Backdrop

    var body: some View {
        LinearGradient(colors: [Color(hex: backdrop.top), Color(hex: backdrop.bottom)],
                       startPoint: .top, endPoint: .bottom)
            .overlay { Canvas { context, size in draw(in: &context, size: size) } }
            .overlay {
                // A lamp up and to the left.
                RadialGradient(colors: [.white.opacity(0.2), .clear, .black.opacity(0.4)],
                               center: UnitPoint(x: 0.42, y: 0.4), startRadius: 40, endRadius: 820)
            }
            .accessibilityHidden(true)
    }

    private func draw(in context: inout GraphicsContext, size: CGSize) {
        let light = GraphicsContext.Shading.color(.white.opacity(0.1))
        let dark = GraphicsContext.Shading.color(.black.opacity(0.13))
        switch backdrop.pattern {
        case .plain:
            // Felt: a scatter of tiny fibres.
            var seed: UInt64 = 7
            func random() -> Double {
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                return Double(seed >> 40) / Double(1 << 24)
            }
            for fibre in 0..<5000 {
                let spot = CGRect(x: random() * size.width, y: random() * size.height, width: 2.5, height: 1.2)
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
        }
    }
}

import SwiftUI

/// The edge of a player's case.
struct CaseOutline: InsettableShape {
    let kind: Skin.Outline
    /// Fraction of the width.
    let corner: CGFloat
    var inset: CGFloat = 0

    func inset(by amount: CGFloat) -> CaseOutline {
        var copy = self
        copy.inset += amount
        return copy
    }

    func path(in rect: CGRect) -> Path {
        let radius = max(rect.width * corner - inset, 0)
        let box = rect.insetBy(dx: inset, dy: inset)
        let point = { (x: CGFloat, y: CGFloat) in CGPoint(x: box.minX + box.width * x, y: box.minY + box.height * y) }
        switch kind {
        case .rounded:
            return Path(roundedRect: box, cornerRadius: radius, style: corner >= 0.5 ? .circular : .continuous)
        case .ellipse:
            return Path(ellipseIn: box)
        case .egg:
            var path = Path()
            path.move(to: point(0.5, 0))
            path.addCurve(to: point(1, 0.6), control1: point(0.77, 0), control2: point(1, 0.34))
            path.addCurve(to: point(0.5, 1), control1: point(1, 0.84), control2: point(0.78, 1))
            path.addCurve(to: point(0, 0.6), control1: point(0.22, 1), control2: point(0, 0.84))
            path.addCurve(to: point(0.5, 0), control1: point(0, 0.34), control2: point(0.23, 0))
            path.closeSubpath()
            return path
        case .hexagon:
            var path = Path()
            path.addLines([point(0.1, 0), point(0.9, 0), point(1, 0.5), point(0.9, 1), point(0.1, 1), point(0, 0.5)])
            path.closeSubpath()
            return path
        }
    }
}

/// Parts that stick out from behind the case.
struct ExtraView: View {
    let extra: Skin.Extra
    let skin: Skin
    let size: CGSize

    private var dark: Color { Color(hex: skin.bodyShade) }
    private var light: Color { Color(hex: skin.body) }

    var body: some View {
        switch extra {
        case .disc, .caps:
            EmptyView() // Drawn on the case itself.
        case .plug:
            RoundedRectangle(cornerRadius: 3)
                .fill(LinearGradient(colors: [Color(white: 0.92), Color(white: 0.6)], startPoint: .top, endPoint: .bottom))
                .overlay(alignment: .trailing) {
                    VStack(spacing: size.height * 0.1) {
                        ForEach(0..<2) { _ in
                            Rectangle().fill(Color(white: 0.2)).frame(width: size.width * 0.02, height: size.height * 0.08)
                        }
                    }
                    .padding(.trailing, size.width * 0.02)
                }
                .frame(width: size.width * 0.1, height: size.height * 0.42)
                .position(x: size.width * 1.035, y: size.height / 2)
        case .antenna:
            Capsule()
                .fill(LinearGradient(colors: [light, dark], startPoint: .leading, endPoint: .trailing))
                .overlay { Capsule().strokeBorder(.white.opacity(0.25), lineWidth: 1) }
                .frame(width: size.width * 0.15, height: size.width * 0.36)
                .position(x: size.width * 0.8, y: size.width * 0.06)
        case .cube:
            let depth = size.width * 0.09
            ZStack {
                Path { path in
                    path.addLines([CGPoint(x: size.width * 0.05, y: size.width * 0.06), CGPoint(x: size.width * 0.05 + depth, y: -depth),
                                   CGPoint(x: size.width + depth, y: -depth), CGPoint(x: size.width * 0.94, y: size.width * 0.06)])
                    path.closeSubpath()
                }
                .fill(light).overlay {
                    Path { path in
                        path.addLines([CGPoint(x: size.width * 0.05, y: size.width * 0.06), CGPoint(x: size.width * 0.05 + depth, y: -depth),
                                       CGPoint(x: size.width + depth, y: -depth), CGPoint(x: size.width * 0.94, y: size.width * 0.06)])
                        path.closeSubpath()
                    }
                    .fill(.white.opacity(0.25))
                }
                Path { path in
                    path.addLines([CGPoint(x: size.width * 0.94, y: size.width * 0.06), CGPoint(x: size.width + depth, y: -depth),
                                   CGPoint(x: size.width + depth, y: size.height * 0.95 - depth),
                                   CGPoint(x: size.width * 0.94, y: size.height * 0.98)])
                    path.closeSubpath()
                }
                .fill(dark).overlay {
                    Path { path in
                        path.addLines([CGPoint(x: size.width * 0.94, y: size.width * 0.06), CGPoint(x: size.width + depth, y: -depth),
                                       CGPoint(x: size.width + depth, y: size.height * 0.95 - depth),
                                       CGPoint(x: size.width * 0.94, y: size.height * 0.98)])
                        path.closeSubpath()
                    }
                    .fill(.black.opacity(0.25))
                }
            }
        case .strap:
            // Long enough to run off both ends of the phone.
            Rectangle()
                .fill(LinearGradient(colors: [Color(white: 0.1), Color(white: 0.24), Color(white: 0.1)],
                                     startPoint: .leading, endPoint: .trailing))
                .overlay {
                    VStack(spacing: 26) {
                        ForEach(0..<30) { _ in
                            Capsule().fill(.black.opacity(0.55)).frame(width: size.width * 0.12, height: 9)
                        }
                    }
                }
                .frame(width: size.width * 0.66, height: 1100)
                .position(x: size.width / 2, y: size.height / 2)
        case .ears:
            ForEach([false, true], id: \.self) { isRight in
                ZStack {
                    ear(scale: 1).fill(light)
                    ear(scale: 1).stroke(light, style: StrokeStyle(lineWidth: 16, lineJoin: .round))
                    ear(scale: 0.5).fill(Color(hex: 0xF7C3B0))
                }
                .scaleEffect(x: isRight ? -1 : 1)
            }
        }
    }

    /// The left ear; the right one is its mirror image.
    private func ear(scale: CGFloat) -> Path {
        let middle = CGPoint(x: 0.21, y: 0.06)
        let corners = [CGPoint(x: 0.07, y: 0.3), CGPoint(x: 0.1, y: -0.08), CGPoint(x: 0.42, y: 0.05)]
        var path = Path()
        path.addLines(corners.map {
            CGPoint(x: size.width * (middle.x + ($0.x - middle.x) * scale), y: size.width * (middle.y + ($0.y - middle.y) * scale))
        })
        path.closeSubpath()
        return path
    }
}

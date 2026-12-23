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
        case .egg:
            var path = Path()
            path.move(to: point(0.5, 0))
            path.addCurve(to: point(1, 0.6), control1: point(0.77, 0), control2: point(1, 0.34))
            path.addCurve(to: point(0.5, 1), control1: point(1, 0.84), control2: point(0.78, 1))
            path.addCurve(to: point(0, 0.6), control1: point(0.22, 1), control2: point(0, 0.84))
            path.addCurve(to: point(0.5, 0), control1: point(0, 0.34), control2: point(0.23, 0))
            path.closeSubpath()
            return path
        case .bean:
            var path = Path()
            path.move(to: point(0.5, 0.08))
            path.addCurve(to: point(0.79, 0), control1: point(0.6, 0.08), control2: point(0.68, 0))
            path.addCurve(to: point(1, 0.5), control1: point(0.92, 0), control2: point(1, 0.2))
            path.addCurve(to: point(0.5, 1), control1: point(1, 0.85), control2: point(0.78, 1))
            path.addCurve(to: point(0, 0.5), control1: point(0.22, 1), control2: point(0, 0.85))
            path.addCurve(to: point(0.21, 0), control1: point(0, 0.2), control2: point(0.08, 0))
            path.addCurve(to: point(0.5, 0.08), control1: point(0.32, 0), control2: point(0.4, 0.08))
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
        case .disc, .caps, .ridge:
            EmptyView() // Part of the case itself.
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
        case .stylus:
            Capsule()
                .fill(LinearGradient(colors: [Color(white: 0.55), Color(white: 0.92), Color(white: 0.5)], startPoint: .leading, endPoint: .trailing))
                .overlay(alignment: .top) { Capsule().fill(Color(white: 0.15)).frame(height: size.width * 0.05) }
                .frame(width: size.width * 0.045, height: size.width * 0.34)
                .position(x: size.width * 0.88, y: size.width * 0.04)
        case .strap:
            // Long enough to run off both ends of the phone.
            Rectangle()
                .fill(LinearGradient(colors: [Color(white: 0.1), Color(white: 0.24), Color(white: 0.1)],
                                     startPoint: .leading, endPoint: .trailing))
                .overlay {
                    VStack(spacing: 26) {
                        ForEach(0..<70) { _ in
                            Capsule().fill(.black.opacity(0.55)).frame(width: size.width * 0.12, height: 9)
                        }
                    }
                }
                .frame(width: size.width * 0.66, height: 2440)
                .position(x: size.width / 2, y: size.height / 2)
        case .bumpers:
            // Rubber corners, wrapped round the case.
            ForEach(0..<4) { corner in
                RoundedRectangle(cornerRadius: size.width * 0.09)
                    .fill(LinearGradient(colors: [Color(hex: skin.control), Color(hex: skin.control).shaded(0.6)],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: size.width * 0.26, height: size.width * 0.3)
                    .position(x: corner.isMultiple(of: 2) ? size.width * 0.105 : size.width * 0.895,
                              y: corner < 2 ? size.width * 0.125 : size.height - size.width * 0.125)
            }
        }
    }
}

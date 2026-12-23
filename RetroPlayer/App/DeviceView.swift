import SwiftUI

/// The player lying on a table, seen by someone leaning over it.
struct DeviceView: View {
    let model: PlayerModel

    var body: some View {
        let skin = model.skin
        let fills = model.fillsScreen
        GeometryReader { space in
            let fitted = skin.shape.size(width: space.size.width, height: space.size.height)
            let size = fills ? space.size : CGSize(width: fitted.width, height: fitted.height)
            let table = max(space.size.width, space.size.height) * 2.4
            // The table and player tilt as one, so they share a vanishing point.
            ZStack {
                if !fills {
                    BackdropView(backdrop: skin.backdrop)
                        .frame(width: table, height: table)
                        .allowsHitTesting(false)
                }
                player(skin, size: size)
                    .frame(width: size.width, height: size.height)
                    .background { if !fills { CaseView(skin: skin, size: size) } }
                    .offset(y: fills ? 0 : -size.width * skin.shape.depth / 2)
                    .id("\(skin.id) \(fills)")
                    .transition(.scale(scale: 0.92).combined(with: .opacity))
            }
            .frame(width: space.size.width, height: space.size.height)
            .modifier(TableTilt(isOn: !fills))
        }
        .background {
            Group {
                if fills { CaseView(skin: skin, size: .zero, fills: true) } else { Color(hex: skin.backdrop.bottom) }
            }
            .ignoresSafeArea()
        }
        .animation(.easeInOut(duration: 0.25), value: skin.id)
        .animation(.easeInOut(duration: 0.25), value: fills)
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
        .defersSystemGestures(on: .bottom)
    }

    /// A touchscreen stretched over the phone doesn't need its deep top edge.
    private var fillsWithTouch: Bool { model.fillsScreen && model.skin.shape.controls == .touch }

    @ViewBuilder private func player(_ skin: Skin, size: CGSize) -> some View {
        if skin.shape.sideways {
            HStack(spacing: 0) {
                display(skin, size: size)
                    .padding(.leading, size.width * skin.shape.sideInset)
                Spacer(minLength: 0)
                JoystickControl(model: model, width: size.width * (1 - skin.shape.screenWidth - 2 * skin.shape.sideInset) * 0.9,
                                keysBeside: skin.shape.keysBeside, isSquare: skin.shape.controls == .keypad)
                Spacer(minLength: 0)
            }
            .padding(.trailing, size.width * (skin.shape.sideInset - 0.05))
        } else {
            VStack(spacing: 0) {
                display(skin, size: size)
                    .padding(.top, size.width * (fillsWithTouch ? 0.03 : skin.shape.topInset))
                Spacer(minLength: 0)
                controls(skin, size: size)
                Spacer(minLength: 0)
            }
        }
    }

    private func display(_ skin: Skin, size: CGSize) -> some View {
        let screen = CGSize(width: size.width * skin.shape.screenWidth, height: size.height * (fillsWithTouch ? 0.83 : skin.shape.screenHeight))
        let corner: CGFloat = skin.shape.controls == .touch ? 3 : 8
        return ScreenView(model: model, size: screen)
            .frame(width: screen.width, height: screen.height)
            .clipShape(RoundedRectangle(cornerRadius: corner))
            .overlay {
                // Glass, set slightly below the case.
                RoundedRectangle(cornerRadius: corner)
                    .fill(LinearGradient(stops: [.init(color: .white.opacity(0.13), location: 0), .init(color: .white.opacity(0.03), location: 0.38),
                                                 .init(color: .clear, location: 0.381)], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .allowsHitTesting(false)
            }
            .overlay {
                RoundedRectangle(cornerRadius: corner).strokeBorder(Color.black.opacity(0.75), lineWidth: 2)
                    .shadow(color: .black.opacity(0.6), radius: 3, y: 2)
                    .clipShape(RoundedRectangle(cornerRadius: corner))
                    .allowsHitTesting(false)
            }
            .overlay {
                RoundedRectangle(cornerRadius: corner + 1.5).strokeBorder(
                    LinearGradient(colors: [.black.opacity(0.35), .white.opacity(0.4)], startPoint: .top, endPoint: .bottom), lineWidth: 1.5)
                    .padding(-1.5)
                    .allowsHitTesting(false)
            }
    }

    @ViewBuilder private func controls(_ skin: Skin, size: CGSize) -> some View {
        switch skin.shape.controls {
        case .wheel:
            // Leave room above and below, whatever the proportions.
            let free = size.height * (1 - skin.shape.screenHeight) - size.width * skin.shape.topInset
            WheelControl(model: model, size: min(size.width * 0.78, free * 0.88))
        case .keysAndWheel:
            KeysAndWheelControl(model: model, width: size.width)
        case .pad:
            PadControl(model: model, width: size.width)
        case .strip:
            StripControl(model: model, width: size.width * 0.8, height: size.height * 0.36)
        case .brick:
            BrickControl(model: model, height: size.height * 0.47)
                .padding(.horizontal, size.width * 0.09)
        case .joystick, .keypad:
            JoystickControl(model: model, width: size.width * (skin.shape.keysBeside ? 0.74 : 0.66), keysBeside: skin.shape.keysBeside,
                            isSquare: skin.shape.controls == .keypad)
                .padding(.bottom, skin.shape.isRound ? size.height * 0.04 : 0)
        case .touch:
            HomeButton(model: model, size: size.width * 0.17)
        }
    }
}

/// The player's body: its shape, material and shadow.
private struct CaseView: View {
    let skin: Skin
    let size: CGSize
    /// Covers the whole phone, so it has no visible edge.
    var fills = false

    var body: some View {
        let outline = CaseOutline(kind: skin.shape.outline, corner: fills ? 0 : skin.shape.corner)
        outline
            .fill(LinearGradient(colors: [Color(hex: skin.body), Color(hex: skin.bodyShade)],
                                 startPoint: .topLeading, endPoint: .bottomTrailing))
            .overlay { if skin.shape.extra == .disc { disc } else if skin.shape.extra == .caps, !fills { caps.clipShape(outline) } }
            .overlay { sheen.clipShape(outline) }
            .overlay {
                outline.strokeBorder(LinearGradient(colors: [.white.opacity(0.65), .black.opacity(0.35)],
                                                    startPoint: .top, endPoint: .bottom), lineWidth: fills ? 0 : 1.5)
            }
            .background {
                if !fills {
                    if let extra = skin.shape.extra {
                        ExtraView(extra: extra, skin: skin, size: size)
                            .brightness(-0.25)
                            .offset(y: size.width * min(skin.shape.depth, 0.08) * 0.6)
                        ExtraView(extra: extra, skin: skin, size: size)
                    }
                }
            }
            .background { if !fills { sides(outline) } }
            .background { if !fills { shadows(outline) } }
            .accessibilityHidden(true)
    }

    /// The near side of the case, built from slices of its outline.
    private func sides(_ outline: CaseOutline) -> some View {
        let depth = size.width * skin.shape.depth
        let color = Color(hex: skin.edge ?? skin.bodyShade)
        return Canvas { context, _ in
            let front = outline.path(in: CGRect(origin: .zero, size: size))
            let slices = Int(depth.rounded(.up))
            for slice in stride(from: slices, through: 1, by: -1) {
                // The case narrows a little towards the table.
                let down = Double(slice) / Double(slices)
                let taper = 1 - 0.012 * down * down
                let path = front.applying(CGAffineTransform(translationX: size.width * (1 - taper) / 2, y: Double(slice))
                    .scaledBy(x: taper, y: 1))
                context.fill(path, with: .linearGradient(
                    Gradient(stops: [.init(color: color.shaded(0.45), location: 0), .init(color: color.shaded(0.95), location: 0.18),
                                     .init(color: color.shaded(0.7), location: 0.5), .init(color: color.shaded(0.9), location: 0.8),
                                     .init(color: color.shaded(0.4), location: 1)]),
                    startPoint: .zero, endPoint: CGPoint(x: size.width, y: 0)))
                context.fill(path, with: .color(.black.opacity(0.5 * down * down)))
            }
            // Where the front meets the back.
            context.stroke(front.applying(CGAffineTransform(translationX: 0, y: min(depth * 0.3, 6))),
                           with: .color(.black.opacity(0.35)), lineWidth: 1)
        }
        .frame(width: size.width, height: size.height + depth + 2)
        .offset(y: depth / 2 + 1)
    }

    /// A dark line where it touches the table, and a long soft shadow away from the light.
    private func shadows(_ outline: CaseOutline) -> some View {
        let depth = size.width * skin.shape.depth
        return ZStack {
            outline.fill(.black.opacity(0.45)).blur(radius: 26).offset(x: 16 + depth * 0.4, y: depth + 24)
            outline.fill(.black.opacity(0.5)).blur(radius: 9).offset(x: 5, y: depth + 7)
            outline.fill(.black.opacity(0.6)).blur(radius: 2.5).offset(y: depth + 1)
        }
    }

    @ViewBuilder private var sheen: some View {
        switch skin.finish {
        case .matte:
            Color.clear
        case .gloss:
            LinearGradient(stops: [.init(color: .white.opacity(0.28), location: 0),
                                   .init(color: .white.opacity(0.06), location: 0.42),
                                   .init(color: .clear, location: 0.421)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        case .metal:
            LinearGradient(stops: [.init(color: .black.opacity(0.16), location: 0),
                                   .init(color: .white.opacity(0.22), location: 0.12),
                                   .init(color: .clear, location: 0.4),
                                   .init(color: .white.opacity(0.12), location: 0.85),
                                   .init(color: .black.opacity(0.18), location: 1)],
                           startPoint: .leading, endPoint: .trailing)
        }
    }

    /// Coloured ends of a shaker.
    private var caps: some View {
        VStack(spacing: 0) {
            Color(hex: skin.control).frame(height: size.width * 0.2)
            Color.black.opacity(0.25).frame(height: 2)
            Spacer(minLength: 0)
            Color.black.opacity(0.25).frame(height: 2)
            Color(hex: skin.control).frame(height: size.width * 0.08)
        }
    }

    /// The disc showing through the lid.
    private var disc: some View {
        ZStack {
            Circle().fill(AngularGradient(colors: [.pink, .yellow, .mint, .cyan, .purple, .pink, .yellow, .mint, .cyan, .purple, .pink],
                                          center: .center)).opacity(0.3)
            ForEach(1..<6) { ring in
                Circle().strokeBorder(.white.opacity(0.35), lineWidth: 1).padding(Double(ring) * size.width * 0.03)
            }
            Circle().strokeBorder(.black.opacity(0.25), lineWidth: 2)
        }
        .padding(size.width * 0.035)
    }
}

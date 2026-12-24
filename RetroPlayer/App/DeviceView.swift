import SwiftUI

/// The player lying on a table, seen from straight above.
struct DeviceView: View {
    @Bindable var model: PlayerModel
    /// Set once the drawer has been found.
    @AppStorage("knowsDrawer") private var knowsDrawer = false

    var body: some View {
        let skin = model.skin
        let fills = model.fillsScreen
        GeometryReader { space in
            ZStack {
                if skin.blueprint != nil {
                    PlayerView(model: model, space: space.size, fills: fills)
                        .transition(.scale(scale: 0.92).combined(with: .opacity))
                } else {
                    let fitted = skin.shape.size(width: space.size.width, height: space.size.height)
                    let size = fills ? space.size : CGSize(width: fitted.width, height: fitted.height)
                    player(skin, size: size)
                        .frame(width: size.width, height: size.height)
                        .background { if !fills { CaseView(skin: skin, size: size) } }
                        .id("\(skin.id) \(fills)")
                        .transition(.scale(scale: 0.92).combined(with: .opacity))
                }
            }
            .frame(width: space.size.width, height: space.size.height)
        }
        .ignoresSafeArea(edges: fills && skin.blueprint != nil ? .all : [])
        .overlay(alignment: .bottom) { words }
        .background {
            Group {
                if fills, skin.blueprint == nil { CaseView(skin: skin, size: .zero, fills: true) } else {
                    BackdropView(backdrop: model.backdrop)
                        .onTapGesture { model.showsDrawer = true }
                        .accessibilityHidden(false)
                        .accessibilityElement()
                        .accessibilityLabel("Players and settings")
                        .accessibilityAddTraits(.isButton)
                }
            }
            .ignoresSafeArea()
        }
        .background { if model.screen.kind == .nowPlaying || skin.firmware.showsVolume { HiddenVolumeSlider().frame(width: 1, height: 1) } }
        .animation(.easeInOut(duration: 0.25), value: skin.key)
        .animation(.easeInOut(duration: 0.25), value: fills)
        .animation(.easeInOut(duration: 0.25), value: model.size)
        .sheet(isPresented: $model.showsDrawer) { Drawer(model: model) }
        .onChange(of: model.showsDrawer) { knowsDrawer = true }
        .onReceive(NotificationCenter.default.publisher(for: UIDevice.shaken)) { _ in model.shake() }
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
        .defersSystemGestures(on: .bottom)
    }

    /// What the player itself has no way to show.
    @ViewBuilder private var words: some View {
        let hasMenus = model.skin.blueprint?.hasMenus != false
        let text: String? = if !hasMenus, let notice = model.notice { notice }
            else if !hasMenus, !model.isSignedIn { "Tap the table to sign in" }
            else if !hasMenus, model.playback?.track == nil { "Tap the table to put music on it" }
            else if !knowsDrawer, !model.fillsScreen, !RetroPlayerApp.isScreenshot { "Tap the table for players and settings" }
            else { nil }
        if let text {
            Text(text)
                .font(.footnote.weight(.semibold))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 14).padding(.vertical, 8)
                .background(.thinMaterial, in: Capsule())
                .padding(.horizontal, 20).padding(.bottom, 6)
                .allowsHitTesting(false)
        }
    }

    /// A touchscreen stretched over the phone doesn't need its deep top edge.
    private var fillsWithTouch: Bool { model.fillsScreen && model.skin.shape.controls == .touch }

    @ViewBuilder private func player(_ skin: Skin, size: CGSize) -> some View {
        if skin.shape.sideways {
            HStack(spacing: 0) {
                display(skin, size: size)
                    .padding(.leading, size.width * skin.shape.sideInset)
                Spacer(minLength: 0)
                if skin.shape.controls == .touch {
                    TouchKeysView(model: model, unit: size.height * 0.2, isVertical: true)
                } else {
                    JoystickControl(model: model, width: size.width * (1 - skin.shape.screenWidth - 2 * skin.shape.sideInset) * 0.9,
                                    keysBeside: skin.shape.keysBeside, isSquare: skin.shape.controls == .keypad)
                }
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
            TouchKeysView(model: model, unit: size.width * 0.17)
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
            .overlay { if skin.shape.extra == .disc { disc } else if skin.shape.extra == .caps, !fills { caps.clipShape(outline) } else if skin.shape.extra == .ridge { ridge.clipShape(outline) } }
            .overlay { sheen.clipShape(outline) }
            .overlay { if !fills { bevel(outline) } }
            .background { if !fills { shadows(outline) } }
            .background {
                if !fills, let extra = skin.shape.extra {
                    ExtraView(extra: extra, skin: skin, size: size)
                        .compositingGroup()
                        .shadow(color: .black.opacity(0.5), radius: 7, x: 4, y: 6)
                }
            }
            .accessibilityHidden(true)
    }

    /// Edges that curve away from the eye: lit towards the lamp at the top left, dark on the other side.
    private func bevel(_ outline: CaseOutline) -> some View {
        // A back in another colour shows as a wider rim.
        // Wider where the rim is what tells the colours apart.
        let rim: CGFloat = skin.edge == nil ? 1.5 : skin.colour != nil && skin.swatch == skin.edge ? 6 : 3.5
        let roll = size.width * min(0.02 + skin.shape.depth * 0.45, 0.1)
        return ZStack {
            outline.strokeBorder(.black.opacity(0.22), lineWidth: roll * 0.6).blur(radius: roll * 0.4)
            outline.strokeBorder(LinearGradient(stops: [.init(color: .white.opacity(0.75), location: 0),
                                                        .init(color: .white.opacity(0.15), location: 0.35),
                                                        .init(color: .black.opacity(0.15), location: 0.6),
                                                        .init(color: .black.opacity(0.6), location: 1)],
                                                startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: roll)
                .blur(radius: roll * 0.45)
            // The rim, then a glint where the front starts to curve.
            outline.strokeBorder(Color(hex: skin.edge ?? skin.bodyShade).shaded(0.9), lineWidth: rim)
            outline.inset(by: rim)
                .strokeBorder(LinearGradient(colors: [.white.opacity(0.8), .white.opacity(0.05), .white.opacity(0.2)],
                                             startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1)
        }
        .clipShape(outline)
    }

    /// Thicker players stand further off the table, so their shadows fall further and softer.
    private func shadows(_ outline: CaseOutline) -> some View {
        let height = size.width * skin.shape.depth
        return ZStack {
            outline.fill(.black.opacity(0.38)).blur(radius: 14 + height * 0.7).offset(x: 6 + height * 0.55, y: 9 + height * 0.8)
            outline.fill(.black.opacity(0.45)).blur(radius: 4 + height * 0.25).offset(x: 2 + height * 0.25, y: 3 + height * 0.35)
            outline.fill(.black.opacity(0.65)).blur(radius: 2).offset(x: 1, y: 1.5)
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

    /// Two sloping faces that meet along the middle.
    private var ridge: some View {
        LinearGradient(stops: [.init(color: .white.opacity(0.35), location: 0), .init(color: .white.opacity(0.12), location: 0.495),
                               .init(color: .white.opacity(0.7), location: 0.5), .init(color: .black.opacity(0.1), location: 0.505),
                               .init(color: .black.opacity(0.32), location: 1)], startPoint: .top, endPoint: .bottom)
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

extension UIDevice {
    static let shaken = Notification.Name("shaken")
}

extension UIWindow {
    open override func motionEnded(_ motion: UIEvent.EventSubtype, with event: UIEvent?) {
        if motion == .motionShake { NotificationCenter.default.post(name: UIDevice.shaken, object: nil) }
        super.motionEnded(motion, with: event)
    }
}

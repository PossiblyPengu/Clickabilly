import SwiftUI

/// The soft edge of something that stands up from the case, lit from the top left.
struct RaisedEdge<Outline: InsettableShape>: View {
    let shape: Outline
    let width: CGFloat

    var body: some View {
        ZStack {
            shape.strokeBorder(LinearGradient(colors: [.white.opacity(0.6), .clear, .black.opacity(0.45)],
                                              startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: width)
                .blur(radius: width * 0.45)
            shape.strokeBorder(.black.opacity(0.3), lineWidth: 0.75)
        }
        .clipShape(shape)
        .allowsHitTesting(false)
    }
}

/// Moves and clicks like a physical button: once going down and again coming up.
struct HardwareButtonStyle: ButtonStyle {
    var onPress: ((Bool) -> Void)?

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .brightness(configuration.isPressed ? -0.08 : 0)
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.easeOut(duration: 0.06), value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { _, isPressed in
                isPressed ? Haptics.shared.press() : Haptics.shared.release()
                onPress?(isPressed)
            }
    }
}

/// Tells a hold from a tap.
@MainActor
final class HoldTimer {
    private var task: Task<Void, Never>?
    private(set) var didFire = false

    /// Starts counting, unless it already is.
    func begin(_ action: @escaping () -> Void) {
        guard task == nil else { return }
        didFire = false
        task = Task {
            try? await Task.sleep(for: .milliseconds(550))
            guard !Task.isCancelled else { return }
            didFire = true
            Haptics.shared.click()
            action()
        }
    }

    /// Returns whether it was a hold, once, so a later press isn't mistaken for one.
    func takeHold() -> Bool {
        defer { didFire = false }
        return didFire
    }

    /// The finger moved, so this isn't a hold.
    func cancel() { task?.cancel() }

    /// The finger lifted. Returns whether it was a hold.
    @discardableResult func end() -> Bool {
        task?.cancel()
        task = nil
        return didFire
    }
}

/// A button that does something else when held down.
struct HoldButton<Label: View>: View {
    let action: () -> Void
    var hold: (() -> Void)?
    var holdLabel = ""
    @ViewBuilder let label: Label
    @State private var timer = HoldTimer()

    var body: some View {
        let button = Button { if !timer.takeHold() { action() } } label: { label }
            .buttonStyle(HardwareButtonStyle { isPressed in
                guard let hold else { return }
                if isPressed { timer.begin(hold) } else { timer.end() }
            })
        if let hold { button.accessibilityAction(named: holdLabel, hold) } else { button }
    }
}

/// Which set of labels and presses a ring has.
enum WheelLayout {
    /// Menu at the top, Play at the bottom (iPod).
    case classic
    /// Play at the top, Options at the bottom, and Back / Select at the sides (Sansa Fuze).
    case fuze
}

/// A touch ring: circle it to scroll, tap its edges for the four buttons, tap the middle to select.
struct WheelControl: View {
    let model: PlayerModel
    let size: CGFloat
    var showsLabels = true
    var layout = WheelLayout.classic
    @State private var tracker = WheelTracker()
    @State private var didScroll = false
    @State private var holdTimer = HoldTimer()

    var body: some View {
        let skin = model.skin
        ZStack {
            Circle()
                .fill(Color(hex: skin.control).shadow(.inner(color: .black.opacity(0.4), radius: 3, y: 2)))
                .overlay { Circle().strokeBorder(LinearGradient(colors: [.black.opacity(0.35), .white.opacity(0.35)], startPoint: .top, endPoint: .bottom), lineWidth: 1.5) }
                .overlay { GlowRing(color: skin.glow) }
                .overlay { if showsLabels { labels } }
                .contentShape(Circle())
                .gesture(ring)
                .accessibilityElement()
                .accessibilityLabel("Scroll wheel")
                .accessibilityAdjustableAction { direction in
                    model.scroll(direction == .increment ? 1 : -1)
                }
                .accessibilityAction(named: "Menu") { model.back() }
                .accessibilityAction(named: "Home") { model.goHome() }
                .accessibilityAction(named: "Now Playing") { model.showNowPlaying() }
                .accessibilityAction(named: "Play or pause") { model.playPause() }
                .accessibilityAction(named: "Next track") { model.next() }
                .accessibilityAction(named: "Previous track") { model.previous() }
            HoldButton(action: { model.select() }, hold: { model.hold() }, holdLabel: "Add to queue") {
                Circle()
                    .fill(LinearGradient(colors: [Color(hex: skin.bodyShade), Color(hex: skin.body)],
                                         startPoint: .top, endPoint: .bottom))
                    .overlay { Circle().strokeBorder(LinearGradient(colors: [.white.opacity(0.5), .black.opacity(0.35)], startPoint: .top, endPoint: .bottom), lineWidth: 1) }
                    .shadow(color: .black.opacity(0.35), radius: 1.5, y: 1.5)
                    .frame(width: size * 0.36, height: size * 0.36)
            }
            .accessibilityLabel("Select")
        }
        .frame(width: size, height: size)
    }

    @ViewBuilder private var labels: some View {
        let offset = size * 0.4
        Group {
            switch layout {
            case .classic:
                ZStack {
                    Text("MENU").offset(y: -offset)
                    Image(systemName: "playpause.fill").offset(y: offset)
                    Image(systemName: "backward.end.fill").offset(x: -offset)
                    Image(systemName: "forward.end.fill").offset(x: offset)
                }
            case .fuze:
                ZStack {
                    Image(systemName: "playpause.fill").offset(y: -offset)
                    Image(systemName: "line.3.horizontal").offset(y: offset)
                    Image(systemName: "backward.end.fill").offset(x: -offset)
                    Image(systemName: "forward.end.fill").offset(x: offset)
                }
            }
        }
        .font(.system(size: max(size * 0.055, 11), weight: .bold))
        .foregroundStyle(Color(hex: model.skin.controlText))
    }

    private var ring: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { touch in
                let steps = tracker.move(x: Double(touch.location.x - size / 2),
                                         y: Double(touch.location.y - size / 2))
                if steps != 0 {
                    didScroll = true
                    model.scroll(steps)
                }
                if didScroll || hypot(touch.translation.width, touch.translation.height) >= 12 { return holdTimer.cancel() }
                let x = touch.startLocation.x - size / 2, y = touch.startLocation.y - size / 2
                if showsLabels, abs(y) > abs(x) {
                    switch layout {
                    case .classic:
                        holdTimer.begin { y < 0 ? model.goHome() : model.showNowPlaying() }
                    case .fuze:
                        if y < 0 { holdTimer.begin { model.showNowPlaying() } }
                    }
                }
            }
            .onEnded { touch in
                let moved = hypot(touch.translation.width, touch.translation.height)
                let wasHeld = holdTimer.end()
                if !didScroll, !wasHeld, moved < 12 {
                    press(x: touch.location.x - size / 2, y: touch.location.y - size / 2)
                }
                didScroll = false
                tracker.end()
            }
    }

    private func press(x: CGFloat, y: CGFloat) {
        Haptics.shared.click()
        switch layout {
        case .classic:
            if abs(y) > abs(x) {
                y < 0 ? model.back() : model.playPause()
            } else {
                x < 0 ? model.previous() : model.next()
            }
        case .fuze:
            let onPlayScreen = model.screen.kind == .nowPlaying
            if abs(y) > abs(x) {
                if y < 0 { model.playPause() } else { model.hold() }
            } else if x < 0 {
                onPlayScreen ? model.previous() : model.back()
            } else {
                onPlayScreen ? model.next() : model.select()
            }
        }
    }
}

/// A backlit edge, on players that have one.
private struct GlowRing: View {
    let color: UInt32?

    var body: some View {
        if let color {
            Circle()
                .strokeBorder(Color(hex: color), lineWidth: 3)
                .shadow(color: Color(hex: color), radius: 7)
        }
    }
}

/// What holding a key does, going by its label.
@MainActor
private func holdAction(_ label: String, _ model: PlayerModel) -> (label: String, action: () -> Void)? {
    switch label {
    case "Back", "Menu": ("Home", { model.goHome() })
    case "Play or pause": ("Now Playing", { model.showNowPlaying() })
    case "Select": ("Add to queue", { model.hold() })
    default: nil
    }
}

/// One physical button.
private struct Key<Outline: InsettableShape>: View {
    let model: PlayerModel
    let symbol: String
    let label: String
    let shape: Outline
    var width: CGFloat?
    var height: CGFloat
    var repeats = false
    let action: () -> Void

    var body: some View {
        let skin = model.skin
        let hold = holdAction(label, model)
        HoldButton(action: action, hold: hold?.action, holdLabel: hold?.label ?? "") {
            Group { if symbol.isEmpty { Color.clear } else { Image(systemName: symbol) } }
                .font(.system(size: min(height * 0.36, 20), weight: .bold))
                .foregroundStyle(Color(hex: skin.controlText))
                .frame(maxWidth: width == nil ? .infinity : nil)
                .frame(width: width, height: height)
                .background {
                    shape.fill(.black.opacity(0.5)).blur(radius: 2).offset(x: 1.5, y: 2)
                    shape.fill(Color(hex: skin.control))
                }
                .overlay { RaisedEdge(shape: shape, width: height * 0.12) }
                .contentShape(shape)
        }
        .buttonRepeatBehavior(repeats ? .enabled : .disabled)
        .accessibilityLabel(label)
    }
}

/// Four backlit keys in a row, above a plain touch wheel (iPod 3G).
struct KeysAndWheelControl: View {
    let model: PlayerModel
    let width: CGFloat

    var body: some View {
        VStack(spacing: width * 0.05) {
            HStack(spacing: width * 0.04) {
                key("backward.end.fill", "Previous track") { model.previous() }
                key("list.bullet", "Menu") { model.back() }
                key("playpause.fill", "Play or pause") { model.playPause() }
                key("forward.end.fill", "Next track") { model.next() }
            }
            WheelControl(model: model, size: width * 0.62, showsLabels: false)
        }
    }

    private func key(_ symbol: String, _ label: String, action: @escaping () -> Void) -> some View {
        Key(model: model, symbol: symbol, label: label, shape: RoundedRectangle(cornerRadius: width * 0.03),
            width: width * 0.18, height: width * 0.105, action: action)
    }
}

/// The Fuze's front: a wheel with Play above and Options below, and a Home key at its upper right.
struct HomeWheelControl: View {
    let model: PlayerModel
    let width: CGFloat
    let height: CGFloat

    var body: some View {
        let wheel = min(width * 0.64, height * 0.76)
        let home = width * 0.15
        ZStack {
            WheelControl(model: model, size: wheel, layout: .fuze)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                .padding(.bottom, height * 0.08)
            Key(model: model, symbol: "house.fill", label: "Home", shape: Circle(), width: home, height: home) {
                model.goHome()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
            .padding(.trailing, width * 0.1)
            .padding(.top, height * 0.01)
        }
        .frame(width: width, height: height)
    }
}

/// A square touch pad: slide to scroll, tap the middle to select, tap the sides to skip.
struct PadControl: View {
    let model: PlayerModel
    let width: CGFloat
    @State private var tracker = SlideTracker()
    @State private var didScroll = false
    @State private var holdTimer = HoldTimer()

    var body: some View {
        HStack(spacing: width * 0.07) {
            key("arrow.uturn.backward", "Back") { model.back() }
            pad
            key("playpause.fill", "Play or pause") { model.playPause() }
        }
    }

    private func key(_ symbol: String, _ label: String, action: @escaping () -> Void) -> some View {
        Key(model: model, symbol: symbol, label: label, shape: Circle(),
            width: width * 0.15, height: width * 0.15, action: action)
    }

    private var pad: some View {
        let size = width * 0.44
        let text = Color(hex: model.skin.controlText)
        return RoundedRectangle(cornerRadius: size * (model.skin.shape.roundPad ? 0.5 : 0.3), style: model.skin.shape.roundPad ? .circular : .continuous)
            .fill(Color(hex: model.skin.control))
            .overlay {
                RoundedRectangle(cornerRadius: size * (model.skin.shape.roundPad ? 0.5 : 0.3), style: model.skin.shape.roundPad ? .circular : .continuous)
                    .strokeBorder(text.opacity(0.35), lineWidth: 1.5)
            }
            .overlay {
                ZStack {
                    Circle().fill(text.opacity(0.75)).frame(width: 7, height: 7)
                    Image(systemName: "chevron.up").offset(y: -size * 0.36)
                    Image(systemName: "chevron.down").offset(y: size * 0.36)
                    Image(systemName: "backward.end.fill").offset(x: -size * 0.36)
                    Image(systemName: "forward.end.fill").offset(x: size * 0.36)
                }
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(text)
            }
            .frame(width: size, height: size)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { touch in
                        let steps = tracker.move(distance: Double(touch.translation.height))
                        if steps != 0 {
                            didScroll = true
                            model.scroll(steps)
                        }
                        if didScroll || hypot(touch.translation.width, touch.translation.height) >= 12 { return holdTimer.cancel() }
                        if max(abs(touch.startLocation.x / size - 0.5), abs(touch.startLocation.y / size - 0.5)) < 0.22 {
                            holdTimer.begin { model.hold() }
                        }
                    }
                    .onEnded { touch in
                        let moved = hypot(touch.translation.width, touch.translation.height)
                        let wasHeld = holdTimer.end()
                        if !didScroll, !wasHeld, moved < 12 {
                            press(x: touch.location.x / size - 0.5, y: touch.location.y / size - 0.5)
                        }
                        didScroll = false
                        tracker.end()
                    }
            )
            .accessibilityElement()
            .accessibilityLabel("Touch pad")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { model.select() }
            .accessibilityAction(named: "Add to queue") { model.hold() }
            .accessibilityAdjustableAction { model.adjust(more: $0 == .increment) }
            .accessibilityAction(named: "Next track") { model.next() }
            .accessibilityAction(named: "Previous track") { model.previous() }
    }

    private func press(x: CGFloat, y: CGFloat) {
        Haptics.shared.click()
        if max(abs(x), abs(y)) < 0.22 {
            model.select()
        } else if abs(y) > abs(x) {
            model.scroll(y < 0 ? -1 : 1)
        } else {
            x < 0 ? model.previous() : model.next()
        }
    }
}

/// iRiver H10: back and O keys above a vertical touch strip with chevrons and dots.
struct StripControl: View {
    let model: PlayerModel
    let width: CGFloat
    let height: CGFloat
    @State private var tracker = SlideTracker()
    @State private var didScroll = false
    @State private var holdTimer = HoldTimer()

    var body: some View {
        VStack(spacing: height * 0.05) {
            HStack(spacing: width * 0.34) {
                Key(model: model, symbol: "arrow.uturn.backward", label: "Back",
                    shape: RoundedRectangle(cornerRadius: height * 0.04),
                    width: width * 0.26, height: height * 0.16) { model.back() }
                Key(model: model, symbol: "circle", label: "Select",
                    shape: RoundedRectangle(cornerRadius: height * 0.04),
                    width: width * 0.26, height: height * 0.16) {
                    model.screen.kind == .nowPlaying ? model.playPause() : model.select()
                }
            }
            strip
        }
        .frame(width: width, height: height)
    }

    private var strip: some View {
        let text = Color(hex: model.skin.controlText)
        return Capsule()
            .fill(Color(hex: model.skin.control))
            .overlay { Capsule().strokeBorder(text.opacity(0.45), lineWidth: 1.5) }
            .overlay {
                VStack {
                    Image(systemName: "chevron.up")
                    Spacer()
                    VStack(spacing: 5) {
                        ForEach(0..<5, id: \.self) { _ in Circle().frame(width: 4, height: 4) }
                    }
                    Spacer()
                    Image(systemName: "chevron.down")
                }
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(text)
                .padding(.vertical, 10)
            }
            .frame(width: width * 0.28)
            .contentShape(Capsule())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { touch in
                        let steps = tracker.move(distance: Double(touch.translation.height))
                        if steps != 0 {
                            didScroll = true
                            model.scroll(steps)
                        }
                        if didScroll || hypot(touch.translation.width, touch.translation.height) >= 12 { return holdTimer.cancel() }
                        holdTimer.begin { model.hold() }
                    }
                    .onEnded { _ in
                        let wasHeld = holdTimer.end()
                        if !didScroll, !wasHeld {
                            Haptics.shared.click()
                            model.select()
                        }
                        didScroll = false
                        tracker.end()
                    }
            )
            .accessibilityElement()
            .accessibilityLabel("Touch strip")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { model.select() }
            .accessibilityAction(named: "Add to queue") { model.hold() }
            .accessibilityAdjustableAction { model.adjust(more: $0 == .increment) }
    }
}

/// Rows of chunky keys.
struct BrickControl: View {
    let model: PlayerModel
    let height: CGFloat

    var body: some View {
        let gap = height * 0.05
        VStack(spacing: gap) {
            HStack(spacing: gap) {
                key("arrow.uturn.backward", "Back") { model.back() }
                key("house.fill", "Home") { model.goHome() }
                key("playpause.fill", "Play or pause") { model.playPause() }
            }
            .padding(.bottom, gap)
            HStack(spacing: gap) {
                blank
                key("chevron.up", "Up", repeats: true) { model.scroll(-1) }
                blank
            }
            HStack(spacing: gap) {
                key("backward.end.fill", "Previous track") { model.previous() }
                key("circle.fill", "Select") { model.select() }
                key("forward.end.fill", "Next track") { model.next() }
            }
            HStack(spacing: gap) {
                blank
                key("chevron.down", "Down", repeats: true) { model.scroll(1) }
                blank
            }
        }
    }

    private var blank: some View { Color.clear.frame(maxWidth: .infinity).frame(height: 1) }

    private func key(_ symbol: String, _ label: String, repeats: Bool = false,
                     action: @escaping () -> Void) -> some View {
        Key(model: model, symbol: symbol, label: label, shape: RoundedRectangle(cornerRadius: 12),
            height: height * 0.19, repeats: repeats, action: action)
    }
}

/// A round direction pad, with Back and Play beside it or beneath it.
struct JoystickControl: View {
    let model: PlayerModel
    let width: CGFloat
    var keysBeside = false
    var isSquare = false

    var body: some View {
        if keysBeside {
            HStack(spacing: width * 0.06) {
                back(width * 0.18)
                pad(width * 0.5)
                play(width * 0.18)
            }
        } else {
            VStack(spacing: width * 0.04) {
                pad(width * 0.88)
                HStack(spacing: width * 0.1) {
                    back(width * 0.27)
                    play(width * 0.27)
                }
            }
        }
    }

    private func back(_ size: CGFloat) -> some View {
        Key(model: model, symbol: "arrow.uturn.backward", label: "Back", shape: Circle(),
            width: size, height: size) { model.back() }
    }

    private func play(_ size: CGFloat) -> some View {
        Key(model: model, symbol: "playpause.fill", label: "Play or pause", shape: Circle(),
            width: size, height: size) { model.playPause() }
    }

    private func pad(_ size: CGFloat) -> some View {
        ZStack {
            let base = RoundedRectangle(cornerRadius: isSquare ? size * 0.16 : size / 2, style: .circular)
            base.fill(Color(hex: model.skin.control))
                .overlay { RaisedEdge(shape: base, width: size * 0.06) }
                .overlay { if !isSquare { GlowRing(color: model.skin.glow) } }
                .background {
                    base.fill(.black.opacity(0.5)).blur(radius: 3).offset(x: 2, y: 3)
                }
            VStack(spacing: 0) {
                arrow("chevron.up", "Up", size, repeats: true) { model.scroll(-1) }
                HStack(spacing: 0) {
                    arrow("backward.end.fill", "Previous track", size) { model.previous() }
                    HoldButton(action: { model.select() }, hold: { model.hold() }, holdLabel: "Add to queue") {
                        Circle()
                            .fill(LinearGradient(colors: [Color(hex: model.skin.bodyShade), Color(hex: model.skin.body)],
                                                 startPoint: .top, endPoint: .bottom))
                            .padding(size * 0.02)
                            .frame(width: size * 0.34, height: size * 0.34)
                    }
                    .accessibilityLabel("Select")
                    arrow("forward.end.fill", "Next track", size) { model.next() }
                }
                arrow("chevron.down", "Down", size, repeats: true) { model.scroll(1) }
            }
        }
        .frame(width: size, height: size)
    }

    private func arrow(_ symbol: String, _ label: String, _ size: CGFloat, repeats: Bool = false,
                       action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: size * 0.11, weight: .bold))
                .foregroundStyle(Color(hex: model.skin.controlText))
                .frame(width: size * 0.33, height: size * 0.33)
                .contentShape(Rectangle())
        }
        .buttonStyle(HardwareButtonStyle())
        .buttonRepeatBehavior(repeats ? .enabled : .disabled)
        .accessibilityLabel(label)
    }
}

/// The Sansa m250's front: a cross of four keys around Select, with Menu and volume on the side.
struct CrossPadControl: View {
    let model: PlayerModel
    let width: CGFloat
    let height: CGFloat

    private var pad: CGFloat { min(width * 0.72, height * 0.68) }
    private var sideWidth: CGFloat { width * 0.08 }
    private var onPlayScreen: Bool { model.screen.kind == .nowPlaying }

    var body: some View {
        let skin = model.skin
        ZStack {
            ZStack {
                let shape = PlusShape(arm: 0.17)
                shape
                    .fill(Color(hex: skin.control))
                    .overlay { RaisedEdge(shape: shape, width: pad * 0.05) }
                    .background {
                        shape.fill(.black.opacity(0.5)).blur(radius: 3).offset(x: 2, y: 3)
                    }
                VStack(spacing: 0) {
                    arm("playpause.fill", onPlayScreen ? "Play or pause" : "Up", repeats: !onPlayScreen, action: up)
                    HStack(spacing: 0) {
                        arm("backward.end.fill", onPlayScreen ? "Previous track" : "Back", action: left)
                        HoldButton(action: { model.select() }, hold: { model.hold() }, holdLabel: "Add to queue") {
                            Circle()
                                .fill(LinearGradient(colors: [Color(hex: skin.bodyShade), Color(hex: skin.body)],
                                                     startPoint: .top, endPoint: .bottom))
                                .overlay {
                                    Circle().strokeBorder(LinearGradient(colors: [.white.opacity(0.5), .black.opacity(0.35)],
                                                                         startPoint: .top, endPoint: .bottom), lineWidth: 1)
                                }
                                .shadow(color: .black.opacity(0.35), radius: 1.5, y: 1.5)
                                .padding(pad * 0.02)
                                .frame(width: pad * 0.34, height: pad * 0.34)
                        }
                        .accessibilityLabel("Select")
                        arm("forward.end.fill", onPlayScreen ? "Next track" : "Select", action: right)
                    }
                    arm("repeat", onPlayScreen ? "Repeat mode" : "Down", repeats: !onPlayScreen, action: down)
                }
            }
            .frame(width: pad, height: pad)

            VStack(spacing: height * 0.045) {
                Key(model: model, symbol: "line.3.horizontal", label: "Menu", shape: Capsule(),
                    width: sideWidth, height: width * 0.14) { model.back() }
                rocker
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
            .padding(.trailing, width * 0.04)
            .padding(.top, height * 0.06)
        }
        .frame(width: width, height: height)
    }

    private func up() { onPlayScreen ? model.playPause() : model.scroll(-1) }
    private func down() { onPlayScreen ? model.cycleRepeat() : model.scroll(1) }
    private func left() { onPlayScreen ? model.previous() : model.back() }
    private func right() { onPlayScreen ? model.next() : model.select() }

    private func arm(_ symbol: String, _ label: String, repeats: Bool = false,
                     action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: pad * 0.11, weight: .bold))
                .foregroundStyle(Color(hex: model.skin.controlText))
                .frame(width: pad * 0.33, height: pad * 0.33)
                .contentShape(Rectangle())
        }
        .buttonStyle(HardwareButtonStyle())
        .buttonRepeatBehavior(repeats ? .enabled : .disabled)
        .accessibilityLabel(label)
    }

    private var rocker: some View {
        let w = sideWidth
        let h = width * 0.24
        let shape = RoundedRectangle(cornerRadius: w * 0.46, style: .continuous)
        return ZStack {
            shape.fill(Color(hex: model.skin.control))
                .overlay { RaisedEdge(shape: shape, width: w * 0.16) }
                .background { shape.fill(.black.opacity(0.5)).blur(radius: 2).offset(x: 1.5, y: 2) }
            Rectangle()
                .fill(Color(hex: model.skin.controlText).opacity(0.28))
                .frame(width: w * 0.55, height: 1)
            VStack(spacing: 0) {
                rockerKey("plus", "Volume up", step: 1, height: h / 2)
                rockerKey("minus", "Volume down", step: -1, height: h / 2)
            }
        }
        .frame(width: w, height: h)
    }

    private func rockerKey(_ symbol: String, _ label: String, step: Int, height: CGFloat) -> some View {
        Button { model.adjustVolume(step) } label: {
            Image(systemName: symbol)
                .font(.system(size: sideWidth * 0.42, weight: .heavy))
                .foregroundStyle(Color(hex: model.skin.controlText))
                .frame(width: sideWidth, height: height)
                .contentShape(Rectangle())
        }
        .buttonStyle(HardwareButtonStyle())
        .accessibilityLabel(label)
    }
}

/// The plus-shaped base of a cross pad.
private struct PlusShape: InsettableShape {
    /// Half the width of each arm, as a share of the shorter side.
    var arm: CGFloat
    var insetAmount: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        let box = rect.insetBy(dx: insetAmount, dy: insetAmount)
        guard box.width > 0, box.height > 0 else { return Path() }
        let half = min(box.width, box.height) * arm
        let cx = box.midX, cy = box.midY
        var path = Path()
        path.move(to: CGPoint(x: cx - half, y: box.minY))
        path.addLine(to: CGPoint(x: cx + half, y: box.minY))
        path.addLine(to: CGPoint(x: cx + half, y: cy - half))
        path.addLine(to: CGPoint(x: box.maxX, y: cy - half))
        path.addLine(to: CGPoint(x: box.maxX, y: cy + half))
        path.addLine(to: CGPoint(x: cx + half, y: cy + half))
        path.addLine(to: CGPoint(x: cx + half, y: box.maxY))
        path.addLine(to: CGPoint(x: cx - half, y: box.maxY))
        path.addLine(to: CGPoint(x: cx - half, y: cy + half))
        path.addLine(to: CGPoint(x: box.minX, y: cy + half))
        path.addLine(to: CGPoint(x: box.minX, y: cy - half))
        path.addLine(to: CGPoint(x: cx - half, y: cy - half))
        path.closeSubpath()
        return path
    }

    func inset(by amount: CGFloat) -> some InsettableShape {
        var shape = self
        shape.insetAmount += amount
        return shape
    }
}

/// The physical buttons of a touchscreen player.
struct TouchKeysView: View {
    let model: PlayerModel
    /// Size of a round button.
    let unit: CGFloat
    var isVertical = false

    var body: some View {
        switch model.skin.shape.touchKeys {
        case .dot:
            HomeButton(model: model, size: unit)
        case .square:
            HomeButton(model: model, size: unit, squareGlyph: true)
        case .ring:
            HomeButton(model: model, size: unit * 1.05)
                .overlay { GlowRing(color: model.skin.glow).padding(-7).allowsHitTesting(false) }
        case .bar:
            key("", "Home", width: unit * 1.7, height: unit * 0.4) { model.goHome() }
                .padding(.vertical, 10)
        case .trio:
            let layout = isVertical ? AnyLayout(VStackLayout(spacing: unit * 0.35)) : AnyLayout(HStackLayout(spacing: unit * 0.35))
            let width = unit * (isVertical ? 1 : 1.3), height = unit * (isVertical ? 1 : 0.7)
            layout {
                key("arrow.uturn.backward", "Back", width: width, height: height) { model.back() }
                key("house.fill", "Home", width: width, height: height) { model.goHome() }
                key("playpause.fill", "Play or pause", width: width, height: height) { model.playPause() }
            }
        case .palm:
            let layout = isVertical ? AnyLayout(VStackLayout(spacing: unit * 0.25)) : AnyLayout(HStackLayout(spacing: unit * 0.25))
            layout {
                key("house.fill", "Home", width: unit, height: unit * 0.55) { model.goHome() }
                key("line.3.horizontal", "Menu", width: unit, height: unit * 0.55) { model.back() }
                key("arrow.up.and.down.and.arrow.left.and.right", "Select", width: unit * 1.5, height: unit * 0.55) { model.select() }
                key("playpause.fill", "Play or pause", width: unit, height: unit * 0.55) { model.playPause() }
            }
        case .none:
            EmptyView()
        }
    }

    private func key(_ symbol: String, _ label: String, width: CGFloat, height: CGFloat, action: @escaping () -> Void) -> some View {
        Key(model: model, symbol: symbol, label: label, shape: RoundedRectangle(cornerRadius: height * 0.35),
            width: width, height: height, action: action)
    }
}

/// The single button under a touchscreen.
struct HomeButton: View {
    let model: PlayerModel
    let size: CGFloat
    var squareGlyph = false

    var body: some View {
        Button { model.goHome() } label: {
            Circle()
                .fill(Color(hex: model.skin.control))
                .overlay { Circle().strokeBorder(Color(hex: model.skin.controlText).opacity(0.5), lineWidth: 1.5) }
                .overlay {
                    if squareGlyph {
                        RoundedRectangle(cornerRadius: size * 0.055, style: .continuous)
                            .strokeBorder(Color(hex: model.skin.controlText), lineWidth: 1.6)
                            .frame(width: size * 0.3, height: size * 0.3)
                    } else {
                        Circle().fill(Color(hex: model.skin.controlText)).frame(width: size * 0.16, height: size * 0.16)
                    }
                }
                .frame(width: size, height: size)
        }
        .buttonStyle(HardwareButtonStyle())
        .accessibilityLabel("Home")
    }
}

/// Hardware keys along the side of a screen or pad.
struct SideKeysView: View {
    let model: PlayerModel
    let kind: Skin.SideKeys
    let width: CGFloat

    var body: some View {
        switch kind {
        case .none:
            EmptyView()
        case .volume:
            VStack(spacing: width * 0.28) {
                side("plus", "Volume up") { model.adjustVolume(1) }
                side("minus", "Volume down") { model.adjustVolume(-1) }
            }
        case .cowon:
            VStack(spacing: width * 0.3) {
                side("minus", "Volume down") { model.adjustVolume(-1) }
                side("m.circle", "Menu") { model.back() }
                side("plus", "Volume up") { model.adjustVolume(1) }
            }
        case .archos:
            VStack(spacing: width * 0.22) {
                side("chevron.up", "Up") { model.scroll(-1) }
                side("chevron.down", "Down") { model.scroll(1) }
                side("checkmark", "Select") { model.select() }
                side("line.3.horizontal", "Menu") { model.back() }
                side("plus", "Volume up") { model.adjustVolume(1) }
                side("minus", "Volume down") { model.adjustVolume(-1) }
            }
        }
    }

    private func side(_ symbol: String, _ label: String, action: @escaping () -> Void) -> some View {
        let height = width * 1.35
        return Key(model: model, symbol: symbol, label: label, shape: Capsule(),
                   width: width, height: height, action: action)
    }
}



// MARK: - Hardware-specific controls

/// Sansa e200 / Connect: a glowing scroll ring with a separate Menu/Power key at the upper left.
struct MenuWheelControl: View {
    let model: PlayerModel
    let width: CGFloat
    let height: CGFloat

    var body: some View {
        let wheel = min(width * 0.58, height * 0.72)
        let menu = width * 0.135
        ZStack {
            WheelControl(model: model, size: wheel, layout: .fuze)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                .padding(.bottom, height * 0.09)
            Key(model: model, symbol: "power", label: "Menu", shape: Circle(),
                width: menu, height: menu) { model.back() }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .padding(.leading, width * 0.07)
                .padding(.top, height * 0.02)
        }
        .frame(width: width, height: height)
    }
}

/// Sansa Fuze+ touchpad: no physical front keys, swipe to scroll and tap the zones.
struct TouchPadOnlyControl: View {
    let model: PlayerModel
    let width: CGFloat
    let height: CGFloat
    @State private var tracker = SlideTracker()
    @State private var didScroll = false
    @State private var holdTimer = HoldTimer()

    var body: some View {
        let w = width * 0.86
        let h = min(height * 0.78, width * 0.62)
        let shape = RoundedRectangle(cornerRadius: min(w, h) * 0.18, style: .continuous)
        shape.fill(Color(hex: model.skin.control))
            .overlay { shape.strokeBorder(Color(hex: model.skin.controlText).opacity(0.3), lineWidth: 1.5) }
            .overlay { RaisedEdge(shape: shape, width: min(w, h) * 0.05) }
            .frame(width: w, height: h)
            .contentShape(shape)
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { touch in
                        let steps = tracker.move(distance: Double(touch.translation.height))
                        if steps != 0 {
                            didScroll = true
                            model.scroll(steps)
                        }
                        if didScroll || hypot(touch.translation.width, touch.translation.height) >= 12 { return holdTimer.cancel() }
                        if abs(touch.startLocation.x / w - 0.5) < 0.2, abs(touch.startLocation.y / h - 0.5) < 0.2 {
                            holdTimer.begin { model.hold() }
                        }
                    }
                    .onEnded { touch in
                        let moved = hypot(touch.translation.width, touch.translation.height)
                        let held = holdTimer.end()
                        if !didScroll, !held, moved < 12 {
                            let x = touch.location.x / w - 0.5
                            let y = touch.location.y / h - 0.5
                            Haptics.shared.click()
                            if abs(x) < 0.2, abs(y) < 0.2 { model.select() }
                            else if x < -0.26 { model.back() }
                            else if x > 0.26 { model.playPause() }
                            else { model.scroll(y < 0 ? -1 : 1) }
                        }
                        didScroll = false
                        tracker.end()
                    }
            )
            .accessibilityElement()
            .accessibilityLabel("Touch pad")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { model.select() }
            .accessibilityAction(named: "Add to queue") { model.hold() }
            .accessibilityAction(named: "Back") { model.back() }
            .accessibilityAction(named: "Play or pause") { model.playPause() }
            .accessibilityAdjustableAction { model.adjust(more: $0 == .increment) }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// Sansa Clip (round ring + Home) and Clip Zip (square D-pad + raised Back).
struct SansaPadControl: View {
    let model: PlayerModel
    let width: CGFloat
    let height: CGFloat
    /// Clip Zip: square five-way pad with a raised Back key above-left.
    var square = false
    var raisedBack = false

    private var onPlay: Bool { model.screen.kind == .nowPlaying }
    private var topSymbol: String { raisedBack ? "arrow.uturn.backward" : "house.fill" }
    private var topLabel: String { raisedBack ? "Back" : "Home" }

    var body: some View {
        let pad = min(width * 0.68, height * 0.66)
        let top = width * 0.14
        VStack(spacing: height * 0.025) {
            HStack {
                if !raisedBack { Spacer(minLength: 0) }
                Key(model: model, symbol: topSymbol, label: topLabel, shape: Circle(),
                    width: top, height: top) { raisedBack ? model.back() : model.goHome() }
                if raisedBack { Spacer(minLength: 0) }
            }
            .padding(.horizontal, width * 0.11)
            padView(pad)
        }
        .frame(width: width, height: height, alignment: .top)
    }

    private func padView(_ size: CGFloat) -> some View {
        let shape = RoundedRectangle(cornerRadius: square ? size * 0.16 : size * 0.5, style: square ? .continuous : .circular)
        return ZStack {
            shape.fill(Color(hex: model.skin.control))
                .overlay { RaisedEdge(shape: shape, width: size * 0.05) }
                .overlay { if !square { GlowRing(color: model.skin.glow) } }
                .background { shape.fill(.black.opacity(0.5)).blur(radius: 3).offset(x: 2, y: 3) }
            VStack(spacing: 0) {
                surround("playpause.fill", onPlay ? "Play or pause" : "Up", size, repeats: !onPlay, action: up)
                HStack(spacing: 0) {
                    surround("backward.end.fill", onPlay ? "Previous track" : "Back", size, action: left)
                    HoldButton(action: { model.select() }, hold: { model.hold() }, holdLabel: "Add to queue") {
                        Circle()
                            .fill(LinearGradient(colors: [Color(hex: model.skin.bodyShade), Color(hex: model.skin.body)],
                                                 startPoint: .top, endPoint: .bottom))
                            .overlay { Circle().strokeBorder(LinearGradient(colors: [.white.opacity(0.5), .black.opacity(0.35)],
                                                                           startPoint: .top, endPoint: .bottom), lineWidth: 1) }
                            .shadow(color: .black.opacity(0.35), radius: 1.5, y: 1.5)
                            .padding(size * 0.02)
                            .frame(width: size * 0.34, height: size * 0.34)
                    }
                    .accessibilityLabel("Select")
                    surround("forward.end.fill", onPlay ? "Next track" : "Select", size, action: right)
                }
                surround("chevron.down", "Down", size, repeats: true, action: down)
            }
        }
        .frame(width: size, height: size)
    }

    private func up() { onPlay ? model.playPause() : model.scroll(-1) }
    private func down() { onPlay ? model.cycleRepeat() : model.scroll(1) }
    private func left() { onPlay ? model.previous() : model.back() }
    private func right() { onPlay ? model.next() : model.select() }

    private func surround(_ symbol: String, _ label: String, _ size: CGFloat, repeats: Bool = false,
                          action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: size * 0.11, weight: .bold))
                .foregroundStyle(Color(hex: model.skin.controlText))
                .frame(width: size * 0.33, height: size * 0.33)
                .contentShape(Rectangle())
        }
        .buttonStyle(HardwareButtonStyle())
        .buttonRepeatBehavior(repeats ? .enabled : .disabled)
        .accessibilityLabel(label)
    }
}

/// Sansa Clip Sport: six keys in a row below the screen.
struct ClipSportControl: View {
    let model: PlayerModel
    let width: CGFloat
    let height: CGFloat

    var body: some View {
        let keyH = min(height * 0.3, width * 0.125)
        let gap = width * 0.018
        HStack(spacing: gap) {
            key("arrow.uturn.backward", "Back", width: width * 0.13, height: keyH) { model.back() }
            key("backward.end.fill", "Previous track", width: width * 0.13, height: keyH) { model.previous() }
            key("circle.fill", "Select", width: width * 0.28, height: keyH) { model.select() }
            key("forward.end.fill", "Next track", width: width * 0.13, height: keyH) { model.next() }
            key("playpause.fill", "Play or pause", width: width * 0.13, height: keyH) { model.playPause() }
            key("list.bullet", "Menu", width: width * 0.13, height: keyH) { model.goHome() }
        }
        .padding(.horizontal, width * 0.05)
        .frame(width: width, height: height, alignment: .center)
    }

    private func key(_ symbol: String, _ label: String, width: CGFloat, height: CGFloat,
                     action: @escaping () -> Void) -> some View {
        Key(model: model, symbol: symbol, label: label, shape: RoundedRectangle(cornerRadius: height * 0.3),
            width: width, height: height, action: action)
    }
}

/// Sansa c200: keypad beside a landscape screen.
struct C200KeysControl: View {
    let model: PlayerModel
    let width: CGFloat
    let height: CGFloat

    var body: some View {
        let key = min(width * 0.34, height * 0.19)
        VStack(spacing: height * 0.04) {
            HStack(spacing: width * 0.07) {
                Key(model: model, symbol: "backward.end.fill", label: "Previous track", shape: Circle(),
                    width: key, height: key) { model.previous() }
                Key(model: model, symbol: "circle.fill", label: "Select", shape: RoundedRectangle(cornerRadius: key * 0.16),
                    width: key, height: key) { model.select() }
                Key(model: model, symbol: "forward.end.fill", label: "Next track", shape: Circle(),
                    width: key, height: key) { model.next() }
            }
            HStack(spacing: width * 0.1) {
                Key(model: model, symbol: "playpause.fill", label: "Play or pause", shape: Circle(),
                    width: key * 0.88, height: key * 0.88) { model.playPause() }
                Key(model: model, symbol: "power", label: "Menu", shape: Circle(),
                    width: key * 0.88, height: key * 0.88) { model.back() }
            }
        }
        .frame(width: width, height: height)
    }
}

/// Sansa Express: square pad, Menu key and volume keys beside the screen.
struct ExpressKeysControl: View {
    let model: PlayerModel
    let width: CGFloat
    let height: CGFloat

    var body: some View {
        let key = min(width * 0.34, height * 0.19)
        VStack(spacing: height * 0.04) {
            HStack(spacing: width * 0.06) {
                Key(model: model, symbol: "backward.end.fill", label: "Previous track", shape: Circle(),
                    width: key, height: key) { model.previous() }
                Key(model: model, symbol: "circle.fill", label: "Select", shape: RoundedRectangle(cornerRadius: key * 0.16),
                    width: key, height: key) { model.select() }
                Key(model: model, symbol: "forward.end.fill", label: "Next track", shape: Circle(),
                    width: key, height: key) { model.next() }
            }
            HStack(spacing: width * 0.09) {
                Key(model: model, symbol: "playpause.fill", label: "Play or pause", shape: Circle(),
                    width: key * 0.88, height: key * 0.88) { model.playPause() }
                Key(model: model, symbol: "line.3.horizontal", label: "Menu", shape: Circle(),
                    width: key * 0.88, height: key * 0.88) { model.back() }
            }
        }
        .frame(width: width, height: height)
    }
}



/// Creative Zen Micro's touch panel with inline icons.
struct ZenPanelControl: View {
    let model: PlayerModel
    let width: CGFloat
    let height: CGFloat

    var body: some View {
        let w = width * 0.84
        let h = min(height * 0.78, width * 0.92)
        let shape = RoundedRectangle(cornerRadius: min(w, h) * 0.14, style: .continuous)
        ZStack {
            shape.fill(Color(hex: model.skin.control))
                .overlay { shape.strokeBorder(Color(hex: model.skin.controlText).opacity(0.25), lineWidth: 1.5) }
                .overlay { RaisedEdge(shape: shape, width: min(w, h) * 0.05) }
            VStack(spacing: h * 0.05) {
                icon("playpause.fill", "Play or pause", h * 0.3) { model.playPause() }
                HStack {
                    icon("backward.end.fill", "Previous track", h * 0.28) { model.previous() }
                    Spacer(minLength: 0)
                    icon("forward.end.fill", "Next track", h * 0.28) { model.next() }
                }
                Button { model.select() } label: {
                    VStack(spacing: h * 0.015) {
                        Image(systemName: "chevron.up").font(.system(size: h * 0.1, weight: .bold))
                        Circle().fill(Color(hex: model.skin.controlText)).frame(width: h * 0.07, height: h * 0.07)
                        Image(systemName: "chevron.down").font(.system(size: h * 0.1, weight: .bold))
                    }
                    .foregroundStyle(Color(hex: model.skin.controlText))
                    .frame(width: w * 0.32, height: h * 0.24)
                    .contentShape(Rectangle())
                }
                .buttonStyle(HardwareButtonStyle())
                .accessibilityLabel("Select")
                HStack {
                    icon("arrow.uturn.backward", "Back", h * 0.22) { model.back() }
                    Spacer(minLength: 0)
                    icon("list.bullet", "Home", h * 0.22) { model.goHome() }
                }
            }
            .padding(.horizontal, w * 0.12)
            .padding(.vertical, h * 0.08)
        }
        .frame(width: w, height: h)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func icon(_ symbol: String, _ label: String, _ size: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: size * 0.42, weight: .bold))
                .foregroundStyle(Color(hex: model.skin.controlText))
                .frame(width: size, height: size)
                .contentShape(Rectangle())
        }
        .buttonStyle(HardwareButtonStyle())
        .accessibilityLabel(label)
    }
}

/// Archos Jukebox 6000: ON and MENU keys above a round four-way disc.
struct ArchosDiskControl: View {
    let model: PlayerModel
    let width: CGFloat
    let height: CGFloat

    private var onPlay: Bool { model.screen.kind == .nowPlaying }

    var body: some View {
        let pad = min(width * 0.56, height * 0.6)
        VStack(spacing: height * 0.045) {
            HStack(spacing: width * 0.1) {
                Key(model: model, symbol: "power", label: "On", shape: Capsule(),
                    width: width * 0.19, height: width * 0.105) { model.goHome() }
                Key(model: model, symbol: "line.3.horizontal", label: "Menu", shape: Capsule(),
                    width: width * 0.19, height: width * 0.105) { model.back() }
            }
            padView(pad)
        }
        .frame(width: width, height: height)
    }

    private func padView(_ size: CGFloat) -> some View {
        ZStack {
            Circle().fill(Color(hex: model.skin.control))
                .overlay { RaisedEdge(shape: Circle(), width: size * 0.06) }
                .background { Circle().fill(.black.opacity(0.5)).blur(radius: 3).offset(x: 2, y: 3) }
            VStack(spacing: 0) {
                discKey("playpause.fill", onPlay ? "Play or pause" : "Up", size, action: top)
                HStack(spacing: 0) {
                    discKey("backward.end.fill", onPlay ? "Previous track" : "Back", size, action: left)
                    HoldButton(action: { model.select() }, hold: { model.hold() }, holdLabel: "Add to queue") {
                        Circle().fill(LinearGradient(colors: [Color(hex: model.skin.bodyShade), Color(hex: model.skin.body)],
                                                     startPoint: .top, endPoint: .bottom))
                            .overlay { Circle().strokeBorder(LinearGradient(colors: [.white.opacity(0.5), .black.opacity(0.35)],
                                                                           startPoint: .top, endPoint: .bottom), lineWidth: 1) }
                            .padding(size * 0.02)
                            .frame(width: size * 0.34, height: size * 0.34)
                    }
                    .accessibilityLabel("Select")
                    discKey("forward.end.fill", onPlay ? "Next track" : "Select", size, action: right)
                }
                discKey("chevron.down", onPlay ? "Repeat mode" : "Down", size, action: bottom)
            }
        }
        .frame(width: size, height: size)
    }

    private func discKey(_ symbol: String, _ label: String, _ size: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: size * 0.11, weight: .bold))
                .foregroundStyle(Color(hex: model.skin.controlText))
                .frame(width: size * 0.33, height: size * 0.33)
                .contentShape(Rectangle())
        }
        .buttonStyle(HardwareButtonStyle())
        .accessibilityLabel(label)
    }

    private func top() { onPlay ? model.playPause() : model.scroll(-1) }
    private func bottom() { onPlay ? model.cycleRepeat() : model.scroll(1) }
    private func left() { onPlay ? model.previous() : model.back() }
    private func right() { onPlay ? model.next() : model.select() }
}

/// Rio PMP300: round transport pad and side switches.
struct Pmp300Control: View {
    let model: PlayerModel
    let width: CGFloat
    let height: CGFloat

    private var onPlay: Bool { model.screen.kind == .nowPlaying }

    var body: some View {
        let pad = min(width * 0.62, height * 0.66)
        VStack(spacing: height * 0.05) {
            ZStack {
                Circle().fill(Color(hex: model.skin.control))
                    .overlay { RaisedEdge(shape: Circle(), width: pad * 0.055) }
                    .background { Circle().fill(.black.opacity(0.5)).blur(radius: 3).offset(x: 2, y: 3) }
                VStack(spacing: 0) {
                    padKey("playpause.fill", onPlay ? "Play or pause" : "Up", pad, action: top)
                    HStack(spacing: 0) {
                        padKey("backward.end.fill", onPlay ? "Previous track" : "Back", pad, action: left)
                        HoldButton(action: { model.select() }, hold: { model.hold() }, holdLabel: "Add to queue") {
                            Circle().fill(LinearGradient(colors: [Color(hex: model.skin.bodyShade), Color(hex: model.skin.body)],
                                                         startPoint: .top, endPoint: .bottom))
                                .overlay { Circle().strokeBorder(LinearGradient(colors: [.white.opacity(0.5), .black.opacity(0.35)],
                                                                               startPoint: .top, endPoint: .bottom), lineWidth: 1) }
                                .padding(pad * 0.02)
                                .frame(width: pad * 0.34, height: pad * 0.34)
                        }
                        .accessibilityLabel("Select")
                        padKey("forward.end.fill", onPlay ? "Next track" : "Select", pad, action: right)
                    }
                    padKey("square.fill", onPlay ? "Back" : "Down", pad, action: bottom)
                }
            }
            .frame(width: pad, height: pad)
            Key(model: model, symbol: "repeat", label: "Repeat mode", shape: Capsule(),
                width: width * 0.26, height: width * 0.095) { model.cycleRepeat() }
        }
        .frame(width: width, height: height)
    }

    private func padKey(_ symbol: String, _ label: String, _ size: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: size * 0.11, weight: .bold))
                .foregroundStyle(Color(hex: model.skin.controlText))
                .frame(width: size * 0.33, height: size * 0.33)
                .contentShape(Rectangle())
        }
        .buttonStyle(HardwareButtonStyle())
        .accessibilityLabel(label)
    }

    private func top() { onPlay ? model.playPause() : model.scroll(-1) }
    private func bottom() { onPlay ? model.back() : model.scroll(1) }
    private func left() { onPlay ? model.previous() : model.back() }
    private func right() { onPlay ? model.next() : model.select() }
}

/// iPod shuffle 4G: play ring with VoiceOver button.
struct Shuffle4Control: View {
    let model: PlayerModel
    let width: CGFloat
    let height: CGFloat

    private var onPlay: Bool { model.screen.kind == .nowPlaying }

    var body: some View {
        let pad = min(width * 0.72, height * 0.8)
        ZStack {
            ZStack {
                Circle().fill(Color(hex: model.skin.control))
                    .overlay { Circle().strokeBorder(Color(hex: model.skin.controlText).opacity(0.22), lineWidth: 1.5) }
                    .overlay { RaisedEdge(shape: Circle(), width: pad * 0.035) }
                VStack(spacing: 0) {
                    ringKey("plus", "Volume up", pad) { onPlay ? model.adjustVolume(1) : model.scroll(-1) }
                    HStack(spacing: 0) {
                        ringKey("backward.end.fill", onPlay ? "Previous track" : "Back", pad, action: left)
                        HoldButton(action: { onPlay ? model.playPause() : model.select() }, hold: { model.hold() }, holdLabel: "Add to queue") {
                            Circle().fill(Color(hex: model.skin.controlText).opacity(0.9))
                                .frame(width: pad * 0.26, height: pad * 0.26)
                        }
                        .accessibilityLabel("Play or pause")
                        ringKey("forward.end.fill", onPlay ? "Next track" : "Select", pad, action: right)
                    }
                    ringKey("minus", "Volume down", pad) { onPlay ? model.adjustVolume(-1) : model.scroll(1) }
                }
            }
            .frame(width: pad, height: pad)
            HoldButton(action: { model.goHome() }, hold: { model.showNowPlaying() }, holdLabel: "Now Playing") {
                ZStack {
                    Circle().fill(Color(hex: model.skin.control))
                    Circle().strokeBorder(Color(hex: model.skin.controlText).opacity(0.45), lineWidth: 1)
                    Image(systemName: "waveform").font(.system(size: width * 0.055, weight: .bold))
                        .foregroundStyle(Color(hex: model.skin.controlText))
                }
                .frame(width: width * 0.14, height: width * 0.14)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
            .padding(.trailing, width * 0.04)
            .padding(.top, height * 0.02)
            .accessibilityLabel("VoiceOver")
        }
        .frame(width: width, height: height)
    }

    private func left() { onPlay ? model.previous() : model.back() }
    private func right() { onPlay ? model.next() : model.select() }

    private func ringKey(_ symbol: String, _ label: String, _ size: CGFloat,
                         action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: size * 0.12, weight: .bold))
                .foregroundStyle(Color(hex: model.skin.controlText))
                .frame(width: size * 0.32, height: size * 0.32)
                .contentShape(Rectangle())
        }
        .buttonStyle(HardwareButtonStyle())
        .accessibilityLabel(label)
    }
}

/// MobiBLU cube: right circular cluster and left Menu/Hold key.
struct CubeClusterControl: View {
    let model: PlayerModel
    let width: CGFloat
    let height: CGFloat

    private var onPlay: Bool { model.screen.kind == .nowPlaying }

    var body: some View {
        let pad = min(width * 0.48, height * 0.62)
        HStack(spacing: width * 0.06) {
            Key(model: model, symbol: "line.3.horizontal", label: "Menu", shape: Capsule(),
                width: width * 0.13, height: height * 0.22) { model.back() }
            ZStack {
                Circle().fill(Color(hex: model.skin.control))
                    .overlay { RaisedEdge(shape: Circle(), width: pad * 0.055) }
                VStack(spacing: 0) {
                    padKey("plus", onPlay ? "Volume up" : "Up", pad) { model.scroll(-1) }
                    HStack(spacing: 0) {
                        padKey("backward.end.fill", onPlay ? "Previous track" : "Back", pad, action: left)
                        HoldButton(action: { model.select() }, hold: { model.hold() }, holdLabel: "Add to queue") {
                            Circle().fill(Color(hex: model.skin.controlText).opacity(0.9))
                                .frame(width: pad * 0.24, height: pad * 0.24)
                        }
                        .accessibilityLabel("Select")
                        padKey("forward.end.fill", onPlay ? "Next track" : "Select", pad, action: right)
                    }
                    padKey("minus", onPlay ? "Volume down" : "Down", pad) { model.scroll(1) }
                }
            }
            .frame(width: pad, height: pad)
        }
        .frame(width: width, height: height)
    }

    private func left() { onPlay ? model.previous() : model.back() }
    private func right() { onPlay ? model.next() : model.select() }

    private func padKey(_ symbol: String, _ label: String, _ size: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: size * 0.11, weight: .bold))
                .foregroundStyle(Color(hex: model.skin.controlText))
                .frame(width: size * 0.33, height: size * 0.33)
                .contentShape(Rectangle())
        }
        .buttonStyle(HardwareButtonStyle())
        .accessibilityLabel(label)
    }
}



/// Bang & Olufsen BeoSound 2: GO centre, four triangle keys and volume.
struct BeoPadControl: View {
    let model: PlayerModel
    let width: CGFloat
    let height: CGFloat

    private var onPlay: Bool { model.screen.kind == .nowPlaying }

    var body: some View {
        let pad = min(width * 0.8, height * 0.82)
        ZStack {
            Circle().fill(Color(hex: model.skin.control))
                .overlay { RaisedEdge(shape: Circle(), width: pad * 0.04) }
                .overlay { Circle().strokeBorder(Color(hex: model.skin.controlText).opacity(0.25), lineWidth: 1) }
            VStack(spacing: 0) {
                tri("arrowtriangle.up.fill", "Volume up", pad) { onPlay ? model.adjustVolume(1) : model.scroll(-1) }
                HStack(spacing: 0) {
                    tri("backward.end.fill", onPlay ? "Previous track" : "Back", pad, action: left)
                    HoldButton(action: { onPlay ? model.playPause() : model.select() },
                               hold: { model.hold() }, holdLabel: "Add to queue") {
                        Text("GO")
                            .font(.system(size: pad * 0.085, weight: .heavy))
                            .foregroundStyle(Color(hex: model.skin.controlText))
                            .frame(width: pad * 0.3, height: pad * 0.3)
                            .background {
                                Circle().fill(LinearGradient(colors: [Color(hex: model.skin.bodyShade), Color(hex: model.skin.body)],
                                                             startPoint: .top, endPoint: .bottom))
                                    .overlay { Circle().strokeBorder(Color(hex: model.skin.controlText).opacity(0.35), lineWidth: 1) }
                            }
                    }
                    .accessibilityLabel("GO")
                    tri("forward.end.fill", onPlay ? "Next track" : "Select", pad, action: right)
                }
                tri("arrowtriangle.down.fill", "Volume down", pad) { onPlay ? model.adjustVolume(-1) : model.scroll(1) }
            }
        }
        .frame(width: pad, height: pad)
        .frame(width: width, height: height)
    }

    private func left() { onPlay ? model.previous() : model.back() }
    private func right() { onPlay ? model.next() : model.select() }

    private func tri(_ symbol: String, _ label: String, _ size: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: size * 0.1, weight: .bold))
                .foregroundStyle(Color(hex: model.skin.controlText))
                .frame(width: size * 0.33, height: size * 0.3)
                .contentShape(Rectangle())
        }
        .buttonStyle(HardwareButtonStyle())
        .accessibilityLabel(label)
    }
}

/// Philips eXpanium: three round keys, ESP, track and volume keys under a round screen.
struct DiscusControl: View {
    let model: PlayerModel
    let width: CGFloat
    let height: CGFloat

    var body: some View {
        let k = min(width * 0.14, height * 0.22)
        VStack(spacing: height * 0.045) {
            HStack(spacing: width * 0.055) {
                key("arrow.uturn.backward", "Back", k) { model.back() }
                key("circle.fill", "Select", k) { model.select() }
                key("playpause.fill", "Play or pause", k) { model.playPause() }
                key("repeat", "ESP / Repeat", k) { model.cycleRepeat() }
            }
            HStack(spacing: width * 0.055) {
                key("backward.end.fill", "Previous track", k) { model.previous() }
                key("forward.end.fill", "Next track", k) { model.next() }
                key("plus", "Volume up", k) { model.adjustVolume(1) }
                key("minus", "Volume down", k) { model.adjustVolume(-1) }
            }
        }
        .frame(width: width, height: height)
    }

    private func key(_ symbol: String, _ label: String, _ k: CGFloat, action: @escaping () -> Void) -> some View {
        Key(model: model, symbol: symbol, label: label, shape: Circle(), width: k, height: k, action: action)
    }
}

/// Sansa Shaker: Play button with LED ring and twist rings for scroll and tracks.
struct ShakerControl: View {
    let model: PlayerModel
    let width: CGFloat
    let height: CGFloat

    private var onPlay: Bool { model.screen.kind == .nowPlaying }

    var body: some View {
        let ringW = width * 0.54
        let ringH = max(width * 0.085, 16)
        let play = min(width * 0.34, height * 0.34)
        VStack(spacing: height * 0.055) {
            twistRing(ringW, ringH, leading: ("chevron.up", "Up"), trailing: ("chevron.down", "Down"),
                      leadingAction: { model.scroll(-1) }, trailingAction: { model.scroll(1) })
            HoldButton(action: { onPlay ? model.playPause() : model.select() },
                       hold: { model.hold() }, holdLabel: "Add to queue") {
                Circle()
                    .fill(LinearGradient(colors: [Color(hex: model.skin.bodyShade), Color(hex: model.skin.body)],
                                         startPoint: .top, endPoint: .bottom))
                    .overlay { Circle().strokeBorder(Color(hex: model.skin.controlText).opacity(0.4), lineWidth: 1.5) }
                    .overlay {
                        Image(systemName: onPlay && model.playback?.isPlaying == true ? "pause.fill" : "play.fill")
                            .font(.system(size: play * 0.32, weight: .bold))
                            .foregroundStyle(Color(hex: model.skin.controlText))
                    }
                    .frame(width: play, height: play)
                    .overlay { GlowRing(color: model.skin.glow).padding(-7).allowsHitTesting(false) }
            }
            .accessibilityLabel(onPlay ? "Play or pause" : "Select")
            twistRing(ringW, ringH, leading: ("arrow.uturn.backward", onPlay ? "Previous track" : "Back"),
                      trailing: ("forward.end.fill", onPlay ? "Next track" : "Select"),
                      leadingAction: { onPlay ? model.previous() : model.back() },
                      trailingAction: { onPlay ? model.next() : model.select() })
        }
        .frame(width: width, height: height)
    }

    private func twistRing(_ w: CGFloat, _ h: CGFloat,
                           leading: (String, String), trailing: (String, String),
                           leadingAction: @escaping () -> Void, trailingAction: @escaping () -> Void) -> some View {
        let shape = Capsule()
        return HStack(spacing: 0) {
            half(leading.0, leading.1, h, action: leadingAction)
            Rectangle().fill(Color(hex: model.skin.controlText).opacity(0.25)).frame(width: 1)
            half(trailing.0, trailing.1, h, action: trailingAction)
        }
        .frame(width: w, height: h)
        .background { shape.fill(Color(hex: model.skin.control)).overlay { RaisedEdge(shape: shape, width: h * 0.22) } }
        .clipShape(shape)
    }

    private func half(_ symbol: String, _ label: String, _ h: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: h * 0.42, weight: .bold))
                .foregroundStyle(Color(hex: model.skin.controlText))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
        }
        .buttonStyle(HardwareButtonStyle())
        .accessibilityLabel(label)
    }
}

/// Sony Rolly: LED band and two buttons.
struct RollyControl: View {
    let model: PlayerModel
    let width: CGFloat
    let height: CGFloat
    @State private var tracker = SlideTracker()

    private var onPlay: Bool { model.screen.kind == .nowPlaying }

    var body: some View {
        let glow = model.skin.glow ?? 0x7A8CFF
        let bandW = width * 0.52
        let bandH = max(width * 0.055, 10)
        let button = min(width * 0.15, height * 0.22)
        VStack(spacing: height * 0.07) {
            Capsule()
                .fill(Color(hex: glow))
                .overlay { Capsule().strokeBorder(.white.opacity(0.45), lineWidth: 1) }
                .shadow(color: Color(hex: glow).opacity(0.85), radius: 8)
                .frame(width: bandW, height: bandH)
                .contentShape(Rectangle().inset(by: -width * 0.1))
                .gesture(
                    DragGesture(minimumDistance: 4)
                        .onChanged { touch in
                            let steps = tracker.move(distance: Double(touch.translation.height))
                            if steps != 0 { model.scroll(steps) }
                        }
                        .onEnded { _ in tracker.end() }
                )
                .accessibilityElement()
                .accessibilityLabel("LED band; drag to scroll or change volume")
                .accessibilityAdjustableAction { model.adjust(more: $0 == .increment) }
            HStack(spacing: width * 0.12) {
                Key(model: model, symbol: "power", label: "Back", shape: Circle(),
                    width: button, height: button) { model.back() }
                HoldButton(action: { onPlay ? model.playPause() : model.select() },
                           hold: { model.hold() }, holdLabel: "Add to queue") {
                    Circle()
                        .fill(LinearGradient(colors: [Color(hex: model.skin.bodyShade), Color(hex: model.skin.body)],
                                             startPoint: .top, endPoint: .bottom))
                        .overlay { Circle().strokeBorder(Color(hex: model.skin.controlText).opacity(0.4), lineWidth: 1.5) }
                        .overlay {
                            Image(systemName: onPlay && model.playback?.isPlaying == true ? "pause.fill" : "play.fill")
                                .font(.system(size: button * 0.36, weight: .bold))
                                .foregroundStyle(Color(hex: model.skin.controlText))
                        }
                        .frame(width: button, height: button)
                }
                .accessibilityLabel(onPlay ? "Play or pause" : "Select")
            }
        }
        .frame(width: width, height: height)
    }
}

/// Casio WMP-1 watch keys.
struct WatchKeysControl: View {
    let model: PlayerModel
    let width: CGFloat
    let height: CGFloat

    var body: some View {
        let k = min(width * 0.11, height * 0.24)
        VStack(spacing: height * 0.045) {
            HStack(spacing: width * 0.055) {
                Key(model: model, symbol: "arrow.uturn.backward", label: "Back", shape: Circle(), width: k, height: k) { model.back() }
                Key(model: model, symbol: "house.fill", label: "Home", shape: Circle(), width: k, height: k) { model.goHome() }
                Key(model: model, symbol: "playpause.fill", label: "Play or pause", shape: Circle(), width: k, height: k) { model.playPause() }
            }
            HStack(spacing: width * 0.055) {
                Key(model: model, symbol: "chevron.up", label: "Up", shape: Circle(), width: k, height: k, repeats: true) { model.scroll(-1) }
                Key(model: model, symbol: "circle.fill", label: "Select", shape: Circle(), width: k, height: k) { model.select() }
                Key(model: model, symbol: "chevron.down", label: "Down", shape: Circle(), width: k, height: k, repeats: true) { model.scroll(1) }
            }
        }
        .frame(width: width, height: height)
    }
}

/// Creative MuVo TX side buttons.
struct MuvoControl: View {
    let model: PlayerModel
    let width: CGFloat
    let height: CGFloat

    var body: some View {
        let k = min(width * 0.19, height * 0.26)
        VStack(spacing: height * 0.055) {
            HStack(spacing: width * 0.055) {
                Key(model: model, symbol: "backward.end.fill", label: "Previous track", shape: Circle(), width: k, height: k) { model.previous() }
                Key(model: model, symbol: "circle.fill", label: "Select", shape: Circle(), width: k, height: k) { model.select() }
                Key(model: model, symbol: "forward.end.fill", label: "Next track", shape: Circle(), width: k, height: k) { model.next() }
            }
            HStack(spacing: width * 0.06) {
                Key(model: model, symbol: "line.3.horizontal", label: "Menu", shape: Capsule(), width: k * 1.25, height: k * 0.62) { model.back() }
                Key(model: model, symbol: "playpause.fill", label: "Play or pause", shape: Circle(), width: k, height: k) { model.playPause() }
                Key(model: model, symbol: "plus", label: "Volume up", shape: Circle(), width: k * 0.8, height: k * 0.8) { model.adjustVolume(1) }
                Key(model: model, symbol: "minus", label: "Volume down", shape: Circle(), width: k * 0.8, height: k * 0.8) { model.adjustVolume(-1) }
            }
        }
        .frame(width: width, height: height)
    }
}

/// iriver T10 circular dial.
struct T10Control: View {
    let model: PlayerModel
    let width: CGFloat
    let height: CGFloat

    private var onPlay: Bool { model.screen.kind == .nowPlaying }

    var body: some View {
        let pad = min(width * 0.86, height * 0.58)
        ZStack {
            Circle().fill(Color(hex: model.skin.control))
                .overlay { RaisedEdge(shape: Circle(), width: pad * 0.06) }
                .overlay { Circle().strokeBorder(Color(hex: model.skin.controlText).opacity(0.3), lineWidth: 1.5) }
            VStack(spacing: 0) {
                dialKey("plus", "Volume up", pad) { onPlay ? model.adjustVolume(1) : model.scroll(-1) }
                HStack(spacing: 0) {
                    dialKey("backward.end.fill", onPlay ? "Previous track" : "Back", pad) { onPlay ? model.previous() : model.back() }
                    HoldButton(action: { onPlay ? model.playPause() : model.select() },
                               hold: { model.hold() }, holdLabel: "Add to queue") {
                        Circle().fill(Color(hex: model.skin.controlText).opacity(0.9))
                            .frame(width: pad * 0.26, height: pad * 0.26)
                    }
                    .accessibilityLabel("Select")
                    dialKey("forward.end.fill", onPlay ? "Next track" : "Select", pad) { onPlay ? model.next() : model.select() }
                }
                dialKey("minus", "Volume down", pad) { onPlay ? model.adjustVolume(-1) : model.scroll(1) }
            }
        }
        .frame(width: pad, height: pad)
        .frame(width: width, height: height)
    }

    private func dialKey(_ symbol: String, _ label: String, _ size: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: size * 0.11, weight: .bold))
                .foregroundStyle(Color(hex: model.skin.controlText))
                .frame(width: size * 0.33, height: size * 0.33)
                .contentShape(Rectangle())
        }
        .buttonStyle(HardwareButtonStyle())
        .accessibilityLabel(label)
    }
}

/// Sony Walkman Bean: round volume keys and small navigation keys.
struct BeanKeysControl: View {
    let model: PlayerModel
    let width: CGFloat
    let height: CGFloat

    private var onPlay: Bool { model.screen.kind == .nowPlaying }

    var body: some View {
        let k = min(width * 0.3, height * 0.24)
        VStack(spacing: height * 0.08) {
            HStack(spacing: width * 0.08) {
                Key(model: model, symbol: "minus", label: "Volume down", shape: Circle(), width: k, height: k) { model.adjustVolume(-1) }
                Key(model: model, symbol: "plus", label: "Volume up", shape: Circle(), width: k, height: k) { model.adjustVolume(1) }
            }
            HStack(spacing: width * 0.09) {
                Key(model: model, symbol: "arrow.uturn.backward", label: onPlay ? "Previous track" : "Back", shape: Circle(), width: k * 0.85, height: k * 0.85) {
                    onPlay ? model.previous() : model.back()
                }
                HoldButton(action: { onPlay ? model.playPause() : model.select() },
                           hold: { model.hold() }, holdLabel: "Add to queue") {
                    Circle().fill(Color(hex: model.skin.control))
                        .overlay { Circle().strokeBorder(Color(hex: model.skin.controlText).opacity(0.4), lineWidth: 1.5) }
                        .overlay { Image(systemName: "playpause.fill").font(.system(size: k * 0.3, weight: .bold)).foregroundStyle(Color(hex: model.skin.controlText)) }
                        .frame(width: k * 0.85, height: k * 0.85)
                }
                .accessibilityLabel(onPlay ? "Play or pause" : "Select")
            }
        }
        .frame(width: width, height: height)
    }
}

/// Rio Cali: central joystick with four keys.
struct CaliControl: View {
    let model: PlayerModel
    let width: CGFloat
    let height: CGFloat

    private var onPlay: Bool { model.screen.kind == .nowPlaying }

    var body: some View {
        let pad = min(width * 0.5, height * 0.56)
        VStack(spacing: height * 0.04) {
            ZStack {
                Circle().fill(Color(hex: model.skin.control))
                    .overlay { RaisedEdge(shape: Circle(), width: pad * 0.06) }
                    .background { Circle().fill(.black.opacity(0.4)).blur(radius: 3).offset(x: 2, y: 3) }
                VStack(spacing: 0) {
                    caliKey("playpause.fill", onPlay ? "Play or pause" : "Up", pad) { onPlay ? model.playPause() : model.scroll(-1) }
                    HStack(spacing: 0) {
                        caliKey("backward.end.fill", onPlay ? "Previous track" : "Back", pad) { onPlay ? model.previous() : model.back() }
                        HoldButton(action: { model.select() }, hold: { model.hold() }, holdLabel: "Add to queue") {
                            Circle().fill(Color(hex: model.skin.controlText).opacity(0.85)).frame(width: pad * 0.25, height: pad * 0.25)
                        }
                        .accessibilityLabel("Select")
                        caliKey("forward.end.fill", onPlay ? "Next track" : "Select", pad) { onPlay ? model.next() : model.select() }
                    }
                    caliKey("chevron.down", onPlay ? "Repeat mode" : "Down", pad) { onPlay ? model.cycleRepeat() : model.scroll(1) }
                }
            }
            .frame(width: pad, height: pad)
            HStack(spacing: width * 0.07) {
                Key(model: model, symbol: "line.3.horizontal", label: "Menu", shape: Capsule(),
                    width: width * 0.17, height: width * 0.085) { model.back() }
                Key(model: model, symbol: "house.fill", label: "Home", shape: Capsule(),
                    width: width * 0.17, height: width * 0.085) { model.goHome() }
            }
        }
        .frame(width: width, height: height)
    }

    private func caliKey(_ symbol: String, _ label: String, _ size: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: size * 0.11, weight: .bold))
                .foregroundStyle(Color(hex: model.skin.controlText))
                .frame(width: size * 0.33, height: size * 0.33)
                .contentShape(Rectangle())
        }
        .buttonStyle(HardwareButtonStyle())
        .accessibilityLabel(label)
    }
}

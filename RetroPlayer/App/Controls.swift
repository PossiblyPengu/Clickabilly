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

/// Four round keys in a row, above a plain wheel.
struct KeysAndWheelControl: View {
    let model: PlayerModel
    let width: CGFloat

    var body: some View {
        VStack(spacing: width * 0.05) {
            HStack(spacing: width * 0.05) {
                key("backward.end.fill", "Previous track") { model.previous() }
                key("list.bullet", "Menu") { model.back() }
                key("playpause.fill", "Play or pause") { model.playPause() }
                key("forward.end.fill", "Next track") { model.next() }
            }
            WheelControl(model: model, size: width * 0.64, showsLabels: false)
        }
    }

    private func key(_ symbol: String, _ label: String, action: @escaping () -> Void) -> some View {
        Key(model: model, symbol: symbol, label: label, shape: Circle(),
            width: width * 0.135, height: width * 0.135, action: action)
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

/// A vertical touch strip: slide to scroll, tap to select.
struct StripControl: View {
    let model: PlayerModel
    let width: CGFloat
    let height: CGFloat
    @State private var tracker = SlideTracker()
    @State private var didScroll = false
    @State private var holdTimer = HoldTimer()

    var body: some View {
        HStack(spacing: width * 0.08) {
            column(("arrow.uturn.backward", "Back", { model.back() }),
                   ("backward.end.fill", "Previous track", { model.previous() }))
            strip
            column(("playpause.fill", "Play or pause", { model.playPause() }),
                   ("forward.end.fill", "Next track", { model.next() }))
        }
        .frame(width: width, height: height)
    }

    private typealias Entry = (symbol: String, label: String, action: () -> Void)

    private func column(_ top: Entry, _ bottom: Entry) -> some View {
        VStack(spacing: height * 0.12) {
            key(top)
            key(bottom)
        }
    }

    private func key(_ entry: Entry) -> some View {
        Key(model: model, symbol: entry.symbol, label: entry.label,
            shape: RoundedRectangle(cornerRadius: 12), height: height * 0.3, action: entry.action)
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
                    Circle().frame(width: 8, height: 8)
                    Spacer()
                    Image(systemName: "chevron.down")
                }
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(text)
                .padding(.vertical, 16)
            }
            .frame(width: width * 0.24)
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

    var body: some View {
        Button { model.goHome() } label: {
            Circle()
                .fill(Color(hex: model.skin.control))
                .overlay { Circle().strokeBorder(Color(hex: model.skin.controlText).opacity(0.5), lineWidth: 1.5) }
                .overlay { Circle().fill(Color(hex: model.skin.controlText)).frame(width: size * 0.16, height: size * 0.16) }
                .frame(width: size, height: size)
        }
        .buttonStyle(HardwareButtonStyle())
        .accessibilityLabel("Home")
    }
}

import SwiftUI

/// A touch ring: circle it to scroll, tap its edges for the four buttons, tap the middle to select.
struct WheelControl: View {
    let model: PlayerModel
    @State private var tracker = WheelTracker()
    @State private var didScroll = false

    var body: some View {
        GeometryReader { space in
            let size = min(space.size.width, space.size.height)
            let skin = model.skin
            ZStack {
                Circle()
                    .fill(Color(hex: skin.control))
                    .shadow(color: .black.opacity(0.25), radius: 3, y: 1)
                    .overlay { labels(size: size) }
                    .contentShape(Circle())
                    .gesture(ring(size: size))
                    .accessibilityElement()
                    .accessibilityLabel("Scroll wheel")
                    .accessibilityAdjustableAction { direction in
                        model.scroll(direction == .increment ? 1 : -1)
                    }
                    .accessibilityAction(named: "Menu") { model.back() }
                    .accessibilityAction(named: "Play or pause") { model.playPause() }
                    .accessibilityAction(named: "Next track") { model.next() }
                    .accessibilityAction(named: "Previous track") { model.previous() }
                Button { model.select() } label: {
                    Circle()
                        .fill(LinearGradient(colors: [Color(hex: skin.bodyShade), Color(hex: skin.body)],
                                             startPoint: .top, endPoint: .bottom))
                        .frame(width: size * 0.36, height: size * 0.36)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Select")
            }
            .frame(width: size, height: size)
            .position(x: space.size.width / 2, y: space.size.height / 2)
        }
        .aspectRatio(1, contentMode: .fit)
    }

    private func labels(size: CGFloat) -> some View {
        let offset = size * 0.4
        return ZStack {
            Text("MENU").offset(y: -offset)
            Image(systemName: "playpause.fill").offset(y: offset)
            Image(systemName: "backward.end.fill").offset(x: -offset)
            Image(systemName: "forward.end.fill").offset(x: offset)
        }
        .font(.system(size: size * 0.05, weight: .bold))
        .foregroundStyle(Color(hex: model.skin.controlText))
    }

    private func ring(size: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { touch in
                let steps = tracker.move(x: Double(touch.location.x - size / 2),
                                         y: Double(touch.location.y - size / 2))
                if steps != 0 {
                    didScroll = true
                    model.scroll(steps)
                }
            }
            .onEnded { touch in
                let moved = hypot(touch.translation.width, touch.translation.height)
                if !didScroll, moved < 12 {
                    press(x: touch.location.x - size / 2, y: touch.location.y - size / 2)
                }
                didScroll = false
                tracker.end()
            }
    }

    private func press(x: CGFloat, y: CGFloat) {
        if abs(y) > abs(x) {
            y < 0 ? model.back() : model.playPause()
        } else {
            x < 0 ? model.previous() : model.next()
        }
    }
}

/// Chunky separate buttons around a direction pad.
struct BrickControl: View {
    let model: PlayerModel

    var body: some View {
        VStack(spacing: 22) {
            HStack(spacing: 14) {
                key("arrow.uturn.backward", "Back") { model.back() }
                key("house.fill", "Home") { model.goHome() }
                key("playpause.fill", "Play or pause") { model.playPause() }
            }
            Grid(horizontalSpacing: 10, verticalSpacing: 10) {
                GridRow {
                    Color.clear.frame(width: 1, height: 1)
                    key("chevron.up", "Up", repeats: true) { model.scroll(-1) }
                    Color.clear.frame(width: 1, height: 1)
                }
                GridRow {
                    key("backward.end.fill", "Previous track") { model.previous() }
                    key("circle.fill", "Select") { model.select() }
                    key("forward.end.fill", "Next track") { model.next() }
                }
                GridRow {
                    Color.clear.frame(width: 1, height: 1)
                    key("chevron.down", "Down", repeats: true) { model.scroll(1) }
                    Color.clear.frame(width: 1, height: 1)
                }
            }
        }
    }

    private func key(_ symbol: String, _ label: String, repeats: Bool = false,
                     action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.title3.bold())
                .foregroundStyle(Color(hex: model.skin.controlText))
                .frame(maxWidth: .infinity)
                .frame(height: 54)
                .background {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color(hex: model.skin.control))
                        .shadow(color: .black.opacity(0.4), radius: 0, y: 4)
                }
        }
        .buttonRepeatBehavior(repeats ? .enabled : .disabled)
        .accessibilityLabel(label)
    }
}

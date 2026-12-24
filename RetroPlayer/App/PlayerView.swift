import SwiftUI

/// A measured player: its case, display and keys, at a scale of points to a millimetre.
struct PlayerView: View {
    let model: PlayerModel
    let space: CGSize
    var fills = false

    var body: some View {
        if let blueprint = model.skin.blueprint {
            let scale = Self.scale(blueprint, in: space, size: model.size, fills: fills)
            let device = blueprint.device(model.skin, extra: fills ? space.height / scale - blueprint.height : 0)
            ZStack(alignment: .topLeading) {
                CaseArt(key: model.skin.key, device: device, scale: scale)
                if let glass = device.glass {
                    GlassView(model: model, firmware: blueprint.firmware, glass: glass, scale: scale)
                        .frame(width: glass.frame.width * scale, height: glass.frame.height * scale)
                        .clipShape(RoundedRectangle(cornerRadius: glass.corner * scale))
                        .offset(x: glass.frame.minX * scale, y: glass.frame.minY * scale)
                }
                Canvas { context, _ in Painter(scale: scale).draw(device.gloss, in: context) }
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                ForEach(device.parts.indices, id: \.self) { index in
                    PartView(model: model, part: device.parts[index], scale: scale)
                }
            }
            .frame(width: device.size.width * scale, height: device.size.height * scale)
            .id("\(model.skin.id) \(fills)")
        }
    }

    /// The real size, on a screen with this many dots to the inch.
    @MainActor static var actualScale: Double { UIScreen.main.scale > 2.5 ? 6.04 : 6.42 }

    @MainActor static func scale(_ blueprint: Blueprint, in space: CGSize, size: PlayerModel.Size, fills: Bool) -> Double {
        if fills { return space.width / blueprint.width }
        // Straps and the like stick out, so they count.
        let largest = min((space.width - 26) / blueprint.width, (space.height - 30) / blueprint.height)
        return size == .actual ? min(actualScale, largest) : min(largest, actualScale * 1.6)
    }
}

/// The case, its keys and its shadow. Drawn once, because nothing on it moves.
struct CaseArt: View, Equatable {
    let key: String
    let device: Device
    let scale: Double
    var hasShadow = true

    static func == (a: CaseArt, b: CaseArt) -> Bool { a.key == b.key && a.scale == b.scale && a.device.size == b.device.size }

    var body: some View {
        // Room for the shadow, which reaches further under a thicker player.
        let margin = hasShadow && !device.fills ? max(40 + device.depth * scale * 0.8, device.overhang * scale) : 0
        Canvas(rendersAsynchronously: false) { context, _ in
            var context = context
            context.translateBy(x: margin, y: margin)
            let painter = Painter(scale: scale)
            guard margin > 0 else {
                painter.draw(device.behind, in: context)
                return painter.draw(device.art, in: context)
            }
            // Thicker players stand further off the table, so their shadows fall further and softer.
            let height = device.depth * scale
            context.drawLayer { layer in
                layer.addFilter(.shadow(color: .black.opacity(0.3), radius: 9 + height * 0.2, x: 4 + height * 0.16, y: 6 + height * 0.24))
                layer.addFilter(.shadow(color: .black.opacity(0.45), radius: 2.5 + height * 0.05, x: 1 + height * 0.04, y: 2 + height * 0.06))
                layer.drawLayer {
                    painter.draw(device.behind, in: $0)
                    painter.draw(device.art, in: $0)
                }
            }
        }
        .padding(-margin)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Something to press, stroke or turn. The case already shows it, so this only feels touches and darkens.
private struct PartView: View {
    let model: PlayerModel
    let part: Device.Part
    let scale: Double

    var body: some View {
        let box = part.form.bounds.insetBy(dx: -part.reach, dy: -part.reach)
        Group {
            switch part.action {
            case .key(let key): KeyView(model: model, part: part, key: key, scale: scale)
            case .ring(let edges): RingView(model: model, part: part, edges: edges, scale: scale)
            case .pad(let edges, let middle): TouchPadView(model: model, part: part, edges: edges, middle: middle, scale: scale)
            }
        }
        .frame(width: box.width * scale, height: box.height * scale)
        .offset(x: box.minX * scale, y: box.minY * scale)
    }
}

private extension Device.Part {
    /// Its outline in points, from its own top left corner. `grown` adds the extra room for the finger.
    func path(scale: Double, grown: Bool) -> Path {
        let box = form.bounds.insetBy(dx: -reach, dy: -reach)
        return (grown && reach > 0 ? form.inset(-reach) : form).path
            .applying(CGAffineTransform(scaleX: scale, y: scale).translatedBy(x: -box.minX, y: -box.minY))
    }
}

private extension View {
    /// Everything a key can do, for assistive technologies.
    @MainActor func actions(_ keys: [Device.Key], _ model: PlayerModel) -> some View {
        accessibilityActions {
            ForEach(keys, id: \.self) { key in
                Button(key.name) { model.press(key) }
                if let hold = model.holdLabel(key), hold != "Rewind", hold != "Fast forward" { Button(hold) { model.hold(key) } }
            }
        }
    }
}

extension Device.Key {
    var name: String {
        switch self {
        case .menu: "Back"
        case .home: "Home"
        case .play: "Play or pause"
        case .next: "Next track"
        case .previous: "Previous track"
        case .up: "Up"
        case .down: "Down"
        case .left: "Left"
        case .right: "Right"
        case .select: "Select"
        case .louder: "Volume up"
        case .quieter: "Volume down"
        case .power: "Display on or off"
        case .options: "Options"
        case .shuffle: "Shuffle"
        case .speak: "Say the song"
        }
    }
}

private struct KeyView: View {
    let model: PlayerModel
    let part: Device.Part
    let key: Device.Key
    let scale: Double
    /// Also goes back to false when the system takes the touch away.
    @GestureState private var isDown = false
    @State private var timer = HoldTimer()
    @State private var repeating: Task<Void, Never>?

    var body: some View {
        part.path(scale: scale, grown: false)
            .fill(.black.opacity(isDown && part.sinks ? 0.2 : 0.0001), style: FillStyle(eoFill: true))
            .contentShape(part.path(scale: scale, grown: true))
            .gesture(DragGesture(minimumDistance: 0).updating($isDown) { _, down, _ in down = true })
            .onChange(of: isDown) { _, down in down ? begin() : end() }
            .accessibilityElement()
            .accessibilityLabel(part.label)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { model.press(key) }
            .actions(model.holdLabel(key) == nil ? [] : [key], model)
    }

    /// Keys act when they come up if holding them does something else, and otherwise at once.
    private func begin() {
        part.sinks ? Haptics.shared.press() : Haptics.shared.click()
        if part.repeats {
            model.press(key)
            repeating = Task {
                try? await Task.sleep(for: .milliseconds(420))
                while !Task.isCancelled {
                    model.press(key)
                    try? await Task.sleep(for: .milliseconds(110))
                }
            }
        } else if model.holdLabel(key) != nil {
            timer.begin { model.hold(key) }
        } else {
            model.press(key)
        }
    }

    private func end() {
        if part.sinks { Haptics.shared.release() }
        repeating?.cancel()
        let mayHold = !part.repeats && timer.isRunning
        let wasHeld = timer.end()
        if mayHold { wasHeld ? model.release() : model.press(key) }
    }
}

/// Follows a finger that strokes or presses a surface, for both rings and pads.
private struct SurfaceTouch: ViewModifier {
    let model: PlayerModel
    /// Steps since the last call, for a finger at a place that has moved this far.
    let steps: (CGPoint, CGSize) -> Int
    let lift: () -> Void
    let key: (CGPoint) -> Device.Key?
    @GestureState private var place: CGPoint?
    @State private var start: CGPoint?
    @State private var didMove = false
    @State private var timer = HoldTimer()

    func body(content: Content) -> some View {
        content
            .gesture(DragGesture(minimumDistance: 0).updating($place) { touch, place, _ in place = touch.location })
            .onChange(of: place) { old, new in
                guard let new else { return end() }
                if old == nil { begin(new) }
                move(new)
            }
    }

    private func begin(_ point: CGPoint) {
        start = point
        didMove = false
        if let key = key(point), model.holdLabel(key) != nil { timer.begin { model.hold(key) } }
    }

    private func move(_ point: CGPoint) {
        guard let start else { return }
        let distance = CGSize(width: point.x - start.x, height: point.y - start.y)
        let count = timer.didFire ? 0 : steps(point, distance)
        if count != 0 || hypot(distance.width, distance.height) >= 12 {
            didMove = true
            timer.cancel()
        }
        if count != 0 { model.scroll(count) }
    }

    private func end() {
        let wasHeld = timer.end()
        lift()
        if wasHeld { model.release() } else if !didMove, let start, let key = key(start) {
            Haptics.shared.click()
            model.press(key)
        }
        start = nil
    }
}

/// A ring: go round it to scroll, press its edges for the keys on them.
private struct RingView: View {
    let model: PlayerModel
    let part: Device.Part
    let edges: [Device.Key?]
    let scale: Double
    @State private var tracker = WheelTracker()

    var body: some View {
        let centre = part.form.bounds.width / 2 * scale + part.reach * scale
        part.path(scale: scale, grown: false)
            .fill(.black.opacity(0.0001))
            .contentShape(part.path(scale: scale, grown: true), eoFill: true)
            .modifier(SurfaceTouch(model: model) { point, _ in
                tracker.move(x: point.x - centre, y: point.y - centre)
            } lift: { tracker.end() } key: { point in
                let x = point.x - centre, y = point.y - centre
                return abs(y) > abs(x) ? edges[y < 0 ? 0 : 2] : edges[x < 0 ? 3 : 1]
            })
            .accessibilityElement()
            .accessibilityLabel(part.label)
            .accessibilityAdjustableAction { model.adjust(more: $0 == .increment) }
            .actions(edges.compactMap { $0 }, model)
    }
}

/// A flat pad or strip: slide up and down it to scroll, tap it for the keys.
private struct TouchPadView: View {
    let model: PlayerModel
    let part: Device.Part
    let edges: [Device.Key?]
    let middle: Device.Key?
    let scale: Double
    @State private var tracker = SlideTracker()

    var body: some View {
        let box = part.form.bounds.insetBy(dx: -part.reach, dy: -part.reach)
        let width = box.width * scale, height = box.height * scale
        part.path(scale: scale, grown: false)
            .fill(.black.opacity(0.0001))
            .contentShape(part.path(scale: scale, grown: true))
            .modifier(SurfaceTouch(model: model) { _, moved in tracker.move(distance: moved.height) } lift: { tracker.end() } key: { point in
                let x = point.x / width - 0.5, y = point.y / height - 0.5
                if let middle, max(abs(x), abs(y)) < 0.23 || edges.allSatisfy({ $0 == nil }) { return middle }
                return abs(y) > abs(x) ? edges[y < 0 ? 0 : 2] : edges[x < 0 ? 3 : 1]
            })
            .accessibilityElement()
            .accessibilityLabel(part.label)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { if let middle { model.press(middle) } }
            .accessibilityAdjustableAction { model.adjust(more: $0 == .increment) }
            .actions(edges.compactMap { $0 }, model)
    }
}

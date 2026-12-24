import SwiftUI

/// A measured player: its case, display and keys, at a scale of points to a millimetre.
struct PlayerView: View {
    let model: PlayerModel
    let space: CGSize
    var fills = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let blueprint = model.skin.blueprint
        let scale = Self.scale(blueprint, in: space, size: model.size, fills: fills)
        let device = blueprint.device(model.skin, extra: fills ? space.height / scale - blueprint.height : 0)
        // Some slide up to open their camera, which moves both halves away from the middle.
        let isOpen = model.isCameraOpen && blueprint.tray != nil, way = isOpen ? (blueprint.tray?.rise ?? 0) * scale / 2 : 0
        return ZStack(alignment: .topLeading) {
            if let back = blueprint.back(model.skin) {
                half(back, key: model.skin.key + " back", scale: scale)
                    // Once shut, nothing of it may peek out.
                    .opacity(isOpen ? 1 : 0)
                    .animation(isOpen ? nil : .linear(duration: 0.01).delay(reduceMotion ? 0 : 0.35), value: isOpen)
                    .offset(y: way)
                    .allowsHitTesting(isOpen)
                    .accessibilityHidden(!isOpen)
            }
            front(blueprint, device, scale: scale)
                // The live picture only turns up now, and has to slide along.
                .geometryGroup()
                .offset(y: -way)
        }
        .animation(reduceMotion ? nil : .spring(duration: 0.35, bounce: 0.12), value: isOpen)
        // Touch areas can reach past the case, which mustn't move it.
        .frame(width: device.size.width * scale, height: device.size.height * scale, alignment: .topLeading)
        .id("\(model.skin.id) \(fills)")
    }

    private func half(_ device: Device, key: String, scale: Double) -> some View {
        ZStack(alignment: .topLeading) {
            CaseArt(key: key, device: device, scale: scale)
            ForEach(device.parts.indices, id: \.self) { index in
                PartView(model: model, part: device.parts[index], outline: device.outline, scale: scale)
            }
        }
        .frame(width: device.size.width * scale, height: device.size.height * scale, alignment: .topLeading)
    }

    private func front(_ blueprint: Blueprint, _ device: Device, scale: Double) -> some View {
        ZStack(alignment: .topLeading) {
            CaseArt(key: model.skin.key, device: device, scale: scale)
            if let glass = device.glass {
                GlassView(model: model, firmware: blueprint.firmware, glass: glass, scale: scale)
                    .frame(width: glass.frame.width * scale, height: glass.frame.height * scale, alignment: .topLeading)
                    .clipShape(RoundedRectangle(cornerRadius: glass.corner * scale))
                    .offset(x: glass.frame.minX * scale, y: glass.frame.minY * scale)
            }
            Canvas { context, _ in Painter(scale: scale).draw(device.gloss, in: context) }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            ForEach(device.parts.indices, id: \.self) { index in
                PartView(model: model, part: device.parts[index], outline: device.outline, scale: scale)
            }
        }
        .frame(width: device.size.width * scale, height: device.size.height * scale, alignment: .topLeading)
    }

    /// The real size, on a screen with this many dots to the inch.
    @MainActor static var actualScale: Double { UIScreen.main.scale > 2.5 ? 6.04 : 6.42 }

    @MainActor static func scale(_ blueprint: Blueprint, in space: CGSize, size: PlayerModel.Size, fills: Bool) -> Double {
        if fills { return space.width / blueprint.width }
        // Straps and the like stick out, so they count.
        let largest = min((space.width - 26) / blueprint.width, (space.height - 30) / (blueprint.height + (blueprint.tray?.rise ?? 0)))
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
    let outline: Form
    let scale: Double

    var body: some View {
        let box = part.form.bounds.insetBy(dx: -part.reach, dy: -part.reach)
        Group {
            switch part.action {
            case .key(let key): KeyView(model: model, part: part, key: key, scale: scale)
            case .ring(let edges): RingView(model: model, part: part, edges: edges, scale: scale)
            case .pad(let edges, let middle): TouchPadView(model: model, part: part, edges: edges, middle: middle, scale: scale)
            case .band(let keys): BandView(model: model, part: part, keys: keys, scale: scale)
            case .slide(let slider): SliderView(model: model, part: part, slider: slider, outline: outline, scale: scale)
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

private struct KeyView: View {
    let model: PlayerModel
    let part: Device.Part
    let key: Device.Key
    let scale: Double
    /// Also goes back to false when the system takes the touch away.
    @GestureState private var isDown = false
    @State private var timer = HoldTimer()
    @State private var repeating: Task<Void, Never>?
    /// Where holding a key does something of its own, it doesn't repeat.
    private var repeats: Bool { part.repeats && model.holdLabel(key) == nil }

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
        if repeats {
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
        let mayHold = repeating == nil && timer.isRunning
        repeating = nil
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

/// A wheel seen from above: slide a finger across to turn it.
private struct BandView: View {
    let model: PlayerModel
    let part: Device.Part
    let keys: [Device.Key]
    let scale: Double
    @GestureState private var travel: Double?
    /// How far round it has come to rest, and how many clicks this turn has made.
    @State private var rest = 0.0
    @State private var last = 0.0
    @State private var clicks = 0

    var body: some View {
        let radius = part.form.bounds.width / 2 * scale
        // The top of the wheel moves with the finger.
        let turned = (travel ?? 0) / radius
        part.path(scale: scale, grown: false)
            .fill(.black.opacity(0.0001))
            .overlay { Canvas { context, size in draw(context, size, radius, rest + turned) } }
            .contentShape(part.path(scale: scale, grown: true))
            .gesture(DragGesture(minimumDistance: 0).updating($travel) { touch, travel, _ in travel = touch.translation.width })
            .onChange(of: travel) { _, now in
                guard let now else { return end() }
                last = now / radius
                turn()
            }
            .accessibilityElement()
            .accessibilityLabel(part.label)
            .accessibilityAdjustableAction { model.press(keys[$0 == .increment ? 1 : 0]) }
            .actions(keys, model)
    }

    /// Grooves across the tyre, crowding together towards its sides.
    private func draw(_ context: GraphicsContext, _ size: CGSize, _ radius: Double, _ angle: Double) {
        let reach = part.reach * scale, middle = size.width / 2
        for index in 0..<48 {
            let place = Double(index) * .pi / 24 + angle
            guard cos(place) > 0.05 else { continue }
            let x = middle + sin(place) * radius
            context.fill(Path(CGRect(x: x - 0.5, y: reach, width: 1, height: size.height - reach * 2)), with: .color(.black.opacity(0.16 * cos(place))))
        }
    }

    private func turn() {
        let degrees = last * 180 / .pi, size = keys.count > 2 ? 45.0 : 15
        let count = Int(degrees / size)
        guard count != clicks else { return }
        if keys.count > 2 {
            // A click for the song, and another for the list.
            if abs(count) > abs(clicks), abs(count) <= 2 { Haptics.shared.click() }
        } else {
            model.press(keys[count > clicks ? 1 : 0])
        }
        clicks = count
    }

    private func end() {
        if keys.count > 2, clicks != 0 { model.press(keys[(clicks > 0 ? 1 : 0) + (abs(clicks) > 1 ? 2 : 0)]) }
        rest += last
        last = 0
        clicks = 0
    }
}

/// The Hold switch: slide it one way to lock the player, and back again.
private struct SliderView: View {
    let model: PlayerModel
    let part: Device.Part
    let slider: Device.Slider
    let outline: Form
    let scale: Double
    @GestureState private var touch: DragGesture.Value?
    @State private var last: DragGesture.Value?

    var body: some View {
        let box = part.form.bounds.insetBy(dx: -part.reach, dy: -part.reach)
        let along = min(max((model.isHeld ? 1 : 0) + (touch.map { progress($0) } ?? 0), 0), 1)
        SliderArt(slider: slider, outline: outline, scale: scale, along: along)
            .frame(width: (outline.bounds.width + SliderArt.margin * 2) * scale, height: (outline.bounds.height + SliderArt.margin * 2) * scale)
            .offset(x: (outline.bounds.minX - SliderArt.margin - box.minX) * scale, y: (outline.bounds.minY - SliderArt.margin - box.minY) * scale)
            .frame(width: box.width * scale, height: box.height * scale, alignment: .topLeading)
            .animation(touch == nil ? .easeOut(duration: 0.12) : nil, value: along)
            .contentShape(part.path(scale: scale, grown: true))
            .gesture(DragGesture(minimumDistance: 0).updating($touch) { value, touch, _ in touch = value })
            .onChange(of: touch) { old, new in
                if let new { last = new }
                if old == nil { Haptics.shared.press() }
                if new == nil, let last { end(last) }
            }
            .accessibilityElement()
            .accessibilityLabel(part.label)
            .accessibilityValue(model.isHeld ? "On" : "Off")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { model.setHold(!model.isHeld) }
            .accessibilityActions { if slider.tap == .power { Button("Turn the display off or on") { model.press(.power) } } }
    }

    private func progress(_ value: DragGesture.Value) -> Double {
        let start = CGPoint(x: value.startLocation.x / scale + part.form.bounds.minX - part.reach, y: value.startLocation.y / scale + part.form.bounds.minY - part.reach)
        return slider.progress(from: start, by: CGSize(width: value.translation.width / scale, height: value.translation.height / scale))
    }

    private func end(_ value: DragGesture.Value) {
        Haptics.shared.release()
        let moved = progress(value), isTap = hypot(value.translation.width, value.translation.height) < 6
        if model.isHeld {
            if isTap || moved < -0.5 { model.setHold(false) }
        } else if let key = slider.tap, isTap || moved < -0.4 {
            // Pushed the other way, it turns the player off.
            model.press(key)
        } else if isTap || moved > 0.5 {
            model.setHold(true)
        }
    }
}

/// Moves smoothly between its two ends.
private struct SliderArt: View, Animatable {
    static let margin = 6.0
    let slider: Device.Slider
    let outline: Form
    let scale: Double
    var along: Double
    var animatableData: Double {
        get { along }
        set { along = newValue }
    }

    var body: some View {
        Canvas { context, _ in
            var context = context
            let all = outline.bounds.insetBy(dx: -Self.margin, dy: -Self.margin)
            context.translateBy(x: -all.minX * scale, y: -all.minY * scale)
            if slider.orbit == nil {
                // Only what stands out past the case shows.
                let around = Form.joined(.rect(all), outline).path.applying(CGAffineTransform(scaleX: scale, y: scale))
                context.clip(to: around, style: FillStyle(eoFill: true))
            }
            Painter(scale: scale).draw(slider.drawing(along), in: context)
        }
        .allowsHitTesting(false)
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

    var isRunning: Bool { task != nil }

    /// The finger moved, so this isn't a hold.
    func cancel() { task?.cancel() }

    /// Forgets an earlier hold.
    func reset() {
        task?.cancel()
        task = nil
        didFire = false
    }

    /// The finger lifted. Returns whether it was a hold.
    @discardableResult func end() -> Bool {
        task?.cancel()
        task = nil
        return didFire
    }
}

import CoreHaptics

/// Makes each kind of control feel like the part it imitates.
@MainActor
final class Haptics {
    static let shared = Haptics()

    var controls = Skin.Controls.wheel
    var strength = PlayerModel.HapticStrength.strong
    var keyClicks = PlayerModel.KeyClicks.off

    /// One tap of the motor. Low sharpness feels dull and heavy, high feels crisp.
    private struct Tap {
        var intensity: Float
        var sharpness: Float
        /// Length of the thump under the tap, which gives it weight.
        var body: TimeInterval = 0.02
        var delay: TimeInterval = 0
    }

    private struct Feel {
        var step: Tap
        var press: Tap
        var release: Tap
    }

    private var feel: Feel {
        switch controls {
        case .wheel, .homeWheel: // Crisp detents, and a click as the ring tilts.
            Feel(step: Tap(intensity: 0.8, sharpness: 0.7, body: 0.012), press: Tap(intensity: 1, sharpness: 0.5, body: 0.03), release: Tap(intensity: 0.75, sharpness: 0.7, body: 0.015))
        case .keysAndWheel: // A ring that really turns.
            Feel(step: Tap(intensity: 0.9, sharpness: 0.9, body: 0.012), press: Tap(intensity: 1, sharpness: 0.55, body: 0.03), release: Tap(intensity: 0.7, sharpness: 0.75, body: 0.015))
        case .pad, .strip: // Smooth plastic over a soft switch.
            Feel(step: Tap(intensity: 0.7, sharpness: 0.4, body: 0.015), press: Tap(intensity: 1, sharpness: 0.3, body: 0.035), release: Tap(intensity: 0.7, sharpness: 0.4, body: 0.02))
        case .brick: // Deep rubber-domed keys.
            Feel(step: Tap(intensity: 0.75, sharpness: 0.5, body: 0.015), press: Tap(intensity: 1, sharpness: 0.2, body: 0.05), release: Tap(intensity: 0.85, sharpness: 0.4, body: 0.025))
        case .joystick, .keypad, .crossPad: // Small clicky switches.
            Feel(step: Tap(intensity: 0.75, sharpness: 0.7, body: 0.012), press: Tap(intensity: 1, sharpness: 0.8, body: 0.025), release: Tap(intensity: 0.75, sharpness: 0.95, body: 0.012))
        case .touch: // Glass: lighter than real keys.
            Feel(step: Tap(intensity: 0.55, sharpness: 0.5, body: 0.01), press: Tap(intensity: 0.8, sharpness: 0.5, body: 0.02), release: Tap(intensity: 0.5, sharpness: 0.6, body: 0.01))
        }
    }

    private var engine: CHHapticEngine?
    private var lastStep = Date.distantPast

    /// Call whenever the app comes to the front, because the system stops the engine in the background.
    func start() {
        KeyClickPlayer.shared.prepare()
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        if engine == nil {
            engine = try? CHHapticEngine()
            engine?.playsHapticsOnly = true // Leaves the music alone.
            engine?.resetHandler = { [weak self] in
                Task { @MainActor in try? self?.engine?.start() }
            }
        }
        try? engine?.start()
    }

    func press() {
        clickSound()
        play([feel.press])
    }
    func release() { play([feel.release]) }

    /// A whole click, for taps only recognised once the finger has lifted.
    func click() {
        clickSound()
        var release = feel.release
        release.delay = 0.07
        play([feel.press, release])
    }

    func play(_ event: PlayerModel.Feel) {
        switch event {
        case .step:
            // Scroll keys already clicked when pressed; wheels and slides click per step.
            if controls != .brick, controls != .joystick, controls != .keypad, controls != .crossPad { clickSound() }
            // Spinning fast blurs the detents together, as it does on a real wheel.
            var step = feel.step
            let gap = Date().timeIntervalSince(lastStep)
            lastStep = Date()
            if gap < 0.06 { step.intensity *= 0.85 }
            play([step])
        case .edge:
            play([Tap(intensity: 1, sharpness: 0.05, body: 0.07)])
        case .problem:
            play([Tap(intensity: 1, sharpness: 0.3, body: 0.04), Tap(intensity: 1, sharpness: 0.3, body: 0.04, delay: 0.14),
                  Tap(intensity: 1, sharpness: 0.2, body: 0.08, delay: 0.28)])
        }
    }

    private func clickSound() {
        guard let volume = keyClicks.volume else { return }
        KeyClickPlayer.shared.play(controls.clickVoice, volume: volume)
    }

    private func play(_ taps: [Tap]) {
        guard let engine else { return }
        let scale: Float
        switch strength {
        case .strong: scale = 1
        case .medium: scale = 0.7
        case .light: scale = 0.45
        case .off: return
        }
        let events = taps.flatMap { tap in
            let parameters = [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: tap.intensity * scale),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: tap.sharpness),
            ]
            return [
                CHHapticEvent(eventType: .hapticTransient, parameters: parameters, relativeTime: tap.delay),
                CHHapticEvent(eventType: .hapticContinuous, parameters: parameters, relativeTime: tap.delay, duration: tap.body),
            ]
        }
        guard let pattern = try? CHHapticPattern(events: events, parameters: []) else { return }
        do {
            try engine.makePlayer(with: pattern).start(atTime: CHHapticTimeImmediate)
        } catch {
            // The system can stop the engine at any time, so wake it and try once more.
            try? engine.start()
            try? engine.makePlayer(with: pattern).start(atTime: CHHapticTimeImmediate)
        }
    }
}

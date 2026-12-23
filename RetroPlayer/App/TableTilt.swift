import CoreMotion
import SwiftUI

/// Tips the scene back as if it lay on a table, and shifts it a little as the phone moves.
struct TableTilt: ViewModifier {
    let isOn: Bool
    @State private var motion = MotionTilt()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    func body(content: Content) -> some View {
        let follows = isOn && !reduceMotion && scenePhase == .active
        content
            .rotation3DEffect(.degrees(isOn ? motion.sideways : 0), axis: (x: 0, y: 1, z: 0), perspective: 0.4)
            .rotation3DEffect(.degrees(isOn ? 22 + motion.forward : 0), axis: (x: 1, y: 0, z: 0), perspective: 0.75)
            .onChange(of: follows, initial: true) { _, follows in follows ? motion.start() : motion.stop() }
    }
}

/// Small angles, in degrees, that follow how the phone is being held.
@MainActor
@Observable
final class MotionTilt {
    private(set) var forward = 0.0
    private(set) var sideways = 0.0

    @ObservationIgnored private let manager = CMMotionManager()
    @ObservationIgnored private var resting: (x: Double, y: Double)?

    func start() {
        guard manager.isDeviceMotionAvailable, !manager.isDeviceMotionActive else { return }
        resting = nil
        manager.deviceMotionUpdateInterval = 1 / 30
        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let gravity = motion?.gravity else { return }
            MainActor.assumeIsolated { self?.update(x: gravity.x, y: gravity.y) }
        }
    }

    func stop() {
        manager.stopDeviceMotionUpdates()
        forward = 0
        sideways = 0
    }

    private func update(x: Double, y: Double) {
        // Gravity is measured against the phone, so turn it to match the picture.
        let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene
        let (across, along) = switch scene?.interfaceOrientation {
        case .landscapeRight: (-y, x)
        case .landscapeLeft: (y, -x)
        default: (x, y)
        }
        // Whatever angle the phone is held at soon becomes the new normal.
        let old = resting ?? (across, along)
        resting = (old.x + (across - old.x) * 0.02, old.y + (along - old.y) * 0.02)
        let limit = { (value: Double) in min(max(value, -5), 5) }
        let targetSideways = limit((across - old.x) * 22)
        let targetForward = limit((along - old.y) * 22)
        // Skip changes too small to see, so a still phone does no drawing.
        guard abs(targetSideways - sideways) + abs(targetForward - forward) > 0.08 else { return }
        sideways += (targetSideways - sideways) * 0.2
        forward += (targetForward - forward) * 0.2
    }
}

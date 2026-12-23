import Foundation

/// Turns a finger circling the wheel into scroll steps. Clockwise is positive.
struct WheelTracker {
    var radiansPerStep = Double.pi / 10
    private var lastAngle: Double?
    private var remainder = 0.0

    init() {}

    /// `x` and `y` are measured from the wheel's centre, with y pointing down.
    mutating func move(x: Double, y: Double) -> Int {
        let angle = atan2(y, x)
        defer { lastAngle = angle }
        guard let lastAngle else { return 0 }

        var delta = angle - lastAngle
        if delta > .pi { delta -= 2 * .pi }
        if delta < -.pi { delta += 2 * .pi }

        remainder += delta
        let steps = Int(remainder / radiansPerStep)
        remainder -= Double(steps) * radiansPerStep
        return steps
    }

    mutating func end() {
        lastAngle = nil
        remainder = 0
    }
}

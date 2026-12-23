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

/// Turns a finger sliding up or down into scroll steps. Down is positive.
struct SlideTracker {
    var pointsPerStep = 22.0
    private var lastStep = 0

    init() {}

    /// `distance` is how far the finger has moved since it touched down.
    mutating func move(distance: Double) -> Int {
        let step = Int(distance / pointsPerStep)
        defer { lastStep = step }
        return step - lastStep
    }

    mutating func end() { lastStep = 0 }
}

/// Lets a fast spin, or a key held down, skip through a long list.
struct ScrollAccelerator {
    private var recent: [(time: Date, steps: Int)] = []
    private var streak = 0

    init() {}

    /// How many rows each step should cover.
    mutating func rowsPerStep(_ steps: Int, at now: Date, isKey: Bool) -> Int {
        if let last = recent.last, now.timeIntervalSince(last.time) > 0.3 || (last.steps < 0) != (steps < 0) {
            // Pausing or turning back means the right place is near.
            recent = []
            streak = 0
        }
        streak += 1
        recent.append((now, steps))
        recent.removeAll { now.timeIntervalSince($0.time) > 0.35 }
        if isKey { return streak > 25 ? 8 : streak > 10 ? 3 : 1 }
        guard streak >= 3 else { return 1 }
        // About one and a half turns of a wheel per second is a fast spin.
        let total = recent.reduce(0) { $0 + abs($1.steps) }
        return total >= 10 ? 8 : total >= 6 ? 3 : 1
    }
}

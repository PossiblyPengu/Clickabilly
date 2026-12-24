import Foundation

/// The movement of a name that is too long for its line: it rests, slides past once, and starts again.
enum Slide {
    static let rest = 2.0
    static let pointsPerSecond = 32.0
    /// Space between the end of the name and its next copy.
    static let gap = 36.0

    /// How far left the name has moved, from 0 to its width plus the gap.
    static func offset(after seconds: TimeInterval, width: Double) -> Double {
        offset(after: seconds, width: width + gap, speed: pointsPerSecond)
    }

    /// The same for any distance and speed.
    static func offset(after seconds: TimeInterval, width distance: Double, speed: Double) -> Double {
        let time = max(seconds, 0).truncatingRemainder(dividingBy: rest + distance / speed)
        return max(time - rest, 0) * speed
    }
}

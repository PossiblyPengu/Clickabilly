import SwiftUI

/// The time and the phone's battery, because the app hides the status bar.
struct StatusView: View {
    /// Puts the time above the battery, where there is little width.
    var isStacked = false
    var size: CGFloat = 11
    var design = Font.Design.default

    var body: some View {
        TimelineView(.everyMinute) { timeline in
            let layout = isStacked ? AnyLayout(VStackLayout(alignment: .trailing, spacing: 1)) : AnyLayout(HStackLayout(spacing: 5))
            layout {
                Text(timeline.date, format: .dateTime.hour(.conversationalDefaultDigits(amPM: .omitted)).minute())
                    .monospacedDigit()
                if let battery = Self.battery() { Image(systemName: battery.symbol).accessibilityLabel(battery.label) }
            }
            .font(.system(size: size, weight: .semibold, design: design))
            .lineLimit(1)
            .fixedSize()
        }
    }

    @MainActor static func battery() -> (symbol: String, label: String)? {
        let device = UIDevice.current
        device.isBatteryMonitoringEnabled = true
        // The Simulator has no battery.
        let level = RetroPlayerApp.isScreenshot ? 0.75 : device.batteryLevel
        guard level >= 0 else { return nil }
        let label = "Battery \(Int((level * 100).rounded())) percent"
        if device.batteryState == .charging || device.batteryState == .full { return ("battery.100percent.bolt", label + ", charging") }
        let steps = [0, 25, 50, 75, 100]
        return ("battery.\(steps[min(Int((level * 4).rounded()), 4)])percent", label)
    }
}

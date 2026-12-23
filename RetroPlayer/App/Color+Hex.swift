import SwiftUI

extension Color {
    /// The same colour in dimmer light: 1 is unchanged, 0 is black.
    func shaded(_ light: Double) -> Color {
        let parts = resolve(in: EnvironmentValues())
        return Color(red: Double(parts.red) * light, green: Double(parts.green) * light, blue: Double(parts.blue) * light)
    }

    init(hex: UInt32) {
        self.init(red: Double(hex >> 16 & 0xFF) / 255,
                  green: Double(hex >> 8 & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }
}

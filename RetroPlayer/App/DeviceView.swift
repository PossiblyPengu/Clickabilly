import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(red: Double(hex >> 16 & 0xFF) / 255,
                  green: Double(hex >> 8 & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }
}

/// The whole device: its body, screen and buttons, arranged to suit the skin.
struct DeviceView: View {
    let model: PlayerModel

    var body: some View {
        let skin = model.skin
        GeometryReader { space in
            VStack(spacing: 0) {
                ScreenView(model: model)
                    .frame(height: space.size.height * (skin.layout == .wheel ? 0.46 : 0.38))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay {
                        RoundedRectangle(cornerRadius: 10)
                            .strokeBorder(Color.black.opacity(0.65), lineWidth: 3)
                    }
                    .padding(.horizontal, skin.layout == .wheel ? 18 : 34)
                    .padding(.top, 12)
                Spacer(minLength: 16)
                switch skin.layout {
                case .wheel:
                    WheelControl(model: model)
                        .frame(maxWidth: 310, maxHeight: 310)
                        .padding(.horizontal, 28)
                case .brick:
                    BrickControl(model: model)
                        .padding(.horizontal, 34)
                }
                Spacer(minLength: 16)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background {
            LinearGradient(colors: [Color(hex: skin.body), Color(hex: skin.bodyShade)],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
        }
        .animation(.easeInOut(duration: 0.25), value: skin)
        .statusBarHidden()
    }
}

import SwiftUI

/// The player lying on a table, seen from straight above.
struct DeviceView: View {
    @Bindable var model: PlayerModel
    /// Set once the drawer has been found.
    @AppStorage("knowsDrawer") private var knowsDrawer = false

    var body: some View {
        let skin = model.skin
        let fills = model.fillsScreen
        GeometryReader { space in
            ZStack {
                PlayerView(model: model, space: space.size, fills: fills)
                    .transition(.scale(scale: 0.92).combined(with: .opacity))
            }
            .frame(width: space.size.width, height: space.size.height)
        }
        .ignoresSafeArea(edges: fills ? .all : [])
        .overlay(alignment: .bottom) { words }
        .background {
            BackdropView(backdrop: model.backdrop)
                .onTapGesture { model.showsDrawer = true }
                .accessibilityElement()
                .accessibilityLabel("Players and settings")
                .accessibilityAddTraits(.isButton)
                .ignoresSafeArea()
        }
        .background {
            // Elsewhere the player has no way to show the volume, so iOS does. A limit always needs the slider.
            if model.screen.kind == .nowPlaying || skin.firmware.showsVolume || model.volumeLimit != .off { HiddenVolumeSlider().frame(width: 1, height: 1) }
        }
        .animation(.easeInOut(duration: 0.25), value: skin.key)
        .animation(.easeInOut(duration: 0.25), value: fills)
        .animation(.easeInOut(duration: 0.25), value: model.size)
        .sheet(isPresented: $model.showsDrawer) { Drawer(model: model) }
        .onChange(of: model.showsDrawer) { knowsDrawer = true }
        .onReceive(NotificationCenter.default.publisher(for: UIDevice.shaken)) { _ in model.shake() }
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
        .defersSystemGestures(on: .bottom)
    }

    /// What the player itself has no way to show.
    @ViewBuilder private var words: some View {
        let hasMenus = model.skin.blueprint.hasMenus
        let text: String? = if !hasMenus, let notice = model.notice { notice }
            else if !hasMenus, !model.isSignedIn { "Tap the table to sign in" }
            else if !hasMenus, model.playback?.track == nil { "Tap the table to put music on it" }
            else if !knowsDrawer, !model.fillsScreen, !RetroPlayerApp.isScreenshot { "Tap the table for players and settings" }
            else { nil }
        if let text {
            Text(text)
                .font(.footnote.weight(.semibold))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 14).padding(.vertical, 8)
                .background(.thinMaterial, in: Capsule())
                .padding(.horizontal, 20).padding(.bottom, 6)
                .allowsHitTesting(false)
        }
    }
}

extension UIDevice {
    static let shaken = Notification.Name("shaken")
}

extension UIWindow {
    open override func motionEnded(_ motion: UIEvent.EventSubtype, with event: UIEvent?) {
        if motion == .motionShake { NotificationCenter.default.post(name: UIDevice.shaken, object: nil) }
        super.motionEnded(motion, with: event)
    }
}

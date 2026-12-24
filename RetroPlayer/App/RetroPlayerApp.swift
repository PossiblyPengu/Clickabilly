import AVFoundation
import SwiftUI

/// Holds the phone's orientation to whichever way round the player is.
final class AppDelegate: NSObject, UIApplicationDelegate {
    private static var orientations = UIInterfaceOrientationMask.portrait

    func application(_ application: UIApplication,
                     supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask {
        Self.orientations
    }

    @MainActor static func turn(sideways: Bool) {
        orientations = sideways ? .landscape : .portrait
        for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
            scene.windows.forEach { $0.rootViewController?.setNeedsUpdateOfSupportedInterfaceOrientations() }
            scene.requestGeometryUpdate(.iOS(interfaceOrientations: orientations))
        }
    }
}

@main
struct RetroPlayerApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var model: PlayerModel
    @Environment(\.scenePhase) private var scenePhase

    /// Set by scripts/screenshots.sh, which photographs every skin in the Simulator.
    static var isScreenshot: Bool {
        #if DEBUG
        UserDefaults.standard.string(forKey: "screenshot") != nil
        #else
        false
        #endif
    }

    init() {
        let login = SpotifyLogin()
        let voice = AVSpeechSynthesizer()
        let defaults = UserDefaults.standard
        Typeface.registerFonts()
        _model = State(initialValue: PlayerModel(
            service: Self.isScreenshot ? DemoService() : login.savedService,
            skinID: UserDefaults.standard.string(forKey: "skin"),
            // Older versions only knew full screen or not.
            size: defaults.string(forKey: "size").flatMap(PlayerModel.Size.init) ?? (defaults.bool(forKey: "fullScreen") ? .full : .fitted),
            haptics: UserDefaults.standard.string(forKey: "haptics").flatMap(PlayerModel.HapticStrength.init) ?? .strong,
            stayAwake: UserDefaults.standard.bool(forKey: "stayAwake"),
            surfaceID: UserDefaults.standard.string(forKey: "surface"),
            host: .init(
                signIn: { try await login.signIn() },
                signOut: { await login.signOut() },
                openSpotify: { UIApplication.shared.open(URL(string: "spotify:")!) },
                saveSkin: { UserDefaults.standard.set($0, forKey: "skin") },
                saveSize: { UserDefaults.standard.set($0.rawValue, forKey: "size") },
                saveHaptics: {
                    UserDefaults.standard.set($0.rawValue, forKey: "haptics")
                    Haptics.shared.strength = $0
                },
                saveStayAwake: {
                    UserDefaults.standard.set($0, forKey: "stayAwake")
                    UIApplication.shared.isIdleTimerDisabled = $0
                },
                saveSurface: { UserDefaults.standard.set($0, forKey: "surface") },
                feel: { Haptics.shared.play($0) },
                phoneVolume: { Self.isScreenshot ? 0.6 : PhoneVolume.shared.level },
                setPhoneVolume: { Self.isScreenshot || PhoneVolume.shared.set($0) },
                speak: {
                    voice.stopSpeaking(at: .immediate)
                    voice.speak(AVSpeechUtterance(string: $0))
                }
            )
        ))
    }

    var body: some Scene {
        WindowGroup {
            DeviceView(model: model)
                .onChange(of: model.skin.input, initial: true) { _, input in Haptics.shared.input = input }
                .task { if Self.isScreenshot { await pose(UserDefaults.standard.string(forKey: "screenshot") ?? "") } }
                .onChange(of: model.skin.isSideways) { _, sideways in AppDelegate.turn(sideways: sideways) }
                .task(id: scenePhase) {
                    guard scenePhase == .active else { return }
                    UIApplication.shared.isIdleTimerDisabled = model.staysAwake
                    Haptics.shared.strength = model.haptics
                    Haptics.shared.start()
                    PhoneVolume.shared.start { model.phoneVolumeChanged(to: $0) }
                    AppDelegate.turn(sideways: model.skin.isSideways)
                    await model.becameActive()
                    while !Task.isCancelled {
                        try? await Task.sleep(for: .seconds(1))
                        if !Task.isCancelled { await model.tick() }
                    }
                }
        }
    }

    /// Brings up what a photograph should show.
    private func pose(_ shot: String) async {
        switch shot {
        case "home": return
        case "drawer": model.showsDrawer = true
        case "menu":
            guard let row = model.screen.rows.firstIndex(where: { $0.title == "Settings" }) else { return }
            model.select(row: row)
        case "list", "fast":
            model.open("Songs", .liked)
            try? await Task.sleep(for: .milliseconds(300))
            if shot == "list" { return model.scroll(2) }
            while !Task.isCancelled {
                for _ in 0..<12 { model.scroll(1) }
                model.scroll(-12)
                try? await Task.sleep(for: .milliseconds(500))
            }
        default:
            model.open("Songs", .liked)
            for _ in 0..<20 where model.screen.rows.count < 6 { try? await Task.sleep(for: .milliseconds(100)) }
            model.select(row: 5)
            try? await Task.sleep(for: .milliseconds(300))
            model.showNowPlaying()
            model.seek(to: 64)
            if shot == "scrub" { model.select() }
            // Keep nudging, because the volume bar hides itself.
            while shot == "volume" || shot == "scrub", !Task.isCancelled {
                model.scroll(1)
                model.scroll(shot == "scrub" ? 1 : -1)
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }
}

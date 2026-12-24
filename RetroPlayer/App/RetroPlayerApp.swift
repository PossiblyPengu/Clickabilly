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
        _model = State(initialValue: PlayerModel(
            service: Self.isScreenshot ? DemoService() : login.savedService,
            skinID: UserDefaults.standard.string(forKey: "skin"),
            fullScreen: UserDefaults.standard.bool(forKey: "fullScreen"),
            haptics: UserDefaults.standard.string(forKey: "haptics").flatMap(PlayerModel.HapticStrength.init) ?? .strong,
            keyClicks: UserDefaults.standard.string(forKey: "keyClicks").flatMap(PlayerModel.KeyClicks.init) ?? .off,
            stayAwake: UserDefaults.standard.bool(forKey: "stayAwake"),
            surfaceID: UserDefaults.standard.string(forKey: "surface"),
            backlight: UserDefaults.standard.string(forKey: "backlight").flatMap(PlayerModel.Backlight.init) ?? .off,
            volumeLimit: UserDefaults.standard.string(forKey: "volumeLimit").flatMap(PlayerModel.VolumeLimit.init) ?? .off,
            host: .init(
                signIn: { try await login.signIn() },
                signOut: { await login.signOut() },
                openSpotify: { UIApplication.shared.open(URL(string: "spotify:")!) },
                saveSkin: { UserDefaults.standard.set($0, forKey: "skin") },
                saveFullScreen: { UserDefaults.standard.set($0, forKey: "fullScreen") },
                saveHaptics: {
                    UserDefaults.standard.set($0.rawValue, forKey: "haptics")
                    Haptics.shared.strength = $0
                },
                saveKeyClicks: {
                    UserDefaults.standard.set($0.rawValue, forKey: "keyClicks")
                    Haptics.shared.keyClicks = $0
                },
                saveStayAwake: {
                    UserDefaults.standard.set($0, forKey: "stayAwake")
                    UIApplication.shared.isIdleTimerDisabled = $0
                },
                saveBacklight: { UserDefaults.standard.set($0.rawValue, forKey: "backlight") },
                saveSurface: { UserDefaults.standard.set($0, forKey: "surface") },
                saveVolumeLimit: { UserDefaults.standard.set($0.rawValue, forKey: "volumeLimit") },
                feel: { Haptics.shared.play($0) },
                phoneVolume: { Self.isScreenshot ? 0.6 : PhoneVolume.shared.level },
                setPhoneVolume: { Self.isScreenshot || PhoneVolume.shared.set($0) }
            )
        ))
    }

    var body: some Scene {
        WindowGroup {
            DeviceView(model: model)
                .onChange(of: model.skin.shape.controls, initial: true) { _, controls in Haptics.shared.controls = controls }
                .task {
                    guard Self.isScreenshot else { return }
                    if UserDefaults.standard.string(forKey: "screenshot") == "styles" {
                        model.scroll(8) // Home > Settings > Skins.
                        model.select()
                        return model.select()
                    }
                    if UserDefaults.standard.string(forKey: "screenshot") == "colours" {
                        model.scroll(8) // Home > Settings > Colour.
                        model.select()
                        model.scroll(1)
                        return model.select()
                    }
                    if UserDefaults.standard.string(forKey: "screenshot") == "surfaces" {
                        model.scroll(8) // Home > Settings > Surface.
                        model.select()
                        model.scroll(model.skin.colour == nil ? 1 : 2)
                        return model.select()
                    }
                    if UserDefaults.standard.string(forKey: "screenshot") == "fast" {
                        model.scroll(3) // Home > Liked Songs, racing through it.
                        model.select()
                        try? await Task.sleep(for: .milliseconds(250))
                        while !Task.isCancelled {
                            for _ in 0..<12 { model.scroll(1) }
                            model.scroll(-12)
                            try? await Task.sleep(for: .milliseconds(500))
                        }
                    }
                    let shot = UserDefaults.standard.string(forKey: "screenshot")
                    // Home > Playlists > first playlist > first song.
                    let presses = shot == "list" ? 2 : 3
                    for _ in 0..<presses {
                        model.select()
                        try? await Task.sleep(for: .milliseconds(250))
                    }
                    if shot == "scrub" { model.select() }
                    // Keep nudging, because the volume bar hides itself.
                    while shot == "volume" || shot == "scrub", !Task.isCancelled {
                        model.scroll(1)
                        model.scroll(shot == "scrub" ? 1 : -1)
                        try? await Task.sleep(for: .seconds(1))
                    }
                }
                .onChange(of: model.skin.shape.sideways) { _, sideways in AppDelegate.turn(sideways: sideways) }
                .task(id: scenePhase) {
                    guard scenePhase == .active else { return }
                    UIApplication.shared.isIdleTimerDisabled = model.staysAwake
                    Haptics.shared.strength = model.haptics
                    Haptics.shared.keyClicks = model.keyClicks
                    Haptics.shared.start()
                    PhoneVolume.shared.start { model.phoneVolumeChanged(to: $0) }
                    AppDelegate.turn(sideways: model.skin.shape.sideways)
                    await model.becameActive()
                    while !Task.isCancelled {
                        try? await Task.sleep(for: .seconds(1))
                        if !Task.isCancelled { await model.tick() }
                    }
                }
        }
    }
}

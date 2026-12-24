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
                    await Self.simulateScreenshot(model)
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

    /// Drives the player through the named screen or state for a screenshot.
    @MainActor
    private static func simulateScreenshot(_ model: PlayerModel) async {
        guard let shot = UserDefaults.standard.string(forKey: "screenshot") else { return }
        switch shot {
        case "home":
            return
        case "list":
            choose({ $0.action == .open("Playlists", .playlists) }, in: model)
            try? await Task.sleep(for: .milliseconds(300))
            choose(isCollection, in: model)
            try? await Task.sleep(for: .milliseconds(300))
        case "covers":
            choose({ $0.action == .covers }, in: model)
            try? await Task.sleep(for: .milliseconds(300))
        case "clock":
            choose({ $0.action == .clock }, in: model)
        case "settings":
            choose({ $0.action == .settings }, in: model)
        case "hold":
            model.setHold(true)
        case "dim":
            choose({ $0.action == .settings }, in: model)
            var attempts = 0
            while model.backlight == .off, attempts < 3 {
                choose({ $0.action == .backlight }, in: model)
                attempts += 1
            }
            model.goHome()
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(500))
                model.updateBacklight(now: Date().addingTimeInterval(60))
            }
        case "timer":
            choose({ $0.action == .settings }, in: model)
            choose({ $0.action == .sleepTimer }, in: model)
            model.goHome()
            await startFirstSong(in: model)
        case "styles":
            choose({ $0.action == .settings }, in: model)
            choose({ $0.action == .skins }, in: model)
        case "colours":
            choose({ $0.action == .settings }, in: model)
            choose({ $0.action == .colours }, in: model)
        case "surfaces":
            choose({ $0.action == .settings }, in: model)
            choose({ $0.action == .surfaces }, in: model)
        case "fast":
            choose({ $0.action == .open("Liked Songs", .liked) }, in: model)
            try? await Task.sleep(for: .milliseconds(300))
            while !Task.isCancelled {
                for _ in 0..<12 { model.scroll(1) }
                model.scroll(-12)
                try? await Task.sleep(for: .milliseconds(500))
            }
        case "volume", "scrub":
            await startFirstSong(in: model)
            if shot == "scrub" { model.select() }
            while !Task.isCancelled {
                model.scroll(1)
                model.scroll(shot == "scrub" ? 1 : -1)
                try? await Task.sleep(for: .seconds(1))
            }
        default: // playing and full
            await startFirstSong(in: model)
        }
    }

    @MainActor
    private static func startFirstSong(in model: PlayerModel) async {
        choose({ $0.action == .open("Playlists", .playlists) }, in: model)
        try? await Task.sleep(for: .milliseconds(300))
        choose(isCollection, in: model)
        try? await Task.sleep(for: .milliseconds(300))
        choose(isSong, in: model)
        try? await Task.sleep(for: .milliseconds(400))
    }

    private static func isCollection(_ row: PlayerModel.Row) -> Bool {
        if case .open(_, .collection(_)) = row.action { return true }
        return false
    }

    private static func isSong(_ row: PlayerModel.Row) -> Bool {
        if case .play(_) = row.action { return true }
        return false
    }

    @MainActor
    private static func choose(_ match: (PlayerModel.Row) -> Bool, in model: PlayerModel) {
        guard let row = model.screen.rows.firstIndex(where: match) else { return }
        model.scroll(row - model.screen.selection)
        model.select()
    }
}

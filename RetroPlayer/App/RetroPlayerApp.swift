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
            keyClicks: defaults.string(forKey: "keyClicks").flatMap(PlayerModel.KeyClicks.init) ?? .off,
            stayAwake: UserDefaults.standard.bool(forKey: "stayAwake"),
            backlight: defaults.string(forKey: "backlight").flatMap(PlayerModel.Backlight.init) ?? .off,
            volumeLimit: defaults.string(forKey: "volumeLimit").flatMap(PlayerModel.VolumeLimit.init) ?? .off,
            surfaceID: UserDefaults.standard.string(forKey: "surface"),
            host: .init(
                signIn: { try await login.signIn() },
                signOut: { await login.signOut() },
                openSpotify: { UIApplication.shared.open(URL(string: $0 ?? "spotify:")!) },
                saveSkin: { UserDefaults.standard.set($0, forKey: "skin") },
                saveSize: { UserDefaults.standard.set($0.rawValue, forKey: "size") },
                saveHaptics: {
                    UserDefaults.standard.set($0.rawValue, forKey: "haptics")
                    Haptics.shared.strength = $0
                },
                saveKeyClicks: {
                    UserDefaults.standard.set($0.rawValue, forKey: "keyClicks")
                    Haptics.shared.keyClicks = $0
                },
                saveStayAwake: { UserDefaults.standard.set($0, forKey: "stayAwake") },
                saveBacklight: { UserDefaults.standard.set($0.rawValue, forKey: "backlight") },
                saveVolumeLimit: { UserDefaults.standard.set($0.rawValue, forKey: "volumeLimit") },
                saveSurface: { UserDefaults.standard.set($0, forKey: "surface") },
                feel: { Haptics.shared.play($0) },
                phoneVolume: { Self.isScreenshot ? 0.6 : PhoneVolume.shared.level },
                setPhoneVolume: { Self.isScreenshot || PhoneVolume.shared.set($0) },
                speak: {
                    voice.stopSpeaking(at: .immediate)
                    voice.speak(AVSpeechUtterance(string: $0))
                },
                takePhoto: {
                    let photo = await PhoneCamera.shared.take()
                    if photo != nil, !Self.isScreenshot { Task { await Album.shared.ask() } }
                    return photo
                },
                dropPhoto: { Album.shared.drop($0) },
                aim: { PhoneCamera.shared.aim($0) },
                openSettings: { UIApplication.shared.open(URL(string: UIApplication.openSettingsURLString)!) }
            )
        ))
    }

    var body: some Scene {
        WindowGroup {
            DeviceView(model: model)
                .onChange(of: model.skin.input, initial: true) { _, input in Haptics.shared.input = input }
                .task {
                    if Self.isScreenshot { return await pose(UserDefaults.standard.string(forKey: "screenshot") ?? "") }
                    // Any that were left when the app last closed.
                    await Album.shared.handOver()
                }
                .onChange(of: keepsAwake) { _, awake in UIApplication.shared.isIdleTimerDisabled = awake }
                .onChange(of: model.lens) { _, lens in PhoneCamera.shared.set(lens) }
                .onChange(of: model.isCameraOpen) { _, isOpen in if !isOpen { keepPhotos() } }
                .onChange(of: scenePhase) { _, phase in if phase == .background { Task { await Album.shared.handOver() } } }
                .onChange(of: model.skin.isSideways) { _, sideways in AppDelegate.turn(sideways: sideways) }
                .task(id: scenePhase) {
                    guard scenePhase == .active else { return }
                    UIApplication.shared.isIdleTimerDisabled = keepsAwake
                    Haptics.shared.strength = model.haptics
                    Haptics.shared.keyClicks = model.keyClicks
                    Haptics.shared.start()
                    PhoneVolume.shared.start { model.phoneVolumeChanged(to: $0) }
                    AppDelegate.turn(sideways: model.skin.isSideways)
                    PhoneCamera.shared.report = { model.cameraTrouble($0) }
                    await model.becameActive()
                    while !Task.isCancelled {
                        try? await Task.sleep(for: .seconds(1))
                        if !Task.isCancelled { await model.tick() }
                    }
                }
        }
    }

    /// The sleep timer can only pause the music while the app runs, so the phone stays awake until then.
    private var keepsAwake: Bool { model.staysAwake || model.sleepTimer != .off || model.isCameraOpen }

    /// Photos go to the Photos app when the player's camera is closed.
    private func keepPhotos() {
        guard !Self.isScreenshot else { return }
        Task { if let words = await Album.shared.handOver() { model.photosWent(words) } }
    }

    /// Presses through menus, choosing any of these at each step.
    private func walk(_ titles: Set<String>) async {
        while let row = model.screen.rows.firstIndex(where: { titles.contains($0.title) }) {
            model.select(row: row)
            try? await Task.sleep(for: .milliseconds(300))
        }
    }

    /// Brings up what a photograph should show.
    private func pose(_ shot: String) async {
        switch shot {
        case "home": return
        case "drawer": model.showsDrawer = true
        case "covers":
            await walk(["Music", "Cover Flow"])
            model.scroll(3)
        case "clock": await walk(["Extras", "Clock", "Clocks", "Date & Time"])
        case "radio":
            await walk(["Extras", "FM Radio", "Radio", "FM", "Tuner", "Internet Radio", "FM RADIO", "FM Tuner", "radio"])
            // Where the stations are listed first, take the live one.
            if model.screen.kind == .stations { model.select(row: 0) }
            for _ in 0..<30 where model.playback?.deviceName == nil { try? await Task.sleep(for: .milliseconds(100)) }
        case "camera", "sheet", "photo":
            // The Palm has an icon for it as well as a key.
            model.openCamera()
            try? await Task.sleep(for: .milliseconds(400))
            if shot != "camera" {
                for _ in 0..<3 {
                    model.use(.shutter)
                    while model.camera.isBusy, !Task.isCancelled { try? await Task.sleep(for: .milliseconds(100)) }
                    try? await Task.sleep(for: .milliseconds(400))
                }
                model.use(shot == "sheet" ? .sheet : .photo(1))
            }
        case "menu", "settings":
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
            if shot == "hold" { model.setHold(true) }
            if shot == "dim" {
                model.setBacklight(.fifteen)
                while !Task.isCancelled {
                    model.updateBacklight(now: Date().addingTimeInterval(60))
                    try? await Task.sleep(for: .milliseconds(200))
                }
            }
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

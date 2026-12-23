import AudioToolbox
import SwiftUI

@main
struct RetroPlayerApp: App {
    @State private var model: PlayerModel
    @Environment(\.scenePhase) private var scenePhase

    /// Set by scripts/screenshots.sh, which photographs every skin in the Simulator.
    private static var isScreenshot: Bool {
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
            host: .init(
                signIn: { try await login.signIn() },
                signOut: { await login.signOut() },
                openSpotify: { UIApplication.shared.open(URL(string: "spotify:")!) },
                saveSkin: { UserDefaults.standard.set($0, forKey: "skin") }
            )
        ))
    }

    var body: some Scene {
        WindowGroup {
            DeviceView(model: model)
                .sensoryFeedback(.selection, trigger: model.ticks)
                .onChange(of: model.ticks) { AudioServicesPlaySystemSound(1104) }
                .task {
                    guard Self.isScreenshot else { return }
                    // Home > Playlists > first playlist > first song.
                    let presses = UserDefaults.standard.string(forKey: "screenshot") == "playing" ? 3 : 2
                    for _ in 0..<presses {
                        model.select()
                        try? await Task.sleep(for: .milliseconds(250))
                    }
                }
                .task(id: scenePhase) {
                    guard scenePhase == .active else { return }
                    await model.becameActive()
                    while !Task.isCancelled {
                        try? await Task.sleep(for: .seconds(model.pollDelay()))
                        if !Task.isCancelled { await model.refresh() }
                    }
                }
        }
    }
}

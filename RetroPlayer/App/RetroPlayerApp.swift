import AudioToolbox
import SwiftUI

@main
struct RetroPlayerApp: App {
    @State private var model: PlayerModel
    @Environment(\.scenePhase) private var scenePhase

    init() {
        let login = SpotifyLogin()
        _model = State(initialValue: PlayerModel(
            service: login.savedService,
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

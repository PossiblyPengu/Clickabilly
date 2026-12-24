import SwiftUI

/// The app's own settings. No player had these, so they stay off its display: they open by tapping the table.
struct Drawer: View {
    @Bindable var model: PlayerModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            SwiftUI.Form {
                Section {
                    NavigationLink {
                        PlayerList(model: model)
                    } label: {
                        HStack(spacing: 14) {
                            Thumbnail(skin: model.skin)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(model.skin.name).font(.headline)
                                Text(model.skin.basis).font(.subheadline).foregroundStyle(.secondary)
                            }
                        }
                    }
                    if model.skin.colour != nil { colours }
                    Picker("Size", selection: Binding { model.size } set: { model.resize($0) }) {
                        ForEach(PlayerModel.Size.allCases, id: \.self) { Text($0.rawValue) }
                    }
                } header: { Text("Player") } footer: {
                    if model.size == .full, !model.fillsScreen { Text("\(model.skin.name) keeps its own shape.") }
                }
                if !model.skin.blueprint.hasMenus, model.isSignedIn {
                    Section {
                        NavigationLink("Choose Music") { Library(model: model) { dismiss() } }
                        Button("Shuffle Liked Songs") {
                            model.shuffleSongs()
                            dismiss()
                        }
                        Toggle("Shuffle", isOn: Binding { model.shuffle } set: { _ in model.toggleShuffle() })
                        Picker("Repeat", selection: Binding { model.repeatMode } set: { model.setRepeat($0) }) {
                            ForEach(RepeatMode.allCases, id: \.self) { Text($0.rawValue) }
                        }
                    } header: { Text("Music") } footer: { Text("This player never had menus, so music is put on it from here.") }
                }
                Section {
                    Toggle("Hold", isOn: Binding { model.isHeld } set: { model.setHold($0) })
                    Picker("Sleep Timer", selection: Binding { model.sleepTimer } set: { model.setSleepTimer($0) }) {
                        ForEach(PlayerModel.SleepTimer.allCases, id: \.self) { Text($0.rawValue) }
                    }
                    Picker("Key Clicks", selection: Binding { model.keyClicks } set: { model.setKeyClicks($0) }) {
                        ForEach(PlayerModel.KeyClicks.allCases, id: \.self) { Text($0.rawValue) }
                    }
                    Picker("Backlight", selection: Binding { model.backlight } set: { model.setBacklight($0) }) {
                        ForEach(PlayerModel.Backlight.allCases, id: \.self) { Text($0 == .off ? "Always On" : $0.rawValue) }
                    }
                    Picker("Volume Limit", selection: Binding { model.volumeLimit } set: { model.setVolumeLimit($0) }) {
                        ForEach(PlayerModel.VolumeLimit.allCases, id: \.self) { Text($0.rawValue) }
                    }
                } header: { Text("Controls") } footer: {
                    if let minutes = model.sleepTimerMinutes() {
                        Text("The music pauses in \(minutes) \(minutes == 1 ? "minute" : "minutes"). Leave this app open until then: the phone stays awake.")
                    } else {
                        Text("Hold locks the keys and the screen of the player, as a Hold switch does.")
                    }
                }
                Section("Table") {
                    NavigationLink { SurfaceList(model: model) } label: { LabeledContent("Surface", value: model.surface?.name ?? "Automatic") }
                }
                Section {
                    Picker("Haptics", selection: Binding { model.haptics } set: { model.setHaptics($0) }) {
                        ForEach(PlayerModel.HapticStrength.allCases, id: \.self) { Text($0.rawValue) }
                    }
                    Toggle("Stay Awake", isOn: Binding { model.staysAwake } set: { model.setStaysAwake($0) })
                } header: { Text("Phone") } footer: { Text("Stay Awake keeps the screen on while this app is open. That uses more battery.") }
                Section("Spotify") {
                    if model.isSignedIn {
                        Button("Open Spotify") { model.host.openSpotify(nil) }
                        Button("Sign Out", role: .destructive) { model.signOut() }
                    } else {
                        Button("Sign in to Spotify") {
                            // The sign-in page can't open over this one.
                            dismiss()
                            Task {
                                try? await Task.sleep(for: .milliseconds(600))
                                model.signIn()
                            }
                        }
                        Button("Try the Demo") {
                            model.startDemo()
                            dismiss()
                        }
                    }
                }
                Section { NavigationLink("How It Works") { Help(skin: model.skin) } }
            }
            .navigationTitle("Clickabilly")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
        .presentationDetents(RetroPlayerApp.isScreenshot ? [.large] : [.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private var colours: some View {
        VStack(alignment: .leading, spacing: 8) {
            LabeledContent("Colour", value: model.skin.colour ?? "")
            ScrollView(.horizontal) {
                HStack(spacing: 12) {
                    ForEach(model.skin.colours, id: \.key) { colour in
                        Button { model.wear(colour.key) } label: {
                            Circle().fill(Color(hex: colour.swatch))
                                .overlay { Circle().strokeBorder(.primary.opacity(0.2), lineWidth: 1) }
                                .padding(4)
                                .overlay { Circle().strokeBorder(Color.accentColor, lineWidth: colour == model.skin ? 2.5 : 0) }
                                .frame(width: 42, height: 42)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(colour.colour ?? colour.name)
                        .accessibilityAddTraits(colour == model.skin ? .isSelected : [])
                    }
                }
            }
            .scrollIndicators(.hidden)
        }
    }
}

/// A small drawing of a player.
struct Thumbnail: View {
    let skin: Skin
    private let size = CGSize(width: 46, height: 56)

    var body: some View {
        let blueprint = skin.blueprint, device = blueprint.device(skin)
        let scale = min(size.width / device.size.width, size.height / device.size.height)
        CaseArt(key: skin.key, device: device, scale: scale, hasShadow: false)
            .overlay(alignment: .topLeading) {
                if let glass = device.glass {
                    // The display, with its backlight on or off.
                    Color(hex: 0x16181B).opacity(blueprint.isLCD ? 0 : 1)
                        .frame(width: glass.frame.width * scale, height: glass.frame.height * scale)
                        .offset(x: glass.frame.minX * scale, y: glass.frame.minY * scale)
                }
            }
            .frame(width: device.size.width * scale, height: device.size.height * scale)
        .frame(width: size.width, height: size.height)
        .accessibilityHidden(true)
    }
}

private struct PlayerList: View {
    let model: PlayerModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollViewReader { reader in
            List(Skin.Style.allCases, id: \.self) { style in
                Section(style.rawValue) {
                    ForEach(style.skins) { skin in
                        let isWorn = skin.id == model.skin.id
                        Button {
                            if !isWorn { model.wear(skin.id) }
                            dismiss()
                        } label: {
                            HStack(spacing: 14) {
                                Thumbnail(skin: isWorn ? model.skin : skin)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(skin.name).font(.headline)
                                    Text(skin.basis).font(.subheadline).foregroundStyle(.secondary)
                                }
                                Spacer(minLength: 0)
                                if isWorn { Image(systemName: "checkmark").foregroundStyle(.tint) }
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(isWorn ? .isSelected : [])
                        .id(skin.id)
                    }
                }
            }
            .onAppear { reader.scrollTo(model.skin.id, anchor: .center) }
        }
        .navigationTitle("Players")
    }
}

private struct SurfaceList: View {
    let model: PlayerModel

    var body: some View {
        List {
            row("Automatic", detail: "Goes with the player", backdrop: model.skin.backdrop, id: nil)
            ForEach(Surface.all) { row($0.name, backdrop: $0.backdrop, id: $0.id) }
        }
        .navigationTitle("Surface")
    }

    private func row(_ name: String, detail: String? = nil, backdrop: Skin.Backdrop, id: String?) -> some View {
        Button { model.lay(on: id) } label: {
            HStack(spacing: 14) {
                BackdropView(backdrop: backdrop).frame(width: 46, height: 46).clipShape(RoundedRectangle(cornerRadius: 9))
                VStack(alignment: .leading, spacing: 2) {
                    Text(name)
                    if let detail { Text(detail).font(.subheadline).foregroundStyle(.secondary) }
                }
                Spacer(minLength: 0)
                if model.surface?.id == id { Image(systemName: "checkmark").foregroundStyle(.tint) }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(model.surface?.id == id ? .isSelected : [])
    }
}

/// Playlists and albums, for players without a display.
private struct Library: View {
    let model: PlayerModel
    let done: () -> Void
    @State private var all: [Collection]?
    @State private var problem: String?

    var body: some View {
        List {
            ForEach([("Playlists", Collection.Kind.playlist), ("Albums", .album)], id: \.0) { title, kind in
                let items = (all ?? []).filter { $0.kind == kind }
                if !items.isEmpty {
                    Section(title) {
                        ForEach(items, id: \.uri) { item in
                            Button {
                                model.play(item)
                                done()
                            } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.title).foregroundStyle(.primary)
                                    if !item.subtitle.isEmpty { Text(item.subtitle).font(.subheadline).foregroundStyle(.secondary) }
                                }
                            }
                        }
                    }
                }
            }
        }
        .overlay {
            if let problem { ContentUnavailableView(problem, systemImage: "wifi.slash") } else if all == nil { ProgressView() } else if all?.isEmpty == true {
                ContentUnavailableView("Nothing saved yet", systemImage: "music.note.list")
            }
        }
        .navigationTitle("Choose Music")
        .task {
            do { all = try await model.library() } catch { problem = error.localizedDescription }
        }
    }
}

private struct Help: View {
    let skin: Skin
    private var blueprint: Blueprint { skin.blueprint }
    private var input: Device.Input { blueprint.input }

    var body: some View {
        List {
            Section("This Player") {
                switch input {
                case .wheel, .dial:
                    item("Go round the wheel", "Moves through lists, and changes the volume while a song shows. Spin fast to skip through long lists.")
                    item("Press the middle", "Chooses. While a song shows, the wheel then moves through the song.")
                case .pad:
                    item("Slide up and down the pad", "Moves through lists, and changes the volume while a song shows.")
                    item("Tap the pad", "Chooses. While a song shows, sliding then moves through the song.")
                case .keys:
                    item("Press the keys", "They do what they did on the real player. Hold Up or Down to run through long lists.")
                case .touch:
                    item("Touch the screen", "Everything on it works as it did, and the button below it goes home.")
                }
            }
            Section("Hold") {
                item("Hold switch", hold)
            }
            Section("Shortcuts") {
                if blueprint.hasMenus {
                    item("Hold Menu or Back", "Goes to the main menu.")
                    item("Hold Play", "Goes to Now Playing.")
                    item(input == .touch ? "Hold a song" : "Hold the middle on a song", "Adds it to the queue, after the current song.")
                } else if blueprint.shake == .shuffle {
                    item("Hold Play", "Turns shuffle on or off.")
                }
                item("Hold Next or Previous", "Winds through the song.")
                switch blueprint.shake {
                case .another: item("Shake it", "Shuffles, and plays something else.")
                case .shuffle: item("Press Play twice, then shake it", "Turns shuffle on or off, and plays something else.")
                case nil: EmptyView()
                }
            }
            if let tuner = blueprint.firmware.tuner {
                Section("Radio") {
                    item("Listen", "Open the radio in the player's menu. Spotify's DJ is live on \(Station.written(Station.dj.frequency)), and your playlists are the other stations.")
                    if blueprint.hasMenus, input != .touch {
                        item("Next and Previous", tuner.byPresets ? "Go from station to station. Hold one to search along the dial." : "Tune a step at a time. Hold one to search for the next station.")
                        if let key = tuner.keys.first(where: { $0.value == .tuning })?.key {
                            item(key == .play ? "Play" : "Press the middle", "Switches between stations and the whole dial." + (key == .play ? " Hold it for silence." : " Hold it for the main menu."))
                        }
                        if tuner.keys[.select] == .nextPreset { item("Press the middle", "Goes to the next station.") }
                    }
                    item("In between stations", "It is silent, because Spotify's songs may not be mixed with noise.")
                }
            }
            Section("Here") {
                item("Tap the table", "Opens these settings. In Full Screen, look for Clickabilly in the player's own menu.")
            }
        }
        .navigationTitle("How It Works")
    }

    /// Where the switch is, if this player has one that can be seen.
    private var hold: String {
        for part in blueprint.device(skin).parts {
            guard case .slide(let slider) = part.action else { continue }
            if slider.orbit != nil { return "Turn the ring round the keys to the padlock to lock everything, and back again to unlock it." }
            return slider.tap == .power ? "Slide the switch on the edge one way to lock everything, and the other way to turn the display off." : "Slide the switch on the edge to lock everything. Colour shows beside it while it is on."
        }
        return "Lock everything with Hold in these settings. The real one kept its switch out of sight, or had none."
    }

    private func item(_ title: String, _ detail: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.headline)
            Text(detail).foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
    }
}

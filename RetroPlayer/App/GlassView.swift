import SwiftUI

/// The display of a measured player, drawn by its own firmware.
struct GlassView: View {
    let model: PlayerModel
    let firmware: Firmware
    let glass: Device.Glass
    let scale: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date()
    @State private var since = Self.now
    @State private var isMoving = false
    /// Where Cover Flow was when it was last nudged, so it can glide from there.
    @State private var glide = (from: 0.0, start: Date.distantPast)

    /// Screenshots skip the first rest, to catch names sliding.
    private static var now: Date { Date().addingTimeInterval(RetroPlayerApp.isScreenshot ? -Slide.rest : 0) }
    private var zoom: Double { glass.frame.width * scale / glass.pixels.width }

    var body: some View {
        ZStack(alignment: .topLeading) {
            // The firmware leaves this part of the display open.
            if model.isCameraOpen, let finder = firmware.lens?.finder {
                FinderView(volumeKeysShoot: firmware.lens?.shootsWithVolume == true) { model.use(.shutter) }
                    .frame(width: finder.width * zoom, height: finder.height * zoom)
                    .offset(x: finder.minX * zoom, y: finder.minY * zoom)
                    .accessibilityHidden(true)
            }
            TimelineView(.periodic(from: start, by: isMoving ? (model.screen.kind == .covers ? 1 / 60 : 1 / 30) : 1)) { timeline in
                let show = showing(at: timeline.date), picture = firmware.picture(show)
                let covers = Artwork.shared.images(for: ([show.track?.artworkURL] + picture.drawing.images).compactMap { $0 })
                Canvas { context, _ in
                    Painter(scale: zoom, track: show.track, covers: covers, age: show.age).draw(picture.drawing, in: context)
                }
                .onChange(of: !reduceMotion && (picture.isMoving || picture.drawing.slides), initial: true) { _, moves in isMoving = moves }
                .accessibilityElement()
                .accessibilityLabel(description(show))
                .accessibilityHidden(model.skin.input == .touch && show.page != .playing && show.page != .radio)
            }
            if model.skin.input == .touch { touches }
            // With the backlight out, a plain LCD can still be read and a colour one hardly.
            Color.black.opacity(model.isDimmed ? (model.skin.blueprint.isLCD ? 0.3 : 0.66) : 0)
                .animation(.easeInOut(duration: 0.35), value: model.isDimmed)
                .allowsHitTesting(false)
            if model.isAsleep {
                Color.black.opacity(0.94)
                    .onTapGesture { model.press(.power) }
                    .accessibilityHidden(true)
            }
        }
        .onChange(of: "\(model.screen.id) \(model.screen.selection) \(model.playback?.track?.uri ?? "") \(model.dial)") { since = Self.now }
        .onChange(of: Place(screen: model.screen.id, row: model.screen.selection)) { old, new in
            glide = (old.screen == new.screen ? flow(to: old.row, at: Date()) : Double(new.row), Date())
        }
    }

    private struct Place: Equatable {
        var screen: UUID
        var row: Int
    }

    private func flow(to row: Int, at date: Date) -> Double {
        let left = 1 - min(max(date.timeIntervalSince(glide.start) / 0.38, 0), 1)
        return reduceMotion ? Double(row) : Double(row) + (glide.from - Double(row)) * left * left * left
    }

    private func showing(at date: Date) -> Showing {
        var show = model.showing(at: date)
        show.age = reduceMotion ? 0 : max(date.timeIntervalSince(since), 0)
        show.clock = date.formatted(.dateTime.hour(.conversationalDefaultDigits(amPM: .omitted)).minute())
        show.hour = Calendar.current.component(.hour, from: date)
        show.minute = Calendar.current.component(.minute, from: date)
        show.second = Calendar.current.component(.second, from: date)
        // Without movement, the blades are open or shut.
        if reduceMotion, let camera = show.camera { show.camera?.closed = camera.isBusy ? 1 : 0 }
        if show.isCovers { show.flow = flow(to: show.selection, at: date) }
        show.weekday = String(Calendar(identifier: .gregorian).shortWeekdaySymbols[Calendar.current.component(.weekday, from: date) - 1].prefix(2)).uppercased()
        show.date = "\(Calendar.current.component(.month, from: date))-\(Calendar.current.component(.day, from: date))"
        let phone = UIDevice.current
        phone.isBatteryMonitoringEnabled = true
        // The Simulator has no battery.
        show.battery = RetroPlayerApp.isScreenshot || phone.batteryLevel < 0 ? 0.75 : Double(phone.batteryLevel)
        show.isCharging = phone.batteryState == .charging || phone.batteryState == .full
        return show
    }

    /// What someone who can't see it should hear.
    private func description(_ show: Showing) -> String {
        if let notice = show.notice { return notice }
        if show.page == .playing {
            guard let track = show.track else { return "Nothing is playing" }
            return "\(track.title), \(track.artist), \(track.album). \(show.played) of \(show.total)\(show.isPlaying ? "" : ", paused")"
        }
        if show.page == .radio, let radio = show.radio {
            return "\(radio.written) megahertz. " + (radio.isSeeking ? "Searching" : "\(radio.station ?? "") \(radio.words)\(radio.isMuted ? ", silent" : "")")
        }
        if let message = show.message { return "\(show.title). \(message)" }
        guard show.rows.indices.contains(show.selection) else { return show.title }
        let row = show.rows[show.selection]
        return "\(row.title) \(row.value) \(row.detail). \(show.title), \(show.selection + 1) of \(show.rows.count)"
    }

    // MARK: Touchscreens

    /// Only changes with the player, not with every second.
    private var touches: some View {
        let picture = firmware.picture(showing(at: Date())), screen = model.screen
        return ZStack(alignment: .topLeading) {
            if firmware.pageSize != nil, screen.kind == .menu, !model.canGoBack {
                Color.clear.contentShape(Rectangle())
            }
            if let scroller = picture.scroller {
                list(scroller, count: screen.rows.count, first: screen.selection)
                    .frame(width: scroller.area.width * zoom, height: scroller.area.height * zoom)
                    .offset(x: scroller.area.minX * zoom, y: scroller.area.minY * zoom)
                    .id(screen.id)
            } else if screen.error != nil {
                Color.clear.contentShape(Rectangle()).onTapGesture { model.select() }
                    .accessibilityElement().accessibilityLabel("Try again").accessibilityAddTraits(.isButton)
            }
            Canvas { context, _ in Painter(scale: zoom).draw(picture.over, in: context) }
                .allowsHitTesting(false)
            ForEach(picture.targets.indices, id: \.self) { index in
                let target = picture.targets[index]
                TargetView(model: model, target: target, zoom: zoom)
                    .frame(width: target.area.width * zoom, height: target.area.height * zoom)
                    .offset(x: target.area.minX * zoom, y: target.area.minY * zoom)
            }
        }
        .simultaneousGesture(DragGesture(minimumDistance: 24).onEnded { touch in
            if abs(touch.translation.width) > abs(touch.translation.height) * 1.5 { model.turnPage(touch.translation.width < 0 ? 1 : -1) }
        }, including: firmware.pageSize == nil ? .subviews : .all)
    }

    private func list(_ scroller: Firmware.Scroller, count: Int, first: Int) -> some View {
        ScrollViewReader { reader in
            ScrollView {
                LazyVStack(spacing: 0) {
                    if scroller.header > 0 { Color.clear.frame(height: scroller.header * zoom) }
                    ForEach(0..<count, id: \.self) { index in
                        RowView(model: model, index: index, drawing: scroller.draw(index), zoom: zoom)
                            .frame(height: scroller.rowHeight * zoom)
                            .id(index)
                            .onAppear { model.rowAppeared(index) }
                    }
                }
            }
            .scrollIndicators(.hidden)
            .onAppear { if first > 3 { reader.scrollTo(first, anchor: .center) } }
            // Some have keys as well, which move the chosen row.
            .onChange(of: first) { _, row in withAnimation(.easeOut(duration: 0.12)) { reader.scrollTo(row) } }
        }
    }
}

/// A row that a finger can fling along with the rest, tap or hold.
private struct RowView: View {
    let model: PlayerModel
    let index: Int
    let drawing: Drawing
    let zoom: Double
    @State private var isDown = false

    var body: some View {
        let covers = Artwork.shared.images(for: drawing.images)
        let row = model.screen.rows.indices.contains(index) ? model.screen.rows[index] : nil
        Canvas { context, _ in Painter(scale: zoom, covers: covers).draw(drawing, in: context) }
            .overlay { Color(hex: 0x2F7BE0).opacity(isDown ? 0.3 : 0) }
            .contentShape(Rectangle())
            .onTapGesture {
                Haptics.shared.click()
                model.select(row: index)
            }
            .onLongPressGesture(minimumDuration: 0.55) {
                Haptics.shared.click()
                model.hold(row: index)
            } onPressingChanged: { isDown = $0 }
            .accessibilityElement()
            .accessibilityLabel([row?.title, row?.value, row?.detail].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: ", "))
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { model.select(row: index) }
            .accessibilityAction(named: "Add to queue") { model.hold(row: index) }
    }
}

/// A button or bar drawn on a touchscreen.
private struct TargetView: View {
    let model: PlayerModel
    let target: Firmware.Target
    let zoom: Double
    @GestureState private var isDown = false
    @State private var timer = HoldTimer()
    /// Where the tuner stood when a finger came down on its dial.
    @State private var dialStart: Int?

    var body: some View {
        switch target.action {
        case .dial(let span):
            Color.clear.contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 2).onChanged { touch in
                    let start = dialStart ?? model.dial
                    dialStart = start
                    model.turnDial(from: start, by: -touch.translation.width / (target.area.width * zoom) * span)
                }.onEnded { _ in dialStart = nil })
                .accessibilityElement()
                .accessibilityLabel(target.label)
                .accessibilityValue(Station.written(model.dial))
                .accessibilityAdjustableAction { model.tune($0 == .increment ? 1 : -1) }
        case .scrub, .volume, .zoom:
            Color.clear.contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 0).onChanged { touch in
                    let inset = target.inset * zoom, isUpright = target.area.height > target.area.width
                    let length = (isUpright ? target.area.height : target.area.width) * zoom
                    let share = ((isUpright ? length - touch.location.y : touch.location.x) - inset) / (length - inset * 2)
                    model.drag(target.action, to: min(max(share, 0), 1))
                })
                .accessibilityElement()
                .accessibilityLabel(target.label)
                .accessibilityAdjustableAction { change in
                    let show = model.showing(), share = target.action == .volume ? show.level : target.action == .zoom ? show.camera?.zoom ?? 0 : show.fraction
                    model.drag(target.action, to: min(max(share + (change == .increment ? 0.06 : -0.06), 0), 1))
                }
        default:
            Color.black.opacity(isDown && !isPicture ? 0.18 : 0.0001)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .contentShape(Rectangle())
                // Moving away means something else, such as turning the page.
                .gesture(DragGesture(minimumDistance: 0).updating($isDown) { touch, down, _ in
                    down = hypot(touch.translation.width, touch.translation.height) < 16
                }.onEnded { touch in
                    guard hypot(touch.translation.width, touch.translation.height) < 16, !timer.didFire else { return }
                    isPicture ? model.aim(at: CGPoint(x: touch.location.x / (target.area.width * zoom), y: touch.location.y / (target.area.height * zoom))) : act()
                })
                .onChange(of: isDown) { _, down in
                    if isPicture { return }
                    if down {
                        Haptics.shared.press()
                        if case .key(let key) = target.action, model.holdLabel(key) != nil, key != .select { timer.begin { model.hold(key) } } else { timer.reset() }
                    } else {
                        Haptics.shared.release()
                        if timer.end() { model.release() }
                    }
                }
                .accessibilityElement()
                .accessibilityLabel(target.label)
                .accessibilityAddTraits(.isButton)
                .accessibilityAction { act() }
        }
    }

    /// Where it is touched matters, and it isn't a button.
    private var isPicture: Bool { target.action == .lens(.aim) }

    private func act() {
        switch target.action {
        case .lens(let act): act == .aim ? model.aim(at: CGPoint(x: 0.5, y: 0.5)) : model.use(act)
        case .key(let key): model.press(key)
        case .row(let index): model.select(row: index)
        case .tab(let index): model.openTab(index)
        case .nowPlaying: model.tapNowPlaying()
        case .scrub, .volume, .dial, .zoom: break
        }
    }
}

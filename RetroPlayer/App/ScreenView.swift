import SwiftUI

/// What the device's display shows: a menu or Now Playing.
struct ScreenView: View {
    let model: PlayerModel
    let size: CGSize
    /// Live offset while swiping through album covers.
    @State private var coverDrag: CGFloat = 0

    /// Too short for artwork and full-height rows.
    private var isSmall: Bool { size.height < 185 }
    private var showsDevice: Bool { size.height >= (isTouch ? 460 : 235) }
    private var isTouch: Bool { model.skin.shape.controls == .touch }

    /// A touchscreen too short to stack the artwork above the song.
    private var isShortTouch: Bool { isTouch && size.height < 340 }

    /// Rows get a sleeve only on tall, wide colour displays.
    private var showsRowArt: Bool {
        model.skin.showsRowArt(displayWidth: Double(size.width), displayHeight: Double(size.height))
    }
    private var rowArtSize: CGFloat { isTouch ? 30 : 26 }

    private var text: Color { Color(hex: model.skin.display.text) }
    private var design: Font.Design { model.skin.display.monochrome ? .monospaced : .default }

    var body: some View {
        VStack(spacing: 0) {
            titleBar
            Rectangle().fill(text.opacity(0.25)).frame(height: 1)
            Group {
                if model.screen.kind == .nowPlaying { nowPlaying }
                else if model.screen.kind == .covers { covers }
                else if model.screen.kind == .clock { clock }
                else { menu }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .overlay(alignment: .bottom) { notice }
            if isTouch, model.screen.kind != .clock, model.playback?.track != nil { transport }
        }
        .foregroundStyle(text)
        .background(Color(hex: model.skin.display.back))
        .overlay {
            if model.isHeld {
                Text("HOLD")
                    .font(.system(size: isSmall ? 12 : 15, weight: .heavy, design: design))
                    .tracking(1.5)
                    .padding(.horizontal, isSmall ? 9 : 13)
                    .padding(.vertical, isSmall ? 3 : 5)
                    .foregroundStyle(Color(hex: model.skin.display.highlightText))
                    .background(Color(hex: model.skin.display.highlight), in: RoundedRectangle(cornerRadius: 4))
                    .overlay {
                        RoundedRectangle(cornerRadius: 4)
                            .strokeBorder(Color(hex: model.skin.display.highlightText).opacity(0.3), lineWidth: 1)
                    }
                    .allowsHitTesting(false)
                    .accessibilityLabel("Hold on")
            }
        }
    }

    @ViewBuilder private var notice: some View {
        if let notice = model.notice {
            Text(notice)
                .font(.system(size: isSmall ? 11 : 13, weight: .medium, design: design))
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(isSmall ? 5 : 8)
                .foregroundStyle(Color(hex: model.skin.display.highlightText))
                .background(Color(hex: model.skin.display.highlight))
        }
    }

    @ViewBuilder private var titleBar: some View {
        if isTouch {
            Text(model.screen.title)
                .lineLimit(1)
                .font(.system(size: 18, weight: .bold))
                .padding(.horizontal, 64)
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .overlay(alignment: .trailing) {
                    StatusView(isStacked: true).foregroundStyle(text.opacity(0.75)).padding(.trailing, 10)
                }
                .overlay(alignment: .leading) {
                    if model.canGoBack {
                        HoldButton(action: { model.back() }, hold: { model.goHome() }, holdLabel: "Home") {
                            Image(systemName: "chevron.left").font(.system(size: 17, weight: .bold)).frame(width: 52, height: 44)
                                .contentShape(Rectangle())
                        }
                        .accessibilityLabel("Back")
                    }
                }
                .background { LinearGradient(colors: [text.opacity(0.06), text.opacity(0.2)], startPoint: .top, endPoint: .bottom) }
        } else {
            HStack {
                Image(systemName: model.playback?.isPlaying == true ? "play.fill" : "pause.fill")
                    .opacity(model.playback?.track == nil ? 0 : 1)
                Image(systemName: "shuffle").opacity(model.shuffle ? 1 : 0)
                Image(systemName: model.repeatMode == .one ? "repeat.1" : "repeat")
                    .opacity(model.repeatMode == .off ? 0 : 1)
                    .accessibilityLabel(model.repeatMode == .one ? "Repeat one" : "Repeat all")
                    .accessibilityHidden(model.repeatMode == .off)
                Spacer(minLength: 4)
                Text(model.screen.title).lineLimit(1).minimumScaleFactor(0.7).layoutPriority(1)
                Spacer(minLength: 4)
                if size.width >= 215 {
                    StatusView(size: isSmall ? 10 : 12, design: design)
                }
            }
            .font(.system(size: isSmall ? 12 : 14, weight: .semibold, design: design))
            .padding(.horizontal, 10)
            .padding(.vertical, isSmall ? 4 : 7)
        }
    }

    /// On-screen playback buttons, for players without physical ones.
    private var transport: some View {
        HStack {
            transportButton("backward.end.fill", "Previous track") { model.previous() }
            transportButton(model.playback?.isPlaying == true ? "pause.fill" : "play.fill", "Play or pause",
                            hold: { model.showNowPlaying() }) { model.playPause() }
            transportButton("forward.end.fill", "Next track") { model.next() }
        }
        .frame(height: 54)
        .background { LinearGradient(colors: [text.opacity(0.2), text.opacity(0.06)], startPoint: .top, endPoint: .bottom) }
    }

    private func transportButton(_ symbol: String, _ label: String, hold: (() -> Void)? = nil,
                                 action: @escaping () -> Void) -> some View {
        HoldButton(action: action, hold: hold, holdLabel: "Now Playing") {
            Image(systemName: symbol).font(.system(size: 22)).frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
        }
        .accessibilityLabel(label)
    }

    // MARK: Covers

    @ViewBuilder private var covers: some View {
        let screen = model.screen
        if let error = screen.error {
            message("\(error)\n\(isTouch ? "Tap" : "Press select") to retry.")
                .onTapGesture { model.select() }
        } else if screen.rows.isEmpty {
            message(screen.isLoading ? "Loading…" : "Nothing here yet")
        } else {
            coverCarousel(screen)
        }
    }

    private func coverCarousel(_ screen: PlayerModel.Screen) -> some View {
        let selection = min(max(screen.selection, 0), screen.rows.count - 1)
        let selected = screen.rows[selection]
        let verticalPad: CGFloat = isSmall ? 4 : 10
        let gap: CGFloat = isSmall ? 2 : 8
        let labelHeight: CGFloat = isSmall ? 32 : 46
        let visible = max(0, selection - 2)...min(screen.rows.count - 1, selection + 2)

        return GeometryReader { space in
            let width = space.size.width
            let height = space.size.height
            let cover = max(min(width * 0.58, height - verticalPad * 2 - gap - labelHeight), 16)
            let spacing = cover * 0.88

            VStack(spacing: gap) {
                ZStack {
                    ForEach(visible, id: \.self) { index in
                        let offset = index - selection
                        let distance = abs(offset)
                        coverArt(screen.rows[index], size: cover)
                            .scaleEffect(distance == 0 ? 1 : distance == 1 ? 0.76 : 0.58)
                            .opacity(distance == 0 ? 1 : distance == 1 ? 0.58 : 0.25)
                            .onTapGesture {
                                if index == selection {
                                    Haptics.shared.click()
                                    model.select()
                                }
                            }
                            .position(x: width / 2 + CGFloat(offset) * spacing + coverDrag * 0.7, y: cover / 2)
                            .zIndex(distance == 0 ? 2 : 1)
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: cover)
                .clipped()

                VStack(spacing: 1) {
                    SlidingText(text: selected.title,
                                font: .system(size: isSmall ? 13 : 17, weight: .bold, design: design))
                    if !selected.detail.isEmpty {
                        SlidingText(text: selected.detail,
                                    font: .system(size: isSmall ? 11 : 13, design: design))
                            .opacity(0.75)
                    }
                }
                .frame(height: labelHeight, alignment: .top)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 10)
            }
            .padding(.vertical, verticalPad)
            .frame(width: width, height: height)
            .contentShape(Rectangle())
            .simultaneousGesture(coverSwipe)
            .animation(.spring(response: 0.32, dampingFraction: 0.86), value: screen.selection)
            .onAppear { model.rowAppeared(selection) }
            .onChange(of: screen.selection) { _, row in model.rowAppeared(row) }
            .onDisappear { coverDrag = 0 }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Album covers")
        .accessibilityValue(selected.detail.isEmpty ? selected.title : "\(selected.title), \(selected.detail)")
        .accessibilityHint("Swipe up or down to change album, then activate to open it")
        .accessibilityAdjustableAction { direction in model.adjust(more: direction == .increment) }
        .accessibilityAction { model.select() }
    }

    private var coverSwipe: some Gesture {
        DragGesture(minimumDistance: 12)
            .onChanged { value in
                guard abs(value.translation.width) > abs(value.translation.height) else { return }
                coverDrag = value.translation.width * 0.7
            }
            .onEnded { value in
                let dx = value.translation.width
                let horizontal = abs(dx) > abs(value.translation.height)
                let flick = value.predictedEndTranslation.width
                withAnimation(.spring(response: 0.3, dampingFraction: 0.86)) { coverDrag = 0 }
                guard horizontal else { return }
                let movement = abs(flick) > abs(dx) ? flick : dx
                if movement < -36 { model.scroll(1) } else if movement > 36 { model.scroll(-1) }
            }
    }

    private func coverArt(_ row: PlayerModel.Row, size: CGFloat) -> some View {
        let corner = min(max(size * 0.045, 4), 10)
        let shape = RoundedRectangle(cornerRadius: corner, style: .continuous)
        let monochrome = model.skin.display.monochrome
        let artwork = Group {
            if let url = row.artworkURL {
                AsyncImage(url: url) { image in
                    image.resizable()
                        .scaledToFill()
                        .grayscale(monochrome ? 1 : 0)
                        .colorMultiply(monochrome ? Color(hex: model.skin.display.back) : .white)
                } placeholder: {
                    coverPlaceholder(size: size)
                }
            } else {
                coverPlaceholder(size: size)
            }
        }
        return artwork
            .frame(width: size, height: size)
            .clipShape(shape)
            .overlay { shape.strokeBorder(text.opacity(0.22), lineWidth: 1) }
            .shadow(color: .black.opacity(0.35), radius: 5, x: 0, y: 3)
    }

    private func coverPlaceholder(size: CGFloat, ink: Color? = nil) -> some View {
        let colour = ink ?? text
        return ZStack {
            Rectangle().fill(colour.opacity(0.12))
            Image(systemName: "opticaldisc")
                .font(.system(size: max(size * 0.36, 11), weight: .light))
                .foregroundStyle(colour.opacity(0.45))
        }
        .frame(width: size, height: size)
    }

    // MARK: Clock

    private var clock: some View {
        TimelineView(.periodic(from: .now, by: 1)) { timeline in
            let time = timeline.date.formatted(.dateTime.hour(.conversationalDefaultDigits(amPM: .omitted)).minute())
            let weekday = timeline.date.formatted(.dateTime.weekday(.wide))
            let date = timeline.date.formatted(date: .long, time: .omitted)
            let battery = StatusView.battery()

            GeometryReader { space in
                let width = space.size.width
                let height = space.size.height
                let hero = max(min(width * 0.27, height * 0.40), 18)
                let small = max(min(width * 0.055, height * 0.10), 9)
                let corner = max(min(width, height) * 0.035, 8)

                VStack(spacing: max(hero * 0.04, 2)) {
                    Text(time)
                        .font(.system(size: hero, weight: .bold, design: design))
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.55)
                    Text(weekday)
                        .font(.system(size: small * 1.08, weight: .semibold, design: design))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text(date)
                        .font(.system(size: small, design: design))
                        .opacity(0.75)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                .padding(.horizontal, corner * 1.8)
                .frame(width: width, height: height)
                .overlay(alignment: .topTrailing) {
                    if let battery {
                        Image(systemName: battery.symbol)
                            .font(.system(size: max(small * 0.95, 10), weight: .semibold))
                            .opacity(0.8)
                            .padding(.top, max(corner * 0.6, 4))
                            .padding(.trailing, corner)
                    }
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Clock")
            .accessibilityValue(
                "\(time), \(weekday), \(date)" + (battery.map { ", \($0.label)" } ?? "")
            )
        }
    }

    // MARK: Menu

    @ViewBuilder private var menu: some View {
        let screen = model.screen
        if let error = screen.error {
            message("\(error)\n\(isTouch ? "Tap" : "Press select") to retry.")
                .onTapGesture { model.select() }
        } else if screen.rows.isEmpty {
            message(screen.isLoading ? "Loading…" : "Nothing here yet")
        } else {
            ScrollViewReader { scroller in
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(screen.rows.indices, id: \.self) { index in
                            row(screen.rows[index], selected: index == screen.selection && !isTouch)
                                .id(index)
                                .onTapGesture {
                                    Haptics.shared.click()
                                    model.select(row: index)
                                }
                                .onLongPressGesture {
                                    Haptics.shared.click()
                                    model.hold(row: index)
                                }
                                .onAppear { model.rowAppeared(index) }
                        }
                    }
                }
                .scrollIndicators(.hidden)
                .onAppear { scroller.scrollTo(screen.selection, anchor: .center) }
                .onChange(of: screen.selection) { _, selection in scroller.scrollTo(selection) }
            }
            .overlay(alignment: .trailing) {
                if let place = model.shownPlace {
                    Text("\(place)")
                        .font(.system(size: isSmall ? 26 : 40, weight: .bold, design: design)).monospacedDigit()
                        .padding(.horizontal, isSmall ? 12 : 20).padding(.vertical, isSmall ? 4 : 10)
                        .foregroundStyle(Color(hex: model.skin.display.back))
                        .background(text.opacity(0.88), in: RoundedRectangle(cornerRadius: 10))
                        .padding(.trailing, 10)
                        .accessibilityHidden(true)
                }
            }
            .id(screen.id)
        }
    }

    private func message(_ words: String) -> some View {
        Text(words)
            .font(.system(size: 15, design: design))
            .multilineTextAlignment(.center)
            .padding()
    }

    private func row(_ row: PlayerModel.Row, selected: Bool) -> some View {
        HStack(spacing: 9) {
            if showsRowArt, isMedia(row) {
                rowArt(row, size: rowArtSize, selected: selected)
            }
            if let swatch = row.swatch, !model.skin.display.monochrome {
                Circle().fill(Color(hex: swatch))
                    .overlay { Circle().strokeBorder((selected ? Color(hex: model.skin.display.highlightText) : text).opacity(0.5), lineWidth: 1) }
                    .frame(width: isSmall ? 13 : 18, height: isSmall ? 13 : 18)
            }
            VStack(alignment: .leading, spacing: 1) {
                let font = Font.system(size: isSmall ? 14 : 17, weight: .semibold, design: design)
                if selected { SlidingText(text: row.title, font: font) } else { Text(row.title).font(font) }
                if !row.detail.isEmpty, !isSmall {
                    Text(row.detail).font(.system(size: 12, design: design)).opacity(0.75)
                }
            }
            .lineLimit(1)
            Spacer(minLength: 8)
            if case .play(let track) = row.action, let current = model.playback?.track, track.isSame(as: current) {
                Image(systemName: "speaker.wave.2.fill").font(.system(size: 12)).accessibilityLabel("Now playing")
            }
            if row.opensScreen { Image(systemName: "chevron.right").font(.system(size: 12, weight: .bold)) }
        }
        .padding(.horizontal, 12)
        .frame(minHeight: isSmall ? 28 : isTouch ? 48 : 42)
        .foregroundStyle(selected ? Color(hex: model.skin.display.highlightText) : text)
        .background(selected ? Color(hex: model.skin.display.highlight) : Color.clear)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
    }

    /// Albums, playlists and songs can show a sleeve; menu rows cannot.
    private func isMedia(_ row: PlayerModel.Row) -> Bool {
        switch row.action {
        case .play(_), .open(_, .collection(_)): return true
        default: return false
        }
    }

    private func rowArt(_ row: PlayerModel.Row, size: CGFloat, selected: Bool) -> some View {
        let ink = selected ? Color(hex: model.skin.display.highlightText) : text
        let shape = RoundedRectangle(cornerRadius: 4, style: .continuous)
        let art = Group {
            if let url = row.artworkURL {
                AsyncImage(url: url) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    coverPlaceholder(size: size, ink: ink)
                }
            } else {
                coverPlaceholder(size: size, ink: ink)
            }
        }
        return art
            .frame(width: size, height: size)
            .clipShape(shape)
            .overlay { shape.strokeBorder(ink.opacity(0.22), lineWidth: 1) }
            .accessibilityHidden(true)
    }

    // MARK: Now Playing

    @ViewBuilder private var nowPlaying: some View {
        if let playback = model.playback, let track = playback.track {
            VStack(spacing: isSmall ? 6 : 14) {
                if isTouch, !isShortTouch {
                    // Leaves room for the title, a two-line song name, the progress bar and the playback buttons.
                    artwork(track, size: min(size.width * 0.72, size.height * 0.42, size.height - (showsDevice ? 292 : 264)))
                    details(track).multilineTextAlignment(.center)
                } else {
                    HStack(spacing: 14) {
                        if !isSmall {
                            // Touchscreens also need room for the taller title and the playback buttons.
                            let used: CGFloat = isShortTouch ? 172 : showsDevice ? 136 : 108
                            artwork(track, size: max(min(size.width * 0.36, size.height - used), 0))
                        }
                        details(track)
                        Spacer(minLength: 0)
                    }
                }
                if let volume = model.shownVolume {
                    volumeBar(volume)
                } else {
                    TimelineView(.periodic(from: .now, by: 1)) { timeline in
                        progress(playback.progress(at: timeline.date), of: track.duration, at: timeline.date)
                    }
                }
                if let device = playback.deviceName, showsDevice {
                    Text("On \(device)").font(.system(size: 11, design: design)).opacity(0.7).lineLimit(1)
                }
            }
            .padding(isSmall ? 8 : 14)
        } else {
            VStack(spacing: 6) {
                message("Nothing is playing")
                if model.sleepTimer != .off {
                    TimelineView(.periodic(from: .now, by: 1)) { timeline in
                        if let minutes = model.sleepTimerMinutes(at: timeline.date) {
                            sleepTimerLabel(minutes)
                        }
                    }
                }
            }
        }
    }

    private func details(_ track: Track) -> some View {
        VStack(alignment: isTouch && !isShortTouch ? .center : .leading, spacing: isSmall ? 1 : 4) {
            SlidingText(text: track.title, font: .system(size: isSmall ? 14 : 17, weight: .bold, design: design))
            SlidingText(text: track.artist, font: .system(size: isSmall ? 12 : 14, design: design))
            SlidingText(text: track.album, font: .system(size: isSmall ? 11 : 13, design: design)).opacity(0.75)
        }
    }

    private func artwork(_ track: Track, size: CGFloat) -> some View {
        let tint = model.skin.display.monochrome ? Color(hex: model.skin.display.back) : .white
        return AsyncImage(url: track.artworkURL) { image in
            image.resizable().scaledToFit()
                .grayscale(model.skin.display.monochrome ? 1 : 0)
                .colorMultiply(tint)
        } placeholder: {
            ZStack {
                Rectangle().fill(text.opacity(0.12))
                Image(systemName: "music.note").font(.system(size: size * 0.35))
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    /// Takes the place of the progress bar, at the same height.
    private func volumeBar(_ level: Double) -> some View {
        VStack(spacing: 4) {
            GeometryReader { space in
                ZStack(alignment: .leading) {
                    Rectangle().fill(text.opacity(0.18))
                    Rectangle().fill(Color(hex: model.skin.display.highlight)).frame(width: space.size.width * level)
                }
            }
            .frame(height: isSmall ? 6 : 9)
            HStack {
                Image(systemName: "speaker.fill")
                Spacer()
                if model.sleepTimer != .off {
                    TimelineView(.periodic(from: .now, by: 1)) { timeline in
                        if let minutes = model.sleepTimerMinutes(at: timeline.date) {
                            sleepTimerLabel(minutes)
                        } else {
                            Text("Volume")
                        }
                    }
                } else {
                    Text("Volume")
                }
                Spacer()
                Image(systemName: "speaker.wave.3.fill")
            }
            .font(.system(size: 12, design: design))
            .frame(height: 15)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Volume")
        .accessibilityValue(level.formatted(.percent.precision(.fractionLength(0))))
    }

    private func progress(_ elapsed: TimeInterval, of duration: TimeInterval, at now: Date) -> some View {
        VStack(spacing: 4) {
            GeometryReader { space in
                ZStack(alignment: .leading) {
                    Rectangle().fill(text.opacity(0.18))
                    Rectangle()
                        .fill(Color(hex: model.skin.display.highlight))
                        .frame(width: space.size.width * (duration > 0 ? elapsed / duration : 0))
                    if model.isScrubbing {
                        // A handle shows that scrolling now moves through the song.
                        Rectangle().fill(text).frame(width: 9, height: 9).rotationEffect(.degrees(45))
                            .scaleEffect(1.5)
                            .offset(x: space.size.width * (duration > 0 ? elapsed / duration : 0) - 4.5)
                    }
                }
            }
            .frame(height: isSmall ? 6 : 9)
            .contentShape(Rectangle().inset(by: -14))
            .gesture(DragGesture(minimumDistance: 0).onChanged { touch in
                guard isTouch else { return }
                model.seek(to: duration * touch.location.x / max(size.width - 28, 1))
            })
            HStack(spacing: 6) {
                Text(clock(elapsed))
                Spacer(minLength: 4)
                if let minutes = model.sleepTimerMinutes(at: now) {
                    sleepTimerLabel(minutes)
                }
                Spacer(minLength: 4)
                Text("-" + clock(duration - elapsed))
            }
            .font(.system(size: 12, design: .monospaced))
            .frame(height: 15)
        }
    }

    private func sleepTimerLabel(_ minutes: Int) -> some View {
        Text("Sleep \(minutes)m")
            .font(.system(size: 11, weight: .semibold, design: design))
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .accessibilityLabel("Sleep timer: \(minutes) minutes left")
    }

    private func clock(_ seconds: TimeInterval) -> String {
        let whole = max(0, Int(seconds))
        return String(format: "%d:%02d", whole / 60, whole % 60)
    }
}

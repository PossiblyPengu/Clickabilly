import SwiftUI

/// What the device's display shows: a menu or Now Playing.
struct ScreenView: View {
    let model: PlayerModel
    let size: CGSize

    /// Too short for artwork and full-height rows.
    private var isSmall: Bool { size.height < 185 }
    private var showsDevice: Bool { size.height >= (isTouch ? 460 : 235) }
    private var isTouch: Bool { model.skin.shape.controls == .touch }

    /// A touchscreen too short to stack the artwork above the song.
    private var isShortTouch: Bool { isTouch && size.height < 340 }

    private var text: Color { Color(hex: model.skin.display.text) }
    private var design: Font.Design { model.skin.display.monochrome ? .monospaced : .default }

    var body: some View {
        VStack(spacing: 0) {
            titleBar
            Rectangle().fill(text.opacity(0.25)).frame(height: 1)
            Group {
                if model.screen.kind == .nowPlaying { nowPlaying } else { menu }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .overlay(alignment: .bottom) { notice }
            if isTouch, model.playback?.track != nil { transport }
        }
        .foregroundStyle(text)
        .background(Color(hex: model.skin.display.back))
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
                Image(systemName: "shuffle").opacity(model.playback?.shuffle == true ? 1 : 0)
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
        HStack {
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
                        progress(playback.progress(at: timeline.date), of: track.duration)
                    }
                }
                if let device = playback.deviceName, showsDevice {
                    Text("On \(device)").font(.system(size: 11, design: design)).opacity(0.7).lineLimit(1)
                }
            }
            .padding(isSmall ? 8 : 14)
        } else {
            message("Nothing is playing")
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
                Text("Volume")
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

    private func progress(_ elapsed: TimeInterval, of duration: TimeInterval) -> some View {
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
            HStack {
                Text(clock(elapsed))
                Spacer()
                Text("-" + clock(duration - elapsed))
            }
            .font(.system(size: 12, design: .monospaced))
            .frame(height: 15)
        }
    }

    private func clock(_ seconds: TimeInterval) -> String {
        let whole = max(0, Int(seconds))
        return String(format: "%d:%02d", whole / 60, whole % 60)
    }
}

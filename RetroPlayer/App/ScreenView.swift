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
    private var accent: Color { Color(hex: model.skin.display.accent ?? model.skin.display.highlight) }
    private var style: Skin.Display.Style { model.skin.display.style }
    private var design: Font.Design {
        switch style {
        case .char, .line, .virtual: .monospaced
        default: model.skin.display.monochrome ? .monospaced : .default
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            if style == .ios { iosStatus }
            titleBar
            Rectangle().fill(text.opacity(style == .metro || style == .twist ? 0.15 : 0.25)).frame(height: 1)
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

    /// iOS-style status bar along the top of touch players.
    private var iosStatus: some View {
        TimelineView(.periodic(from: .now, by: 30)) { timeline in
            HStack {
                Text(timeline.date.formatted(.dateTime.hour(.defaultDigits(amPM: .omitted)).minute()))
                    .font(.system(size: isSmall ? 9 : 11, weight: .semibold))
                Spacer(minLength: 0)
                if let battery = StatusView.battery() {
                    Image(systemName: battery.symbol)
                        .font(.system(size: isSmall ? 10 : 12, weight: .semibold))
                }
            }
            .padding(.horizontal, 10)
            .frame(height: isSmall ? 15 : 19)
            .background(Color(hex: model.skin.display.back).opacity(0.9))
            .accessibilityHidden(true)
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
        if style == .metro {
            metroTitleBar
        } else if style == .ios {
            iosTitleBar
        } else if style == .sansa || style == .tiles {
            sansaTitleBar
        } else if style == .twist {
            twistTitleBar
        } else if style == .char || style == .line || style == .virtual || style == .dual {
            compactTitleBar
        } else if isTouch {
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

    /// Zune HD: white back circle, thin type and underline tabs on black.
    private var metroTitleBar: some View {
        HStack(spacing: 8) {
            if model.canGoBack {
                Button { model.back() } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: isSmall ? 10 : 12, weight: .semibold))
                        .frame(width: isSmall ? 20 : 26, height: isSmall ? 20 : 26)
                        .overlay { Circle().strokeBorder(text, lineWidth: 1.5) }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Back")
            }
            Text(model.screen.title)
                .font(.system(size: isSmall ? 14 : 19, weight: .light))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Spacer(minLength: 4)
            if size.width >= 180 {
                StatusView(size: isSmall ? 10 : 12, design: design)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, isSmall ? 5 : 8)
    }

    /// iPod touch / nano: iOS-style navigation bar with a blue back button.
    private var iosTitleBar: some View {
        HStack(spacing: 6) {
            if model.canGoBack {
                HoldButton(action: { model.back() }, hold: { model.goHome() }, holdLabel: "Home") {
                    HStack(spacing: 2) {
                        Image(systemName: "chevron.left").font(.system(size: 16, weight: .semibold))
                        Text("Back").font(.system(size: 13, weight: .medium))
                    }
                    .foregroundStyle(Color(hex: 0x2E8BE6))
                    .frame(minWidth: 54, minHeight: isSmall ? 28 : 36, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .accessibilityLabel("Back")
            } else {
                Color.clear.frame(width: 44, height: 1)
            }
            Spacer(minLength: 0)
            Text(model.screen.title)
                .font(.system(size: isSmall ? 14 : 17, weight: .semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Spacer(minLength: 0)
            Color.clear.frame(width: 44, height: 1)
        }
        .padding(.horizontal, 8)
        .frame(height: isSmall ? 30 : 42)
        .background { LinearGradient(colors: [text.opacity(0.06), text.opacity(0.2)], startPoint: .top, endPoint: .bottom) }
    }

    /// Sansa colour firmware: glossy blue header bar.
    private var sansaTitleBar: some View {
        HStack(spacing: 8) {
            if model.playback?.track != nil {
                Image(systemName: model.playback?.isPlaying == true ? "play.fill" : "pause.fill")
            }
            if model.shuffle { Image(systemName: "shuffle") }
            if model.repeatMode != .off { Image(systemName: model.repeatMode == .one ? "repeat.1" : "repeat") }
            Spacer(minLength: 4)
            Text(model.screen.title).lineLimit(1).minimumScaleFactor(0.7).layoutPriority(1)
            Spacer(minLength: 4)
            if size.width >= 200 {
                StatusView(size: isSmall ? 10 : 12, design: design)
            }
        }
        .font(.system(size: isSmall ? 12 : 14, weight: .semibold, design: design))
        .foregroundStyle(Color(hex: model.skin.display.highlightText))
        .padding(.horizontal, 10)
        .padding(.vertical, isSmall ? 4 : 7)
        .background {
            LinearGradient(colors: [Color(hex: model.skin.display.highlight),
                                    Color(hex: model.skin.display.accent ?? model.skin.display.highlight).opacity(0.7)],
                           startPoint: .top, endPoint: .bottom)
        }
    }

    /// Zune 30/4: lowercase white title on black.
    private var twistTitleBar: some View {
        HStack(spacing: 8) {
            Text(model.screen.kind == .menu ? model.screen.title.lowercased() : model.screen.title)
                .font(.system(size: isSmall ? 13 : 16, weight: .semibold, design: design))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Spacer(minLength: 4)
            if size.width >= 190 {
                StatusView(size: isSmall ? 10 : 12, design: design)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, isSmall ? 5 : 8)
    }

    /// Character, one-line and virtual displays: a bare status line in monospaced type.
    private var compactTitleBar: some View {
        HStack(spacing: 6) {
            Text(model.screen.title.uppercased())
                .font(.system(size: isSmall ? 11 : 13, weight: .bold, design: .monospaced))
                .lineLimit(1)
                .minimumScaleFactor(0.65)
            Spacer(minLength: 4)
            if size.width >= 160 {
                StatusView(size: isSmall ? 9 : 11, design: .monospaced)
            }
        }
        .foregroundStyle(style == .dual ? accent : text)
        .padding(.horizontal, 8)
        .padding(.vertical, isSmall ? 3 : 5)
        .background(style == .dual ? Color.clear : Color(hex: model.skin.display.back).opacity(0.6))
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
        } else if style == .split, screen.kind == .menu {
            splitMenu(screen)
        } else if style == .tiles, screen.kind == .menu {
            tileMenu(screen)
        } else {
            scrollMenu(screen)
        }
    }

    private func scrollMenu(_ screen: PlayerModel.Screen) -> some View {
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

    /// iPod 2007–2008 menus: list on the left, sleeve preview on the right.
    private func splitMenu(_ screen: PlayerModel.Screen) -> some View {
        let selected = screen.rows.indices.contains(screen.selection) ? screen.rows[screen.selection] : nil
        let preview = max(min(size.width * 0.25, size.height * 0.42), 18)
        return HStack(spacing: 0) {
            ScrollViewReader { scroller in
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(screen.rows.indices, id: \.self) { index in
                            row(screen.rows[index], selected: index == screen.selection)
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
            .frame(width: size.width * 0.52)
            Rectangle().fill(text.opacity(0.18)).frame(width: 1)
            VStack(spacing: 6) {
                if let selected {
                    if let url = selected.artworkURL {
                        AsyncImage(url: url) { image in
                            image.resizable().scaledToFit()
                        } placeholder: {
                            coverPlaceholder(size: preview)
                        }
                        .frame(width: preview, height: preview)
                    } else {
                        coverPlaceholder(size: preview)
                    }
                    Text(selected.title)
                        .font(.system(size: isSmall ? 10 : 12, weight: .semibold))
                        .lineLimit(2)
                        .multilineTextAlignment(.center)
                    if !selected.detail.isEmpty {
                        Text(selected.detail)
                            .font(.system(size: isSmall ? 9 : 10))
                            .opacity(0.7)
                            .lineLimit(2)
                            .multilineTextAlignment(.center)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(6)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .accessibilityHidden(true)
        }
        .id(screen.id)
    }

    /// Sansa Fuze+ home menu: horizontally scrolling tiles.
    private func tileMenu(_ screen: PlayerModel.Screen) -> some View {
        let tileW = max(min(size.width * 0.31, 104), 50)
        let tileH = max(min(size.height * 0.7, 130), 48)
        return ScrollViewReader { scroller in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(screen.rows.indices, id: \.self) { index in
                        let item = screen.rows[index]
                        let selected = index == screen.selection
                        VStack(spacing: 4) {
                            Image(systemName: tileSymbol(item.action))
                                .font(.system(size: isSmall ? 17 : 23, weight: .semibold))
                            Text(item.title)
                                .font(.system(size: isSmall ? 10 : 12, weight: .semibold))
                                .lineLimit(2)
                                .minimumScaleFactor(0.7)
                                .multilineTextAlignment(.center)
                        }
                        .foregroundStyle(selected ? Color(hex: model.skin.display.highlightText) : text)
                        .frame(width: tileW, height: tileH)
                        .background {
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(selected ? Color(hex: model.skin.display.highlight) : Color.white.opacity(0.09))
                        }
                        .overlay {
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(accent.opacity(selected ? 0.9 : 0.25), lineWidth: 1)
                        }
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
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
            }
            .onAppear { scroller.scrollTo(screen.selection, anchor: .center) }
            .onChange(of: screen.selection) { _, selection in
                withAnimation(.easeOut(duration: 0.18)) { scroller.scrollTo(selection, anchor: .center) }
            }
        }
        .id(screen.id)
    }

    private func tileSymbol(_ action: PlayerModel.Action) -> String {
        switch action {
        case .open(_, .playlists): "music.note.list"
        case .open(_, .albums): "square.stack"
        case .open(_, .liked): "heart"
        case .open(_, .collection(_)): "music.note"
        case .covers: "photo.on.rectangle"
        case .clock: "clock"
        case .settings: "gearshape"
        case .skins: "paintpalette"
        case .nowPlaying: "play.circle"
        case .style(_), .skin(_), .colour(_), .colours, .surface(_), .surfaces: "square.grid.2x2"
        default: "circle"
        }
    }

    private func message(_ words: String) -> some View {
        Text(words)
            .font(.system(size: 15, design: design))
            .multilineTextAlignment(.center)
            .padding()
    }

    private func rowInk(_ selected: Bool) -> Color {
        switch style {
        case .twist: selected ? text : text.opacity(0.55)
        case .metro: selected ? text : text.opacity(0.72)
        default: selected ? Color(hex: model.skin.display.highlightText) : text
        }
    }

    private func rowFill(_ selected: Bool) -> Color {
        if style == .twist || style == .metro { return .clear }
        return selected ? Color(hex: model.skin.display.highlight) : .clear
    }

    private func row(_ row: PlayerModel.Row, selected: Bool) -> some View {
        let compact = style == .char || style == .line || style == .virtual
        let lower = style == .twist && model.screen.kind == .menu
        let sizeOfFont: CGFloat = style == .metro ? (isSmall ? 14 : 19) : compact ? (isSmall ? 13 : 16) : (isSmall ? 14 : 17)
        let weight: Font.Weight = style == .twist ? (selected ? .bold : .medium) : style == .metro ? (selected ? .semibold : .regular) : .semibold
        let font = Font.system(size: sizeOfFont, weight: weight, design: design)
        return HStack(spacing: 9) {
            if showsRowArt, isMedia(row) {
                rowArt(row, size: rowArtSize, selected: selected)
            }
            if let swatch = row.swatch, !model.skin.display.monochrome {
                Circle().fill(Color(hex: swatch))
                    .overlay { Circle().strokeBorder(rowInk(selected).opacity(0.5), lineWidth: 1) }
                    .frame(width: isSmall ? 13 : 18, height: isSmall ? 13 : 18)
            }
            VStack(alignment: .leading, spacing: 1) {
                let title = lower ? row.title.lowercased() : row.title
                if selected { SlidingText(text: title, font: font) } else { Text(title).font(font) }
                if !row.detail.isEmpty, !isSmall, !compact {
                    Text(row.detail).font(.system(size: 12, design: design)).opacity(0.75)
                }
            }
            .lineLimit(1)
            Spacer(minLength: 8)
            if case .play(let track) = row.action, let current = model.playback?.track, track.isSame(as: current) {
                Image(systemName: "speaker.wave.2.fill").font(.system(size: 12)).accessibilityLabel("Now playing")
            }
            if row.opensScreen, style != .metro, style != .twist {
                Image(systemName: "chevron.right").font(.system(size: 12, weight: .bold))
            }
        }
        .padding(.horizontal, 12)
        .frame(minHeight: compact ? (isSmall ? 24 : 30) : (isSmall ? 28 : isTouch ? 48 : 42))
        .foregroundStyle(rowInk(selected))
        .background(rowFill(selected))
        .overlay(alignment: .leading) {
            if style == .twist, selected {
                Rectangle().fill(accent).frame(width: 3)
            }
        }
        .overlay(alignment: .bottom) {
            if style == .metro {
                Rectangle().fill(text.opacity(0.18)).frame(height: 1)
            } else if style == .twist, selected {
                Rectangle().fill(accent).frame(height: 2)
            }
        }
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

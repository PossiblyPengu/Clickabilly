import SwiftUI

/// What the device's display shows: a menu or Now Playing.
struct ScreenView: View {
    let model: PlayerModel

    private var text: Color { Color(hex: model.skin.screenText) }
    private var design: Font.Design { model.skin.monochrome ? .monospaced : .default }

    var body: some View {
        VStack(spacing: 0) {
            titleBar
            Rectangle().fill(text.opacity(0.25)).frame(height: 1)
            Group {
                if model.screen.kind == .nowPlaying { nowPlaying } else { menu }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            if let notice = model.notice {
                Text(notice)
                    .font(.system(size: 13, weight: .medium, design: design))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(8)
                    .foregroundStyle(Color(hex: model.skin.highlightText))
                    .background(Color(hex: model.skin.highlight))
            }
        }
        .foregroundStyle(text)
        .background(Color(hex: model.skin.screen))
    }

    private var titleBar: some View {
        HStack {
            Image(systemName: model.playback?.isPlaying == true ? "play.fill" : "pause.fill")
                .opacity(model.playback?.track == nil ? 0 : 1)
            Spacer()
            Text(model.screen.title).lineLimit(1)
            Spacer()
            Image(systemName: "shuffle").opacity(model.playback?.shuffle == true ? 1 : 0)
        }
        .font(.system(size: 14, weight: .semibold, design: design))
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
    }

    // MARK: Menu

    @ViewBuilder private var menu: some View {
        let screen = model.screen
        if let error = screen.error {
            message("\(error)\nPress select to retry.")
        } else if screen.rows.isEmpty {
            message(screen.isLoading ? "Loading…" : "Nothing here yet")
        } else {
            ScrollViewReader { scroller in
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(screen.rows.indices, id: \.self) { index in
                            row(screen.rows[index], selected: index == screen.selection)
                                .id(index)
                                .onTapGesture { model.select(row: index) }
                        }
                    }
                }
                .scrollIndicators(.hidden)
                .onAppear { scroller.scrollTo(screen.selection, anchor: .center) }
                .onChange(of: screen.selection) { _, selection in scroller.scrollTo(selection) }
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
            VStack(alignment: .leading, spacing: 1) {
                Text(row.title).font(.system(size: 17, weight: .semibold, design: design))
                if !row.detail.isEmpty {
                    Text(row.detail).font(.system(size: 12, design: design)).opacity(0.75)
                }
            }
            .lineLimit(1)
            Spacer(minLength: 8)
            if row.opensScreen { Image(systemName: "chevron.right").font(.system(size: 12, weight: .bold)) }
        }
        .padding(.horizontal, 12)
        .frame(minHeight: 42)
        .foregroundStyle(selected ? Color(hex: model.skin.highlightText) : text)
        .background(selected ? Color(hex: model.skin.highlight) : Color.clear)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
    }

    // MARK: Now Playing

    @ViewBuilder private var nowPlaying: some View {
        if let playback = model.playback, let track = playback.track {
            VStack(spacing: 14) {
                HStack(spacing: 14) {
                    artwork(track)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(track.title).font(.system(size: 18, weight: .bold, design: design)).lineLimit(3)
                        Text(track.artist).font(.system(size: 14, design: design)).lineLimit(2)
                        Text(track.album).font(.system(size: 13, design: design)).lineLimit(2).opacity(0.7)
                    }
                    Spacer(minLength: 0)
                }
                TimelineView(.periodic(from: .now, by: 1)) { timeline in
                    progress(playback.progress(at: timeline.date), of: track.duration)
                }
                if let device = playback.deviceName {
                    Text("On \(device)").font(.system(size: 11, design: design)).opacity(0.7)
                }
            }
            .padding(14)
        } else {
            message("Nothing is playing")
        }
    }

    private func artwork(_ track: Track) -> some View {
        AsyncImage(url: track.artworkURL) { image in
            image.resizable().scaledToFit()
        } placeholder: {
            ZStack {
                Rectangle().fill(text.opacity(0.12))
                Image(systemName: "music.note").font(.largeTitle)
            }
        }
        .frame(width: 120, height: 120)
        .accessibilityHidden(true)
    }

    private func progress(_ elapsed: TimeInterval, of duration: TimeInterval) -> some View {
        VStack(spacing: 4) {
            GeometryReader { space in
                ZStack(alignment: .leading) {
                    Rectangle().fill(text.opacity(0.18))
                    Rectangle()
                        .fill(Color(hex: model.skin.highlight))
                        .frame(width: space.size.width * (duration > 0 ? elapsed / duration : 0))
                }
            }
            .frame(height: 9)
            HStack {
                Text(clock(elapsed))
                Spacer()
                Text("-" + clock(duration - elapsed))
            }
            .font(.system(size: 12, design: .monospaced))
        }
    }

    private func clock(_ seconds: TimeInterval) -> String {
        let whole = max(0, Int(seconds))
        return String(format: "%d:%02d", whole / 60, whole % 60)
    }
}

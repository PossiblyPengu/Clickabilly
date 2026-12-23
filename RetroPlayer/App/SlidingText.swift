import SwiftUI

/// One line of text that slides sideways if it doesn't fit.
struct SlidingText: View {
    let text: String
    let font: Font
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var fullWidth: CGFloat = 0
    @State private var width: CGFloat = 0
    @State private var start = Self.now

    /// Screenshots skip the first rest, to catch it moving.
    private static var now: Date { Date().addingTimeInterval(RetroPlayerApp.isScreenshot ? -Slide.rest : 0) }

    var body: some View {
        let slides = !reduceMotion && fullWidth > width + 1
        // This copy sets the size, and is the one to see when it fits.
        Text(text).font(font).lineLimit(1)
            .opacity(slides ? 0 : 1)
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
            .background {
                Text(text).font(font).lineLimit(1).fixedSize().hidden()
                    .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { fullWidth = $0 }
            }
            .overlay(alignment: .leading) {
                if slides {
                    TimelineView(.animation(minimumInterval: 1 / 30)) { timeline in
                        HStack(spacing: Slide.gap) {
                            Text(text)
                            Text(text)
                        }
                        .font(font).lineLimit(1).fixedSize()
                        .offset(x: -Slide.offset(after: timeline.date.timeIntervalSince(start), width: fullWidth))
                    }
                    .frame(width: width, alignment: .leading)
                }
            }
            .clipped()
            .onChange(of: text) { start = Self.now }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(text)
    }
}

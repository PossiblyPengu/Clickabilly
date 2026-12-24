import CoreText
import SwiftUI

extension Color {
    init(_ tint: Tint) { self = Color(hex: tint.hex).opacity(tint.alpha) }
}

extension Form {
    var path: Path {
        switch self {
        case .rect(let rect): return Path(rect)
        case .round(let rect, let radius): return Path(roundedRect: rect, cornerRadius: radius, style: .circular)
        case .oval(let rect): return Path(ellipseIn: rect)
        case .path(let segments):
            var path = Path()
            for segment in segments {
                switch segment {
                case .move(let point): path.move(to: point)
                case .line(let point): path.addLine(to: point)
                case .curve(let a, let b, let end): path.addCurve(to: end, control1: a, control2: b)
                case .close: path.closeSubpath()
                }
            }
            return path
        }
    }
}

extension Ink {
    private static func gradient(_ stops: [Stop]) -> Gradient { Gradient(stops: stops.map { .init(color: Color($0.tint), location: $0.place) }) }

    var shading: GraphicsContext.Shading {
        switch self {
        case .flat(let tint): .color(Color(tint))
        case .linear(let stops, let start, let end): .linearGradient(Self.gradient(stops), startPoint: start, endPoint: end)
        case .radial(let stops, let centre, let radius): .radialGradient(Self.gradient(stops), center: centre, startRadius: 0, endRadius: radius)
        case .conic(let stops, let centre): .conicGradient(Self.gradient(stops), center: centre)
        }
    }
}

extension Typeface {
    private var name: String {
        switch face {
        case .helvetica: "Helvetica"
        case .helveticaBold: "Helvetica-Bold"
        case .neue: "HelveticaNeue"
        case .neueLight: "HelveticaNeue-Light"
        case .neueMedium: "HelveticaNeue-Medium"
        case .neueBold: "HelveticaNeue-Bold"
        case .humanist: "ClickSans-Semibold"
        case .round: "ClickRound-Regular"
        case .roundLight: "ClickRound-Light"
        case .roundBold: "ClickRound-Semibold"
        }
    }

    func font(scale: Double) -> Font { .custom(name, fixedSize: size * scale) }

    func width(of words: String) -> Double {
        let font = UIFont(name: name, size: size) ?? .systemFont(ofSize: size)
        return (words as NSString).size(withAttributes: [.font: font]).width
    }

    /// Call once at launch.
    static func registerFonts() {
        for file in ["ClickSans-Semibold", "ClickRound-Regular", "ClickRound-Light", "ClickRound-Semibold"] {
            if let url = Bundle.main.url(forResource: file, withExtension: "ttf") { CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil) }
        }
        PixelFont.outside = { PixelFont.Glyph(drawing: $0, height: $1) }
    }
}

extension PixelFont.Glyph {
    /// Squeezes a letter of the phone's own fonts into a few dots.
    init?(drawing letter: Character, height: Int) {
        let font = UIFont.systemFont(ofSize: Double(height) * 0.92, weight: .medium)
        let words = NSAttributedString(string: String(letter), attributes: [.font: font])
        let width = min(max(Int(words.size().width.rounded(.up)), 1), 15)
        guard let context = CGContext(data: nil, width: 16, height: height, bitsPerComponent: 8, bytesPerRow: 16, space: CGColorSpaceCreateDeviceGray(),
                                      bitmapInfo: CGImageAlphaInfo.none.rawValue) else { return nil }
        context.setAllowsFontSmoothing(false)
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: String(letter), attributes: [.font: font, .foregroundColor: UIColor.white]))
        context.textPosition = CGPoint(x: 0, y: Double(height) * 0.16)
        CTLineDraw(line, context)
        guard let data = context.data?.assumingMemoryBound(to: UInt8.self) else { return nil }
        self.init(width: width + 1, rows: (0..<height).map { row in
            (0..<width).reduce(UInt16(0)) { data[row * 16 + $1] > 105 ? $0 | 0x8000 >> UInt16($1) : $0 }
        })
    }
}

extension Pixels {
    /// One dot per pixel, to be blown up without smoothing.
    var image: Image? {
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        runs { x, y, length, tint in
            let parts = [16, 8, 0].map { UInt8(Double(tint.hex >> UInt32($0) & 0xFF) * tint.alpha) } + [UInt8(tint.alpha * 255)]
            for dot in 0..<length { for part in 0..<4 { bytes[(y * width + x + dot) * 4 + part] = parts[part] } }
        }
        guard let data = CGDataProvider(data: Data(bytes) as CFData),
              let image = CGImage(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue), provider: data, decode: nil,
                                  shouldInterpolate: false, intent: .defaultIntent) else { return nil }
        return Image(decorative: image, scale: 1).interpolation(.none)
    }
}

/// Draws a Drawing. scripts/preview does the same without a Mac.
struct Painter {
    /// Points for each unit of the drawing.
    var scale: Double
    var track: Track?
    /// Covers that have loaded.
    var covers: [URL: Image] = [:]
    /// How long the screen has looked as it does, for names that slide.
    var age: TimeInterval = 0

    func draw(_ drawing: Drawing, in context: GraphicsContext) {
        var context = context
        context.scaleBy(x: scale, y: scale)
        draw(drawing.steps, in: context)
    }

    private func draw(_ steps: [Drawing.Step], in context: GraphicsContext) {
        for step in steps {
            switch step {
            case .fill(let form, let ink):
                context.fill(form.path, with: ink.shading, style: FillStyle(eoFill: true))
            case .stroke(let form, let ink, let width):
                context.stroke(form.path, with: ink.shading, lineWidth: width)
            case .text(let words, let box, let type, let tint, let side, let overflow):
                write(words, box, type, tint, side, overflow, in: context)
            case .cover(let rect, let lean):
                cover(track?.artworkURL.flatMap { covers[$0] }, rect, lean: lean, name: track?.album ?? "", in: context)
            case .image(let url, let rect, let lean, let name):
                cover(url.flatMap { covers[$0] }, rect, lean: lean, name: name, in: context)
            case .pixels(let pixels, let rect):
                if let image = pixels.image { context.draw(image, in: rect) }
            case .group(let inner, let clip, let alpha, let blur):
                var outer = context
                if let clip { outer.clip(to: clip.path, style: FillStyle(eoFill: true)) }
                guard alpha < 1 || blur > 0 else {
                    draw(inner, in: outer)
                    continue
                }
                outer.opacity *= alpha
                outer.drawLayer { layer in
                    if blur > 0 { layer.addFilter(.blur(radius: blur)) }
                    layer.drawLayer { draw(inner, in: $0) }
                }
            case .turned(let inner, let degrees, let about, let x, let y):
                var turned = context
                turned.translateBy(x: about.x, y: about.y)
                turned.rotate(by: .degrees(degrees))
                turned.scaleBy(x: x, y: y)
                turned.translateBy(x: -about.x, y: -about.y)
                draw(inner, in: turned)
            }
        }
    }

    private func write(_ words: String, _ box: CGRect, _ type: Typeface, _ tint: Tint, _ side: Drawing.Side, _ overflow: Drawing.Overflow, in context: GraphicsContext) {
        // Measured at its real size, because sizes are rounded to whole pixels.
        var context = context
        context.translateBy(x: box.minX, y: box.minY)
        context.scaleBy(x: 1 / scale, y: 1 / scale)
        let area = CGRect(x: 0, y: 0, width: box.width * scale, height: box.height * scale)
        let anyWidth = CGSize(width: CGFloat.infinity, height: .infinity)
        func resolve(_ words: String) -> GraphicsContext.ResolvedText { context.resolve(Text(verbatim: words).font(type.font(scale: scale)).foregroundStyle(Color(tint))) }
        func place(_ text: GraphicsContext.ResolvedText, _ size: CGSize, y: Double) {
            let width = min(size.width, area.width), x = side == .leading ? 0 : side == .centre ? (area.width - width) / 2 : area.width - width
            context.draw(text, in: CGRect(x: x, y: y, width: width, height: size.height))
        }
        if overflow == .wrap {
            var lines: [String] = []
            for paragraph in words.split(separator: "\n") {
                var line = ""
                for word in paragraph.split(separator: " ") {
                    let longer = line.isEmpty ? String(word) : line + " " + word
                    if !line.isEmpty, resolve(longer).measure(in: anyWidth).width > area.width {
                        lines.append(line)
                        line = String(word)
                    } else { line = longer }
                }
                lines.append(line)
            }
            let height = type.size * scale * 1.2
            for (index, line) in lines.enumerated() {
                let text = resolve(line), size = text.measure(in: anyWidth)
                place(text, size, y: area.midY + (Double(index) - Double(lines.count) / 2) * height + (height - size.height) / 2)
            }
            return
        }
        let text = resolve(words), size = text.measure(in: anyWidth), y = area.midY - size.height / 2
        guard overflow == .slide, size.width > area.width + 1 else { return place(text, size, y: y) }
        context.clip(to: Path(area.insetBy(dx: 0, dy: -area.height)))
        let distance = size.width + Slide.gap, offset = Slide.offset(after: age, width: distance, speed: Slide.pointsPerSecond)
        for x in [-offset, distance - offset] { context.draw(text, in: CGRect(x: x, y: y, width: size.width, height: size.height)) }
    }

    private func cover(_ image: Image?, _ rect: CGRect, lean: Double, name: String, in context: GraphicsContext) {
        guard lean != 0 else {
            var context = context
            context.clip(to: Path(rect))
            if let image { return context.draw(image, in: rect) }
            var plain = Drawing()
            plain.plainCover(rect, for: name)
            return draw(plain.steps, in: context)
        }
        // Upright slices, each a little shorter than its neighbour.
        let slices = max(Int(rect.width * scale / 2), 1), width = rect.width / Double(slices)
        for index in 0..<slices {
            let along = (Double(index) + 0.5) / Double(slices), shrink = lean > 0 ? lean * along : -lean * (1 - along)
            let whole = CGRect(x: rect.minX, y: rect.minY + rect.height * shrink / 2, width: rect.width, height: rect.height * (1 - shrink))
            var slice = context
            slice.clip(to: Path(CGRect(x: rect.minX + Double(index) * width, y: whole.minY, width: index == slices - 1 ? width : width * 1.5, height: whole.height)))
            cover(image, whole, lean: 0, name: name, in: slice)
        }
    }
}

extension Drawing {
    /// Whether any name is too long for its line, so it has to slide.
    var slides: Bool { Self.slides(steps) }

    private static func slides(_ steps: [Step]) -> Bool {
        steps.contains {
            switch $0 {
            case .text(let words, let box, let type, _, _, .slide): type.width(of: words) > box.width
            case .group(let inner, _, _, _), .turned(let inner, _, _, _, _): slides(inner)
            default: false
            }
        }
    }

    /// Addresses of the covers in it, apart from the current song's.
    var images: [URL] {
        steps.flatMap { step -> [URL] in
            switch step {
            case .image(let url, _, _, _): url.map { [$0] } ?? []
            case .group(let inner, _, _, _), .turned(let inner, _, _, _, _): Drawing(steps: inner).images
            default: []
            }
        }
    }
}

/// Covers by address, loaded when first asked for.
@MainActor
@Observable
final class Artwork {
    static let shared = Artwork()
    private var images: [URL: Image] = [:]
    @ObservationIgnored private var order: [URL] = []
    @ObservationIgnored private var asked: [URL: Date] = [:]

    /// The ones that are ready. The rest start loading, and views that asked are drawn again when they arrive.
    func images(for urls: [URL]) -> [URL: Image] {
        var ready: [URL: Image] = [:]
        for url in urls { if let image = images[url] { ready[url] = image } else { load(url) } }
        return ready
    }

    private func load(_ url: URL) {
        if let last = asked[url], Date().timeIntervalSince(last) < 15 { return }
        asked[url] = Date()
        Task {
            guard let (data, _) = try? await URLSession.shared.data(from: url), let picture = UIImage(data: data) else { return }
            // Covers are square, but photos aren't.
            let share = 640 / max(picture.size.width, picture.size.height, 1)
            guard let small = await picture.byPreparingThumbnail(ofSize: CGSize(width: picture.size.width * share, height: picture.size.height * share)) else { return }
            keep(small, for: url)
        }
    }

    func keep(_ image: UIImage, for url: URL) {
        if images.updateValue(Image(uiImage: image), forKey: url) == nil { order.append(url) }
        guard order.count > 60 else { return }
        let old = order.removeFirst()
        images[old] = nil
        asked[old] = nil
    }
}

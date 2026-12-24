import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

/// A player's built-in camera: what its display showed, and what its pictures were like.
struct Lens {
    struct Size: Hashable, Sendable {
        var width: Int
        var height: Int
        init(_ width: Int, _ height: Int) {
            self.width = width
            self.height = height
        }
        var written: String { "\(width) x \(height)" }
        /// About what such a file weighed.
        var bytes: Int { width * height * 3 / 20 }
        var isUpright: Bool { height > width }
    }

    /// One that was taken. Where it is, is a small copy for the player's own display.
    struct Photo: Hashable, Sendable {
        var url: URL
        var isUpright: Bool
        init(_ url: URL, isUpright: Bool) {
            self.url = url
            self.isUpright = isUpright
        }
    }

    /// How a camera saw the world. Everything runs from 0 to 1 unless it says otherwise.
    struct Eye: Hashable, Sendable {
        /// What it could take, best first. Upright ones are taller than they are wide.
        var sizes: [Size]
        /// How fine a detail it could make out, against what its size could hold.
        var detail: Double
        var grain: Double
        /// 1 is as it was.
        var colour: Double
        var contrast: Double
        /// Below 0 it is bluish, above it yellowish.
        var warmth: Double
        /// How dark the corners got.
        var shading: Double
        /// Pictures a second on the display.
        var rate: Double
        /// How little the file was squeezed.
        var quality: Double
        /// Shades of each colour that the display could show, if that was few enough to see.
        var shades: Int?
    }

    enum Flash: String, CaseIterable, Sendable { case auto = "Auto", on = "On", off = "Off" }

    /// What is on the display.
    enum View: Equatable, Sendable { case finder, sheet, photo(Int), options }

    /// What a touch on the display can do.
    enum Act: Equatable, Sendable {
        case shutter, flip, flash, finder, sheet, photo(Int), options, done, next, previous, trash, size, stamp, review, grid
        /// Sets the light by the place that is touched.
        case aim
        /// Something this app can't do, with what to say about it.
        case tell(String)
    }

    /// How the phone's camera has to be set to stand in for it.
    struct Setting: Equatable, Sendable {
        var eye: Eye
        var isFront = false
        var size: Size
        /// Nil if it had no flash.
        var flash: Flash?
        /// What the live picture is made of, in dots of the player's display.
        var finder = CGSize(width: 320, height: 240)
        /// Writes the date on the pictures.
        var stamp = false
        /// How far it is zoomed in, from 0 to 1.
        var zoom = 0.0
        /// 1 is as it is without.
        var magnification: Double { 1 + zoom * 4 }

        /// The part of what the phone's camera sees that this one would have, in shares of it. Its display may show less than its pictures hold.
        func area(in frame: CGSize, onDisplay: Bool) -> CGRect {
            func cut(_ size: (Double, Double), _ shape: Double) -> (Double, Double) { size.0 / size.1 > shape ? (size.1 * shape, size.1) : (size.0, size.0 / shape) }
            let whole = (Double(frame.width), Double(frame.height)), shape = Double(size.width) / Double(size.height)
            // Some take their pictures lying down when they are held that way.
            let isTurned = !onDisplay && size.isUpright && whole.0 > whole.1
            var part = cut(whole, isTurned ? 1 / shape : shape)
            if onDisplay { part = cut(part, finder.width / finder.height) }
            let w = part.0 / whole.0 / magnification, h = part.1 / whole.1 / magnification
            return CGRect((1 - w) / 2, (1 - h) / 2, w, h)
        }
    }

    var rear: Eye
    var front: Eye?
    var hasFlash = false
    /// Where the live picture goes, in pixels of the display.
    var finder: CGRect
    /// How many dots its display had to each of those.
    var dots = 2.0
    /// Bytes for pictures.
    var memory = 7_000_000_000
    /// The display lists the pictures of this session, and goes back to them from each one.
    var hasSheet = false
    /// Volume up takes a picture.
    var shootsWithVolume = false
    var screen: (Showing) -> Firmware.Picture

    func eye(front isFront: Bool) -> Eye { isFront ? front ?? rear : rear }
}

/// What the camera is doing.
struct CameraState: Equatable {
    var view = Lens.View.finder
    var isFront = false
    var flash = Lens.Flash.auto
    /// Which of its sizes was chosen.
    var size = 0
    var stamp = false
    /// Asks about each picture before the next.
    var review = false
    var grid = false
    var zoom = 0.0
    /// Pictures since it was opened, oldest first.
    var photos: [Lens.Photo] = []
    /// The one pointed at in the list.
    var chosen = 0
    /// Where the light is measured, as shares of the picture, and until when that shows.
    var spot: CGPoint?
    var spotUntil = Date.distantPast
    /// When the shutter was last pressed.
    var shotAt = Date.distantPast
    /// A picture is on its way.
    var isBusy = false
    /// What keeps it from showing anything.
    var trouble: String?
}

extension Showing {
    struct Camera: Equatable, Sendable {
        var view = Lens.View.finder
        var isFront = false
        var canFlip = false
        var flash = Lens.Flash.auto
        var size = Lens.Size(640, 480)
        var stamp = false
        var review = false
        var grid = false
        var photos: [Lens.Photo] = []
        var chosen = 0
        /// How many more there is room for.
        var left = 0
        var spot: CGPoint?
        /// How far the blades of the shutter are closed.
        var closed = 0.0
        var trouble: String?
        var zoom = 0.0
        /// A picture is being kept.
        var isBusy = false
        /// Has to be drawn again soon.
        var isMoving = false
    }
}

extension Drawing {
    /// A camera's own lens: a black barrel in steps, and coated glass with a window mirrored in it.
    mutating func lens(_ x: Double, _ y: Double, _ r: Double) {
        let all = Form.circle(x, y, r), glass = Form.circle(x, y, r * 0.64)
        fill(all, .down(all.bounds, 0x34373C, 0x0A0B0D))
        stroke(.circle(x, y, r * 0.97), .slant(all.bounds, .white(0.42), .black(0.7), .white(0.2)), r * 0.06)
        fill(.circle(x, y, r * 0.86), .radial(Ink.even([0x050506, 0x17181B]), CGPoint(x: x, y: y), r * 0.86))
        stroke(.circle(x, y, r * 0.76), .slant(all.bounds, .black(0.8), .white(0.3)), r * 0.035)
        fill(glass, .radial(Ink.stops([(0, 0x7FA9D2), (0.3, 0x355D8C), (0.68, 0x142743), (1, 0x04070D)]), CGPoint(x: x + r * 0.1, y: y + r * 0.14), r * 0.66))
        group(clip: glass) { d in
            // The coating shines violet on one side, and the pupil stays dark.
            let coat = CGPoint(x: x + r * 0.28, y: y + r * 0.34)
            d.fill(.circle(coat.x, coat.y, r * 0.42), .radial(Ink.even([Tint(0xB48BE8, 0.6), Tint(0x7A4FC0, 0)]), coat, r * 0.42))
            d.fill(.circle(x, y, r * 0.22), .radial(Ink.even([.black(0.9), .black(0.55), .black(0)]), CGPoint(x: x, y: y), r * 0.22))
            let window = CGRect(at: x - r * 0.2, y - r * 0.27, r * 0.52, r * 0.34)
            d.fill(.oval(window), .down(window, .white(0.92), .white(0.12)))
            d.fill(.circle(x + r * 0.27, y + r * 0.29, r * 0.075), .white(0.7))
        }
        stroke(glass, .black(0.85), r * 0.05)
    }
}

extension Lens {
    /// How long the blades take to close, stay closed and open again.
    static let blades = (close: 0.13, wait: 0.12, open: 0.22)

    static func closed(at time: TimeInterval) -> Double {
        if time < 0 || time > blades.close + blades.wait + blades.open { return 0 }
        if time < blades.close { return time / blades.close }
        if time < blades.close + blades.wait { return 1 }
        return 1 - (time - blades.close - blades.wait) / blades.open
    }

    /// Something to look at where there is no camera, as in the Simulator.
    static func scene(_ r: CGRect) -> Drawing {
        var d = Drawing()
        func p(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: r.minX + r.width * x, y: r.minY + r.height * y) }
        func box(_ x: Double, _ y: Double, _ w: Double, _ h: Double) -> CGRect { CGRect(r.minX + r.width * x, r.minY + r.height * y, r.width * w, r.height * h) }
        d.group(clip: .rect(r)) { d in
            d.fill(r, .down(r, at: [(0, 0x3F7CC4), (0.4, 0xA9CDE8), (0.58, 0xF3E3C4), (1, 0xF3E3C4)]))
            d.fill(.circle(p(0.74, 0.2).x, p(0.74, 0.2).y, r.width * 0.075), .radial(Ink.even([0xFFFFF2, 0xFFF0B4, Tint(0xFFE9A0, 0)]), p(0.74, 0.2), r.width * 0.075))
            for (x, y, w) in [(0.1, 0.16, 0.3), (0.42, 0.29, 0.24), (0.8, 0.34, 0.26)] {
                for (dx, dy, s) in [(0.0, 0.0, 1.0), (0.32, -0.035, 0.8), (0.6, 0.004, 0.7)] { d.fill(.oval(box(x + w * dx * 0.7, y + dy, w * 0.52 * s, 0.062 * s)), .white(0.85)) }
            }
            func hill(_ from: Double, _ peak: Double, _ to: Double, _ top: Tint, _ bottom: Tint) {
                let area = box(0, min(from, peak, to), 1, 1)
                d.fill(.path([.move(p(0, from)), .curve(p(0.3, peak), p(0.55, peak), p(1, to)), .line(p(1, 1)), .line(p(0, 1)), .close]), .down(area, top, bottom))
            }
            hill(0.58, 0.4, 0.62, 0x7C9CB4, 0x5D7F93)
            hill(0.7, 0.55, 0.58, 0x6FA05A, 0x3F6F37)
            hill(0.8, 0.72, 0.86, 0x8FBF52, 0x4D8330)
            // A house, a tree and a fence.
            d.fill(box(0.16, 0.6, 0.2, 0.15), 0xF2E6D2)
            d.fill(.polygon([(p(0.13, 0).x, p(0, 0.61).y), (p(0.26, 0).x, p(0, 0.52).y), (p(0.39, 0).x, p(0, 0.61).y)]), 0xB1432F)
            d.fill(box(0.24, 0.67, 0.045, 0.08), 0x5B3A25)
            for x in [0.18, 0.31] { d.fill(box(x, 0.64, 0.035, 0.035), 0x5D8CB5) }
            d.fill(box(0.7, 0.56, 0.035, 0.24), 0x5A3E28)
            for (x, y, s) in [(0.6, 0.42, 0.2), (0.7, 0.36, 0.22), (0.66, 0.48, 0.24), (0.55, 0.5, 0.16)] {
                let leaf = CGRect(p(x, y).x, p(x, y).y, r.width * s, r.width * s)
                d.fill(.oval(leaf), .slant(leaf, 0x7FB347, 0x2F6426))
            }
            for post in 0..<11 { d.fill(box(0.02 + Double(post) * 0.095, 0.86, 0.022, 0.11), 0xFBFAF5) }
            for y in [0.885, 0.93] { d.fill(box(0, y, 1, 0.014), 0xF1EFE8) }
        }
        return d
    }
}

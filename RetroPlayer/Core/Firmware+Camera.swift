import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

/// Signs that only cameras need.
private extension Sign {
    static func camera(_ r: CGRect) -> [Form] {
        let w = r.width, h = r.height, x = r.midX, y = r.minY + h * 0.58
        return [.joined(.round(CGRect(r.minX, r.minY + h * 0.17, w, h * 0.83), h * 0.12), .circle(x, y, h * 0.29)), .round(CGRect(x - w * 0.17, r.minY, w * 0.34, h * 0.26), h * 0.07), .circle(x, y, h * 0.17)]
    }
    static func film(_ r: CGRect) -> [Form] {
        let w = r.width, h = r.height
        return [.round(CGRect(r.minX, r.minY, w * 0.66, h), h * 0.18), .polygon([(r.minX + w * 0.72, r.midY - h * 0.1), (r.maxX, r.minY + h * 0.02), (r.maxX, r.maxY - h * 0.02), (r.minX + w * 0.72, r.midY + h * 0.1)])]
    }
    static func bin(_ r: CGRect) -> [Form] {
        let w = r.width, h = r.height
        let can = Form.polygon([(r.minX + w * 0.1, r.minY + h * 0.26), (r.maxX - w * 0.1, r.minY + h * 0.26), (r.maxX - w * 0.19, r.maxY), (r.minX + w * 0.19, r.maxY)])
        let slots = [0.33, 0.5, 0.67].map { Form.rect(CGRect(at: r.minX + w * $0, r.minY + h * 0.62, w * 0.07, h * 0.5)) }
        return [.joined(can, slots[0], slots[1], slots[2]), .round(CGRect(r.minX, r.minY + h * 0.1, w, h * 0.1), h * 0.04), .round(CGRect(at: r.midX, r.minY + h * 0.06, w * 0.34, h * 0.12), h * 0.05)]
    }
    static func bolt(_ r: CGRect) -> [Form] {
        let w = r.width, h = r.height
        return [.polygon([(r.minX + w * 0.62, r.minY), (r.minX, r.minY + h * 0.58), (r.minX + w * 0.42, r.minY + h * 0.58), (r.minX + w * 0.3, r.maxY), (r.maxX, r.minY + h * 0.38), (r.minX + w * 0.55, r.minY + h * 0.38)])]
    }
}

extension Firmware {
    // MARK: iPod touch, 2010 and 2012

    /// Pictures of under a megapixel at the back, and fewer still at the front.
    static let touchLens = Lens(
        rear: .init(sizes: [.init(720, 960)], detail: 0.78, grain: 0.34, colour: 1.08, contrast: 1.08, warmth: 0.06, shading: 0.16, rate: 30, quality: 0.72),
        front: .init(sizes: [.init(480, 640)], detail: 0.7, grain: 0.5, colour: 0.94, contrast: 1.02, warmth: 0.1, shading: 0.1, rate: 30, quality: 0.66),
        finder: CGRect(0, 0, 320, 427)
    ) { touchCamera($0, height: 480) }

    /// Five megapixels and a flash, with a longer display to look at.
    static let tallTouchLens = Lens(
        rear: .init(sizes: [.init(1936, 2592)], detail: 0.9, grain: 0.14, colour: 1.05, contrast: 1.04, warmth: 0.02, shading: 0.08, rate: 30, quality: 0.86),
        front: .init(sizes: [.init(960, 1280)], detail: 0.8, grain: 0.26, colour: 1, contrast: 1.02, warmth: 0.05, shading: 0.08, rate: 30, quality: 0.8),
        hasFlash: true, finder: CGRect(0, 0, 320, 472), shootsWithVolume: true
    ) { touchCamera($0, height: 568) }

    /// See-through pills lie on the picture.
    private static func pill(_ d: inout Drawing, _ r: CGRect) {
        d.fill(.round(r, r.height / 2), .white(0.42))
        d.stroke(.round(r, r.height / 2), .black(0.42), 1)
    }

    private static func touchCamera(_ now: Showing, height: Double) -> Picture {
        var d = Drawing(), picture = Picture()
        let w = 320.0, camera = now.camera ?? .init(), all = CGRect(0, 0, w, height), dark: Tint = 0x2B2D31, isTall = height > 500
        func target(_ rect: CGRect, _ act: Lens.Act, _ label: String) { picture.targets.append(.init(area: rect, action: .lens(act), label: label)) }

        if case .photo(let index) = camera.view, camera.photos.indices.contains(index) {
            d.fill(all, 0x000000)
            let photo = camera.photos[index], shape = photo.isUpright ? CGRect(at: 160, height / 2, 320, 426.7) : CGRect(at: 160, height / 2, 320, 240)
            d.steps.append(.image(photo.url, shape, name: ""))
            let top = CGRect(0, 0, w, 44), low = CGRect(0, height - 44, w, 44)
            for bar in [top, low] {
                d.fill(bar, .black(0.55))
                d.fill(CGRect(0, bar.minY, w, 22), .white(0.08))
            }
            d.text("\(index + 1) of \(camera.photos.count)", top, Typeface(.helveticaBold, 20), 0xFFFFFF, .centre)
            let done = CGRect(256, 7, 58, 30)
            d.fill(.round(done, 5), .down(done, at: [(0, 0x7FA6E8), (0.5, 0x3D74D8), (0.51, 0x2B64CE), (1, 0x2A62CC)]))
            d.stroke(.round(done, 5), .black(0.6), 1)
            d.text("Done", done, Typeface(.helveticaBold, 13), 0xFFFFFF, .centre)
            let hasBefore = index > 0, hasAfter = index + 1 < camera.photos.count
            d.fill(Sign.back(CGRect(at: 122, low.midY, 16, 19)), .white(hasBefore ? 1 : 0.35))
            d.fill(Sign.play(CGRect(at: 198, low.midY, 16, 19)), .white(hasAfter ? 1 : 0.35))
            d.fill(Sign.bin(CGRect(at: 294, low.midY, 18, 23)), 0xFFFFFF)
            target(CGRect(0, 44, 160, height - 88), .previous, "Photo before")
            target(CGRect(160, 44, 160, height - 88), .next, "Photo after")
            target(CGRect(94, low.minY, 56, 44), .previous, "Photo before")
            target(CGRect(170, low.minY, 56, 44), .next, "Photo after")
            target(CGRect(266, low.minY, 54, 44), .trash, "Delete this photo")
            target(CGRect(244, 0, 76, 44), .done, "Done")
        } else {
            let finder = CGRect(0, 0, w, isTall ? 472 : 427)
            if let trouble = camera.trouble {
                d.fill(finder, 0x1A1B1D)
                d.text(trouble, CGRect(36, finder.midY - 70, 248, 140), Typeface(.helveticaBold, 17), 0xD5D8DB, .centre, .wrap)
            }
            target(finder, .aim, camera.trouble == nil ? "Picture. Tap to set the light" : "Open Settings")
            if camera.grid {
                for share in [1.0 / 3, 2.0 / 3] {
                    d.fill(CGRect(finder.width * share - 0.5, 0, 1, finder.height), .white(0.5))
                    d.fill(CGRect(0, finder.height * share - 0.5, w, 1), .white(0.5))
                }
            }
            if let spot = camera.spot {
                // The light is taken from this square.
                let r = CGRect(at: min(max(spot.x * w, 34), w - 34), min(max(spot.y * finder.height, 34), finder.maxY - 34), 65, 65), glow: Tint = 0x9AD4FF
                d.group(blur: 2) { $0.stroke(.rect(r), Tint(0x3B8FE0, 0.9), 3) }
                d.stroke(.rect(r), glow, 1.4)
                for (x, y, wide, tall) in [(r.midX, r.minY + 3, 1.0, 6.0), (r.midX, r.maxY - 3, 1, 6), (r.minX + 3, r.midY, 6, 1), (r.maxX - 3, r.midY, 6, 1)] { d.fill(CGRect(at: x, y, wide, tall), glow) }
                if !camera.isFront {
                    let y = finder.maxY - 33, bar = CGRect(10, y - 11.5, 300, 23), slot = CGRect(41, y - 8.5, 239, 17)
                    pill(&d, bar)
                    d.fill(.round(slot, 8.5), Tint(0x25211A, 0.86))
                    d.fill(Sign.minus(CGRect(at: 26, y, 13, 13), 2.6), dark)
                    d.fill(Sign.plus(CGRect(at: 292, y, 13, 13), 2.6), dark)
                    let knob = Form.circle(slot.minX + 8.5 + (slot.width - 17) * camera.zoom, y, 8)
                    d.fill(knob, .down(knob.bounds, 0xFFFFFF, 0xC4C7CA))
                    picture.targets.append(.init(area: CGRect(34, y - 22, 252, 44), action: .zoom, label: "Zoom", inset: 15))
                }
            }
            if camera.trouble == nil {
                if camera.canFlip {
                    let r = CGRect(249.5, 12, 59, 30)
                    pill(&d, r)
                    d.fill(Sign.camera(CGRect(at: r.midX, r.midY - 2, 17, 13.6)), dark)
                    for (side, y) in [(-1.0, r.midY + 5.0), (1, r.midY + 2)] {
                        let bend = Form.path([.move(CGPoint(x: r.midX + side * 20, y: r.midY - 1)), .curve(CGPoint(x: r.midX + side * 24, y: r.midY + 6), CGPoint(x: r.midX + side * 14, y: r.midY + 8.4), CGPoint(x: r.midX + side * 8, y: r.midY + 8))])
                        d.stroke(bend, dark, 2)
                        if side < 0 { d.fill(Sign.play(CGRect(at: r.midX - 6, y + 3, 7, 8)), dark) } else { d.fill(Sign.back(CGRect(at: r.midX + 16, y - 4.6, 7, 8)), dark) }
                    }
                    target(r.insetBy(dx: -8, dy: -8), .flip, camera.isFront ? "Use the camera at the back" : "Use the camera at the front")
                }
                if isTall {
                    if !camera.isFront {
                        let r = CGRect(11.5, 12, 66, 30)
                        pill(&d, r)
                        d.fill(Sign.bolt(CGRect(at: r.minX + 16, r.midY, 10, 16)), dark)
                        d.text(camera.flash.rawValue, CGRect(r.minX + 26, r.minY, 36, 30), Typeface(.helveticaBold, 15), dark)
                        target(r.insetBy(dx: -8, dy: -8), .flash, "Flash: \(camera.flash.rawValue)")
                    }
                    let r = CGRect(120, 12, 80, 30)
                    pill(&d, r)
                    d.text(camera.view == .options ? "Done" : "Options", r, Typeface(.helveticaBold, 15), dark, .centre)
                    target(r.insetBy(dx: -8, dy: -8), .options, camera.view == .options ? "Done" : "Options")
                    if camera.view == .options {
                        let box = CGRect(48, 58, 224, 46), knob = CGRect(184, 68, 76, 26)
                        d.fill(.round(box, 10), .white(0.62))
                        d.stroke(.round(box, 10), .black(0.42), 1)
                        d.text("Grid", CGRect(64, 58, 100, 46), Typeface(.helveticaBold, 17), dark)
                        d.fill(.round(knob, 13), camera.grid ? .down(knob, 0x2B6FD0, 0x6FA8F0) : .down(knob, 0xC9CCD0, 0xF6F7F8))
                        d.stroke(.round(knob, 13), .black(0.4), 1)
                        d.text(camera.grid ? "ON" : "OFF", CGRect(camera.grid ? 188 : 210, 68, 46, 26), Typeface(.helveticaBold, 15), camera.grid ? 0xFFFFFF : 0x6B7075, .centre)
                        let ball = Form.circle(camera.grid ? knob.maxX - 13 : knob.minX + 13, knob.midY, 13)
                        d.fill(ball, .down(ball.bounds, 0xDADCDF, 0xFFFFFF))
                        d.stroke(ball, .black(0.4), 1)
                        target(box, .grid, "Grid: \(camera.grid ? "on" : "off")")
                    }
                }
            }
            blades(&d, finder, camera.closed)
            // The bar along the bottom, in brushed silver.
            let bar = CGRect(0, finder.maxY, w, height - finder.maxY), y = bar.midY
            d.fill(bar, .down(bar, at: [(0, 0xFDFDFD), (0.06, 0xF3F3F5), (0.6, 0xD3D4D8), (1, 0xACAEB3)]))
            d.fill(CGRect(0, bar.minY, w, 1), .black(0.35))
            let last = CGRect(9.5, y - 19.5, 38, 38)
            d.fill(.round(last, 4), 0x2B2C2F)
            if let photo = camera.photos.last {
                // The middle of the last picture.
                let tall = photo.isUpright ? 36 * 4 / 3.0 : 36, wide = photo.isUpright ? 36 : 36 * 4 / 3.0
                d.group(clip: .round(last.insetBy(dx: 1, dy: 1), 3)) { $0.steps.append(.image(photo.url, CGRect(at: last.midX, last.midY, wide, tall), name: "")) }
                target(last.insetBy(dx: -9, dy: -7), .photo(camera.photos.count - 1), "Last photo")
            }
            d.stroke(.round(last, 4), .black(0.55), 1)
            let button = CGRect(at: 160, y, 98, isTall ? 46 : 39), edge = button.height / 2
            d.fill(.round(button.insetBy(dx: -1.5, dy: -1.5), edge + 1.5), .down(button, .black(0.28), .white(0.75)))
            d.fill(.round(button, edge), .down(button, at: [(0, 0xFDFDFE), (0.5, 0xE7E8EB), (0.51, 0xDCDDE1), (1, 0xF4F4F6)]))
            d.stroke(.round(button, edge), .black(0.42), 1)
            d.fill(Sign.camera(CGRect(at: 160, y - 0.5, 24, 19)), dark)
            target(button.insetBy(dx: -12, dy: -6), .shutter, "Take a photo")
            // It could film as well, which this one can't.
            d.fill(Sign.camera(CGRect(at: 261, y - 9.5, 16, 12.4)), dark)
            d.fill(Sign.film(CGRect(at: 299, y - 9.5, 18, 11)), dark)
            let slot = CGRect(250.5, y + 2.6, 59, 13.6)
            d.fill(.round(slot, 6.8), .down(slot, 0x6E7177, 0xB9BBC0))
            d.stroke(.round(slot, 6.8), .black(0.45), 0.8)
            let knob = CGRect(251.5, y + 3.4, 19, 12)
            d.fill(.round(knob, 6), .down(knob, 0xFFFFFF, 0xC9CBCF))
            d.stroke(.round(knob, 6), .black(0.35), 0.7)
            target(CGRect(242, y - 24, 78, 48), .tell("This one only takes photos"), "Photo or video")
        }
        if let notice = now.notice { picture.over.banner(notice, in: CGRect(0, 0, w, isTall ? 472 : 427), Typeface(.helveticaBold, 14)) }
        picture.drawing = d
        picture.isMoving = camera.isMoving
        return picture
    }

    /// The iris that closes over the picture and opens again.
    private static func blades(_ d: inout Drawing, _ area: CGRect, _ closed: Double) {
        guard closed > 0 else { return }
        let x = area.midX, y = area.midY, far = hypot(area.width, area.height) / 2 * 1.16, hole = far * (1 - closed), count = 6
        d.group(clip: .rect(area)) { d in
            func corner(_ index: Int, _ radius: Double, _ turn: Double) -> (Double, Double) {
                let angle = Double(index) / Double(count) * 2 * .pi + turn
                return (x + cos(angle) * radius, y + sin(angle) * radius)
            }
            let turn = closed * 0.9
            for index in 0..<count {
                let a = corner(index, hole, turn), b = corner(index + 1, hole, turn), c = corner(index + 1, far * 2, turn + 0.7), e = corner(index, far * 2, turn + 0.7)
                let blade = Form.polygon([a, b, c, e])
                d.fill(blade, .linear(Ink.even([0x4A4C50, 0x1D1E20]), CGPoint(x: a.0, y: a.1), CGPoint(x: b.0, y: b.1)))
                d.stroke(blade, .black(0.7), 1)
            }
        }
    }

    // MARK: Palm Zire 71

    /// A third of a megapixel, soft and rather pale, seen on a display with few colours.
    static let palmLens = Lens(
        rear: .init(sizes: [.init(640, 480), .init(320, 240), .init(160, 120)], detail: 0.6, grain: 0.55, colour: 0.8, contrast: 1.12, warmth: -0.12, shading: 0.34, rate: 9, quality: 0.45, shades: 32),
        finder: CGRect(0, 0, 320, 240), dots: 1, memory: 14_690_000, hasSheet: true
    ) { now in
        var inner = Drawing(), picture = Picture()
        let camera = now.camera ?? .init(), all = CGRect(0, 0, 160, 160)
        func target(_ rect: CGRect, _ act: Lens.Act, _ label: String) {
            picture.targets.append(.init(area: CGRect(rect.minX * 2, rect.minY * 2, rect.width * 2, rect.height * 2), action: .lens(act), label: label))
        }
        if camera.view == .options {
            inner.fill(all, .white())
            inner.fill(.box(CGRect(1, 1, 158, 12.4), 2.6, 2.6, 0, 0), palmBlue)
            palm(&inner, "Options", CGRect(1, 0.6, 158, 12.6), 9.8, .white(), .centre, bold: true)
            inner.stroke(.round(CGRect(1, 1, 158, 158), 2.6), palmBlue, 1.6)
            // The phone makes its own shutter sound, and keeps the pictures.
            let rows: [(String, String, Lens.Act)] = [("Resolution:", camera.size.written, .size), ("Review photo\nbefore saving:", camera.review ? "On" : "Off", .review), ("Save to:", "Handheld", .tell("Photos go to the Photos app on your phone.")),
                                                      ("Date stamp:", camera.stamp ? "On" : "Off", .stamp), ("Shutter sound:", "On", .tell("The phone always makes its own sound."))]
            var y = 16.0
            for (title, value, act) in rows {
                let lines = title.split(separator: "\n"), top = y
                for line in lines {
                    palm(&inner, String(line), CGRect(4, y, 76, 12), 9.4, .black(), .trailing, bold: true)
                    y += 11.4
                }
                inner.fill(Sign.down(CGRect(84, y - 7.4, 6, 3.6)), .black())
                palm(&inner, value, CGRect(93, y - 11.4, 64, 12), 9.4)
                target(CGRect(0, top - 2, 160, y - top + 5), act, "\(lines.joined(separator: " ")) \(value)")
                y += 5
            }
            palmButton(&inner, "Done", CGRect(5, 143, 34, 12.6))
            target(CGRect(0, 138, 46, 22), .done, "Done")
        } else {
            switch camera.view {
            case .photo(let index) where camera.photos.indices.contains(index):
                inner.fill(CGRect(0, 0, 160, 120), .white())
                inner.steps.append(.image(camera.photos[index].url, CGRect(4, 3, 152, 114), name: ""))
                target(CGRect(0, 0, 160, 119), .sheet, "Back to the small photos")
            case .sheet:
                inner.fill(CGRect(0, 0, 160, 120), .white())
                let first = camera.chosen / 9 * 9
                for index in first..<min(first + 9, camera.photos.count) {
                    let cell = CGRect(3 + Double((index - first) % 3) * 50.4, 2.6 + Double((index - first) / 3) * 39.2, 47, 35.2)
                    let isChosen = index == camera.chosen
                    inner.stroke(.rect(cell.insetBy(dx: isChosen ? -0.6 : 0, dy: isChosen ? -0.6 : 0)), isChosen ? .black() : 0xB0B2B6, isChosen ? 2 : 0.8)
                    inner.steps.append(.image(camera.photos[index].url, cell.insetBy(dx: 2, dy: 1.5), name: ""))
                    target(cell.insetBy(dx: -1.6, dy: -1.8), .photo(index), "Photo \(index + 1)")
                }
                if camera.photos.isEmpty { palm(&inner, "No photos", CGRect(0, 48, 160, 20), 11, 0x55585D, .centre) }
            default:
                if let trouble = camera.trouble {
                    inner.fill(CGRect(0, 0, 160, 120), .white())
                    inner.text(trouble, CGRect(12, 24, 136, 72), Typeface(.humanist, 10.4), .black(), .centre, .wrap)
                    target(CGRect(0, 0, 160, 119), .aim, "Open Settings")
                }
            }
            // A black strip with all the controls.
            inner.fill(CGRect(0, 120, 160, 40), .black())
            let isFinder = camera.view == .finder
            for (left, isOn, act, label) in [(1.6, isFinder, Lens.Act.finder, "Viewfinder"), (27, !isFinder, .sheet, "Small photos")] {
                let r = CGRect(left, 121.2, 24.4, 24), ink: Tint = isOn ? .white() : 0x33353A
                inner.fill(.round(r, 1.4), 0xA9ABB0)
                inner.fill(.round(r.insetBy(dx: 1, dy: 1), 1), isOn ? 0x44474D : .white())
                if act == .finder {
                    for side in [-1.0, 1] {
                        let x = r.midX + side * 7.6
                        inner.stroke(.path([.move(CGPoint(x: x - side * 2.4, y: r.midY - 6.4)), .line(CGPoint(x: x, y: r.midY - 6.4)), .line(CGPoint(x: x, y: r.midY + 6.4)), .line(CGPoint(x: x - side * 2.4, y: r.midY + 6.4))]), ink, 1.7)
                        inner.fill(CGRect(at: x + side * 1, r.midY, 1.6, 1.7), ink)
                    }
                    inner.fill(CGRect(at: r.midX, r.midY, 2.6, 2.6), ink)
                } else {
                    for (dx, dy) in [(-5.0, -4.6), (5, -4.6), (-5, 4.6), (5, 4.6)] {
                        let small = CGRect(at: r.midX + dx, r.midY + dy, 8.6, 7.4)
                        inner.fill(.round(small, 1), ink)
                        inner.fill(.polygon([(small.minX + 1, small.maxY - 1.4), (small.minX + 3.2, small.minY + 3), (small.minX + 4.6, small.minY + 4.6), (small.minX + 6, small.minY + 3), (small.maxX - 1, small.maxY - 1.4)]), isOn ? 0x44474D : .white())
                    }
                }
                target(CGRect(left - 1.6, 119, 27, 27), act, label)
            }
            inner.fill(.round(CGRect(1.6, 146.4, 49.8, 12.4), 2.6), .white())
            palm(&inner, "Options", CGRect(1.6, 146, 49.8, 12.6), 9.8, .black(), .centre)
            target(CGRect(0, 146, 54, 14), .options, "Options")
            if camera.isBusy {
                // A watch, while it writes the picture down.
                let r = CGRect(at: 90, 140, 15, 15)
                inner.fill(.round(r, 2), 0xD8DADD)
                inner.fill(.circle(90, 140, 5.6), .white())
                inner.stroke(.circle(90, 140, 5.6), 0x33353A, 1)
                inner.stroke(.path([.move(CGPoint(x: 90, y: 136.4)), .line(CGPoint(x: 90, y: 140)), .line(CGPoint(x: 92.6, y: 141.6))]), 0x33353A, 1)
            } else {
                let count = camera.photos.count
                if case .photo(let index) = camera.view { palm(&inner, "Photo \(index + 1) of \(count)", CGRect(54, 121, 80, 12), 9.4, .white(), .centre) }
                palm(&inner, camera.size.written.replacingOccurrences(of: "x", with: "×"), CGRect(54, 131.4, 80, 12), 9.4, .white(), .centre)
                palm(&inner, "\(camera.left) Left", CGRect(54, 144.6, 80, 12), 9.4, .white(), .centre)
            }
            if !isFinder, !camera.photos.isEmpty {
                let r = CGRect(134.4, 121.2, 24, 24)
                inner.fill(.round(r, 1.4), 0xA9ABB0)
                inner.fill(.round(r.insetBy(dx: 1, dy: 1), 1), .white())
                inner.fill(Sign.bin(CGRect(at: r.midX, r.midY, 15, 19)), 0x55585E)
                target(CGRect(132, 119, 28, 28), .trash, "Delete this photo")
            }
            let cell = CGRect(136, 149, 20, 6)
            inner.fill(.round(cell, 1.4), 0x4A4D52)
            inner.fill(CGRect(cell.maxX, 150.6, 1.6, 2.8), 0xA9ABB0)
            inner.fill(.round(CGRect(136, 149, 20 * max(now.battery, 0.1), 6), 1.4), .down(cell, 0xE8EAED, 0x94979C))
        }
        if let notice = now.notice {
            let box = CGRect(2, 118, 156, 40)
            inner.fill(.round(box, 3), .white())
            inner.stroke(.round(box, 3), palmBlue, 1.6)
            inner.fill(.box(CGRect(2, 118, 156, 12), 3, 3, 0, 0), palmBlue)
            palm(&inner, "Photos", CGRect(2, 118, 156, 12), 9.4, .white(), .centre, bold: true)
            inner.text(notice, CGRect(10, 131, 140, 26), Typeface(.humanist, 9.6), .black(), .centre, .wrap)
        }
        picture.drawing.turned(0, about: .zero, scale: (2, 2)) { $0.add(inner) }
        picture.isMoving = camera.isMoving
        return picture
    }
}

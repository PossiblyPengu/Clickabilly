// Draws players as SVG without a Mac, for a quick look: preview <folder> <skin>/<screen>...
// Then scripts/preview/shoot.js turns them into pictures.
import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif
@testable import PlayerCore

func number(_ value: Double) -> String { String(format: "%.3f", value) }
func colour(_ tint: Tint) -> String { String(format: "rgba(%d,%d,%d,%.3f)", tint.hex >> 16 & 0xFF, tint.hex >> 8 & 0xFF, tint.hex & 0xFF, tint.alpha) }
func escape(_ text: String) -> String { text.replacingOccurrences(of: "&", with: "&amp;").replacingOccurrences(of: "<", with: "&lt;") }

struct SVG {
    var out = "", defs = "", count = 0

    mutating func id() -> String { count += 1; return "i\(count)" }

    func path(_ form: Form) -> String {
        func p(_ point: CGPoint) -> String { "\(number(point.x)) \(number(point.y))" }
        switch form {
        case .rect(let r): return "<rect x='\(number(r.minX))' y='\(number(r.minY))' width='\(number(max(r.width, 0)))' height='\(number(max(r.height, 0)))'"
        case .round(let r, let radius): return "<rect x='\(number(r.minX))' y='\(number(r.minY))' width='\(number(max(r.width, 0)))' height='\(number(max(r.height, 0)))' rx='\(number(radius))'"
        case .oval(let r): return "<ellipse cx='\(number(r.midX))' cy='\(number(r.midY))' rx='\(number(r.width / 2))' ry='\(number(r.height / 2))'"
        case .path(let segments):
            return "<path fill-rule='evenodd' d='" + segments.map {
                switch $0 {
                case .move(let a): "M\(p(a))"
                case .line(let a): "L\(p(a))"
                case .curve(let a, let b, let c): "C\(p(a)) \(p(b)) \(p(c))"
                case .close: "Z"
                }
            }.joined() + "'"
        }
    }

    mutating func ink(_ ink: Ink) -> String {
        func stops(_ list: [Ink.Stop]) -> String { list.map { "<stop offset='\(number($0.place))' stop-color='\(colour($0.tint))'/>" }.joined() }
        switch ink {
        case .flat(let tint): return colour(tint)
        case .linear(let list, let a, let b):
            let name = id()
            defs += "<linearGradient id='\(name)' gradientUnits='userSpaceOnUse' x1='\(number(a.x))' y1='\(number(a.y))' x2='\(number(b.x))' y2='\(number(b.y))'>\(stops(list))</linearGradient>"
            return "url(#\(name))"
        case .radial(let list, let centre, let radius):
            let name = id()
            defs += "<radialGradient id='\(name)' gradientUnits='userSpaceOnUse' cx='\(number(centre.x))' cy='\(number(centre.y))' r='\(number(radius))'>\(stops(list))</radialGradient>"
            return "url(#\(name))"
        case .conic(let list, _): return colour(list[0].tint)
        }
    }

    mutating func draw(_ steps: [Drawing.Step]) {
        for step in steps {
            switch step {
            case .fill(let form, .conic(let list, let centre)):
                let clip = id(), b = form.bounds
                defs += "<clipPath id='\(clip)'>\(path(form)) clip-rule='evenodd'/></clipPath>"
                let css = list.map { "\(colour($0.tint)) \(number($0.place * 360))deg" }.joined(separator: ",")
                out += "<g clip-path='url(#\(clip))'><foreignObject x='\(b.minX)' y='\(b.minY)' width='\(b.width)' height='\(b.height)'><div xmlns='http://www.w3.org/1999/xhtml' style='width:100%;height:100%;background:conic-gradient(from 90deg at \((centre.x - b.minX) / b.width * 100)% \((centre.y - b.minY) / b.height * 100)%,\(css))'></div></foreignObject></g>"
            case .fill(let form, let paint):
                out += path(form) + " fill='\(ink(paint))'/>"
            case .stroke(let form, let paint, let width):
                out += path(form) + " fill='none' stroke='\(ink(paint))' stroke-width='\(number(width))'/>"
            case .text(let words, let box, let type, let tint, let side, let overflow):
                let family: String = switch type.face {
                case .helvetica: "Liberation Sans;font-weight:400"
                case .helveticaBold: "Liberation Sans;font-weight:700"
                case .neue, .neueLight: "Liberation Sans;font-weight:400"
                case .neueMedium, .neueBold: "Liberation Sans;font-weight:700"
                case .humanist: "ClickSans"
                case .round: "ClickRound"
                case .roundLight: "ClickRoundLight"
                case .roundBold: "ClickRoundBold"
                }
                let align = side == .leading ? "left" : side == .centre ? "center" : "right"
                let flow = overflow == .wrap ? "white-space:normal" : "white-space:nowrap;overflow:hidden;text-overflow:ellipsis"
                // Small type is drawn large and scaled down, because browsers have a smallest size.
                let k = 10.0
                out += "<g transform='translate(\(number(box.minX)) \(number(box.minY - type.size))) scale(\(1 / k))'><foreignObject width='\(number(box.width * k))' height='\(number((box.height + type.size * 2) * k))'><div xmlns='http://www.w3.org/1999/xhtml' style='width:100%;height:100%;display:flex;flex-direction:column;justify-content:center'><div style='font-family:\(family);font-size:\(number(type.size * k))px;line-height:1.2;color:\(colour(tint));text-align:\(align);\(flow)'>\(escape(words))</div></div></foreignObject></g>"
            case .image(let url?, let r, _, _) where url.scheme == "scene": draw(Lens.scene(r).steps)
            case .cover(let r, let lean), .image(_, let r, let lean, _):
                let slices = lean == 0 ? 1 : 46
                for i in 0..<slices {
                    let x = r.minX + r.width * Double(i) / Double(slices), w = r.width / Double(slices)
                    let clip = id(), along = (Double(i) + 0.5) / Double(slices), shrink = lean > 0 ? lean * along : -lean * (1 - along)
                    let y = r.minY + r.height * shrink * 0.5, h = r.height * (1 - shrink)
                    defs += "<clipPath id='\(clip)'><rect x='\(number(x))' y='\(number(y))' width='\(number(min(w * 2, r.maxX - x)))' height='\(number(h))'/></clipPath>"
                    out += "<g clip-path='url(#\(clip))'><image href='cover.svg' preserveAspectRatio='none' x='\(number(r.minX))' y='\(number(y))' width='\(number(r.width))' height='\(number(h))'/></g>"
                }
            case .pixels(let dots, let r):
                let sx = r.width / Double(dots.width), sy = r.height / Double(dots.height)
                var boxes: [Tint: String] = [:]
                dots.runs { x, y, length, tint in
                    boxes[tint, default: ""] += "M\(number(r.minX + Double(x) * sx)) \(number(r.minY + Double(y) * sy))h\(number(Double(length) * sx))v\(number(sy))h\(number(-Double(length) * sx))z"
                }
                for (tint, d) in boxes { out += "<path shape-rendering='crispEdges' d='\(d)' fill='\(colour(tint))'/>" }
            case .group(let inner, let clip, let alpha, let blur):
                var attributes = ""
                if let clip {
                    let name = id()
                    defs += "<clipPath id='\(name)'>\(path(clip).replacingOccurrences(of: "fill-rule", with: "clip-rule"))/></clipPath>"
                    attributes += " clip-path='url(#\(name))'"
                }
                if alpha < 1 { attributes += " opacity='\(alpha)'" }
                out += "<g\(attributes)>"
                if blur > 0 {
                    let name = id()
                    defs += "<filter id='\(name)' x='-50%' y='-50%' width='200%' height='200%'><feGaussianBlur stdDeviation='\(number(blur))'/></filter>"
                    out += "<g filter='url(#\(name))'>"
                }
                draw(inner)
                out += blur > 0 ? "</g></g>" : "</g>"
            case .turned(let inner, let degrees, let about, let sx, let sy):
                out += "<g transform='translate(\(about.x) \(about.y)) rotate(\(degrees)) scale(\(sx) \(sy)) translate(\(-about.x) \(-about.y))'>"
                draw(inner)
                out += "</g>"
            }
        }
    }
}

/// The menu that holds the most settings.
func settings(_ entries: [Firmware.Entry]) -> [Firmware.Entry] {
    let menus = entries.compactMap { if case .menu(let inner) = $0.kind { inner } else { nil } }
    return menus.max { a, b in a.filter { if case .clicker = $0.kind { true } else { false } }.count < b.filter { if case .clicker = $0.kind { true } else { false } }.count } ?? []
}

func showing(_ screen: String, _ firmware: Firmware, on skin: Skin) -> Showing {
    var now = Showing()
    now.casing = skin.edge ?? skin.body
    now.track = Track(uri: "a", title: screen == "long" ? "A Rather Long Name for a Song That Won't Fit" : "Velvet Harbour", artist: "The Placeholders", album: "Paper Satellites", duration: 254)
    now.isPlaying = screen != "paused"
    now.elapsed = 97
    now.place = 6
    now.count = 14
    now.shuffle = screen == "long"
    if screen == "one" || screen == "long" { now.repeatMode = screen == "one" ? .one : .all }
    now.isHeld = screen == "hold"
    now.before = Track(uri: "b", title: "Copper Tide", artist: "Drift Signal", album: "Low Water", duration: 201)
    now.after = Track(uri: "c", title: "Static Hollow", artist: "Maple Neon", album: "Night Bus", duration: 233)
    let kind = screen
    switch kind {
    case "home":
        now.title = firmware.title
        now.rows = firmware.home.map { entry in
            var row = Showing.Row(title: entry.title, icon: entry.icon)
            switch entry.kind {
            case .shuffleSongs, .shuffle, .clicker, .backlight: break
            default: row.opens = true
            }
            return row
        }
        now.selection = firmware.home.count > 1 ? 1 : 0
    case "list":
        now.page = .list
        now.canGoBack = firmware.tabs.isEmpty
        now.title = "Songs"
        now.rows = ["Copper Tide", "Drift Signal", "Harbour Static", "Hollow Lantern", "Lantern Orbit", "Maple Neon", "Neon Copper", "Orbit Velvet", "Signal Drift", "Static Hollow", "Tide Maple", "Velvet Harbour"]
            .map { Showing.Row(title: $0, detail: "The Placeholders") }
        now.selection = 2
        now.rows[0].isCurrent = true
        now.tab = firmware.tabs.firstIndex { if case .songs = $0.kind { true } else { false } }
    case "settings":
        now.page = .menu
        now.canGoBack = true
        now.title = "Settings"
        now.rows = settings(firmware.home).map { entry in
            let value = switch entry.kind {
            case .shuffle: "Off"
            case .repeats: "One"
            case .clicker: "Loud"
            case .backlight: "Always On"
            case .autoLock: "Never"
            case .volumeLimit: "80%"
            case .sleepTimer: "90 min"
            default: ""
            }
            return .init(title: entry.title, value: value, opens: value.isEmpty, icon: entry.icon)
        }
    case "covers":
        now.page = .list
        now.isCovers = true
        now.title = "Cover Flow"
        now.rows = ["Low Water", "Night Bus", "Paper Satellites", "Quiet Machines", "Red Kites", "Small Hours", "The Long Way", "Under Glass", "Winter Maps"].map { Showing.Row(title: $0, detail: "The Placeholders", opens: true) }
        now.selection = 4
    case "clock":
        now.page = .menu
        now.canGoBack = true
        now.isClock = true
        now.title = "Clock"
        now.message = "9:41:27 AM\nThursday\nDecember 24, 2026"
    case "camera", "aimed", "blades", "sheet", "photo", "photooptions", "refused":
        now.page = .camera
        now.canGoBack = true
        let size = firmware.lens?.rear.sizes[0] ?? .init(640, 480)
        let photos = (0..<(kind == "camera" ? 1 : 5)).map { Lens.Photo(URL(string: "scene:\($0)")!, isUpright: size.isUpright) }
        now.camera = .init(canFlip: firmware.lens?.front != nil, size: size, grid: kind == "photooptions", photos: photos, chosen: 2, left: 318)
        if kind == "aimed" { now.camera?.spot = CGPoint(x: 0.36, y: 0.52); now.camera?.zoom = 0.3 }
        if kind == "blades" { now.camera?.closed = 0.6; now.camera?.isBusy = true }
        if kind == "sheet" { now.camera?.view = .sheet }
        if kind == "photo" { now.camera?.view = .photo(2) }
        if kind == "photooptions" { now.camera?.view = .options }
        if kind == "refused" { now.camera?.trouble = "To take photos, let Clickabilly use the camera in Settings." }
    // The live station, another one tuned by hand, and nothing in particular.
    case "radio", "tuned", "silent", "radiovolume", "controls":
        now.page = .radio
        now.canGoBack = true
        now.title = firmware.tuner?.title ?? ""
        let names = ["Late Night Drive", "Focus", "Sunday Morning", "Gym", "Road Trip", "Old Favourites", "Rainy Day"]
        let dial: [Station] = Station.dial(names.map { PlayerCore.Collection(kind: .playlist, id: $0, uri: "spotify:playlist:\($0)", title: $0, subtitle: "") })
        let station = kind == "tuned" ? dial[4] : .dj
        now.radio = Showing.Radio(frequency: station.frequency, station: station.name, preset: kind == "tuned" ? 5 : 1, presets: dial.map(\.frequency), isLive: kind != "tuned", byPresets: kind != "tuned", title: "Velvet Harbour", artist: "The Placeholders")
        if kind == "silent" { now.radio = Showing.Radio(frequency: 971, presets: dial.map(\.frequency), byPresets: false, isMuted: true, title: "No station", artist: "hold Next to search") }
        if kind == "radiovolume" { now.volume = 0.6 }
        if kind == "controls" { now.info = 1 }
    default:
        now.page = .playing
        now.canGoBack = true
        now.title = firmware.playing
        if kind == "volume" { now.volume = 0.6 }
        if kind == "scrub" { now.isScrubbing = true }
        if kind == "notice" { now.notice = "Added to queue: Copper Tide" }
    }
    return now
}

let arguments = CommandLine.arguments
let folder = URL(fileURLWithPath: arguments[1])
for name in arguments.dropFirst(2) {
    let part = name.split(separator: ":").map(String.init)
    if name == "icons" {
        // Every icon: plain, small, and as a button.
        var d = Drawing()
        d.fill(CGRect(0, 0, 1000, 640), 0xFFFFFF)
        for (i, icon) in Icon.allCases.enumerated() {
            let x = 8 + Double(i % 8) * 124, y = 8 + Double(i / 8) * 158
            d.fill(icon.forms(CGRect(x, y, 70, 70)), 0x222222)
            d.fill(icon.forms(CGRect(x + 80, y, 16, 16)), 0x222222)
            icon.button(&d, CGRect(x + 4, y + 78, 60, 60))
            d.text(icon.rawValue, CGRect(x, y + 142, 110, 12), Typeface(.helvetica, 10), 0x555555)
        }
        var svg = SVG()
        svg.draw(d.steps)
        try "<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 1000 640'><defs>\(svg.defs)</defs>\(svg.out)</svg>".write(to: folder.appendingPathComponent("icons.svg"), atomically: true, encoding: .utf8)
        continue
    }
    guard let skin = Skin.find(part[0]) else { print("no such player: \(part[0])"); continue }
    let blueprint = skin.blueprint
    let screen = part.count > 1 ? part[1] : "home"
    if ["radio", "tuned", "silent", "radiovolume", "controls"].contains(screen), blueprint.firmware.tuner == nil { continue }
    let extra = part.count > 2 ? blueprint.width / 0.462 - blueprint.height : 0
    let device = blueprint.device(skin, extra: extra)
    var svg = SVG()
    let margin = 7.0
    svg.out += "<g transform='translate(\(margin) \(margin))'>"
    // With its camera open, the front is slid up off the part behind it.
    let open = showing(screen, blueprint.firmware, on: skin).page == .camera ? blueprint.tray : nil
    if let open {
        let under = blueprint.back(skin)!
        svg.out += "<g transform='translate(0 \(open.rise))'>"
        svg.draw(under.art.steps)
        svg.out += "</g>"
    }
    var shadow = Drawing()
    shadow.group(blur: device.depth * 0.22) { $0.fill(device.outline.moved(device.depth * 0.14, device.depth * 0.2), .black(0.5)) }
    svg.draw(shadow.steps + device.behind.steps + device.art.steps)
    for part in device.parts {
        guard case .slide(let slider) = part.action else { continue }
        var over = Drawing()
        let around = Form.joined(.rect(CGRect(-margin, -margin, device.size.width + margin * 2, device.size.height + margin * 2)), device.outline)
        over.group(clip: slider.orbit == nil ? around : nil) { $0.add(slider.drawing(screen == "hold" ? 1 : 0)) }
        svg.draw(over.steps)
    }
    if let glass = device.glass {
        let clip = svg.id(), picture = blueprint.firmware.picture(showing(screen, blueprint.firmware, on: skin))
        svg.defs += "<clipPath id='\(clip)'>\(svg.path(.round(glass.frame, glass.corner)))/></clipPath>"
        svg.out += "<g clip-path='url(#\(clip))'><g transform='translate(\(glass.frame.minX) \(glass.frame.minY)) scale(\(glass.frame.width / glass.pixels.width) \(glass.frame.height / glass.pixels.height))'>"
        if let lens = blueprint.firmware.lens, showing(screen, blueprint.firmware, on: skin).page == .camera { svg.draw(Lens.scene(lens.finder).steps) }
        svg.draw(picture.drawing.steps)
        if let scroller = picture.scroller {
            let now = showing(screen, blueprint.firmware, on: skin), area = scroller.area, inner = svg.id()
            svg.defs += "<clipPath id='\(inner)'>\(svg.path(.rect(area)))/></clipPath>"
            svg.out += "<g clip-path='url(#\(inner))'>"
            for index in now.rows.indices {
                svg.out += "<g transform='translate(\(area.minX) \(area.minY + scroller.header + Double(index) * scroller.rowHeight))'>"
                svg.draw(scroller.draw(index).steps)
                svg.out += "</g>"
            }
            svg.out += "</g>"
        }
        svg.draw(picture.over.steps)
        svg.out += "</g></g>"
    }
    svg.draw(device.gloss.steps)
    svg.out += "</g>"
    let w = device.size.width + margin * 2, h = device.size.height + margin * 2 + (open?.rise ?? 0)
    let glass = device.glass.map { "\($0.frame.minX + margin) \($0.frame.minY + margin) \($0.frame.width) \($0.frame.height)" } ?? ""
    let text = "<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 \(w) \(h)' data-w='\(w)' data-h='\(h)' data-glass='\(glass)'><defs>\(svg.defs)</defs>\(svg.out)</svg>"
    try! text.write(to: folder.appendingPathComponent(name.replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: ":", with: "-") + ".svg"), atomically: true, encoding: .utf8)
}

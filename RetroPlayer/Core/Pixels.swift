import Foundation

/// A low-resolution display, drawn dot by dot as the real ones were. Dot 0 is off; the others pick a colour from `inks`.
struct Pixels: Equatable, Sendable {
    let width: Int
    let height: Int
    private(set) var dots: [UInt8]
    /// Colours of dots 1 and up. Dot 0 shows whatever is behind.
    var inks: [Tint]
    /// Dots outside this are left alone.
    var clip: (x: Range<Int>, y: Range<Int>)

    init(_ width: Int, _ height: Int, _ inks: [Tint]) {
        self.width = width
        self.height = height
        self.inks = inks
        dots = Array(repeating: 0, count: width * height)
        clip = (0..<width, 0..<height)
    }

    static func == (a: Pixels, b: Pixels) -> Bool { a.width == b.width && a.dots == b.dots && a.inks == b.inks }

    subscript(x: Int, y: Int) -> UInt8 {
        get { x >= 0 && x < width && y >= 0 && y < height ? dots[y * width + x] : 0 }
        set { if clip.x.contains(x), clip.y.contains(y), x >= 0, x < width, y >= 0, y < height { dots[y * width + x] = newValue } }
    }

    mutating func fill(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ ink: UInt8 = 1) {
        guard w > 0, h > 0 else { return }
        for row in y..<(y + h) { for column in x..<(x + w) { self[column, row] = ink } }
    }

    mutating func frame(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ ink: UInt8 = 1, round: Bool = false) {
        let r = round ? 1 : 0
        fill(x + r, y, w - 2 * r, 1, ink)
        fill(x + r, y + h - 1, w - 2 * r, 1, ink)
        fill(x, y + r, 1, h - 2 * r, ink)
        fill(x + w - 1, y + r, 1, h - 2 * r, ink)
    }

    /// Swaps lit and unlit dots.
    mutating func invert(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ ink: UInt8 = 1) {
        for row in y..<(y + h) { for column in x..<(x + w) { self[column, row] = self[column, row] == 0 ? ink : 0 } }
    }

    /// A small picture. Rows are split by spaces; "#" is lit, "o" is forced dark, and anything else is left alone.
    mutating func picture(_ art: String, _ x: Int, _ y: Int, _ ink: UInt8 = 1, flipped: Bool = false) {
        for (row, line) in PixelFont.rows(art).enumerated() {
            for (column, dot) in (flipped ? String(line.reversed()) : line).enumerated() {
                if dot == "#" { self[x + column, y + row] = ink } else if dot == "o" { self[x + column, y + row] = 0 }
            }
        }
    }

    /// Writes from a top left corner and returns where the next letter would go.
    @discardableResult
    mutating func text(_ words: String, _ x: Int, _ y: Int, _ font: PixelFont, _ ink: UInt8 = 1) -> Int {
        var x = x
        for letter in words {
            let glyph = font.glyph(letter)
            if x > clip.x.upperBound { break }
            if x + glyph.width >= clip.x.lowerBound {
                for (row, bits) in glyph.rows.enumerated() where bits != 0 {
                    for column in 0..<16 where bits & (0x8000 >> column) != 0 { self[x + column, y + row] = ink }
                }
            }
            x += glyph.width
        }
        return x
    }

    /// Writes inside a box, cutting off what doesn't fit or, given a time, sliding it past. Returns whether it is sliding.
    @discardableResult
    mutating func text(_ words: String, in x: Int, _ y: Int, _ w: Int, _ font: PixelFont, _ side: Drawing.Side = .leading, _ ink: UInt8 = 1,
                       slide time: TimeInterval? = nil) -> Bool {
        let length = font.width(words) - 1
        guard length > w else {
            let gap = side == .leading ? 0 : side == .centre ? (w - length) / 2 : w - length
            text(words, x + gap, y, font, ink)
            return false
        }
        let old = clip
        clip = (max(old.x.lowerBound, x)..<max(min(old.x.upperBound, x + w), max(old.x.lowerBound, x)), old.y)
        defer { clip = old }
        guard let time else {
            var short = words
            while !short.isEmpty, font.width(short + "...") - 1 > w { short.removeLast() }
            text(short.trimmingCharacters(in: .whitespaces) + "...", x, y, font, ink)
            return false
        }
        let gap = 18, offset = Int(Slide.offset(after: time, width: Double(length + gap), speed: 22))
        text(words, text(words, x - offset, y, font, ink) + gap, y, font, ink)
        return true
    }

    /// Runs of equal dots, for drawing them as few boxes as possible.
    func runs(_ body: (_ x: Int, _ y: Int, _ length: Int, _ ink: Tint) -> Void) {
        for y in 0..<height {
            var x = 0
            while x < width {
                let dot = dots[y * width + x]
                var end = x + 1
                while end < width, dots[y * width + end] == dot { end += 1 }
                if dot != 0, Int(dot) <= inks.count { body(x, y, end - x, inks[Int(dot) - 1]) }
                x = end
            }
        }
    }
}

struct PixelFont: Sendable {
    struct Glyph: Sendable {
        /// Including the space after it.
        var width: Int
        /// From the top, with the leftmost dot in the highest bit.
        var rows: [UInt16]
    }

    var ascent: Int
    var height: Int
    private var glyphs: [Character: Glyph]
    /// Height of small letters, to know where accents go.
    private var small: Int

    /// Draws letters no font here has, such as Japanese ones. The app fills this in, given a letter and a height.
    nonisolated(unsafe) static var outside: ((Character, Int) -> Glyph?)?
    nonisolated(unsafe) private static var known: [String: Glyph] = [:]

    func width(_ words: String) -> Int { words.reduce(0) { $0 + glyph($1).width } }

    func glyph(_ letter: Character) -> Glyph {
        if let glyph = glyphs[letter] { return glyph }
        switch letter {
        case "’", "‘", "´", "`": return glyph("'")
        case "“", "”": return glyph("\"")
        case "–", "—", "‐", "−": return glyph("-")
        case "\u{A0}", "\n": return glyph(" ")
        case "ß": return glyph("B")
        case "ø": return glyph("o")
        case "Ø": return glyph("O")
        case "æ": return glyph("a")
        case "ł": return glyph("l")
        case "ı": return glyph("i")
        default: break
        }
        // An accented letter is the plain one with a mark over it.
        let parts = Array(String(letter).decomposedStringWithCanonicalMapping.unicodeScalars)
        if parts.count > 1, let base = glyphs[Character(parts[0])] {
            var glyph = base
            let top = max(ascent - (parts[0].properties.isUppercase ? (glyphs["H"]?.rows.first { $0 != 0 } == nil ? 0 : capHeight) : small) - 3, 0)
            if parts[0] == "i" || parts[0] == "j" { for row in 0..<(ascent - small) where row < glyph.rows.count { glyph.rows[row] = 0 } }
            while glyph.rows.count < top + 2 { glyph.rows.append(0) }
            let middle = max((glyph.width - 1) / 2 - 1, 0)
            for (row, mark) in Self.marks(parts[1]).enumerated() where top + row < glyph.rows.count { glyph.rows[top + row] |= mark >> middle }
            return glyph
        }
        let key = "\(letter)\(height)"
        if let glyph = Self.known[key] { return glyph }
        let box: [UInt16] = [0xF800, 0x8800, 0x8800, 0x8800, 0x8800, 0x8800, 0xF800]
        let glyph = Self.outside?(letter, height) ?? Glyph(width: 6, rows: Array(repeating: 0, count: max(ascent - box.count, 0)) + box)
        Self.known[key] = glyph
        return glyph
    }

    private var capHeight: Int { ascent - (glyphs["H"]?.rows.firstIndex { $0 != 0 } ?? 0) }

    private static func marks(_ accent: Unicode.Scalar) -> [UInt16] {
        switch accent.value {
        case 0x300: [0x8000, 0x4000] // grave
        case 0x301, 0x30B: [0x4000, 0x8000] // acute
        case 0x302: [0x4000, 0xA000] // circumflex
        case 0x303: [0x5000, 0xA000] // tilde
        case 0x304: [0, 0xE000]
        case 0x308: [0, 0xA000] // diaeresis
        case 0x30A: [0x4000, 0x4000] // ring
        case 0x306, 0x30C: [0xA000, 0x4000] // caron
        case 0x307: [0, 0x4000]
        default: []
        }
    }

    // MARK: Fonts

    static let plain10 = PixelFont(PixelFontData.plain10)
    static let bold10 = PixelFont(PixelFontData.bold10)
    static let plain12 = PixelFont(PixelFontData.plain12)
    static let bold12 = PixelFont(PixelFontData.bold12)
    static let bold14 = PixelFont(PixelFontData.bold14)
    static let bold16 = PixelFont(PixelFontData.bold16)
    /// Letters of 4 by 6 dots in cells of 5 by 7, all the same width.
    static let dots = PixelFont(PixelFontData.dots)
    static let fixed13 = PixelFont(PixelFontData.fixed13)

    private init(_ data: (ascent: Int, height: Int, letters: String)) {
        ascent = data.ascent
        height = data.height
        glyphs = [:]
        for entry in data.letters.split(separator: " ") {
            let part = entry.split(separator: ",", omittingEmptySubsequences: false)
            guard part.count == 3, let code = UInt32(part[0]), let scalar = Unicode.Scalar(code), let width = Int(part[1]) else { continue }
            let digits = Array(part[2])
            glyphs[Character(scalar)] = Glyph(width: width, rows: stride(from: 0, to: digits.count - 3, by: 4).map { UInt16(String(digits[$0..<($0 + 4)]), radix: 16) ?? 0 })
        }
        small = ascent - (glyphs["x"]?.rows.firstIndex { $0 != 0 } ?? 0)
    }

    /// Splits rows, repeating those that end in a star and a number.
    static func rows(_ art: String) -> [String] {
        art.split(separator: " ").flatMap { row -> [String] in
            let part = row.split(separator: "*")
            return Array(repeating: String(part[0]), count: part.count > 1 ? Int(part[1]) ?? 1 : 1)
        }
    }

    /// Letters drawn as rows of dots. "@2" after the letter leaves two rows empty above it.
    private init(ascent: Int, height: Int, small: Int, art: String, shorter: Bool = false, changes: String = "") {
        self.ascent = ascent
        self.height = height
        self.small = small
        glyphs = [" ": Glyph(width: 4, rows: [])]
        for (text, trims) in [(art, shorter), (changes, false)] {
            for line in text.split(separator: "\n") {
                guard let letter = line.first, let mark = line.dropFirst().firstIndex(of: "=") else { continue }
                var skip = Int(line[line.index(line.startIndex, offsetBy: 1)..<mark].dropFirst()) ?? 0
                var rows = Self.rows(String(line[line.index(after: mark)...]))
                if trims {
                    // One row less, taken from the longest straight stretch above the baseline.
                    var best = (start: 0, length: 0), start = 0
                    for index in 1...rows.count where index == rows.count || rows[index] != rows[start] {
                        if skip + start < 9, index - start >= best.length { best = (start, index - start) }
                        start = index
                    }
                    if best.length > 1 { rows.remove(at: best.start) } else if skip > 0 { skip -= 1 }
                }
                glyphs[letter] = Glyph(width: (rows.map(\.count).max() ?? 0) + 1, rows: Array(repeating: 0, count: skip) + rows.map { row in
                    row.enumerated().reduce(UInt16(0)) { $0 | ($1.element == "#" ? 0x8000 >> $1.offset : 0) }
                })
            }
        }
    }

    /// Drawn for this app after the menus of the first iPods: heavy upright strokes, thin level ones.
    static let menu = PixelFont(ascent: 9, height: 12, small: 7, art: letters)
    /// The same for the iPod mini, one row lower.
    static let mini = PixelFont(ascent: 8, height: 11, small: 6, art: letters, shorter: true, changes: """
        w@2=##.##.##*3 ########*2 .##..##.
        x@2=##..## ##..## .####. .####. ##..## ##..##
        y@2=##..##*3 .####. .####. ..##.. ..##.. .##...
        s@2=.##### ##.... ####.. ..#### ....## #####.
        k=##.... ##.... ##..## ##.##. ####.. ####.. ##.##. ##..##
        V=##..##*5 .####. .####. ..##..
        """)

    private static let letters = """
        A=.####. ##..##*3 ###### ##..##*4
        B=#####. ##..##*3 #####. ##..##*3 #####.
        C=.####. ##..## ##....*5 ##..## .####.
        D=#####. ##..##*7 #####.
        E=##### ##...*3 ####. ##...*3 #####
        F=##### ##...*3 ####. ##...*4
        G=.####. ##..## ##....*2 ##.### ##..##*3 .#####
        H=##..##*4 ###### ##..##*4
        I=##*9
        J=....##*6 ##..##*2 .####.
        K=##..##*2 ##.##. ####.. ###... ####.. ##.##. ##..##*2
        L=##...*8 #####
        M=##......## ###....### ####..#### ##.####.## ##..##..## ##......##*4
        N=##...## ###..## ####.## ##.#### ##..### ##...##*4
        O=.####. ##..##*7 .####.
        P=#####. ##..##*4 #####. ##....*3
        Q=.####. ##..##*6 ##.##. .##.##
        R=#####. ##..##*3 #####. ##..##*4
        S=.####. ##..## ##....*2 .####. ....##*2 ##..## .####.
        T=###### ..##..*8
        U=##..##*8 .####.
        V=##..##*6 .####.*2 ..##..
        W=##..##..##*7 .########. ..##..##..
        X=##..##*3 .####. ..##.. .####. ##..##*3
        Y=##..##*4 .####. ..##..*4
        Z=###### ....##*2 ...##. ..##.. .##... ##....*2 ######
        a@2=.####. ....## .##### ##..##*3 .#####
        b=##....*2 #####. ##..##*5 #####.
        c@2=.####. ##..## ##....*3 ##..## .####.
        d=....##*2 .##### ##..##*5 .#####
        e@2=.####. ##..##*2 ###### ##.... ##..## .####.
        f=..### .##.. ##### .##..*6
        g@2=.##### ##..##*5 .##### ....##*2 .####.
        h=##....*2 #####. ##..##*6
        i=## .. ##*7
        j=...## ..... ...##*7 ...##*2 ####.
        k=##....*2 ##..##*2 ##.##. ####.. ##.##. ##..##*2
        l=##*9
        m@2=#########. ##..##..##*6
        n@2=#####. ##..##*6
        o@2=.####. ##..##*5 .####.
        p@2=#####. ##..##*5 #####. ##....*3
        q@2=.##### ##..##*5 .##### ....##*3
        r@2=##.## #####  ##...*5
        s@2=.####. ##..## ##.... .####. ....## ##..## .####.
        t=.##..*2 ##### .##..*5 ..###
        u@2=##..##*6 .#####
        v@2=##..##*5 .####. ..##..
        w@2=##..##..##*5 ##########  .###..##.
        x@2=##..##*2 ##..## .####. ##..##*3
        y@2=##..##*6 .##### ....##*2 .####.
        z@2=###### ....## ...##. ..##.. .##... ##.... ######
        0=.####. ##..##*7 .####.
        1=..## .### #### ..##*6
        2=.####. ##..## ....##*2 ...##. ..##.. .##... ##.... ######
        3=.####. ##..## ....##*2 ..###. ....##*2 ##..## .####.
        4=....##. ...###. ..####. .##.##. ##..##. ####### ....##.*3
        5=###### ##....*2 #####. ....##*3 ##..## .####.
        6=..###. .##... ##.... #####. ##..##*4 .####.
        7=###### ....##*2 ...##.*2 ..##..*4
        8=.####. ##..##*3 .####. ##..##*3 .####.
        9=.####. ##..##*4 .##### ....## ...##. .###..
        .@7=##*2
        ,@7=.##*2 ##. #..
        :@3=##*2 .. .. ##*2
        ;@3=.##*2 ... ... .##*2 ##.
        !=##*6 .. ##*2
        ?=.####. ##..## ....##*2 ...##. ..##..*2 ...... ..##..
        '=##*2 .#
        "=##.##*2 .#..#
        (=..## .##. ##..*7 .##. ..##
        )=##.. .##. ..##*7 .##. ##..
        [=### ##.*9 ###
        ]=### .##*9 ###
        -@4=#####
        _@10=######
        +@2=..##.. ..##.. ###### ###### ..##.. ..##..
        =@3=##### ..... ..... #####
        /=....## ....## ...##. ...##. ..##.. .##... .##... ##.... ##....
        &=.###... ##.##.. ##.##.. .###... ####.## ##.###. ##..##. ##.###. .###.##
        *=#.#.# .###. ##### .###. #.#.#
        #=..##.## ..##.## ####### .##.##. .##.##. ####### ##.##.. ##.##..
        %=.##...## #..#.##. #..###.. .##.#... ..##.##. .##.#..# ##..#..# #....##.
        @=.#####. #.....# #.###.# #.#.#.# #.####. #...... .#####.
        <@1=...## ..##. .##.. ##... .##.. ..##. ...##
        >@1=##... .##.. ..##. ...## ..##. .##.. ##...
        $=..##.. .##### ##.... ##.... .####. ....## ....## #####. ..##..
        |=##*11
        """
}

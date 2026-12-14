import Foundation

enum TextAlign { case left, center, right }

/// A hand-built 5x7 bitmap font. Every piece of text in the game goes through this.
enum PixelFont {
    private static let glyphs: [Character: [UInt8]] = [
        " ": [0, 0, 0, 0, 0, 0, 0],
        "A": [0b01110, 0b10001, 0b10001, 0b11111, 0b10001, 0b10001, 0b10001],
        "B": [0b11110, 0b10001, 0b10001, 0b11110, 0b10001, 0b10001, 0b11110],
        "C": [0b01110, 0b10001, 0b10000, 0b10000, 0b10000, 0b10001, 0b01110],
        "D": [0b11110, 0b10001, 0b10001, 0b10001, 0b10001, 0b10001, 0b11110],
        "E": [0b11111, 0b10000, 0b10000, 0b11110, 0b10000, 0b10000, 0b11111],
        "F": [0b11111, 0b10000, 0b10000, 0b11110, 0b10000, 0b10000, 0b10000],
        "G": [0b01110, 0b10001, 0b10000, 0b10111, 0b10001, 0b10001, 0b01111],
        "H": [0b10001, 0b10001, 0b10001, 0b11111, 0b10001, 0b10001, 0b10001],
        "I": [0b11111, 0b00100, 0b00100, 0b00100, 0b00100, 0b00100, 0b11111],
        "J": [0b00111, 0b00010, 0b00010, 0b00010, 0b00010, 0b10010, 0b01100],
        "K": [0b10001, 0b10010, 0b10100, 0b11000, 0b10100, 0b10010, 0b10001],
        "L": [0b10000, 0b10000, 0b10000, 0b10000, 0b10000, 0b10000, 0b11111],
        "M": [0b10001, 0b11011, 0b10101, 0b10101, 0b10001, 0b10001, 0b10001],
        "N": [0b10001, 0b11001, 0b10101, 0b10011, 0b10001, 0b10001, 0b10001],
        "O": [0b01110, 0b10001, 0b10001, 0b10001, 0b10001, 0b10001, 0b01110],
        "P": [0b11110, 0b10001, 0b10001, 0b11110, 0b10000, 0b10000, 0b10000],
        "Q": [0b01110, 0b10001, 0b10001, 0b10001, 0b10101, 0b10010, 0b01101],
        "R": [0b11110, 0b10001, 0b10001, 0b11110, 0b10100, 0b10010, 0b10001],
        "S": [0b01111, 0b10000, 0b10000, 0b01110, 0b00001, 0b00001, 0b11110],
        "T": [0b11111, 0b00100, 0b00100, 0b00100, 0b00100, 0b00100, 0b00100],
        "U": [0b10001, 0b10001, 0b10001, 0b10001, 0b10001, 0b10001, 0b01110],
        "V": [0b10001, 0b10001, 0b10001, 0b10001, 0b10001, 0b01010, 0b00100],
        "W": [0b10001, 0b10001, 0b10001, 0b10101, 0b10101, 0b11011, 0b10001],
        "X": [0b10001, 0b10001, 0b01010, 0b00100, 0b01010, 0b10001, 0b10001],
        "Y": [0b10001, 0b10001, 0b01010, 0b00100, 0b00100, 0b00100, 0b00100],
        "Z": [0b11111, 0b00001, 0b00010, 0b00100, 0b01000, 0b10000, 0b11111],
        "0": [0b01110, 0b10001, 0b10011, 0b10101, 0b11001, 0b10001, 0b01110],
        "1": [0b00100, 0b01100, 0b00100, 0b00100, 0b00100, 0b00100, 0b01110],
        "2": [0b01110, 0b10001, 0b00001, 0b00010, 0b00100, 0b01000, 0b11111],
        "3": [0b11110, 0b00001, 0b00001, 0b01110, 0b00001, 0b00001, 0b11110],
        "4": [0b00010, 0b00110, 0b01010, 0b10010, 0b11111, 0b00010, 0b00010],
        "5": [0b11111, 0b10000, 0b11110, 0b00001, 0b00001, 0b10001, 0b01110],
        "6": [0b00110, 0b01000, 0b10000, 0b11110, 0b10001, 0b10001, 0b01110],
        "7": [0b11111, 0b00001, 0b00010, 0b00100, 0b01000, 0b01000, 0b01000],
        "8": [0b01110, 0b10001, 0b10001, 0b01110, 0b10001, 0b10001, 0b01110],
        "9": [0b01110, 0b10001, 0b10001, 0b01111, 0b00001, 0b00010, 0b01100],
        ".": [0b00000, 0b00000, 0b00000, 0b00000, 0b00000, 0b01100, 0b01100],
        ",": [0b00000, 0b00000, 0b00000, 0b00000, 0b00110, 0b00100, 0b01000],
        "!": [0b00100, 0b00100, 0b00100, 0b00100, 0b00100, 0b00000, 0b00100],
        "?": [0b01110, 0b10001, 0b00001, 0b00010, 0b00100, 0b00000, 0b00100],
        ":": [0b00000, 0b00100, 0b00100, 0b00000, 0b00100, 0b00100, 0b00000],
        ";": [0b00000, 0b00100, 0b00100, 0b00000, 0b00100, 0b00100, 0b01000],
        "-": [0b00000, 0b00000, 0b00000, 0b11111, 0b00000, 0b00000, 0b00000],
        "+": [0b00000, 0b00100, 0b00100, 0b11111, 0b00100, 0b00100, 0b00000],
        "/": [0b00001, 0b00010, 0b00010, 0b00100, 0b01000, 0b01000, 0b10000],
        "(": [0b00010, 0b00100, 0b01000, 0b01000, 0b01000, 0b00100, 0b00010],
        ")": [0b01000, 0b00100, 0b00010, 0b00010, 0b00010, 0b00100, 0b01000],
        "[": [0b01110, 0b01000, 0b01000, 0b01000, 0b01000, 0b01000, 0b01110],
        "]": [0b01110, 0b00010, 0b00010, 0b00010, 0b00010, 0b00010, 0b01110],
        "<": [0b00010, 0b00100, 0b01000, 0b10000, 0b01000, 0b00100, 0b00010],
        ">": [0b01000, 0b00100, 0b00010, 0b00001, 0b00010, 0b00100, 0b01000],
        "=": [0b00000, 0b00000, 0b11111, 0b00000, 0b11111, 0b00000, 0b00000],
        "'": [0b00100, 0b00100, 0b00000, 0b00000, 0b00000, 0b00000, 0b00000],
        "\"": [0b01010, 0b01010, 0b00000, 0b00000, 0b00000, 0b00000, 0b00000],
        "%": [0b11001, 0b11010, 0b00010, 0b00100, 0b01000, 0b01011, 0b10011],
        "&": [0b01100, 0b10010, 0b10100, 0b01000, 0b10101, 0b10010, 0b01101],
        "*": [0b00000, 0b10101, 0b01110, 0b11111, 0b01110, 0b10101, 0b00000],
        "#": [0b01010, 0b01010, 0b11111, 0b01010, 0b11111, 0b01010, 0b01010],
        "_": [0b00000, 0b00000, 0b00000, 0b00000, 0b00000, 0b00000, 0b11111],
        "^": [0b00100, 0b01010, 0b10001, 0b00000, 0b00000, 0b00000, 0b00000],
        "~": [0b00000, 0b00000, 0b01000, 0b10101, 0b00010, 0b00000, 0b00000],
        "|": [0b00100, 0b00100, 0b00100, 0b00100, 0b00100, 0b00100, 0b00100],
    ]

    static func width(_ text: String, scale: Int = 1) -> Int {
        let n = text.count
        guard n > 0 else { return 0 }
        return n * 6 * scale - scale
    }

    static func height(scale: Int = 1) -> Int { 7 * scale }

    static func draw(_ fb: PixelBuffer, _ text: String, x: Int, y: Int, color: Pixel,
                     scale: Int = 1, align: TextAlign = .left, shadow: Pixel? = nil,
                     shadowOffset: Int? = nil) {
        let upper = text.uppercased()
        let w = width(upper, scale: scale)
        var startX = x
        switch align {
        case .left: break
        case .center: startX = x - w / 2
        case .right: startX = x - w
        }
        if let sh = shadow {
            drawRaw(fb, upper, x: startX + (shadowOffset ?? scale), y: y + (shadowOffset ?? scale), color: sh, scale: scale)
        }
        drawRaw(fb, upper, x: startX, y: y, color: color, scale: scale)
    }

    private static func drawRaw(_ fb: PixelBuffer, _ text: String, x: Int, y: Int, color: Pixel, scale: Int) {
        var cursor = x
        for ch in text {
            let rows = glyphs[ch] ?? glyphs[" "]!
            for (ri, bits) in rows.enumerated() {
                if bits == 0 { continue }
                for ci in 0..<5 where (bits & (1 << (4 - ci))) != 0 {
                    if scale == 1 {
                        fb.setPixel(cursor + ci, y + ri, color)
                    } else {
                        fb.rect(cursor + ci * scale, y + ri * scale, scale, scale, color)
                    }
                }
            }
            cursor += 6 * scale
        }
    }

    /// Text with a hard 1px outline in every direction and a drop shadow. Good for titles.
    static func drawOutlined(_ fb: PixelBuffer, _ text: String, x: Int, y: Int, color: Pixel,
                             outline: Pixel, shadow: Pixel? = nil, scale: Int = 5,
                             align: TextAlign = .left, ditherHighlight: Pixel? = nil) {
        let upper = text.uppercased()
        let w = width(upper, scale: scale)
        var startX = x
        switch align {
        case .left: break
        case .center: startX = x - w / 2
        case .right: startX = x - w
        }
        let o = max(1, scale / 2)
        if let sh = shadow {
            drawRaw(fb, upper, x: startX + o * 2, y: y + o * 2, color: sh, scale: scale)
        }
        let offs = [(-o, 0), (o, 0), (0, -o), (0, o), (-o, -o), (o, -o), (-o, o), (o, o)]
        for (ox, oy) in offs {
            drawRaw(fb, upper, x: startX + ox, y: y + oy, color: outline, scale: scale)
        }
        drawRaw(fb, upper, x: startX, y: y, color: color, scale: scale)
        if let hi = ditherHighlight {
            // Sprinkle a bright highlight along the top-left edges of every glyph block.
            var cursor = startX
            for ch in upper {
                let rows = glyphs[ch] ?? glyphs[" "]!
                for (ri, bits) in rows.enumerated() {
                    for ci in 0..<5 where (bits & (1 << (4 - ci))) != 0 {
                        let aboveOn = ri > 0 && (rows[ri - 1] & (1 << (4 - ci))) != 0
                        let leftOn = ci > 0 && (bits & (1 << (4 - (ci - 1)))) != 0
                        if !aboveOn || !leftOn {
                            if scale >= 2 {
                                fb.rect(cursor + ci * scale, y + ri * scale, scale, max(1, scale / 3), hi)
                            }
                        }
                    }
                }
                cursor += 6 * scale
            }
        }
    }

    static func drawWrapped(_ fb: PixelBuffer, _ lines: [String], x: Int, y: Int, lineHeight: Int,
                            color: Pixel, scale: Int = 1, align: TextAlign = .left,
                            shadow: Pixel? = nil) {
        for (i, line) in lines.enumerated() {
            draw(fb, line, x: x, y: y + i * lineHeight, color: color, scale: scale, align: align, shadow: shadow)
        }
    }
}

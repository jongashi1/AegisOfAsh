import Foundation
import CoreGraphics

// MARK: - Mirrored pixel canvas

/// Draws in local pixel coordinates around a character's feet (y = 0 is the ground, negative is up).
/// Positive local x is "forward"; when facing == -1 the canvas mirrors around the origin.
struct PixelCanvas {
    let fb: PixelBuffer
    let ox: Int
    let oy: Int
    let facing: Int
    var flash = false
    var flashColor: Pixel = 0xFFFF_FFFF
    var scale = 1

    @inline(__always) init(fb: PixelBuffer, ox: Int, oy: Int, facing: Int, flash: Bool = false, scale: Int = 1) {
        self.fb = fb
        self.ox = ox
        self.oy = oy
        self.facing = facing
        self.flash = flash
        self.scale = scale
    }

    @inline(__always) func sx(_ lx: Int, _ w: Int = 1) -> Int {
        facing > 0 ? ox + lx * scale : ox - (lx + w) * scale
    }

    @inline(__always) mutating func px(_ lx: Int, _ ly: Int, _ c: Pixel) {
        let color = flash ? flashColor : c
        if scale == 1 {
            fb.setPixel(sx(lx), oy + ly, color)
        } else {
            fb.rect(sx(lx, 1), oy + ly * scale, scale, scale, color)
        }
    }

    @inline(__always) mutating func rect(_ lx: Int, _ ly: Int, _ w: Int, _ h: Int, _ c: Pixel) {
        fb.rect(sx(lx, w), oy + ly * scale, w * scale, h * scale, flash ? flashColor : c)
    }

    @inline(__always) mutating func blendRect(_ lx: Int, _ ly: Int, _ w: Int, _ h: Int, _ c: Pixel, _ a: UInt8) {
        fb.blendRect(sx(lx, w), oy + ly * scale, w * scale, h * scale, c, a)
    }

    @inline(__always) mutating func hLine(_ lx: Int, _ ly: Int, _ w: Int, _ c: Pixel) {
        rect(lx, ly, w, 1, c)
    }

    /// A pixel line stretched into a thick local-space stroke.
    mutating func thickLine(_ x0: Int, _ y0: Int, _ x1: Int, _ y1: Int, _ thickness: Int, _ c: Pixel) {
        let steps = max(abs(x1 - x0), abs(y1 - y0), 1)
        for s in 0...steps {
            let t = Double(s) / Double(steps)
            let x = Int(round(Double(x0) + Double(x1 - x0) * t))
            let y = Int(round(Double(y0) + Double(y1 - y0) * t))
            let half = thickness / 2
            rect(x - half, y - half, thickness, thickness, c)
        }
    }
}

// MARK: - Floating text & general helpers

func drawWorldShadow(_ fb: PixelBuffer, cx: Int, y: Int, width: Int, alpha: UInt8 = 86) {
    fb.blendRect(cx - width / 2, y - 1, width, 2, rgb(0x05030A), alpha)
    fb.blendRect(cx - width / 2 + 2, y - 2, width - 4, 1, rgb(0x05030A), UInt8(Double(alpha) * 0.6))
}

func drawGlow(_ fb: PixelBuffer, cx: Int, cy: Int, radius: Int, color: Pixel, strength: UInt8) {
    // Layered additive-looking halo made from translucent circles.
    fb.blendCircle(cx, cy, radius, color, UInt8(Double(strength) * 0.35))
    fb.blendCircle(cx, cy, Int(Double(radius) * 0.66), color, UInt8(Double(strength) * 0.55))
    fb.blendCircle(cx, cy, Int(Double(radius) * 0.38), color, strength)
}

/// Chunky pixel flame used by torches and shrines.
func drawFlame(_ fb: PixelBuffer, cx: Int, baseY: Int, time: Double, seed: Double, outer: Pixel, core: Pixel,
               withGlow: Bool = true, glowColor: Pixel? = nil, scale: Int = 1) {
    if withGlow {
        drawGlow(fb, cx: cx, cy: baseY - 5 * scale, radius: 16 * scale, color: glowColor ?? outer, strength: 30)
    }
    let t = time * 11.0 + seed
    let sway = Int(round(sin(t) * 1.4))
    let flick = Int(round(sin(t * 1.9 + 0.7) * 1.0))
    let outerRows: [(Int, Int, Int)] = [
        // dy, width, xOffset
        (0, 6, sway / 2), (1, 8, 0), (2, 8, 0), (3, 6, sway / 2), (4, 6, sway / 2),
        (5, 4, sway), (6, 4, sway), (7, 2, sway + flick), (8, 2, sway + flick), (9, 0, 0)
    ]
    for scaleStep in stride(from: 0, to: scale, by: 1) {
        for (dy, w, off) in outerRows where w > 0 {
            let px = cx + (off - w / 2) * scale
            let py = baseY - (dy + 1) * scale
            if FlashFlicker.shouldDraw(seed: seed, dy: dy, time: time) {
                fb.rect(px, py, w * scale, scale, outer)
            }
            _ = scaleStep
        }
    }
    // Hot core.
    let coreRows: [(Int, Int, Int)] = [(0, 4, 0), (1, 4, 0), (2, 4, 0), (3, 2, sway / 2), (4, 2, sway / 2), (5, 2, sway + flick / 2)]
    for (dy, w, off) in coreRows {
        let px = cx + (off - w / 2) * scale
        let py = baseY - (dy + 1) * scale
        fb.rect(px, py, w * scale, scale, core)
    }
    // Brightest tip pixel.
    fb.rect(cx + (sway - 1) * scale, baseY - 3 * scale, max(1, scale / 2), max(1, scale / 2), rgb(0xFFFFFF))
    // Occasional rising spark.
    let rise = Int((time * 18 + seed * 7).truncatingRemainder(dividingBy: 22))
    if rise < 8 {
        fb.blendPixel(cx + Int(sin(t * 2.2) * 3) * scale, baseY - (10 + rise) * scale, outer, UInt8(180 - rise * 20))
    }
}

enum FlashFlicker {
    static func shouldDraw(seed: Double, dy: Int, time: Double) -> Bool {
        // Only the top-most pixels flicker, keeping the flame body solid.
        if dy < 6 { return true }
        let n = sin(time * 23 + seed * 3.1 + Double(dy)) + sin(time * 13.7 + seed)
        return n > -0.9
    }
}

/// Basic world-anchored wall torch.
func drawTorch(fb: PixelBuffer, worldX: CGFloat, worldY: CGFloat, cam: CGPoint, theme: ZoneTheme, time: Double, seed: Double) {
    let x = Int(round(worldX - cam.x))
    let y = Int(round(worldY - cam.y))
    // A stubby pillar plate so the sconce belongs to the dungeon wall.
    fb.rect(x - 7, y - 13, 15, 26, rgb(0x0D0B17))
    fb.rect(x - 6, y - 12, 13, 24, rgb(0x1B1830))
    fb.vLine(x - 6, y - 12, 24, rgb(0x2D2848))
    fb.vLine(x + 6, y - 12, 24, rgb(0x0C0A16))
    fb.hLine(x - 6, y - 12, 13, rgb(0x383056))
    fb.hLine(x - 6, y + 11, 13, rgb(0x0A0813))
    fb.blendHLine(x - 6, y - 3, 13, rgb(0x3B3458), 140)
    fb.blendHLine(x - 6, y + 5, 13, rgb(0x0B0916), 140)
    fb.pxSet(x - 4, y - 8, rgb(0x4A4068))
    fb.pxSet(x + 3, y + 2, rgb(0x4A4068))
    // Iron bracket and bowl.
    fb.rect(x - 1, y - 1, 2, 7, rgb(0x17121F))
    fb.rect(x - 4, y - 5, 8, 4, rgb(0x2A2233))
    fb.rect(x - 5, y - 6, 10, 2, rgb(0x4B3E55))
    fb.hLine(x - 4, y - 6, 8, rgb(0x77647D))
    drawFlame(fb, cx: x, baseY: y - 6, time: time, seed: seed, outer: theme.flameOuter, core: theme.flameCore,
              withGlow: true, glowColor: theme.glow, scale: 1)
}

// MARK: - Sprites & icons

enum HeartIcon {
    // 9 x 8
    static let rows = [
        ".XX...XX.",
        "XXXX.XXXX",
        "XXXXXXXXX",
        "XXXXXXXXX",
        ".XXXXXXX.",
        "..XXXXX..",
        "...XXX...",
        "....X....",
    ]
}

func drawHeart(fb: PixelBuffer, x: Int, y: Int, filled: Bool, pulse: Bool = false) {
    let main: Pixel = filled ? (pulse ? rgb(0xFF8A72) : rgb(0xEA4E55)) : rgb(0x2A1C32)
    let hi: Pixel = filled ? rgb(0xFFC2A6) : rgb(0x3A2844)
    let shade: Pixel = filled ? rgb(0xA82C42) : rgb(0x1E1326)
    let outline: Pixel = rgb(0x120B19)
    // Pixel-art heart outline with shading.
    for (ry, row) in HeartIcon.rows.enumerated() {
        for (rx, ch) in row.enumerated() where ch == "X" {
            var c = main
            if ry == 0 { c = filled ? hi : outline }
            if rx <= 1 && ry <= 2 { c = filled ? hi : outline }
            if ry >= 5 || rx >= 7 { c = shade }
            fb.setPixel(x + rx, y + ry, c)
        }
    }
    // Inner bottom outline corners.
    fb.setPixel(x + 3, y + 7, outline)
    fb.setPixel(x + 5, y + 7, outline)
    if filled {
        fb.setPixel(x + 2, y + 1, rgb(0xFFF0DC))
        fb.setPixel(x + 1, y + 2, rgb(0xFFF0DC))
    }
}

enum SmallIcons {
    static let sword = [
        "....XXX..",
        "...XXXXX.",
        "..XXXXXX.",
        ".XXXXXX..",
        ".XXXXX...",
        "..XXX....",
        ".GXXX....",
        "GGXGG....",
        ".GGG.....",
        "..G.G....",
    ]
    static let shield = [
        ".XXXXXXX.",
        "XXXXXXXXX",
        "XX.XXX.XX",
        "XX.XXX.XX",
        "XXXXXXXXX",
        ".XXXXXXX.",
        ".XXXXXXX.",
        "..XXXXX..",
        "...XXX...",
        "....X....",
    ]
    static let mote = [
        "...X...",
        "..XXX..",
        ".XXXXX.",
        ".XXOXX.",
        "..XXX..",
        "...X...",
    ]
}

func drawSwordIcon(fb: PixelBuffer, x: Int, y: Int, upgraded: Bool) {
    let blade: Pixel = upgraded ? rgb(0xFFC56A) : rgb(0xA7B6CB)
    let bladeHi: Pixel = upgraded ? rgb(0xFFF2C4) : rgb(0xE9F2F5)
    let bladeDark: Pixel = upgraded ? rgb(0xC46A2E) : rgb(0x66768F)
    let guardColor: Pixel = upgraded ? rgb(0xFFE08A) : rgb(0x9A7A55)
    let grip: Pixel = rgb(0x4A3442)
    for (ry, row) in SmallIcons.sword.enumerated() {
        for (rx, ch) in row.enumerated() {
            let px = x + rx, py = y + ry
            switch ch {
            case "X":
                var c = blade
                if rx >= 3 && rx <= 5 && ry <= 2 { c = bladeHi }
                if rx <= 2 || ry >= 4 { c = bladeDark }
                fb.setPixel(px, py, c)
            case "G":
                fb.setPixel(px, py, ry >= 6 ? guardColor : grip)
            default: break
            }
        }
    }
    if upgraded {
        fb.setPixel(x + 8, y, rgb(0xFFFFFF))
        fb.setPixel(x + 9, y, rgb(0xFFE9A8))
        fb.setPixel(x + 2, y - 1, rgb(0xFFE9A8))
    }
}

func drawShieldIcon(fb: PixelBuffer, x: Int, y: Int, upgraded: Bool) {
    let rim: Pixel = upgraded ? rgb(0xFFE08A) : rgb(0x7F97B8)
    let rimDark: Pixel = upgraded ? rgb(0xB8772E) : rgb(0x4E6482)
    let face: Pixel = upgraded ? rgb(0xFFF1C6) : rgb(0x4E6482)
    let faceDark: Pixel = upgraded ? rgb(0xE5B252) : rgb(0x3A4D68)
    let gem: Pixel = upgraded ? rgb(0x7CFFF0) : rgb(0x9DAFC8)
    for (ry, row) in SmallIcons.shield.enumerated() {
        for (rx, ch) in row.enumerated() where ch == "X" {
            let px = x + rx, py = y + ry
            var c: Pixel
            let edge = rx == 0 || rx == 8 || ry == 0 || ry >= 7
            if ry == 0 && rx >= 2 && rx <= 6 { c = rimDark } else if edge { c = rim } else { c = face }
            if ry >= 5 { c = rimDark }
            if !edge && (ry >= 3 && ry <= 5) && (rx >= 3 && rx <= 5) { c = faceDark }
            fb.setPixel(px, py, c)
        }
    }
    // Central gem.
    fb.rect(x + 4, y + 3, 2, 3, gem)
    fb.setPixel(x + 4, y + 3, rgb(0xFFFFFF))
    if upgraded {
        fb.setPixel(x + 1, y + 2, rgb(0xFFFFFF))
        fb.setPixel(x + 2, y + 1, rgb(0xFFF8DA))
        fb.setPixel(x + 8, y + 1, rgb(0x8DF4FF))
    }
}

func drawMoteIcon(fb: PixelBuffer, x: Int, y: Int, color: Pixel) {
    for (ry, row) in SmallIcons.mote.enumerated() {
        for (rx, ch) in row.enumerated() where ch != "." {
            let c: Pixel = ch == "O" ? rgb(0xFFFFFF) : color
            fb.setPixel(x + rx, y + ry, c)
        }
    }
}

// MARK: - Pickups, shrines & world items

/// Draws a checkpoint shrine. `screenX` is the shrine centre, `floorScreenY` is the floor line.
func drawShrine(fb: PixelBuffer, screenX: Int, floorScreenY: Int, time: Double, active: Bool, theme: ZoneTheme) {
    let base = floorScreenY
    // Little stone pedestal.
    fb.rect(screenX - 8, base - 5, 16, 5, rgb(0x1C1728))
    fb.rect(screenX - 7, base - 5, 14, 3, rgb(0x3B344F))
    fb.rect(screenX - 6, base - 5, 12, 1, rgb(0x6A6084))
    fb.rect(screenX - 5, base - 8, 10, 3, rgb(0x2A2339))
    fb.rect(screenX - 4, base - 8, 8, 1, rgb(0x574C6C))
    // Ember bowl.
    fb.rect(screenX - 5, base - 10, 10, 2, rgb(0x463B5A))
    fb.rect(screenX - 4, base - 11, 8, 1, rgb(0x776789))
    fb.rect(screenX - 3, base - 10, 6, 1, active ? rgb(0x9FF6F0) : rgb(0xE0A65A))
    // Flickering flame.
    let outer: Pixel = active ? rgb(0x5FE6DF) : theme.flameOuter
    let core: Pixel = active ? rgb(0xEAFFFC) : theme.flameCore
    drawFlame(fb, cx: screenX, baseY: base - 10, time: time, seed: active ? 1.7 : 4.2, outer: outer, core: core,
              withGlow: true, glowColor: active ? rgb(0x6FF5EC) : theme.glow, scale: 1)
    // Tiny runes around the bowl when active.
    if active {
        let pulse = Int(time * 3) % 2
        fb.setPixel(screenX - 8, base - 12 + pulse, rgb(0x9FF6F0))
        fb.setPixel(screenX + 8, base - 12 + pulse, rgb(0x9FF6F0))
        fb.setPixel(screenX - 9, base - 8 - pulse, rgb(0x5FE6DF))
        fb.setPixel(screenX + 9, base - 8 - pulse, rgb(0x5FE6DF))
    }
}

func drawMote(fb: PixelBuffer, screenX: Int, screenY: Int, time: Double, seed: Double) {
    let bob = Int(round(sin(time * 3.0 + seed) * 2.0))
    let y = screenY + bob
    drawGlow(fb, cx: screenX, cy: y, radius: 10, color: rgb(0xFFB04A), strength: 42)
    // Wisp shape.
    let sway = Int(round(sin(time * 5 + seed) * 1.0))
    fb.rect(screenX - 2, y - 1, 4, 4, rgb(0xFF9A3C))
    fb.rect(screenX - 1, y - 4, 2, 3, rgb(0xFFB84D))
    fb.setPixel(screenX + sway, y - 5, rgb(0xFFD36A))
    fb.setPixel(screenX, y - 1, rgb(0xFFF3C4))
    fb.setPixel(screenX, y, rgb(0xFFFFFF))
    fb.setPixel(screenX, y + 1, rgb(0xFFD36A))
    // Orbiting sparkle.
    let a = time * 4.4 + seed
    let ox = Int(round(cos(a) * 7)), oy = Int(round(sin(a * 1.3) * 4))
    fb.setPixel(screenX + ox, y + oy, rgb(0xFFF6D0))
}

/// Draws either the Emberbrand whetstone or the Aegis Core resting on its altar.
func drawWorldItem(fb: PixelBuffer, kind: ItemKind, screenX: Int, screenY: Int, time: Double) {
    // Pedestal just under the floating relic.
    let pedY = screenY + 14
    fb.rect(screenX - 9, pedY, 18, 4, rgb(0x17121F))
    fb.rect(screenX - 8, pedY, 16, 3, rgb(0x393049))
    fb.rect(screenX - 7, pedY, 14, 1, rgb(0x6D5C84))
    fb.rect(screenX - 5, pedY + 4, 10, 2, rgb(0x241D30))
    fb.rect(screenX - 4, pedY + 4, 8, 1, rgb(0x473B5A))

    let bob = Int(round(sin(time * 2.6) * 2.0))
    let cy = screenY + bob

    switch kind {
    case .sword:
        drawGlow(fb, cx: screenX, cy: cy, radius: 26, color: rgb(0xFF8A2E), strength: 44)
        // A crystal whetstone: angular orange ember-stone.
        fb.rect(screenX - 5, cy - 3, 10, 6, rgb(0x8A3A20))
        fb.rect(screenX - 4, cy - 5, 8, 10, rgb(0xD9652B))
        fb.rect(screenX - 3, cy - 4, 6, 8, rgb(0xFF9B3D))
        fb.rect(screenX - 2, cy - 3, 3, 4, rgb(0xFFD36A))
        fb.rect(screenX - 1, cy - 2, 2, 3, rgb(0xFFF8DC))
        fb.rect(screenX - 6, cy - 1, 1, 3, rgb(0xFFB347))
        fb.rect(screenX + 5, cy - 2, 1, 4, rgb(0xB54A22))
        fb.setPixel(screenX + 1, cy + 2, rgb(0xFFE9A8))
        // Orbiting sparks.
        for k in 0..<3 {
            let a = time * 2.4 + Double(k) * 2.1
            let sx = screenX + Int(round(cos(a) * 14))
            let sy = cy + Int(round(sin(a * 1.4) * 6)) - 2
            fb.blendPixel(sx, sy, rgb(0xFFE9A8), 220)
        }
    case .shield:
        drawGlow(fb, cx: screenX, cy: cy, radius: 28, color: rgb(0x62E8F0), strength: 44)
        // A miniature Aegis crest, bright gold and cyan.
        let rowWidths = [12, 14, 14, 14, 14, 12, 12, 10, 8, 8, 6, 4, 2]
        for (i, w) in rowWidths.enumerated() {
            let ry = cy - 7 + i
            let start = screenX - w / 2
            let c: Pixel
            if i == 0 || i >= 10 { c = rgb(0xFFE08A) } else if i == 1 || i == 3 { c = rgb(0xFFF3C4) } else if i == 2 || i == 4 { c = rgb(0xE7B04E) } else if i >= 7 { c = rgb(0xC58A3D) } else { c = rgb(0xFFF3C4) }
            fb.rect(start, ry, w, 1, c)
        }
        fb.rect(screenX - 2, cy - 4, 5, 6, rgb(0x2FA8B5))
        fb.rect(screenX - 1, cy - 3, 3, 4, rgb(0x7CFFF0))
        fb.setPixel(screenX, cy - 2, rgb(0xFFFFFF))
        fb.setPixel(screenX + 1, cy - 1, rgb(0xD6FFFB))
        // Floating glints.
        for k in 0..<4 {
            let a = time * 1.7 + Double(k) * 1.57
            let sx = screenX + Int(round(cos(a) * 16))
            let sy = cy + Int(round(sin(a * 1.6) * 8)) - 1
            fb.setPixel(sx, sy, k % 2 == 0 ? rgb(0xFFFFFF) : rgb(0x8DF4FF))
        }
    }
}

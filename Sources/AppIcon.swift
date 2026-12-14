import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

/// Renders the 1024x1024 pixel-art app icon used to build AppIcon.icns.
func generateAppIcon(to path: String) -> Bool {
    let size = 1024
    let cs = CGColorSpaceCreateDeviceRGB()
    guard let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                              space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
    // Flip to a top-left origin so coordinates below read naturally.
    ctx.translateBy(x: 0, y: CGFloat(size))
    ctx.scaleBy(x: 1, y: -1)
    ctx.interpolationQuality = .none

    func color(_ hex: UInt32, _ a: CGFloat = 1) -> CGColor {
        CGColor(colorSpace: cs, components: [CGFloat((hex >> 16) & 0xFF) / 255, CGFloat((hex >> 8) & 0xFF) / 255, CGFloat(hex & 0xFF) / 255, a])!
    }
    func rect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ hex: UInt32, _ a: CGFloat = 1) {
        ctx.setFillColor(color(hex, a))
        ctx.fill(CGRect(x: x, y: y, width: w, height: h))
    }
    func polygon(_ pts: [(CGFloat, CGFloat)], _ hex: UInt32) {
        ctx.beginPath()
        ctx.move(to: CGPoint(x: pts[0].0, y: pts[0].1))
        for p in pts.dropFirst() { ctx.addLine(to: CGPoint(x: p.0, y: p.1)) }
        ctx.closePath()
        ctx.setFillColor(color(hex))
        ctx.fillPath()
    }

    // Rounded-square background.
    let full = CGRect(x: 0, y: 0, width: size, height: size)
    ctx.clear(full)
    let bgRect = CGRect(x: 52, y: 52, width: 920, height: 920)
    let bgPath = CGPath(roundedRect: bgRect, cornerWidth: 196, cornerHeight: 196, transform: nil)
    ctx.saveGState()
    ctx.addPath(bgPath)
    ctx.clip()
    let bgGrad = CGGradient(colorsSpace: cs, colors: [color(0x2B1D47), color(0x18122D), color(0x0B0816)] as CFArray, locations: [0, 0.55, 1])!
    ctx.drawLinearGradient(bgGrad, start: CGPoint(x: 512, y: 52), end: CGPoint(x: 512, y: 972), options: [])

    // Warm/cool glow behind the crest.
    let glowColors = [color(0xFF8A4A, 0.42), color(0x8A3FA0, 0.16), color(0x000000, 0.0)] as CFArray
    let glow = CGGradient(colorsSpace: cs, colors: glowColors, locations: [0, 0.5, 1])!
    ctx.drawRadialGradient(glow, startCenter: CGPoint(x: 512, y: 620), startRadius: 10,
                           endCenter: CGPoint(x: 512, y: 620), endRadius: 470, options: [])

    // Subtle pixel dither dots in the background.
    for i in 0..<70 {
        let h = hash2(i, 771)
        let x = 90 + CGFloat(h % 20) * 42
        let y = 90 + CGFloat((h >> 8) % 20) * 42
        rect(x, y, 8, 8, i % 3 == 0 ? 0xFFD36A : 0x8A7FB8, i % 3 == 0 ? 0.22 : 0.14)
    }

    // Ember specks around the crest.
    let embers: [(CGFloat, CGFloat, CGFloat, UInt32, CGFloat)] = [
        (196, 274, 16, 0xFFB347, 0.9), (240, 196, 10, 0xFFE08A, 0.85), (826, 238, 14, 0xFF8A4A, 0.85),
        (858, 366, 10, 0xFFD36A, 0.7), (176, 672, 12, 0xFF8A4A, 0.7), (842, 708, 16, 0xFFB347, 0.8),
        (762, 838, 10, 0xFFE08A, 0.7), (250, 862, 10, 0x8DF4FF, 0.65), (806, 150, 10, 0x8DF4FF, 0.6),
    ]
    for (x, y, s, c, a) in embers {
        rect(x, y, s, s, c, a)
        rect(x + s, y + s * 0.25, s * 0.4, s * 0.4, c, a * 0.6)
    }

    // --- Sword standing behind the shield ---
    // Tip and blade.
    let bladeOutline: [(CGFloat, CGFloat)] = [(512, 62), (548, 124), (548, 316), (476, 316), (476, 124)]
    polygon(bladeOutline, 0x120D1B)
    polygon([(512, 86), (534, 134), (534, 306), (490, 306), (490, 134)], 0xB9C6D8)
    polygon([(512, 86), (512, 306), (490, 306), (490, 134)], 0xE6EEF3)
    rect(496, 140, 8, 160, 0xFFFFFF, 0.85)
    rect(522, 132, 6, 170, 0x7C8BA3)
    rect(512, 98, 6, 204, 0x8D9BB2, 0.8)
    // Crossguard.
    rect(372, 288, 280, 40, 0x120D1B)
    rect(380, 294, 264, 28, 0xE5A93C)
    rect(380, 294, 264, 8, 0xFFD36A)
    rect(380, 314, 264, 8, 0x9C6324)
    rect(386, 300, 10, 12, 0xFFF3C4)
    rect(628, 300, 10, 12, 0xFFF3C4)

    // --- Pixel shield ---
    let cell: CGFloat = 28
    let cols = 17
    let rows = 21
    let originX = 512 - CGFloat(cols) * cell * 0.5
    let originY: CGFloat = 340
    let halfWidths = [8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 7, 7, 6, 6, 5, 4, 3, 2, 1, 1]
    func inShield(_ c: Int, _ r: Int) -> Bool {
        guard r >= 0, r < rows, c >= 0, c < cols else { return false }
        let hw = halfWidths[r]
        return abs(c - 8) <= hw - 1
    }
    for r in 0..<rows {
        for c in 0..<cols where inShield(c, r) {
            let x = originX + CGFloat(c) * cell
            let y = originY + CGFloat(r) * cell
            let isEdge = !inShield(c - 1, r) || !inShield(c + 1, r) || !inShield(c, r - 1) || !inShield(c, r + 1)
            var col: UInt32
            if isEdge {
                // Dark outline on the outermost bottom/right, bright gold everywhere else.
                if r >= 18 || c >= 14 { col = 0x8E5A26 } else if r <= 1 || c <= 2 { col = 0xFFE08A } else { col = 0xD89B3F }
            } else {
                col = 0xF0D48C
                if c <= 5 && r <= 7 { col = 0xFFF3C8 }
                if c >= 12 || r >= 14 { col = 0xD8AC5C }
                if (c + r) % 7 == 0 && c > 4 && r > 3 { col = 0xE6C376 }
            }
            rect(x, y, cell, cell, col)
        }
    }
    // Inner rim line (two cells in).
    for (c, r) in [(3, 2), (13, 2), (3, 9), (13, 9), (4, 14), (12, 14), (6, 17), (10, 17)] where inShield(c, r) {
        rect(originX + CGFloat(c) * cell + 8, originY + CGFloat(r) * cell + 8, 12, 12, 0xC79444, 0.8)
    }
    // Dark outline framing the shield's exterior.
    for r in 0..<rows {
        for c in 0..<cols where inShield(c, r) && (!inShield(c - 1, r) || !inShield(c + 1, r) || !inShield(c, r - 1) || !inShield(c, r + 1)) {
            let x = originX + CGFloat(c) * cell
            let y = originY + CGFloat(r) * cell
            if !inShield(c, r - 1) { rect(x, y, cell, 6, 0x120D1B, 0.85) }
            if !inShield(c - 1, r) { rect(x, y, 6, cell, 0x120D1B, 0.85) }
            if !inShield(c + 1, r) { rect(x + cell - 6, y, 6, cell, 0x120D1B, 0.85) }
            if !inShield(c, r + 1) { rect(x, y + cell - 6, cell, 6, 0x120D1B, 0.85) }
        }
    }
    // Center gem: dark diamond, cyan body, white glint.
    let gemCenter = CGPoint(x: originX + 8.5 * cell, y: originY + 8.5 * cell)
    let diamond: [(CGFloat, CGFloat)] = [(0, -86), (62, 0), (0, 96), (-62, 0)]
    polygon(diamond.map { (gemCenter.x + $0.0, gemCenter.y + $0.1) }, 0x120D1B)
    let inner: [(CGFloat, CGFloat)] = [(0, -68), (46, 0), (0, 76), (-46, 0)]
    polygon(inner.map { (gemCenter.x + $0.0, gemCenter.y + $0.1) }, 0x2FA8B5)
    let mid: [(CGFloat, CGFloat)] = [(0, -54), (32, 0), (0, 60), (-32, 0)]
    polygon(mid.map { (gemCenter.x + $0.0, gemCenter.y + $0.1) }, 0x7CFFF0)
    polygon([(gemCenter.x, gemCenter.y - 36), (gemCenter.x + 16, gemCenter.y - 2), (gemCenter.x, gemCenter.y + 20), (gemCenter.x - 16, gemCenter.y - 2)], 0xE9FFFC)
    rect(gemCenter.x - 10, gemCenter.y - 24, 14, 14, 0xFFFFFF)
    rect(gemCenter.x - 24, gemCenter.y - 4, 8, 8, 0xFFFFFF, 0.8)

    // Side highlight streaks on the shield face.
    rect(originX + 1.3 * cell, originY + 3.5 * cell, 10, 104, 0xFFFFFF, 0.55)
    rect(originX + 2.3 * cell, originY + 8.8 * cell, 8, 22, 0xFFFFFF, 0.4)
    rect(originX + 14.2 * cell, originY + 11.5 * cell, 8, 44, 0x8E5A26, 0.35)

    // --- Gold border around the rounded square ---
    ctx.restoreGState()
    ctx.addPath(bgPath)
    ctx.setStrokeColor(color(0xE5B45A, 0.95))
    ctx.setLineWidth(8)
    ctx.strokePath()
    ctx.addPath(CGPath(roundedRect: bgRect.insetBy(dx: 18, dy: 18), cornerWidth: 178, cornerHeight: 178, transform: nil))
    ctx.setStrokeColor(color(0x6B4A2A, 0.75))
    ctx.setLineWidth(4)
    ctx.strokePath()

    guard let image = ctx.makeImage() else { return false }
    let url = URL(fileURLWithPath: path)
    guard let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else { return false }
    CGImageDestinationAddImage(dest, image, nil)
    return CGImageDestinationFinalize(dest)
}

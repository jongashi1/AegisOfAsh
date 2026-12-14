import Foundation
import CoreGraphics

// MARK: - Shared backdrop helpers

private func fillVerticalStops(_ fb: PixelBuffer, stops: [(Double, Pixel)]) {
    guard stops.count >= 2 else { return }
    for y in 0..<fb.height {
        let t = Double(y) / Double(fb.height - 1)
        var idx = 0
        while idx + 1 < stops.count - 1 && t > stops[idx + 1].0 { idx += 1 }
        let a = stops[idx], b = stops[idx + 1]
        let local = max(0, min(1, (t - a.0) / max(0.0001, b.0 - a.0)))
        fb.hLine(0, y, fb.width, mixColor(a.1, b.1, local))
    }
}

private func drawStars(_ fb: PixelBuffer, camX: Int, time: Double, count: Int, seed: Int, top: Int, span: Int, tint: Pixel) {
    for i in 0..<count {
        let h = hash2(i, seed)
        let bx = Int(h % 640)
        let by = top + Int((h >> 9) % UInt32(span))
        let x = ((bx - Int(Double(camX) * 0.045)) % 520 + 520) % 520 - 20
        let tw = sin(time * (1.2 + Double(i % 5) * 0.3) + Double(i) * 1.7)
        if tw < -0.55 { continue }
        let c: Pixel = i % 7 == 0 ? rgb(0xFFE7C4) : tint
        fb.setPixel(x, by, c)
        if i % 13 == 0 {
            fb.setPixel(x + 1, by, withAlpha(c, 180))
            fb.setPixel(x - 1, by, withAlpha(c, 150))
            fb.setPixel(x, by + 1, withAlpha(c, 150))
        }
    }
}

private func drawMoon(_ fb: PixelBuffer, cx: Int, cy: Int, r: Int, core: Pixel, light: Pixel, shade: Pixel, glow: Pixel, strength: UInt8 = 34) {
    // Halo.
    for (rr, a) in [(r * 3 + 26, UInt8(Double(strength) * 0.30)), (r * 2 + 14, UInt8(Double(strength) * 0.5)), (r + 8, strength)] {
        fb.blendCircle(cx, cy, rr, glow, a)
    }
    fb.circle(cx, cy, r + 2, withAlpha(shade, 255))
    fb.circle(cx, cy, r, core)
    // Bright upper-left limb.
    for deg in 185...300 {
        let rad = Double(deg) * .pi / 180.0
        fb.setPixel(cx + Int(round(cos(rad) * Double(r - 1))), cy + Int(round(sin(rad) * Double(r - 1))), light)
        if deg % 3 == 0 {
            fb.setPixel(cx + Int(round(cos(rad) * Double(r - 2))), cy + Int(round(sin(rad) * Double(r - 2))), light)
        }
    }
    // Craters / seas.
    fb.blendCircle(cx + r / 4, cy + r / 5, max(2, r / 4), shade, 110)
    fb.blendCircle(cx - r / 3, cy - r / 5, max(1, r / 6), shade, 90)
    fb.blendCircle(cx + r / 7, cy - r / 2, max(1, r / 8), shade, 70)
    fb.blendCircle(cx - r / 5, cy + r / 3, max(1, r / 7), shade, 80)
    // A couple of sparkles hugging the limb.
    let tw = Int(floor(0.0)) // deterministic
    _ = tw
    fb.setPixel(cx - r - 4, cy - r / 2, rgb(0xFFF4D8))
    fb.setPixel(cx + r + 3, cy + r / 3, rgb(0xFFE8C0))
    fb.setPixel(cx + r / 2, cy - r - 5, rgb(0xFFF4D8))
}

private func drawCloudBands(_ fb: PixelBuffer, camX: Int, time: Double, yStart: Int, colorA: Pixel, colorB: Pixel, seed: Int) {
    for band in 0..<7 {
        let h = hash2(band, seed)
        let baseY = yStart + Int(h % 80)
        let len = 70 + Int((h >> 8) % 110)
        let drift = Int((time * (3.0 + Double(band % 3) * 1.5) + Double(camX) * 0.06 + Double((h >> 16) % 400))) % 700
        let x = drift - 110
        let c = band % 2 == 0 ? colorA : colorB
        fb.blendRect(x, baseY, len, 3, c, 46)
        fb.blendRect(x + 12, baseY - 3, len - 26, 2, c, 34)
        fb.blendRect(x + 24, baseY + 3, len - 40, 2, c, 28)
        fb.blendRect(x - 90 + 700, baseY, len, 3, c, 46)
    }
}

private func drawHills(_ fb: PixelBuffer, camX: Int, camY: Int, horizon: Int, parallax: Double, baseHeight: Double, amp: Double, color: Pixel, seed: Double) {
    let shift = Double(camX) * parallax
    for sx in 0..<fb.width {
        let wx = Double(sx) + shift
        let h = baseHeight + amp * sin(wx * 0.017 + seed) + amp * 0.42 * sin(wx * 0.043 + seed * 1.9) + amp * 0.18 * sin(wx * 0.09 + seed * 0.7)
        let y = horizon - Int(round(h))
        if y < fb.height { fb.vLine(sx, y, fb.height - y, color) }
    }
}

private func drawJaggedPeaks(_ fb: PixelBuffer, camX: Int, horizon: Int, parallax: Double, baseY: Int, height: Double, color: Pixel, seed: Double) {
    let shift = Double(camX) * parallax
    for sx in 0..<fb.width {
        let wx = Double(sx) + shift
        // Sharp mountain profile built from rectified sines.
        let a = abs(sin(wx * 0.012 + seed))
        let b = abs(sin(wx * 0.029 + seed * 1.7))
        let c = abs(sin(wx * 0.061 + seed * 0.4))
        let h = height * (0.55 * a + 0.3 * b + 0.15 * c)
        let y = baseY - Int(round(h))
        if y < fb.height { fb.vLine(sx, y, fb.height - y, color) }
    }
}

private func drawEmbers(_ fb: PixelBuffer, camX: Int, time: Double, count: Int, seed: Int, hot: Pixel, cool: Pixel, minY: Int = 20, maxY: Int = 262) {
    let span = maxY - minY
    for i in 0..<count {
        let h = hash2(i, seed)
        let baseX = Int(h % 520)
        let offsetY = Int((h >> 9) % UInt32(max(1, span)))
        let speed = 10.0 + Double((h >> 17) % 17)
        let rise = Int((time * speed + Double(offsetY)).truncatingRemainder(dividingBy: Double(span)))
        let y = maxY - rise
        let sway = Int(round(sin(time * 1.4 + Double(i) * 1.3) * 7.0))
        let x = ((baseX + Int(Double(camX) * 0.28) + sway) % 520 + 520) % 520 - 20
        let flick = sin(time * 6 + Double(i) * 2.1)
        let c = flick > 0.2 ? hot : cool
        fb.blendPixel(x, y, c, UInt8(90 + Int((h >> 24) % 110)))
        if i % 9 == 0 && flick > 0.4 { fb.blendPixel(x, y - 1, hot, 180) }
    }
}

private func drawDustMotes(_ fb: PixelBuffer, camX: Int, time: Double, count: Int, seed: Int, colors: [Pixel], speed: Double = 5.0) {
    for i in 0..<count {
        let h = hash2(i, seed)
        let bx = Int(h % 500)
        let by = Int((h >> 10) % 250)
        let drift = Int(round(sin(time * 0.7 + Double(i) * 1.4) * 14 + time * speed))
        let rise = Int(round((time * 4.0 + Double(by)).truncatingRemainder(dividingBy: 270)))
        let x = ((bx + Int(Double(camX) * 0.25) + drift) % 520 + 520) % 520 - 20
        let y = 270 - ((by + rise) % 280) + 5
        let c = colors[i % colors.count]
        fb.blendPixel(x, y, c, UInt8(60 + Int((h >> 20) % 120)))
    }
}

// MARK: - Silhouette structures

private func drawTower(_ fb: PixelBuffer, x: Int, baseY: Int, width w: Int, height h: Int, color: Pixel, highlight: Pixel?, lit: Pixel?, spire: Bool = true, seed: Int = 0) {
    guard h > 0, w > 0 else { return }
    fb.rect(x, baseY - h, w, h, color)
    if let hl = highlight {
        fb.vLine(x, baseY - h, h, hl)
    }
    if spire {
        // Pointed roof.
        let roofH = max(8, w * 2)
        for row in 0..<roofH {
            let frac = Double(roofH - row) / Double(roofH)
            let ww = max(1, Int(round(Double(w) * frac)))
            fb.rect(x + (w - ww) / 2, baseY - h - row, ww, 1, color)
        }
        // Tiny flag / finial.
        fb.rect(x + w / 2, baseY - h - roofH - 5, 1, 5, color)
        if let hl = highlight { fb.pxSet(x + w / 2 + 1, baseY - h - roofH - 3, hl) }
    } else {
        // Crenellations.
        for cx in stride(from: 0, to: w, by: 5) {
            fb.rect(x + cx, baseY - h - 3, 3, 3, color)
        }
    }
    if let l = lit {
        let hh = hash2(x, baseY + seed)
        let wx = x + 3 + Int(hh % UInt32(max(1, w - 6)))
        let wy = baseY - h + 8 + Int((hh >> 5) % UInt32(max(1, h / 3)))
        if wx > x + 1 && wx < x + w - 2 {
            fb.rect(wx, wy, 2, 3, l)
            fb.blendRect(wx - 2, wy - 2, 6, 7, l, 22)
        }
    }
}

private func drawRuinArch(_ fb: PixelBuffer, x: Int, baseY: Int, width w: Int, height h: Int, thickness: Int, color: Pixel, highlight: Pixel?) {
    // Two pillars.
    let pillarH = h - w / 2
    fb.rect(x, baseY - pillarH, thickness, pillarH, color)
    fb.rect(x + w - thickness, baseY - pillarH, thickness, pillarH, color)
    if let hl = highlight {
        fb.vLine(x, baseY - pillarH, pillarH, hl)
        fb.vLine(x + w - thickness, baseY - pillarH, pillarH, hl)
    }
    // Semicircular arch ring.
    let cx = x + w / 2, cy = baseY - pillarH
    let rx = w / 2, ry = max(6, w / 3)
    for deg in stride(from: 0, through: 180, by: 1) {
        let rad = Double(deg) * .pi / 180.0
        let px = cx + Int(round(cos(rad) * Double(rx)))
        let py = cy - Int(round(sin(rad) * Double(ry)))
        for t in 0..<thickness {
            let rr = Double(rx - t) / Double(rx)
            let px2 = cx + Int(round(cos(rad) * Double(rx - t)))
            let py2 = cy - Int(round(sin(rad) * Double(ry) * rr))
            fb.setPixel(px2, py2, color)
            _ = px; _ = py
        }
        if let hl = highlight {
            let px3 = cx + Int(round(cos(rad) * Double(rx - thickness)))
            let py3 = cy - Int(round(sin(rad) * Double(ry - thickness)))
            fb.setPixel(px3, py3, hl)
        }
    }
    // Keystone.
    fb.rect(cx - 2, cy - ry - 2, 4, 5, color)
}

private func drawPillarAndArch(_ fb: PixelBuffer, x: Int, topY: Int, bottomY: Int, pillarW: Int, color: Pixel, highlight: Pixel, archSpan: Int, broken: Bool = false) {
    var capY = topY
    if broken {
        capY = topY + 62
        // Jagged top.
        fb.rect(x, capY, pillarW, bottomY - capY, color)
        fb.rect(x, capY, pillarW / 2, 6, color)
        fb.rect(x + pillarW / 2, capY + 4, pillarW / 2, 5, color)
        fb.vLine(x, capY + 6, bottomY - capY - 6, highlight)
        return
    }
    fb.rect(x, topY, pillarW, bottomY - topY, color)
    fb.vLine(x, topY, bottomY - topY, highlight)
    fb.vLine(x + pillarW - 1, topY, bottomY - topY, highlight)
    // Base & capital.
    fb.rect(x - 3, topY - 4, pillarW + 6, 5, color)
    fb.rect(x - 3, bottomY - 6, pillarW + 6, 6, color)
    fb.hLine(x - 2, topY - 4, pillarW + 4, highlight)
    fb.hLine(x - 2, bottomY - 6, pillarW + 4, highlight)
    // Arch to the pillar on the right.
    let cx = x + pillarW + archSpan / 2
    let cy = topY + 2
    let rx = Double(archSpan) / 2.0
    let ry = min(Double(archSpan) * 0.42, 44.0)
    let steps = max(12, archSpan)
    for s in 0...steps {
        let t = Double(s) / Double(steps)
        let rad = Double.pi * t
        let ax = Int(round(Double(cx) - cos(rad) * rx))
        let ay = Int(round(Double(cy) - sin(rad) * ry))
        fb.rect(ax, ay - 5, 3, 8, color)
        if s % 4 == 0 { fb.setPixel(ax, ay - 5, highlight) }
    }
}

// MARK: - Zone backgrounds

func drawZoneBackground(fb: PixelBuffer, zone: Zone, camX: Int, camY: Int, time: Double, bossActive: Bool, bossPhase: Int) {
    switch zone {
    case .gatehouse: drawGatehouseBackground(fb, camX: camX, camY: camY, time: time)
    case .catacombs: drawCatacombsBackground(fb, camX: camX, camY: camY, time: time)
    case .ramparts: drawRampartsBackground(fb, camX: camX, camY: camY, time: time)
    case .reliquary: drawReliquaryBackground(fb, camX: camX, camY: camY, time: time)
    case .approach: drawApproachBackground(fb, camX: camX, camY: camY, time: time)
    case .throne: drawThroneBackground(fb, camX: camX, camY: camY, time: time, bossActive: bossActive, bossPhase: bossPhase)
    }
}

private func drawGatehouseBackground(_ fb: PixelBuffer, camX: Int, camY: Int, time: Double) {
    fillVerticalStops(fb, stops: [
        (0.00, rgb(0x0C0A1F)), (0.26, rgb(0x181333)), (0.48, rgb(0x2D1C49)),
        (0.64, rgb(0x5A2E56)), (0.76, rgb(0x9A4755)), (0.86, rgb(0x4A2747)), (1.0, rgb(0x241731))
    ])
    drawStars(fb, camX: camX, time: time, count: 70, seed: 11, top: 6, span: 150, tint: rgb(0xC7C1E8))
    drawMoon(fb, cx: 372 - Int(Double(camX) * 0.035), cy: 64, r: 21,
             core: rgb(0xFFE2A8), light: rgb(0xFFF8E0), shade: rgb(0xD99468), glow: rgb(0xFF9B5A), strength: 34)
    drawCloudBands(fb, camX: camX, time: time, yStart: 92, colorA: rgb(0xEA8E6A), colorB: rgb(0x8A547E), seed: 5)

    let horizon = 192 - Int(Double(camY - 322) * 0.18)
    // Distant rolling hills.
    drawHills(fb, camX: camX, camY: camY, horizon: horizon, parallax: 0.10, baseHeight: 38, amp: 14, color: rgb(0x2C1E46), seed: 0.7)
    // Far keep silhouettes on the hills.
    let farShift = Int(Double(camX) * 0.17) % 280
    for k in -1...2 {
        let baseX = k * 280 - farShift
        let baseY = horizon - 26
        // Curtain wall with crenellations.
        fb.rect(baseX + 30, baseY - 26, 162, 30, rgb(0x1D1331))
        for mx in stride(from: 30, to: 192, by: 8) { fb.rect(baseX + mx, baseY - 31, 5, 5, rgb(0x1D1331)) }
        drawTower(fb, x: baseX + 22, baseY: baseY + 4, width: 22, height: 64, color: rgb(0x1B112E), highlight: rgb(0x2A1B43), lit: rgb(0xFFB25C), spire: true, seed: k)
        drawTower(fb, x: baseX + 92, baseY: baseY + 4, width: 28, height: 86, color: rgb(0x190F2B), highlight: rgb(0x2A1B43), lit: rgb(0xFFB25C), spire: true, seed: k + 4)
        drawTower(fb, x: baseX + 156, baseY: baseY + 4, width: 22, height: 58, color: rgb(0x1B112E), highlight: rgb(0x2A1B43), lit: rgb(0xFFB25C), spire: true, seed: k + 9)
    }
    // Nearer hills.
    drawHills(fb, camX: camX, camY: camY, horizon: horizon + 30, parallax: 0.22, baseHeight: 26, amp: 11, color: rgb(0x211536), seed: 2.4)

    // Mid ruined arches and broken wall.
    let midShift = Int(Double(camX) * 0.42) % 290
    for k in -1...2 {
        let bx = k * 290 - midShift
        // Low broken wall.
        fb.rect(bx + 20, horizon + 30, 118, 60, rgb(0x180F28))
        for mx in stride(from: 20, to: 136, by: 9) { fb.rect(bx + mx, horizon + 25, 5, 6, rgb(0x180F28)) }
        drawRuinArch(fb, x: bx + 150, baseY: horizon + 62, width: 84, height: 106, thickness: 11, color: rgb(0x160E26), highlight: rgb(0x261A3B))
        // A broken toppled section on the next gap.
        fb.rect(bx + 244, horizon + 52, 34, 38, rgb(0x160E26))
        fb.rect(bx + 258, horizon + 44, 18, 10, rgb(0x160E26))
    }

    // Mist drifting along the valley floor.
    for i in 0..<5 {
        let y = horizon + 32 + i * 10
        let drift = Int(round(sin(time * 0.4 + Double(i) * 1.3) * 16))
        fb.blendRect(-20 + drift, y, 280, 3, rgb(0xE59B8A), 14)
        fb.blendRect(190 - drift, y + 4, 300, 3, rgb(0xBF87B0), 12)
    }
    drawEmbers(fb, camX: camX, time: time, count: 26, seed: 31, hot: rgb(0xFFD08A), cool: rgb(0xFF8A4A), minY: 80, maxY: 260)
}

private func drawCatacombsBackground(_ fb: PixelBuffer, camX: Int, camY: Int, time: Double) {
    fillVerticalStops(fb, stops: [
        (0.00, rgb(0x06050F)), (0.25, rgb(0x0B0A19)), (0.55, rgb(0x131026)), (0.82, rgb(0x19152F)), (1.0, rgb(0x0C0A18))
    ])
    // Faint brickwork in the far dark.
    for y in stride(from: 12, to: 270, by: 16) {
        fb.blendHLine(0, y, fb.width, rgb(0x2A2548), 38)
        let off = ((y / 16) % 2) * 14
        for x in stride(from: -off, to: fb.width, by: 28) {
            let hx = ((x + Int(Double(camX) * 0.12)) % 40 + 40) % 40
            if hx < 20 { fb.blendRect(x, y, 1, 16, rgb(0x2A2548), 30) }
        }
    }
    // Far arches, parallax 0.25.
    let farShift = Int(Double(camX) * 0.25) % 150
    for k in -1...4 {
        let bx = k * 150 - farShift
        drawRuinArch(fb, x: bx + 28, baseY: 280, width: 94, height: 190, thickness: 12, color: rgb(0x110E23), highlight: rgb(0x1B1733))
    }
    // Mid pillars & arches, parallax 0.52.
    let midShift = Int(Double(camX) * 0.52) % 210
    for k in -1...3 {
        let bx = k * 210 - midShift
        let broken = (k % 2 == 0)
        drawPillarAndArch(fb, x: bx + 28, topY: 18, bottomY: 280, pillarW: 26, color: rgb(0x1D1834), highlight: rgb(0x30294F), archSpan: 156, broken: broken)
    }
    // Hanging chains.
    let chainShift = Int(Double(camX) * 0.58) % 170
    for k in -1...4 {
        let bx = k * 170 - chainShift + 90
        let len = 60 + Int(hash2(k + 7, 44) % 60)
        fb.vLine(bx, 0, len, rgb(0x2B2645))
        for cy in stride(from: 4, to: len, by: 7) {
            fb.rect(bx - 1, cy, 3, 3, rgb(0x3A3458))
            fb.setPixel(bx, cy + 1, rgb(0x141126))
        }
        // Hook.
        fb.rect(bx - 2, len, 5, 2, rgb(0x3A3458))
        fb.setPixel(bx - 2, len + 2, rgb(0x3A3458))
    }
    // Skeletal remains & mossy glow nearer the ground line.
    let nearShift = Int(Double(camX) * 0.72) % 230
    for k in -1...3 {
        let bx = k * 230 - nearShift
        let gy = 246
        // Bone pile silhouette.
        fb.circle(bx + 70, gy - 8, 5, rgb(0x2E2B47))
        fb.rect(bx + 66, gy - 5, 8, 4, rgb(0x2E2B47))
        fb.setPixel(bx + 68, gy - 9, rgb(0x0F0D1E))
        fb.setPixel(bx + 72, gy - 9, rgb(0x0F0D1E))
        fb.rect(bx + 58, gy - 3, 13, 2, rgb(0x2A2742))
        fb.rect(bx + 78, gy - 4, 10, 2, rgb(0x2A2742))
        // Teal cave moss.
        let gx = bx + 150
        drawGlow(fb, cx: gx, cy: gy - 2, radius: 28, color: rgb(0x3A9C98), strength: 26)
        for j in 0..<7 {
            let mx = gx - 16 + j * 5 + Int(hash2(j, k + 3) % 3)
            let mh = 2 + Int(hash2(j, k + 9) % 5)
            fb.rect(mx, gy - mh, 2, mh, rgb(0x3E8A86))
            fb.setPixel(mx, gy - mh, rgb(0x7ED8C8))
        }
    }
    // Low-lying cold mist.
    for i in 0..<4 {
        let drift = Int(round(sin(time * 0.3 + Double(i)) * 20))
        fb.blendRect(-30 + drift + i * 16, 214 + i * 11, 320, 4, rgb(0x44608A), 10)
        fb.blendRect(200 - drift, 222 + i * 9, 300, 3, rgb(0x6A7AA8), 8)
    }
    drawDustMotes(fb, camX: camX, time: time, count: 34, seed: 71, colors: [rgb(0x8FD8CC), rgb(0xB9B3E0), rgb(0xE6B06A), rgb(0x6A9BA0)], speed: 3.0)
}

private func drawRampartsBackground(_ fb: PixelBuffer, camX: Int, camY: Int, time: Double) {
    fillVerticalStops(fb, stops: [
        (0.00, rgb(0x160C28)), (0.25, rgb(0x321741)), (0.48, rgb(0x65284A)),
        (0.64, rgb(0xA24045)), (0.78, rgb(0xDB7549)), (0.90, rgb(0x70324A)), (1.0, rgb(0x2A1830))
    ])
    drawStars(fb, camX: camX, time: time, count: 26, seed: 23, top: 4, span: 100, tint: rgb(0xE0C6E0))
    let sunX = 96 - Int(Double(camX) * 0.03)
    drawMoon(fb, cx: sunX, cy: 118, r: 25, core: rgb(0xFFE6A8), light: rgb(0xFFF7DA), shade: rgb(0xE9975C), glow: rgb(0xFF8A4A), strength: 38)
    drawCloudBands(fb, camX: camX, time: time, yStart: 70, colorA: rgb(0xFFB36A), colorB: rgb(0xA8506E), seed: 14)

    let horizon = 198 - Int(Double(camY - 322) * 0.18)
    // Jagged far mountains.
    drawJaggedPeaks(fb, camX: camX, horizon: horizon, parallax: 0.08, baseY: horizon + 22, height: 98, color: rgb(0x3D1E44), seed: 0.8)
    drawJaggedPeaks(fb, camX: camX, horizon: horizon, parallax: 0.13, baseY: horizon + 36, height: 68, color: rgb(0x2E1638), seed: 2.1)
    // Distant cliff-top keep.
    let keepShift = Int(Double(camX) * 0.19) % 420
    for k in -1...1 {
        let bx = k * 420 - keepShift + 250
        let baseY = horizon - 14
        fb.rect(bx - 24, baseY - 22, 92, 26, rgb(0x251232))
        for mx in stride(from: -24, to: 68, by: 8) { fb.rect(bx + mx, baseY - 27, 5, 5, rgb(0x251232)) }
        drawTower(fb, x: bx - 28, baseY: baseY + 2, width: 20, height: 54, color: rgb(0x21102E), highlight: rgb(0x3A1C42), lit: rgb(0xFFC06A), spire: true, seed: k + 2)
        drawTower(fb, x: bx + 6, baseY: baseY + 2, width: 24, height: 78, color: rgb(0x1E0E2B), highlight: rgb(0x3A1C42), lit: rgb(0xFFC06A), spire: true, seed: k + 6)
        drawTower(fb, x: bx + 44, baseY: baseY + 2, width: 18, height: 48, color: rgb(0x21102E), highlight: rgb(0x3A1C42), lit: rgb(0xFFC06A), spire: true, seed: k + 11)
    }
    // Rolling foreground ridge.
    drawHills(fb, camX: camX, camY: camY, horizon: horizon + 28, parallax: 0.22, baseHeight: 24, amp: 12, color: rgb(0x241330), seed: 3.6)

    // Mid broken rampart walls & banners, parallax 0.4.
    let wallShift = Int(Double(camX) * 0.4) % 300
    for k in -1...2 {
        let bx = k * 300 - wallShift
        let baseY = horizon + 56
        // Wall segment with a breach.
        fb.rect(bx + 10, baseY - 30, 96, 70, rgb(0x1B0E27))
        for mx in stride(from: 10, to: 106, by: 9) { fb.rect(bx + mx, baseY - 36, 5, 6, rgb(0x1B0E27)) }
        fb.hLine(bx + 10, baseY - 30, 96, rgb(0x321B3C))
        fb.rect(bx + 70, baseY - 26, 14, 14, rgb(0x12091C)) // broken notch
        // Banner pole & tattered flag.
        let poleX = bx + 134
        fb.rect(poleX, baseY - 90, 2, 88, rgb(0x160C22))
        let wave = Int(round(sin(time * 2.6 + Double(k)) * 3))
        fb.rect(poleX + 2, baseY - 88, 30, 21, rgb(0x7B2439))
        fb.rect(poleX + 2, baseY - 88, 30, 3, rgb(0xB13A46))
        for i in 0..<4 {
            fb.rect(poleX + 30 + wave / 2, baseY - 85 + i * 5, 4 - (i % 2), 4, rgb(0x5A1A31))
        }
        // Gold emblem.
        fb.rect(poleX + 13, baseY - 82, 5, 9, rgb(0xD8A552))
        fb.rect(poleX + 11, baseY - 79, 9, 2, rgb(0xD8A552))
        fb.rect(poleX + 14, baseY - 76, 3, 4, rgb(0xB9873E))
        // Ruined arch.
        drawRuinArch(fb, x: bx + 186, baseY: baseY + 22, width: 72, height: 92, thickness: 10, color: rgb(0x180C24), highlight: rgb(0x2D1838))
    }

    // Warm mist.
    for i in 0..<5 {
        let y = horizon + 30 + i * 10
        let drift = Int(round(sin(time * 0.45 + Double(i) * 1.1) * 18))
        fb.blendRect(-20 + drift, y, 300, 3, rgb(0xF2A47A), 15)
        fb.blendRect(200 - drift, y + 4, 300, 3, rgb(0xD28A9E), 11)
    }
    drawEmbers(fb, camX: camX, time: time, count: 32, seed: 53, hot: rgb(0xFFE0A0), cool: rgb(0xFF8A4A), minY: 70, maxY: 262)
}

private func drawReliquaryBackground(_ fb: PixelBuffer, camX: Int, camY: Int, time: Double) {
    fillVerticalStops(fb, stops: [
        (0.00, rgb(0x040C15)), (0.24, rgb(0x081724)), (0.52, rgb(0x0C2231)), (0.80, rgb(0x113041)), (1.0, rgb(0x081520))
    ])
    // Faint wall tiles.
    for y in stride(from: 10, to: 270, by: 20) {
        fb.blendHLine(0, y, fb.width, rgb(0x1E4C5C), 28)
        let off = ((y / 20) % 2) * 16
        for x in stride(from: -off, to: fb.width, by: 34) {
            let hx = ((x + Int(Double(camX) * 0.1)) % 46 + 46) % 46
            if hx < 23 { fb.blendRect(x, y, 1, 20, rgb(0x1E4C5C), 24) }
        }
    }
    // Far stained-glass windows, parallax 0.2.
    let winShift = Int(Double(camX) * 0.2) % 180
    for k in -1...3 {
        let bx = k * 180 - winShift
        let cx = bx + 88
        // Glow.
        drawGlow(fb, cx: cx, cy: 96, radius: 65, color: rgb(0x2A9AA8), strength: 22)
        // Pointed window.
        let wTop = 34, wBot = 164, half = 22
        for y in wTop...wBot {
            let hw: Int
            if y < wTop + 36 {
                let t = Double(y - wTop) / 36.0
                hw = max(2, Int(round(Double(half) * t)))
            } else { hw = half }
            fb.rect(cx - hw - 3, y, hw * 2 + 6, 1, rgb(0x0D2531))
            for x in -hw...hw {
                // Diamond pane pattern.
                let u = (x + y) / 6
                let v = (x - y) / 6
                let border = ((x + y) % 6 == 0) || ((x - y) % 6 == 0)
                let c: Pixel
                if border { c = rgb(0x0A1D29) }
                else if u % 5 == 0 { c = rgb(0xD8B25E) }
                else if v % 4 == 0 { c = rgb(0x2C8996) }
                else if u % 2 == 0 { c = rgb(0x1B586A) }
                else { c = rgb(0x247987) }
                fb.setPixel(cx + x, y, c)
            }
        }
        // Mullion bars.
        fb.rect(cx - 1, wTop + 12, 2, wBot - wTop - 12, rgb(0x0A1B26))
        fb.rect(cx - half, 104, half * 2, 2, rgb(0x0A1B26))
        fb.rect(cx - half, 136, half * 2, 2, rgb(0x0A1B26))
        // Sill.
        fb.rect(cx - half - 6, wBot, half * 2 + 12, 4, rgb(0x183C4A))
        fb.hLine(cx - half - 6, wBot, half * 2 + 12, rgb(0x2E6675))
    }
    // Mid pillars & arches, parallax 0.5.
    let midShift = Int(Double(camX) * 0.5) % 200
    for k in -1...3 {
        let bx = k * 200 - midShift
        drawPillarAndArch(fb, x: bx + 24, topY: 10, bottomY: 280, pillarW: 28, color: rgb(0x102D3A), highlight: rgb(0x1F4B5B), archSpan: 148)
        // Hanging censer / lantern glow.
        let lx = bx + 112
        let sway = Int(round(sin(time * 1.1 + Double(k)) * 2))
        fb.vLine(lx + sway, 0, 44, rgb(0x214A58))
        fb.rect(lx + sway - 3, 44, 7, 7, rgb(0x0B1F2A))
        fb.rect(lx + sway - 2, 45, 5, 5, rgb(0x2E8996))
        fb.rect(lx + sway - 1, 46, 3, 3, rgb(0xB8FFF5))
        drawGlow(fb, cx: lx + sway, cy: 48, radius: 24, color: rgb(0x5FE3DA), strength: 30)
    }
    // Floating rune rings, parallax 0.62, world-anchored.
    let sigils: [(CGFloat, Int, Int)] = [(62.0 * 16, 122, 30), (69.5 * 16, 100, 22), (76.0 * 16, 116, 26)]
    for (i, sig) in sigils.enumerated() {
        let sx = Int(sig.0 * 0.72 - CGFloat(camX) * 0.62)
        let sy = sig.1 - Int(Double(camY - 402) * 0.35)
        if sx < -50 || sx > fb.width + 50 { continue }
        let pulse = UInt8(70 + Int((sin(time * 2.2 + Double(i) * 1.4) + 1) * 30))
        fb.blendCircle(sx, sy, sig.2 + 8, rgb(0x4FD8D0), 10)
        fb.blendRing(sx, sy, sig.2, rgb(0x7DECE2), pulse)
        fb.blendRing(sx, sy, sig.2 - 6, rgb(0xD6B866), UInt8(Double(pulse) * 0.65))
        for k in 0..<6 {
            let a = time * 0.5 * (i % 2 == 0 ? 1 : -1) + Double(k) * .pi / 3 + Double(i)
            let px = sx + Int(round(cos(a) * Double(sig.2)))
            let py = sy + Int(round(sin(a) * Double(sig.2)))
            fb.setPixel(px, py, rgb(0xE6FFFA))
            let px2 = sx + Int(round(cos(a + 0.35) * Double(sig.2 - 3)))
            let py2 = sy + Int(round(sin(a + 0.35) * Double(sig.2 - 3)))
            fb.setPixel(px2, py2, rgb(0x7DECE2))
        }
        // Central glyph diamond.
        fb.rect(sx - 2, sy - 4, 4, 8, withAlpha(rgb(0x8DF4E8), pulse))
        fb.rect(sx - 4, sy - 2, 8, 4, withAlpha(rgb(0xD6B866), pulse))
        fb.rect(sx - 1, sy - 1, 2, 2, rgb(0xFFFFFF))
    }
    // Reflective floor mist / water sheen.
    for i in 0..<5 {
        let drift = Int(round(sin(time * 0.35 + Double(i) * 1.7) * 22))
        fb.blendRect(-20 + drift, 214 + i * 10, 310, 3, rgb(0x49B8C2), 12)
        fb.blendRect(190 - drift, 222 + i * 9, 320, 3, rgb(0x86E8E2), 9)
    }
    drawDustMotes(fb, camX: camX, time: time, count: 38, seed: 97, colors: [rgb(0x8DF4E8), rgb(0xF2D78A), rgb(0xB7FFF7), rgb(0x4FBAC4)], speed: 4.0)
}

private func drawApproachBackground(_ fb: PixelBuffer, camX: Int, camY: Int, time: Double) {
    fillVerticalStops(fb, stops: [
        (0.00, rgb(0x0A0718)), (0.24, rgb(0x181029)), (0.48, rgb(0x321435)), (0.66, rgb(0x5C1D3D)),
        (0.80, rgb(0x93303F)), (0.90, rgb(0x5A2239)), (1.0, rgb(0x23142B))
    ])
    drawStars(fb, camX: camX, time: time, count: 40, seed: 37, top: 4, span: 120, tint: rgb(0xD9B6D8))
    let moonX = 386 - Int(Double(camX) * 0.035)
    drawMoon(fb, cx: moonX, cy: 64, r: 23, core: rgb(0xFFB06A), light: rgb(0xFFE4B8), shade: rgb(0xB6464A), glow: rgb(0xFF5A4A), strength: 36)
    // A dark eclipse bite.
    fb.blendCircle(moonX + 9, 59, 18, rgb(0x160D26), 150)
    drawCloudBands(fb, camX: camX, time: time, yStart: 86, colorA: rgb(0xD0636A), colorB: rgb(0x74386A), seed: 27)

    let horizon = 194 - Int(Double(camY - 322) * 0.18)
    drawHills(fb, camX: camX, camY: camY, horizon: horizon, parallax: 0.10, baseHeight: 32, amp: 12, color: rgb(0x281538), seed: 1.9)
    // Far cathedral.
    let farShift = Int(Double(camX) * 0.17) % 330
    for k in -1...2 {
        let bx = k * 330 - farShift + 120
        let baseY = horizon - 8
        fb.rect(bx, baseY - 34, 150, 42, rgb(0x1B0F2A))
        for mx in stride(from: 0, to: 150, by: 8) { fb.rect(bx + mx, baseY - 39, 5, 6, rgb(0x1B0F2A)) }
        drawTower(fb, x: bx - 10, baseY: baseY + 6, width: 24, height: 62, color: rgb(0x190D28), highlight: rgb(0x2F1A40), lit: rgb(0xFF7A5C), spire: true, seed: k + 1)
        drawTower(fb, x: bx + 52, baseY: baseY + 6, width: 32, height: 100, color: rgb(0x170C26), highlight: rgb(0x2F1A40), lit: rgb(0xFF7A5C), spire: true, seed: k + 5)
        drawTower(fb, x: bx + 124, baseY: baseY + 6, width: 22, height: 54, color: rgb(0x190D28), highlight: rgb(0x2F1A40), lit: rgb(0xFF7A5C), spire: true, seed: k + 8)
        // Tall central spire.
        fb.rect(bx + 64, baseY - 150, 8, 56, rgb(0x170C26))
        for row in 0..<28 {
            let ww = max(1, Int(round(Double(8) * Double(28 - row) / 28.0)))
            fb.rect(bx + 68 - ww / 2, baseY - 150 - row, ww, 1, rgb(0x170C26))
        }
        fb.px(bx + 67, baseY - 180, rgb(0xFF8A5A))
    }
    drawHills(fb, camX: camX, camY: camY, horizon: horizon + 30, parallax: 0.21, baseHeight: 22, amp: 12, color: rgb(0x21122F), seed: 3.1)

    // Mid approach colonnade with banners, parallax 0.4.
    let midShift = Int(Double(camX) * 0.4) % 250
    for k in -1...2 {
        let bx = k * 250 - midShift
        let baseY = horizon + 62
        // Massive pillars.
        for pi in 0..<2 {
            let px = bx + 20 + pi * 150
            fb.rect(px, 20, 26, baseY + 20, rgb(0x140B21))
            fb.rect(px - 4, 76, 34, 7, rgb(0x140B21))
            fb.rect(px - 4, baseY + 6, 34, 10, rgb(0x140B21))
            fb.vLine(px, 82, baseY - 76, rgb(0x261733))
            fb.vLine(px - 4, 76, 7, rgb(0x2A1938))
            // Hanging crimson banner.
            let wave = Int(round(sin(time * 2.2 + Double(k + pi)) * 3))
            fb.rect(px + 6, 100, 14, 34, rgb(0x5C1730))
            fb.rect(px + 6, 100, 14, 3, rgb(0xB4384A))
            fb.rect(px + 12 + wave / 2, 134, 7, 8, rgb(0x451027))
            fb.rect(px + 10, 112, 6, 10, rgb(0xC79A4B))
            fb.rect(px + 8, 115, 10, 3, rgb(0xC79A4B))
            fb.rect(px + 11, 118, 4, 5, rgb(0x8E6A36))
        }
        // Pointed arch between pillars.
        let ax = bx + 50
        let aw = 120
        for row in 0..<34 {
            let t = Double(row) / 34.0
            let hw = Int(round(Double(aw / 2) * (1.0 - t)))
            let y = 96 + row
            fb.rect(ax + aw / 2 - hw, y, hw * 2, 3, rgb(0x140B21))
        }
    }
    // Ember-red mist.
    for i in 0..<5 {
        let y = horizon + 32 + i * 10
        let drift = Int(round(sin(time * 0.4 + Double(i) * 1.5) * 18))
        fb.blendRect(-20 + drift, y, 300, 3, rgb(0xD26A78), 14)
        fb.blendRect(200 - drift, y + 4, 300, 3, rgb(0x8A4A8A), 11)
    }
    drawEmbers(fb, camX: camX, time: time, count: 36, seed: 63, hot: rgb(0xFFD08A), cool: rgb(0xFF6B4A), minY: 70, maxY: 262)
}

private func drawThroneBackground(_ fb: PixelBuffer, camX: Int, camY: Int, time: Double, bossActive: Bool, bossPhase: Int) {
    let hot = bossPhase == 2
    fillVerticalStops(fb, stops: hot
        ? [(0.00, rgb(0x150812)), (0.3, rgb(0x27101F)), (0.6, rgb(0x3A1428)), (0.85, rgb(0x4C182B)), (1.0, rgb(0x220D1A))]
        : [(0.00, rgb(0x0D0817)), (0.3, rgb(0x1A0D25)), (0.6, rgb(0x28112E)), (0.85, rgb(0x351534)), (1.0, rgb(0x190B20))])
    let cx = camX, cy = camY
    let floorY = 480 - cy

    // --- Grand stained-glass window behind the arena ---
    let winCX = Int(round(1464 - CGFloat(cx)))
    let winTop = 42 - Int(Double(cy - 284) * 0.45)
    let winBot = floorY - 22
    if winCX > -120 && winCX < fb.width + 120 && winBot > winTop + 30 {
        let archH = 58
        let halfW = 60
        drawGlow(fb, cx: winCX, cy: (winTop + winBot) / 2 + 10, radius: 120, color: hot ? rgb(0xFF5A35) : rgb(0x8A3FA0), strength: 26)
        for y in winTop...winBot {
            let hw: Int
            if y < winTop + archH {
                let t = Double(y - winTop) / Double(archH)
                // Pointed gothic arch profile.
                hw = max(2, Int(round(Double(halfW) * pow(t, 0.72))))
            } else {
                hw = halfW
            }
            // Stone frame.
            let frame = 7
            fb.rect(winCX - hw - frame, y, hw * 2 + frame * 2, 1, y % 3 == 0 ? rgb(0x22132D) : rgb(0x1B0F25))
            if y == winTop + archH || y == winTop + archH + 1 {
                fb.rect(winCX - hw - frame, y, hw * 2 + frame * 2, 1, rgb(0x3A2345))
            }
            for x in -hw...hw {
                let u = x + (y - winTop)
                let v = x - (y - winTop)
                let border = (abs((u % 12 + 12) % 12 - 6) >= 5) || (abs((v % 12 + 12) % 12 - 6) >= 5)
                let depth = Double(y - winTop) / Double(max(1, winBot - winTop))
                var c: Pixel
                if border {
                    c = rgb(0x160C20)
                } else {
                    // Glass colours get hotter lower down / when enraged.
                    let hsh = hash2(((x + 200) / 16), ((y - winTop) / 18))
                    let pick = Int(hsh % 6)
                    if hot {
                        c = [rgb(0xA8203C), rgb(0xD2344A), rgb(0xFF6A35), rgb(0xFF9B45), rgb(0x6A1E52), rgb(0xFFC46A)][pick]
                    } else {
                        c = [rgb(0x7A2548), rgb(0xA62B4E), rgb(0xC84558), rgb(0xE07A4A), rgb(0x452A6E), rgb(0xD6A15A)][pick]
                    }
                    // Bright vertical glow near the middle.
                    let brightness = max(0.0, 1.0 - abs(Double(x)) / Double(halfW)) * (0.55 + 0.45 * (1 - depth))
                    if brightness > 0.55 { c = mixColor(c, rgb(0xFFE6B0), 0.35) }
                }
                fb.setPixel(winCX + x, y, c)
            }
        }
        // Stone mullions & tracery.
        for mx in [-36, -12, 12, 36] {
            fb.rect(winCX + mx, winTop + 36, 3, winBot - winTop - 36, rgb(0x160C20))
            fb.vLine(winCX + mx, winTop + 38, winBot - winTop - 38, rgb(0x33203F))
        }
        for my in stride(from: winTop + archH + 18, to: winBot, by: 34) {
            fb.rect(winCX - halfW, my, halfW * 2, 3, rgb(0x160C20))
            fb.hLine(winCX - halfW, my, halfW * 2, rgb(0x33203F))
        }
        // Central diamond.
        fb.rect(winCX - 5, winTop + 76, 11, 11, rgb(0x160C20))
        fb.rect(winCX - 3, winTop + 78, 7, 7, hot ? rgb(0xFFD36A) : rgb(0xD6A15A))
        fb.rect(winCX - 1, winTop + 80, 3, 3, hot ? rgb(0xFFFFFF) : rgb(0xFFE8C0))
        // Sill.
        fb.rect(winCX - halfW - 12, winBot, halfW * 2 + 24, 4, rgb(0x2B1837))
        fb.hLine(winCX - halfW - 12, winBot, halfW * 2 + 24, rgb(0x492E59))
        // Soft light falling from the window.
        fb.blendRect(winCX - 46, winBot, 92, 12, hot ? rgb(0xFF7A4A) : rgb(0xB25A8A), 20)
    }

    // --- Side pillars / gothic buttresses ---
    for pillarWorldX in [1306, 1622] {
        let px = Int(round(CGFloat(pillarWorldX) - CGFloat(cx)))
        let top = 58 - Int(Double(cy - 284) * 0.45)
        if px < -40 || px > fb.width + 40 { continue }
        fb.rect(px, top, 26, floorY - top + 10, rgb(0x1A0F25))
        fb.rect(px - 4, top + 40, 34, 6, rgb(0x281736))
        fb.rect(px - 5, floorY - 64, 36, 8, rgb(0x281736))
        fb.vLine(px, top, floorY - top, rgb(0x3A2448))
        fb.vLine(px + 25, top, floorY - top, rgb(0x0F0817))
        fb.vLine(px - 4, top + 40, 6, rgb(0x4A2F5A))
        // Pointed capital.
        for row in 0..<24 {
            let hw = Int(round(Double(10) * Double(24 - row) / 24.0))
            fb.rect(px + 13 - hw, top - row, hw * 2, 1, rgb(0x1A0F25))
        }
    }

    // --- Hanging banners ---
    for (i, banner) in [(1362, 1), (1572, -1)].enumerated() {
        let bx = Int(round(CGFloat(banner.0) - CGFloat(cx)))
        if bx < -40 || bx > fb.width + 40 { continue }
        let top = 74 - Int(Double(cy - 284) * 0.45)
        let wave = Int(round(sin(time * 2.0 + Double(i) * 1.7) * 3))
        fb.rect(bx - 16, top - 4, 34, 4, rgb(0x2C1A39))
        fb.rect(bx - 12, top, 26, 62, rgb(0x5E1830))
        fb.rect(bx - 12, top, 26, 5, rgb(0xA82D46))
        fb.rect(bx - 12, top, 3, 62, rgb(0x7A203C))
        fb.rect(bx + 10, top, 4, 62, rgb(0x3E1025))
        // Tattered tail.
        fb.rect(bx - 10 + wave, top + 62, 8, 8, rgb(0x4A1228))
        fb.rect(bx + 2 + wave, top + 62, 8, 12, rgb(0x3E1025))
        fb.rect(bx - 2 + wave, top + 64, 5, 5, rgb(0x5E1830))
        // Gold crown emblem.
        fb.rect(bx - 7, top + 22, 16, 3, rgb(0xD6A755))
        fb.rect(bx - 7, top + 22, 3, 10, rgb(0xD6A755))
        fb.rect(bx + 6, top + 22, 3, 10, rgb(0xD6A755))
        fb.rect(bx - 2, top + 22, 3, 10, rgb(0xD6A755))
        fb.rect(bx - 8, top + 30, 18, 2, rgb(0xB8863E))
        fb.px(bx + 1, top + 35, hot ? rgb(0xFFE08A) : rgb(0xFFC46A))
    }

    // --- The Hollow King's throne ---
    let tx = Int(round(1608 - CGFloat(cx)))
    if tx > -100 && tx < fb.width + 100 {
        let base = floorY
        // Dark aura behind the throne.
        drawGlow(fb, cx: tx, cy: base - 46, radius: 58, color: hot ? rgb(0xFF5A2E) : rgb(0x8A3FA0), strength: hot ? 36 : 24)
        // Steps.
        fb.rect(tx - 34, base - 6, 68, 6, rgb(0x130B1C))
        fb.rect(tx - 28, base - 10, 56, 5, rgb(0x21132F))
        fb.rect(tx - 28, base - 10, 56, 1, rgb(0x3D2850))
        // Backrest.
        fb.rect(tx - 20, base - 86, 40, 78, rgb(0x0D0816))
        fb.rect(tx - 17, base - 84, 34, 74, rgb(0x241531))
        fb.rect(tx - 12, base - 78, 24, 52, rgb(0x3B1B36))
        fb.rect(tx - 8, base - 74, 16, 44, rgb(0x551F36))
        // Throne crown spikes.
        for (dx, h) in [(-17, 14), (-8, 24), (0, 32), (8, 24), (17, 14)] {
            fb.rect(tx + dx - 2, base - 86 - h, 4, h + 2, rgb(0x0D0816))
            fb.rect(tx + dx - 1, base - 86 - h + 1, 2, h, rgb(0x3D2850))
            fb.px(tx + dx, base - 88 - h, hot ? rgb(0xFF9B3D) : rgb(0xC44A79))
            fb.px(tx + dx, base - 89 - h, hot ? rgb(0xFFE08A) : rgb(0x8A3FA0))
        }
        // Armrests.
        fb.rect(tx - 27, base - 44, 11, 8, rgb(0x0D0816))
        fb.rect(tx - 26, base - 43, 8, 5, rgb(0x3D2850))
        fb.rect(tx + 16, base - 44, 11, 8, rgb(0x0D0816))
        fb.rect(tx + 18, base - 43, 8, 5, rgb(0x3D2850))
        fb.rect(tx - 25, base - 38, 6, 32, rgb(0x1A0F25))
        fb.rect(tx + 19, base - 38, 6, 32, rgb(0x1A0F25))
        // Emblem on the backrest.
        fb.rect(tx - 5, base - 64, 10, 10, rgb(0x0D0816))
        fb.rect(tx - 4, base - 63, 8, 8, hot ? rgb(0xFF7A35) : rgb(0xC44A79))
        fb.rect(tx - 2, base - 61, 4, 4, hot ? rgb(0xFFE9B0) : rgb(0xF2C36A))
        // Ember braziers on the armrests.
        let fl1 = Int(round(sin(time * 14) * 1.2))
        fb.rect(tx - 24, base - 50, 5, 6, rgb(0x1A0F25))
        fb.rect(tx - 23, base - 54, 3, 4, rgb(0xC4453C))
        fb.rect(tx - 23 + (fl1 > 0 ? 0 : 1), base - 58, 2, 4, hot ? rgb(0xFFB347) : rgb(0xE0604A))
        fb.setPixel(tx - 22, base - 59, rgb(0xFFE9B0))
        fb.rect(tx + 20, base - 50, 5, 6, rgb(0x1A0F25))
        fb.rect(tx + 21, base - 54, 3, 4, rgb(0xC4453C))
        fb.rect(tx + 21 + (fl1 > 0 ? 1 : 0), base - 58, 2, 4, hot ? rgb(0xFFB347) : rgb(0xE0604A))
        fb.setPixel(tx + 23, base - 59, rgb(0xFFE9B0))
        drawGlow(fb, cx: tx - 22, cy: base - 55, radius: 14, color: hot ? rgb(0xFF7A3C) : rgb(0xE0604A), strength: 34)
        drawGlow(fb, cx: tx + 22, cy: base - 55, radius: 14, color: hot ? rgb(0xFF7A3C) : rgb(0xE0604A), strength: 34)
    }

    // --- Floor-ledge glow, ash and embers ---
    if floorY > 0 && floorY < fb.height {
        fb.blendRect(0, floorY - 18, fb.width, 18, hot ? rgb(0xFF5A2E) : rgb(0x8A3FA0), hot ? 16 : 10)
    }
    drawEmbers(fb, camX: camX, time: time, count: hot ? 46 : 30, seed: 83, hot: hot ? rgb(0xFFE0A0) : rgb(0xFFC46A), cool: hot ? rgb(0xFF6B35) : rgb(0xC44A79), minY: 40, maxY: max(120, floorY))
    if hot {
        fb.blendRect(0, 0, fb.width, fb.height, rgb(0xFF3A22), UInt8(10 + Int((sin(time * 5) + 1) * 5)))
    }
    _ = bossActive
}

// MARK: - Title backdrop

func drawTitleBackdrop(fb: PixelBuffer, time: Double) {
    fillVerticalStops(fb, stops: [
        (0.00, rgb(0x080713)), (0.24, rgb(0x15112C)), (0.46, rgb(0x2E1B43)),
        (0.64, rgb(0x5C284D)), (0.77, rgb(0xA2424C)), (0.87, rgb(0x4A2140)), (1.0, rgb(0x160D22))
    ])
    drawStars(fb, camX: 0, time: time, count: 95, seed: 3, top: 4, span: 165, tint: rgb(0xCFC8EA))
    // Large ember moon with a broken halo.
    let mx = 356, my = 74, mr = 32
    drawGlow(fb, cx: mx, cy: my, radius: mr * 3 + 24, color: rgb(0xFF8A4A), strength: 34)
    fb.ring(mx, my, mr + 10, withAlpha(rgb(0xFFC67A), 100))
    for deg in stride(from: 200, through: 330, by: 5) {
        let rad = Double(deg) * .pi / 180.0
        fb.setPixel(mx + Int(round(cos(rad) * Double(mr + 12))), my + Int(round(sin(rad) * Double(mr + 12))), rgb(0xFFE0A8))
    }
    drawMoon(fb, cx: mx, cy: my, r: mr, core: rgb(0xFFD48A), light: rgb(0xFFF4D2), shade: rgb(0xD98358), glow: rgb(0xFF8A4A), strength: 30)
    // Dark eclipse bite for drama.
    fb.blendCircle(mx + 13, my - 6, 24, rgb(0x1D1238), 140)
    drawCloudBands(fb, camX: 120, time: time, yStart: 88, colorA: rgb(0xE58B6A), colorB: rgb(0x7B4B7E), seed: 8)

    // Distant mountain range.
    for sx in 0..<fb.width {
        let wx = Double(sx)
        let h = 34.0 + 16.0 * sin(wx * 0.022 + 0.6) + 8.0 * sin(wx * 0.057 + 1.9) + 4.0 * sin(wx * 0.11)
        let y = 214 - Int(round(h))
        fb.vLine(sx, y, 270 - y, rgb(0x221437))
    }
    // Castle silhouette crowning the right-hand crags.
    let crag: [(Int, Int, Int)] = [(220, 198, 46), (268, 190, 60), (320, 200, 120), (430, 196, 50)]
    for (x, y, w) in crag { fb.rect(x, y, w, 270 - y, rgb(0x1A0F2B)) }
    fb.rect(250, 196, 220, 30, rgb(0x1A0F2B))
    for mx in stride(from: 250, to: 470, by: 8) { fb.rect(mx, 191, 5, 6, rgb(0x1A0F2B)) }
    drawTower(fb, x: 252, baseY: 200, width: 24, height: 58, color: rgb(0x180E29), highlight: rgb(0x2B1A43), lit: rgb(0xFFB45C), spire: true, seed: 1)
    drawTower(fb, x: 300, baseY: 200, width: 30, height: 96, color: rgb(0x160D27), highlight: rgb(0x2B1A43), lit: rgb(0xFFB45C), spire: true, seed: 2)
    drawTower(fb, x: 348, baseY: 200, width: 22, height: 68, color: rgb(0x180E29), highlight: rgb(0x2B1A43), lit: rgb(0xFFB45C), spire: true, seed: 3)
    drawTower(fb, x: 386, baseY: 200, width: 34, height: 118, color: rgb(0x140C24), highlight: rgb(0x2B1A43), lit: rgb(0xFFB45C), spire: true, seed: 4)
    drawTower(fb, x: 432, baseY: 200, width: 22, height: 56, color: rgb(0x180E29), highlight: rgb(0x2B1A43), lit: rgb(0xFFB45C), spire: true, seed: 5)
    // Tall central spire.
    fb.rect(402, 70, 8, 76, rgb(0x140C24))
    for row in 0..<36 {
        let ww = max(1, Int(round(Double(10) * Double(36 - row) / 36.0)))
        fb.rect(406 - ww / 2, 70 - row, ww, 1, rgb(0x140C24))
    }
    fb.rect(405, 28, 2, 8, rgb(0xC98A4A))
    fb.px(406, 28, rgb(0xFFE0A8))
    // Bridge + lit windows.
    fb.rect(276, 190, 110, 5, rgb(0x160C26))
    for wx in [262, 270, 312, 326, 360, 398, 416, 444] {
        fb.rect(wx, 162 + (wx % 13), 2, 3, rgb(0xFFB45C))
        fb.blendRect(wx - 2, 160 + (wx % 13), 6, 7, rgb(0xFFB45C), 20)
    }
    // Mid-ground ruin arch & dead trees.
    drawRuinArch(fb, x: 418, baseY: 252, width: 66, height: 86, thickness: 9, color: rgb(0x120A1E), highlight: rgb(0x231633))
    // Foreground hill.
    for sx in 0..<fb.width {
        let wx = Double(sx)
        let y: Int
        if wx < 180 {
            y = 226 - Int(round(7.0 * sin(wx * 0.035 + 0.5) + wx * 0.03))
        } else {
            let t = (wx - 180) / 300.0
            y = 232 + Int(round(t * 48.0 + 4.0 * sin(wx * 0.05)))
        }
        fb.vLine(sx, y, 270 - y, rgb(0x0C0816))
        // Grass lip highlight.
        fb.setPixel(sx, y, rgb(0x2B1B3E))
        if sx % 7 == 0 {
            let gh = 2 + Int(hash2(sx, 7) % 4)
            fb.vLine(sx, y - gh, gh, rgb(0x1B112B))
            fb.setPixel(sx + 1, y - gh, rgb(0x3A2850))
        }
    }
    // A lone broken sword planted in the hill on the right.
    let swx = 273
    let swy = 253
    fb.rect(swx - 1, swy - 26, 3, 24, rgb(0x0C0816))
    fb.rect(swx, swy - 24, 1, 20, rgb(0x4A4360))
    fb.rect(swx - 5, swy - 20, 11, 2, rgb(0x0C0816))
    fb.rect(swx - 4, swy - 20, 8, 1, rgb(0x6A5A54))
    fb.px(swx, swy - 26, rgb(0xFFB86A))
    // Ground mist.
    for i in 0..<5 {
        let drift = Int(round(sin(time * 0.45 + Double(i) * 1.2) * 20))
        fb.blendRect(-20 + drift, 216 + i * 9, 300, 3, rgb(0xE08A7A), 12)
        fb.blendRect(210 - drift, 222 + i * 8, 300, 3, rgb(0xA26A9A), 10)
    }
    drawEmbers(fb, camX: 0, time: time, count: 40, seed: 101, hot: rgb(0xFFE0A0), cool: rgb(0xFF8A4A), minY: 50, maxY: 260)
}

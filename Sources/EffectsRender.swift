import Foundation
import CoreGraphics

// MARK: - Particles

func drawParticles(fb: PixelBuffer, particles: [Particle], cam: CGPoint) {
    let camX = cam.x, camY = cam.y
    for p in particles {
        let sx = Int(round(p.x - camX))
        let sy = Int(round(p.y - camY))
        if sx < -16 || sx > fb.width + 16 || sy < -16 || sy > fb.height + 16 { continue }
        let ratio = max(0, min(1, p.life / max(0.001, p.maxLife)))
        let sz = max(1, Int(round(p.size)))
        switch p.kind {
        case .square, .debris:
            let a = UInt8(max(0, min(255, ratio * 255)))
            if ratio < 0.999 { fb.blendRect(sx - sz / 2, sy - sz / 2, sz, sz, p.color, a) }
            else { fb.rect(sx - sz / 2, sy - sz / 2, sz, sz, p.color) }
        case .spark:
            let a = UInt8(max(0, min(255, (0.35 + ratio * 0.65) * 255)))
            if sz >= 2 { fb.blendRect(sx - sz / 2, sy - sz / 2, sz, sz, p.color, a) }
            else { fb.blendPixel(sx, sy, p.color, a) }
            // Tiny bright core for bigger sparks.
            if sz >= 2 { fb.blendPixel(sx, sy, rgb(0xFFFFFF), a) }
        case .ember:
            let a = UInt8(max(0, min(255, ratio * 210)))
            fb.blendCircle(sx, sy, sz + 2, p.color, UInt8(Double(a) * 0.35))
            fb.blendRect(sx - sz / 2, sy - sz / 2, sz, sz, p.color, UInt8(max(0, min(255, ratio * 255))))
            if ratio > 0.45 { fb.blendPixel(sx, sy - 1, rgb(0xFFFFFF), UInt8(Double(a) * 0.9)) }
        case .dust:
            let a = UInt8(max(0, min(255, ratio * 150)))
            fb.blendRect(sx - sz, sy - 1, sz * 2, 2, p.color, a)
        case .wisp:
            fb.blendPixel(sx, sy, p.color, UInt8(max(0, min(255, ratio * 190))))
        }
    }
}

// MARK: - Projectiles

func drawProjectile(fb: PixelBuffer, pr: Projectile, cam: CGPoint, time: Double) {
    let cx = Int(round(pr.pos.x - cam.x))
    let cy = Int(round(pr.pos.y - cam.y))
    let friendly = pr.friendly

    switch pr.kind {
    case .bolt:
        let speed = max(0.001, hypot(pr.vel.dx, pr.vel.dy))
        let ux = pr.vel.dx / speed, uy = pr.vel.dy / speed
        let tailLen: CGFloat = friendly ? 18 : 14
        // Trail.
        var d: CGFloat = 2
        while d < tailLen {
            let t = d / tailLen
            let px = Int(round(CGFloat(cx) - ux * d))
            let py = Int(round(CGFloat(cy) - uy * d))
            let c: Pixel = friendly ? (d < 8 ? rgb(0xE9FFFC) : rgb(0x6FE8F0)) : (d < 8 ? rgb(0xFFE08A) : rgb(0xFF7A3A))
            fb.blendPixel(px, py, c, UInt8((1 - t) * 200))
            d += 1.5
        }
        // Fletching.
        let fx = Int(round(CGFloat(cx) - ux * 8)), fy = Int(round(CGFloat(cy) - uy * 8))
        fb.pxSet(fx, fy, friendly ? rgb(0xFFE08A) : rgb(0xE8E0C8))
        fb.pxSet(fx + Int(round(uy * 2)), fy - Int(round(ux * 2)), friendly ? rgb(0xFFE08A) : rgb(0xC8BFA8))
        fb.pxSet(fx - Int(round(uy * 2)), fy + Int(round(ux * 2)), friendly ? rgb(0xFFE08A) : rgb(0xC8BFA8))
        // Shaft with orientation.
        let steps = 9
        for s in 0...steps {
            let t = CGFloat(s) / CGFloat(steps)
            let px = Int(round(CGFloat(cx) - ux * (7 - t * 10)))
            let py = Int(round(CGFloat(cy) - uy * (7 - t * 10)))
            fb.pxSet(px, py, friendly ? (t > 0.4 ? rgb(0xE9FFFC) : rgb(0x8DF4FF)) : (t > 0.4 ? rgb(0xFFE08A) : rgb(0xFF9B4A)))
            fb.pxSet(px, py + 1, friendly ? rgb(0x3FA8C4) : rgb(0x6B2A2A))
        }
        // Head.
        fb.pxSet(cx, cy, rgb(0xFFFFFF))
        fb.pxSet(cx - Int(round(ux)), cy - Int(round(uy)), rgb(0xFFFFFF))
        drawGlow(fb, cx: cx, cy: cy, radius: friendly ? 11 : 8, color: friendly ? rgb(0x6FE8F0) : rgb(0xFF8A3C), strength: 34)

    case .ember:
        // Trailing motes.
        let speed = max(0.001, hypot(pr.vel.dx, pr.vel.dy))
        let ux = pr.vel.dx / speed, uy = pr.vel.dy / speed
        for k in 0..<4 {
            let d = CGFloat(5 + k * 4)
            let wob = sin(time * 15 + Double(k) * 1.7 + pr.age * 3)
            let px = Int(round(CGFloat(cx) - ux * d + wob * 2))
            let py = Int(round(CGFloat(cy) - uy * d + cos(time * 12 + Double(k)) * 1.5))
            fb.blendPixel(px, py, friendly ? (k % 2 == 0 ? rgb(0x8DF4FF) : rgb(0xFFE08A)) : (k % 2 == 0 ? rgb(0xFF9B3D) : rgb(0xFF5A3A)), UInt8(180 - k * 35))
        }
        let r = friendly ? 5 : 4
        let pulse = Int(round(sin(time * 18 + Double(cx) * 0.3)))
        drawGlow(fb, cx: cx, cy: cy, radius: (friendly ? 14 : 11) + pulse, color: friendly ? rgb(0x6FE8F0) : rgb(0xFF6B35), strength: friendly ? 50 : 42)
        fb.circle(cx, cy, r + 1 + (pulse > 0 ? 1 : 0), friendly ? rgb(0x2D8BA8) : rgb(0x7A1F38))
        fb.circle(cx, cy, r, friendly ? rgb(0x63E3EC) : rgb(0xFF6B35))
        fb.circle(cx, cy, max(1, r - 2), friendly ? rgb(0xB8FFFA) : rgb(0xFFC24D))
        fb.rect(cx - 1, cy - 1, 2, 2, friendly ? rgb(0xFFFFFF) : rgb(0xFFF6D8))
        // Rotating sparks.
        for k in 0..<2 {
            let a = time * 7 + Double(k) * 2.4 + pr.age
            let px = cx + Int(round(cos(a) * Double(r + 4)))
            let py = cy + Int(round(sin(a) * Double(r + 4)))
            fb.pxSet(px, py, friendly ? rgb(0xFFE08A) : rgb(0xFFE08A))
        }

    case .shockwave:
        let groundY = Int(round(480 - cam.y))
        let dir = pr.vel.dx >= 0 ? 1 : -1
        drawGlow(fb, cx: cx, cy: groundY - 8, radius: 24, color: rgb(0xFF6B35), strength: 38)
        // A row of licking flame crests racing along the floor.
        let heights = [8, 14, 19, 15, 9, 6]
        let widths = [5, 7, 9, 8, 6, 4]
        for k in 0..<heights.count {
            let baseOff = (k * 4) - 10
            let h = heights[k] + Int(round(sin(time * 24 + Double(k) * 1.3) * 2))
            let w = widths[k]
            for row in 0..<h {
                let t = Double(row) / Double(max(1, h))
                let ww = max(1, Int(round(Double(w) * (1.0 - t) + 0.4)))
                let lean = Int(round(sin(time * 16 + Double(k) * 0.9 + t * 2.4) * 2.2 * (1 - t)))
                let x = cx + baseOff - dir * Int(round(t * 4.0)) + lean
                let c: Pixel
                if row >= h - 3 { c = rgb(0xFFF6D8) }
                else if row >= h / 2 { c = rgb(0xFFB347) }
                else if row >= h / 4 { c = rgb(0xFF7A2E) }
                else { c = rgb(0xC23A3E) }
                fb.rect(x - ww / 2, groundY - 2 - row, ww, 1, c)
            }
        }
        // Hot base line.
        fb.rect(cx - 13, groundY - 3, 26, 2, rgb(0xFF9B3D))
        fb.rect(cx - 9, groundY - 4, 18, 1, rgb(0xFFE08A))
        fb.rect(cx - 14, groundY - 1, 28, 1, rgb(0x6B2036))
    }
}

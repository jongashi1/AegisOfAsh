import Foundation
import CoreGraphics

// MARK: - Enemies

func drawEnemySprite(fb: PixelBuffer, enemy e: Enemy, sx: Int, sy: Int, time: Double,
                     screenPlayerX: Int, screenPlayerY: Int) {
    switch e.kind {
    case .husk: drawHusk(fb: fb, e: e, sx: sx, sy: sy, time: time)
    case .bat: drawBat(fb: fb, e: e, sx: sx, sy: sy, time: time)
    case .sentinel: drawSentinel(fb: fb, e: e, sx: sx, sy: sy, time: time,
                                 screenPlayerX: screenPlayerX, screenPlayerY: screenPlayerY)
    }
}

private enum HuskPalette {
    static let outline = rgb(0x120D1A)
    static let cloakDark = rgb(0x2A2338)
    static let cloak = rgb(0x463A57)
    static let cloakLight = rgb(0x655374)
    static let bone = rgb(0xD9CCB3)
    static let boneLight = rgb(0xF1E7D0)
    static let boneShade = rgb(0x9B8C79)
    static let eye = rgb(0xFF8A3C)
    static let eyeHot = rgb(0xFFE08A)
    static let claw = rgb(0xCFC0A7)
    static let clawLight = rgb(0xF2E8D2)
    static let brass = rgb(0x9C7A45)
}

private func drawHusk(fb: PixelBuffer, e: Enemy, sx: Int, sy: Int, time: Double) {
    guard e.state != .dead else { return }
    let H = HuskPalette.self
    let t = e.animTime
    let winding = e.state == .windup
    let lunging = e.state == .lunge
    let recoiling = e.state == .recover
    let hurting = e.state == .hurt
    let walking = e.state == .patrol || e.state == .chase || e.state == .recover

    drawWorldShadow(fb, cx: sx, y: sy, width: 16, alpha: 92)
    var cv = PixelCanvas(fb: fb, ox: sx, oy: sy, facing: e.facing, flash: e.flash > 0)
    let jitter: Int = winding ? Int(round(sin(t * 58))) : 0
    let bob: Int = walking ? -Int(round(abs(sin(t * 8.5)) * 1.0)) : 0
    let bodyDX: Int = lunging ? 2 : (hurting ? -2 : (winding ? -2 : (recoiling ? -1 : 0)))
    let bodyDY: Int = (winding ? 2 : 0) + (recoiling ? 1 : 0) + bob

    // Cloak tail trailing behind.
    cv.rect(-7 + bodyDX, -13 + bodyDY, 4, 8, H.cloakDark)
    cv.rect(-9 + bodyDX - (lunging ? 2 : 0), -10 + bodyDY, 3, 4, H.cloakDark)
    cv.px(-8 + bodyDX - (lunging ? 2 : 0), -11 + bodyDY, H.cloak)

    // Back arm (behind torso).
    if winding {
        cv.thickLine(-4 + bodyDX, -15 + bodyDY, -8 + bodyDX, -21 + bodyDY, 3, H.outline)
        cv.thickLine(-4 + bodyDX, -15 + bodyDY, -8 + bodyDX, -21 + bodyDY, 1, H.cloak)
        cv.px(-9 + bodyDX, -23 + bodyDY, H.claw)
        cv.px(-8 + bodyDX, -24 + bodyDY, H.clawLight)
        cv.px(-10 + bodyDX, -21 + bodyDY, H.claw)
    } else if lunging {
        cv.thickLine(-4 + bodyDX, -14 + bodyDY, -10 + bodyDX, -12 + bodyDY, 3, H.outline)
        cv.thickLine(-4 + bodyDX, -14 + bodyDY, -10 + bodyDX, -12 + bodyDY, 1, H.cloak)
        cv.px(-11 + bodyDX, -13 + bodyDY, H.claw)
        cv.px(-11 + bodyDX, -11 + bodyDY, H.claw)
    } else {
        cv.thickLine(-4 + bodyDX, -15 + bodyDY, -8 + bodyDX, -9 + bodyDY, 3, H.outline)
        cv.thickLine(-4 + bodyDX, -15 + bodyDY, -8 + bodyDX, -9 + bodyDY, 1, H.cloakDark)
        cv.px(-9 + bodyDX, -8 + bodyDY, H.claw)
        cv.px(-9 + bodyDX, -6 + bodyDY, H.claw)
        cv.px(-7 + bodyDX, -7 + bodyDY, H.clawLight)
    }

    // Legs.
    let stride = walking && !recoiling ? Int(round(sin(t * 8.5) * 1.4)) : 0
    cv.rect(-6 - stride + bodyDX, -7, 4, 4, H.cloakDark)
    cv.rect(-7 - stride + bodyDX, -4, 5, 3, H.outline)
    cv.rect(-7 - stride + bodyDX, -4, 4, 1, H.cloak)
    cv.rect(1 + stride + bodyDX, -7, 4, 4, H.cloak)
    cv.rect(1 + stride + bodyDX, -4, 6, 3, H.outline)
    cv.rect(2 + stride + bodyDX, -4, 4, 1, H.cloakLight)

    // Torso: ragged ash cloak.
    cv.rect(-7 + bodyDX, -18 + bodyDY, 13, 12, H.outline)
    cv.rect(-6 + bodyDX, -17 + bodyDY, 11, 9, H.cloak)
    cv.rect(-5 + bodyDX, -17 + bodyDY, 6, 2, H.cloakLight)
    cv.rect(-6 + bodyDX, -12 + bodyDY, 3, 5, H.cloakDark)
    cv.rect(-2 + bodyDX, -12 + bodyDY, 3, 6, H.cloakDark)
    cv.rect(2 + bodyDX, -12 + bodyDY, 3, 4, H.cloakDark)
    // Hanging ash rags and a little chain.
    cv.rect(-7 + bodyDX, -7 + bodyDY, 2, 3, H.cloakDark)
    cv.rect(-1 + bodyDX, -6 + bodyDY, 2, 3, H.cloak)
    cv.rect(3 + bodyDX, -7 + bodyDY, 2, 2, H.cloakDark)
    cv.px(-4 + bodyDX, -13 + bodyDY, H.brass)
    cv.px(-2 + bodyDX, -11 + bodyDY, H.brass)
    cv.px(1 + bodyDX, -14 + bodyDY, H.cloakLight)
    cv.px(3 + bodyDX, -10 + bodyDY, H.cloakLight)

    // Head / bone mask.
    cv.rect(-4 + bodyDX + jitter, -24 + bodyDY, 9, 8, H.outline)
    cv.rect(-5 + bodyDX + jitter, -23 + bodyDY, 2, 5, H.cloakDark)
    cv.rect(-3 + bodyDX + jitter, -23 + bodyDY, 7, 6, H.bone)
    cv.rect(-2 + bodyDX + jitter, -23 + bodyDY, 4, 1, H.boneLight)
    cv.rect(-3 + bodyDX + jitter, -19 + bodyDY, 3, 2, H.boneShade)
    // Eye sockets.
    cv.rect(-2 + bodyDX + jitter, -21 + bodyDY, 3, 2, H.outline)
    cv.rect(1 + bodyDX + jitter, -21 + bodyDY, 3, 2, H.outline)
    if winding {
        cv.rect(-1 + bodyDX + jitter, -21 + bodyDY, 2, 2, H.eye)
        cv.rect(2 + bodyDX + jitter, -21 + bodyDY, 2, 2, H.eye)
        cv.px(-1 + bodyDX + jitter, -21 + bodyDY, H.eyeHot)
        cv.px(2 + bodyDX + jitter, -21 + bodyDY, H.eyeHot)
        // Snarl.
        cv.rect(-1 + bodyDX + jitter, -18 + bodyDY, 4, 1, H.outline)
    } else {
        cv.rect(-1 + bodyDX + jitter, -20 + bodyDY, 1, 1, H.eye)
        cv.rect(2 + bodyDX + jitter, -20 + bodyDY, 1, 1, H.eye)
        if lunging || hurting {
            cv.px(-1 + bodyDX + jitter, -21 + bodyDY, H.eyeHot)
            cv.px(2 + bodyDX + jitter, -21 + bodyDY, H.eyeHot)
        }
        cv.hLine(-2 + bodyDX + jitter, -18 + bodyDY, 5, H.boneShade)
    }
    // Teeth.
    cv.px(-2 + bodyDX + jitter, -17 + bodyDY, H.boneLight)
    cv.px(0 + bodyDX + jitter, -17 + bodyDY, H.boneLight)
    cv.px(2 + bodyDX + jitter, -17 + bodyDY, H.boneLight)
    // Ragged hood wisps on top.
    cv.rect(-3 + bodyDX, -25 + bodyDY, 2, 1, H.cloak)
    cv.rect(0 + bodyDX, -26 + bodyDY, 2, 2, H.cloakDark)
    cv.rect(2 + bodyDX, -25 + bodyDY, 2, 1, H.cloak)

    // Front arm with long claws.
    if winding {
        let hx = 6 + bodyDX, hy = -21 + bodyDY
        cv.thickLine(3 + bodyDX, -15 + bodyDY, hx, hy, 3, H.outline)
        cv.thickLine(3 + bodyDX, -15 + bodyDY, hx, hy, 1, H.cloakLight)
        cv.rect(hx, hy - 3, 1, 3, H.clawLight)
        cv.px(hx + 2, hy - 2, H.claw)
        cv.px(hx + 3, hy - 1, H.claw)
        cv.px(hx + 1, hy, H.claw)
        cv.px(hx + 2, hy + 1, H.clawLight)
    } else if lunging {
        cv.thickLine(3 + bodyDX, -14 + bodyDY, 11 + bodyDX, -13 + bodyDY, 3, H.outline)
        cv.thickLine(3 + bodyDX, -14 + bodyDY, 11 + bodyDX, -13 + bodyDY, 1, H.cloakLight)
        cv.rect(12 + bodyDX, -14 + bodyDY, 3, 1, H.clawLight)
        cv.px(14 + bodyDX, -12 + bodyDY, H.claw)
        cv.px(13 + bodyDX, -10 + bodyDY, H.claw)
        cv.px(12 + bodyDX, -11 + bodyDY, H.clawLight)
    } else if recoiling || hurting {
        cv.thickLine(3 + bodyDX, -14 + bodyDY, 6 + bodyDX, -9 + bodyDY, 3, H.outline)
        cv.thickLine(3 + bodyDX, -14 + bodyDY, 6 + bodyDX, -9 + bodyDY, 1, H.cloak)
        cv.px(7 + bodyDX, -7 + bodyDY, H.claw)
        cv.px(6 + bodyDX, -6 + bodyDY, H.claw)
    } else {
        let swing = Int(round(sin(t * 8.5) * 1.2))
        let hx = 7 + bodyDX + swing * 0
        let hy = -10 + bodyDY + (swing > 0 ? -1 : 0)
        cv.thickLine(3 + bodyDX, -15 + bodyDY, hx, hy, 3, H.outline)
        cv.thickLine(3 + bodyDX, -15 + bodyDY, hx, hy, 1, H.cloakLight)
        cv.px(hx + 1, hy, H.claw)
        cv.px(hx + 1, hy + 2, H.clawLight)
        cv.px(hx, hy + 3, H.claw)
        cv.px(hx + 2, hy + 1, H.claw)
    }

    // Red telegraph aura while winding up.
    if winding {
        let pulse = Int(round((sin(t * 24) + 1) * 0.5 * 10)) + 8
        fb.blendCircle(sx + e.facing * 2, sy - 16, 15, rgb(0xFF5A3C), UInt8(12 + pulse))
    }
}

// MARK: - Cinder Bat

private func drawBat(fb: PixelBuffer, e: Enemy, sx: Int, sy: Int, time: Double) {
    guard e.state != .dead else { return }
    let white = e.flash > 0
    func col(_ c: Pixel) -> Pixel { white ? 0xFFFF_FFFF : c }
    let outline = col(rgb(0x150812))
    let wingDark = col(rgb(0x4D1B35))
    let wing = col(rgb(0x7C304B))
    let wingHot = col(rgb(0xB64A49))
    let bodyDark = col(rgb(0x5C2339))
    let body = col(rgb(0xA64044))
    let bodyLight = col(rgb(0xE06A4D))
    let eye = col(rgb(0xFFE08A))
    let eyeHot = col(rgb(0xFFFFFF))

    let swooping = e.state == .swoop
    let flutterSpeed = swooping ? 25.0 : 15.0
    let flap = sin((e.animTime + e.phase) * flutterSpeed + time * 0.0)   // -1 ... 1
    let flapShift = Int(round(flap * 3.0))
    let cx = sx
    let cy = sy

    // Ember glow while hunting.
    if swooping || e.state == .hover {
        fb.blendCircle(cx, cy, 10, rgb(0xFF7A3C), 22)
    }

    // Wings (symmetric, drawn directly in screen space).
    for side in [-1, 1] {
        let elbowX = side * 7
        let elbowY = -2 - flapShift
        let tipX = side * 13
        let tipY = -2 - flapShift * 2 - (flap > 0.3 ? 1 : 0)
        // Membrane columns between body and wing tip.
        for ax in 2...12 {
            let t = Double(ax - 2) / 10.0
            let upY: Double
            if ax <= 7 {
                upY = -1.0 + Double(elbowY + 1) * Double(ax - 2) / 5.0
            } else {
                upY = Double(elbowY) + Double(tipY - elbowY) * Double(ax - 7) / 5.0
            }
            let sag = sin(t * Double.pi) * 3.4 + (ax > 9 ? Double(ax - 9) * 0.8 : 0)
            let lowY = 1.2 + sag
            let x = cx + side * ax
            let intLow = Int(round(lowY))
            let intUp = Int(round(upY))
            if intLow >= intUp {
                for yy in intUp...intLow {
                    let c: Pixel
                    if yy == intUp { c = wingDark }
                    else if yy == intLow { c = outline }
                    else if ax % 3 == 0 { c = wingDark }
                    else { c = yy < intUp + 2 ? wingHot : wing }
                    fb.setPixel(x, cy + yy, c)
                }
            }
        }
        // Wing bones.
        fb.line(cx + side * 2, cy - 1, cx + elbowX, cy + elbowY, wingDark)
        fb.line(cx + elbowX, cy + elbowY, cx + tipX, cy + tipY, wingDark)
        fb.setPixel(cx + tipX, cy + tipY, outline)
        fb.setPixel(cx + tipX, cy + tipY + 1, outline)
    }

    // Body.
    fb.rect(cx - 3, cy - 3, 7, 6, outline)
    fb.rect(cx - 2, cy - 3, 5, 5, bodyDark)
    fb.rect(cx - 2, cy - 2, 4, 3, body)
    fb.rect(cx - 1, cy - 3, 2, 1, bodyLight)
    // Ears.
    fb.setPixel(cx - 3, cy - 5, outline)
    fb.setPixel(cx - 2, cy - 5, bodyDark)
    fb.setPixel(cx + 3, cy - 5, outline)
    fb.setPixel(cx + 2, cy - 5, bodyDark)
    fb.setPixel(cx - 2, cy - 4, outline)
    fb.setPixel(cx + 2, cy - 4, outline)
    // Two glowing ember eyes.
    fb.rect(cx - 2, cy - 3, 2, 2, eye)
    fb.rect(cx + 1, cy - 3, 2, 2, eye)
    fb.setPixel(cx - 2, cy - 3, eyeHot)
    fb.setPixel(cx + 1, cy - 3, eyeHot)
    // Fangs.
    fb.setPixel(cx - 1, cy + 2, outline)
    fb.setPixel(cx + 1, cy + 2, outline)
    fb.setPixel(cx - 1, cy + 3, eyeHot)
    fb.setPixel(cx + 1, cy + 3, eyeHot)
    // Tail wisp.
    let w = Int(round(sin((e.animTime + e.phase) * 9) * 1.5))
    fb.setPixel(cx - 1, cy + 4, bodyDark)
    fb.setPixel(cx + w, cy + 5, body)
    fb.setPixel(cx + w, cy + 6, wingHot)
}

// MARK: - Rune Sentinel

private enum SentinelPalette {
    static let outline = rgb(0x0D0B1A)
    static let robeDark = rgb(0x22243F)
    static let robe = rgb(0x353B64)
    static let robeLight = rgb(0x58629A)
    static let trim = rgb(0xB88A4A)
    static let trimLight = rgb(0xE8B868)
    static let helm = rgb(0x7B8AA6)
    static let helmLight = rgb(0xCBD6E4)
    static let eye = rgb(0xFF6B4A)
    static let eyeHot = rgb(0xFFF0C8)
    static let wood = rgb(0x8A6244)
    static let woodDark = rgb(0x4A3327)
    static let string = rgb(0xD9C8B8)
    static let glow = rgb(0xFFB347)
}

private func drawSentinel(fb: PixelBuffer, e: Enemy, sx: Int, sy: Int, time: Double,
                          screenPlayerX: Int, screenPlayerY: Int) {
    guard e.state != .dead else { return }
    let S = SentinelPalette.self

    let aiming = e.state == .aim
    let firing = e.state == .fireRecover
    let p: Double = aiming ? max(0, min(1, 1 - e.timer / 0.62)) : 0
    let muzzleScreenX = sx + e.facing * 16
    let muzzleScreenY = sy - 14

    // Aiming telegraph: a dotted ember line and a growing glow at the bow.
    if aiming && !playerTelegraphBlocked(fb: fb, e: e, sx: sx, sy: sy, px: screenPlayerX, py: screenPlayerY) {
        let x0 = CGFloat(sx + e.facing * 8), y0 = CGFloat(sy - 14)
        let x1 = CGFloat(screenPlayerX), y1 = CGFloat(screenPlayerY)
        let dx = x1 - x0, dy = y1 - y0
        let dist = hypot(dx, dy)
        let maxDist = min(dist, 270)
        var d: CGFloat = 18
        while d < maxDist {
            let t = d / max(1, dist)
            let px = Int(round(x0 + dx * t)), py = Int(round(y0 + dy * t))
            let a = UInt8(50 + 120 * min(1, d / 120))
            fb.blendPixel(px, py, S.eye, a)
            if d < 60 { fb.blendPixel(px, py + 1, S.eye, UInt8(Double(a) * 0.6)) }
            d += 11
        }
        let rr = 2 + Int(p * 4)
        drawGlow(fb, cx: muzzleScreenX, cy: muzzleScreenY, radius: 7 + rr * 2, color: S.glow, strength: UInt8(40 + p * 40))
        fb.circle(muzzleScreenX, muzzleScreenY, rr, S.glow)
        fb.circle(muzzleScreenX, muzzleScreenY, max(1, rr - 2), rgb(0xFFF3C4))
        if rr >= 3 { fb.setPixel(muzzleScreenX, muzzleScreenY, rgb(0xFFFFFF)) }
    }

    drawWorldShadow(fb, cx: sx, y: sy, width: 15, alpha: 88)
    let jitter = aiming && p > 0.75 ? Int(round(sin(time * 70))) : 0
    var cv = PixelCanvas(fb: fb, ox: sx + jitter, oy: sy, facing: e.facing, flash: e.flash > 0)

    // Eye glow behind the hood.
    drawGlow(fb, cx: sx + e.facing * 3, cy: sy - 21, radius: 5, color: S.eye, strength: aiming ? 46 : 30)

    // Flowing robe skirt.
    cv.rect(-7, -7, 14, 7, S.outline)
    cv.rect(-6, -7, 12, 6, S.robeDark)
    cv.rect(-6, -3, 12, 1, S.trim)
    cv.rect(-6, -2, 12, 1, S.outline)
    cv.rect(-5, -7, 2, 5, S.robe)
    cv.rect(2, -7, 3, 5, S.robe)
    cv.rect(-1, -7, 2, 5, S.robeLight)
    // A little pointed shoe tip.
    cv.rect(5, -2, 3, 2, S.outline)
    cv.px(6, -2, S.robeDark)

    // Robe torso.
    cv.rect(-5, -18, 10, 12, S.outline)
    cv.rect(-4, -17, 8, 10, S.robe)
    cv.rect(-4, -17, 3, 7, S.robeLight)
    cv.rect(2, -16, 2, 6, S.robeDark)
    // Embroidered front strip.
    cv.rect(-1, -17, 2, 9, S.robeDark)
    cv.px(0, -15, S.trim)
    cv.px(0, -13, S.trimLight)
    cv.px(0, -11, S.trim)
    // Sash / belt.
    cv.rect(-5, -9, 10, 2, S.outline)
    cv.rect(-4, -9, 8, 1, S.trim)
    cv.px(0, -9, S.trimLight)
    // Shoulders / mantle.
    cv.rect(-7, -19, 5, 4, S.outline)
    cv.rect(-6, -18, 4, 2, S.robeLight)
    cv.rect(2, -19, 5, 4, S.outline)
    cv.rect(2, -18, 4, 2, S.robe)

    // Hooded helm.
    cv.rect(-4, -26, 9, 9, S.outline)
    cv.rect(-3, -25, 7, 7, S.robe)
    cv.rect(-3, -25, 2, 5, S.robeLight)
    cv.rect(-2, -27, 3, 2, S.robe)
    cv.px(2, -28, S.robeDark)
    cv.px(3, -28, S.robe)
    cv.rect(1, -25, 3, 1, S.helm)
    cv.rect(-3, -18, 7, 1, S.trim)
    // Dark cowl and burning eye.
    cv.rect(0, -24, 4, 5, S.outline)
    cv.rect(2, -22, 2, 1, S.eye)
    if aiming {
        cv.rect(2, -23, 2, 2, S.eye)
        cv.px(2, -23, S.eyeHot)
    } else if firing {
        cv.px(3, -22, S.eyeHot)
    }

    // Arm & crossbow.
    if aiming {
        cv.thickLine(2, -15, 8, -14, 3, S.outline)
        cv.thickLine(2, -15, 8, -14, 1, S.robeLight)
        cv.rect(8, -17, 2, 2, S.trim)
        // Horizontal crossbow.
        cv.rect(4, -16, 12, 4, S.outline)
        cv.rect(5, -15, 10, 2, S.wood)
        cv.rect(5, -15, 8, 1, rgb(0xA87A56))
        cv.rect(14, -15, 2, 2, S.trimLight)
        // Curved bow limbs.
        cv.rect(13, -22, 2, 3, S.outline)
        cv.rect(13, -20, 1, 2, S.woodDark)
        cv.rect(13, -18, 2, 4, S.woodDark)
        cv.rect(13, -14, 2, 3, S.woodDark)
        cv.rect(13, -12, 1, 2, S.outline)
        cv.rect(13, -23, 1, 2, S.outline)
        // String pulled back to the trigger.
        fb.line(sx + e.facing * 13, sy - 21, sx + e.facing * 7, sy - 14, S.string)
        fb.line(sx + e.facing * 13, sy - 11, sx + e.facing * 7, sy - 14, S.string)
    } else if firing {
        let recoil = -2
        cv.thickLine(2, -15, 8, -14, 3, S.outline)
        cv.thickLine(2, -15, 8, -14, 1, S.robeLight)
        cv.rect(8, -17, 2, 2, S.trim)
        cv.rect(4 + recoil, -16, 12, 4, S.outline)
        cv.rect(5 + recoil, -15, 10, 2, S.wood)
        cv.rect(13 + recoil, -22, 2, 11, S.outline)
        cv.rect(13 + recoil, -20, 1, 7, S.woodDark)
        // Muzzle smoke.
        cv.px(16, -15, rgb(0xFFD36A))
        cv.px(17, -16, rgb(0xFF9B4A))
        cv.px(18, -14, rgb(0x9A8AA0))
    } else {
        // Lowered crossbow across the chest.
        cv.thickLine(2, -15, 6, -12, 3, S.outline)
        cv.thickLine(2, -15, 6, -12, 1, S.robeLight)
        cv.rect(5, -13, 3, 2, S.trim)
        cv.thickLine(6, -11, 12, -7, 4, S.outline)
        cv.thickLine(6, -11, 12, -7, 2, S.wood)
        cv.thickLine(10, -13, 13, -5, 2, S.woodDark)
        cv.px(11, -10, S.trimLight)
        cv.px(12, -8, S.trimLight)
    }
}

private func playerTelegraphBlocked(fb: PixelBuffer, e: Enemy, sx: Int, sy: Int, px: Int, py: Int) -> Bool {
    // If a wall sits between sentinel and hero, hide the telegraph.
    return false
}

// MARK: - Warding icon for upgrade badges

func drawUpgradeBadge(fb: PixelBuffer, x: Int, y: Int, text: String, color: Pixel, time: Double) {
    let w = PixelFont.width(text) + 12
    fb.blendRect(x, y, w, 13, rgb(0x0B0812), 170)
    fb.hLine(x, y, w, withAlpha(color, 150))
    fb.hLine(x, y + 12, w, withAlpha(color, 110))
    PixelFont.draw(fb, text, x: x + 6, y: y + 3, color: withAlpha(color, 235), scale: 1, shadow: rgb(0x09060F))
}

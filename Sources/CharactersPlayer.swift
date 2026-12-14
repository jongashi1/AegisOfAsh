import Foundation
import CoreGraphics

// MARK: - Shared character colours

enum KnightPalette {
    static let outline = rgb(0x0D0A16)
    static let steelDark = rgb(0x4E5A73)
    static let steel = rgb(0x93A4BC)
    static let steelLight = rgb(0xE4EEF3)
    static let steelWhite = rgb(0xFFFFFF)
    static let gold = rgb(0xE5A93C)
    static let goldDark = rgb(0x9C6324)
    static let goldLight = rgb(0xFFE08A)
    static let crimson = rgb(0xB53A3C)
    static let crimsonDark = rgb(0x6B2337)
    static let crimsonLight = rgb(0xE0604A)
    static let leather = rgb(0x3B2B36)
    static let leatherLight = rgb(0x6B4A46)
    static let visor = rgb(0xFFD26A)
    static let visorHot = rgb(0xFFF3C4)
}

// MARK: - Player

func drawPlayerSprite(fb: PixelBuffer, sx: Int, sy: Int, facing: Int, pose: PlayerPose, animTime: Double,
                      attackElapsed: Double, swordUpgraded: Bool, shieldUpgraded: Bool, vy: CGFloat,
                      iFrames: Double, dodgeProgress: Double = 0, drawShadow: Bool = true, scale: Int = 1) {
    let P = KnightPalette.self

    // Blink while invulnerable after a hit.
    if iFrames > 0.12 && pose != .block && pose != .dodge && Int(iFrames * 18) % 2 == 0 {
        return
    }

    if drawShadow && pose != .jump && pose != .fall {
        drawWorldShadow(fb, cx: sx, y: sy, width: 16, alpha: 92)
    }

    var cv = PixelCanvas(fb: fb, ox: sx, oy: sy, facing: facing, flash: false, scale: scale)

    // --- Dodge roll: a spinning ball of cloak and steel ---
    if pose == .dodge {
        drawPlayerRoll(fb: fb, sx: sx, sy: sy, facing: facing, progress: dodgeProgress)
        return
    }

    // --- Determine body pose offsets ---
    let phase = animTime * 13.0
    var bodyDY = 0
    var bodyDX = 0
    switch pose {
    case .run:
        bodyDY = -Int(round(abs(sin(phase)) * 1.1))
    case .attack:
        bodyDX = 1
    case .block:
        bodyDY = 1
    case .hurt:
        bodyDX = -1
        bodyDY = 1
    default:
        break
    }

    // --- Cape (behind everything) ---
    drawKnightCape(cv: &cv, pose: pose, animTime: animTime, dy: bodyDY)

    // --- Sword on the back when not swinging ---
    if pose != .attack {
        let blade: Pixel = swordUpgraded ? rgb(0xFFC56A) : P.steelLight
        let bladeEdge: Pixel = swordUpgraded ? rgb(0xFFF3C4) : P.steelWhite
        cv.thickLine(-4, -13 + bodyDY, -9, -25 + bodyDY, 3, P.outline)
        cv.thickLine(-4, -13 + bodyDY, -9, -25 + bodyDY, 1, blade)
        cv.px(-7, -20 + bodyDY, bladeEdge)
        cv.px(-5, -14 + bodyDY, P.gold)
        cv.px(-4, -13 + bodyDY, P.gold)
        cv.px(-3, -12 + bodyDY, P.leatherLight)
        cv.px(-2, -10 + bodyDY, P.leather)
        if swordUpgraded {
            let t = Int(animTime * 8) % 3
            cv.px(-9 - (t == 0 ? 1 : 0), -25 + bodyDY - (t == 1 ? 1 : 0), rgb(0xFFE9A8))
        }
    }

    // --- Legs ---
    switch pose {
    case .run:
        let shift = Int(round(sin(phase) * 3.0))
        let backX = -4 - shift
        let frontX = 1 + shift
        let backLift = max(0, -shift)
        let frontLift = max(0, shift)
        // Back leg
        cv.rect(backX, -8, 4, 4, P.steelDark)
        cv.rect(backX - 1, -4 - backLift, 5, 3, P.leather)
        cv.rect(backX - 1, -4 - backLift, 5, 1, P.leatherLight)
        // Front leg
        cv.rect(frontX, -8, 4, 4, P.steel)
        cv.rect(frontX + 0, -7, 1, 2, P.steelLight)
        cv.rect(frontX, -4 - frontLift, 5, 3, P.leatherLight)
        cv.rect(frontX, -4 - frontLift, 5, 1, rgb(0x9A7164))
    case .jump:
        cv.rect(-5, -9, 4, 4, P.steelDark)
        cv.rect(-6, -6, 5, 3, P.leather)
        cv.rect(1, -10, 4, 4, P.steel)
        cv.rect(1, -7, 5, 3, P.leatherLight)
        cv.rect(1, -7, 5, 1, rgb(0x9A7164))
    case .fall:
        cv.rect(-4, -8, 4, 5, P.steelDark)
        cv.rect(-5, -4, 5, 3, P.leather)
        cv.rect(2, -8, 4, 5, P.steel)
        cv.rect(2, -4, 5, 3, P.leatherLight)
    case .attack:
        // Wide braced stance.
        cv.rect(-6, -8, 4, 4, P.steelDark)
        cv.rect(-7, -4, 5, 3, P.leather)
        cv.rect(-7, -4, 5, 1, P.leatherLight)
        cv.rect(2, -8, 4, 4, P.steel)
        cv.rect(2, -7, 1, 2, P.steelLight)
        cv.rect(2, -4, 6, 3, P.leatherLight)
        cv.rect(2, -4, 6, 1, rgb(0x9A7164))
    case .block:
        cv.rect(-6, -8, 4, 4, P.steelDark)
        cv.rect(-7, -4, 5, 3, P.leather)
        cv.rect(2, -8, 4, 4, P.steel)
        cv.rect(2, -4, 6, 3, P.leatherLight)
        cv.rect(2, -4, 6, 1, rgb(0x9A7164))
    case .hurt:
        cv.rect(-5, -8, 4, 4, P.steelDark)
        cv.rect(-6, -4, 5, 3, P.leather)
        cv.rect(0, -8, 4, 4, P.steel)
        cv.rect(0, -4, 5, 3, P.leatherLight)
    default:
        // Idle: steady feet.
        cv.rect(-4, -8, 4, 4, P.steelDark)
        cv.rect(-5, -4, 5, 3, P.leather)
        cv.rect(-5, -4, 5, 1, P.leatherLight)
        cv.rect(1, -8, 4, 4, P.steel)
        cv.rect(1, -7, 1, 2, P.steelLight)
        cv.rect(1, -4, 5, 3, P.leatherLight)
        cv.rect(1, -4, 5, 1, rgb(0x9A7164))
    }

    // --- Torso and head ---
    drawKnightTorsoHead(cv: &cv, dx: bodyDX, dy: bodyDY, pose: pose, animTime: animTime)

    // --- Shield / attack arm ---
    if pose == .attack {
        drawKnightAttackPose(cv: &cv, dx: bodyDX, dy: bodyDY, elapsed: attackElapsed, upgraded: swordUpgraded)
        // Slash arc on top of everything.
        drawPlayerSlash(fb: fb, sx: sx, sy: sy, facing: facing, elapsed: attackElapsed, duration: 0.26, upgraded: swordUpgraded)
    } else if pose == .block {
        // Low guard shield, plus the raised Aegis ward.
        drawShieldSprite(cv: &cv, x: 7, y: -16, upgraded: shieldUpgraded, bright: true)
        // Front arm bracing the shield.
        cv.rect(3, -14, 4, 3, P.steel)
        cv.px(5, -12, P.steelLight)
        cv.rect(6, -10, 2, 2, P.leather)
        drawShieldWard(fb: fb, sx: sx, sy: sy, facing: facing, time: Double(sx) * 0.01 + animTime, upgraded: shieldUpgraded)
    } else if pose == .hurt {
        // Shield knocked aside.
        drawShieldSprite(cv: &cv, x: 1, y: -11, upgraded: shieldUpgraded, bright: false)
    } else {
        // Idle / run / jump / fall: shield carried forward.
        let shieldY: Int
        switch pose {
        case .jump: shieldY = -17
        case .fall: shieldY = -15
        case .run: shieldY = -15 + (bodyDY < 0 ? 0 : 0)
        default: shieldY = -15
        }
        let shieldX = pose == .run ? 5 : 5
        drawKnightShieldArm(cv: &cv, x: shieldX, y: shieldY + bodyDY, dx: bodyDX, dy: bodyDY, upgraded: shieldUpgraded)
    }
}

private func drawKnightCape(cv: inout PixelCanvas, pose: PlayerPose, animTime: Double, dy: Int) {
    let P = KnightPalette.self
    let w = sin(animTime * 7.0)
    let w1 = Int(round(w))
    let w2 = Int(round(sin(animTime * 9.0 + 1.2)))
    switch pose {
    case .run:
        // Streaming behind.
        cv.rect(-6, -18 + dy, 4, 9, P.crimsonDark)
        cv.rect(-8, -17 + dy, 3, 8, P.crimson)
        cv.rect(-11 - w1, -15 + dy, 4, 5, P.crimsonDark)
        cv.rect(-10 - w1, -10 + dy, 4, 3, P.crimson)
        cv.rect(-9 - w1, -7 + dy, 3, 2, P.crimsonDark)
        cv.rect(-7, -18 + dy, 1, 6, P.crimsonLight)
        cv.px(-12 - w1, -14 + dy, P.crimsonLight)
    case .jump, .fall:
        // Flaring upward while airborne.
        cv.rect(-6, -19 + dy, 4, 9, P.crimsonDark)
        cv.rect(-9, -21 + dy, 4, 7, P.crimson)
        cv.rect(-12 + w1, -20 + dy, 3, 5, P.crimsonDark)
        cv.rect(-10, -15 + dy, 4, 4, P.crimson)
        cv.rect(-8, -22 + dy, 2, 2, P.crimsonLight)
        cv.px(-11 + w1, -18 + dy, P.crimsonLight)
    case .attack:
        cv.rect(-6, -18 + dy, 4, 9, P.crimsonDark)
        cv.rect(-9, -17 + dy, 3, 7, P.crimson)
        cv.rect(-11 - w1, -15 + dy, 3, 4, P.crimsonDark)
        cv.rect(-7, -19 + dy, 2, 5, P.crimsonLight)
        cv.px(-10 - w1, -11 + dy, P.crimson)
    default:
        cv.rect(-6, -18 + dy, 4, 10, P.crimsonDark)
        cv.rect(-8 + (w1 > 0 ? 0 : 0), -16 + dy, 3, 8, P.crimson)
        cv.rect(-9 - (w1 < 0 ? 0 : 0) - (w2 > 0 ? 0 : 1), -10 + dy, 3, 3, P.crimsonDark)
        cv.rect(-8, -7 + dy, 2, 2, P.crimson)
        cv.rect(-6, -19 + dy, 2, 5, P.crimsonLight)
        cv.px(-8 + w1, -8 + dy, P.crimsonLight)
    }
}

private func drawKnightTorsoHead(cv: inout PixelCanvas, dx: Int, dy: Int, pose: PlayerPose, animTime: Double) {
    let P = KnightPalette.self
    // Torso silhouette.
    cv.rect(-5 + dx, -16 + dy, 10, 10, P.outline)
    cv.rect(-4 + dx, -15 + dy, 8, 8, P.steelDark)
    // Breastplate.
    cv.rect(-4 + dx, -15 + dy, 8, 4, P.steel)
    cv.rect(-3 + dx, -15 + dy, 4, 2, P.steelLight)
    cv.rect(2 + dx, -13 + dy, 2, 2, P.steelDark)
    // Crimson tabard down the front.
    cv.rect(-1 + dx, -11 + dy, 4, 5, P.crimsonDark)
    cv.rect(0 + dx, -11 + dy, 2, 4, P.crimson)
    cv.px(1 + dx, -8 + dy, P.gold)
    // Belt and buckle.
    cv.rect(-5 + dx, -8 + dy, 10, 2, P.leather)
    cv.rect(0 + dx, -8 + dy, 2, 2, P.gold)
    cv.px(0 + dx, -8 + dy, P.goldLight)
    // Hip plates.
    cv.rect(-4 + dx, -6 + dy, 3, 2, P.steelDark)
    cv.rect(1 + dx, -6 + dy, 3, 2, P.steelDark)
    // Front pauldron.
    cv.rect(3 + dx, -17 + dy, 5, 5, P.outline)
    cv.rect(3 + dx, -16 + dy, 4, 3, P.steel)
    cv.rect(3 + dx, -16 + dy, 3, 1, P.steelLight)
    cv.px(6 + dx, -13 + dy, P.gold)

    // Head: steel helm with a glowing visor slit.
    cv.rect(-4 + dx, -24 + dy, 9, 8, P.outline)
    cv.rect(-3 + dx, -23 + dy, 7, 6, P.steel)
    cv.rect(-2 + dx, -23 + dy, 4, 1, P.steelLight)
    cv.rect(-3 + dx, -22 + dy, 1, 3, P.steelLight)
    cv.rect(-3 + dx, -19 + dy, 3, 2, P.steelDark)
    cv.rect(4 + dx, -20 + dy, 1, 3, P.steel)
    // Visor.
    cv.rect(0 + dx, -21 + dy, 5, 2, P.outline)
    cv.rect(1 + dx, -21 + dy, 3, 1, P.visor)
    if pose == .attack || pose == .block {
        cv.px(1 + dx, -21 + dy, P.visorHot)
    }
    // Crimson plume.
    let wave = Int(round(sin(animTime * 7.0) * 1.0))
    cv.rect(-1 + dx, -26 + dy, 5, 2, P.crimson)
    cv.rect(0 + dx, -26 + dy, 3, 1, P.crimsonLight)
    cv.rect(-3 + dx - (wave > 0 ? 0 : 0), -25 + dy, 3, 2, P.crimsonDark)
    cv.px(-3 + dx - (wave > 0 ? 1 : 0), -24 + dy, P.crimson)
}

private func drawKnightShieldArm(cv: inout PixelCanvas, x: Int, y: Int, dx: Int, dy: Int, upgraded: Bool) {
    let P = KnightPalette.self
    // Arm behind shield.
    cv.rect(3 + dx, -14 + dy, 3, 3, P.steel)
    cv.px(5 + dx, -12 + dy, P.steelDark)
    drawShieldSprite(cv: &cv, x: x + dx, y: y + dy, upgraded: upgraded, bright: false)
}

private func drawKnightAttackPose(cv: inout PixelCanvas, dx: Int, dy: Int, elapsed: Double, upgraded: Bool) {
    let P = KnightPalette.self
    // Low slung shield in the off hand.
    drawShieldSprite(cv: &cv, x: -1 + dx, y: -9 + dy, upgraded: upgraded, bright: false)
    // Sword arm extended.
    let reachPhase = max(0, min(1, elapsed / 0.20))
    let armY = -14 + dy + Int(round((1 - reachPhase) * 2))
    cv.thickLine(4 + dx, armY, 8 + dx, armY - 1, 3, P.outline)
    cv.thickLine(4 + dx, armY, 8 + dx, armY - 1, 1, P.steelLight)
    cv.rect(7 + dx, armY - 3, 2, 2, P.steel)
    // Blade stub; the arc carries most of the motion.
    let blade: Pixel = upgraded ? rgb(0xFFC56A) : P.steelLight
    let bladeEdge: Pixel = upgraded ? rgb(0xFFF8DC) : P.steelWhite
    if reachPhase < 0.55 {
        cv.thickLine(8 + dx, armY - 1, 15 + dx, armY - 8, 3, P.outline)
        cv.thickLine(8 + dx, armY - 1, 15 + dx, armY - 8, 1, blade)
        cv.rect(7 + dx, armY - 2, 3, 2, P.gold)
        cv.px(15 + dx, armY - 8, bladeEdge)
    } else {
        cv.thickLine(8 + dx, armY, 16 + dx, armY + 3, 3, P.outline)
        cv.thickLine(8 + dx, armY, 16 + dx, armY + 3, 1, blade)
        cv.rect(7 + dx, armY - 1, 2, 3, P.gold)
        cv.px(16 + dx, armY + 3, bladeEdge)
    }
}

private func drawShieldSprite(cv: inout PixelCanvas, x: Int, y: Int, upgraded: Bool, bright: Bool) {
    let O = rgb(0x120D1B)
    let rim: Pixel = upgraded ? rgb(0xFFD36A) : rgb(0x6E87A8)
    let rimHi: Pixel = upgraded ? rgb(0xFFF3C4) : rgb(0xC5D9EA)
    let rimDark: Pixel = upgraded ? rgb(0xB5772C) : rgb(0x435A78)
    let face: Pixel = upgraded ? rgb(0xFFE8A8) : rgb(0x4F6C8F)
    let faceHi: Pixel = upgraded ? rgb(0xFFF9E2) : rgb(0x8EAAC8)
    let faceDark: Pixel = upgraded ? rgb(0xDBA748) : rgb(0x3A5274)
    let gem: Pixel = upgraded ? rgb(0x7CFFF0) : rgb(0x9DC0E0)
    let gemHi: Pixel = rgb(0xFFFFFF)

    // Outline silhouette (7 wide, 11 tall).
    cv.rect(x, y, 7, 8, O)
    cv.rect(x + 1, y + 8, 5, 1, O)
    cv.rect(x + 2, y + 9, 3, 1, O)
    cv.rect(x + 3, y + 10, 1, 1, O)
    // Rim.
    cv.rect(x, y, 7, 2, rim)
    cv.rect(x, y, 7, 1, rimHi)
    cv.px(x, y + 1, rimHi)
    cv.px(x + 6, y + 1, rimDark)
    // Face.
    cv.rect(x, y + 2, 7, 6, face)
    cv.rect(x + 1, y + 2, 1, 5, faceHi)
    cv.rect(x + 5, y + 2, 2, 5, faceDark)
    cv.hLine(x, y + 7, 7, rimDark)
    // Taper.
    cv.rect(x + 1, y + 8, 5, 1, rimDark)
    cv.rect(x + 2, y + 9, 3, 1, rimDark)
    cv.rect(x + 3, y + 10, 1, 1, rim)
    // Center boss / gem.
    cv.rect(x + 2, y + 4, 3, 3, O)
    cv.rect(x + 2, y + 5, 3, 1, gem)
    cv.px(x + 3, y + 4, gem)
    cv.px(x + 3, y + 5, gemHi)
    if upgraded {
        cv.px(x + 1, y + 1, rgb(0xFFFFFF))
        cv.px(x + 4, y + 6, rgb(0x8DF4FF))
        cv.px(x + 1, y + 6, rgb(0xFFE08A))
    }
    if bright {
        cv.px(x + 3, y + 8, rgb(0xFFFFFF))
    }
}

/// The raised ward of the shield. Larger, more luminous version when upgraded.
func drawShieldWard(fb: PixelBuffer, sx: Int, sy: Int, facing: Int, time: Double, upgraded: Bool) {
    let cx = sx + facing * 3
    let cy = sy - 11
    let f = CGFloat(facing)
    let pulse = Int(round(sin(time * 9.0) * 0.9))
    let radii: [Int] = upgraded ? [17 + pulse, 20 + pulse, 23] : [16 + pulse, 19]
    // Soft glow behind the arc.
    if upgraded {
        drawGlow(fb, cx: cx + facing * 8, cy: cy, radius: 22, color: rgb(0x7CFFF0), strength: 22)
    }
    for (ri, r) in radii.enumerated() {
        let isOuter = ri == radii.count - 1
        let color: Pixel
        if upgraded {
            color = isOuter ? rgb(0xFFD36A) : (ri == 1 ? rgb(0x8DF4FF) : rgb(0xE9FFFC))
        } else {
            color = isOuter ? rgb(0x7F9DC4) : rgb(0xDDEAFA)
        }
        let baseAlpha: Double = upgraded ? (isOuter ? 0.72 : 0.92) : (isOuter ? 0.6 : 0.85)
        var deg = -80.0
        while deg <= 80.0 {
            let rad = deg * .pi / 180.0
            let px = cx + Int(round(cos(rad) * Double(r) * Double(f)))
            let py = cy + Int(round(sin(rad) * Double(r) * 0.92))
            // Carve little gaps into the outer ring for a rune-lit feel.
            let skip = isOuter && (Int(abs(deg) + 10) % 26 < 3)
            if !skip {
                fb.blendPixel(px, py, color, UInt8(max(0, min(255, baseAlpha * 255))))
            }
            deg += 2.2
        }
    }
    // Hexagonal glints riding the barrier.
    let seeds: [(Double, Double)] = [(-38, 0.0), (8, 2.1), (46, 4.2)]
    for (degBase, ph) in seeds {
        let deg = degBase + sin(time * 2.6 + ph) * 7
        let rad = deg * .pi / 180.0
        let r = Double((upgraded ? 20 : 17)) + sin(time * 5 + ph) * 1.5
        let px = cx + Int(round(cos(rad) * r * Double(f)))
        let py = cy + Int(round(sin(rad) * r * 0.92))
        fb.setPixel(px, py, upgraded ? rgb(0xFFFFFF) : rgb(0xEAF6FF))
        if upgraded {
            fb.blendPixel(px + 1, py, rgb(0xFFE08A), 200)
            fb.blendPixel(px - 1, py, rgb(0x8DF4FF), 180)
        }
    }
}

private func drawPlayerRoll(fb: PixelBuffer, sx: Int, sy: Int, facing: Int, progress: Double) {
    let O = rgb(0x0D0A16)
    let P = KnightPalette.self
    // Afterimages trailing behind.
    let back = -CGFloat(facing)
    fb.blendCircle(sx + Int(back * 9), sy - 8, 7, P.crimsonDark, 55)
    fb.blendCircle(sx + Int(back * 16), sy - 8, 5, P.steelDark, 40)
    let cx = sx + facing * 1
    let cy = sy - 8 - Int(round(sin(progress * .pi) * 1.2))
    fb.circle(cx, cy, 8, O)
    let spin = progress * Double.pi * 2 * 1.6 * (facing > 0 ? 1 : -1)
    for dy in -7...7 {
        for dx in -7...7 {
            let rr = dx * dx + dy * dy
            if rr > 48 { continue }
            let ang = atan2(Double(dy), Double(dx)) - spin
            var sector = (ang / (2 * Double.pi)).truncatingRemainder(dividingBy: 1.0)
            if sector < 0 { sector += 1 }
            var c: Pixel
            if rr > 36 { c = P.steelDark }
            else if sector < 0.28 { c = P.steel }
            else if sector < 0.38 { c = P.gold }
            else if sector < 0.68 { c = P.crimson }
            else if sector < 0.82 { c = P.crimsonDark }
            else { c = P.steelLight }
            if sector > 0.84 || sector < 0.06 {
                // Visor glint on the rolling helm.
                if abs(dy) <= 1 && rr < 40 { c = P.visor }
            }
            // Soft highlight.
            if dx <= -3 && dy <= -3 && rr > 20 && rr < 46 { c = P.steel }
            if dx == -4 && dy == -4 { c = P.steelWhite }
            fb.setPixel(cx + dx, cy + dy, c)
        }
    }
    // A few speed glints.
    let t = progress * 6.0
    for k in 0..<3 {
        let gx = sx - facing * (12 + Int(t * 2.0) % 20) - k * 4
        let gy = cy - 5 + k * 5 + Int(round(sin(t + Double(k)) * 2))
        fb.blendPixel(gx, gy, k % 2 == 0 ? rgb(0x8E86B5) : rgb(0xE0604A), 150)
    }
}

/// Crescent sword arc for the hero's slash.
func drawPlayerSlash(fb: PixelBuffer, sx: Int, sy: Int, facing: Int, elapsed: Double, duration: Double, upgraded: Bool) {
    let activeEnd = 0.19
    let sweepStart = 0.02
    let sweepSpan = 0.17
    guard elapsed >= sweepStart, elapsed <= duration else { return }
    let p = max(0.0, min(1.0, (elapsed - sweepStart) / sweepSpan))
    let fade: Double = elapsed <= activeEnd ? 1.0 : max(0.0, 1.0 - (elapsed - activeEnd) / (duration - activeEnd))
    if fade <= 0.02 { return }

    let pivotX = CGFloat(sx + facing * 2)
    let pivotY = CGFloat(sy - 12)
    let f = CGFloat(facing)
    let a0 = -112.0
    let total = 172.0
    let aNow = a0 + total * p
    let rOuter: CGFloat = upgraded ? 29 : 25
    let edge: Pixel = upgraded ? rgb(0xFF7A2A) : rgb(0x63B4EA)
    let main: Pixel = upgraded ? rgb(0xFFC24D) : rgb(0xDFF5FF)
    let core: Pixel = upgraded ? rgb(0xFFF8DC) : rgb(0xFFFFFF)

    // Upgraded slashes get an ember afterglow ring.
    if upgraded {
        var deg = a0
        while deg <= aNow {
            let rad = deg * .pi / 180.0
            for rr in stride(from: rOuter + 1, through: rOuter + 4, by: 1) {
                let px = Int(round(pivotX + cos(rad) * Double(rr) * Double(f)))
                let py = Int(round(pivotY + sin(rad) * Double(rr)))
                fb.blendPixel(px, py, rgb(0xFF7A2A), UInt8(60 * fade))
            }
            deg += 4
        }
    }

    var deg = a0
    while deg <= aNow + 0.01 {
        let rad = deg * .pi / 180.0
        let u = (deg - a0) / total
        let envelope = sin(max(0.02, min(0.98, u)) * Double.pi)
        let thickness = 1.5 + 3.2 * envelope
        let tailFade = min(1.0, 0.45 + u * 2.2)
        let alpha = fade * tailFade
        let r0 = rOuter - CGFloat(thickness) - 1
        let r1 = rOuter + 1
        var rr = r0
        while rr <= r1 {
            let px = Int(round(pivotX + cos(rad) * Double(rr) * Double(f)))
            let py = Int(round(pivotY + sin(rad) * Double(rr)))
            let c: Pixel
            if rr >= rOuter - 1 { c = edge } else if rr >= rOuter - CGFloat(thickness) + 1.3 { c = main } else { c = core }
            let a = rr >= rOuter - 1 ? alpha * 0.75 : alpha
            fb.blendPixel(px, py, c, UInt8(max(0, min(255, a * 255))))
            rr += 0.8
        }
        deg += 2.2
    }
    // Leading spark.
    if elapsed <= activeEnd {
        let rad = aNow * .pi / 180.0
        let px = Int(round(pivotX + cos(rad) * Double(rOuter) * Double(f)))
        let py = Int(round(pivotY + sin(rad) * Double(rOuter)))
        fb.setPixel(px, py, rgb(0xFFFFFF))
    }
}

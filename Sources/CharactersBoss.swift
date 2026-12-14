import Foundation
import CoreGraphics

private enum BP {
    static let outline = rgb(0x09060F)
    static let armorDark = rgb(0x1B1528)
    static let armor = rgb(0x2E2742)
    static let armorLight = rgb(0x50446A)
    static let armorHi = rgb(0x76658F)
    static let trim = rgb(0xB8863E)
    static let trimLight = rgb(0xFFD06A)
    static let capeDark = rgb(0x3C0F24)
    static let cape = rgb(0x6E1830)
    static let capeLight = rgb(0xA8263C)
    static let ember = rgb(0xFF7A2E)
    static let emberHot = rgb(0xFFE08A)
    static let white = rgb(0xFFFFFF)
    static let bone = rgb(0xD9CDB8)
    static let boneShade = rgb(0x9C8F81)
    static let blade = rgb(0x777C99)
    static let bladeHot = rgb(0x8A5B78)
    static let bladeLight = rgb(0xD9DCEA)
    static let spectral = rgb(0xA35BE8)
    static let spectralLight = rgb(0xE2B5FF)
}

/// Draws the Hollow King. `sx, sy` are the screen position of his feet.
func drawBossSprite(fb: PixelBuffer, boss b: Boss, sx: Int, sy: Int, time: Double, cam: CGPoint,
                    playerScreenX: Int, playerScreenY: Int) {
    // Defeated: only a few embers remain.
    if b.state == .dead { return }

    let st = b.state
    let phase2 = b.phase == 2
    let floorScreenY = Int(round(480 - cam.y))
    let dying = st == .dying

    // Shadow (smaller when airborne).
    if st == .leapAir {
        let height = max(0, floorScreenY - sy)
        let w = max(14, 32 - height / 5)
        fb.blendRect(sx - w / 2, floorScreenY - 2, w, 3, rgb(0x05030A), 70)
    } else {
        drawWorldShadow(fb, cx: sx, y: sy, width: st == .dormant ? 26 : 32, alpha: 105)
    }

    // Flicker during the phase shift.
    var flash = b.flash > 0
    if st == .phaseShift && Int(b.stateTime * 18) % 2 == 0 && b.stateTime < 0.75 { flash = true }
    if st == .intro && Int(b.stateTime * 14) % 2 == 0 && b.stateTime < 0.45 { flash = true }

    // --- Pose selection ---
    var upperDY = 0
    var headDY = 0
    var lean = 0
    var flared = false
    var tucked = false
    var swordBase = (10, -24)
    var swordTip = (14, -1)
    var drawSlash = false
    var slashProgress = 0.0
    var orb: (x: Int, y: Int, r: Int)? = nil
    var freeHand = (-14, -20)

    switch st {
    case .dormant:
        upperDY = 2
        headDY = 2
        freeHand = (-13, -21)
    case .intro:
        let k = max(0, min(1, b.stateTime / 1.05))
        upperDY = Int(round((1 - k) * 8))
        headDY = Int(round((1 - k) * 2))
        flared = true
        freeHand = (-18, -38 + upperDY)
    case .idle:
        let walk = abs(b.playerDistanceForWalk()) > 0.1
        upperDY = walk ? -Int(round(abs(sin(b.animTime * 6.0)))) : 0
        freeHand = (-14, -21 + upperDY)
    case .phaseShift:
        upperDY = 2 + Int(round(sin(b.stateTime * 45)))
        headDY = -1
        flared = true
        freeHand = (-18, -39 + upperDY)
    case .cleaveWindup:
        let p = 1 - max(0, min(1, b.timer / (phase2 ? 0.40 : 0.52)))
        upperDY = -1
        lean = -1
        flared = p > 0.5
        // Sweep the blade up and behind the crown.
        let bx = 8, by = -29
        let tx = Int(round(Double(14) + (Double(-8 - 14) * p)))
        let ty = Int(round(Double(-1) + (Double(-53 + 1) * p)))
        swordBase = (bx, by)
        swordTip = (tx, ty)
        freeHand = (-17, -34 + upperDY)
    case .cleaveActive:
        let activeDur = phase2 ? 0.17 : 0.19
        let p = max(0, min(1, b.stateTime / activeDur))
        slashProgress = p
        drawSlash = true
        upperDY = 1
        lean = 2
        // Blade follows the sweep from overhead to low in front.
        let ang = (-112.0 + 158.0 * p) * .pi / 180.0
        let bx = 9, by = -29
        swordBase = (bx, by)
        swordTip = (bx + Int(round(cos(ang) * 34)), by + Int(round(sin(ang) * 34)))
        freeHand = (-15, -23 + upperDY)
    case .cleaveRecover:
        upperDY = 3
        lean = 1
        headDY = 1
        swordBase = (10, -21)
        swordTip = (31, -2)
        freeHand = (-14, -18 + upperDY)
    case .dashWindup:
        upperDY = 4
        lean = -2
        flared = true
        swordBase = (5, -22)
        swordTip = (25, -5)
        freeHand = (-15, -24 + upperDY)
    case .dashActive:
        upperDY = 1
        lean = 3
        flared = true
        swordBase = (9, -27)
        swordTip = (41, -21)
        freeHand = (-17, -28 + upperDY)
    case .dashRecover:
        upperDY = 4
        lean = -1
        headDY = 1
        swordBase = (10, -21)
        swordTip = (29, -2)
        freeHand = (-14, -19 + upperDY)
    case .leapCrouch:
        upperDY = 5
        lean = -1
        headDY = 1
        swordBase = (5, -23)
        swordTip = (-3, -43)
        freeHand = (-14, -20 + upperDY)
    case .leapAir:
        upperDY = -2
        lean = 1
        tucked = true
        flared = true
        headDY = -1
        swordBase = (8, -31)
        swordTip = (23, -53)
        freeHand = (-17, -34 + upperDY)
    case .leapRecover:
        upperDY = 5
        lean = 1
        headDY = 1
        swordBase = (12, -21)
        swordTip = (23, -1)
        freeHand = (-14, -18 + upperDY)
    case .volleyWindup:
        let raw = phase2 ? 0.42 : 0.52
        let p = max(0, min(1, 1 - b.timer / raw))
        upperDY = -1
        lean = -1
        flared = p > 0.5
        swordBase = (8, -31)
        swordTip = (14, -57)
        orb = (14, -58, 2 + Int(p * 5.0))
        freeHand = (-18, -35 + upperDY)
    case .volleyRecover:
        upperDY = 0
        swordBase = (9, -26)
        swordTip = (16, -48)
        freeHand = (-16, -28 + upperDY)
    case .dying:
        let k = max(0, min(1, b.stateTime / 1.6))
        upperDY = 6 + Int(round(k * 7))
        headDY = 2 + Int(round(k * 2))
        lean = -1
        swordBase = (10, -22)
        swordTip = (18, -1)
        freeHand = (-12, -16 + upperDY)
    default:
        break
    }

    let enraged = phase2 || (st == .phaseShift)
    let ux = sx + b.facing * lean
    let uy = sy
    let facing = b.facing
    func toScreen(_ lx: Int, _ ly: Int) -> (Int, Int) {
        let sxLocal = facing > 0 ? ux + lx : ux - 1 - lx
        return (sxLocal, uy + ly)
    }

    var lower = PixelCanvas(fb: fb, ox: sx, oy: sy, facing: facing, flash: flash)
    var upper = PixelCanvas(fb: fb, ox: ux, oy: uy, facing: facing, flash: flash)

    // --- Speed streaks while dashing ---
    if st == .dashActive {
        let back = -CGFloat(facing)
        let directionSign = facing > 0 ? -1 : 1
        for k in 0..<7 {
            let ly = -44 + k * 6 + Int(round(sin(time * 30 + Double(k)) * 2))
            let len = 22 + (k % 3) * 12
            let startX = sx + Int(back * CGFloat(12 + len / 2))
            fb.blendRect(startX - len / 2, sy + ly, len, 2, k % 2 == 0 ? BP.spectral : BP.cape, 120)
        }
        _ = directionSign
    }

    // --- Cape ---
    drawBossCape(cv: &upper, st: st, dy: upperDY, time: b.animTime, flared: flared, phase: b.phase)

    // --- Back arm ---
    let fh = freeHand
    upper.thickLine(-10, -32 + upperDY, fh.0, fh.1, 5, BP.outline)
    upper.thickLine(-10, -32 + upperDY, fh.0, fh.1, 3, BP.armorDark)
    upper.rect(fh.0 - 2, fh.1 - 2, 4, 4, BP.outline)
    upper.rect(fh.0 - 1, fh.1 - 1, 2, 2, BP.armor)
    if enraged { upper.px(fh.0, fh.1, BP.emberHot) }

    // --- Legs ---
    drawBossLegs(cv: &lower, tucked: tucked, dy: upperDY, st: st)

    // --- Tassets and torso ---
    if !tucked {
        // Tassets hang from the waist.
        upper.rect(-10, -21 + upperDY, 7, 10, BP.outline)
        upper.rect(-9, -20 + upperDY, 5, 7, BP.armorDark)
        upper.rect(-9, -14 + upperDY, 5, 1, BP.trim)
        upper.rect(2, -21 + upperDY, 8, 12, BP.outline)
        upper.rect(3, -20 + upperDY, 6, 9, BP.armor)
        upper.rect(3, -14 + upperDY, 6, 1, BP.trim)
        upper.px(8, -18 + upperDY, BP.trimLight)
        upper.px(8, -16 + upperDY, BP.trimLight)
    }

    // Torso.
    upper.rect(-11, -38 + upperDY, 22, 19, BP.outline)
    upper.rect(-9, -37 + upperDY, 18, 15, BP.armorDark)
    upper.rect(-7, -36 + upperDY, 14, 8, BP.armor)
    upper.rect(-6, -36 + upperDY, 7, 2, BP.armorLight)
    upper.rect(-6, -35 + upperDY, 3, 1, BP.armorHi)
    upper.rect(-8, -29 + upperDY, 16, 1, BP.outline)
    upper.rect(3, -32 + upperDY, 4, 4, BP.armorDark)
    upper.rect(-8, -27 + upperDY, 16, 1, BP.outline)
    // Ember cracks in the breastplate.
    if phase2 {
        upper.px(1, -35 + upperDY, BP.emberHot)
        upper.px(2, -34 + upperDY, BP.ember)
        upper.px(1, -33 + upperDY, BP.emberHot)
        upper.px(3, -32 + upperDY, BP.ember)
        upper.px(2, -31 + upperDY, BP.emberHot)
        upper.px(4, -30 + upperDY, BP.ember)
        upper.px(-4, -33 + upperDY, BP.ember)
        upper.px(-5, -32 + upperDY, BP.emberHot)
    } else {
        upper.px(1, -34 + upperDY, BP.armorDark)
        upper.px(2, -33 + upperDY, BP.armorDark)
        upper.px(3, -31 + upperDY, BP.armorDark)
    }
    // Belt.
    upper.rect(-10, -24 + upperDY, 20, 4, BP.outline)
    upper.rect(-10, -23 + upperDY, 20, 2, BP.trim)
    upper.rect(-10, -23 + upperDY, 20, 1, BP.armorDark)
    upper.rect(-3, -25 + upperDY, 6, 5, BP.outline)
    upper.rect(-2, -24 + upperDY, 4, 3, BP.trim)
    upper.rect(-1, -24 + upperDY, 2, 2, BP.trimLight)
    if phase2 {
        upper.px(0, -23 + upperDY, BP.white)
        upper.px(-1, -23 + upperDY, BP.emberHot)
    }

    // Back pauldron.
    upper.rect(-15, -39 + upperDY, 8, 9, BP.outline)
    upper.rect(-14, -38 + upperDY, 6, 6, BP.armorDark)
    upper.rect(-14, -38 + upperDY, 4, 2, BP.armor)
    upper.rect(-15, -31 + upperDY, 6, 1, BP.trim)
    // Front pauldron with layered plates.
    upper.rect(6, -41 + upperDY, 10, 10, BP.outline)
    upper.rect(7, -40 + upperDY, 8, 7, BP.armor)
    upper.rect(7, -40 + upperDY, 5, 2, BP.armorLight)
    upper.rect(7, -34 + upperDY, 8, 2, BP.trim)
    upper.rect(12, -38 + upperDY, 2, 3, BP.armorDark)
    upper.px(14, -36 + upperDY, BP.trimLight)
    upper.px(8, -39 + upperDY, BP.armorHi)

    // Head and crown.
    drawBossHead(cv: &upper, dy: upperDY + headDY, phase2: phase2, state: st)

    // --- Front arm and greatsword ---
    let sb = swordBase
    upper.thickLine(8, -32 + upperDY, sb.0, sb.1, 6, BP.outline)
    upper.thickLine(8, -32 + upperDY, sb.0, sb.1, 4, BP.armor)
    upper.thickLine(8, -33 + upperDY, sb.0, sb.1, 1, BP.armorLight)
    upper.rect(sb.0 - 2, sb.1 - 2, 5, 5, BP.outline)
    upper.rect(sb.0 - 1, sb.1 - 1, 3, 3, BP.trim)
    if phase2 { upper.px(sb.0, sb.1, BP.emberHot) }
    drawGreatsword(cv: &upper, bx: sb.0, by: sb.1, tx: swordTip.0, ty: swordTip.1, enraged: enraged)

    // Energy gathering on the blade tip before an ember volley.
    if let o = orb {
        let (oxs, oys) = toScreen(o.x, o.y)
        let pulse = Int(round(sin(time * 16) * 1.0))
        drawGlow(fb, cx: oxs, cy: oys, radius: o.r * 2 + 8, color: phase2 ? BP.ember : BP.spectral, strength: 62)
        fb.circle(oxs, oys, o.r + pulse, phase2 ? BP.ember : BP.spectral)
        fb.circle(oxs, oys, max(1, o.r - 2), BP.emberHot)
        if o.r >= 3 { fb.circle(oxs, oys, max(1, o.r - 4), BP.white) }
        for k in 0..<4 {
            let a = time * 5 + Double(k) * 1.57
            let px = oxs + Int(round(cos(a) * Double(o.r + 5)))
            let py = oys + Int(round(sin(a) * Double(o.r + 5)))
            fb.setPixel(px, py, phase2 ? BP.emberHot : BP.spectralLight)
        }
    }

    // Front hand drawn over the hilt.
    upper.rect(sb.0 - 1, sb.1 - 1, 3, 3, BP.trim)
    upper.px(sb.0, sb.1, BP.armorDark)

    // --- Giant slash arc during the Royal Cleave ---
    if drawSlash {
        let pivot = toScreen(5, -28 + upperDY)
        drawBossCleaveArc(fb: fb, pivotX: pivot.0, pivotY: pivot.1, facing: facing,
                          progress: slashProgress, phase: b.phase, radius: phase2 ? 72 : 68)
    }

    // --- Roar / phase-shift rings ---
    if st == .intro || st == .phaseShift {
        let dur = st == .intro ? 1.3 : 1.0
        let p = max(0, min(1, b.stateTime / dur))
        let cx = sx, cy = sy - 26
        for k in 0..<2 {
            let pp = max(0, min(1, p * 1.4 - Double(k) * 0.3))
            let r = 20 + Int(pp * (phase2 ? 46 : 38))
            let a = UInt8(max(0, (1 - pp) * 150))
            fb.blendRing(cx, cy, r, st == .intro ? BP.capeLight : BP.ember, a)
            fb.blendRing(cx, cy, r - 2, st == .intro ? BP.spectral : BP.emberHot, UInt8(Double(a) * 0.5))
        }
    }

    // A ground telegraph under the boss during the dash wind-up.
    if st == .dashWindup || st == .leapCrouch {
        let p = st == .dashWindup
            ? 1 - max(0, min(1, b.timer / (phase2 ? 0.34 : 0.46)))
            : 1 - max(0, min(1, b.timer / (phase2 ? 0.28 : 0.36)))
        let baseY = sy + Int(round((480 - b.pos.y)))
        if st == .dashWindup {
            let len = Int(30 + p * 76)
            let x0 = sx + facing * 14
            let rx = facing > 0 ? x0 : x0 - len
            for xx in stride(from: 0, to: len, by: 8) {
                fb.blendRect(rx + xx, baseY - 5, 4, 2, BP.ember, UInt8(80 + 100 * p))
            }
        } else {
            let targetScreenX = Int(round(b.leapTargetX - cam.x))
            fb.blendRect(targetScreenX - 16, baseY - 4, 32, 2, BP.ember, UInt8(90 + 110 * p))
            fb.blendRect(targetScreenX - 2, baseY - 6, 4, 2, BP.emberHot, UInt8(140 + 90 * p))
        }
    }

    _ = playerScreenX
    _ = playerScreenY
    _ = dying
}

private extension Boss {
    /// Positive when the boss is walking toward the hero.
    func playerDistanceForWalk() -> Double {
        if state == .idle && idleCooldown > 0 { return 1 }
        return 0
    }
}

private func drawBossCape(cv: inout PixelCanvas, st: BossState, dy: Int, time: Double, flared: Bool, phase: Int) {
    let w1 = Int(round(sin(time * 3.1) * 1.5))
    let w2 = Int(round(sin(time * 4.3 + 1.0) * 1.2))
    let top = -38 + dy
    let hot = phase == 2

    if st == .dashActive {
        // Cape streams straight behind during a charge.
        cv.rect(-12, top + 3, 10, 22, BP.capeDark)
        cv.rect(-22 - w1, top + 7, 14, 14, BP.cape)
        cv.rect(-32 - w1 * 2, top + 9, 12, 8, BP.capeDark)
        cv.rect(-26, top + 11, 8, 2, BP.capeLight)
        cv.rect(-38 - w1 * 2, top + 10, 6, 2, BP.cape)
        cv.rect(-28, top + 16, 8, 2, BP.capeDark)
        cv.rect(-40 - w1 * 2, top + 22, 6, 2, BP.capeDark)
        if hot {
            cv.px(-32, top + 9, BP.ember)
            cv.px(-38, top + 11, BP.emberHot)
            cv.px(-27, top + 20, BP.ember)
        }
        return
    }

    // Back layer of the mantle.
    cv.rect(-11, top + 2, 7, 27, BP.capeDark)
    cv.rect(-14 - w1, top + 8, 5, 19, BP.cape)
    cv.rect(-18 - w1 - w2, top + 14, 4, 13, BP.capeDark)
    cv.rect(-15 - w1, top + 25, 3, 6, BP.cape)
    cv.rect(-20 - w1 - w2, top + 24, 3, 6, BP.capeDark)
    cv.rect(-11, top + 27, 3, 5, BP.capeDark)
    // Shoulder drape.
    cv.rect(-12, top, 7, 7, BP.cape)
    cv.rect(-11, top, 4, 2, BP.capeLight)
    // Fold highlights.
    cv.rect(-14 - w1, top + 10, 1, 11, BP.capeLight)
    cv.rect(-17 - w1 - w2, top + 18, 1, 6, BP.cape)
    if hot {
        cv.px(-18 - w1 - w2, top + 24, BP.ember)
        cv.px(-20 - w1 - w2, top + 26, BP.emberHot)
        cv.px(-15 - w1, top + 28, BP.ember)
        cv.px(-14 - w1, top + 14, BP.ember)
    }

    if flared {
        // Raised, wind-blown outer wings of the cape.
        cv.rect(-20 - w1 * 2, top + 2, 4, 13, BP.capeDark)
        cv.rect(-22 - w1 * 2, top + 7, 4, 12, BP.cape)
        cv.rect(-24, top + 12, 3, 9, BP.capeDark)
        cv.rect(-17, top + 0, 5, 6, BP.capeDark)
        cv.rect(-19 - w1, top + 5, 2, 9, BP.capeLight)
        cv.rect(-23 - w1 * 2, top + 16, 3, 7, BP.cape)
        if hot {
            cv.px(-24, top + 14, BP.emberHot)
            cv.px(-21, top + 9, BP.ember)
            cv.px(-23, top + 22, BP.ember)
        }
    }
}

private func drawBossLegs(cv: inout PixelCanvas, tucked: Bool, dy: Int, st: BossState) {
    if tucked {
        // Knees drawn up while airborne.
        cv.rect(-9, -18, 9, 9, BP.outline)
        cv.rect(-8, -17, 7, 6, BP.armorDark)
        cv.rect(-8, -17, 4, 2, BP.armor)
        cv.rect(-11, -10, 9, 5, BP.outline)
        cv.rect(-10, -10, 7, 3, BP.armor)
        cv.rect(-10, -8, 7, 1, BP.trim)
        cv.rect(1, -20, 9, 9, BP.outline)
        cv.rect(2, -19, 7, 6, BP.armor)
        cv.rect(2, -19, 4, 2, BP.armorLight)
        cv.rect(2, -12, 10, 5, BP.outline)
        cv.rect(3, -12, 8, 3, BP.armor)
        cv.rect(3, -10, 8, 1, BP.trim)
        return
    }
    // Back leg.
    cv.rect(-9, -21, 8, 18, BP.outline)
    cv.rect(-8, -20, 6, 15, BP.armorDark)
    cv.rect(-8, -15, 6, 3, BP.armor)
    cv.rect(-8, -15, 4, 1, BP.armorLight)
    cv.rect(-10, -5, 9, 5, BP.outline)
    cv.rect(-9, -5, 8, 3, BP.armorDark)
    cv.rect(-9, -3, 8, 1, BP.trim)
    cv.px(-9, -17, BP.armor)
    // Front leg.
    cv.rect(1, -21, 9, 18, BP.outline)
    cv.rect(2, -20, 7, 15, BP.armor)
    cv.rect(2, -16, 7, 3, BP.armorLight)
    cv.rect(2, -16, 4, 1, BP.armorHi)
    cv.rect(1, -5, 11, 5, BP.outline)
    cv.rect(2, -5, 9, 3, BP.armor)
    cv.rect(2, -3, 9, 1, BP.trim)
    cv.rect(9, -5, 2, 2, BP.trimLight)
    cv.px(3, -18, BP.armorHi)
    // A knee spike.
    cv.px(9, -15, BP.trim)
    cv.px(10, -16, BP.trimLight)
}

private func drawBossHead(cv: inout PixelCanvas, dy: Int, phase2: Bool, state: BossState) {
    let headBow = (state == .dormant || state == .dying) ? 1 : 0
    let y = dy + headBow
    // Neck guard.
    cv.rect(-6, -40 + y, 12, 4, BP.outline)
    cv.rect(-5, -40 + y, 10, 3, BP.armorDark)
    cv.rect(-5, -40 + y, 8, 1, BP.trim)
    // Helm silhouette.
    cv.rect(-7, -48 + y, 15, 11, BP.outline)
    cv.rect(-5, -47 + y, 11, 9, BP.armorDark)
    cv.rect(-5, -47 + y, 7, 2, BP.armor)
    cv.rect(-7, -45 + y, 2, 7, BP.armor)
    cv.rect(6, -45 + y, 2, 7, BP.armor)
    // Skull-like face plate.
    cv.rect(-4, -44 + y, 9, 5, BP.bone)
    cv.rect(-4, -44 + y, 5, 1, rgb(0xF0E8D6))
    cv.rect(-4, -40 + y, 9, 1, BP.boneShade)
    // Hollow eye sockets.
    cv.rect(-4, -43 + y, 4, 3, BP.outline)
    cv.rect(2, -43 + y, 4, 3, BP.outline)
    if phase2 {
        cv.rect(-3, -43 + y, 2, 2, BP.ember)
        cv.rect(3, -43 + y, 2, 2, BP.ember)
        cv.px(-3, -43 + y, BP.emberHot)
        cv.px(3, -43 + y, BP.white)
        cv.px(-2, -42 + y, BP.emberHot)
        cv.px(4, -42 + y, BP.emberHot)
    } else {
        cv.rect(-2, -43 + y, 1, 2, BP.ember)
        cv.rect(3, -43 + y, 1, 2, BP.ember)
        cv.px(-2, -43 + y, BP.emberHot)
        cv.px(3, -43 + y, BP.emberHot)
    }
    // Nose slit and teeth.
    cv.rect(0, -41 + y, 1, 1, BP.outline)
    cv.px(-2, -39 + y, BP.outline)
    cv.px(0, -39 + y, BP.outline)
    cv.px(2, -39 + y, BP.outline)
    // Crown band.
    cv.rect(-8, -51 + y, 17, 4, BP.outline)
    cv.rect(-7, -50 + y, 15, 2, BP.trim)
    cv.rect(-6, -50 + y, 8, 1, BP.trimLight)
    // Crown spires.
    let spikes: [(Int, Int, Int)] = [(-7, 4, 2), (-4, 6, 2), (0, 8, 2), (3, 6, 2), (6, 4, 2)]
    for (sx, h, w) in spikes {
        cv.rect(sx, -51 - h + y, w, h + 1, BP.outline)
        cv.rect(sx + (w > 1 ? 0 : 0), -50 - h + y, 1, h, BP.trim)
        cv.px(sx, -51 - h + y, phase2 ? BP.emberHot : BP.trimLight)
        if phase2 {
            cv.px(sx + 1, -51 - h + y, BP.ember)
            cv.px(sx, -52 - h + y, BP.ember)
        }
    }
    // Central gem.
    cv.rect(-1, -50 + y, 3, 2, BP.outline)
    cv.px(0, -50 + y, phase2 ? BP.emberHot : BP.spectral)
    cv.px(0, -49 + y, phase2 ? BP.white : BP.spectralLight)
}

private func drawGreatsword(cv: inout PixelCanvas, bx: Int, by: Int, tx: Int, ty: Int, enraged: Bool) {
    let dx = Double(tx - bx), dy = Double(ty - by)
    let len = max(1.0, sqrt(dx * dx + dy * dy))
    let ux = dx / len, uy = dy / len
    let px = -uy, py = ux

    // Blade.
    cv.thickLine(bx, by, tx, ty, 6, BP.outline)
    cv.thickLine(bx + Int(round(ux)), by + Int(round(uy)), tx, ty, 4, enraged ? BP.bladeHot : BP.blade)
    let hx0 = Int(round(Double(bx) - px * 1.2 + ux * 2)), hy0 = Int(round(Double(by) - py * 1.2 + uy * 2))
    let hx1 = Int(round(Double(tx) - px * 1.2 - ux * 2)), hy1 = Int(round(Double(ty) - py * 1.2 - uy * 2))
    cv.thickLine(hx0, hy0, hx1, hy1, 1, enraged ? BP.emberHot : BP.bladeLight)
    if enraged {
        let ex0 = Int(round(Double(bx) + px * 1.4 + ux * 2)), ey0 = Int(round(Double(by) + py * 1.4 + uy * 2))
        let ex1 = Int(round(Double(tx) + px * 1.4 - ux * 2)), ey1 = Int(round(Double(ty) + py * 1.4 - uy * 2))
        cv.thickLine(ex0, ey0, ex1, ey1, 1, BP.ember)
    }
    cv.px(tx, ty, BP.white)

    // Crossguard (perpendicular to the blade near the grip).
    let gx = Double(bx) + ux * 2.5, gy = Double(by) + uy * 2.5
    let gx0 = Int(round(gx - px * 6.0)), gy0 = Int(round(gy - py * 6.0))
    let gx1 = Int(round(gx + px * 6.0)), gy1 = Int(round(gy + py * 6.0))
    cv.thickLine(gx0, gy0, gx1, gy1, 5, BP.outline)
    cv.thickLine(gx0, gy0, gx1, gy1, 3, BP.trim)
    cv.thickLine(Int(round(gx - px * 4.0)), Int(round(gy - py * 4.0)), Int(round(gx + px * 4.0)), Int(round(gy + py * 4.0)), 1, BP.trimLight)

    // Pommel.
    let mx = Int(round(Double(bx) - ux * 4.0)), my = Int(round(Double(by) - uy * 4.0))
    cv.rect(mx - 2, my - 2, 4, 4, BP.outline)
    cv.rect(mx - 1, my - 1, 2, 2, enraged ? BP.emberHot : BP.trim)
}

/// Huge sweeping crescent for the boss's cleave.
func drawBossCleaveArc(fb: PixelBuffer, pivotX: Int, pivotY: Int, facing: Int, progress: Double, phase: Int, radius: Double) {
    let a0 = -122.0
    let total = 172.0
    let aNow = a0 + total * max(0, min(1, progress))
    let f = CGFloat(facing)
    let edge: Pixel = phase == 2 ? rgb(0xFF5A2A) : rgb(0x7D2F77)
    let main: Pixel = phase == 2 ? rgb(0xFF9B3D) : rgb(0xC44A79)
    let core: Pixel = phase == 2 ? rgb(0xFFF3C4) : rgb(0xFFD392)

    var deg = a0
    while deg <= aNow + 0.01 {
        let rad = deg * .pi / 180.0
        let u = (deg - a0) / total
        let envelope = sin(max(0.02, min(0.98, u)) * Double.pi)
        let thickness = 3.0 + 8.0 * envelope
        let tail = min(1.0, 0.4 + u * 2.0)
        var rr = radius - thickness
        while rr <= radius + 1.0 {
            let px = Int(round(CGFloat(pivotX) + CGFloat(cos(rad) * rr) * f))
            let py = Int(round(CGFloat(pivotY) + CGFloat(sin(rad) * rr) * 0.95))
            let c: Pixel
            let alpha: Double
            if rr >= radius - 1.5 {
                c = edge
                alpha = 0.72 * tail
            } else if rr >= radius - thickness + 2.0 {
                c = main
                alpha = 0.95 * tail
            } else {
                c = core
                alpha = 1.0 * tail
            }
            fb.blendPixel(px, py, c, UInt8(max(0, min(255, alpha * 255))))
            rr += 0.9
        }
        deg += 2.0
    }
    // Leading tip flare.
    if progress > 0.05 {
        let rad = aNow * .pi / 180.0
        for rr in [radius - 1.0, radius - 4.0, radius - 7.0] {
            let px = Int(round(CGFloat(pivotX) + CGFloat(cos(rad) * rr) * f))
            let py = Int(round(CGFloat(pivotY) + CGFloat(sin(rad) * rr) * 0.95))
            fb.blendPixel(px, py, rgb(0xFFFFFF), 230)
        }
    }
}

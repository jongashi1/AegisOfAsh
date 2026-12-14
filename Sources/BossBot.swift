import Foundation
import CoreGraphics

// A defensive scripted duelist used during development to sanity-check boss balance.
// Usage: AegisOfAsh --bossbot

private let bbRight: UInt16 = 2
private let bbLeft: UInt16 = 0
private let bbJump: UInt16 = 49
private let bbAttack: UInt16 = 38
private let bbBlock: UInt16 = 40
private let bbDodge: UInt16 = 37

private func bbStep(_ g: Game, held: [UInt16] = [], press: [UInt16] = []) {
    g.step(input: InputState(held: Set(held), pressed: Set(press)), dt: 1.0 / 60.0)
}

func runBossFightBot(verbose: Bool = true) -> Bool {
    let g = Game()
    g.startNewRun()
    g.enemies.removeAll()
    g.player.swordUpgraded = true
    g.player.shieldUpgraded = true
    g.items[0].collected = true
    g.items[1].collected = true
    g.player.pos = CGPoint(x: 1345, y: 480)
    g.player.onGround = true
    g.player.facing = 1
    g.bgZone = .throne
    g.lastZone = .throne
    g.camera = CGPoint(x: 1216, y: 284)
    g.zoneBannerTimer = 0
    g.bigBannerTimer = 0

    var frames = 0
    let maxFrames = 60 * 240
    var attacks = 0
    var blocksSeen = 0
    var dodgeCount = 0
    var lastBossHp = g.boss.hp
    var deathFrames = 0
    var lastHp = g.player.hp

    while frames < maxFrames {
        if g.screen == .ending { break }
        let b = g.boss
        let p = g.player
        let dx = b.pos.x - p.pos.x
        let dist = abs(dx)
        let bossDir: UInt16 = dx >= 0 ? bbRight : bbLeft

        // Closest incoming threat (for facing the shield correctly).
        var threatX: CGFloat? = nil
        var threatDist: CGFloat = 999
        for pr in g.projectiles where !pr.friendly {
            let d = abs(pr.pos.x - p.pos.x)
            let approaching = pr.kind == .shockwave ? d < 90 : ((pr.pos.x - p.pos.x) * pr.vel.dx < 0 && d < 110)
            if approaching && d < threatDist { threatDist = d; threatX = pr.pos.x }
        }

        var held: [UInt16] = []
        var press: [UInt16] = []

        let dangerStates: [BossState] = [.intro, .phaseShift, .cleaveWindup, .cleaveActive, .dashWindup, .dashActive, .leapCrouch, .leapAir, .volleyWindup, .volleyRecover]
        let danger = dangerStates.contains(b.state) || threatX != nil

        if p.dead {
            break
        }

        if danger {
            held.append(bbBlock)
            if let tx = threatX {
                if tx > p.pos.x + 2 { held.append(bbRight) } else if tx < p.pos.x - 2 { held.append(bbLeft) }
            } else {
                held.append(bossDir)
            }
        } else {
            // Safe window: close in and swing.
            let safe = (b.state == .idle || b.state == .cleaveRecover || b.state == .dashRecover || b.state == .leapRecover)
            if safe {
                if dist > 34 {
                    held.append(bossDir)
                } else if dist < 24 {
                    // Don't hug the king: his armour burns on contact.
                    held.append(dx >= 0 ? bbLeft : bbRight)
                }
                if dist <= 41 && dist >= 16 && p.attackCooldown <= 0 && p.attackTimer <= 0 && p.guardBroken <= 0 {
                    press.append(bbAttack)
                    attacks += 1
                }
                // If guard is very low, back off a little.
                if p.guardMeter < 22 && dist < 70 {
                    held = [dx >= 0 ? bbLeft : bbRight]
                }
            } else {
                // Transition frames between attacks: stay facing the king.
                if p.pos.x < 1320 { held.append(bbRight) }
            }
        }

        if b.state == .dashActive || b.state == .cleaveActive { blocksSeen += 0 }
        if p.guardBroken > 0.0 && b.state == .dashActive && dist < 70 && p.dodgeCooldown <= 0 && p.dodgeTimer <= 0 {
            held = [b.pos.x > p.pos.x ? bbLeft : bbRight]
            press.append(bbDodge)
            dodgeCount += 1
        }

        bbStep(g, held: held, press: press)
        frames += 1
        if g.boss.hp < lastBossHp {
            if verbose { print(String(format: "  t=%5.1fs boss hp %d -> %d  (player hp=%d guard=%.0f phase=%d)", Double(frames) / 60.0, lastBossHp, g.boss.hp, g.player.hp, g.player.guardMeter, g.boss.phase)) }
            lastBossHp = g.boss.hp
        }
        if g.player.hp < lastHp {
            if verbose { print(String(format: "  t=%5.1fs player hit: hp %d -> %d  (boss state=%@)", Double(frames) / 60.0, lastHp, g.player.hp, String(describing: g.boss.state))) }
            lastHp = g.player.hp
        }
        if g.player.dead {
            deathFrames += 1
            if deathFrames > 100 { break }
        } else {
            lastHp = g.player.hp
        }
        blocksSeen += 0
    }

    let time = Double(frames) / 60.0
    if g.screen == .ending {
        if verbose { print(String(format: "BOSS BOT: victory in %.1fs with %d/6 hp left, deaths=%d", time, g.player.hp, g.stats.deaths)) }
        return true
    } else {
        if verbose {
            print(String(format: "BOSS BOT: failed after %.1fs (boss hp=%d phase=%d, player hp=%d, screen=%@)", time, g.boss.hp, g.boss.phase, g.player.hp, String(describing: g.screen)))
        }
        return false
    }
}

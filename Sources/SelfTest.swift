import Foundation
import CoreGraphics

private let kRight: UInt16 = 2
private let kLeft: UInt16 = 0
private let kDown: UInt16 = 1
private let kJump: UInt16 = 49
private let kAttack: UInt16 = 38
private let kBlock: UInt16 = 40
private let kDodge: UInt16 = 37
private let kInteract: UInt16 = 14
private let kEnter: UInt16 = 36
private let kEscape: UInt16 = 53
private let kRestart: UInt16 = 15

// MARK: - Shared simulation helpers

@discardableResult
private func sim(_ g: Game, frames: Int, held: [UInt16] = [], press: [UInt16] = []) -> Int {
    var n = 0
    for f in 0..<frames {
        if g.screen == .ending || g.screen == .title { break }
        let input = InputState(held: Set(held), pressed: f == 0 ? Set(press) : [])
        g.step(input: input, dt: 1.0 / 60.0)
        n += 1
    }
    return n
}

private func freshRun(enemies: Bool = false) -> Game {
    let g = Game()
    g.startNewRun()
    if !enemies { g.enemies.removeAll() }
    g.lastZone = Zone.forPlayer(x: g.player.pos.x, y: g.player.pos.y)
    g.zoneBannerTimer = 0
    g.bigBannerTimer = 0
    g.toastTimer = 0
    return g
}

private func snapCameraToPlayer(_ g: Game) {
    let maxX = CGFloat(MapData.width * 16 - 480)
    let maxY = CGFloat(MapData.height * 16 - 270)
    g.camera = CGPoint(x: max(0, min(maxX, g.player.pos.x + CGFloat(g.player.facing) * 22 - 240)),
                       y: max(0, min(maxY, g.player.pos.y - 166)))
}

private func place(_ g: Game, x: CGFloat, y: CGFloat, facing: Int = 1, snapCamera: Bool = true) {
    g.player.pos = CGPoint(x: x, y: y)
    g.player.vel = .zero
    g.player.onGround = true
    g.player.facing = facing
    g.player.iFrames = 0
    g.player.hurtTimer = 0
    g.player.attackTimer = 0
    g.player.attackBuffer = 0
    g.player.attackCooldown = 0
    g.player.dodgeTimer = 0
    g.player.dodgeCooldown = 0
    g.player.blocking = false
    g.player.dropTimer = 0
    g.player.guardBroken = 0
    g.player.guardMeter = 100
    g.player.hp = g.player.maxHp
    g.player.dead = false
    if snapCamera { snapCameraToPlayer(g) }
}

// MARK: - Test harness

private struct TestRunner {
    var passed = 0
    var failed = 0
    mutating func check(_ condition: Bool, _ name: String, _ detail: String = "") {
        if condition {
            passed += 1
            print("PASS  \(name)")
        } else {
            failed += 1
            print("FAIL  \(name)  \(detail)")
        }
    }
    mutating func near(_ a: CGFloat, _ b: CGFloat, _ tol: CGFloat = 0.75) -> Bool {
        abs(a - b) <= tol
    }
}

private struct JumpResult {
    var x: CGFloat
    var y: CGFloat
    var landed = false
    var peak: CGFloat
    var frames = 0
    var hp = 0
}

/// Stand still, then jump with a direction held until landing. Perfect for checking platform layouts.
private func jumpTest(_ g: Game, startX: CGFloat, startY: CGFloat, dir: Int, holdJump: Int = 34,
                      maxFrames: Int = 120, facing: Int? = nil) -> JumpResult {
    place(g, x: startX, y: startY, facing: facing ?? (dir < 0 ? -1 : 1))
    // Let the body settle on the ground / platform.
    for _ in 0..<3 { g.step(input: InputState(), dt: 1.0 / 60.0) }
    let dirKey: UInt16? = dir > 0 ? kRight : (dir < 0 ? kLeft : nil)
    var peak = g.player.pos.y
    var landed = false
    var frames = 0
    for f in 0..<maxFrames {
        var held: [UInt16] = []
        if let dk = dirKey { held.append(dk) }
        if f < holdJump { held.append(kJump) }
        let press: [UInt16] = f == 0 ? [kJump] : []
        g.step(input: InputState(held: Set(held), pressed: Set(press)), dt: 1.0 / 60.0)
        peak = min(peak, g.player.pos.y)
        frames = f + 1
        if f > 3 && g.player.onGround && g.player.vel.dy >= 0 {
            landed = true
            break
        }
    }
    // One settle frame.
    g.step(input: InputState(), dt: 1.0 / 60.0)
    return JumpResult(x: g.player.pos.x, y: g.player.pos.y, landed: landed, peak: peak, frames: frames, hp: g.player.hp)
}

private func makeProjectile(x: CGFloat, y: CGFloat, vx: CGFloat, vy: CGFloat = 0, kind: ProjectileKind = .bolt,
                            reflectable: Bool = true, friendly: Bool = false) -> Projectile {
    Projectile(pos: CGPoint(x: x, y: y), vel: CGVector(dx: vx, dy: vy), radius: 3, friendly: friendly, kind: kind,
               damage: 1, reflectable: reflectable, life: 2.5)
}

// MARK: - Self tests

func runSelfTests() -> Int32 {
    var t = TestRunner()

    // ---- Map integrity ----
    do {
        t.check(MapData.rows.count == MapData.height, "map has 42 rows", "got \(MapData.rows.count)")
        var lengthsOK = true
        var charsOK = true
        let allowed = Set("#=^WH.".map { $0 })
        for row in MapData.rows {
            if row.count != MapData.width { lengthsOK = false }
            if !row.allSatisfy({ allowed.contains($0) }) { charsOK = false }
        }
        t.check(lengthsOK, "every map row is 106 tiles wide")
        t.check(charsOK, "map uses only known tile characters")
        let m = LevelMap()
        t.check(m.rawTile(col: 36, row: 28) == .cracked && m.rawTile(col: 37, row: 27) == .cracked, "first cracked wall present")
        t.check(m.rawTile(col: 56, row: 28) == .cracked && m.rawTile(col: 57, row: 29) == .cracked, "second cracked gate present")
        t.check(m.rawTile(col: 63, row: 28) == .ward && m.rawTile(col: 64, row: 29) == .ward, "hex ward present")
        t.check(m.rawTile(col: 22, row: 30) == .empty && m.rawTile(col: 23, row: 30) == .empty, "catacomb shaft is open at the surface")
        t.check(m.rawTile(col: 23, row: 37) == .platform && m.rawTile(col: 23, row: 34) == .platform && m.rawTile(col: 23, row: 31) == .platform, "catacomb platform ladder present")
        t.check(m.rawTile(col: 56, row: 37) == .platform && m.rawTile(col: 56, row: 34) == .platform && m.rawTile(col: 56, row: 32) == .platform, "reliquary platform ladder present")
        var m2 = m
        m2.setArenaGate(closed: true)
        t.check(m2.isSolid(col: 78, row: 27) && m2.isSolid(col: 79, row: 29), "arena gate closes both columns")
        m2.setArenaGate(closed: false)
        t.check(!m2.isSolid(col: 78, row: 28) && m2.rawTile(col: 78, row: 28) == .empty, "arena gate reopens cleanly")
        t.check(m.tileAt(col: -1, row: 10) == .solid && m.tileAt(col: 10, row: -5) == .empty, "map bounds behave like rock below and sky above")
        // Known spawn points must stand on solid ground.
        let g = Game()
        var spawnsOK = true
        for cp in g.checkpoints {
            let col = Int(cp.floorY / 16)
            if !g.map.isSolid(col: Int(cp.respawnX / 16), row: col) { spawnsOK = false }
        }
        t.check(spawnsOK, "every checkpoint respawn is above solid ground")
    }

    // ---- Movement & jumping ----
    do {
        let g = freshRun()
        place(g, x: 96, y: 480)
        sim(g, frames: 45, held: [kRight])
        t.check(g.player.pos.x > 96 + 70, "holding right moves the knight", "x=\(g.player.pos.x)")
        t.check(t.near(g.player.pos.y, 480), "ground collision keeps feet on the floor", "y=\(g.player.pos.y)")

        let full = jumpTest(g, startX: 200, startY: 480, dir: 0)
        let fullHeight = 480 - full.peak
        t.check(full.landed && fullHeight > 55 && fullHeight < 82, "full jump clears three tiles without clearing four", "height=\(fullHeight)")

        let tap = jumpTest(g, startX: 200, startY: 480, dir: 0, holdJump: 3)
        let tapHeight = 480 - tap.peak
        t.check(tap.landed && tapHeight < 45 && tapHeight < fullHeight, "short hop cuts jump height", "tap=\(tapHeight) full=\(fullHeight)")

        // Wall collision.
        place(g, x: 560, y: 480)
        sim(g, frames: 40, held: [kRight])
        t.check(g.player.pos.x <= 576 - 4.9, "the cracked wall stops the hero", "x=\(g.player.pos.x)")
    }

    // ---- Drop-through ----
    do {
        let g = freshRun()
        place(g, x: 912, y: 512) // on reliquary top platform P3
        sim(g, frames: 5, held: [])
        t.check(g.player.onGround && t.near(g.player.pos.y, 512), "standing on one-way platform", "y=\(g.player.pos.y) onGround=\(g.player.onGround)")
        sim(g, frames: 1, held: [kDown, kJump], press: [kJump])
        sim(g, frames: 30, held: [])
        t.check(g.player.pos.y > 540, "down + jump drops through a one-way platform", "y=\(g.player.pos.y)")
    }

    // ---- Catacomb shaft ladder ----
    do {
        let g = freshRun()
        let j1 = jumpTest(g, startX: 384, startY: 640, dir: 0)
        t.check(j1.landed && t.near(j1.y, 592), "catacombs: floor -> ladder 1 (592)", "y=\(j1.y) x=\(j1.x)")
        let j2 = jumpTest(g, startX: 384, startY: 592, dir: 0)
        t.check(j2.landed && t.near(j2.y, 544), "catacombs: ladder 1 -> ladder 2 (544)", "y=\(j2.y) x=\(j2.x)")
        let j3 = jumpTest(g, startX: 384, startY: 544, dir: 0)
        t.check(j3.landed && t.near(j3.y, 496), "catacombs: ladder 2 -> ladder 3 (496)", "y=\(j3.y) x=\(j3.x)")
        let j4 = jumpTest(g, startX: 386, startY: 496, dir: 1)
        t.check(j4.landed && t.near(j4.y, 480) && j4.x > 420, "catacombs: ladder 3 -> surface (480)", "y=\(j4.y) x=\(j4.x)")
    }

    // ---- Reliquary ladder ----
    do {
        let g = freshRun()
        // The cracked gate above is always broken before the hero can fall into the reliquary.
        g.map.shatterCracked(atCol: 56, row: 28)
        let j1 = jumpTest(g, startX: 912, startY: 640, dir: 0)
        t.check(j1.landed && t.near(j1.y, 592), "reliquary: floor -> ladder 1 (592)", "y=\(j1.y) x=\(j1.x)")
        let j2 = jumpTest(g, startX: 912, startY: 592, dir: 0)
        t.check(j2.landed && t.near(j2.y, 544), "reliquary: ladder 1 -> ladder 2 (544)", "y=\(j2.y) x=\(j2.x)")
        let j3 = jumpTest(g, startX: 912, startY: 544, dir: 0)
        t.check(j3.landed && t.near(j3.y, 512), "reliquary: ladder 2 -> ladder 3 (512)", "y=\(j3.y) x=\(j3.x)")
        let j4 = jumpTest(g, startX: 912, startY: 512, dir: 1)
        t.check(j4.landed && t.near(j4.y, 480) && j4.x > 930, "reliquary: ladder 3 -> ledge (480)", "y=\(j4.y) x=\(j4.x)")
    }

    // ---- Optional platforms & obstacles ----
    do {
        let g = freshRun()
        // Gatehouse mote ladder (straight up at col 9).
        let m1a = jumpTest(g, startX: 9.5 * 16, startY: 480, dir: 0)
        t.check(m1a.landed && t.near(m1a.y, 432), "gatehouse: floor -> low platform (432)", "y=\(m1a.y)")
        let m1b = jumpTest(g, startX: 9.5 * 16, startY: 432, dir: 0)
        t.check(m1b.landed && t.near(m1b.y, 384) && g.motes[0].collected, "gatehouse: low platform -> mote platform and collect mote 1", "y=\(m1b.y) collected=\(g.motes[0].collected) x=\(m1b.x)")

        // Catacomb mote ladder (straight up at col 43).
        let m2a = jumpTest(g, startX: 43.0 * 16, startY: 640, dir: 0)
        t.check(m2a.landed && t.near(m2a.y, 592), "catacombs: floor -> optional platform (592)", "y=\(m2a.y) x=\(m2a.x)")
        let m2b = jumpTest(g, startX: 43.0 * 16, startY: 592, dir: 0)
        t.check(m2b.landed && t.near(m2b.y, 544) && g.motes[1].collected, "catacombs: optional platform -> mote 2", "y=\(m2b.y) collected=\(g.motes[1].collected) x=\(m2b.x)")

        // Ramparts block.
        let r1 = jumpTest(g, startX: 696, startY: 480, dir: 1)
        t.check(r1.landed && t.near(r1.y, 480) && r1.x > 736, "ramparts: jump clears the knee-high block", "x=\(r1.x) y=\(r1.y)")

        // Reliquary block -> bridge over spikes -> mote.
        let q1 = jumpTest(g, startX: 1078, startY: 608, dir: 1)
        t.check(q1.landed && t.near(q1.y, 576) && q1.x > 1104 && q1.x < 1200, "reliquary: block -> spike bridge (576)", "x=\(q1.x) y=\(q1.y)")
        sim(g, frames: 22, held: [kLeft])
        t.check(g.motes[2].collected, "reliquary: walking along bridge collects mote 3", "motes=\(g.motes[2].collected) x=\(g.player.pos.x)")
        t.check(g.player.hp == g.player.maxHp, "reliquary: spike bridge can be crossed unharmed", "hp=\(g.player.hp)")
    }

    // ---- Spikes & respawn ----
    do {
        let g = freshRun()
        place(g, x: 36.5 * 16, y: 640)
        sim(g, frames: 24, held: [])
        t.check(g.player.hp == g.player.maxHp - 1, "spikes deal exactly one heart", "hp=\(g.player.hp)")

        // Rest at the catacomb shrine.
        place(g, x: 28.5 * 16, y: 640)
        sim(g, frames: 2, held: [kInteract], press: [kInteract])
        t.check(g.respawnIndex == 1, "E rests at the catacomb shrine", "respawnIndex=\(g.respawnIndex) pos=\(g.player.pos)")
        t.check(g.player.hp == g.player.maxHp, "resting restores health")
        g.player.swordUpgraded = true
        g.player.shieldUpgraded = true
        g.player.hp = 1
        place(g, x: 36.5 * 16, y: 640)
        g.player.swordUpgraded = true
        g.player.shieldUpgraded = true
        g.player.hp = 1
        sim(g, frames: 30, held: [])
        t.check(g.player.dead || g.player.hp == 0, "lethal spikes begin the death state", "dead=\(g.player.dead) hp=\(g.player.hp)")
        let deaths = g.stats.deaths
        t.check(deaths == 1, "death counter increments once", "deaths=\(deaths)")
        sim(g, frames: 110, held: [])
        t.check(!g.player.dead && g.screen == .playing, "hero respawns after the death fade", "dead=\(g.player.dead) screen=\(g.screen)")
        t.check(t.near(g.player.pos.x, CGFloat(29.6 * 16), 1.5) && t.near(g.player.pos.y, 640), "respawn uses the rested shrine", "pos=\(g.player.pos)")
        t.check(g.player.hp == g.player.maxHp && g.player.swordUpgraded && g.player.shieldUpgraded, "respawn keeps upgrades and heals")
    }

    // ---- Pickups ----
    do {
        let g = freshRun()
        place(g, x: 792, y: 608)
        sim(g, frames: 3, held: [])
        t.check(g.player.swordUpgraded && g.items[0].collected, "Emberbrand pickup upgrades the sword")
        place(g, x: 1232, y: 624)
        sim(g, frames: 10, held: [])
        t.check(g.player.shieldUpgraded && g.items[1].collected, "Aegis Core pickup upgrades the shield")
        t.check(g.player.hp == g.player.maxHp, "pickups restore health")
    }

    // ---- Sword combat & cracked walls ----
    do {
        let g = freshRun(enemies: true)
        g.enemies = g.enemies.filter { $0.kind == .husk && $0.home.x < 300 }
        place(g, x: 172, y: 480, facing: 1)
        sim(g, frames: 2, held: [])
        if let idx = g.enemies.firstIndex(where: { $0.kind == .husk }) {
            g.enemies[idx].pos = CGPoint(x: 198, y: 480)
            g.enemies[idx].state = .patrol
            g.enemies[idx].vel = .zero
            g.enemies[idx].cooldown = 5.0
        }
        let hpBefore = g.enemies.first?.hp ?? 0
        sim(g, frames: 1, held: [], press: [kAttack])
        sim(g, frames: 14, held: [])
        let hpAfter = g.enemies.first?.hp ?? 0
        t.check(hpBefore == 3 && hpAfter == 2, "one sword slash deals 1 damage to an Ash Husk", "before=\(hpBefore) after=\(hpAfter)")

        // Kill it with repeated slashes.
        var guardCount = 0
        while let e = g.enemies.first, e.state != .dead && guardCount < 8 {
            // Stay in front of the husk without taking contact damage.
            if let idx = g.enemies.firstIndex(where: { $0.kind == .husk }) {
                g.enemies[idx].pos = CGPoint(x: g.player.pos.x + 25, y: 480)
                g.enemies[idx].cooldown = 5.0
            }
            g.player.pos = CGPoint(x: 172, y: 480)
            g.player.vel = .zero
            g.player.facing = 1
            g.player.attackCooldown = 0
            g.player.attackTimer = 0
            sim(g, frames: 1, held: [], press: [kAttack])
            sim(g, frames: 15, held: [])
            guardCount += 1
        }
        t.check(g.enemies.first?.state == .dead, "Ash Husk dies after three base slashes", "state=\(String(describing: g.enemies.first?.state))")

        // Base sword cannot break the cracked wall.
        let g2 = freshRun()
        place(g2, x: 567, y: 480, facing: 1)
        sim(g2, frames: 1, held: [], press: [kAttack])
        sim(g2, frames: 16, held: [])
        t.check(g2.map.rawTile(col: 36, row: 28) == .cracked, "base sword cannot break cracked stone")
        t.check(g2.toastText.contains("CRACKED") || g2.wallHintCooldown > 0, "cracked wall gives a hint", "toast=\(g2.toastText)")

        // Upgraded sword shatters the whole cluster and hits harder.
        g2.player.swordUpgraded = true
        g2.player.attackCooldown = 0
        g2.player.attackTimer = 0
        g2.player.attackBuffer = 0
        sim(g2, frames: 1, held: [], press: [kAttack])
        sim(g2, frames: 16, held: [])
        var allGone = true
        for r in 27...29 { for c in 36...37 where g2.map.rawTile(col: c, row: r) != .empty { allGone = false } }
        t.check(allGone, "Emberbrand shatters the entire cracked wall cluster")

        let g3 = freshRun(enemies: true)
        g3.enemies = g3.enemies.filter { $0.kind == .husk && $0.home.x < 300 }
        place(g3, x: 172, y: 480, facing: 1)
        sim(g3, frames: 2, held: [])
        g3.player.swordUpgraded = true
        if let idx = g3.enemies.firstIndex(where: { $0.kind == .husk }) {
            g3.enemies[idx].pos = CGPoint(x: 198, y: 480)
            g3.enemies[idx].state = .patrol
            g3.enemies[idx].cooldown = 5.0
        }
        sim(g3, frames: 1, held: [], press: [kAttack])
        sim(g3, frames: 14, held: [])
        t.check(g3.enemies.first?.hp == 1, "Emberbrand deals 2 damage per slash", "hp=\(String(describing: g3.enemies.first?.hp))")
    }

    // ---- Block, dodge, guard break, reflection ----
    do {
        // Rolling through a bolt.
        let g = freshRun()
        place(g, x: 200, y: 480, facing: 1)
        sim(g, frames: 1, held: [], press: [kDodge])
        g.projectiles.append(makeProjectile(x: g.player.pos.x + 22, y: g.player.pos.y - 10, vx: -120))
        sim(g, frames: 8, held: [])
        t.check(g.player.hp == g.player.maxHp, "dodge roll i-frames pass through a bolt", "hp=\(g.player.hp) dodge=\(g.player.dodgeTimer)")

        // Base block.
        let gb = freshRun()
        place(gb, x: 200, y: 480, facing: 1)
        sim(gb, frames: 6, held: [kBlock], press: [kBlock])
        t.check(gb.player.blocking, "holding K raises the shield")
        gb.projectiles.append(makeProjectile(x: 218, y: 470, vx: -120))
        sim(gb, frames: 10, held: [kBlock])
        t.check(gb.player.hp == gb.player.maxHp, "plain shield blocks a frontal bolt without damage", "hp=\(gb.player.hp)")
        t.check(gb.player.guardMeter < 90, "blocking spends guard", "guard=\(gb.player.guardMeter)")
        t.check(gb.projectiles.isEmpty, "plain shield destroys a blocked bolt")
        t.check(gb.player.onGround && abs(gb.player.pos.x - 200) < 0.5, "blocking roots the hero in place", "x=\(gb.player.pos.x)")

        // Upgrade reflect.
        let gr = freshRun()
        gr.player.shieldUpgraded = true
        place(gr, x: 200, y: 480, facing: 1)
        sim(gr, frames: 6, held: [kBlock], press: [kBlock])
        gr.projectiles.append(makeProjectile(x: 218, y: 470, vx: -120))
        sim(gr, frames: 10, held: [kBlock])
        t.check(gr.player.hp == gr.player.maxHp, "Aegis Core blocks a frontal bolt", "hp=\(gr.player.hp)")
        t.check(gr.projectiles.contains(where: { $0.friendly && $0.kind == .bolt }), "Aegis Core reflects a blocked bolt", "projectiles=\(gr.projectiles.map { "\($0.kind) friendly=\($0.friendly) vx=\($0.vel.dx)" })")
        t.check(gr.player.guardMeter > gb.player.guardMeter, "upgraded shield spends less guard", "base=\(gb.player.guardMeter) upgraded=\(gr.player.guardMeter)")

        // Backstab not blocked.
        let gback = freshRun()
        place(gback, x: 200, y: 480, facing: 1)
        sim(gback, frames: 6, held: [kBlock], press: [kBlock])
        gback.projectiles.append(makeProjectile(x: 184, y: 470, vx: 120))
        sim(gback, frames: 10, held: [kBlock])
        t.check(gback.player.hp == gback.player.maxHp - 1, "shield only blocks attacks from the front", "hp=\(gback.player.hp)")

        // Guard break.
        let gg = freshRun()
        place(gg, x: 200, y: 480, facing: 1)
        sim(gg, frames: 6, held: [kBlock], press: [kBlock])
        gg.player.guardMeter = 8
        gg.projectiles.append(makeProjectile(x: 218, y: 470, vx: -120))
        sim(gg, frames: 10, held: [kBlock])
        t.check(gg.player.hp == gg.player.maxHp, "a guard-breaking block still prevents damage", "hp=\(gg.player.hp)")
        t.check(gg.player.guardBroken > 0 && !gg.player.blocking, "empty guard breaks and drops the shield", "broken=\(gg.player.guardBroken) blocking=\(gg.player.blocking)")

        // Turning the shield around while blocking.
        let gt = freshRun()
        place(gt, x: 200, y: 480, facing: 1)
        sim(gt, frames: 6, held: [kBlock], press: [kBlock])
        sim(gt, frames: 4, held: [kBlock, kLeft])
        t.check(gt.player.facing == -1, "holding a direction while blocking turns the shield", "facing=\(gt.player.facing)")
        gt.projectiles.append(makeProjectile(x: 182, y: 470, vx: 120))
        sim(gt, frames: 10, held: [kBlock, kLeft])
        t.check(gt.player.hp == gt.player.maxHp, "turned shield blocks from the new facing", "hp=\(gt.player.hp)")
    }

    // ---- Hex ward ----
    do {
        let gw = freshRun()
        place(gw, x: 998, y: 480, facing: 1)
        sim(gw, frames: 10, held: [kBlock], press: [kBlock])
        t.check(gw.map.rawTile(col: 63, row: 28) == .ward, "plain shield cannot unmake the hex ward")
        t.check(gw.toastText.contains("AEGIS") || gw.toastText.contains("PLAIN") || gw.wardHintCooldown > 0, "ward gives a hint when denied", "toast=\(gw.toastText)")

        let gw2 = freshRun()
        gw2.player.shieldUpgraded = true
        place(gw2, x: 998, y: 480, facing: 1)
        sim(gw2, frames: 12, held: [kBlock], press: [kBlock])
        var gone = true
        for r in 27...29 { for c in 63...64 where gw2.map.rawTile(col: c, row: r) != .empty { gone = false } }
        t.check(gone && gw2.wardBroken, "Aegis Core shatters the hex ward while blocking", "broken=\(gw2.wardBroken) tile=\(gw2.map.rawTile(col: 63, row: 28))")
        // After the ward is gone the knight can walk through.
        let xStart = gw2.player.pos.x
        sim(gw2, frames: 30, held: [kRight])
        t.check(gw2.player.pos.x > 1044, "shattered ward opens the way to the king's approach", "x=\(gw2.player.pos.x) start=\(xStart)")
    }

    // ---- Enemy behaviours ----
    do {
        // Husk telegraphs and lunges.
        let gh = freshRun(enemies: true)
        gh.enemies = gh.enemies.filter { $0.kind == .husk && $0.home.x < 300 }
        place(gh, x: 166, y: 480, facing: 1)
        var sawWindup = false, sawLunge = false
        var tookDamage = false
        for _ in 0..<120 {
            gh.step(input: InputState(), dt: 1.0 / 60.0)
            if gh.enemies.first?.state == .windup { sawWindup = true }
            if gh.enemies.first?.state == .lunge { sawLunge = true }
            if gh.player.hp < gh.player.maxHp { tookDamage = true }
        }
        t.check(sawWindup && sawLunge, "Ash Husk winds up then lunges at the hero", "windup=\(sawWindup) lunge=\(sawLunge)")
        t.check(tookDamage, "Ash Husk lunge can hurt the hero", "hp=\(gh.player.hp)")

        // Bat swoops.
        let gbat = freshRun(enemies: true)
        gbat.enemies = gbat.enemies.filter { $0.kind == .bat && $0.home.x < 540 }
        place(gbat, x: 512, y: 640)
        var sawSwoop = false
        for _ in 0..<70 {
            gbat.step(input: InputState(), dt: 1.0 / 60.0)
            if gbat.enemies.first?.state == .swoop { sawSwoop = true; break }
        }
        t.check(sawSwoop, "Cinder Bat swoops when the hero comes near")
        // Bat can be slashed out of the air.
        if let bi = gbat.enemies.firstIndex(where: { $0.kind == .bat }) {
            gbat.enemies[bi].pos = CGPoint(x: gbat.player.pos.x + 18, y: gbat.player.pos.y - 10)
            gbat.enemies[bi].state = .hover
            gbat.enemies[bi].cooldown = 5
            gbat.enemies[bi].hp = 1
        }
        gbat.player.facing = 1
        gbat.player.attackCooldown = 0
        sim(gbat, frames: 1, held: [], press: [kAttack])
        sim(gbat, frames: 12, held: [])
        t.check(gbat.enemies.first?.state == .dead, "Cinder Bat can be destroyed by a slash", "state=\(String(describing: gbat.enemies.first?.state))")

        // Sentinel fires; upgraded shield reflects the bolt back.
        let gs = freshRun(enemies: true)
        gs.enemies = gs.enemies.filter { $0.kind == .sentinel && abs($0.home.x - 760) < 2 }
        gs.player.shieldUpgraded = true
        place(gs, x: 745, y: 480, facing: 1)
        var sawAim = false, sawBolt = false
        for _ in 0..<130 {
            let inp = InputState(held: [kBlock], pressed: [])
            gs.step(input: inp, dt: 1.0 / 60.0)
            if gs.enemies.first?.state == .aim { sawAim = true }
            if gs.projectiles.contains(where: { $0.kind == .bolt }) { sawBolt = true }
            if let e = gs.enemies.first, e.hp < e.maxHp { break }
        }
        t.check(sawAim, "Rune Sentinel aims before firing")
        t.check(sawBolt, "Rune Sentinel fires bolts")
        t.check(gs.player.hp == gs.player.maxHp, "raised Aegis blocks sentinel bolts", "hp=\(gs.player.hp) guard=\(gs.player.guardMeter)")
        t.check((gs.enemies.first?.hp ?? 4) < 4, "reflected sentinel bolt hurts the sentinel", "hp=\(String(describing: gs.enemies.first?.hp))")
    }

    // ---- Boss fight ----
    do {
        let g = freshRun()
        g.player.swordUpgraded = true
        g.player.shieldUpgraded = true
        g.items[0].collected = true
        g.items[1].collected = true
        place(g, x: 1345, y: 480, facing: 1)
        sim(g, frames: 3, held: [])
        t.check(g.boss.active, "stepping into the throne room wakes the Hollow King")
        t.check(g.boss.state == .intro, "boss begins with an intro", "state=\(g.boss.state)")
        var gateClosed = true
        for r in 27...29 { for c in 78...79 where g.map.rawTile(col: c, row: r) != .gate { gateClosed = false } }
        t.check(gateClosed, "arena gate lowers when the fight begins")
        sim(g, frames: 115, held: [])
        t.check(g.boss.state != .intro, "intro ends and the boss starts attacking", "state=\(g.boss.state)")

        // Keep the hero alive and steady for deterministic phase checks.
        g.player.hp = g.player.maxHp
        g.player.iFrames = 0
        g.boss.state = .idle
        g.boss.idleCooldown = 5.0
        g.boss.timer = 0
        g.boss.phase = 1
        g.boss.hp = 20
        g.boss.hpChip = 20
        g.boss.invuln = 0
        let before = g.boss.hp
        g.debugDamageBoss(2)
        t.check(g.boss.hp == before - 2, "sword hit removes boss health", "before=\(before) after=\(g.boss.hp)")

        g.boss.hp = 16
        g.boss.hpChip = 16
        g.boss.phase = 1
        g.boss.state = .idle
        g.boss.idleCooldown = 5.0
        g.boss.invuln = 0
        g.boss.pendingPhaseShift = false
        g.debugDamageBoss(2)
        t.check(g.boss.hp == 14 && g.boss.state == .phaseShift, "crossing half health starts the phase shift", "hp=\(g.boss.hp) state=\(g.boss.state)")
        let hpDuringShift = g.boss.hp
        g.boss.invuln = 0
        g.debugDamageBoss(2)
        t.check(g.boss.hp == hpDuringShift, "boss is invulnerable during the phase shift")
        sim(g, frames: 70, held: [])
        t.check(g.boss.phase == 2, "phase 2 begins after the shift", "phase=\(g.boss.phase) state=\(g.boss.state)")

        // Boss attacks eventually connect unless avoided.
        g.player.hp = g.player.maxHp
        g.player.iFrames = 0
        g.player.pos = CGPoint(x: 1390, y: 480)
        g.boss.state = .idle
        g.boss.idleCooldown = 0.05
        g.boss.timer = 0
        var sawAttackState = false
        for _ in 0..<260 {
            g.step(input: InputState(), dt: 1.0 / 60.0)
            switch g.boss.state {
            case .cleaveActive, .dashActive, .leapAir, .volleyRecover: sawAttackState = true
            default: break
            }
            if g.screen == .ending { break }
            if sawAttackState { break }
        }
        t.check(sawAttackState, "phase 2 boss performs attacks", "state=\(g.boss.state)")

        // Defeat and ending.
        g.player.hp = g.player.maxHp
        g.boss.state = .idle
        g.boss.idleCooldown = 5.0
        g.boss.active = true
        g.boss.alive = true
        g.debugKillBoss()
        t.check(g.boss.state == .dying, "lethal damage starts the boss death sequence")
        var framesToEnding = 0
        while g.screen != .ending && framesToEnding < 260 {
            g.step(input: InputState(), dt: 1.0 / 60.0)
            framesToEnding += 1
        }
        t.check(g.screen == .ending && g.bossDefeated, "boss death leads to the ending screen", "screen=\(g.screen) frames=\(framesToEnding)")
        t.check(g.stats.time > 0, "run time recorded", "time=\(g.stats.time)")
        for _ in 0..<45 { g.step(input: InputState(), dt: 1.0 / 60.0) }
        var enter = InputState(); enter.confirmPressed = true
        g.step(input: enter, dt: 1.0 / 60.0)
        t.check(g.screen == .playing && !g.bossDefeated && !g.player.swordUpgraded && t.near(g.player.pos.x, CGFloat(4.6 * 16), 1.5), "Enter on ending starts a fresh run", "screen=\(g.screen) x=\(g.player.pos.x)")
        t.check(g.items.allSatisfy { !$0.collected } && g.motes.allSatisfy { !$0.collected } && g.stats.motes == 0 && g.stats.kills == 0, "new run restores relics, motes and stats", "items=\(g.items.map { $0.collected }) motes=\(g.motes.map { $0.collected })")
        // A fresh run must actually allow collecting Emberbrand again.
        place(g, x: 792, y: 608)
        sim(g, frames: 3, held: [])
        t.check(g.player.swordUpgraded, "Emberbrand can be collected again on a new run")
    }

    // ---- Death during boss fight must reset the encounter ----
    do {
        let g = freshRun()
        g.player.swordUpgraded = true
        g.player.shieldUpgraded = true
        g.items[0].collected = true
        g.items[1].collected = true
        place(g, x: 1345, y: 480, facing: 1)
        sim(g, frames: 4, held: [])
        t.check(g.boss.active, "boss active before forced death")
        g.debugKillPlayerForTest()
        sim(g, frames: 110, held: [])
        t.check(!g.player.dead, "hero respawns after dying to the boss", "dead=\(g.player.dead) screen=\(g.screen)")
        t.check(!g.boss.active && g.boss.state == .dormant && g.boss.hp == g.boss.maxHp, "boss resets after a player death", "state=\(g.boss.state) hp=\(g.boss.hp)")
        var gateOpen = true
        for r in 27...29 { for c in 78...79 where g.map.rawTile(col: c, row: r) != .empty { gateOpen = false } }
        t.check(gateOpen, "arena gate reopens after a player death")
        t.check(g.player.hp == g.player.maxHp && g.player.swordUpgraded && g.player.shieldUpgraded, "respawn after boss keeps upgrades")
    }

    // ---- Boss stress simulation: long fight cycles through every move without crashing ----
    do {
        let g = freshRun()
        g.player.swordUpgraded = true
        g.player.shieldUpgraded = true
        g.items[0].collected = true
        g.items[1].collected = true
        place(g, x: 1345, y: 480, facing: 1)
        sim(g, frames: 110, held: [])
        g.player.maxHp = 999
        g.player.hp = 999
        g.player.iFrames = 0
        var sawCleave = false, sawDash = false, sawLeap = false, sawVolley = false
        var sawShift = false, sawPhase2 = false
        var moveDir = 1
        for f in 0..<4200 {
            if g.screen == .ending { break }
            // Bounce around the arena so the king has to mix close- and long-range moves.
            if g.player.pos.x < 1320 { moveDir = 1 }
            if g.player.pos.x > 1600 { moveDir = -1 }
            if f % 210 == 110 { moveDir = -moveDir }
            if f == 540 {
                g.player.hp = 999
                g.player.iFrames = 0
                g.boss.hp = 16
                g.boss.phase = 1
                g.boss.invuln = 0
                g.debugDamageBoss(2)
            }
            var held: [UInt16] = []
            held.append(moveDir > 0 ? kRight : kLeft)
            if f % 170 < 22 { held.append(kBlock) }
            g.step(input: InputState(held: Set(held), pressed: []), dt: 1.0 / 60.0)
            switch g.boss.state {
            case .cleaveActive: sawCleave = true
            case .dashActive: sawDash = true
            case .leapAir: sawLeap = true
            case .volleyWindup, .volleyRecover: sawVolley = true
            case .phaseShift: sawShift = true
            default: break
            }
            if g.boss.phase == 2 { sawPhase2 = true }
            g.player.hp = 999
        }
        t.check(sawCleave && sawDash && sawLeap && sawVolley, "long boss simulation cycles through cleave, dash, leap and volley",
                "cleave=\(sawCleave) dash=\(sawDash) leap=\(sawLeap) volley=\(sawVolley) state=\(g.boss.state) pos=\(g.boss.pos)")
        t.check(sawShift && sawPhase2, "long boss simulation reaches phase 2", "shift=\(sawShift) phase2=\(sawPhase2) hp=\(g.boss.hp)")
        t.check(g.projectiles.count < 30 && g.particles.count <= 650, "projectiles and particles stay bounded", "projectiles=\(g.projectiles.count) particles=\(g.particles.count)")
        t.check(g.boss.pos.x >= g.arenaMinX - 1 && g.boss.pos.x <= g.arenaMaxX + 1, "boss stays inside the arena", "x=\(g.boss.pos.x)")
    }

    // ---- Whole-level traversal bot (ordinary inputs only, enemies removed) ----
    do {
        let botOK = runTraversalBot(verbose: false)
        t.check(botOK, "traversal bot completes the whole keep from start to ending")
        let duelOK = runBossFightBot(verbose: false)
        t.check(duelOK, "duel bot defeats the Hollow King with the upgraded sword and shield")
    }

    // ---- Pause / resume ----
    do {
        let g = freshRun()
        place(g, x: 200, y: 480)
        sim(g, frames: 1, held: [], press: [kEscape])
        t.check(g.screen == .paused, "Esc pauses the game")
        let xPaused = g.player.pos.x
        sim(g, frames: 20, held: [kRight])
        t.check(t.near(g.player.pos.x, xPaused, 0.01), "gameplay is frozen while paused")
        sim(g, frames: 1, held: [], press: [kEscape])
        t.check(g.screen == .playing, "Esc resumes the game")
        sim(g, frames: 20, held: [kRight])
        t.check(g.player.pos.x > xPaused + 20, "hero moves again after resume")
    }

    print("")
    print("RESULT: \(t.passed) passed, \(t.failed) failed")
    return t.failed == 0 ? 0 : 1
}

// MARK: - Screenshot scenarios (developer tool: --render <dir>)

private func save(_ g: Game, _ dir: String, _ name: String) {
    g.render()
    let path = (dir as NSString).appendingPathComponent(name)
    if g.fb.writePNG(to: path) {
        print("wrote \(path)")
    } else {
        print("FAILED to write \(path)")
    }
}

func runRenderScenarios(directory: String) -> Int32 {
    try? FileManager.default.createDirectory(atPath: directory, withIntermediateDirectories: true)

    do {
        let g = Game()
        sim(g, frames: 50)
        save(g, directory, "01_title.png")
    }

    do {
        let g = Game()
        g.startNewRun()
        place(g, x: 140, y: 480)
        sim(g, frames: 34, held: [])
        save(g, directory, "02_gatehouse_banner.png")
    }

    do {
        let g = Game()
        g.startNewRun()
        place(g, x: 140, y: 480)
        g.lastZone = .gatehouse
        g.zoneBannerTimer = 0
        g.bigBannerTimer = 0
        sim(g, frames: 20, held: [])
        // Pose a calm diorama: knight by the lantern, a husk shambling in from the right.
        g.player.iFrames = 0
        g.player.hp = g.player.maxHp
        place(g, x: 142, y: 480, facing: 1)
        if !g.enemies.isEmpty {
            g.enemies[0].pos = CGPoint(x: 264, y: 480)
            g.enemies[0].facing = -1
            g.enemies[0].state = .patrol
            g.enemies[0].cooldown = 4
            g.enemies[0].vel = .zero
        }
        g.zoneBannerTimer = 0
        g.bigBannerTimer = 0
        g.player.animTime = 0.6
        save(g, directory, "03_gatehouse.png")
    }

    do {
        let g = Game()
        g.startNewRun()
        g.bgZone = .catacombs
        g.lastZone = .catacombs
        place(g, x: 31.0 * 16, y: 640)
        g.camera = CGPoint(x: 352, y: 402)
        sim(g, frames: 20, held: [])
        place(g, x: 31.0 * 16, y: 640, snapCamera: false)
        g.camera = CGPoint(x: 352, y: 402)
        g.bigBannerTimer = 0
        g.zoneBannerTimer = 0
        save(g, directory, "04_catacombs.png")
    }

    do {
        let g = Game()
        g.startNewRun()
        place(g, x: 792, y: 608)
        g.bgZone = .catacombs
        g.lastZone = .catacombs
        sim(g, frames: 8, held: [])
        save(g, directory, "05_emberbrand_pickup.png")
    }

    do {
        let g = Game()
        g.startNewRun()
        g.player.swordUpgraded = true
        g.items[0].collected = true
        g.bgZone = .ramparts
        g.lastZone = .ramparts
        place(g, x: 43.0 * 16, y: 480)
        sim(g, frames: 20, held: [])
        place(g, x: 43.0 * 16, y: 480)
        g.zoneBannerTimer = 0
        g.bigBannerTimer = 0
        save(g, directory, "06_ramparts.png")
    }

    do {
        let g = Game()
        g.startNewRun()
        g.player.swordUpgraded = true
        g.items[0].collected = true
        g.bgZone = .reliquary
        g.lastZone = .reliquary
        place(g, x: 70.0 * 16, y: 640, facing: 1)
        g.camera = CGPoint(x: 880, y: 402)
        sim(g, frames: 20, held: [])
        place(g, x: 70.0 * 16, y: 640, facing: 1, snapCamera: false)
        g.camera = CGPoint(x: 880, y: 402)
        g.zoneBannerTimer = 0
        g.bigBannerTimer = 0
        save(g, directory, "07_reliquary.png")
    }

    do {
        let g = Game()
        g.startNewRun()
        g.player.swordUpgraded = true
        g.player.shieldUpgraded = true
        g.items[0].collected = true
        g.items[1].collected = true
        place(g, x: 990, y: 480, facing: 1)
        g.bgZone = .ramparts
        g.lastZone = .ramparts
        g.camera = CGPoint(x: 700, y: 322)
        sim(g, frames: 4, held: [kBlock], press: [kBlock])
        g.bigBannerTimer = 0
        g.zoneBannerTimer = 0
        g.toastTimer = 0
        save(g, directory, "08_ward_before.png")
    }

    do {
        let g = Game()
        g.startNewRun()
        g.player.swordUpgraded = true
        g.player.shieldUpgraded = true
        g.items[0].collected = true
        g.items[1].collected = true
        place(g, x: 996, y: 480, facing: 1)
        g.bgZone = .ramparts
        g.lastZone = .ramparts
        g.camera = CGPoint(x: 700, y: 322)
        for _ in 0..<14 {
            let input = InputState(held: [kBlock, kRight], pressed: [])
            g.step(input: input, dt: 1.0 / 60.0)
        }
        save(g, directory, "09_ward_shatter.png")
    }

    do {
        let g = Game()
        g.startNewRun()
        g.player.swordUpgraded = true
        g.player.shieldUpgraded = true
        g.items[0].collected = true
        g.items[1].collected = true
        place(g, x: 1345, y: 480, facing: 1)
        g.bgZone = .throne
        g.lastZone = .throne
        sim(g, frames: 110, held: [])
        save(g, directory, "10_boss_intro.png")
    }

    // Clean phase 1 action pose.
    do {
        let g = Game()
        g.startNewRun()
        g.player.swordUpgraded = true
        g.player.shieldUpgraded = true
        g.items[0].collected = true
        g.items[1].collected = true
        place(g, x: 1330, y: 480, facing: 1)
        g.bgZone = .throne
        g.lastZone = .throne
        sim(g, frames: 105, held: [])
        g.bigBannerTimer = 0
        g.zoneBannerTimer = 0
        g.toastTimer = 0
        g.player.hp = g.player.maxHp
        g.player.iFrames = 0
        g.player.pos = CGPoint(x: 1365, y: 480)
        g.player.vel = .zero
        g.player.facing = 1
        g.boss.pos = CGPoint(x: 1460, y: 480)
        g.boss.facing = -1
        g.boss.phase = 1
        g.boss.hp = 24
        g.boss.hpChip = 24
        g.boss.state = .cleaveActive
        g.boss.stateTime = 0.11
        g.boss.timer = 0.08
        g.boss.swingHitPlayer = true
        g.boss.contactCooldown = 5
        g.boss.invuln = 5
        g.camera = CGPoint(x: 1216, y: 284)
        g.render()
        save(g, directory, "11_boss_cleave.png")
    }

    // Phase 2 volley wind-up.
    do {
        let g = Game()
        g.startNewRun()
        g.player.swordUpgraded = true
        g.player.shieldUpgraded = true
        g.items[0].collected = true
        g.items[1].collected = true
        place(g, x: 1370, y: 480, facing: 1)
        g.bgZone = .throne
        g.lastZone = .throne
        sim(g, frames: 105, held: [])
        g.boss.phase = 2
        g.boss.hp = 15
        g.boss.hpChip = 15
        g.boss.state = .volleyWindup
        g.boss.timer = 0.50
        g.boss.stateTime = 0.2
        g.boss.idleCooldown = 0.0
        g.boss.pos = CGPoint(x: 1560, y: 480)
        g.boss.facing = -1
        g.boss.contactCooldown = 5
        place(g, x: 1390, y: 480, facing: 1, snapCamera: false)
        g.camera = CGPoint(x: 1216, y: 284)
        g.bigBannerTimer = 0
        g.zoneBannerTimer = 0
        g.toastTimer = 0
        sim(g, frames: 26, held: [kBlock], press: [kBlock])
        save(g, directory, "12_boss_phase2.png")
    }

    do {
        let g = Game()
        g.startNewRun()
        g.player.swordUpgraded = true
        g.items[0].collected = true
        g.stats.motes = 1
        place(g, x: 31.0 * 16, y: 640)
        g.bgZone = .catacombs
        g.lastZone = .catacombs
        sim(g, frames: 20, held: [])
        sim(g, frames: 2, held: [], press: [kEscape])
        save(g, directory, "13_pause.png")
    }

    do {
        let g = Game()
        g.startNewRun()
        g.player.swordUpgraded = true
        g.player.shieldUpgraded = true
        g.items[0].collected = true
        g.items[1].collected = true
        g.stats.motes = 2
        g.stats.kills = 11
        place(g, x: 1390, y: 480, facing: 1)
        g.bgZone = .throne
        g.lastZone = .throne
        sim(g, frames: 100, held: [])
        g.player.hp = g.player.maxHp
        g.boss.hp = 1
        g.boss.state = .idle
        g.boss.idleCooldown = 5.0
        g.boss.pos = CGPoint(x: 1400, y: 480)
        g.boss.facing = -1
        g.boss.invuln = 0
        g.boss.active = true
        g.boss.alive = true
        g.debugKillBoss()
        var guardFrames = 0
        while g.screen != .ending && guardFrames < 400 {
            g.step(input: InputState(), dt: 1.0 / 60.0)
            guardFrames += 1
        }
        for _ in 0..<40 { g.step(input: InputState(), dt: 1.0 / 60.0) }
        save(g, directory, "14_ending.png")
    }

    return 0
}

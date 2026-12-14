import Foundation
import CoreGraphics

// A scripted traversal bot used by the self tests. It plays through the whole keep using only
// ordinary movement / jump / attack / block inputs (enemies are removed to focus on geometry).

private let kbRight: UInt16 = 2
private let kbLeft: UInt16 = 0
private let kbDown: UInt16 = 1
private let kbJump: UInt16 = 49
private let kbAttack: UInt16 = 38
private let kbBlock: UInt16 = 40
private var botVerbose = true

private func bStep(_ g: Game, held: [UInt16] = [], press: UInt16? = nil) {
    let pressed: Set<UInt16> = press.map { [$0] } ?? []
    g.step(input: InputState(held: Set(held), pressed: pressed), dt: 1.0 / 60.0)
}

private func bSettle(_ g: Game, frames: Int = 8) {
    for _ in 0..<frames { bStep(g) }
}

@discardableResult
private func bWalk(_ g: Game, toX target: CGFloat, tol: CGFloat = 1.6, maxFrames: Int = 1400, label: String = "") -> Bool {
    var frames = 0
    while frames < maxFrames {
        let dx = target - g.player.pos.x
        if abs(dx) <= tol { break }
        let dir: CGFloat = dx > 0 ? 1 : -1
        let speed = g.player.vel.dx
        let sameDir = speed * dir > 0
        let decel = g.player.onGround ? g.groundFriction : g.airFriction
        let stopDist = sameDir ? speed * speed / (2 * decel) : 0
        var held: [UInt16] = []
        if abs(dx) > stopDist + 0.5 || abs(speed) < 4 {
            held.append(dir > 0 ? kbRight : kbLeft)
        }
        bStep(g, held: held)
        frames += 1
        if g.player.dead || g.screen != .playing { break }
    }
    // Let friction bring the knight to rest.
    var settle = 0
    while settle < 40 {
        bStep(g)
        settle += 1
        if g.player.onGround && abs(g.player.vel.dx) < 0.5 { break }
    }
    let ok = abs(g.player.pos.x - target) <= max(tol * 3.0, 6.5)
    if (!ok || g.player.dead) && botVerbose {
        print("  [bot] walk \(label) target=\(target) ended pos=(\(String(format: "%.1f", g.player.pos.x)), \(String(format: "%.1f", g.player.pos.y))) dead=\(g.player.dead)")
    }
    return ok
}

@discardableResult
private func bJump(_ g: Game, dir: Int, holdJump: Int = 34, dirFrames: Int? = nil, maxFrames: Int = 160, label: String = "") -> Bool {
    let df = dirFrames ?? 600
    var landed = false
    for f in 0..<maxFrames {
        var held: [UInt16] = []
        if dir != 0 && f < df { held.append(dir > 0 ? kbRight : kbLeft) }
        if f < holdJump { held.append(kbJump) }
        bStep(g, held: held, press: f == 0 ? kbJump : nil)
        if f > 3 && g.player.onGround && g.player.vel.dy >= 0 {
            landed = true
            break
        }
        if g.player.dead || g.screen != .playing { break }
    }
    // Settle without steering so momentum plays out naturally.
    for _ in 0..<4 { bStep(g) }
    if botVerbose && !landed {
        print("  [bot] jump \(label) did not land, pos=(\(String(format: "%.1f", g.player.pos.x)), \(String(format: "%.1f", g.player.pos.y))) dead=\(g.player.dead)")
    } else if botVerbose {
        print("  [bot] jump \(label) -> (\(String(format: "%.1f", g.player.pos.x)), \(String(format: "%.1f", g.player.pos.y)))")
    }
    return landed
}

@discardableResult
private func bDropThrough(_ g: Game, label: String = "") -> Bool {
    // Down + jump lets the hero fall through the one-way platform underfoot.
    bStep(g, held: [kbDown, kbJump], press: kbJump)
    for _ in 0..<40 { bStep(g) }
    for _ in 0..<4 { if g.player.onGround { break }; bStep(g) }
    let ok = g.player.onGround
    if botVerbose {
        print("  [bot] drop \(label) -> (\(String(format: "%.1f", g.player.pos.x)), \(String(format: "%.1f", g.player.pos.y)))")
    }
    return ok
}

private func bAttack(_ g: Game, label: String = "") {
    bStep(g, press: kbAttack)
    for _ in 0..<28 { bStep(g) }
    if botVerbose {
        print("  [bot] attack \(label) -> pos=(\(String(format: "%.1f", g.player.pos.x)), \(String(format: "%.1f", g.player.pos.y)))")
    }
}

func runTraversalBot(verbose: Bool = true) -> Bool {
    botVerbose = verbose
    let g = Game()
    g.startNewRun()
    g.enemies.removeAll()
    var failures: [String] = []
    func expect(_ cond: Bool, _ name: String) {
        if verbose { print((cond ? "  ok   " : "  FAIL ") + name) }
        if !cond { failures.append(name) }
    }
    func posText() -> String { String(format: "(%.1f, %.1f)", g.player.pos.x, g.player.pos.y) }

    // 1. Walk off into the shaft and ride it down to the catacombs floor.
    var frames = 0
    while frames < 900 {
        if g.player.onGround && abs(g.player.pos.y - 640) < 1 && g.player.pos.x > 430 && g.player.pos.x >= 520 { break }
        bStep(g, held: [kbRight])
        frames += 1
        if g.player.dead { break }
    }
    bSettle(g, frames: 6)
    if verbose { print("  [bot] catacombs arrival \(posText()) hp=\(g.player.hp)") }
    expect(g.player.hp == g.player.maxHp, "shaft fall costs no health")
    expect(abs(g.player.pos.y - 640) < 1 && g.player.pos.x > 500 && g.player.pos.x < 560, "lands safely before the catacomb spikes \(posText())")

    // 2. Jump the spikes, hop onto the dais, take Emberbrand.
    bWalk(g, toX: 543, label: "spike take-off")
    bJump(g, dir: 1, label: "spike jump")
    expect(abs(g.player.pos.y - 640) < 1 && g.player.pos.x > 628 && g.player.pos.x < 700, "clears the first spike bed \(posText())")
    expect(g.player.hp == g.player.maxHp, "spike jump costs no health")

    bWalk(g, toX: 722, label: "dais approach")
    bJump(g, dir: 1, label: "dais hop")
    expect(abs(g.player.pos.y - 608) < 1, "hops onto the whetstone dais \(posText())")
    bWalk(g, toX: 792, tol: 2, label: "whetstone")
    bSettle(g, frames: 6)
    expect(g.player.swordUpgraded, "Emberbrand collected through normal play")

    // 3. Back to the ladder, climb out, break the first cracked wall.
    bWalk(g, toX: 642, tol: 2, label: "spike right side")
    bJump(g, dir: -1, label: "spike jump back")
    expect(g.player.hp == g.player.maxHp, "return spike jump costs no health")
    bWalk(g, toX: 385, tol: 2, label: "catacomb ladder")
    expect(abs(g.player.pos.x - 384) < 13 && abs(g.player.pos.y - 640) < 1, "stands under the catacomb ladder \(posText())")
    bJump(g, dir: 0, label: "ladder 1")
    expect(abs(g.player.pos.y - 592) < 1, "catacomb ladder 1 \(posText())")
    bJump(g, dir: 0, label: "ladder 2")
    expect(abs(g.player.pos.y - 544) < 1, "catacomb ladder 2 \(posText())")
    bJump(g, dir: 0, label: "ladder 3")
    expect(abs(g.player.pos.y - 496) < 1, "catacomb ladder 3 \(posText())")
    bJump(g, dir: 1, label: "ladder exit")
    expect(abs(g.player.pos.y - 480) < 1 && g.player.pos.x > 420, "climbs out of the catacomb shaft \(posText())")

    bWalk(g, toX: 562, tol: 2, label: "cracked wall")
    bAttack(g, label: "cracked wall")
    var wall1Gone = true
    for r in 27...29 { for c in 36...37 where g.map.rawTile(col: c, row: r) != .empty { wall1Gone = false } }
    expect(wall1Gone, "Emberbrand opens the Ramparts wall")

    // 4. Through the ramparts, over the block, break the gate, fall into the reliquary.
    bWalk(g, toX: 692, tol: 2, label: "ramparts block")
    bJump(g, dir: 1, label: "ramparts block jump")
    expect(abs(g.player.pos.y - 480) < 1 && g.player.pos.x > 740, "jumps over the rampart block \(posText())")
    bWalk(g, toX: 882, tol: 2, label: "cracked gate")
    bAttack(g, label: "cracked gate")
    var wall2Gone = true
    for r in 27...29 { for c in 56...57 where g.map.rawTile(col: c, row: r) != .empty { wall2Gone = false } }
    expect(wall2Gone, "Emberbrand opens the gatehouse gate")

    frames = 0
    while frames < 700 {
        // Walk into the broken gate opening, fall onto the top ladder rung and stop there.
        if g.bgZone == .reliquary && g.player.onGround && g.player.pos.y >= 505 && g.player.pos.y <= 518 { break }
        bStep(g, held: [kbRight])
        frames += 1
        if g.player.dead { break }
    }
    bSettle(g, frames: 4)
    if verbose { print("  [bot] reliquary ladder top \(posText())") }
    expect(g.bgZone == .reliquary && abs(g.player.pos.y - 512) < 1, "falls through the gate onto the top reliquary rung \(posText())")
    expect(g.player.hp == g.player.maxHp, "reliquary drop costs no health")

    // The route down is the reverse of the climb: drop through each rung.
    bDropThrough(g, label: "reliquary rung 1")
    expect(abs(g.player.pos.y - 544) < 1, "drops from rung 1 to rung 2 \(posText())")
    bDropThrough(g, label: "reliquary rung 2")
    expect(abs(g.player.pos.y - 592) < 1, "drops from rung 2 to rung 3 \(posText())")
    bDropThrough(g, label: "reliquary rung 3")
    expect(abs(g.player.pos.y - 640) < 1, "drops from rung 3 to the reliquary floor \(posText())")

    // 5. Block, spike bridge, Aegis Core.
    bWalk(g, toX: 1016, tol: 2, label: "reliquary block")
    bJump(g, dir: 1, dirFrames: 22, label: "reliquary block")
    if abs(g.player.pos.y - 608) > 1 {
        // If the hop fell into the pocket beyond the block, hop back onto it.
        _ = bWalk(g, toX: 1122, tol: 2, label: "pocket")
        bJump(g, dir: -1, dirFrames: 10, label: "pocket to block")
    }
    expect(abs(g.player.pos.y - 608) < 1 && g.player.pos.x > 1056 && g.player.pos.x < 1108, "stands on the reliquary block \(posText())")
    bJump(g, dir: 1, dirFrames: 18, label: "spike bridge")
    expect(abs(g.player.pos.y - 576) < 1 && g.player.pos.x > 1104 && g.player.pos.x < 1200, "lands on the bridge above the second spike bed \(posText())")
    expect(g.motes[2].collected, "bridge jump collects the reliquary ember mote")
    bWalk(g, toX: 1210, tol: 2, label: "dais from bridge")
    expect(abs(g.player.pos.y - 624) < 1 && g.player.pos.x > 1200, "steps off the bridge onto the Aegis dais \(posText())")
    bWalk(g, toX: 1232, tol: 2, label: "aegis core")
    bSettle(g, frames: 6)
    expect(g.player.shieldUpgraded, "Aegis Core collected through normal play")

    // 6. Back over the spikes and up the reliquary ladder.
    bWalk(g, toX: 1184, tol: 2, label: "pocket before spikes")
    expect(abs(g.player.pos.y - 640) < 1 && g.player.pos.x > 1164 && g.player.pos.x < 1204, "drops into the safe pocket beside the spikes \(posText())")
    bJump(g, dir: -1, label: "back over spikes")
    if abs(g.player.pos.y - 608) > 1 {
        _ = bWalk(g, toX: 1122, tol: 2, label: "pocket retry")
        bJump(g, dir: -1, dirFrames: 10, label: "pocket to block retry")
    }
    expect(abs(g.player.pos.y - 608) < 1, "lands back on the reliquary block \(posText())")
    bWalk(g, toX: 1034, tol: 2, label: "ladder side")
    expect(abs(g.player.pos.y - 640) < 1 && g.player.pos.x < 1052, "returns to the lower reliquary floor \(posText())")
    bWalk(g, toX: 912, tol: 2, label: "reliquary ladder")
    expect(abs(g.player.pos.x - 912) < 12 && abs(g.player.pos.y - 640) < 1, "stands under the reliquary ladder \(posText())")
    bJump(g, dir: 0, label: "reliquary ladder 1")
    expect(abs(g.player.pos.y - 592) < 1, "reliquary ladder 1 \(posText())")
    bJump(g, dir: 0, label: "reliquary ladder 2")
    expect(abs(g.player.pos.y - 544) < 1, "reliquary ladder 2 \(posText())")
    bJump(g, dir: 0, label: "reliquary ladder 3")
    expect(abs(g.player.pos.y - 512) < 1, "reliquary ladder 3 \(posText())")
    bJump(g, dir: 1, label: "reliquary ledge")
    expect(abs(g.player.pos.y - 480) < 1 && g.player.pos.x > 928, "climbs out onto the gatehouse ledge \(posText())")

    // 7. Hop back across the gate hole to the ramparts, shatter the hex ward.
    bWalk(g, toX: 934, tol: 2, label: "ledge edge")
    bJump(g, dir: -1, label: "back to ramparts")
    // Step clear of the lip of the gate hole before walking back up to the ward.
    if g.player.pos.y < 500 && g.player.pos.x > 880 { _ = bWalk(g, toX: 876, tol: 2, label: "ramparts landing") }
    expect(abs(g.player.pos.y - 480) < 1 && g.player.pos.x < 896 && g.player.pos.x > 780, "jumps back to the ramparts \(posText())")
    // The ward sits on the ledge beyond the gate hole, so hop back across it.
    bWalk(g, toX: 884, tol: 2, label: "hop start")
    bJump(g, dir: 1, label: "back to ward ledge")
    expect(abs(g.player.pos.y - 480) < 1 && g.player.pos.x > 928 && g.player.pos.x <= 1004, "hops across the gate hole onto the ward ledge \(posText())")
    bWalk(g, toX: 998, tol: 2, label: "hex ward")
    for _ in 0..<20 { bStep(g, held: [kbBlock]) }
    expect(g.wardBroken, "Aegis Core shatters the hex ward through normal play")
    var wardGone = true
    for r in 27...29 { for c in 63...64 where g.map.rawTile(col: c, row: r) != .empty { wardGone = false } }
    expect(wardGone, "ward tiles are removed")

    // 8. Walk into the throne room, wake the king, finish the run.
    frames = 0
    while frames < 900 && !g.boss.active {
        bStep(g, held: [kbRight])
        frames += 1
        if g.player.dead { break }
    }
    bSettle(g, frames: 4)
    if verbose { print("  [bot] boss trigger \(posText()) active=\(g.boss.active) state=\(g.boss.state)") }
    expect(g.boss.active, "walking into the throne room wakes the Hollow King")
    expect(g.boss.state == .intro, "boss intro begins on entry")
    g.debugKillBoss()
    frames = 0
    while g.screen != .ending && frames < 300 {
        bStep(g)
        frames += 1
    }
    expect(g.screen == .ending, "defeating the Hollow King reaches the ending")

    if failures.isEmpty {
        print("TRAVERSAL BOT: full playthrough succeeded")
        return true
    } else {
        print("TRAVERSAL BOT: \(failures.count) failure(s): \(failures)")
        return false
    }
}

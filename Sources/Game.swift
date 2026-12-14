import Foundation
import CoreGraphics

// MARK: - Simple value types

enum ScreenState { case title, playing, paused, ending }

enum SoundEffect {
    case jump, attack, hit, hurt, block, guardBreak, dodge, pickup, shatter, reflect
    case bossRoar, bossSlam, bossCast, bossHit, bossDeath, death, rest, ward, deny, select, denySoft, step, mote
}

enum HitOutcome { case ignored, dodged, blocked, damaged }

struct RunStats {
    var kills = 0
    var deaths = 0
    var motes = 0
    var time = 0.0
}

struct Checkpoint {
    let shrineX: CGFloat
    let floorY: CGFloat
    let respawnX: CGFloat
    let name: String
}

struct EmberMote {
    let x: CGFloat
    let y: CGFloat
    var collected = false
}

enum ItemKind { case sword, shield }

struct WorldItem {
    let kind: ItemKind
    let x: CGFloat
    let y: CGFloat
    var collected = false
}

enum ParticleKind { case square, spark, ember, dust, debris, wisp }

struct Particle {
    var x: CGFloat
    var y: CGFloat
    var vx: CGFloat
    var vy: CGFloat
    var life: Double
    var maxLife: Double
    var color: Pixel
    var size: CGFloat
    var gravity: CGFloat
    var drag: CGFloat
    var kind: ParticleKind
}

enum ProjectileKind { case bolt, ember, shockwave }

struct Projectile {
    var pos: CGPoint
    var vel: CGVector
    var radius: CGFloat
    var friendly: Bool
    var kind: ProjectileKind
    var damage: Int
    var reflectable: Bool
    var life: Double
    var age: Double = 0
    var anim: Double = 0
}

// MARK: - Player

struct Player {
    var pos = CGPoint.zero            // feet centre
    var vel = CGVector.zero
    let w: CGFloat = 10
    let h: CGFloat = 20
    var facing = 1
    var onGround = false
    var coyote = 0.0
    var jumpBuffer = 0.0
    var jumpCutAvailable = false
    var dropTimer = 0.0

    var hp = 6
    var maxHp = 6
    var guardMeter: CGFloat = 100
    var guardRegenDelay = 0.0
    var guardBroken = 0.0
    var blocking = false
    var blockFlash = 0.0

    var attackBuffer = 0.0
    var attackTimer = 0.0
    let attackDuration = 0.26
    var attackCooldown = 0.0
    var attackSerial = 0
    var attackHitEnemies = Set<Int>()
    var attackHitBoss = false

    var dodgeTimer = 0.0
    let dodgeDuration = 0.26
    var dodgeCooldown = 0.0
    var dodgeDir = 1
    var airDodgeUsed = false

    var iFrames = 0.0
    var hurtTimer = 0.0
    var dead = false
    var deathTimer = 0.0
    var animTime = 0.0
    var swordUpgraded = false
    var shieldUpgraded = false
    var stepDustTimer = 0.0
    var guardFlash = 0.0

    var center: CGPoint { CGPoint(x: pos.x, y: pos.y - h * 0.5) }
    var box: CGRect { CGRect(x: pos.x - w * 0.5, y: pos.y - h, width: w, height: h) }
    var attackElapsed: Double { attackDuration - attackTimer }
    var isDodgeInvulnerable: Bool { dodgeTimer > 0.04 }
}

enum PlayerPose { case idle, run, jump, fall, attack, block, dodge, hurt }

// MARK: - Enemies

enum EnemyKind { case husk, bat, sentinel }

enum EnemyState {
    case patrol, chase, windup, lunge, recover
    case hover, swoop, retreat
    case aim, fireRecover
    case hurt, dead
}

struct EnemySpawn {
    let kind: EnemyKind
    let x: CGFloat
    let y: CGFloat
    let minX: CGFloat
    let maxX: CGFloat
    let facing: Int
}

struct Enemy {
    let id: Int
    let kind: EnemyKind
    let home: CGPoint
    let patrolMinX: CGFloat
    let patrolMaxX: CGFloat
    let phase: Double
    var pos: CGPoint
    var vel = CGVector.zero
    var w: CGFloat = 12
    var h: CGFloat = 18
    var facing: Int
    var hp: Int
    var maxHp: Int
    var state: EnemyState
    var timer = 0.0
    var cooldown = 0.0
    var contactCooldown = 0.0
    var onGround = false
    var animTime = 0.0
    var flash = 0.0
    var deadTimer = 0.0
    var isGone = false
    var stateTime = 0.0
}

// MARK: - Boss

enum BossState {
    case dormant, intro, idle
    case cleaveWindup, cleaveActive, cleaveRecover
    case dashWindup, dashActive, dashRecover
    case leapCrouch, leapAir, leapRecover
    case volleyWindup, volleyRecover
    case phaseShift, dying, dead
}

enum BossMove { case cleave, dash, leap, volley }

struct Boss {
    var pos = CGPoint(x: 1600, y: 480)
    var vel = CGVector.zero
    let w: CGFloat = 24
    let h: CGFloat = 42
    var facing = -1
    var hp = 30
    let maxHp = 30
    var phase = 1
    var state: BossState = .dormant
    var timer = 0.0
    var stateTime = 0.0
    var idleCooldown = 0.8
    var lastMove: BossMove? = nil
    var swingHitPlayer = false
    var flash = 0.0
    var invuln = 0.0
    var contactCooldown = 0.0
    var active = false
    var alive = true
    var pendingPhaseShift = false
    var comboLeft = 0
    var leapTargetX: CGFloat = 0
    var animTime = 0.0
    var hpChip: CGFloat = 30
    var deathFxTimer = 0.0
    var sweepSoundPlayed = false

    var box: CGRect { CGRect(x: pos.x - 12, y: pos.y - h, width: 24, height: h) }
    var center: CGPoint { CGPoint(x: pos.x, y: pos.y - 26) }
    func canBeHit() -> Bool {
        guard active, alive, invuln <= 0 else { return false }
        switch state {
        case .intro, .phaseShift, .dying, .dead, .dormant: return false
        default: return true
        }
    }
    func contactDamages() -> Bool {
        guard alive, active else { return false }
        switch state {
        case .idle, .dashActive, .leapAir, .dashWindup: return true
        default: return false
        }
    }
}

// MARK: - Game

final class Game {
    // Rendering surface
    let fb = PixelBuffer()

    // State machine
    var screen: ScreenState = .title
    var uiTime = 0.0
    var runTime = 0.0
    var titleKnightTime = 0.0

    // World
    var map = LevelMap()
    var player = Player()
    var enemies: [Enemy] = []
    var enemySpawns: [EnemySpawn] = []
    var boss = Boss()
    var projectiles: [Projectile] = []
    var particles: [Particle] = []
    var motes: [EmberMote] = []
    var items: [WorldItem] = []
    var checkpoints: [Checkpoint] = []
    var respawnIndex = 0

    // Camera & feel
    var camera = CGPoint(x: 0, y: 322)
    var shakeTime = 0.0
    var shakeDuration = 0.0
    var shakeMag: CGFloat = 0
    var shakeOffset = CGPoint.zero
    var hitstop = 0.0
    var fadeIn = 0.0
    var rng = RNG(seed: 0xA63E_51F0)

    // Progress
    var bgZone: Zone = .gatehouse
    var lastZone: Zone? = nil
    var visitedZones = Set<Zone>()
    var bossDefeated = false
    var wardBroken = false
    var stats = RunStats()
    var nextEnemyId = 1
    var endingTimer = 0.0

    // UI messaging
    var zoneBannerTitle = ""
    var zoneBannerSubtitle = ""
    var zoneBannerTimer = 0.0
    var zoneBannerDuration = 3.4
    var bigBannerTitle = ""
    var bigBannerLines: [String] = []
    var bigBannerColor: Pixel = rgb(0xFFD36A)
    var bigBannerTimer = 0.0
    var bigBannerDuration = 4.4
    var toastText = ""
    var toastTimer = 0.0
    var toastDuration = 2.6
    var checkpointPrompt: String? = nil
    var checkpointPromptIndex: Int? = nil
    var hintCooldown = 0.0
    var wardHintCooldown = 0.0
    var wallHintCooldown = 0.0
    var guardBreakToastCooldown = 0.0

    // Callbacks
    var onSound: ((SoundEffect) -> Void)?
    var requestQuit: (() -> Void)?
    var debugFreezeTimer = false

    // Arena constants
    let arenaMinX: CGFloat = 80 * 16 + 18
    let arenaMaxX: CGFloat = 103 * 16 - 18
    let arenaFloorY: CGFloat = 30 * 16
    let arenaTriggerX: CGFloat = 80 * 16 + 12

    // Physics constants
    let gravity: CGFloat = 1100
    let maxFall: CGFloat = 560
    let moveSpeed: CGFloat = 140
    let groundAccel: CGFloat = 1900
    let airAccel: CGFloat = 1350
    let groundFriction: CGFloat = 2200
    let airFriction: CGFloat = 420
    let jumpSpeed: CGFloat = 390
    let dodgeSpeed: CGFloat = 330

    init() {
        checkpoints = [
            Checkpoint(shrineX: 3.5 * 16, floorY: 480, respawnX: 4.6 * 16, name: "ASHEN GATE"),
            Checkpoint(shrineX: 28.5 * 16, floorY: 640, respawnX: 29.6 * 16, name: "CATACOMBS"),
            Checkpoint(shrineX: 52.5 * 16, floorY: 480, respawnX: 53.4 * 16, name: "RAMPARTS"),
            Checkpoint(shrineX: 74.5 * 16, floorY: 480, respawnX: 75.4 * 16, name: "KING'S APPROACH"),
        ]
        enemySpawns = [
            // Gatehouse
            EnemySpawn(kind: .husk, x: 12.5 * 16, y: 480, minX: 6.0 * 16, maxX: 20.5 * 16, facing: -1),
            EnemySpawn(kind: .husk, x: 31.0 * 16, y: 480, minX: 27.5 * 16, maxX: 34.5 * 16, facing: -1),
            // Catacombs
            EnemySpawn(kind: .bat, x: 32.0 * 16, y: 576, minX: 29.0 * 16, maxX: 35.0 * 16, facing: -1),
            EnemySpawn(kind: .bat, x: 43.5 * 16, y: 560, minX: 39.5 * 16, maxX: 46.0 * 16, facing: -1),
            EnemySpawn(kind: .husk, x: 42.5 * 16, y: 640, minX: 40.0 * 16, maxX: 45.5 * 16, facing: -1),
            // Ramparts
            EnemySpawn(kind: .husk, x: 40.5 * 16, y: 480, minX: 38.5 * 16, maxX: 43.0 * 16, facing: -1),
            EnemySpawn(kind: .sentinel, x: 47.5 * 16, y: 480, minX: 47.5 * 16, maxX: 47.5 * 16, facing: -1),
            // Reliquary
            EnemySpawn(kind: .bat, x: 62.5 * 16, y: 585, minX: 58.0 * 16, maxX: 65.5 * 16, facing: -1),
            EnemySpawn(kind: .sentinel, x: 64.0 * 16, y: 640, minX: 64.0 * 16, maxX: 64.0 * 16, facing: -1),
            EnemySpawn(kind: .bat, x: 70.5 * 16, y: 550, minX: 66.5 * 16, maxX: 74.0 * 16, facing: -1),
            // Approach
            EnemySpawn(kind: .sentinel, x: 67.0 * 16, y: 480, minX: 67.0 * 16, maxX: 67.0 * 16, facing: -1),
            EnemySpawn(kind: .husk, x: 71.5 * 16, y: 480, minX: 68.5 * 16, maxX: 73.0 * 16, facing: -1),
        ]
        items = [
            WorldItem(kind: .sword, x: 792, y: 590),
            WorldItem(kind: .shield, x: 1232, y: 604),
        ]
        motes = [
            EmberMote(x: 9.5 * 16, y: 371),
            EmberMote(x: 43.0 * 16, y: 531),
            EmberMote(x: 72.0 * 16, y: 563),
        ]
        resetNewRun()
        screen = .title
        resetTitleScene()
    }

    // MARK: Setup / reset

    private func buildEnemies() {
        nextEnemyId = 1
        enemies = enemySpawns.map { spawn in
            let id = nextEnemyId
            nextEnemyId += 1
            switch spawn.kind {
            case .husk:
                return Enemy(id: id, kind: .husk, home: CGPoint(x: spawn.x, y: spawn.y),
                             patrolMinX: spawn.minX, patrolMaxX: spawn.maxX,
                             phase: Double(id) * 0.7, pos: CGPoint(x: spawn.x, y: spawn.y),
                             w: 11, h: 18, facing: spawn.facing, hp: 3, maxHp: 3,
                             state: .patrol)
            case .sentinel:
                return Enemy(id: id, kind: .sentinel, home: CGPoint(x: spawn.x, y: spawn.y),
                             patrolMinX: spawn.minX, patrolMaxX: spawn.maxX,
                             phase: Double(id) * 0.7, pos: CGPoint(x: spawn.x, y: spawn.y),
                             w: 12, h: 22, facing: spawn.facing, hp: 4, maxHp: 4,
                             state: .patrol)
            case .bat:
                return Enemy(id: id, kind: .bat, home: CGPoint(x: spawn.x, y: spawn.y),
                             patrolMinX: spawn.minX, patrolMaxX: spawn.maxX,
                             phase: Double(id) * 1.3, pos: CGPoint(x: spawn.x, y: spawn.y),
                             w: 10, h: 8, facing: spawn.facing, hp: 2, maxHp: 2,
                             state: .hover)
            }
        }
    }

    func resetBoss() {
        boss = Boss()
        boss.pos = CGPoint(x: 1600, y: arenaFloorY)
        boss.hpChip = CGFloat(boss.maxHp)
    }

    func resetNewRun() {
        map = LevelMap()
        particles.removeAll()
        projectiles.removeAll()
        hitstop = 0
        shakeTime = 0
        shakeOffset = .zero
        bossDefeated = false
        wardBroken = false
        stats = RunStats()
        runTime = 0
        endingTimer = 0
        respawnIndex = 0
        // Relics and ember motes must be collectible again on every fresh run.
        for i in items.indices { items[i].collected = false }
        for i in motes.indices { motes[i].collected = false }
        lastZone = nil
        visitedZones = []
        bgZone = .gatehouse
        zoneBannerTimer = 0
        bigBannerTimer = 0
        toastTimer = 0
        checkpointPrompt = nil
        checkpointPromptIndex = nil
        hintCooldown = 0
        wardHintCooldown = 0
        wallHintCooldown = 0
        fadeIn = 0.0
        resetBoss()
        buildEnemies()
        player = Player()
        let cp = checkpoints[0]
        player.pos = CGPoint(x: cp.respawnX, y: cp.floorY)
        player.facing = 1
        camera = CGPoint(x: clampCameraX(player.pos.x - 240 + 20), y: clampCameraY(player.pos.y - 166))
        screen = .playing
        updateCamera(dt: 1.0 / 60.0, snap: true)
    }

    private func resetTitleScene() {
        resetNewRun()
        screen = .title
        // Put the knight on the title hill for the animated title scene.
        player.pos = CGPoint(x: 118, y: 224)
        player.facing = 1
        titleKnightTime = 0
    }

    func startNewRun() {
        resetNewRun()
        play(.select)
    }

    func returnToTitle() {
        resetTitleScene()
    }

    // MARK: Main step

    func step(input: InputState, dt: Double) {
        uiTime += dt

        switch screen {
        case .title:
            titleKnightTime += dt
            player.animTime += dt
            if input.confirmPressed {
                startNewRun()
            } else if input.pausePressed {
                requestQuit?()
            }
        case .playing:
            stepPlaying(input: input, dt: dt)
        case .paused:
            if input.pausePressed || input.confirmPressed {
                screen = .playing
                play(.select)
            } else if input.restartPressed {
                screen = .playing
                performRespawn(manual: true)
            } else if input.mutePressed {
                // handled by the view's sound engine; kept here so the key is consumed
            }
        case .ending:
            stepEnding(input: input, dt: dt)
        }
    }

    private func stepEnding(input: InputState, dt: Double) {
        endingTimer += dt
        updateParticles(dt: dt)
        if input.confirmPressed && endingTimer > 0.6 {
            startNewRun()
        } else if input.pausePressed {
            requestQuit?()
        }
    }

    private func stepPlaying(input: InputState, dt: Double) {
        runTime += dt
        updateMessaging(dt: dt)
        updateShake(dt: dt)

        if fadeIn > 0 { fadeIn = max(0, fadeIn - dt) }

        // Boss death cinematic takes over the world slowly.
        if boss.state == .dying {
            updateDyingBoss(dt: dt)
            updateParticles(dt: dt)
            updateCamera(dt: dt)
            return
        }

        if player.dead {
            player.deathTimer += dt
            updateParticles(dt: dt)
            updateShake(dt: dt)
            if player.deathTimer >= 1.55 {
                performRespawn(manual: false)
            }
            return
        }

        // Pause can be opened at any time while alive.
        if input.pausePressed {
            screen = .paused
            play(.select)
            return
        }

        if hitstop > 0 {
            hitstop -= dt
            return
        }

        updatePlayer(input: input, dt: dt)
        if player.dead {
            updateParticles(dt: dt)
            updateShake(dt: dt)
            return
        }

        updateCamera(dt: dt)
        handleWardAndHints()
        handlePickups()
        handleCheckpoint(input: input)
        updateEnemies(dt: dt)
        updateBoss(dt: dt)
        if screen == .ending { return }
        updateProjectiles(dt: dt)
        checkBossTrigger()
        checkZoneChange()
        updateParticles(dt: dt)
        updateSpikes()
        boss.hpChip += (CGFloat(boss.hp) - boss.hpChip) * min(1, CGFloat(dt) * 4.0)
    }

    private func updateMessaging(dt: Double) {
        if zoneBannerTimer > 0 { zoneBannerTimer = max(0, zoneBannerTimer - dt) }
        if bigBannerTimer > 0 { bigBannerTimer = max(0, bigBannerTimer - dt) }
        if toastTimer > 0 { toastTimer = max(0, toastTimer - dt) }
        if hintCooldown > 0 { hintCooldown -= dt }
        if wardHintCooldown > 0 { wardHintCooldown -= dt }
        if wallHintCooldown > 0 { wallHintCooldown -= dt }
        if guardBreakToastCooldown > 0 { guardBreakToastCooldown -= dt }
    }

    func showToast(_ text: String, duration: Double = 2.6) {
        // Do not stomp on a more urgent message for the first few frames.
        toastText = text
        toastTimer = duration
        toastDuration = duration
    }

    func showBigBanner(title: String, lines: [String], color: Pixel, duration: Double = 4.4) {
        bigBannerTitle = title
        bigBannerLines = lines
        bigBannerColor = color
        bigBannerTimer = duration
        bigBannerDuration = duration
    }

    private func showZone(_ zone: Zone) {
        zoneBannerTitle = zone.title
        zoneBannerSubtitle = zone.subtitle
        zoneBannerTimer = zoneBannerDuration
        visitedZones.insert(zone)
    }

    func play(_ s: SoundEffect) { onSound?(s) }

    // MARK: Camera & shake

    private func clampCameraX(_ x: CGFloat) -> CGFloat {
        x.clamped(0, CGFloat(MapData.width * MapData.tileSize - fb.width))
    }
    private func clampCameraY(_ y: CGFloat) -> CGFloat {
        y.clamped(0, CGFloat(MapData.height * MapData.tileSize - fb.height))
    }

    func updateCamera(dt: Double, snap: Bool = false) {
        var tx: CGFloat
        var ty: CGFloat
        if (boss.active && (boss.alive || boss.state == .dying)) || screen == .ending {
            tx = clampCameraX(CGFloat(MapData.width * MapData.tileSize - fb.width))
            ty = 284
        } else {
            tx = clampCameraX(player.pos.x + CGFloat(player.facing) * 22 - CGFloat(fb.width) * 0.5)
            ty = clampCameraY(player.pos.y - 166)
        }
        if snap {
            camera = CGPoint(x: tx, y: ty)
            return
        }
        let k = 1 - exp(-(boss.active ? 6.5 : 8.0) * dt)
        camera.x += (tx - camera.x) * CGFloat(k)
        camera.y += (ty - camera.y) * CGFloat(k)
    }

    func addShake(_ magnitude: CGFloat, duration: Double = 0.22) {
        if magnitude >= shakeMag || shakeTime <= 0 {
            shakeMag = magnitude
            shakeTime = duration
            shakeDuration = duration
        }
    }

    private func updateShake(dt: Double) {
        if shakeTime > 0 {
            shakeTime = max(0, shakeTime - dt)
            let strength = shakeMag * CGFloat(shakeTime / max(0.001, shakeDuration))
            shakeOffset = CGPoint(x: CGFloat(rng.int(-100, 100)) / 100 * strength,
                                  y: CGFloat(rng.int(-100, 100)) / 100 * strength)
        } else {
            shakeOffset = .zero
            shakeMag = 0
        }
    }

    var cameraShakeX: Int { Int(round(camera.x + shakeOffset.x)) }
    var cameraShakeY: Int { Int(round(camera.y + shakeOffset.y)) }

    // MARK: Zone & boss trigger

    private func checkBossTrigger() {
        guard !bossDefeated, !boss.active, boss.state == .dormant else { return }
        if player.pos.x >= arenaTriggerX && player.pos.x < arenaMaxX + 30 && player.pos.y <= arenaFloorY + 2 {
            startBossFight()
        }
    }

    private func startBossFight() {
        boss.active = true
        boss.alive = true
        boss.state = .intro
        boss.timer = 1.65
        boss.stateTime = 0
        boss.facing = -1
        boss.idleCooldown = 0.5
        boss.lastMove = nil
        // Boss position stays at its throne-side starting point.
        if boss.pos.x < arenaMinX + 80 { boss.pos.x = 1600 }
        boss.pos.y = arenaFloorY
        map.setArenaGate(closed: true)
        addShake(7, duration: 0.5)
        showBigBanner(title: "THE HOLLOW KING", lines: ["LAST WARDEN OF THE EMBER CROWN"], color: rgb(0xFF6B4A), duration: 2.8)
        zoneBannerTimer = 0
        spawnBurst(at: CGPoint(x: boss.pos.x, y: boss.pos.y - 28), count: 26, colors: [rgb(0xFF6B4A), rgb(0xFFB347), rgb(0x7A2A4A)], speed: 30...120, life: 0.5...1.1, size: 1...2, gravity: 60, kind: .ember)
        play(.bossRoar)
    }

    private func checkZoneChange() {
        let z = Zone.forPlayer(x: player.pos.x, y: player.pos.y)
        bgZone = z
        if z != lastZone {
            lastZone = z
            if !boss.active && bigBannerTimer <= 0 && zoneBannerTimer <= 0 {
                showZone(z)
            } else {
                visitedZones.insert(z)
            }
        }
    }

    // MARK: Player update

    private func updatePlayer(input: InputState, dt: Double) {
        player.animTime += dt
        player.flashDecay(dt: dt)

        // Timers
        if player.attackCooldown > 0 { player.attackCooldown = max(0, player.attackCooldown - dt) }
        if player.dodgeCooldown > 0 { player.dodgeCooldown = max(0, player.dodgeCooldown - dt) }
        if player.iFrames > 0 { player.iFrames = max(0, player.iFrames - dt) }
        if player.hurtTimer > 0 { player.hurtTimer = max(0, player.hurtTimer - dt) }
        if player.blockFlash > 0 { player.blockFlash = max(0, player.blockFlash - dt) }
        if player.guardFlash > 0 { player.guardFlash = max(0, player.guardFlash - dt) }
        if player.dropTimer > 0 { player.dropTimer = max(0, player.dropTimer - dt) }
        if player.guardBroken > 0 {
            player.guardBroken = max(0, player.guardBroken - dt)
            if player.guardBroken == 0 { player.guardMeter = 40; player.guardRegenDelay = 0.2 }
        }
        if player.guardRegenDelay > 0 {
            player.guardRegenDelay = max(0, player.guardRegenDelay - dt)
        } else if !player.blocking && player.guardBroken <= 0 {
            player.guardMeter = min(100, player.guardMeter + 36 * CGFloat(dt))
        }

        // Input edges
        if input.jumpPressed { player.jumpBuffer = 0.12 }
        if input.attackPressed { player.attackBuffer = 0.14 }
        player.jumpBuffer = max(0, player.jumpBuffer - dt)
        player.attackBuffer = max(0, player.attackBuffer - dt)

        if player.onGround {
            player.coyote = 0.10
            if player.airDodgeUsed && player.dodgeTimer <= 0 { player.airDodgeUsed = false }
        } else {
            player.coyote = max(0, player.coyote - dt)
        }

        let moveInput = (input.right ? 1 : 0) - (input.left ? 1 : 0)
        let canControl = player.hurtTimer <= 0

        // Start a dodge roll.
        if input.dodgePressed && canControl && player.dodgeCooldown <= 0 && player.dodgeTimer <= 0 && (player.onGround || !player.airDodgeUsed) {
            startDodge(dir: moveInput != 0 ? moveInput : player.facing)
        }
        if player.dodgeTimer > 0 && player.dodgeTimer - dt <= 0 {
            // Roll finishes this frame.
            player.dodgeTimer = 0
            player.vel.dx = CGFloat(player.dodgeDir) * 92
            player.vel.dy = 0
            player.dodgeCooldown = max(player.dodgeCooldown, 0.12)
            spawnDust(at: CGPoint(x: player.pos.x, y: player.pos.y), count: 3, dir: -player.dodgeDir)
        } else if player.dodgeTimer > 0 {
            player.dodgeTimer = max(0, player.dodgeTimer - dt)
        }

        let dodging = player.dodgeTimer > 0
        let wantBlock = input.blockHeld && player.onGround && player.guardBroken <= 0 && !dodging && player.hurtTimer <= 0

        if dodging {
            player.blocking = false
            player.attackBuffer = 0
        } else if wantBlock {
            if !player.blocking {
                player.blocking = true
                spawnDust(at: CGPoint(x: player.pos.x, y: player.pos.y), count: 2, dir: 0)
            }
            if moveInput != 0 { player.facing = moveInput }
            player.attackBuffer = 0
        } else {
            player.blocking = false
        }

        // Attack only starts when not blocking, rolling or staggered.
        if !dodging && !player.blocking && player.guardBroken <= 0 && player.hurtTimer <= 0 && player.attackBuffer > 0 && player.attackCooldown <= 0 {
            startAttack()
        }

        // Facing
        if !dodging && !player.blocking && player.attackTimer <= 0 && player.hurtTimer <= 0 && moveInput != 0 {
            player.facing = moveInput
        }

        // Jump / drop-through
        if player.jumpBuffer > 0 && player.coyote > 0 && !dodging && !player.blocking && player.hurtTimer <= 0 {
            if input.down && player.onGround && isStandingOnPlatformOnly() {
                // A short grace period is enough to slip below the platform; any longer and
                // the hero would fall right past the next rung of a tight ladder.
                player.dropTimer = 0.085
                player.pos.y += 1.5
                player.onGround = false
                player.coyote = 0
                player.jumpBuffer = 0
                player.vel.dy = 50
                spawnDust(at: CGPoint(x: player.pos.x, y: player.pos.y), count: 4, dir: 0)
                play(.dodge)
            } else {
                player.vel.dy = -jumpSpeed
                player.onGround = false
                player.coyote = 0
                player.jumpBuffer = 0
                player.jumpCutAvailable = true
                spawnDust(at: CGPoint(x: player.pos.x, y: player.pos.y), count: 4, dir: 0)
                play(.jump)
            }
        }

        // Variable jump height.
        if player.jumpCutAvailable {
            if !input.jumpHeld && player.vel.dy < -150 {
                player.vel.dy = -150
                player.jumpCutAvailable = false
            } else if player.vel.dy >= 0 {
                player.jumpCutAvailable = false
            }
        }

        // Horizontal & vertical motion.
        if dodging {
            player.vel.dx = CGFloat(player.dodgeDir) * dodgeSpeed
            player.vel.dy = 0
        } else {
            if player.hurtTimer > 0 {
                // Knockback carries the hero; no steering while reeling.
                let damping = CGFloat(exp(-3.2 * dt))
                player.vel.dx *= damping
            } else {
                let maxSpeed: CGFloat = player.blocking ? 0 : CGFloat(moveInput) * (player.attackTimer > 0 && player.onGround ? 46 : moveSpeed)
                let accel: CGFloat
                if player.onGround {
                    accel = maxSpeed == 0 ? groundFriction : groundAccel
                } else {
                    accel = maxSpeed == 0 ? airFriction : airAccel
                }
                if player.vel.dx < maxSpeed { player.vel.dx = min(maxSpeed, player.vel.dx + accel * CGFloat(dt)) }
                else if player.vel.dx > maxSpeed { player.vel.dx = max(maxSpeed, player.vel.dx - accel * CGFloat(dt)) }
            }
            player.vel.dy += gravity * CGFloat(dt)
            if player.vel.dy > maxFall { player.vel.dy = maxFall }
        }

        let fallSpeedBefore = player.vel.dy
        var vel = player.vel
        var pos = player.pos
        let res = moveBody(pos: &pos, vel: &vel, width: player.w, height: player.h, dt: CGFloat(dt),
                           map: map, usePlatforms: true, dropThrough: player.dropTimer > 0)
        player.pos = pos
        player.vel = vel

        if res.hitWall && dodging {
            // Bump into a wall: the roll ends a little early.
            player.dodgeTimer = 0
            player.vel.dx = 0
            spawnDust(at: CGPoint(x: player.pos.x + CGFloat(player.dodgeDir) * 5, y: player.pos.y), count: 3, dir: -player.dodgeDir)
        }

        if dodging {
            // Keep previous grounded flag while the roll is active (gravity is suspended).
            if !res.onGround { player.onGround = player.onGround && player.dropTimer <= 0 ? player.onGround : res.onGround }
        } else {
            player.onGround = res.onGround
        }
        if res.landed {
            player.airDodgeUsed = false
            player.jumpCutAvailable = false
            if fallSpeedBefore > 240 {
                spawnDust(at: CGPoint(x: player.pos.x, y: player.pos.y), count: 6, dir: 0)
            }
        }
        if res.hitCeiling { player.jumpCutAvailable = false }

        // Keep the player inside the map bounds horizontally (safety).
        let maxX = CGFloat(MapData.width * MapData.tileSize) - player.w * 0.5
        player.pos.x = player.pos.x.clamped(player.w * 0.5, maxX)

        // Soft landing on the arena floor during a dodge is handled next frame by gravity.
        if dodging && player.dodgeTimer == 0 && player.onGround { player.onGround = true }

        // Footstep dust.
        if player.onGround && abs(player.vel.dx) > 60 && !dodging {
            player.stepDustTimer -= dt
            if player.stepDustTimer <= 0 {
                player.stepDustTimer = 0.18
                spawnDust(at: CGPoint(x: player.pos.x - CGFloat(player.facing) * 4, y: player.pos.y), count: 1, dir: -player.facing)
            }
        }

        // Sword swing progression & hit detection.
        if player.attackTimer > 0 {
            player.attackTimer = max(0, player.attackTimer - dt)
            let elapsed = player.attackElapsed
            if elapsed >= 0.045 && elapsed <= 0.19 {
                processSwordHits()
            }
        }

        // Spikes hurt on contact and bounce the hero upward.
        checkPlayerSpikes()
    }

    private func isStandingOnPlatformOnly() -> Bool {
        let T = LevelMap.tile
        let row = Int(floor((player.pos.y + 2) / T))
        let c0 = Int(floor((player.pos.x - player.w * 0.5 + 1) / T))
        let c1 = Int(floor((player.pos.x + player.w * 0.5 - 1) / T))
        var hasPlatform = false
        for c in c0...c1 {
            if map.rawTile(col: c, row: row) == .platform { hasPlatform = true }
            if map.isSolid(col: c, row: row) { return false }
        }
        return hasPlatform
    }

    private func startDodge(dir: Int) {
        player.dodgeDir = dir == 0 ? player.facing : dir
        player.facing = player.dodgeDir
        player.dodgeTimer = player.dodgeDuration
        player.dodgeCooldown = 0.46
        player.blocking = false
        player.attackTimer = 0
        player.airDodgeUsed = true
        player.vel.dy = 0
        spawnBurst(at: CGPoint(x: player.pos.x, y: player.pos.y - 8), count: 5, colors: [rgb(0x8E86B5), rgb(0x4A456C)], speed: 12...42, life: 0.16...0.3, size: 1...2, gravity: 0, kind: .dust)
        play(.dodge)
    }

    private func startAttack() {
        player.attackTimer = player.attackDuration
        player.attackCooldown = 0.315
        player.attackBuffer = 0
        player.attackHitEnemies.removeAll()
        player.attackHitBoss = false
        player.attackSerial += 1
        play(.attack)
    }

    func swordHitbox() -> CGRect {
        let reach: CGFloat = player.swordUpgraded ? 38 : 34
        let height: CGFloat = player.swordUpgraded ? 30 : 28
        if player.facing > 0 {
            return CGRect(x: player.pos.x + player.w * 0.5 - 3, y: player.pos.y - height - 3, width: reach, height: height)
        } else {
            return CGRect(x: player.pos.x - player.w * 0.5 + 3 - reach, y: player.pos.y - height - 3, width: reach, height: height)
        }
    }

    private func processSwordHits() {
        let hb = swordHitbox()
        let damage = player.swordUpgraded ? 2 : 1
        var hitEnemyOrBoss = false

        for i in enemies.indices {
            let e = enemies[i]
            guard !e.isGone, e.state != .dead else { continue }
            if player.attackHitEnemies.contains(e.id) { continue }
            let eb = enemyBodyBox(e)
            if hb.intersects(eb) {
                player.attackHitEnemies.insert(e.id)
                damageEnemy(at: i, amount: damage, fromX: player.pos.x)
                hitEnemyOrBoss = true
            }
        }

        if boss.canBeHit() && !player.attackHitBoss && hb.intersects(boss.box.insetBy(dx: 1, dy: 1)) {
            player.attackHitBoss = true
            damageBoss(amount: damage, reflected: false)
            hitEnemyOrBoss = true
        }

        // Breakable tiles.
        let overlapped = map.tilesOverlapping(hb)
        for t in overlapped {
            if t.tile == .cracked {
                if player.swordUpgraded {
                    let removed = map.shatterCracked(atCol: t.col, row: t.row)
                    if !removed.isEmpty { onCrackedBroken(removed) }
                } else if wallHintCooldown <= 0 {
                    wallHintCooldown = 2.6
                    spawnClang(at: CGPoint(x: CGFloat(t.col) * 16 + (player.facing > 0 ? 0 : 16), y: player.pos.y - 12), color: rgb(0xFFD28A))
                    addShake(1.5)
                    showToast("CRACKED STONE. A SHARPER BLADE COULD SUNDER IT.", duration: 2.6)
                    play(.denySoft)
                }
            } else if t.tile == .ward {
                if wardHintCooldown <= 0 {
                    wardHintCooldown = 2.4
                    spawnClang(at: CGPoint(x: player.pos.x + CGFloat(player.facing) * 16, y: player.pos.y - 12), color: rgb(0xFF6BDB))
                    addShake(1.5)
                    if player.shieldUpgraded {
                        showToast("STEEL CANNOT UNMAKE A HEX WARD. RAISE THE AEGIS [K]!", duration: 2.8)
                    } else {
                        showToast("STEEL IS NOTHING TO A HEX WARD.", duration: 2.4)
                    }
                    play(.deny)
                }
            }
        }

        if hitEnemyOrBoss {
            hitstop = max(hitstop, 0.035)
            addShake(1.4, duration: 0.12)
        }
    }

    private func onCrackedBroken(_ removed: [(Int, Int)]) {
        let minCol = removed.map { $0.0 }.min() ?? 0
        for (c, r) in removed {
            let center = CGPoint(x: CGFloat(c) * 16 + 8, y: CGFloat(r) * 16 + 8)
            spawnBurst(at: center, count: 5, colors: [rgb(0x8A6A72), rgb(0x5A4350), rgb(0xFFB057)], speed: 25...80, life: 0.3...0.6, size: 1...2, gravity: 240, kind: .debris)
        }
        addShake(4.5, duration: 0.3)
        hitstop = max(hitstop, 0.06)
        play(.shatter)
        if minCol < 45 {
            showToast("THE CRACKED WALL SHATTERS. THE RAMPARTS LIE BEYOND.", duration: 3.0)
        } else {
            showToast("THE GATE CRUMBLES. SOMETHING GLOWS IN THE DEPTHS BELOW.", duration: 3.2)
        }
    }

    private func handleWardAndHints() {
        let p = player
        // Is the hero close to an unbroken hex ward?
        let T = LevelMap.tile
        var nearWard: (Int, Int)? = nil
        var minDist: CGFloat = 999
        let probeCols = [Int(floor((p.pos.x - 24) / T)), Int(floor(p.pos.x / T)), Int(floor((p.pos.x + 24) / T))]
        let probeRows = [Int(floor((p.pos.y - 30) / T)), Int(floor((p.pos.y - 14) / T)), Int(floor((p.pos.y - 2) / T))]
        for r in probeRows {
            for c in probeCols where map.rawTile(col: c, row: r) == .ward {
                let cx = CGFloat(c) * T + 8
                let cy = CGFloat(r) * T + 8
                let d = abs(cx - p.pos.x) + abs(cy - (p.pos.y - 12))
                if d < minDist { minDist = d; nearWard = (c, r) }
            }
        }
        guard let (wc, wr) = nearWard else { return }

        if p.shieldUpgraded && p.blocking && p.guardBroken <= 0 {
            // The raised Aegis reaches out and unmakes the ward.
            let frontX = p.pos.x + CGFloat(p.facing) * 12
            let fcol = Int(floor(frontX / T))
            let frow0 = Int(floor((p.pos.y - 24) / T))
            let frow1 = Int(floor((p.pos.y - 2) / T))
            var target: (Int, Int)? = nil
            for r in frow0...frow1 where map.rawTile(col: fcol, row: r) == .ward { target = (fcol, r); break }
            if target == nil {
                // Slight reach leniency when nuzzling the ward.
                if abs(CGFloat(wc) * T - frontX) < 14 { target = (wc, wr) }
            }
            if let t = target {
                let removed = map.shatterWard(atCol: t.0, row: t.1)
                if !removed.isEmpty {
                    wardBroken = true
                    for (c, r) in removed {
                        let center = CGPoint(x: CGFloat(c) * 16 + 8, y: CGFloat(r) * 16 + 8)
                        spawnBurst(at: center, count: 10, colors: [rgb(0xFF6BDB), rgb(0x9C62FF), rgb(0x8DF4FF), rgb(0xFFFFFF)], speed: 30...120, life: 0.35...0.8, size: 1...3, gravity: 40, kind: .spark)
                    }
                    addShake(6, duration: 0.4)
                    hitstop = max(hitstop, 0.08)
                    player.iFrames = max(player.iFrames, 0.3)
                    bigBannerTimer = 0
                    showToast("THE HEX WARD SHATTERS. THE KING'S APPROACH IS OPEN.", duration: 3.4)
                    play(.shatter)
                }
            }
        } else if p.shieldUpgraded && wardHintCooldown <= 0 {
            wardHintCooldown = 3.4
            showToast("HOLD K AND FACE THE WARD TO SHATTER IT WITH THE AEGIS.", duration: 3.0)
        } else if !p.shieldUpgraded && wardHintCooldown <= 0 && p.blocking {
            wardHintCooldown = 3.4
            showToast("YOUR SHIELD IS TOO PLAIN. THE AEGIS CORE COULD UNMAKE IT.", duration: 3.0)
        }
    }

    // MARK: Pickups & checkpoints

    private func handlePickups() {
        let c = player.center
        for i in items.indices where !items[i].collected {
            let it = items[i]
            if hypot(c.x - it.x, c.y - it.y) < 17 {
                items[i].collected = true
                collectItem(it.kind, at: CGPoint(x: it.x, y: it.y))
            }
        }
        for i in motes.indices where !motes[i].collected {
            let m = motes[i]
            if hypot(c.x - m.x, c.y - m.y) < 15 {
                motes[i].collected = true
                stats.motes += 1
                spawnBurst(at: CGPoint(x: m.x, y: m.y), count: 14, colors: [rgb(0xFFE08A), rgb(0xFF9B4A), rgb(0xFFFFFF)], speed: 20...75, life: 0.3...0.7, size: 1...2, gravity: -20, kind: .ember)
                showToast("EMBER MOTE RECOVERED  \(stats.motes) / 3", duration: 2.2)
                play(.mote)
            }
        }
    }

    private func collectItem(_ kind: ItemKind, at point: CGPoint) {
        switch kind {
        case .sword:
            player.swordUpgraded = true
            player.hp = player.maxHp
            player.guardMeter = 100
            spawnBurst(at: point, count: 34, colors: [rgb(0xFFD36A), rgb(0xFF8A2E), rgb(0xFFFFFF), rgb(0xFFE9A8)], speed: 25...135, life: 0.4...1.0, size: 1...3, gravity: 20, kind: .ember)
            addShake(5, duration: 0.35)
            hitstop = max(hitstop, 0.07)
            showBigBanner(title: "EMBERBRAND",
                          lines: ["YOUR SWORD TAKES AN EMBER EDGE.",
                                  "J SLASHES HARDER AND SHATTERS CRACKED STONE."],
                          color: rgb(0xFFC857), duration: 4.8)
            play(.pickup)
        case .shield:
            player.shieldUpgraded = true
            player.hp = player.maxHp
            player.guardMeter = 100
            spawnBurst(at: point, count: 34, colors: [rgb(0x8DF4FF), rgb(0xFFE08A), rgb(0xFFFFFF), rgb(0x6FE3D4)], speed: 25...135, life: 0.4...1.0, size: 1...3, gravity: 20, kind: .ember)
            addShake(5, duration: 0.35)
            hitstop = max(hitstop, 0.07)
            showBigBanner(title: "AEGIS CORE",
                          lines: ["YOUR SHIELD BECOMES A DAWNING WALL.",
                                  "HOLD K TO REFLECT BOLTS AND SHATTER HEX WARDS."],
                          color: rgb(0x8DF4FF), duration: 4.8)
            play(.pickup)
        }
    }

    private func handleCheckpoint(input: InputState) {
        checkpointPrompt = nil
        checkpointPromptIndex = nil
        guard player.onGround, !player.dead, player.hurtTimer <= 0 else { return }
        for (i, cp) in checkpoints.enumerated() {
            if abs(player.pos.x - cp.shrineX) < 22 && abs(player.pos.y - cp.floorY) < 3 {
                checkpointPrompt = "E - REST AT THE EMBER SHRINE"
                checkpointPromptIndex = i
                if input.interactPressed {
                    restAtCheckpoint(i)
                }
                break
            }
        }
    }

    private func restAtCheckpoint(_ index: Int) {
        respawnIndex = index
        player.hp = player.maxHp
        player.guardMeter = 100
        player.guardBroken = 0
        player.attackTimer = 0
        player.dodgeTimer = 0
        player.vel = .zero
        buildEnemies()
        // Remove hostile projectiles.
        var kept: [Projectile] = []
        for pr in projectiles {
            if pr.friendly { kept.append(pr) } else { spawnPuff(at: pr.pos, color: rgb(0xFFB06A)) }
        }
        projectiles = kept
        let cp = checkpoints[index]
        let p = CGPoint(x: cp.shrineX, y: cp.floorY - 10)
        spawnBurst(at: p, count: 18, colors: [rgb(0x8DF4FF), rgb(0xFFE08A), rgb(0xFFFFFF)], speed: 15...70, life: 0.3...0.8, size: 1...2, gravity: -30, kind: .ember)
        addShake(2.0, duration: 0.2)
        showToast("RESTED. THE EMBER REMEMBERS THIS PLACE.", duration: 2.2)
        play(.rest)
    }

    // MARK: Damage to player

    private func blockCost(isProjectile: Bool, heavy: Bool) -> CGFloat {
        var cost: CGFloat
        if isProjectile {
            cost = 18
        } else if heavy {
            cost = 34
        } else {
            cost = 25
        }
        if player.shieldUpgraded { cost *= 0.55 }
        return max(8, cost.rounded())
    }

    /// Central damage resolver for everything that can hurt the hero.
    @discardableResult
    private func resolvePlayerHit(amount: Int, sourceX: CGFloat, sourceY: CGFloat, blockable: Bool, heavy: Bool, isProjectile: Bool = false) -> HitOutcome {
        guard !player.dead else { return .ignored }
        if player.isDodgeInvulnerable { return .dodged }
        if player.iFrames > 0 { return .ignored }

        if blockable && player.blocking && player.guardBroken <= 0 {
            let dx = sourceX - player.pos.x
            let facing = CGFloat(player.facing)
            if dx * facing >= -5 {
                let cost = blockCost(isProjectile: isProjectile, heavy: heavy)
                player.guardMeter = max(0, player.guardMeter - cost)
                player.guardRegenDelay = 0.7
                player.blockFlash = 0.2
                player.guardFlash = 0.25
                let bp = CGPoint(x: player.pos.x + facing * 13, y: player.pos.y - 12 - CGFloat(rng.range(-5, 5)))
                spawnBurst(at: bp, count: heavy ? 12 : 8,
                           colors: player.shieldUpgraded ? [rgb(0x8DF4FF), rgb(0xFFE08A), rgb(0xFFFFFF)] : [rgb(0xC6D6E8), rgb(0xFFF3D0), rgb(0x8AA3C2)],
                           speed: 35...130, life: 0.16...0.36, size: 1...2, gravity: 160, kind: .spark)
                addShake(heavy ? 4.0 : 2.4, duration: 0.18)
                hitstop = max(hitstop, heavy ? 0.055 : 0.03)
                play(.block)
                if player.guardMeter <= 0 {
                    player.guardBroken = 0.82
                    player.blocking = false
                    player.guardFlash = 0.5
                    spawnBurst(at: CGPoint(x: player.pos.x, y: player.pos.y - 12), count: 14, colors: [rgb(0xFFFFFF), rgb(0x8DF4FF), rgb(0xFF8A5A)], speed: 30...110, life: 0.25...0.5, size: 1...2, gravity: 80, kind: .spark)
                    showToast("GUARD BROKEN!", duration: 1.5)
                    play(.guardBreak)
                }
                return .blocked
            }
        }

        // Unblocked hit.
        player.hp = max(0, player.hp - amount)
        player.iFrames = 0.95
        player.hurtTimer = 0.24
        player.blocking = false
        player.attackTimer = 0
        player.attackBuffer = 0
        let dir: CGFloat = player.pos.x >= sourceX ? 1 : -1
        player.vel.dx = dir * 155
        player.vel.dy = -180
        player.onGround = false
        spawnBurst(at: player.center, count: 10, colors: [rgb(0xFF5A5A), rgb(0xFFD0A0), rgb(0xFF9B4A)], speed: 30...120, life: 0.2...0.5, size: 1...2, gravity: 220, kind: .spark)
        addShake(heavy ? 6 : 4.4, duration: 0.28)
        hitstop = max(hitstop, heavy ? 0.08 : 0.05)
        play(.hurt)
        if player.hp <= 0 {
            startPlayerDeath()
        }
        return .damaged
    }

    private func startPlayerDeath() {
        guard !player.dead else { return }
        player.dead = true
        player.deathTimer = 0
        player.hp = 0
        player.blocking = false
        stats.deaths += 1
        spawnBurst(at: player.center, count: 32, colors: [rgb(0xFFE08A), rgb(0xFF8A3C), rgb(0xC4453C), rgb(0xFFFFFF)], speed: 20...140, life: 0.4...1.1, size: 1...3, gravity: -25, kind: .ember)
        addShake(7, duration: 0.45)
        play(.death)
    }

    private func performRespawn(manual: Bool) {
        let cp = checkpoints[respawnIndex]
        let keepSword = player.swordUpgraded
        let keepShield = player.shieldUpgraded
        let keepMax = player.maxHp

        var fresh = Player()
        fresh.swordUpgraded = keepSword
        fresh.shieldUpgraded = keepShield
        fresh.maxHp = keepMax
        fresh.hp = keepMax
        fresh.pos = CGPoint(x: cp.respawnX, y: cp.floorY)
        fresh.facing = 1
        fresh.iFrames = manual ? 0.4 : 1.0
        player = fresh

        buildEnemies()
        projectiles.removeAll()
        if !bossDefeated {
            resetBoss()
            map.setArenaGate(closed: false)
        }
        hitstop = 0
        shakeTime = 0
        shakeOffset = .zero
        fadeIn = manual ? 0.35 : 0.85
        checkpointPrompt = nil
        checkpointPromptIndex = nil
        lastZone = Zone.forPlayer(x: player.pos.x, y: player.pos.y)
        bgZone = lastZone!
        camera = CGPoint(x: clampCameraX(player.pos.x - 220), y: clampCameraY(player.pos.y - 166))
        updateCamera(dt: 1.0 / 60.0, snap: true)
        spawnBurst(at: CGPoint(x: cp.shrineX, y: cp.floorY - 12), count: 16, colors: [rgb(0x8DF4FF), rgb(0xFFE08A), rgb(0xFFFFFF)], speed: 15...65, life: 0.35...0.8, size: 1...2, gravity: -25, kind: .ember)
        toastTimer = 0
        zoneBannerTimer = 0
        bigBannerTimer = 0
        if manual {
            showToast("THE EMBER REKINDLES", duration: 2.0)
        } else {
            showToast("THE EMBER REKINDLES", duration: 2.0)
        }
    }

    // MARK: Spikes

    private func checkPlayerSpikes() {
        guard !player.dead, player.iFrames <= 0, !player.isDodgeInvulnerable else { return }
        let probe = player.box.insetBy(dx: 2, dy: 0).offsetBy(dx: 0, dy: 2)
        let hits = map.tilesOverlapping(probe)
        for t in hits where t.tile == .spike {
            let outcome = resolvePlayerHit(amount: 1, sourceX: player.pos.x, sourceY: player.pos.y + 30, blockable: false, heavy: false)
            if outcome == .damaged {
                player.vel.dy = -260
                player.vel.dx = 0
                player.onGround = false
            }
            break
        }
    }

    private func updateSpikes() {
        // Spikes are handled by checkPlayerSpikes inside updatePlayer/after knockback.
        if !player.dead && player.hurtTimer <= 0 && player.iFrames <= 0 && !player.isDodgeInvulnerable {
            let probe = player.box.insetBy(dx: 2, dy: 0).offsetBy(dx: 0, dy: 2)
            for t in map.tilesOverlapping(probe) where t.tile == .spike {
                let outcome = resolvePlayerHit(amount: 1, sourceX: player.pos.x, sourceY: player.pos.y + 30, blockable: false, heavy: false)
                if outcome == .damaged {
                    player.vel.dy = -260
                    player.vel.dx = 0
                    player.onGround = false
                }
                break
            }
        }
    }

    // MARK: Enemies

    func enemyBodyBox(_ e: Enemy) -> CGRect {
        if e.kind == .bat {
            return CGRect(x: e.pos.x - 5, y: e.pos.y - 4, width: 10, height: 8)
        }
        if e.state == .dead { return .null }
        return CGRect(x: e.pos.x - e.w * 0.5, y: e.pos.y - e.h, width: e.w, height: e.h)
    }

    private func updateEnemies(dt: Double) {
        // Iterate by index; dead enemies are removed after the loop.
        for i in enemies.indices {
            if enemies[i].isGone { continue }
            switch enemies[i].kind {
            case .husk: updateHusk(index: i, dt: dt)
            case .bat: updateBat(index: i, dt: dt)
            case .sentinel: updateSentinel(index: i, dt: dt)
            }
        }
        // Contact damage is resolved after each enemy moves.
        for i in enemies.indices where !enemies[i].isGone && enemies[i].state != .dead {
            resolveEnemyContact(index: i)
        }
        enemies.removeAll { $0.isGone }
    }

    private func enemyCommonTimers(index i: Int, dt: Double) {
        enemies[i].animTime += dt
        enemies[i].stateTime += dt
        if enemies[i].flash > 0 { enemies[i].flash = max(0, enemies[i].flash - dt) }
        if enemies[i].cooldown > 0 { enemies[i].cooldown = max(0, enemies[i].cooldown - dt) }
        if enemies[i].contactCooldown > 0 { enemies[i].contactCooldown = max(0, enemies[i].contactCooldown - dt) }
    }

    private func updateHusk(index i: Int, dt: Double) {
        enemyCommonTimers(index: i, dt: dt)
        let d = CGFloat(dt)

        if enemies[i].state == .dead {
            enemies[i].deadTimer -= dt
            if enemies[i].deadTimer <= 0 { enemies[i].isGone = true }
            return
        }
        if enemies[i].state == .hurt {
            enemies[i].timer -= dt
            enemies[i].vel.dy += gravity * d
            enemies[i].vel.dx *= CGFloat(exp(-4.0 * dt))
            var pos = enemies[i].pos, vel = enemies[i].vel
            let res = moveBody(pos: &pos, vel: &vel, width: enemies[i].w, height: enemies[i].h, dt: d, map: map)
            enemies[i].pos = pos; enemies[i].vel = vel; enemies[i].onGround = res.onGround
            if enemies[i].timer <= 0 { enemies[i].state = .patrol; enemies[i].stateTime = 0 }
            return
        }

        switch enemies[i].state {
        case .windup:
            enemies[i].timer -= dt
            enemies[i].vel.dx = 0
            enemies[i].vel.dy += gravity * d
            var pos = enemies[i].pos, vel = enemies[i].vel
            let res = moveBody(pos: &pos, vel: &vel, width: enemies[i].w, height: enemies[i].h, dt: d, map: map)
            enemies[i].pos = pos; enemies[i].vel = vel; enemies[i].onGround = res.onGround
            if enemies[i].timer <= 0 {
                enemies[i].state = .lunge
                enemies[i].stateTime = 0
                enemies[i].timer = 0.22
                enemies[i].vel.dx = CGFloat(enemies[i].facing) * 148
                if enemies[i].facing > 0 { enemies[i].pos.x += 2 } else { enemies[i].pos.x -= 2 }
                play(.dodge)
                spawnDust(at: CGPoint(x: enemies[i].pos.x, y: enemies[i].pos.y), count: 3, dir: -enemies[i].facing)
            }
            return
        case .lunge:
            enemies[i].timer -= dt
            enemies[i].vel.dy += gravity * d
            var pos = enemies[i].pos, vel = enemies[i].vel
            let res = moveBody(pos: &pos, vel: &vel, width: enemies[i].w, height: enemies[i].h, dt: d, map: map)
            enemies[i].pos = pos; enemies[i].vel = vel; enemies[i].onGround = res.onGround
            enemies[i].contactCooldown = 0
            if res.hitWall || enemies[i].timer <= 0 {
                enemies[i].state = .recover
                enemies[i].stateTime = 0
                enemies[i].timer = 0.42
                enemies[i].vel.dx = 0
            }
            return
        case .recover:
            enemies[i].timer -= dt
            enemies[i].vel.dx *= CGFloat(exp(-9.0 * dt))
            enemies[i].vel.dy += gravity * d
            var pos = enemies[i].pos, vel = enemies[i].vel
            let res = moveBody(pos: &pos, vel: &vel, width: enemies[i].w, height: enemies[i].h, dt: d, map: map)
            enemies[i].pos = pos; enemies[i].vel = vel; enemies[i].onGround = res.onGround
            if enemies[i].timer <= 0 { enemies[i].state = .patrol; enemies[i].stateTime = 0 }
            return
        default: break
        }

        // Patrol / chase.
        let px = player.pos.x, py = player.pos.y
        let ex = enemies[i].pos.x, ey = enemies[i].pos.y
        let dx = px - ex, dy = py - ey
        let aggro = !player.dead && abs(dx) < 125 && abs(dy) < 46
        if aggro {
            enemies[i].state = .chase
            if abs(dx) > 4 { enemies[i].facing = dx > 0 ? 1 : -1 }
            if abs(dx) > 38 {
                enemies[i].vel.dx = CGFloat(enemies[i].facing) * 50
            } else {
                enemies[i].vel.dx = 0
                if enemies[i].cooldown <= 0 && abs(dy) < 32 {
                    enemies[i].state = .windup
                    enemies[i].stateTime = 0
                    enemies[i].timer = 0.38
                    enemies[i].cooldown = 0.95
                    enemies[i].vel.dx = 0
                    return
                }
            }
        } else {
            if enemies[i].state == .chase { enemies[i].stateTime = 0 }
            enemies[i].state = .patrol
            if ex <= enemies[i].patrolMinX + 2 { enemies[i].facing = 1 }
            else if ex >= enemies[i].patrolMaxX - 2 { enemies[i].facing = -1 }
            enemies[i].vel.dx = CGFloat(enemies[i].facing) * 25
        }

        enemies[i].vel.dy += gravity * d
        var pos = enemies[i].pos, vel = enemies[i].vel
        let res = moveBody(pos: &pos, vel: &vel, width: enemies[i].w, height: enemies[i].h, dt: d, map: map)
        if res.hitWall && enemies[i].state == .patrol { enemies[i].facing = -enemies[i].facing; enemies[i].vel.dx = 0 }
        var x = pos.x
        if enemies[i].state == .chase {
            x = x.clamped(enemies[i].patrolMinX, enemies[i].patrolMaxX)
        } else {
            if x < enemies[i].patrolMinX { x = enemies[i].patrolMinX; enemies[i].facing = 1 }
            if x > enemies[i].patrolMaxX { x = enemies[i].patrolMaxX; enemies[i].facing = -1 }
        }
        enemies[i].pos = CGPoint(x: x, y: pos.y)
        enemies[i].vel = vel
        enemies[i].onGround = res.onGround
    }

    private func updateSentinel(index i: Int, dt: Double) {
        enemyCommonTimers(index: i, dt: dt)
        let d = CGFloat(dt)

        if enemies[i].state == .dead {
            enemies[i].deadTimer -= dt
            if enemies[i].deadTimer <= 0 { enemies[i].isGone = true }
            return
        }
        if enemies[i].state == .hurt {
            enemies[i].timer -= dt
            enemies[i].vel.dx = 0
            enemies[i].vel.dy += gravity * d
            var pos = enemies[i].pos, vel = enemies[i].vel
            _ = moveBody(pos: &pos, vel: &vel, width: enemies[i].w, height: enemies[i].h, dt: d, map: map)
            enemies[i].pos = pos; enemies[i].vel = vel
            if enemies[i].timer <= 0 { enemies[i].state = .patrol; enemies[i].stateTime = 0 }
            return
        }

        // Keep the sentinel planted on the ground.
        enemies[i].vel.dx = 0
        enemies[i].vel.dy += gravity * d
        var pos = enemies[i].pos, vel = enemies[i].vel
        let res = moveBody(pos: &pos, vel: &vel, width: enemies[i].w, height: enemies[i].h, dt: d, map: map)
        enemies[i].pos = pos; enemies[i].vel = vel; enemies[i].onGround = res.onGround

        switch enemies[i].state {
        case .aim:
            enemies[i].timer -= dt
            // Track the player until the last moment, then commit.
            if enemies[i].timer > 0.14 {
                if abs(player.pos.x - enemies[i].pos.x) > 3 {
                    enemies[i].facing = player.pos.x > enemies[i].pos.x ? 1 : -1
                }
            }
            if enemies[i].timer <= 0 {
                fireSentinelBolt(index: i)
                enemies[i].state = .fireRecover
                enemies[i].stateTime = 0
                enemies[i].timer = 0.36
                enemies[i].cooldown = 1.95
            }
            return
        case .fireRecover:
            enemies[i].timer -= dt
            if enemies[i].timer <= 0 { enemies[i].state = .patrol; enemies[i].stateTime = 0 }
            return
        default: break
        }

        // Idle scan.
        let dx = player.pos.x - enemies[i].pos.x
        let dy = player.pos.y - enemies[i].pos.y
        if !player.dead && abs(dx) < 195 && abs(dy) < 110 {
            enemies[i].facing = dx > 0 ? 1 : -1
            if enemies[i].cooldown <= 0 && sentinelHasLineOfSight(enemy: enemies[i]) {
                enemies[i].state = .aim
                enemies[i].stateTime = 0
                enemies[i].timer = 0.62
            }
        }
    }

    private func sentinelHasLineOfSight(enemy e: Enemy) -> Bool {
        let muzzle = CGPoint(x: e.pos.x + CGFloat(e.facing) * 5, y: e.pos.y - 14)
        let target = player.center
        let dx = target.x - muzzle.x, dy = target.y - muzzle.y
        let dist = hypot(dx, dy)
        if dist < 1 { return true }
        let steps = Int(dist / 6)
        if steps > 1 {
            for s in 1..<steps {
                let t = CGFloat(s) / CGFloat(steps)
                if map.isSolidAtWorld(muzzle.x + dx * t, muzzle.y + dy * t) { return false }
            }
        }
        return true
    }

    private func fireSentinelBolt(index i: Int) {
        let e = enemies[i]
        let muzzle = CGPoint(x: e.pos.x + CGFloat(e.facing) * 7, y: e.pos.y - 14)
        let target = player.center
        let dx = target.x - muzzle.x, dy = target.y - muzzle.y
        let len = max(0.001, hypot(dx, dy))
        let speed: CGFloat = 118
        let velocity = CGVector(dx: dx / len * speed, dy: dy / len * speed)
        let proj = Projectile(pos: muzzle, vel: velocity, radius: 3, friendly: false, kind: .bolt, damage: 1, reflectable: true, life: 3.2)
        projectiles.append(proj)
        spawnBurst(at: muzzle, count: 6, colors: [rgb(0xFF8A4A), rgb(0xFFE08A), rgb(0xFFFFFF)], speed: 25...80, life: 0.12...0.28, size: 1...2, gravity: 0, kind: .spark)
        play(.bossCast)
    }

    private func integrateBat(index i: Int, dt: Double) {
        let nx = enemies[i].pos.x + enemies[i].vel.dx * CGFloat(dt)
        let ny = enemies[i].pos.y + enemies[i].vel.dy * CGFloat(dt)
        // Bounce off tiles and stay inside the home patrol range.
        let minX = enemies[i].patrolMinX - 12
        let maxX = enemies[i].patrolMaxX + 12
        var x = nx, y = ny
        if map.isSolidAtWorld(nx + (enemies[i].vel.dx > 0 ? 5 : -5), enemies[i].pos.y) || nx < minX || nx > maxX {
            enemies[i].vel.dx *= -0.7
            x = enemies[i].pos.x
        }
        if map.isSolidAtWorld(x, ny + (enemies[i].vel.dy > 0 ? 5 : -5)) {
            enemies[i].vel.dy *= -0.7
            y = enemies[i].pos.y
        }
        enemies[i].pos = CGPoint(x: x, y: y)
    }

    private func updateBat(index i: Int, dt: Double) {
        enemyCommonTimers(index: i, dt: dt)
        let d = CGFloat(dt)

        if enemies[i].state == .dead {
            enemies[i].deadTimer -= dt
            enemies[i].vel.dy += 340 * d
            enemies[i].pos.x += enemies[i].vel.dx * d
            enemies[i].pos.y += enemies[i].vel.dy * d
            if enemies[i].deadTimer <= 0 { enemies[i].isGone = true }
            return
        }
        if enemies[i].state == .hurt {
            enemies[i].timer -= dt
            enemies[i].pos.x += enemies[i].vel.dx * d
            enemies[i].pos.y += enemies[i].vel.dy * d
            enemies[i].vel.dx *= CGFloat(exp(-5.0 * dt))
            enemies[i].vel.dy *= CGFloat(exp(-5.0 * dt))
            if enemies[i].timer <= 0 {
                enemies[i].state = .retreat
                enemies[i].stateTime = 0
                enemies[i].cooldown = 0.8
            }
            return
        }

        let px = player.center.x, py = player.center.y
        let dx = px - enemies[i].pos.x, dy = py - enemies[i].pos.y
        let distToPlayer = hypot(dx, dy)

        switch enemies[i].state {
        case .hover:
            let t = enemies[i].animTime + enemies[i].phase
            let cx = enemies[i].home.x + sin(t * 1.25 + enemies[i].phase) * 14
            let cy = enemies[i].home.y + sin(t * 2.15) * 7
            let k = min(1, 4.5 * dt)
            enemies[i].pos.x += (cx - enemies[i].pos.x) * CGFloat(k)
            enemies[i].pos.y += (cy - enemies[i].pos.y) * CGFloat(k)
            enemies[i].vel = .zero
            enemies[i].facing = px >= enemies[i].pos.x ? 1 : -1
            if !player.dead && distToPlayer < 138 && enemies[i].cooldown <= 0 {
                enemies[i].state = .swoop
                enemies[i].stateTime = 0
                enemies[i].timer = 1.45
                let len = max(1, distToPlayer)
                enemies[i].vel = CGVector(dx: dx / len * 72, dy: dy / len * 72)
                play(.dodge)
            }
        case .swoop:
            enemies[i].timer -= dt
            let leadX = px + player.vel.dx * 0.10
            let leadY = py - 4 + player.vel.dy * 0.06
            var dirX = leadX - enemies[i].pos.x, dirY = leadY - enemies[i].pos.y
            let len = max(0.001, hypot(dirX, dirY))
            dirX /= len; dirY /= len
            enemies[i].vel.dx += dirX * 320 * d
            enemies[i].vel.dy += dirY * 320 * d
            let speed = hypot(enemies[i].vel.dx, enemies[i].vel.dy)
            let cap: CGFloat = 94
            if speed > cap {
                enemies[i].vel.dx *= cap / speed
                enemies[i].vel.dy *= cap / speed
            }
            enemies[i].facing = enemies[i].vel.dx >= 0 ? 1 : -1
            integrateBat(index: i, dt: dt)
            if enemies[i].timer <= 0 {
                enemies[i].state = .retreat
                enemies[i].stateTime = 0
            }
        case .retreat:
            let hx = enemies[i].home.x - enemies[i].pos.x
            let hy = enemies[i].home.y - enemies[i].pos.y
            let len = max(0.001, hypot(hx, hy))
            let targetVX = hx / len * 78, targetVY = hy / len * 78
            enemies[i].vel.dx += (targetVX - enemies[i].vel.dx) * min(1, 6.0 * d)
            enemies[i].vel.dy += (targetVY - enemies[i].vel.dy) * min(1, 6.0 * d)
            enemies[i].facing = enemies[i].vel.dx >= 0 ? 1 : -1
            integrateBat(index: i, dt: dt)
            if hypot(enemies[i].pos.x - enemies[i].home.x, enemies[i].pos.y - enemies[i].home.y) < 9 || enemies[i].stateTime > 3.2 {
                enemies[i].state = .hover
                enemies[i].stateTime = 0
                enemies[i].cooldown = 1.35
            }
        default:
            break
        }
    }

    private func resolveEnemyContact(index i: Int) {
        guard enemies[i].contactCooldown <= 0, !player.dead else { return }
        let e = enemies[i]
        let eb = enemyBodyBox(e).insetBy(dx: 1, dy: 1)
        let pb = player.box.insetBy(dx: 2, dy: 2)
        guard eb.intersects(pb) else { return }
        let sourceX = e.pos.x
        let sourceY = e.pos.y - (e.kind == .bat ? 0 : 8)
        let outcome = resolvePlayerHit(amount: 1, sourceX: sourceX, sourceY: sourceY, blockable: true, heavy: false)
        switch outcome {
        case .blocked:
            enemies[i].contactCooldown = 0.65
            let dir: CGFloat = e.pos.x >= player.pos.x ? 1 : -1
            switch e.kind {
            case .bat:
                enemies[i].vel.dx = dir * 120
                enemies[i].vel.dy = -40
                enemies[i].state = .retreat
                enemies[i].timer = 0
                enemies[i].stateTime = 0
            case .husk:
                if enemies[i].state != .hurt {
                    enemies[i].state = .recover
                    enemies[i].timer = 0.5
                    enemies[i].stateTime = 0
                    enemies[i].vel.dx = dir * 95
                }
            case .sentinel:
                break
            }
        case .damaged:
            enemies[i].contactCooldown = 0.75
        default:
            enemies[i].contactCooldown = 0.25
        }
    }

    private func damageEnemy(at i: Int, amount: Int, fromX: CGFloat) {
        guard enemies.indices.contains(i) else { return }
        let e = enemies[i]
        guard e.state != .dead, !e.isGone else { return }
        enemies[i].hp = max(0, e.hp - amount)
        enemies[i].flash = 0.13
        enemies[i].contactCooldown = max(enemies[i].contactCooldown, 0.25)
        let dir: CGFloat = e.pos.x >= fromX ? 1 : -1
        let hitPoint = CGPoint(x: e.pos.x - dir * 2, y: e.pos.y - (e.kind == .bat ? 0 : 11))
        let colors: [Pixel] = e.kind == .bat ? [rgb(0xFFD36A), rgb(0xFF7A3C), rgb(0xFFFFFF)] : [rgb(0xFFFFFF), rgb(0xFFC56A), rgb(0xFF7A5A)]
        spawnBurst(at: hitPoint, count: 9, colors: colors, speed: 35...130, life: 0.16...0.36, size: 1...2, gravity: 140, kind: .spark)

        if enemies[i].hp <= 0 {
            enemies[i].state = .dead
            enemies[i].stateTime = 0
            enemies[i].deadTimer = 0.42
            if e.kind == .bat { enemies[i].vel = CGVector(dx: dir * 90, dy: -50) }
            stats.kills += 1
            spawnBurst(at: CGPoint(x: e.pos.x, y: e.pos.y - 8), count: 22,
                       colors: [rgb(0xFFE08A), rgb(0xFF8A3C), rgb(0xB33A3A), rgb(0xFFFFFF), rgb(0x4A3552)],
                       speed: 25...120, life: 0.35...0.8, size: 1...3, gravity: 110, kind: .ember)
            addShake(2.6, duration: 0.18)
            play(.hit)
            return
        }

        switch e.kind {
        case .husk:
            enemies[i].state = .hurt
            enemies[i].stateTime = 0
            enemies[i].timer = 0.22
            enemies[i].vel.dx = dir * 125
            enemies[i].vel.dy = -65
            enemies[i].facing = dir > 0 ? -1 : 1
        case .bat:
            enemies[i].state = .hurt
            enemies[i].stateTime = 0
            enemies[i].timer = 0.22
            enemies[i].vel.dx = dir * 150
            enemies[i].vel.dy = -28
        case .sentinel:
            enemies[i].state = .hurt
            enemies[i].stateTime = 0
            enemies[i].timer = 0.25
            enemies[i].vel.dx = 0
        }
        play(.hit)
    }

    // MARK: Boss logic

    private func updateDyingBoss(dt: Double) {
        boss.timer -= dt
        boss.animTime += dt
        boss.stateTime += dt
        if boss.flash > 0 { boss.flash = max(0, boss.flash - dt) }
        boss.deathFxTimer -= dt
        if boss.deathFxTimer <= 0 {
            boss.deathFxTimer = 0.055
            let p = CGPoint(x: boss.pos.x + CGFloat(rng.range(-13, 13)), y: boss.pos.y - CGFloat(rng.range(8, 50)))
            spawnBurst(at: p, count: 3, colors: [rgb(0xFFE08A), rgb(0xFF7A2E), rgb(0xFFF6D0), rgb(0xC4453C)], speed: 12...75, life: 0.4...1.0, size: 1...3, gravity: -45, kind: .ember)
            addShake(CGFloat(rng.range(2.0, 5.0)), duration: 0.16)
        }
        if boss.timer <= 0 {
            finishRun()
        }
    }

    private func finishRun() {
        guard screen != .ending else { return }
        boss.state = .dead
        boss.alive = false
        bossDefeated = true
        stats.time = runTime
        endingTimer = 0
        screen = .ending
        play(.bossDeath)
    }

    private func bossMoveX(speed: CGFloat, dt: Double) {
        let dir: CGFloat = player.pos.x < boss.pos.x ? -1 : 1
        boss.pos.x += dir * speed * CGFloat(dt)
        boss.pos.x = boss.pos.x.clamped(arenaMinX, arenaMaxX)
    }

    private func chooseBossMove() {
        let dist = abs(player.pos.x - boss.pos.x)
        var options: [BossMove] = []
        if dist < 98 {
            options.append(.cleave)
            if boss.phase == 2 { options.append(.cleave) }
        }
        if dist > 54 {
            options.append(.dash)
            options.append(.leap)
        }
        options.append(.volley)
        if boss.phase == 2 { options.append(.dash) }
        if options.count > 2, let last = boss.lastMove, options.contains(last) {
            // Reduce immediate repeats so the fight keeps moving.
            if let idx = options.firstIndex(of: last) { options.remove(at: idx) }
        }
        if options.isEmpty { options = [.volley] }
        let move = options[rng.int(0, options.count - 1)]
        boss.lastMove = move
        boss.swingHitPlayer = false
        boss.stateTime = 0
        boss.sweepSoundPlayed = false
        boss.facing = player.pos.x < boss.pos.x ? -1 : 1
        switch move {
        case .cleave:
            boss.state = .cleaveWindup
            boss.timer = boss.phase == 2 ? 0.40 : 0.52
            boss.comboLeft = boss.phase == 2 ? 1 : 0
            play(.bossCast)
        case .dash:
            boss.state = .dashWindup
            boss.timer = boss.phase == 2 ? 0.34 : 0.46
            play(.bossCast)
        case .leap:
            boss.state = .leapCrouch
            boss.timer = boss.phase == 2 ? 0.28 : 0.36
            play(.bossCast)
        case .volley:
            boss.state = .volleyWindup
            boss.timer = boss.phase == 2 ? 0.42 : 0.52
            play(.bossCast)
        }
    }

    private func afterBossAttack() {
        boss.state = .idle
        boss.stateTime = 0
        boss.idleCooldown = boss.phase == 2 ? rng.range(0.24, 0.48) : rng.range(0.46, 0.80)
        boss.vel = .zero
    }

    private func startPhaseShift() {
        boss.pendingPhaseShift = false
        boss.phase = 1
        boss.state = .phaseShift
        boss.timer = 1.05
        boss.stateTime = 0
        boss.vel = .zero
        boss.swingHitPlayer = true
        boss.contactCooldown = 99
        // Burn away hostile bolts so the transition is always fair.
        var kept: [Projectile] = []
        for pr in projectiles {
            if pr.friendly { kept.append(pr) } else { spawnPuff(at: pr.pos, color: rgb(0xFF8A4A)) }
        }
        projectiles = kept
        addShake(8, duration: 0.55)
        spawnBurst(at: CGPoint(x: boss.pos.x, y: boss.pos.y - 26), count: 40, colors: [rgb(0xFF6B35), rgb(0xFFE08A), rgb(0xB33A6A), rgb(0xFFFFFF)], speed: 35...160, life: 0.4...1.0, size: 1...3, gravity: 30, kind: .ember)
        showToast("THE CROWN BLAZES WITH OLD FIRE!", duration: 2.6)
        play(.bossRoar)
    }

    private func fireBossVolley() {
        let origin = CGPoint(x: boss.pos.x + CGFloat(boss.facing) * 10, y: boss.pos.y - 34)
        let target = player.center
        let base = atan2(Double(target.y - origin.y), Double(target.x - origin.x))
        let count = boss.phase == 2 ? 5 : 3
        let spread = boss.phase == 2 ? 0.44 : 0.24
        let speed = boss.phase == 2 ? 142.0 : 124.0
        for j in 0..<count {
            let t = count == 1 ? 0.0 : Double(j) / Double(count - 1) - 0.5
            let ang = base + t * 2 * spread
            let v = CGVector(dx: CGFloat(cos(ang) * speed), dy: CGFloat(sin(ang) * speed))
            projectiles.append(Projectile(pos: origin, vel: v, radius: 4, friendly: false, kind: .ember, damage: 1, reflectable: true, life: 4.2))
        }
        spawnBurst(at: origin, count: 12, colors: [rgb(0xFFD36A), rgb(0xFF7A2E), rgb(0xFFFFFF)], speed: 30...100, life: 0.15...0.4, size: 1...2, gravity: 0, kind: .ember)
        addShake(2.5, duration: 0.2)
    }

    private func onBossLand() {
        let bx = boss.pos.x
        addShake(8, duration: 0.38)
        let ground = CGPoint(x: bx, y: arenaFloorY - 4)
        spawnBurst(at: ground, count: 24, colors: [rgb(0xFFB06A), rgb(0x8E6A7A), rgb(0xFFE08A), rgb(0x4A3552)], speed: 35...160, life: 0.25...0.6, size: 1...3, gravity: 260, kind: .dust)
        let speed: CGFloat = boss.phase == 2 ? 198 : 158
        projectiles.append(Projectile(pos: CGPoint(x: bx - 16, y: arenaFloorY - 9), vel: CGVector(dx: -speed, dy: 0), radius: 7, friendly: false, kind: .shockwave, damage: 1, reflectable: false, life: 2.4))
        projectiles.append(Projectile(pos: CGPoint(x: bx + 16, y: arenaFloorY - 9), vel: CGVector(dx: speed, dy: 0), radius: 7, friendly: false, kind: .shockwave, damage: 1, reflectable: false, life: 2.4))
        hitstop = max(hitstop, 0.05)
        play(.bossSlam)
    }

    private func updateBoss(dt: Double) {
        let d = CGFloat(dt)
        boss.animTime += dt
        if boss.flash > 0 { boss.flash = max(0, boss.flash - dt) }
        if boss.invuln > 0 { boss.invuln = max(0, boss.invuln - dt) }
        if boss.contactCooldown > 0 && boss.contactCooldown < 90 { boss.contactCooldown = max(0, boss.contactCooldown - dt) }

        if boss.state == .dormant || boss.state == .dead || boss.state == .dying || !boss.active {
            return
        }

        let px = player.pos.x
        boss.stateTime += dt
        boss.timer -= dt

        switch boss.state {
        case .intro:
            if boss.timer <= 0 {
                boss.state = .idle
                boss.stateTime = 0
                boss.idleCooldown = 0.45
                boss.contactCooldown = 0.2
                boss.facing = px < boss.pos.x ? -1 : 1
            }
        case .phaseShift:
            if boss.timer <= 0 {
                boss.phase = 2
                boss.contactCooldown = 0.3
                afterBossAttack()
                boss.idleCooldown = 0.25
                spawnBurst(at: CGPoint(x: boss.pos.x, y: boss.pos.y - 26), count: 30, colors: [rgb(0xFF6B35), rgb(0xFFE08A), rgb(0xFFFFFF)], speed: 30...140, life: 0.3...0.8, size: 1...3, gravity: 20, kind: .ember)
                addShake(5, duration: 0.3)
            }
        case .idle:
            if boss.timer <= 0 && boss.idleCooldown > 0 {
                boss.idleCooldown = 0
            }
            if boss.idleCooldown > 0 {
                boss.facing = px < boss.pos.x ? -1 : 1
                boss.idleCooldown -= dt
                let dist = abs(px - boss.pos.x)
                if dist > 78 {
                    bossMoveX(speed: boss.phase == 2 ? 60 : 42, dt: dt)
                }
                if boss.idleCooldown <= 0 {
                    boss.idleCooldown = 0
                    chooseBossMove()
                }
            } else {
                chooseBossMove()
            }
        case .cleaveWindup:
            if boss.timer <= 0 {
                boss.state = .cleaveActive
                boss.stateTime = 0
                boss.timer = boss.phase == 2 ? 0.17 : 0.19
                boss.swingHitPlayer = false
                boss.sweepSoundPlayed = false
                addShake(2.2, duration: 0.15)
            }
        case .cleaveActive:
            if !boss.sweepSoundPlayed {
                boss.sweepSoundPlayed = true
                play(.attack)
            }
            if !boss.swingHitPlayer {
                let hb = bossCleaveHitbox()
                if hb.intersects(player.box.insetBy(dx: -1, dy: -1)) {
                    boss.swingHitPlayer = true
                    _ = resolvePlayerHit(amount: 1, sourceX: boss.pos.x + CGFloat(boss.facing) * 38, sourceY: boss.pos.y - 22, blockable: true, heavy: true)
                }
            }
            if boss.timer <= 0 {
                if boss.phase == 2 && boss.comboLeft > 0 {
                    boss.comboLeft -= 1
                    boss.state = .cleaveWindup
                    boss.stateTime = 0
                    boss.timer = 0.26
                    boss.facing = px < boss.pos.x ? -1 : 1
                    boss.swingHitPlayer = false
                    boss.sweepSoundPlayed = false
                } else {
                    boss.state = .cleaveRecover
                    boss.stateTime = 0
                    boss.timer = boss.phase == 2 ? 0.46 : 0.64
                }
            }
        case .cleaveRecover:
            if boss.timer <= 0 { afterBossAttack() }
        case .dashWindup:
            if boss.timer <= 0 {
                boss.state = .dashActive
                boss.stateTime = 0
                boss.timer = 0.5
                boss.swingHitPlayer = false
                boss.sweepSoundPlayed = false
            }
        case .dashActive:
            let speed: CGFloat = boss.phase == 2 ? 440 : 365
            if !boss.sweepSoundPlayed {
                boss.sweepSoundPlayed = true
                play(.dodge)
            }
            boss.pos.x += CGFloat(boss.facing) * speed * d
            // Dash dust trail.
            if rng.chance(0.55) {
                spawnBurst(at: CGPoint(x: boss.pos.x - CGFloat(boss.facing) * 8, y: arenaFloorY - 2), count: 1, colors: [rgb(0x8A6A7A), rgb(0x5A4355)], speed: 8...30, life: 0.18...0.32, size: 1...2, gravity: -20, kind: .dust)
            }
            var hitBoundary = false
            if boss.pos.x <= arenaMinX + 12 { boss.pos.x = arenaMinX + 12; hitBoundary = true }
            if boss.pos.x >= arenaMaxX - 12 { boss.pos.x = arenaMaxX - 12; hitBoundary = true }

            if !boss.swingHitPlayer && bossDashHitbox().intersects(player.box.insetBy(dx: -1, dy: -1)) {
                boss.swingHitPlayer = true
                let result = resolvePlayerHit(amount: 1, sourceX: boss.pos.x + CGFloat(boss.facing) * 24, sourceY: boss.pos.y - 22, blockable: true, heavy: true)
                if result == .blocked {
                    // A raised shield stops the charge dead in its tracks.
                    boss.vel = .zero
                    boss.state = .dashRecover
                    boss.stateTime = 0
                    boss.timer = 0.98
                    addShake(6, duration: 0.32)
                    showToast("REBOUND! THE KING STAGGERS", duration: 1.8)
                    play(.guardBreak)
                    spawnBurst(at: CGPoint(x: boss.pos.x + CGFloat(boss.facing) * 26, y: boss.pos.y - 24), count: 20, colors: [rgb(0xFFFFFF), rgb(0x8DF4FF), rgb(0xFFE08A), rgb(0xFF8A5A)], speed: 35...140, life: 0.25...0.55, size: 1...3, gravity: 160, kind: .spark)
                    break
                }
            }
            if hitBoundary {
                boss.state = .dashRecover
                boss.stateTime = 0
                boss.timer = boss.phase == 2 ? 0.56 : 0.7
                addShake(4, duration: 0.25)
                spawnBurst(at: CGPoint(x: boss.pos.x + CGFloat(boss.facing) * 12, y: arenaFloorY - 14), count: 12, colors: [rgb(0x8A6A7A), rgb(0xB99AA0), rgb(0x4A3552)], speed: 25...95, life: 0.25...0.5, size: 1...3, gravity: 200, kind: .debris)
            } else if boss.timer <= 0 {
                boss.state = .dashRecover
                boss.stateTime = 0
                boss.timer = boss.phase == 2 ? 0.42 : 0.56
            }
        case .dashRecover:
            if boss.timer <= 0 { afterBossAttack() }
        case .leapCrouch:
            if boss.timer <= 0 {
                let target = px.clamped(arenaMinX + 18, arenaMaxX - 18)
                boss.leapTargetX = target
                let T: CGFloat = boss.phase == 2 ? 0.72 : 0.80
                let g: CGFloat = 1100
                let y0 = boss.pos.y
                boss.vel.dy = (arenaFloorY - y0 - 0.5 * g * T * T) / T
                boss.vel.dx = (target - boss.pos.x) / T
                boss.state = .leapAir
                boss.stateTime = 0
                boss.timer = 1.4
                boss.swingHitPlayer = false
                spawnBurst(at: CGPoint(x: boss.pos.x, y: arenaFloorY - 2), count: 12, colors: [rgb(0x8A6A7A), rgb(0x5A4355), rgb(0xFFB06A)], speed: 25...90, life: 0.2...0.45, size: 1...3, gravity: 80, kind: .dust)
                play(.jump)
            }
        case .leapAir:
            boss.vel.dy += 1100 * d
            boss.pos.x += boss.vel.dx * d
            boss.pos.y += boss.vel.dy * d
            boss.pos.x = boss.pos.x.clamped(arenaMinX + 12, arenaMaxX - 12)
            // Airborne body check (once per leap).
            if !boss.swingHitPlayer && boss.vel.dy > -80 && boss.box.insetBy(dx: 1, dy: 1).intersects(player.box.insetBy(dx: 1, dy: 1)) {
                boss.swingHitPlayer = true
                _ = resolvePlayerHit(amount: 1, sourceX: boss.pos.x, sourceY: boss.pos.y - 20, blockable: true, heavy: true)
            }
            if boss.pos.y >= arenaFloorY && boss.vel.dy > 0 {
                boss.pos.y = arenaFloorY
                boss.vel = .zero
                boss.state = .leapRecover
                boss.stateTime = 0
                boss.timer = boss.phase == 2 ? 0.58 : 0.82
                boss.swingHitPlayer = false
                onBossLand()
            }
        case .leapRecover:
            if boss.timer <= 0 { afterBossAttack() }
        case .volleyWindup:
            if boss.timer <= 0 {
                fireBossVolley()
                boss.state = .volleyRecover
                boss.stateTime = 0
                boss.timer = boss.phase == 2 ? 0.48 : 0.62
                play(.bossCast)
            }
        case .volleyRecover:
            if boss.timer <= 0 { afterBossAttack() }
        default:
            break
        }

        // Phase 2 transition once grounded after a mid-air threshold hit.
        if boss.pendingPhaseShift && boss.state != .leapAir && boss.state != .dying && boss.state != .dead {
            startPhaseShift()
        }

        // Body contact damage.
        if bossContactDamaging() && boss.contactCooldown <= 0 && !player.dead {
            if boss.box.insetBy(dx: 2, dy: 2).intersects(player.box.insetBy(dx: 2, dy: 2)) {
                let outcome = resolvePlayerHit(amount: 1, sourceX: boss.pos.x, sourceY: boss.pos.y - 20, blockable: true, heavy: true)
                switch outcome {
                case .blocked: boss.contactCooldown = 0.65
                case .damaged: boss.contactCooldown = 0.8
                default: boss.contactCooldown = 0.2
                }
            }
        }
        boss.hpChip += (CGFloat(boss.hp) - boss.hpChip) * min(1, 4.0 * d)
    }

    private func bossContactDamaging() -> Bool {
        guard boss.alive, boss.active else { return false }
        switch boss.state {
        case .idle, .dashActive, .leapAir, .dashWindup: return true
        default: return false
        }
    }

    private func bossCleaveHitbox() -> CGRect {
        let near = boss.pos.x + CGFloat(boss.facing) * 14
        let far = boss.pos.x + CGFloat(boss.facing) * 84
        let minX = min(near, far) - 12
        let maxX = max(near, far) + 12
        return CGRect(x: minX, y: boss.pos.y - 66, width: maxX - minX, height: 68)
    }

    private func bossDashHitbox() -> CGRect {
        let x0 = boss.pos.x + CGFloat(boss.facing) * 6
        let x1 = boss.pos.x + CGFloat(boss.facing) * 48
        return CGRect(x: min(x0, x1), y: boss.pos.y - 48, width: abs(x1 - x0), height: 48)
    }

    private func damageBoss(amount: Int, reflected: Bool) {
        guard boss.canBeHit() else { return }
        boss.hp = max(0, boss.hp - amount)
        boss.flash = 0.14
        boss.invuln = reflected ? 0.16 : 0.08
        let colors: [Pixel] = reflected ? [rgb(0x8DF4FF), rgb(0xFFE08A), rgb(0xFFFFFF), rgb(0x9C62FF)] : [rgb(0xFFFFFF), rgb(0xFFD36A), rgb(0xFF7A4A)]
        let point = CGPoint(x: boss.pos.x + CGFloat(rng.range(-8, 8)), y: boss.pos.y - CGFloat(rng.range(14, 40)))
        spawnBurst(at: point, count: reflected ? 18 : 12, colors: colors, speed: 35...150, life: 0.2...0.5, size: 1...3, gravity: 120, kind: .spark)
        addShake(reflected ? 5 : 2.8, duration: 0.2)
        hitstop = max(hitstop, reflected ? 0.06 : 0.04)
        play(reflected ? .reflect : .bossHit)

        if boss.hp <= 0 {
            startBossDeath()
            return
        }
        if boss.phase == 1 && boss.hp <= boss.maxHp / 2 {
            if boss.state == .leapAir {
                boss.pendingPhaseShift = true
            } else {
                startPhaseShift()
            }
        }
    }

    func debugKillBoss() {
        startBossDeath()
    }

    func debugDamageBoss(_ amount: Int, reflected: Bool = false) {
        boss.invuln = 0
        damageBoss(amount: amount, reflected: reflected)
    }

    func debugKillPlayerForTest() {
        player.iFrames = 0
        player.hp = 1
        _ = resolvePlayerHit(amount: 5, sourceX: player.pos.x + 20, sourceY: player.pos.y - 10, blockable: false, heavy: true)
    }

    private func startBossDeath() {
        boss.hp = 0
        boss.alive = false
        boss.active = true
        boss.state = .dying
        boss.timer = 2.15
        boss.stateTime = 0
        boss.deathFxTimer = 0
        boss.vel = .zero
        boss.pos.y = arenaFloorY
        addShake(9, duration: 0.6)
        hitstop = 0.14
        player.iFrames = max(player.iFrames, 4.0)
        var kept: [Projectile] = []
        for pr in projectiles {
            if pr.friendly { kept.append(pr) } else { spawnPuff(at: pr.pos, color: rgb(0xFF8A4A)) }
        }
        projectiles = kept
        play(.bossDeath)
    }

    // MARK: Projectiles

    private func nearestReflectTarget(from point: CGPoint) -> CGPoint? {
        if boss.active && boss.alive {
            return boss.center
        }
        var best: CGPoint? = nil
        var bestD = CGFloat.greatestFiniteMagnitude
        for e in enemies where e.state != .dead && !e.isGone {
            let p = e.kind == .bat ? e.pos : CGPoint(x: e.pos.x, y: e.pos.y - 10)
            let dist = hypot(p.x - point.x, p.y - point.y)
            if dist < bestD { bestD = dist; best = p }
        }
        return best
    }

    private func updateProjectiles(dt: Double) {
        let d = CGFloat(dt)
        var i = 0
        while i < projectiles.count {
            var pr = projectiles[i]
            pr.age += dt
            pr.life -= dt
            pr.anim += dt
            var remove = pr.life <= 0

            if pr.kind == .shockwave {
                pr.pos.x += pr.vel.dx * d
                if pr.age > 0.04 {
                    let ahead = pr.pos.x + (pr.vel.dx > 0 ? 9 : -9)
                    if map.isSolidAtWorld(ahead, pr.pos.y) {
                        remove = true
                        spawnBurst(at: pr.pos, count: 7, colors: [rgb(0xFF9B4A), rgb(0xFFE08A), rgb(0x6A3A55)], speed: 20...80, life: 0.2...0.45, size: 1...2, gravity: 80, kind: .spark)
                    }
                }
            } else {
                pr.pos.x += pr.vel.dx * d
                pr.pos.y += pr.vel.dy * d
                let c = Int(floor(pr.pos.x / LevelMap.tile)), r = Int(floor(pr.pos.y / LevelMap.tile))
                if map.isSolid(col: c, row: r) {
                    remove = true
                    spawnBurst(at: pr.pos, count: 6, colors: pr.friendly ? [rgb(0x8DF4FF), rgb(0xFFE08A), rgb(0xFFFFFF)] : [rgb(0xFF9B4A), rgb(0xFFE08A), rgb(0xFF6B4A)], speed: 20...75, life: 0.15...0.35, size: 1...2, gravity: 80, kind: .spark)
                }
            }

            if !remove {
                var hitRect: CGRect
                if pr.kind == .shockwave {
                    hitRect = CGRect(x: pr.pos.x - 8, y: arenaFloorY - 24, width: 16, height: 24)
                } else {
                    let r = pr.radius + 2
                    hitRect = CGRect(x: pr.pos.x - r, y: pr.pos.y - r, width: r * 2, height: r * 2)
                }

                if !pr.friendly {
                    if hitRect.intersects(player.box.insetBy(dx: -1, dy: -1)) && !player.dead {
                        let sourceX: CGFloat
                        if pr.kind == .shockwave {
                            sourceX = pr.pos.x
                        } else {
                            sourceX = pr.pos.x - pr.vel.dx * 0.08
                        }
                        let outcome = resolvePlayerHit(amount: pr.damage, sourceX: sourceX, sourceY: pr.pos.y,
                                                       blockable: true, heavy: true, isProjectile: pr.kind != .shockwave)
                        switch outcome {
                        case .blocked:
                            if player.shieldUpgraded && pr.reflectable {
                                // Reflect! Aim the projectile back at whoever sent it.
                                pr.friendly = true
                                pr.damage = 2
                                pr.life = 3.2
                                pr.age = 0
                                let speed: CGFloat = 196
                                if let target = nearestReflectTarget(from: pr.pos) {
                                    let dx = target.x - pr.pos.x, dy = target.y - pr.pos.y
                                    let len = max(0.001, hypot(dx, dy))
                                    pr.vel = CGVector(dx: dx / len * speed, dy: dy / len * speed)
                                } else {
                                    pr.vel = CGVector(dx: CGFloat(player.facing) * speed, dy: -24)
                                }
                                pr.radius += 1
                                spawnBurst(at: pr.pos, count: 14, colors: [rgb(0x8DF4FF), rgb(0xFFE9A8), rgb(0xFFFFFF)], speed: 30...120, life: 0.2...0.45, size: 1...2, gravity: 0, kind: .spark)
                                addShake(2.5, duration: 0.18)
                                play(.reflect)
                                // Let the reflected shot leave the shield before it can hit again.
                                pr.pos.x += CGFloat(player.facing) * 8
                            } else {
                                remove = true
                                spawnBurst(at: pr.pos, count: 10, colors: [rgb(0xFFE9A8), rgb(0xFFB06A), rgb(0xFFFFFF)], speed: 25...90, life: 0.15...0.35, size: 1...2, gravity: 160, kind: .spark)
                            }
                        case .damaged:
                            remove = true
                        default:
                            break
                        }
                    }
                } else {
                    // Friendly (reflected) shots damage enemies and the boss.
                    var didHit = false
                    for ei in enemies.indices where !enemies[ei].isGone && enemies[ei].state != .dead {
                        if hitRect.intersects(enemyBodyBox(enemies[ei])) {
                            damageEnemy(at: ei, amount: pr.damage, fromX: pr.pos.x - pr.vel.dx * 0.05)
                            didHit = true
                            break
                        }
                    }
                    if !didHit && boss.canBeHit() && hitRect.intersects(boss.box.insetBy(dx: 1, dy: 1)) {
                        damageBoss(amount: pr.damage, reflected: true)
                        didHit = true
                    }
                    if didHit {
                        remove = true
                        spawnBurst(at: pr.pos, count: 12, colors: [rgb(0x8DF4FF), rgb(0xFFE08A), rgb(0xFFFFFF)], speed: 30...120, life: 0.2...0.45, size: 1...2, gravity: 60, kind: .spark)
                    }
                }
            }

            if remove {
                projectiles.remove(at: i)
            } else {
                projectiles[i] = pr
                i += 1
            }
        }
    }

    // MARK: Particles

    func addParticle(_ p: Particle) {
        if particles.count > 650 { particles.removeFirst(particles.count - 650) }
        particles.append(p)
    }

    func spawnBurst(at point: CGPoint, count: Int, colors: [Pixel], speed: ClosedRange<CGFloat>, life: ClosedRange<Double>, size: ClosedRange<Int>, gravity: CGFloat, kind: ParticleKind) {
        guard !colors.isEmpty else { return }
        for _ in 0..<count {
            let ang = rng.range(0, Double.pi * 2)
            let sp = CGFloat(rng.range(Double(speed.lowerBound), Double(speed.upperBound)))
            let lf = rng.range(life.lowerBound, life.upperBound)
            let color = colors[rng.int(0, colors.count - 1)]
            let sz = CGFloat(rng.int(size.lowerBound, size.upperBound))
            addParticle(Particle(x: point.x, y: point.y, vx: cos(CGFloat(ang)) * sp, vy: sin(CGFloat(ang)) * sp,
                                 life: lf, maxLife: lf, color: color, size: sz, gravity: gravity, drag: 1.4, kind: kind))
        }
    }

    func spawnDust(at point: CGPoint, count: Int, dir: Int) {
        for _ in 0..<count {
            let life = rng.range(0.22, 0.42)
            let vx = CGFloat(dir) * CGFloat(rng.range(10, 32)) + CGFloat(rng.range(-10, 10))
            addParticle(Particle(x: point.x + CGFloat(rng.range(-4, 4)), y: point.y - 1, vx: vx, vy: CGFloat(rng.range(-26, -8)),
                                 life: life, maxLife: life, color: rgb(0x9A90B5), size: CGFloat(rng.int(1, 2)), gravity: -10, drag: 3.0, kind: .dust))
        }
    }

    private func spawnPuff(at point: CGPoint, color: Pixel) {
        spawnBurst(at: point, count: 6, colors: [color, rgb(0xFFFFFF)], speed: 15...55, life: 0.15...0.32, size: 1...2, gravity: 0, kind: .spark)
    }

    private func spawnClang(at point: CGPoint, color: Pixel) {
        spawnBurst(at: point, count: 12, colors: [color, rgb(0xFFFFFF), rgb(0xFFD3A0)], speed: 35...125, life: 0.15...0.34, size: 1...2, gravity: 180, kind: .spark)
        hitstop = max(hitstop, 0.025)
    }

    private func updateParticles(dt: Double) {
        let d = CGFloat(dt)
        var i = 0
        while i < particles.count {
            particles[i].life -= dt
            if particles[i].life <= 0 {
                particles.remove(at: i)
                continue
            }
            particles[i].vy += particles[i].gravity * d
            let drag = CGFloat(exp(-Double(particles[i].drag) * dt))
            particles[i].vx *= drag
            particles[i].vy *= particles[i].kind == .spark || particles[i].kind == .debris ? 1.0 : drag
            particles[i].x += particles[i].vx * d
            particles[i].y += particles[i].vy * d
            i += 1
        }
    }
}

// MARK: - Small helpers used above

private extension Player {
    mutating func flashDecay(dt: Double) {
        // (reserved for future hit-flash effects)
    }
}

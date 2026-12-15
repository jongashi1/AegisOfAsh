// Aegis of Ash — core game logic: setup, step loop, player, pickups, checkpoints, damage.
#pragma once
// Included at the end of game.hpp.

inline Game::Game() { initSetup(); }

inline Projectile Game::makeProjectile(Point pos, Vec vel, double radius, bool friendly, ProjectileKind kind,
                                       int damage, bool reflectable, double life) const {
    Projectile p;
    p.pos = pos; p.vel = vel; p.radius = radius; p.friendly = friendly; p.kind = kind;
    p.damage = damage; p.reflectable = reflectable; p.life = life;
    return p;
}

inline void Game::initSetup() {
    checkpoints = {
        Checkpoint{3.5 * 16, 480, 4.6 * 16, "ASHEN GATE"},
        Checkpoint{28.5 * 16, 640, 29.6 * 16, "CATACOMBS"},
        Checkpoint{52.5 * 16, 480, 53.4 * 16, "RAMPARTS"},
        Checkpoint{74.5 * 16, 480, 75.4 * 16, "KING'S APPROACH"},
    };
    auto sp = [](EnemyKind k, double x, double y, double mn, double mx, int face) {
        EnemySpawn s; s.kind = k; s.x = x; s.y = y; s.minX = mn; s.maxX = mx; s.facing = face; return s;
    };
    enemySpawns = {
        sp(EnemyKind::husk, 12.5 * 16, 480, 6.0 * 16, 20.5 * 16, -1),
        sp(EnemyKind::husk, 31.0 * 16, 480, 27.5 * 16, 34.5 * 16, -1),
        sp(EnemyKind::bat, 32.0 * 16, 576, 29.0 * 16, 35.0 * 16, -1),
        sp(EnemyKind::bat, 43.5 * 16, 560, 39.5 * 16, 46.0 * 16, -1),
        sp(EnemyKind::husk, 42.5 * 16, 640, 40.0 * 16, 45.5 * 16, -1),
        sp(EnemyKind::husk, 40.5 * 16, 480, 38.5 * 16, 43.0 * 16, -1),
        sp(EnemyKind::sentinel, 47.5 * 16, 480, 47.5 * 16, 47.5 * 16, -1),
        sp(EnemyKind::bat, 62.5 * 16, 585, 58.0 * 16, 65.5 * 16, -1),
        sp(EnemyKind::sentinel, 64.0 * 16, 640, 64.0 * 16, 64.0 * 16, -1),
        sp(EnemyKind::bat, 70.5 * 16, 550, 66.5 * 16, 74.0 * 16, -1),
        sp(EnemyKind::sentinel, 67.0 * 16, 480, 67.0 * 16, 67.0 * 16, -1),
        sp(EnemyKind::husk, 71.5 * 16, 480, 68.5 * 16, 73.0 * 16, -1),
    };
    items = {
        WorldItem{ItemKind::sword, 792, 590, false},
        WorldItem{ItemKind::shield, 1232, 604, false},
    };
    motes = {
        EmberMote{9.5 * 16, 371, false},
        EmberMote{43.0 * 16, 531, false},
        EmberMote{72.0 * 16, 563, false},
    };
    resetNewRun();
    screen = ScreenState::title;
    resetTitleScene();
}

inline void Game::buildEnemies() {
    nextEnemyId = 1;
    enemies.clear();
    for (const EnemySpawn &sp : enemySpawns) {
        Enemy e;
        e.id = nextEnemyId++;
        e.kind = sp.kind;
        e.home = {sp.x, sp.y};
        e.patrolMinX = sp.minX; e.patrolMaxX = sp.maxX;
        e.pos = {sp.x, sp.y};
        e.facing = sp.facing;
        if (sp.kind == EnemyKind::husk) {
            e.phase = double(e.id) * 0.7; e.w = 11; e.h = 18; e.hp = 3; e.maxHp = 3; e.state = EnemyState::patrol;
        } else if (sp.kind == EnemyKind::sentinel) {
            e.phase = double(e.id) * 0.7; e.w = 12; e.h = 22; e.hp = 4; e.maxHp = 4; e.state = EnemyState::patrol;
        } else {
            e.phase = double(e.id) * 1.3; e.w = 10; e.h = 8; e.hp = 2; e.maxHp = 2; e.state = EnemyState::hover;
        }
        enemies.push_back(e);
    }
}

inline void Game::resetBoss() {
    boss = Boss();
    boss.pos = {1600, arenaFloorY};
    boss.hpChip = double(boss.maxHp);
}

inline void Game::resetNewRun() {
    map = LevelMap();
    particles.clear();
    projectiles.clear();
    hitstop = 0; shakeTime = 0; shakeOffset = {0, 0};
    bossDefeated = false; wardBroken = false;
    stats = RunStats();
    runTime = 0; endingTimer = 0; respawnIndex = 0;
    for (auto &it : items) it.collected = false;
    for (auto &m : motes) m.collected = false;
    lastZone = std::nullopt;
    bgZone = Zone::gatehouse;
    zoneBannerTimer = 0; bigBannerTimer = 0; toastTimer = 0;
    checkpointPrompt = std::nullopt; checkpointPromptIndex = -1;
    hintCooldown = 0; wardHintCooldown = 0; wallHintCooldown = 0;
    fadeIn = 0.0;
    resetBoss();
    buildEnemies();
    player = Player();
    const Checkpoint &cp = checkpoints[0];
    player.pos = {cp.respawnX, cp.floorY};
    player.facing = 1;
    camera = {clampCameraX(player.pos.x - 240 + 20), clampCameraY(player.pos.y - 166)};
    screen = ScreenState::playing;
    updateCamera(1.0 / 60.0, true);
}

inline void Game::resetTitleScene() {
    resetNewRun();
    screen = ScreenState::title;
    player.pos = {118, 224};
    player.facing = 1;
    titleKnightTime = 0;
}

inline void Game::startNewRun() { resetNewRun(); play(SoundEffect::select); }
inline void Game::returnToTitle() { resetTitleScene(); }

// MARK: Main step

inline void Game::step(const InputState &input, double dt) {
    uiTime += dt;
    switch (screen) {
        case ScreenState::title:
            titleKnightTime += dt;
            player.animTime += dt;
            if (input.confirmPressed) startNewRun();
            else if (input.pausePressed && requestQuit) requestQuit();
            break;
        case ScreenState::playing:
            stepPlaying(input, dt);
            break;
        case ScreenState::paused:
            if (input.pausePressed || input.confirmPressed) { screen = ScreenState::playing; play(SoundEffect::select); }
            else if (input.restartPressed) { screen = ScreenState::playing; performRespawn(true); }
            break;
        case ScreenState::ending:
            stepEnding(input, dt);
            break;
    }
}

inline void Game::stepEnding(const InputState &input, double dt) {
    endingTimer += dt;
    updateParticles(dt);
    if (input.confirmPressed && endingTimer > 0.6) startNewRun();
    else if (input.pausePressed && requestQuit) requestQuit();
}

inline void Game::stepPlaying(const InputState &input, double dt) {
    runTime += dt;
    updateMessaging(dt);
    updateShake(dt);
    if (fadeIn > 0) fadeIn = std::max(0.0, fadeIn - dt);
    if (boss.state == BossState::dying) {
        updateDyingBoss(dt);
        updateParticles(dt);
        updateCamera(dt);
        return;
    }
    if (player.dead) {
        player.deathTimer += dt;
        updateParticles(dt);
        updateShake(dt);
        if (player.deathTimer >= 1.55) performRespawn(false);
        return;
    }
    if (input.pausePressed) { screen = ScreenState::paused; play(SoundEffect::select); return; }
    if (hitstop > 0) { hitstop -= dt; return; }
    updatePlayer(input, dt);
    if (player.dead) { updateParticles(dt); updateShake(dt); return; }
    updateCamera(dt);
    handleWardAndHints();
    handlePickups();
    handleCheckpoint(input);
    updateEnemies(dt);
    updateBoss(dt);
    if (screen == ScreenState::ending) return;
    updateProjectiles(dt);
    checkBossTrigger();
    checkZoneChange();
    updateParticles(dt);
    updateSpikes();
    boss.hpChip += (double(boss.hp) - boss.hpChip) * std::min(1.0, dt * 4.0);
}

inline void Game::updateMessaging(double dt) {
    if (zoneBannerTimer > 0) zoneBannerTimer = std::max(0.0, zoneBannerTimer - dt);
    if (bigBannerTimer > 0) bigBannerTimer = std::max(0.0, bigBannerTimer - dt);
    if (toastTimer > 0) toastTimer = std::max(0.0, toastTimer - dt);
    if (hintCooldown > 0) hintCooldown -= dt;
    if (wardHintCooldown > 0) wardHintCooldown -= dt;
    if (wallHintCooldown > 0) wallHintCooldown -= dt;
    if (guardBreakToastCooldown > 0) guardBreakToastCooldown -= dt;
}

inline void Game::showToast(const std::string &text, double duration) {
    toastText = text; toastTimer = duration; toastDuration = duration;
}
inline void Game::showBigBanner(const std::string &title, const std::vector<std::string> &lines, Pixel color, double duration) {
    bigBannerTitle = title; bigBannerLines = lines; bigBannerColor = color; bigBannerTimer = duration; bigBannerDuration = duration;
}
inline void Game::showZone(Zone zone) {
    zoneBannerTitle = zoneTitle(zone); zoneBannerSubtitle = zoneSubtitle(zone); zoneBannerTimer = zoneBannerDuration;
}

// MARK: Camera & shake

inline double Game::clampCameraX(double x) const { return clampd(x, 0, double(MapData::width * MapData::tileSize - fb.W)); }
inline double Game::clampCameraY(double y) const { return clampd(y, 0, double(MapData::height * MapData::tileSize - fb.H)); }

inline void Game::updateCamera(double dt, bool snap) {
    double tx, ty;
    if ((boss.active && (boss.alive || boss.state == BossState::dying)) || screen == ScreenState::ending) {
        tx = clampCameraX(double(MapData::width * MapData::tileSize - fb.W));
        ty = 284;
    } else {
        tx = clampCameraX(player.pos.x + double(player.facing) * 22 - double(fb.W) * 0.5);
        ty = clampCameraY(player.pos.y - 166);
    }
    if (snap) { camera = {tx, ty}; return; }
    double k = 1 - std::exp(-(boss.active ? 6.5 : 8.0) * dt);
    camera.x += (tx - camera.x) * k;
    camera.y += (ty - camera.y) * k;
}

inline void Game::addShake(double magnitude, double duration) {
    if (magnitude >= shakeMag || shakeTime <= 0) {
        shakeMag = magnitude; shakeTime = duration; shakeDuration = duration;
    }
}

inline void Game::updateShake(double dt) {
    if (shakeTime > 0) {
        shakeTime = std::max(0.0, shakeTime - dt);
        double strength = shakeMag * (shakeTime / std::max(0.001, shakeDuration));
        shakeOffset = {double(rng.intRange(-100, 100)) / 100.0 * strength, double(rng.intRange(-100, 100)) / 100.0 * strength};
    } else {
        shakeOffset = {0, 0}; shakeMag = 0;
    }
}

// MARK: Zone & boss trigger

inline void Game::checkBossTrigger() {
    if (bossDefeated || boss.active || boss.state != BossState::dormant) return;
    if (player.pos.x >= arenaTriggerX && player.pos.x < arenaMaxX + 30 && player.pos.y <= arenaFloorY + 2) startBossFight();
}

inline void Game::startBossFight() {
    boss.active = true; boss.alive = true; boss.state = BossState::intro;
    boss.timer = 1.65; boss.stateTime = 0; boss.facing = -1; boss.idleCooldown = 0.5; boss.lastMove = std::nullopt;
    if (boss.pos.x < arenaMinX + 80) boss.pos.x = 1600;
    boss.pos.y = arenaFloorY;
    map.setArenaGate(true);
    addShake(7, 0.5);
    showBigBanner("THE HOLLOW KING", {"LAST WARDEN OF THE EMBER CROWN"}, rgb(0xFF6B4A), 2.8);
    zoneBannerTimer = 0;
    burst({boss.pos.x, boss.pos.y - 28}, 26, {rgb(0xFF6B4A), rgb(0xFFB347), rgb(0x7A2A4A)}, 30, 120, 0.5, 1.1, 1, 2, 60, ParticleKind::ember);
    play(SoundEffect::bossRoar);
}

inline void Game::checkZoneChange() {
    Zone z = zoneForPlayer(player.pos.x, player.pos.y);
    bgZone = z;
    if (!lastZone || *lastZone != z) {
        lastZone = z;
        if (!boss.active && bigBannerTimer <= 0 && zoneBannerTimer <= 0) showZone(z);
    }
}

// MARK: Player update

inline void Game::updatePlayer(const InputState &input, double dt) {
    player.animTime += dt;
    if (player.attackCooldown > 0) player.attackCooldown = std::max(0.0, player.attackCooldown - dt);
    if (player.dodgeCooldown > 0) player.dodgeCooldown = std::max(0.0, player.dodgeCooldown - dt);
    if (player.iFrames > 0) player.iFrames = std::max(0.0, player.iFrames - dt);
    if (player.hurtTimer > 0) player.hurtTimer = std::max(0.0, player.hurtTimer - dt);
    if (player.blockFlash > 0) player.blockFlash = std::max(0.0, player.blockFlash - dt);
    if (player.guardFlash > 0) player.guardFlash = std::max(0.0, player.guardFlash - dt);
    if (player.dropTimer > 0) player.dropTimer = std::max(0.0, player.dropTimer - dt);
    if (player.guardBroken > 0) {
        player.guardBroken = std::max(0.0, player.guardBroken - dt);
        if (player.guardBroken == 0) { player.guardMeter = 40; player.guardRegenDelay = 0.2; }
    }
    if (player.guardRegenDelay > 0) player.guardRegenDelay = std::max(0.0, player.guardRegenDelay - dt);
    else if (!player.blocking && player.guardBroken <= 0) player.guardMeter = std::min(100.0, player.guardMeter + 36 * dt);

    if (input.jumpPressed) player.jumpBuffer = 0.12;
    if (input.attackPressed) player.attackBuffer = 0.14;
    player.jumpBuffer = std::max(0.0, player.jumpBuffer - dt);
    player.attackBuffer = std::max(0.0, player.attackBuffer - dt);
    if (player.onGround) {
        player.coyote = 0.10;
        if (player.airDodgeUsed && player.dodgeTimer <= 0) player.airDodgeUsed = false;
    } else {
        player.coyote = std::max(0.0, player.coyote - dt);
    }

    int moveInput = (input.right ? 1 : 0) - (input.left ? 1 : 0);
    bool canControl = player.hurtTimer <= 0;
    if (input.dodgePressed && canControl && player.dodgeCooldown <= 0 && player.dodgeTimer <= 0 && (player.onGround || !player.airDodgeUsed)) {
        startDodge(moveInput != 0 ? moveInput : player.facing);
    }
    if (player.dodgeTimer > 0 && player.dodgeTimer - dt <= 0) {
        player.dodgeTimer = 0;
        player.vel.dx = double(player.dodgeDir) * 92;
        player.vel.dy = 0;
        player.dodgeCooldown = std::max(player.dodgeCooldown, 0.12);
        spawnDust({player.pos.x, player.pos.y}, 3, -player.dodgeDir);
    } else if (player.dodgeTimer > 0) {
        player.dodgeTimer = std::max(0.0, player.dodgeTimer - dt);
    }

    bool dodging = player.dodgeTimer > 0;
    bool wantBlock = input.blockHeld && player.onGround && player.guardBroken <= 0 && !dodging && player.hurtTimer <= 0;
    if (dodging) {
        player.blocking = false; player.attackBuffer = 0;
    } else if (wantBlock) {
        if (!player.blocking) { player.blocking = true; spawnDust({player.pos.x, player.pos.y}, 2, 0); }
        if (moveInput != 0) player.facing = moveInput;
        player.attackBuffer = 0;
    } else {
        player.blocking = false;
    }
    if (!dodging && !player.blocking && player.guardBroken <= 0 && player.hurtTimer <= 0 && player.attackBuffer > 0 && player.attackCooldown <= 0) startAttack();
    if (!dodging && !player.blocking && player.attackTimer <= 0 && player.hurtTimer <= 0 && moveInput != 0) player.facing = moveInput;

    if (player.jumpBuffer > 0 && player.coyote > 0 && !dodging && !player.blocking && player.hurtTimer <= 0) {
        if (input.down && player.onGround && isStandingOnPlatformOnly()) {
            player.dropTimer = 0.085;
            player.pos.y += 1.5;
            player.onGround = false; player.coyote = 0; player.jumpBuffer = 0;
            player.vel.dy = 50;
            spawnDust({player.pos.x, player.pos.y}, 4, 0);
            play(SoundEffect::dodge);
        } else {
            player.vel.dy = -jumpSpeed;
            player.onGround = false; player.coyote = 0; player.jumpBuffer = 0; player.jumpCutAvailable = true;
            spawnDust({player.pos.x, player.pos.y}, 4, 0);
            play(SoundEffect::jump);
        }
    }
    if (player.jumpCutAvailable) {
        if (!input.jumpHeld && player.vel.dy < -150) { player.vel.dy = -150; player.jumpCutAvailable = false; }
        else if (player.vel.dy >= 0) player.jumpCutAvailable = false;
    }

    if (dodging) {
        player.vel.dx = double(player.dodgeDir) * dodgeSpeed; player.vel.dy = 0;
    } else {
        if (player.hurtTimer > 0) {
            player.vel.dx *= std::exp(-3.2 * dt);
        } else {
            double maxSpeed = player.blocking ? 0.0 : double(moveInput) * ((player.attackTimer > 0 && player.onGround) ? 46.0 : moveSpeed);
            double accel;
            if (player.onGround) accel = maxSpeed == 0 ? groundFriction : groundAccel;
            else accel = maxSpeed == 0 ? airFriction : airAccel;
            if (player.vel.dx < maxSpeed) player.vel.dx = std::min(maxSpeed, player.vel.dx + accel * dt);
            else if (player.vel.dx > maxSpeed) player.vel.dx = std::max(maxSpeed, player.vel.dx - accel * dt);
        }
        player.vel.dy += gravity * dt;
        if (player.vel.dy > maxFall) player.vel.dy = maxFall;
    }

    double fallSpeedBefore = player.vel.dy;
    Vec vel = player.vel;
    Point pos = player.pos;
    BodyMoveResult res = moveBody(pos, vel, player.w, player.h, dt, map, true, player.dropTimer > 0);
    player.pos = pos; player.vel = vel;
    if (res.hitWall && dodging) {
        player.dodgeTimer = 0; player.vel.dx = 0;
        spawnDust({player.pos.x + double(player.dodgeDir) * 5, player.pos.y}, 3, -player.dodgeDir);
    }
    if (dodging) {
        if (!res.onGround) player.onGround = (player.onGround && player.dropTimer <= 0) ? player.onGround : res.onGround;
    } else {
        player.onGround = res.onGround;
    }
    if (res.landed) {
        player.airDodgeUsed = false; player.jumpCutAvailable = false;
        if (fallSpeedBefore > 240) spawnDust({player.pos.x, player.pos.y}, 6, 0);
    }
    if (res.hitCeiling) player.jumpCutAvailable = false;
    double maxX = double(MapData::width * MapData::tileSize) - player.w * 0.5;
    player.pos.x = clampd(player.pos.x, player.w * 0.5, maxX);
    if (dodging && player.dodgeTimer == 0 && player.onGround) player.onGround = true;

    if (player.onGround && std::fabs(player.vel.dx) > 60 && !dodging) {
        player.stepDustTimer -= dt;
        if (player.stepDustTimer <= 0) {
            player.stepDustTimer = 0.18;
            spawnDust({player.pos.x - double(player.facing) * 4, player.pos.y}, 1, -player.facing);
        }
    }

    if (player.attackTimer > 0) {
        player.attackTimer = std::max(0.0, player.attackTimer - dt);
        double elapsed = player.attackElapsed();
        if (elapsed >= 0.045 && elapsed <= 0.19) processSwordHits();
    }
    checkPlayerSpikes();
}

inline bool Game::isStandingOnPlatformOnly() const {
    const double T = LevelMap::tile;
    int row = int(std::floor((player.pos.y + 2) / T));
    int c0 = int(std::floor((player.pos.x - player.w * 0.5 + 1) / T));
    int c1 = int(std::floor((player.pos.x + player.w * 0.5 - 1) / T));
    bool hasPlatform = false;
    for (int c = c0; c <= c1; ++c) {
        if (map.rawTile(c, row) == Tile::platform) hasPlatform = true;
        if (map.isSolid(c, row)) return false;
    }
    return hasPlatform;
}

inline void Game::startDodge(int dir) {
    player.dodgeDir = dir == 0 ? player.facing : dir;
    player.facing = player.dodgeDir;
    player.dodgeTimer = player.dodgeDuration;
    player.dodgeCooldown = 0.46;
    player.blocking = false; player.attackTimer = 0; player.airDodgeUsed = true; player.vel.dy = 0;
    burst({player.pos.x, player.pos.y - 8}, 5, {rgb(0x8E86B5), rgb(0x4A456C)}, 12, 42, 0.16, 0.3, 1, 2, 0, ParticleKind::dust);
    play(SoundEffect::dodge);
}

inline void Game::startAttack() {
    player.attackTimer = player.attackDuration;
    player.attackCooldown = 0.315;
    player.attackBuffer = 0;
    player.attackHitEnemies.clear();
    player.attackHitBoss = false;
    player.attackSerial += 1;
    play(SoundEffect::attack);
}

inline Rect Game::swordHitbox() const {
    double reach = player.swordUpgraded ? 38 : 34;
    double height = player.swordUpgraded ? 30 : 28;
    if (player.facing > 0) return {player.pos.x + player.w * 0.5 - 3, player.pos.y - height - 3, reach, height};
    return {player.pos.x - player.w * 0.5 + 3 - reach, player.pos.y - height - 3, reach, height};
}

inline void Game::processSwordHits() {
    Rect hb = swordHitbox();
    int damage = player.swordUpgraded ? 2 : 1;
    bool hitEnemyOrBoss = false;
    for (size_t i = 0; i < enemies.size(); ++i) {
        Enemy &e = enemies[i];
        if (e.isGone || e.state == EnemyState::dead) continue;
        if (player.hitEnemy(e.id)) continue;
        if (hb.intersects(enemyBodyBox(e))) {
            player.attackHitEnemies.push_back(e.id);
            damageEnemy(int(i), damage, player.pos.x);
            hitEnemyOrBoss = true;
        }
    }
    if (boss.canBeHit() && !player.attackHitBoss && hb.intersects(boss.box().inset(1, 1))) {
        player.attackHitBoss = true;
        damageBoss(damage, false);
        hitEnemyOrBoss = true;
    }
    auto overlapped = map.tilesOverlapping(hb);
    for (const auto &t : overlapped) {
        if (t.tile == Tile::cracked) {
            if (player.swordUpgraded) {
                auto removed = map.shatterCracked(t.col, t.row);
                if (!removed.empty()) onCrackedBroken(removed);
            } else if (wallHintCooldown <= 0) {
                wallHintCooldown = 2.6;
                spawnClang({double(t.col) * 16 + (player.facing > 0 ? 0 : 16), player.pos.y - 12}, rgb(0xFFD28A));
                addShake(1.5);
                showToast("CRACKED STONE. A SHARPER BLADE COULD SUNDER IT.", 2.6);
                play(SoundEffect::denySoft);
            }
        } else if (t.tile == Tile::ward) {
            if (wardHintCooldown <= 0) {
                wardHintCooldown = 2.4;
                spawnClang({player.pos.x + double(player.facing) * 16, player.pos.y - 12}, rgb(0xFF6BDB));
                addShake(1.5);
                if (player.shieldUpgraded) showToast("STEEL CANNOT UNMAKE A HEX WARD. RAISE THE AEGIS [K]!", 2.8);
                else showToast("STEEL IS NOTHING TO A HEX WARD.", 2.4);
                play(SoundEffect::deny);
            }
        }
    }
    if (hitEnemyOrBoss) { hitstop = std::max(hitstop, 0.035); addShake(1.4, 0.12); }
}

inline void Game::onCrackedBroken(const std::vector<std::pair<int,int>> &removed) {
    int minCol = 9999;
    for (auto &cr : removed) minCol = std::min(minCol, cr.first);
    if (minCol == 9999) minCol = 0;
    for (auto &cr : removed) {
        Point center{double(cr.first) * 16 + 8, double(cr.second) * 16 + 8};
        burst(center, 5, {rgb(0x8A6A72), rgb(0x5A4350), rgb(0xFFB057)}, 25, 80, 0.3, 0.6, 1, 2, 240, ParticleKind::debris);
    }
    addShake(4.5, 0.3);
    hitstop = std::max(hitstop, 0.06);
    play(SoundEffect::shatter);
    if (minCol < 45) showToast("THE CRACKED WALL SHATTERS. THE RAMPARTS LIE BEYOND.", 3.0);
    else showToast("THE GATE CRUMBLES. SOMETHING GLOWS IN THE DEPTHS BELOW.", 3.2);
}

inline void Game::handleWardAndHints() {
    const Player &p = player;
    const double T = LevelMap::tile;
    std::optional<std::pair<int,int>> nearWard;
    double minDist = 999;
    int probeCols[3] = {int(std::floor((p.pos.x - 24) / T)), int(std::floor(p.pos.x / T)), int(std::floor((p.pos.x + 24) / T))};
    int probeRows[3] = {int(std::floor((p.pos.y - 30) / T)), int(std::floor((p.pos.y - 14) / T)), int(std::floor((p.pos.y - 2) / T))};
    for (int r : probeRows) for (int c : probeCols) {
        if (map.rawTile(c, r) == Tile::ward) {
            double cx = double(c) * T + 8, cy = double(r) * T + 8;
            double d = std::fabs(cx - p.pos.x) + std::fabs(cy - (p.pos.y - 12));
            if (d < minDist) { minDist = d; nearWard = std::make_pair(c, r); }
        }
    }
    if (!nearWard) return;
    int wc = nearWard->first, wr = nearWard->second;
    if (p.shieldUpgraded && p.blocking && p.guardBroken <= 0) {
        double frontX = p.pos.x + double(p.facing) * 12;
        int fcol = int(std::floor(frontX / T));
        int frow0 = int(std::floor((p.pos.y - 24) / T));
        int frow1 = int(std::floor((p.pos.y - 2) / T));
        std::optional<std::pair<int,int>> target;
        for (int r = frow0; r <= frow1; ++r) {
            if (map.rawTile(fcol, r) == Tile::ward) { target = std::make_pair(fcol, r); break; }
        }
        if (!target && std::fabs(double(wc) * T - frontX) < 14) target = std::make_pair(wc, wr);
        if (target) {
            auto removed = map.shatterWard(target->first, target->second);
            if (!removed.empty()) {
                wardBroken = true;
                for (auto &cr : removed) {
                    Point center{double(cr.first) * 16 + 8, double(cr.second) * 16 + 8};
                    burst(center, 10, {rgb(0xFF6BDB), rgb(0x9C62FF), rgb(0x8DF4FF), rgb(0xFFFFFF)}, 30, 120, 0.35, 0.8, 1, 3, 40, ParticleKind::spark);
                }
                addShake(6, 0.4);
                hitstop = std::max(hitstop, 0.08);
                player.iFrames = std::max(player.iFrames, 0.3);
                bigBannerTimer = 0;
                showToast("THE HEX WARD SHATTERS. THE KING'S APPROACH IS OPEN.", 3.4);
                play(SoundEffect::shatter);
            }
        }
    } else if (p.shieldUpgraded && wardHintCooldown <= 0) {
        wardHintCooldown = 3.4;
        showToast("HOLD K AND FACE THE WARD TO SHATTER IT WITH THE AEGIS.", 3.0);
    } else if (!p.shieldUpgraded && wardHintCooldown <= 0 && p.blocking) {
        wardHintCooldown = 3.4;
        showToast("YOUR SHIELD IS TOO PLAIN. THE AEGIS CORE COULD UNMAKE IT.", 3.0);
    }
}

// MARK: Pickups & checkpoints

inline void Game::handlePickups() {
    Point c = player.center();
    for (size_t i = 0; i < items.size(); ++i) {
        if (items[i].collected) continue;
        WorldItem it = items[i];
        if (std::hypot(c.x - it.x, c.y - it.y) < 17) {
            items[i].collected = true;
            collectItem(it.kind, {it.x, it.y});
        }
    }
    for (size_t i = 0; i < motes.size(); ++i) {
        if (motes[i].collected) continue;
        EmberMote m = motes[i];
        if (std::hypot(c.x - m.x, c.y - m.y) < 15) {
            motes[i].collected = true;
            stats.motes += 1;
            burst({m.x, m.y}, 14, {rgb(0xFFE08A), rgb(0xFF9B4A), rgb(0xFFFFFF)}, 20, 75, 0.3, 0.7, 1, 2, -20, ParticleKind::ember);
            showToast("EMBER MOTE RECOVERED  " + std::to_string(stats.motes) + " / 3", 2.2);
            play(SoundEffect::mote);
        }
    }
}

inline void Game::collectItem(ItemKind kind, Point point) {
    if (kind == ItemKind::sword) {
        player.swordUpgraded = true; player.hp = player.maxHp; player.guardMeter = 100;
        burst(point, 34, {rgb(0xFFD36A), rgb(0xFF8A2E), rgb(0xFFFFFF), rgb(0xFFE9A8)}, 25, 135, 0.4, 1.0, 1, 3, 20, ParticleKind::ember);
        addShake(5, 0.35); hitstop = std::max(hitstop, 0.07);
        showBigBanner("EMBERBRAND", {"YOUR SWORD TAKES AN EMBER EDGE.", "J SLASHES HARDER AND SHATTERS CRACKED STONE."}, rgb(0xFFC857), 4.8);
        play(SoundEffect::pickup);
    } else {
        player.shieldUpgraded = true; player.hp = player.maxHp; player.guardMeter = 100;
        burst(point, 34, {rgb(0x8DF4FF), rgb(0xFFE08A), rgb(0xFFFFFF), rgb(0x6FE3D4)}, 25, 135, 0.4, 1.0, 1, 3, 20, ParticleKind::ember);
        addShake(5, 0.35); hitstop = std::max(hitstop, 0.07);
        showBigBanner("AEGIS CORE", {"YOUR SHIELD BECOMES A DAWNING WALL.", "HOLD K TO REFLECT BOLTS AND SHATTER HEX WARDS."}, rgb(0x8DF4FF), 4.8);
        play(SoundEffect::pickup);
    }
}

inline void Game::handleCheckpoint(const InputState &input) {
    checkpointPrompt = std::nullopt; checkpointPromptIndex = -1;
    if (!(player.onGround && !player.dead && player.hurtTimer <= 0)) return;
    for (size_t i = 0; i < checkpoints.size(); ++i) {
        const Checkpoint &cp = checkpoints[i];
        if (std::fabs(player.pos.x - cp.shrineX) < 22 && std::fabs(player.pos.y - cp.floorY) < 3) {
            checkpointPrompt = "E - REST AT THE EMBER SHRINE";
            checkpointPromptIndex = int(i);
            if (input.interactPressed) restAtCheckpoint(int(i));
            break;
        }
    }
}

inline void Game::restAtCheckpoint(int index) {
    respawnIndex = index;
    player.hp = player.maxHp; player.guardMeter = 100; player.guardBroken = 0;
    player.attackTimer = 0; player.dodgeTimer = 0; player.vel = {0, 0};
    buildEnemies();
    std::vector<Projectile> kept;
    for (const Projectile &pr : projectiles) {
        if (pr.friendly) kept.push_back(pr); else spawnPuff(pr.pos, rgb(0xFFB06A));
    }
    projectiles = kept;
    const Checkpoint &cp = checkpoints[index];
    Point p{cp.shrineX, cp.floorY - 10};
    burst(p, 18, {rgb(0x8DF4FF), rgb(0xFFE08A), rgb(0xFFFFFF)}, 15, 70, 0.3, 0.8, 1, 2, -30, ParticleKind::ember);
    addShake(2.0, 0.2);
    showToast("RESTED. THE EMBER REMEMBERS THIS PLACE.", 2.2);
    play(SoundEffect::rest);
}

// MARK: Damage to player

inline double Game::blockCost(bool isProjectile, bool heavy) const {
    double cost;
    if (isProjectile) cost = 18;
    else if (heavy) cost = 34;
    else cost = 25;
    if (player.shieldUpgraded) cost *= 0.55;
    return std::max(8.0, std::round(cost));
}

inline HitOutcome Game::resolvePlayerHit(int amount, double sourceX, double sourceY, bool blockable, bool heavy, bool isProjectile) {
    (void)sourceY;
    if (player.dead) return HitOutcome::ignored;
    if (player.isDodgeInvulnerable()) return HitOutcome::dodged;
    if (player.iFrames > 0) return HitOutcome::ignored;
    if (blockable && player.blocking && player.guardBroken <= 0) {
        double dx = sourceX - player.pos.x;
        double facing = double(player.facing);
        if (dx * facing >= -5) {
            double cost = blockCost(isProjectile, heavy);
            player.guardMeter = std::max(0.0, player.guardMeter - cost);
            player.guardRegenDelay = 0.7; player.blockFlash = 0.2; player.guardFlash = 0.25;
            Point bp{player.pos.x + facing * 13, player.pos.y - 12 - rng.range(-5, 5)};
            if (player.shieldUpgraded) burst(bp, heavy ? 12 : 8, {rgb(0x8DF4FF), rgb(0xFFE08A), rgb(0xFFFFFF)}, 35, 130, 0.16, 0.36, 1, 2, 160, ParticleKind::spark);
            else burst(bp, heavy ? 12 : 8, {rgb(0xC6D6E8), rgb(0xFFF3D0), rgb(0x8AA3C2)}, 35, 130, 0.16, 0.36, 1, 2, 160, ParticleKind::spark);
            addShake(heavy ? 4.0 : 2.4, 0.18);
            hitstop = std::max(hitstop, heavy ? 0.055 : 0.03);
            play(SoundEffect::block);
            if (player.guardMeter <= 0) {
                player.guardBroken = 0.82; player.blocking = false; player.guardFlash = 0.5;
                burst({player.pos.x, player.pos.y - 12}, 14, {rgb(0xFFFFFF), rgb(0x8DF4FF), rgb(0xFF8A5A)}, 30, 110, 0.25, 0.5, 1, 2, 80, ParticleKind::spark);
                showToast("GUARD BROKEN!", 1.5);
                play(SoundEffect::guardBreak);
            }
            return HitOutcome::blocked;
        }
    }
    player.hp = std::max(0, player.hp - amount);
    player.iFrames = 0.95; player.hurtTimer = 0.24; player.blocking = false; player.attackTimer = 0; player.attackBuffer = 0;
    double dir = player.pos.x >= sourceX ? 1 : -1;
    player.vel.dx = dir * 155; player.vel.dy = -180; player.onGround = false;
    burst(player.center(), 10, {rgb(0xFF5A5A), rgb(0xFFD0A0), rgb(0xFF9B4A)}, 30, 120, 0.2, 0.5, 1, 2, 220, ParticleKind::spark);
    addShake(heavy ? 6 : 4.4, 0.28);
    hitstop = std::max(hitstop, heavy ? 0.08 : 0.05);
    play(SoundEffect::hurt);
    if (player.hp <= 0) startPlayerDeath();
    return HitOutcome::damaged;
}

inline void Game::startPlayerDeath() {
    if (player.dead) return;
    player.dead = true; player.deathTimer = 0; player.hp = 0; player.blocking = false;
    stats.deaths += 1;
    burst(player.center(), 32, {rgb(0xFFE08A), rgb(0xFF8A3C), rgb(0xC4453C), rgb(0xFFFFFF)}, 20, 140, 0.4, 1.1, 1, 3, -25, ParticleKind::ember);
    addShake(7, 0.45);
    play(SoundEffect::death);
}

inline void Game::debugKillPlayerForTest() {
    player.iFrames = 0; player.hp = 1;
    resolvePlayerHit(5, player.pos.x + 20, player.pos.y - 10, false, true);
}

inline void Game::performRespawn(bool manual) {
    const Checkpoint &cp = checkpoints[respawnIndex];
    bool keepSword = player.swordUpgraded, keepShield = player.shieldUpgraded;
    int keepMax = player.maxHp;
    Player fresh;
    fresh.swordUpgraded = keepSword; fresh.shieldUpgraded = keepShield;
    fresh.maxHp = keepMax; fresh.hp = keepMax;
    fresh.pos = {cp.respawnX, cp.floorY}; fresh.facing = 1;
    fresh.iFrames = manual ? 0.4 : 1.0;
    player = fresh;
    buildEnemies();
    projectiles.clear();
    if (!bossDefeated) { resetBoss(); map.setArenaGate(false); }
    hitstop = 0; shakeTime = 0; shakeOffset = {0, 0};
    fadeIn = manual ? 0.35 : 0.85;
    checkpointPrompt = std::nullopt; checkpointPromptIndex = -1;
    lastZone = zoneForPlayer(player.pos.x, player.pos.y);
    bgZone = *lastZone;
    camera = {clampCameraX(player.pos.x - 220), clampCameraY(player.pos.y - 166)};
    updateCamera(1.0 / 60.0, true);
    burst({cp.shrineX, cp.floorY - 12}, 16, {rgb(0x8DF4FF), rgb(0xFFE08A), rgb(0xFFFFFF)}, 15, 65, 0.35, 0.8, 1, 2, -25, ParticleKind::ember);
    toastTimer = 0; zoneBannerTimer = 0; bigBannerTimer = 0;
    showToast("THE EMBER REKINDLES", 2.0);
}

// MARK: Spikes

inline void Game::checkPlayerSpikes() {
    if (player.dead || player.iFrames > 0 || player.isDodgeInvulnerable()) return;
    Rect probe = player.box().inset(2, 0).offset(0, 2);
    auto hits = map.tilesOverlapping(probe);
    for (const auto &t : hits) {
        if (t.tile == Tile::spike) {
            HitOutcome outcome = resolvePlayerHit(1, player.pos.x, player.pos.y + 30, false, false);
            if (outcome == HitOutcome::damaged) { player.vel.dy = -260; player.vel.dx = 0; player.onGround = false; }
            break;
        }
    }
}

inline void Game::updateSpikes() {
    if (!player.dead && player.hurtTimer <= 0 && player.iFrames <= 0 && !player.isDodgeInvulnerable()) {
        Rect probe = player.box().inset(2, 0).offset(0, 2);
        for (const auto &t : map.tilesOverlapping(probe)) {
            if (t.tile == Tile::spike) {
                HitOutcome outcome = resolvePlayerHit(1, player.pos.x, player.pos.y + 30, false, false);
                if (outcome == HitOutcome::damaged) { player.vel.dy = -260; player.vel.dx = 0; player.onGround = false; }
                break;
            }
        }
    }
}

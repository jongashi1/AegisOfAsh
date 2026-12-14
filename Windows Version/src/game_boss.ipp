// Aegis of Ash — The Hollow King logic.
#pragma once
// Included at the end of game.hpp.

inline void Game::updateDyingBoss(double dt) {
    boss.timer -= dt;
    boss.animTime += dt;
    boss.stateTime += dt;
    if (boss.flash > 0) boss.flash = std::max(0.0, boss.flash - dt);
    boss.deathFxTimer -= dt;
    if (boss.deathFxTimer <= 0) {
        boss.deathFxTimer = 0.055;
        Point p{boss.pos.x + rng.range(-13, 13), boss.pos.y - rng.range(8, 50)};
        burst(p, 3, {rgb(0xFFE08A), rgb(0xFF7A2E), rgb(0xFFF6D0), rgb(0xC4453C)}, 12, 75, 0.4, 1.0, 1, 3, -45, ParticleKind::ember);
        addShake(rng.range(2.0, 5.0), 0.16);
    }
    if (boss.timer <= 0) finishRun();
}

inline void Game::finishRun() {
    if (screen == ScreenState::ending) return;
    boss.state = BossState::dead; boss.alive = false; bossDefeated = true;
    stats.time = runTime; endingTimer = 0; screen = ScreenState::ending;
    play(SoundEffect::bossDeath);
}

inline void Game::bossMoveX(double speed, double dt) {
    double dir = player.pos.x < boss.pos.x ? -1 : 1;
    boss.pos.x += dir * speed * dt;
    boss.pos.x = clampd(boss.pos.x, arenaMinX, arenaMaxX);
}

inline void Game::chooseBossMove() {
    double dist = std::fabs(player.pos.x - boss.pos.x);
    std::vector<BossMove> options;
    if (dist < 98) {
        options.push_back(BossMove::cleave);
        if (boss.phase == 2) options.push_back(BossMove::cleave);
    }
    if (dist > 54) { options.push_back(BossMove::dash); options.push_back(BossMove::leap); }
    options.push_back(BossMove::volley);
    if (boss.phase == 2) options.push_back(BossMove::dash);
    if (options.size() > 2 && boss.lastMove) {
        auto it = std::find(options.begin(), options.end(), *boss.lastMove);
        if (it != options.end()) options.erase(it);
    }
    if (options.empty()) options.push_back(BossMove::volley);
    BossMove move = options[size_t(rng.intRange(0, int(options.size()) - 1))];
    boss.lastMove = move;
    boss.swingHitPlayer = false; boss.stateTime = 0; boss.sweepSoundPlayed = false;
    boss.facing = player.pos.x < boss.pos.x ? -1 : 1;
    switch (move) {
        case BossMove::cleave:
            boss.state = BossState::cleaveWindup; boss.timer = boss.phase == 2 ? 0.40 : 0.52;
            boss.comboLeft = boss.phase == 2 ? 1 : 0; play(SoundEffect::bossCast); break;
        case BossMove::dash:
            boss.state = BossState::dashWindup; boss.timer = boss.phase == 2 ? 0.34 : 0.46; play(SoundEffect::bossCast); break;
        case BossMove::leap:
            boss.state = BossState::leapCrouch; boss.timer = boss.phase == 2 ? 0.28 : 0.36; play(SoundEffect::bossCast); break;
        case BossMove::volley:
            boss.state = BossState::volleyWindup; boss.timer = boss.phase == 2 ? 0.42 : 0.52; play(SoundEffect::bossCast); break;
    }
}

inline void Game::afterBossAttack() {
    boss.state = BossState::idle; boss.stateTime = 0;
    boss.idleCooldown = boss.phase == 2 ? rng.range(0.24, 0.48) : rng.range(0.46, 0.80);
    boss.vel = {0, 0};
}

inline void Game::startPhaseShift() {
    boss.pendingPhaseShift = false; boss.phase = 1;
    boss.state = BossState::phaseShift; boss.timer = 1.05; boss.stateTime = 0;
    boss.vel = {0, 0}; boss.swingHitPlayer = true; boss.contactCooldown = 99;
    std::vector<Projectile> kept;
    for (const Projectile &pr : projectiles) {
        if (pr.friendly) kept.push_back(pr); else spawnPuff(pr.pos, rgb(0xFF8A4A));
    }
    projectiles = kept;
    addShake(8, 0.55);
    burst({boss.pos.x, boss.pos.y - 26}, 40, {rgb(0xFF6B35), rgb(0xFFE08A), rgb(0xB33A6A), rgb(0xFFFFFF)}, 35, 160, 0.4, 1.0, 1, 3, 30, ParticleKind::ember);
    showToast("THE CROWN BLAZES WITH OLD FIRE!", 2.6);
    play(SoundEffect::bossRoar);
}

inline void Game::fireBossVolley() {
    Point origin{boss.pos.x + double(boss.facing) * 10, boss.pos.y - 34};
    Point target = player.center();
    double base = std::atan2(target.y - origin.y, target.x - origin.x);
    int count = boss.phase == 2 ? 5 : 3;
    double spread = boss.phase == 2 ? 0.44 : 0.24;
    double speed = boss.phase == 2 ? 142.0 : 124.0;
    for (int j = 0; j < count; ++j) {
        double t = count == 1 ? 0.0 : double(j) / double(count - 1) - 0.5;
        double ang = base + t * 2 * spread;
        Vec v{std::cos(ang) * speed, std::sin(ang) * speed};
        projectiles.push_back(makeProjectile(origin, v, 4, false, ProjectileKind::ember, 1, true, 4.2));
    }
    burst(origin, 12, {rgb(0xFFD36A), rgb(0xFF7A2E), rgb(0xFFFFFF)}, 30, 100, 0.15, 0.4, 1, 2, 0, ParticleKind::ember);
    addShake(2.5, 0.2);
}

inline void Game::onBossLand() {
    double bx = boss.pos.x;
    addShake(8, 0.38);
    burst({bx, arenaFloorY - 4}, 24, {rgb(0xFFB06A), rgb(0x8E6A7A), rgb(0xFFE08A), rgb(0x4A3552)}, 35, 160, 0.25, 0.6, 1, 3, 260, ParticleKind::dust);
    double speed = boss.phase == 2 ? 198 : 158;
    projectiles.push_back(makeProjectile({bx - 16, arenaFloorY - 9}, {-speed, 0}, 7, false, ProjectileKind::shockwave, 1, false, 2.4));
    projectiles.push_back(makeProjectile({bx + 16, arenaFloorY - 9}, {speed, 0}, 7, false, ProjectileKind::shockwave, 1, false, 2.4));
    hitstop = std::max(hitstop, 0.05);
    play(SoundEffect::bossSlam);
}

inline void Game::updateBoss(double dt) {
    const double d = dt;
    boss.animTime += dt;
    if (boss.flash > 0) boss.flash = std::max(0.0, boss.flash - dt);
    if (boss.invuln > 0) boss.invuln = std::max(0.0, boss.invuln - dt);
    if (boss.contactCooldown > 0 && boss.contactCooldown < 90) boss.contactCooldown = std::max(0.0, boss.contactCooldown - dt);
    if (boss.state == BossState::dormant || boss.state == BossState::dead || boss.state == BossState::dying || !boss.active) return;
    double px = player.pos.x;
    boss.stateTime += dt;
    boss.timer -= dt;

    switch (boss.state) {
        case BossState::intro:
            if (boss.timer <= 0) {
                boss.state = BossState::idle; boss.stateTime = 0; boss.idleCooldown = 0.45;
                boss.contactCooldown = 0.2; boss.facing = px < boss.pos.x ? -1 : 1;
            }
            break;
        case BossState::phaseShift:
            if (boss.timer <= 0) {
                boss.phase = 2; boss.contactCooldown = 0.3;
                afterBossAttack(); boss.idleCooldown = 0.25;
                burst({boss.pos.x, boss.pos.y - 26}, 30, {rgb(0xFF6B35), rgb(0xFFE08A), rgb(0xFFFFFF)}, 30, 140, 0.3, 0.8, 1, 3, 20, ParticleKind::ember);
                addShake(5, 0.3);
            }
            break;
        case BossState::idle:
            if (boss.timer <= 0 && boss.idleCooldown > 0) boss.idleCooldown = 0;
            if (boss.idleCooldown > 0) {
                boss.facing = px < boss.pos.x ? -1 : 1;
                boss.idleCooldown -= dt;
                double dist = std::fabs(px - boss.pos.x);
                if (dist > 78) bossMoveX(boss.phase == 2 ? 60 : 42, dt);
                if (boss.idleCooldown <= 0) { boss.idleCooldown = 0; chooseBossMove(); }
            } else {
                chooseBossMove();
            }
            break;
        case BossState::cleaveWindup:
            if (boss.timer <= 0) {
                boss.state = BossState::cleaveActive; boss.stateTime = 0;
                boss.timer = boss.phase == 2 ? 0.17 : 0.19;
                boss.swingHitPlayer = false; boss.sweepSoundPlayed = false;
                addShake(2.2, 0.15);
            }
            break;
        case BossState::cleaveActive: {
            if (!boss.sweepSoundPlayed) { boss.sweepSoundPlayed = true; play(SoundEffect::attack); }
            if (!boss.swingHitPlayer && bossCleaveHitbox().intersects(player.box().inset(-1, -1))) {
                boss.swingHitPlayer = true;
                resolvePlayerHit(1, boss.pos.x + double(boss.facing) * 38, boss.pos.y - 22, true, true);
            }
            if (boss.timer <= 0) {
                if (boss.phase == 2 && boss.comboLeft > 0) {
                    boss.comboLeft -= 1; boss.state = BossState::cleaveWindup; boss.stateTime = 0; boss.timer = 0.26;
                    boss.facing = px < boss.pos.x ? -1 : 1;
                    boss.swingHitPlayer = false; boss.sweepSoundPlayed = false;
                } else {
                    boss.state = BossState::cleaveRecover; boss.stateTime = 0; boss.timer = boss.phase == 2 ? 0.46 : 0.64;
                }
            }
            break;
        }
        case BossState::cleaveRecover:
            if (boss.timer <= 0) afterBossAttack();
            break;
        case BossState::dashWindup:
            if (boss.timer <= 0) {
                boss.state = BossState::dashActive; boss.stateTime = 0; boss.timer = 0.5;
                boss.swingHitPlayer = false; boss.sweepSoundPlayed = false;
            }
            break;
        case BossState::dashActive: {
            double speed = boss.phase == 2 ? 440 : 365;
            if (!boss.sweepSoundPlayed) { boss.sweepSoundPlayed = true; play(SoundEffect::dodge); }
            boss.pos.x += double(boss.facing) * speed * d;
            if (rng.chance(0.55)) {
                burst({boss.pos.x - double(boss.facing) * 8, arenaFloorY - 2}, 1, {rgb(0x8A6A7A), rgb(0x5A4355)}, 8, 30, 0.18, 0.32, 1, 2, -20, ParticleKind::dust);
            }
            bool hitBoundary = false;
            if (boss.pos.x <= arenaMinX + 12) { boss.pos.x = arenaMinX + 12; hitBoundary = true; }
            if (boss.pos.x >= arenaMaxX - 12) { boss.pos.x = arenaMaxX - 12; hitBoundary = true; }
            bool rebounded = false;
            if (!boss.swingHitPlayer && bossDashHitbox().intersects(player.box().inset(-1, -1))) {
                boss.swingHitPlayer = true;
                HitOutcome result = resolvePlayerHit(1, boss.pos.x + double(boss.facing) * 24, boss.pos.y - 22, true, true);
                if (result == HitOutcome::blocked) {
                    rebounded = true;
                    boss.vel = {0, 0}; boss.state = BossState::dashRecover; boss.stateTime = 0; boss.timer = 0.98;
                    addShake(6, 0.32);
                    showToast("REBOUND! THE KING STAGGERS", 1.8);
                    play(SoundEffect::guardBreak);
                    burst({boss.pos.x + double(boss.facing) * 26, boss.pos.y - 24}, 20, {rgb(0xFFFFFF), rgb(0x8DF4FF), rgb(0xFFE08A), rgb(0xFF8A5A)}, 35, 140, 0.25, 0.55, 1, 3, 160, ParticleKind::spark);
                }
            }
            if (!rebounded) {
                if (hitBoundary) {
                    boss.state = BossState::dashRecover; boss.stateTime = 0; boss.timer = boss.phase == 2 ? 0.56 : 0.7;
                    addShake(4, 0.25);
                    burst({boss.pos.x + double(boss.facing) * 12, arenaFloorY - 14}, 12, {rgb(0x8A6A7A), rgb(0xB99AA0), rgb(0x4A3552)}, 25, 95, 0.25, 0.5, 1, 3, 200, ParticleKind::debris);
                } else if (boss.timer <= 0) {
                    boss.state = BossState::dashRecover; boss.stateTime = 0; boss.timer = boss.phase == 2 ? 0.42 : 0.56;
                }
            }
            break;
        }
        case BossState::dashRecover:
            if (boss.timer <= 0) afterBossAttack();
            break;
        case BossState::leapCrouch:
            if (boss.timer <= 0) {
                double target = clampd(px, arenaMinX + 18, arenaMaxX - 18);
                boss.leapTargetX = target;
                double T = boss.phase == 2 ? 0.72 : 0.80;
                double g = 1100;
                double y0 = boss.pos.y;
                boss.vel.dy = (arenaFloorY - y0 - 0.5 * g * T * T) / T;
                boss.vel.dx = (target - boss.pos.x) / T;
                boss.state = BossState::leapAir; boss.stateTime = 0; boss.timer = 1.4; boss.swingHitPlayer = false;
                burst({boss.pos.x, arenaFloorY - 2}, 12, {rgb(0x8A6A7A), rgb(0x5A4355), rgb(0xFFB06A)}, 25, 90, 0.2, 0.45, 1, 3, 80, ParticleKind::dust);
                play(SoundEffect::jump);
            }
            break;
        case BossState::leapAir: {
            boss.vel.dy += 1100 * d;
            boss.pos.x += boss.vel.dx * d;
            boss.pos.y += boss.vel.dy * d;
            boss.pos.x = clampd(boss.pos.x, arenaMinX + 12, arenaMaxX - 12);
            if (!boss.swingHitPlayer && boss.vel.dy > -80 && boss.box().inset(1, 1).intersects(player.box().inset(1, 1))) {
                boss.swingHitPlayer = true;
                resolvePlayerHit(1, boss.pos.x, boss.pos.y - 20, true, true);
            }
            if (boss.pos.y >= arenaFloorY && boss.vel.dy > 0) {
                boss.pos.y = arenaFloorY; boss.vel = {0, 0};
                boss.state = BossState::leapRecover; boss.stateTime = 0; boss.timer = boss.phase == 2 ? 0.58 : 0.82;
                boss.swingHitPlayer = false;
                onBossLand();
            }
            break;
        }
        case BossState::leapRecover:
            if (boss.timer <= 0) afterBossAttack();
            break;
        case BossState::volleyWindup:
            if (boss.timer <= 0) {
                fireBossVolley();
                boss.state = BossState::volleyRecover; boss.stateTime = 0; boss.timer = boss.phase == 2 ? 0.48 : 0.62;
                play(SoundEffect::bossCast);
            }
            break;
        case BossState::volleyRecover:
            if (boss.timer <= 0) afterBossAttack();
            break;
        default: break;
    }

    if (boss.pendingPhaseShift && boss.state != BossState::leapAir && boss.state != BossState::dying && boss.state != BossState::dead) startPhaseShift();

    if (bossContactDamaging() && boss.contactCooldown <= 0 && !player.dead) {
        if (boss.box().inset(2, 2).intersects(player.box().inset(2, 2))) {
            HitOutcome outcome = resolvePlayerHit(1, boss.pos.x, boss.pos.y - 20, true, true);
            if (outcome == HitOutcome::blocked) boss.contactCooldown = 0.65;
            else if (outcome == HitOutcome::damaged) boss.contactCooldown = 0.8;
            else boss.contactCooldown = 0.2;
        }
    }
    boss.hpChip += (double(boss.hp) - boss.hpChip) * std::min(1.0, 4.0 * d);
}

inline bool Game::bossContactDamaging() const {
    if (!(boss.alive && boss.active)) return false;
    switch (boss.state) {
        case BossState::idle: case BossState::dashActive: case BossState::leapAir: case BossState::dashWindup: return true;
        default: return false;
    }
}

inline Rect Game::bossCleaveHitbox() const {
    double nearX = boss.pos.x + double(boss.facing) * 14;
    double farX = boss.pos.x + double(boss.facing) * 84;
    double minX = std::min(nearX, farX) - 12;
    double maxX = std::max(nearX, farX) + 12;
    return {minX, boss.pos.y - 66, maxX - minX, 68};
}

inline Rect Game::bossDashHitbox() const {
    double x0 = boss.pos.x + double(boss.facing) * 6;
    double x1 = boss.pos.x + double(boss.facing) * 48;
    return {std::min(x0, x1), boss.pos.y - 48, std::fabs(x1 - x0), 48};
}

inline void Game::damageBoss(int amount, bool reflected) {
    if (!boss.canBeHit()) return;
    boss.hp = std::max(0, boss.hp - amount);
    boss.flash = 0.14; boss.invuln = reflected ? 0.16 : 0.08;
    double px = boss.pos.x + rng.range(-8, 8);
    double py = boss.pos.y - rng.range(14, 40);
    Point point{px, py};
    if (reflected) burst(point, 18, {rgb(0x8DF4FF), rgb(0xFFE08A), rgb(0xFFFFFF), rgb(0x9C62FF)}, 35, 150, 0.2, 0.5, 1, 3, 120, ParticleKind::spark);
    else burst(point, 12, {rgb(0xFFFFFF), rgb(0xFFD36A), rgb(0xFF7A4A)}, 35, 150, 0.2, 0.5, 1, 3, 120, ParticleKind::spark);
    addShake(reflected ? 5 : 2.8, 0.2);
    hitstop = std::max(hitstop, reflected ? 0.06 : 0.04);
    play(reflected ? SoundEffect::reflect : SoundEffect::bossHit);
    if (boss.hp <= 0) { startBossDeath(); return; }
    if (boss.phase == 1 && boss.hp <= boss.maxHp / 2) {
        if (boss.state == BossState::leapAir) boss.pendingPhaseShift = true;
        else startPhaseShift();
    }
}

inline void Game::startBossDeath() {
    boss.hp = 0; boss.alive = false; boss.active = true; boss.state = BossState::dying;
    boss.timer = 2.15; boss.stateTime = 0; boss.deathFxTimer = 0; boss.vel = {0, 0}; boss.pos.y = arenaFloorY;
    addShake(9, 0.6); hitstop = 0.14;
    player.iFrames = std::max(player.iFrames, 4.0);
    std::vector<Projectile> kept;
    for (const Projectile &pr : projectiles) {
        if (pr.friendly) kept.push_back(pr); else spawnPuff(pr.pos, rgb(0xFF8A4A));
    }
    projectiles = kept;
    play(SoundEffect::bossDeath);
}

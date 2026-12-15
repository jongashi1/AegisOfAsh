// Aegis of Ash — enemy AI, projectile resolution and particles.
#pragma once
// Included at the end of game.hpp.

inline Rect Game::enemyBodyBox(const Enemy &e) const {
    if (e.kind == EnemyKind::bat) return {e.pos.x - 5, e.pos.y - 4, 10, 8};
    if (e.state == EnemyState::dead) return {0, 0, 0, 0};
    return {e.pos.x - e.w * 0.5, e.pos.y - e.h, e.w, e.h};
}

inline void Game::updateEnemies(double dt) {
    for (size_t i = 0; i < enemies.size(); ++i) {
        if (enemies[i].isGone) continue;
        switch (enemies[i].kind) {
            case EnemyKind::husk: updateHusk(int(i), dt); break;
            case EnemyKind::bat: updateBat(int(i), dt); break;
            case EnemyKind::sentinel: updateSentinel(int(i), dt); break;
        }
    }
    for (size_t i = 0; i < enemies.size(); ++i) {
        if (!enemies[i].isGone && enemies[i].state != EnemyState::dead) resolveEnemyContact(int(i));
    }
    enemies.erase(std::remove_if(enemies.begin(), enemies.end(), [](const Enemy &e) { return e.isGone; }), enemies.end());
}

inline void Game::enemyCommonTimers(int i, double dt) {
    enemies[i].animTime += dt;
    enemies[i].stateTime += dt;
    if (enemies[i].flash > 0) enemies[i].flash = std::max(0.0, enemies[i].flash - dt);
    if (enemies[i].cooldown > 0) enemies[i].cooldown = std::max(0.0, enemies[i].cooldown - dt);
    if (enemies[i].contactCooldown > 0) enemies[i].contactCooldown = std::max(0.0, enemies[i].contactCooldown - dt);
}

inline void Game::updateHusk(int i, double dt) {
    enemyCommonTimers(i, dt);
    const double d = dt;
    if (enemies[i].state == EnemyState::dead) {
        enemies[i].deadTimer -= dt;
        if (enemies[i].deadTimer <= 0) enemies[i].isGone = true;
        return;
    }
    if (enemies[i].state == EnemyState::hurt) {
        enemies[i].timer -= dt;
        enemies[i].vel.dy += gravity * d;
        enemies[i].vel.dx *= std::exp(-4.0 * dt);
        Point pos = enemies[i].pos; Vec vel = enemies[i].vel;
        auto res = moveBody(pos, vel, enemies[i].w, enemies[i].h, d, map);
        enemies[i].pos = pos; enemies[i].vel = vel; enemies[i].onGround = res.onGround;
        if (enemies[i].timer <= 0) { enemies[i].state = EnemyState::patrol; enemies[i].stateTime = 0; }
        return;
    }
    switch (enemies[i].state) {
        case EnemyState::windup: {
            enemies[i].timer -= dt;
            enemies[i].vel.dx = 0;
            enemies[i].vel.dy += gravity * d;
            Point pos = enemies[i].pos; Vec vel = enemies[i].vel;
            auto res = moveBody(pos, vel, enemies[i].w, enemies[i].h, d, map);
            enemies[i].pos = pos; enemies[i].vel = vel; enemies[i].onGround = res.onGround;
            if (enemies[i].timer <= 0) {
                enemies[i].state = EnemyState::lunge; enemies[i].stateTime = 0; enemies[i].timer = 0.22;
                enemies[i].vel.dx = double(enemies[i].facing) * 148;
                if (enemies[i].facing > 0) enemies[i].pos.x += 2; else enemies[i].pos.x -= 2;
                play(SoundEffect::dodge);
                spawnDust({enemies[i].pos.x, enemies[i].pos.y}, 3, -enemies[i].facing);
            }
            return;
        }
        case EnemyState::lunge: {
            enemies[i].timer -= dt;
            enemies[i].vel.dy += gravity * d;
            Point pos = enemies[i].pos; Vec vel = enemies[i].vel;
            auto res = moveBody(pos, vel, enemies[i].w, enemies[i].h, d, map);
            enemies[i].pos = pos; enemies[i].vel = vel; enemies[i].onGround = res.onGround;
            enemies[i].contactCooldown = 0;
            if (res.hitWall || enemies[i].timer <= 0) {
                enemies[i].state = EnemyState::recover; enemies[i].stateTime = 0; enemies[i].timer = 0.42; enemies[i].vel.dx = 0;
            }
            return;
        }
        case EnemyState::recover: {
            enemies[i].timer -= dt;
            enemies[i].vel.dx *= std::exp(-9.0 * dt);
            enemies[i].vel.dy += gravity * d;
            Point pos = enemies[i].pos; Vec vel = enemies[i].vel;
            auto res = moveBody(pos, vel, enemies[i].w, enemies[i].h, d, map);
            enemies[i].pos = pos; enemies[i].vel = vel; enemies[i].onGround = res.onGround;
            if (enemies[i].timer <= 0) { enemies[i].state = EnemyState::patrol; enemies[i].stateTime = 0; }
            return;
        }
        default: break;
    }
    double px = player.pos.x, py = player.pos.y;
    double ex = enemies[i].pos.x, ey = enemies[i].pos.y;
    double dx = px - ex, dy = py - ey;
    bool aggro = !player.dead && std::fabs(dx) < 125 && std::fabs(dy) < 46;
    if (aggro) {
        enemies[i].state = EnemyState::chase;
        if (std::fabs(dx) > 4) enemies[i].facing = dx > 0 ? 1 : -1;
        if (std::fabs(dx) > 38) {
            enemies[i].vel.dx = double(enemies[i].facing) * 50;
        } else {
            enemies[i].vel.dx = 0;
            if (enemies[i].cooldown <= 0 && std::fabs(dy) < 32) {
                enemies[i].state = EnemyState::windup; enemies[i].stateTime = 0;
                enemies[i].timer = 0.38; enemies[i].cooldown = 0.95; enemies[i].vel.dx = 0;
                return;
            }
        }
    } else {
        if (enemies[i].state == EnemyState::chase) enemies[i].stateTime = 0;
        enemies[i].state = EnemyState::patrol;
        if (ex <= enemies[i].patrolMinX + 2) enemies[i].facing = 1;
        else if (ex >= enemies[i].patrolMaxX - 2) enemies[i].facing = -1;
        enemies[i].vel.dx = double(enemies[i].facing) * 25;
    }
    enemies[i].vel.dy += gravity * d;
    Point pos = enemies[i].pos; Vec vel = enemies[i].vel;
    auto res = moveBody(pos, vel, enemies[i].w, enemies[i].h, d, map);
    if (res.hitWall && enemies[i].state == EnemyState::patrol) { enemies[i].facing = -enemies[i].facing; enemies[i].vel.dx = 0; }
    double x = pos.x;
    if (enemies[i].state == EnemyState::chase) x = clampd(x, enemies[i].patrolMinX, enemies[i].patrolMaxX);
    else {
        if (x < enemies[i].patrolMinX) { x = enemies[i].patrolMinX; enemies[i].facing = 1; }
        if (x > enemies[i].patrolMaxX) { x = enemies[i].patrolMaxX; enemies[i].facing = -1; }
    }
    enemies[i].pos = {x, pos.y}; enemies[i].vel = vel; enemies[i].onGround = res.onGround;
}

inline void Game::updateSentinel(int i, double dt) {
    enemyCommonTimers(i, dt);
    const double d = dt;
    if (enemies[i].state == EnemyState::dead) {
        enemies[i].deadTimer -= dt;
        if (enemies[i].deadTimer <= 0) enemies[i].isGone = true;
        return;
    }
    if (enemies[i].state == EnemyState::hurt) {
        enemies[i].timer -= dt;
        enemies[i].vel.dx = 0; enemies[i].vel.dy += gravity * d;
        Point pos = enemies[i].pos; Vec vel = enemies[i].vel;
        moveBody(pos, vel, enemies[i].w, enemies[i].h, d, map);
        enemies[i].pos = pos; enemies[i].vel = vel;
        if (enemies[i].timer <= 0) { enemies[i].state = EnemyState::patrol; enemies[i].stateTime = 0; }
        return;
    }
    enemies[i].vel.dx = 0; enemies[i].vel.dy += gravity * d;
    Point pos = enemies[i].pos; Vec vel = enemies[i].vel;
    auto res = moveBody(pos, vel, enemies[i].w, enemies[i].h, d, map);
    enemies[i].pos = pos; enemies[i].vel = vel; enemies[i].onGround = res.onGround;
    if (enemies[i].state == EnemyState::aim) {
        enemies[i].timer -= dt;
        if (enemies[i].timer > 0.14) {
            if (std::fabs(player.pos.x - enemies[i].pos.x) > 3) enemies[i].facing = player.pos.x > enemies[i].pos.x ? 1 : -1;
        }
        if (enemies[i].timer <= 0) {
            fireSentinelBolt(i);
            enemies[i].state = EnemyState::fireRecover; enemies[i].stateTime = 0; enemies[i].timer = 0.36; enemies[i].cooldown = 1.95;
        }
        return;
    }
    if (enemies[i].state == EnemyState::fireRecover) {
        enemies[i].timer -= dt;
        if (enemies[i].timer <= 0) { enemies[i].state = EnemyState::patrol; enemies[i].stateTime = 0; }
        return;
    }
    double dx = player.pos.x - enemies[i].pos.x, dy = player.pos.y - enemies[i].pos.y;
    if (!player.dead && std::fabs(dx) < 195 && std::fabs(dy) < 110) {
        enemies[i].facing = dx > 0 ? 1 : -1;
        if (enemies[i].cooldown <= 0 && sentinelHasLineOfSight(enemies[i])) {
            enemies[i].state = EnemyState::aim; enemies[i].stateTime = 0; enemies[i].timer = 0.62;
        }
    }
}

inline bool Game::sentinelHasLineOfSight(const Enemy &e) const {
    Point muzzle{e.pos.x + double(e.facing) * 5, e.pos.y - 14};
    Point target = player.center();
    double dx = target.x - muzzle.x, dy = target.y - muzzle.y;
    double dist = std::hypot(dx, dy);
    if (dist < 1) return true;
    int steps = int(dist / 6);
    if (steps > 1) {
        for (int s = 1; s < steps; ++s) {
            double t = double(s) / double(steps);
            if (map.isSolidAtWorld(muzzle.x + dx * t, muzzle.y + dy * t)) return false;
        }
    }
    return true;
}

inline void Game::fireSentinelBolt(int i) {
    const Enemy &e = enemies[i];
    Point muzzle{e.pos.x + double(e.facing) * 7, e.pos.y - 14};
    Point target = player.center();
    double dx = target.x - muzzle.x, dy = target.y - muzzle.y;
    double len = std::max(0.001, std::hypot(dx, dy));
    double speed = 118;
    Vec v{dx / len * speed, dy / len * speed};
    projectiles.push_back(makeProjectile(muzzle, v, 3, false, ProjectileKind::bolt, 1, true, 3.2));
    burst(muzzle, 6, {rgb(0xFF8A4A), rgb(0xFFE08A), rgb(0xFFFFFF)}, 25, 80, 0.12, 0.28, 1, 2, 0, ParticleKind::spark);
    play(SoundEffect::bossCast);
}

inline void Game::integrateBat(int i, double dt) {
    double nx = enemies[i].pos.x + enemies[i].vel.dx * dt;
    double ny = enemies[i].pos.y + enemies[i].vel.dy * dt;
    double minX = enemies[i].patrolMinX - 12, maxX = enemies[i].patrolMaxX + 12;
    double x = nx, y = ny;
    if (map.isSolidAtWorld(nx + (enemies[i].vel.dx > 0 ? 5 : -5), enemies[i].pos.y) || nx < minX || nx > maxX) {
        enemies[i].vel.dx *= -0.7; x = enemies[i].pos.x;
    }
    if (map.isSolidAtWorld(x, ny + (enemies[i].vel.dy > 0 ? 5 : -5))) {
        enemies[i].vel.dy *= -0.7; y = enemies[i].pos.y;
    }
    enemies[i].pos = {x, y};
}

inline void Game::updateBat(int i, double dt) {
    enemyCommonTimers(i, dt);
    const double d = dt;
    if (enemies[i].state == EnemyState::dead) {
        enemies[i].deadTimer -= dt;
        enemies[i].vel.dy += 340 * d;
        enemies[i].pos.x += enemies[i].vel.dx * d;
        enemies[i].pos.y += enemies[i].vel.dy * d;
        if (enemies[i].deadTimer <= 0) enemies[i].isGone = true;
        return;
    }
    if (enemies[i].state == EnemyState::hurt) {
        enemies[i].timer -= dt;
        enemies[i].pos.x += enemies[i].vel.dx * d;
        enemies[i].pos.y += enemies[i].vel.dy * d;
        enemies[i].vel.dx *= std::exp(-5.0 * dt);
        enemies[i].vel.dy *= std::exp(-5.0 * dt);
        if (enemies[i].timer <= 0) { enemies[i].state = EnemyState::retreat; enemies[i].stateTime = 0; enemies[i].cooldown = 0.8; }
        return;
    }
    double px = player.center().x, py = player.center().y;
    double dx = px - enemies[i].pos.x, dy = py - enemies[i].pos.y;
    double distToPlayer = std::hypot(dx, dy);
    if (enemies[i].state == EnemyState::hover) {
        double t = enemies[i].animTime + enemies[i].phase;
        double cx = enemies[i].home.x + std::sin(t * 1.25 + enemies[i].phase) * 14;
        double cy = enemies[i].home.y + std::sin(t * 2.15) * 7;
        double k = std::min(1.0, 4.5 * dt);
        enemies[i].pos.x += (cx - enemies[i].pos.x) * k;
        enemies[i].pos.y += (cy - enemies[i].pos.y) * k;
        enemies[i].vel = {0, 0};
        enemies[i].facing = px >= enemies[i].pos.x ? 1 : -1;
        if (!player.dead && distToPlayer < 138 && enemies[i].cooldown <= 0) {
            enemies[i].state = EnemyState::swoop; enemies[i].stateTime = 0; enemies[i].timer = 1.45;
            double len = std::max(1.0, distToPlayer);
            enemies[i].vel = {dx / len * 72, dy / len * 72};
            play(SoundEffect::dodge);
        }
    } else if (enemies[i].state == EnemyState::swoop) {
        enemies[i].timer -= dt;
        double leadX = px + player.vel.dx * 0.10;
        double leadY = py - 4 + player.vel.dy * 0.06;
        double dirX = leadX - enemies[i].pos.x, dirY = leadY - enemies[i].pos.y;
        double len = std::max(0.001, std::hypot(dirX, dirY));
        dirX /= len; dirY /= len;
        enemies[i].vel.dx += dirX * 320 * d;
        enemies[i].vel.dy += dirY * 320 * d;
        double speed = std::hypot(enemies[i].vel.dx, enemies[i].vel.dy);
        double cap = 94;
        if (speed > cap) { enemies[i].vel.dx *= cap / speed; enemies[i].vel.dy *= cap / speed; }
        enemies[i].facing = enemies[i].vel.dx >= 0 ? 1 : -1;
        integrateBat(i, dt);
        if (enemies[i].timer <= 0) { enemies[i].state = EnemyState::retreat; enemies[i].stateTime = 0; }
    } else if (enemies[i].state == EnemyState::retreat) {
        double hx = enemies[i].home.x - enemies[i].pos.x, hy = enemies[i].home.y - enemies[i].pos.y;
        double len = std::max(0.001, std::hypot(hx, hy));
        double tvx = hx / len * 78, tvy = hy / len * 78;
        enemies[i].vel.dx += (tvx - enemies[i].vel.dx) * std::min(1.0, 6.0 * d);
        enemies[i].vel.dy += (tvy - enemies[i].vel.dy) * std::min(1.0, 6.0 * d);
        enemies[i].facing = enemies[i].vel.dx >= 0 ? 1 : -1;
        integrateBat(i, dt);
        if (std::hypot(enemies[i].pos.x - enemies[i].home.x, enemies[i].pos.y - enemies[i].home.y) < 9 || enemies[i].stateTime > 3.2) {
            enemies[i].state = EnemyState::hover; enemies[i].stateTime = 0; enemies[i].cooldown = 1.35;
        }
    }
}

inline void Game::resolveEnemyContact(int i) {
    if (enemies[i].contactCooldown > 0 || player.dead) return;
    Enemy e = enemies[i];
    Rect eb = enemyBodyBox(e).inset(1, 1);
    Rect pb = player.box().inset(2, 2);
    if (!eb.intersects(pb)) return;
    double sourceX = e.pos.x, sourceY = e.pos.y - (e.kind == EnemyKind::bat ? 0 : 8);
    HitOutcome outcome = resolvePlayerHit(1, sourceX, sourceY, true, false);
    if (outcome == HitOutcome::blocked) {
        enemies[i].contactCooldown = 0.65;
        double dir = e.pos.x >= player.pos.x ? 1 : -1;
        if (e.kind == EnemyKind::bat) {
            enemies[i].vel.dx = dir * 120; enemies[i].vel.dy = -40;
            enemies[i].state = EnemyState::retreat; enemies[i].timer = 0; enemies[i].stateTime = 0;
        } else if (e.kind == EnemyKind::husk) {
            if (enemies[i].state != EnemyState::hurt) {
                enemies[i].state = EnemyState::recover; enemies[i].timer = 0.5; enemies[i].stateTime = 0; enemies[i].vel.dx = dir * 95;
            }
        }
    } else if (outcome == HitOutcome::damaged) {
        enemies[i].contactCooldown = 0.75;
    } else {
        enemies[i].contactCooldown = 0.25;
    }
}

inline void Game::damageEnemy(int i, int amount, double fromX) {
    if (i < 0 || i >= int(enemies.size())) return;
    Enemy e = enemies[i];
    if (e.state == EnemyState::dead || e.isGone) return;
    enemies[i].hp = std::max(0, e.hp - amount);
    enemies[i].flash = 0.13;
    enemies[i].contactCooldown = std::max(enemies[i].contactCooldown, 0.25);
    double dir = e.pos.x >= fromX ? 1 : -1;
    Point hitPoint{e.pos.x - dir * 2, e.pos.y - (e.kind == EnemyKind::bat ? 0 : 11)};
    if (e.kind == EnemyKind::bat) burst(hitPoint, 9, {rgb(0xFFD36A), rgb(0xFF7A3C), rgb(0xFFFFFF)}, 35, 130, 0.16, 0.36, 1, 2, 140, ParticleKind::spark);
    else burst(hitPoint, 9, {rgb(0xFFFFFF), rgb(0xFFC56A), rgb(0xFF7A5A)}, 35, 130, 0.16, 0.36, 1, 2, 140, ParticleKind::spark);
    if (enemies[i].hp <= 0) {
        enemies[i].state = EnemyState::dead; enemies[i].stateTime = 0; enemies[i].deadTimer = 0.42;
        if (e.kind == EnemyKind::bat) enemies[i].vel = {dir * 90, -50};
        stats.kills += 1;
        burst({e.pos.x, e.pos.y - 8}, 22, {rgb(0xFFE08A), rgb(0xFF8A3C), rgb(0xB33A3A), rgb(0xFFFFFF), rgb(0x4A3552)}, 25, 120, 0.35, 0.8, 1, 3, 110, ParticleKind::ember);
        addShake(2.6, 0.18);
        play(SoundEffect::hit);
        return;
    }
    if (e.kind == EnemyKind::husk) {
        enemies[i].state = EnemyState::hurt; enemies[i].stateTime = 0; enemies[i].timer = 0.22;
        enemies[i].vel.dx = dir * 125; enemies[i].vel.dy = -65; enemies[i].facing = dir > 0 ? -1 : 1;
    } else if (e.kind == EnemyKind::bat) {
        enemies[i].state = EnemyState::hurt; enemies[i].stateTime = 0; enemies[i].timer = 0.22;
        enemies[i].vel.dx = dir * 150; enemies[i].vel.dy = -28;
    } else {
        enemies[i].state = EnemyState::hurt; enemies[i].stateTime = 0; enemies[i].timer = 0.25; enemies[i].vel.dx = 0;
    }
    play(SoundEffect::hit);
}

inline std::optional<Point> Game::nearestReflectTarget(Point point) const {
    if (boss.active && boss.alive) return boss.center();
    std::optional<Point> best;
    double bestD = 1e300;
    for (const Enemy &e : enemies) {
        if (e.state == EnemyState::dead || e.isGone) continue;
        Point p = e.kind == EnemyKind::bat ? e.pos : Point{e.pos.x, e.pos.y - 10};
        double dist = std::hypot(p.x - point.x, p.y - point.y);
        if (dist < bestD) { bestD = dist; best = p; }
    }
    return best;
}

inline void Game::updateProjectiles(double dt) {
    const double d = dt;
    size_t i = 0;
    while (i < projectiles.size()) {
        Projectile pr = projectiles[i];
        pr.age += dt; pr.life -= dt; pr.anim += dt;
        bool remove = pr.life <= 0;
        if (pr.kind == ProjectileKind::shockwave) {
            pr.pos.x += pr.vel.dx * d;
            if (pr.age > 0.04) {
                double ahead = pr.pos.x + (pr.vel.dx > 0 ? 9 : -9);
                if (map.isSolidAtWorld(ahead, pr.pos.y)) {
                    remove = true;
                    burst(pr.pos, 7, {rgb(0xFF9B4A), rgb(0xFFE08A), rgb(0x6A3A55)}, 20, 80, 0.2, 0.45, 1, 2, 80, ParticleKind::spark);
                }
            }
        } else {
            pr.pos.x += pr.vel.dx * d;
            pr.pos.y += pr.vel.dy * d;
            int c = int(std::floor(pr.pos.x / LevelMap::tile)), r = int(std::floor(pr.pos.y / LevelMap::tile));
            if (map.isSolid(c, r)) {
                remove = true;
                if (pr.friendly) burst(pr.pos, 6, {rgb(0x8DF4FF), rgb(0xFFE08A), rgb(0xFFFFFF)}, 20, 75, 0.15, 0.35, 1, 2, 80, ParticleKind::spark);
                else burst(pr.pos, 6, {rgb(0xFF9B4A), rgb(0xFFE08A), rgb(0xFF6B4A)}, 20, 75, 0.15, 0.35, 1, 2, 80, ParticleKind::spark);
            }
        }
        if (!remove) {
            Rect hitRect;
            if (pr.kind == ProjectileKind::shockwave) hitRect = {pr.pos.x - 8, arenaFloorY - 24, 16, 24};
            else {
                double r = pr.radius + 2;
                hitRect = {pr.pos.x - r, pr.pos.y - r, r * 2, r * 2};
            }
            if (!pr.friendly) {
                if (hitRect.intersects(player.box().inset(-1, -1)) && !player.dead) {
                    double sourceX = pr.kind == ProjectileKind::shockwave ? pr.pos.x : pr.pos.x - pr.vel.dx * 0.08;
                    HitOutcome outcome = resolvePlayerHit(pr.damage, sourceX, pr.pos.y, true, true, pr.kind != ProjectileKind::shockwave);
                    if (outcome == HitOutcome::blocked) {
                        if (player.shieldUpgraded && pr.reflectable) {
                            pr.friendly = true; pr.damage = 2; pr.life = 3.2; pr.age = 0;
                            double speed = 196;
                            if (auto target = nearestReflectTarget(pr.pos)) {
                                double dx = target->x - pr.pos.x, dy = target->y - pr.pos.y;
                                double len = std::max(0.001, std::hypot(dx, dy));
                                pr.vel = {dx / len * speed, dy / len * speed};
                            } else {
                                pr.vel = {double(player.facing) * speed, -24};
                            }
                            pr.radius += 1;
                            burst(pr.pos, 14, {rgb(0x8DF4FF), rgb(0xFFE9A8), rgb(0xFFFFFF)}, 30, 120, 0.2, 0.45, 1, 2, 0, ParticleKind::spark);
                            addShake(2.5, 0.18);
                            play(SoundEffect::reflect);
                            pr.pos.x += double(player.facing) * 8;
                        } else {
                            remove = true;
                            burst(pr.pos, 10, {rgb(0xFFE9A8), rgb(0xFFB06A), rgb(0xFFFFFF)}, 25, 90, 0.15, 0.35, 1, 2, 160, ParticleKind::spark);
                        }
                    } else if (outcome == HitOutcome::damaged) {
                        remove = true;
                    }
                }
            } else {
                bool didHit = false;
                for (size_t ei = 0; ei < enemies.size(); ++ei) {
                    if (enemies[ei].isGone || enemies[ei].state == EnemyState::dead) continue;
                    if (hitRect.intersects(enemyBodyBox(enemies[ei]))) {
                        damageEnemy(int(ei), pr.damage, pr.pos.x - pr.vel.dx * 0.05);
                        didHit = true; break;
                    }
                }
                if (!didHit && boss.canBeHit() && hitRect.intersects(boss.box().inset(1, 1))) {
                    damageBoss(pr.damage, true); didHit = true;
                }
                if (didHit) {
                    remove = true;
                    burst(pr.pos, 12, {rgb(0x8DF4FF), rgb(0xFFE08A), rgb(0xFFFFFF)}, 30, 120, 0.2, 0.45, 1, 2, 60, ParticleKind::spark);
                }
            }
        }
        if (remove) projectiles.erase(projectiles.begin() + std::ptrdiff_t(i));
        else { projectiles[i] = pr; ++i; }
    }
}

// MARK: Particles

inline void Game::addParticle(const Particle &p) {
    if (particles.size() > 650) particles.erase(particles.begin(), particles.begin() + std::ptrdiff_t(particles.size() - 650));
    particles.push_back(p);
}

inline void Game::spawnBurst(Point point, int count, const std::vector<Pixel> &colors, double speedLo, double speedHi,
                             double lifeLo, double lifeHi, int sizeLo, int sizeHi, double gravity, ParticleKind kind) {
    if (colors.empty()) return;
    for (int k = 0; k < count; ++k) {
        double ang = rng.range(0, double(PI) * 2);
        double sp = rng.range(speedLo, speedHi);
        double lf = rng.range(lifeLo, lifeHi);
        Pixel color = colors[size_t(rng.intRange(0, int(colors.size()) - 1))];
        double sz = double(rng.intRange(sizeLo, sizeHi));
        Particle p;
        p.x = point.x; p.y = point.y;
        p.vx = std::cos(ang) * sp; p.vy = std::sin(ang) * sp;
        p.life = lf; p.maxLife = lf; p.color = color; p.size = sz; p.gravity = gravity; p.drag = 1.4; p.kind = kind;
        addParticle(p);
    }
}

inline void Game::spawnDust(Point point, int count, int dir) {
    for (int k = 0; k < count; ++k) {
        double life = rng.range(0.22, 0.42);
        double vx = double(dir) * rng.range(10, 32) + rng.range(-10, 10);
        double xoff = rng.range(-4, 4);
        double vy = rng.range(-26, -8);
        double sz = double(rng.intRange(1, 2));
        Particle p;
        p.x = point.x + xoff; p.y = point.y - 1; p.vx = vx; p.vy = vy;
        p.life = life; p.maxLife = life; p.color = rgb(0x9A90B5); p.size = sz; p.gravity = -10; p.drag = 3.0; p.kind = ParticleKind::dust;
        addParticle(p);
    }
}

inline void Game::spawnPuff(Point point, Pixel color) {
    burst(point, 6, {color, rgb(0xFFFFFF)}, 15, 55, 0.15, 0.32, 1, 2, 0, ParticleKind::spark);
}

inline void Game::spawnClang(Point point, Pixel color) {
    burst(point, 12, {color, rgb(0xFFFFFF), rgb(0xFFD3A0)}, 35, 125, 0.15, 0.34, 1, 2, 180, ParticleKind::spark);
    hitstop = std::max(hitstop, 0.025);
}

inline void Game::updateParticles(double dt) {
    const double d = dt;
    size_t i = 0;
    while (i < particles.size()) {
        particles[i].life -= dt;
        if (particles[i].life <= 0) {
            particles.erase(particles.begin() + std::ptrdiff_t(i));
            continue;
        }
        particles[i].vy += particles[i].gravity * d;
        double drag = std::exp(-particles[i].drag * dt);
        particles[i].vx *= drag;
        double vyDrag = (particles[i].kind == ParticleKind::spark || particles[i].kind == ParticleKind::debris) ? 1.0 : drag;
        particles[i].vy *= vyDrag;
        particles[i].x += particles[i].vx * d;
        particles[i].y += particles[i].vy * d;
        ++i;
    }
}

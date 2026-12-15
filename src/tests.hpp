// Aegis of Ash — automated gameplay checks and the two scripted bots (shared by the headless harness).
#pragma once
#include "render.hpp"
#include <iostream>
#include <sstream>

namespace K {
const int Left = 0, Right = 2, Down = 1, Jump = 49, Attack = 38, Block = 40, Dodge = 37, Interact = 14, Enter = 36, Escape = 53, Restart = 15;
}

inline bool hasKey(const std::vector<int> &keys, int code) { return std::find(keys.begin(), keys.end(), code) != keys.end(); }

inline InputState mkInput(const std::vector<int> &held = {}, const std::vector<int> &press = {}) {
    InputState in;
    in.left = hasKey(held, K::Left); in.right = hasKey(held, K::Right); in.down = hasKey(held, K::Down);
    in.jumpHeld = hasKey(held, K::Jump); in.attackHeld = hasKey(held, K::Attack); in.blockHeld = hasKey(held, K::Block); in.dodgeHeld = hasKey(held, K::Dodge);
    in.jumpPressed = hasKey(press, K::Jump); in.attackPressed = hasKey(press, K::Attack); in.blockPressed = hasKey(press, K::Block); in.dodgePressed = hasKey(press, K::Dodge);
    in.interactPressed = hasKey(press, K::Interact) || hasKey(press, K::Enter);
    in.pausePressed = hasKey(press, K::Escape);
    in.confirmPressed = hasKey(press, K::Enter) || hasKey(press, K::Jump);
    in.restartPressed = hasKey(press, K::Restart);
    return in;
}

inline void stepKeys(Game &g, const std::vector<int> &held = {}, const std::vector<int> &press = {}) { g.step(mkInput(held, press), 1.0 / 60.0); }
inline void settle(Game &g, int frames = 8) { for (int i = 0; i < frames; ++i) stepKeys(g); }
inline int simGame(Game &g, int frames, const std::vector<int> &held = {}, const std::vector<int> &press = {}) {
    int n = 0;
    for (int f = 0; f < frames; ++f) {
        if (g.screen == ScreenState::ending || g.screen == ScreenState::title) break;
        g.step(mkInput(held, f == 0 ? press : std::vector<int>{}), 1.0 / 60.0);
        ++n;
    }
    return n;
}

inline void snapCamera(Game &g) {
    double maxX = double(MapData::width * 16 - 480), maxY = double(MapData::height * 16 - 270);
    g.camera = {clampd(g.player.pos.x + double(g.player.facing) * 22 - 240, 0, maxX), clampd(g.player.pos.y - 166, 0, maxY)};
}

inline void placeAt(Game &g, double x, double y, int facing = 1, bool snap = true) {
    g.player.pos = {x, y}; g.player.vel = {0, 0}; g.player.onGround = true; g.player.facing = facing;
    g.player.iFrames = 0; g.player.hurtTimer = 0; g.player.attackTimer = 0; g.player.attackBuffer = 0; g.player.attackCooldown = 0;
    g.player.dodgeTimer = 0; g.player.dodgeCooldown = 0; g.player.blocking = false; g.player.dropTimer = 0; g.player.guardBroken = 0;
    g.player.guardMeter = 100; g.player.hp = g.player.maxHp; g.player.dead = false;
    if (snap) snapCamera(g);
}

inline Game freshRun(bool enemies = false) {
    Game g; g.startNewRun();
    if (!enemies) g.enemies.clear();
    g.lastZone = zoneForPlayer(g.player.pos.x, g.player.pos.y);
    g.zoneBannerTimer = 0; g.bigBannerTimer = 0; g.toastTimer = 0;
    return g;
}

inline Projectile testBolt(double x, double y, double vx, double vy = 0, ProjectileKind kind = ProjectileKind::bolt, bool reflectable = true) {
    Projectile p; p.pos = {x, y}; p.vel = {vx, vy}; p.radius = 3; p.friendly = false; p.kind = kind; p.damage = 1; p.reflectable = reflectable; p.life = 2.5; return p;
}

struct TestRunner {
    int passed = 0, failed = 0;
    void check(bool cond, const std::string &name, const std::string &detail = "") {
        if (cond) { ++passed; std::cout << "PASS  " << name << "\n"; }
        else { ++failed; std::cout << "FAIL  " << name << "  " << detail << "\n"; }
    }
};

inline bool near(double a, double b, double tol = 0.75) { return std::fabs(a - b) <= tol; }

struct JumpRes { double x = 0, y = 0, peak = 0; bool landed = false; int frames = 0; int hp = 0; };

inline JumpRes jumpTest(Game &g, double startX, double startY, int dir, int holdJump = 34, int maxFrames = 120, int facing = 0) {
    placeAt(g, startX, startY, facing != 0 ? facing : (dir < 0 ? -1 : 1));
    for (int i = 0; i < 3; ++i) stepKeys(g);
    int dirKey = dir > 0 ? K::Right : (dir < 0 ? K::Left : -1);
    double peak = g.player.pos.y; bool landed = false; int frames = 0;
    for (int f = 0; f < maxFrames; ++f) {
        std::vector<int> held, press;
        if (dirKey >= 0) held.push_back(dirKey);
        if (f < holdJump) held.push_back(K::Jump);
        if (f == 0) press.push_back(K::Jump);
        g.step(mkInput(held, press), 1.0 / 60.0);
        peak = std::min(peak, g.player.pos.y); frames = f + 1;
        if (f > 3 && g.player.onGround && g.player.vel.dy >= 0) { landed = true; break; }
    }
    stepKeys(g);
    return JumpRes{g.player.pos.x, g.player.pos.y, peak, landed, frames, g.player.hp};
}

// MARK: - Traversal bot

struct Bot {
    Game &g; bool verbose = true;
    Bot(Game &game, bool v) : g(game), verbose(v) {}
    void step(const std::vector<int> &held = {}, int press = -1) { g.step(mkInput(held, press >= 0 ? std::vector<int>{press} : std::vector<int>{}), 1.0 / 60.0); }
    void settleN(int n = 8) { for (int i = 0; i < n; ++i) step(); }
    bool walk(double target, double tol = 1.6, const std::string &label = "") {
        int frames = 0;
        while (frames < 1400) {
            double dx = target - g.player.pos.x;
            if (std::fabs(dx) <= tol) break;
            double dir = dx > 0 ? 1 : -1, speed = g.player.vel.dx;
            bool sameDir = speed * dir > 0;
            double decel = g.player.onGround ? g.groundFriction : g.airFriction;
            double stopDist = sameDir ? speed * speed / (2 * decel) : 0;
            std::vector<int> held;
            if (std::fabs(dx) > stopDist + 0.5 || std::fabs(speed) < 4) held.push_back(dir > 0 ? K::Right : K::Left);
            step(held); ++frames;
            if (g.player.dead || g.screen != ScreenState::playing) break;
        }
        for (int i = 0; i < 40; ++i) { step(); if (g.player.onGround && std::fabs(g.player.vel.dx) < 0.5) break; }
        bool ok = std::fabs(g.player.pos.x - target) <= std::max(tol * 3.0, 6.5);
        if (verbose && (!ok || g.player.dead)) std::cout << "  [bot] walk " << label << " target=" << target << " ended=(" << g.player.pos.x << ", " << g.player.pos.y << ")\n";
        return ok;
    }
    bool jump(int dir, int holdJump = 34, int dirFrames = -1, const std::string &label = "") {
        int df = dirFrames < 0 ? 600 : dirFrames; bool landed = false;
        for (int f = 0; f < 160; ++f) {
            std::vector<int> held;
            if (dir != 0 && f < df) held.push_back(dir > 0 ? K::Right : K::Left);
            if (f < holdJump) held.push_back(K::Jump);
            step(held, f == 0 ? K::Jump : -1);
            if (f > 3 && g.player.onGround && g.player.vel.dy >= 0) { landed = true; break; }
            if (g.player.dead || g.screen != ScreenState::playing) break;
        }
        for (int i = 0; i < 4; ++i) step();
        if (verbose) std::cout << "  [bot] jump " << label << (landed ? " -> " : " FAILED -> ") << "(" << g.player.pos.x << ", " << g.player.pos.y << ")\n";
        return landed;
    }
    bool dropThrough(const std::string &label = "") {
        step({K::Down, K::Jump}, K::Jump);
        for (int i = 0; i < 40; ++i) step();
        for (int i = 0; i < 4 && !g.player.onGround; ++i) step();
        if (verbose) std::cout << "  [bot] drop " << label << " -> (" << g.player.pos.x << ", " << g.player.pos.y << ")\n";
        return g.player.onGround;
    }
    void attack(const std::string &label = "") { step({}, K::Attack); for (int i = 0; i < 28; ++i) step(); if (verbose) std::cout << "  [bot] attack " << label << "\n"; }
};

inline bool runTraversalBot(bool verbose = true) {
    Game g; g.startNewRun(); g.enemies.clear();
    Bot bot(g, verbose);
    std::vector<std::string> failures;
    auto expect = [&](bool cond, const std::string &name) { if (verbose) std::cout << (cond ? "  ok   " : "  FAIL ") + name + "\n"; if (!cond) failures.push_back(name); };
    int frames = 0;
    while (frames < 900) {
        if (g.player.onGround && std::fabs(g.player.pos.y - 640) < 1 && g.player.pos.x > 430 && g.player.pos.x >= 520) break;
        bot.step({K::Right}); ++frames; if (g.player.dead) break;
    }
    bot.settleN(6);
    expect(g.player.hp == g.player.maxHp, "shaft fall costs no health");
    expect(std::fabs(g.player.pos.y - 640) < 1 && g.player.pos.x > 500 && g.player.pos.x < 560, "lands safely before the catacomb spikes");
    bot.walk(543, 1.6, "spike take-off"); bot.jump(1, 34, -1, "spike jump");
    expect(std::fabs(g.player.pos.y - 640) < 1 && g.player.pos.x > 628 && g.player.pos.x < 700, "clears the first spike bed");
    expect(g.player.hp == g.player.maxHp, "spike jump costs no health");
    bot.walk(722, 1.6, "dais approach"); bot.jump(1, 34, -1, "dais hop");
    expect(std::fabs(g.player.pos.y - 608) < 1, "hops onto the whetstone dais");
    bot.walk(792, 2, "whetstone"); bot.settleN(6);
    expect(g.player.swordUpgraded, "Emberbrand collected through normal play");
    bot.walk(642, 2, "spike right side"); bot.jump(-1, 34, -1, "spike jump back");
    expect(g.player.hp == g.player.maxHp, "return spike jump costs no health");
    bot.walk(385, 2, "catacomb ladder");
    expect(std::fabs(g.player.pos.x - 384) < 13 && std::fabs(g.player.pos.y - 640) < 1, "stands under the catacomb ladder");
    bot.jump(0, 34, -1, "ladder 1"); expect(std::fabs(g.player.pos.y - 592) < 1, "catacomb ladder 1");
    bot.jump(0, 34, -1, "ladder 2"); expect(std::fabs(g.player.pos.y - 544) < 1, "catacomb ladder 2");
    bot.jump(0, 34, -1, "ladder 3"); expect(std::fabs(g.player.pos.y - 496) < 1, "catacomb ladder 3");
    bot.jump(1, 34, -1, "ladder exit"); expect(std::fabs(g.player.pos.y - 480) < 1 && g.player.pos.x > 420, "climbs out of the catacomb shaft");
    bot.walk(562, 2, "cracked wall"); bot.attack("cracked wall");
    bool w1 = true; for (int r = 27; r <= 29; ++r) for (int c = 36; c <= 37; ++c) if (g.map.rawTile(c, r) != Tile::empty) w1 = false;
    expect(w1, "Emberbrand opens the Ramparts wall");
    bot.walk(692, 2, "ramparts block"); bot.jump(1, 34, -1, "ramparts block jump");
    expect(std::fabs(g.player.pos.y - 480) < 1 && g.player.pos.x > 740, "jumps over the rampart block");
    bot.walk(882, 2, "cracked gate"); bot.attack("cracked gate");
    bool w2 = true; for (int r = 27; r <= 29; ++r) for (int c = 56; c <= 57; ++c) if (g.map.rawTile(c, r) != Tile::empty) w2 = false;
    expect(w2, "Emberbrand opens the gatehouse gate");
    frames = 0;
    while (frames < 700) {
        if (g.bgZone == Zone::reliquary && g.player.onGround && g.player.pos.y >= 505 && g.player.pos.y <= 518) break;
        bot.step({K::Right}); ++frames; if (g.player.dead) break;
    }
    bot.settleN(4);
    expect(g.bgZone == Zone::reliquary && std::fabs(g.player.pos.y - 512) < 1, "falls through the gate onto the top reliquary rung");
    expect(g.player.hp == g.player.maxHp, "reliquary drop costs no health");
    bot.dropThrough("reliquary rung 1"); expect(std::fabs(g.player.pos.y - 544) < 1, "drops from rung 1 to rung 2");
    bot.dropThrough("reliquary rung 2"); expect(std::fabs(g.player.pos.y - 592) < 1, "drops from rung 2 to rung 3");
    bot.dropThrough("reliquary rung 3"); expect(std::fabs(g.player.pos.y - 640) < 1, "drops from rung 3 to the reliquary floor");
    bot.walk(1016, 2, "reliquary block"); bot.jump(1, 34, 22, "reliquary block");
    if (std::fabs(g.player.pos.y - 608) > 1) { bot.walk(1122, 2, "pocket"); bot.jump(-1, 34, 10, "pocket to block"); }
    expect(std::fabs(g.player.pos.y - 608) < 1 && g.player.pos.x > 1056 && g.player.pos.x < 1108, "stands on the reliquary block");
    bot.jump(1, 34, 18, "spike bridge");
    expect(std::fabs(g.player.pos.y - 576) < 1 && g.player.pos.x > 1104 && g.player.pos.x < 1200, "lands on the bridge above the second spike bed");
    expect(g.motes[2].collected, "bridge jump collects the reliquary ember mote");
    bot.walk(1210, 2, "dais from bridge"); expect(std::fabs(g.player.pos.y - 624) < 1 && g.player.pos.x > 1200, "steps off the bridge onto the Aegis dais");
    bot.walk(1232, 2, "aegis core"); bot.settleN(6); expect(g.player.shieldUpgraded, "Aegis Core collected through normal play");
    bot.walk(1184, 2, "pocket before spikes"); expect(std::fabs(g.player.pos.y - 640) < 1 && g.player.pos.x > 1164 && g.player.pos.x < 1204, "drops into the safe pocket beside the spikes");
    bot.jump(-1, 34, -1, "back over spikes");
    if (std::fabs(g.player.pos.y - 608) > 1) { bot.walk(1122, 2, "pocket retry"); bot.jump(-1, 34, 10, "pocket to block retry"); }
    expect(std::fabs(g.player.pos.y - 608) < 1, "lands back on the reliquary block");
    bot.walk(1034, 2, "ladder side"); expect(std::fabs(g.player.pos.y - 640) < 1 && g.player.pos.x < 1052, "returns to the lower reliquary floor");
    bot.walk(912, 2, "reliquary ladder"); expect(std::fabs(g.player.pos.x - 912) < 12 && std::fabs(g.player.pos.y - 640) < 1, "stands under the reliquary ladder");
    bot.jump(0, 34, -1, "reliquary ladder 1"); expect(std::fabs(g.player.pos.y - 592) < 1, "reliquary ladder 1");
    bot.jump(0, 34, -1, "reliquary ladder 2"); expect(std::fabs(g.player.pos.y - 544) < 1, "reliquary ladder 2");
    bot.jump(0, 34, -1, "reliquary ladder 3"); expect(std::fabs(g.player.pos.y - 512) < 1, "reliquary ladder 3");
    bot.jump(1, 34, -1, "reliquary ledge"); expect(std::fabs(g.player.pos.y - 480) < 1 && g.player.pos.x > 928, "climbs out onto the gatehouse ledge");
    bot.walk(934, 2, "ledge edge"); bot.jump(-1, 34, -1, "back to ramparts");
    if (g.player.pos.y < 500 && g.player.pos.x > 880) bot.walk(876, 2, "ramparts landing");
    expect(std::fabs(g.player.pos.y - 480) < 1 && g.player.pos.x < 896 && g.player.pos.x > 780, "jumps back to the ramparts");
    bot.walk(884, 2, "hop start"); bot.jump(1, 34, -1, "back to ward ledge");
    expect(std::fabs(g.player.pos.y - 480) < 1 && g.player.pos.x > 928 && g.player.pos.x <= 1004, "hops across the gate hole onto the ward ledge");
    bot.walk(998, 2, "hex ward");
    for (int i = 0; i < 20; ++i) bot.step({K::Block});
    expect(g.wardBroken, "Aegis Core shatters the hex ward through normal play");
    bool wg = true; for (int r = 27; r <= 29; ++r) for (int c = 63; c <= 64; ++c) if (g.map.rawTile(c, r) != Tile::empty) wg = false;
    expect(wg, "ward tiles are removed");
    frames = 0;
    while (frames < 900 && !g.boss.active) { bot.step({K::Right}); ++frames; if (g.player.dead) break; }
    bot.settleN(4);
    expect(g.boss.active, "walking into the throne room wakes the Hollow King");
    expect(g.boss.state == BossState::intro, "boss intro begins on entry");
    g.debugKillBoss();
    frames = 0;
    while (g.screen != ScreenState::ending && frames < 300) { bot.step(); ++frames; }
    expect(g.screen == ScreenState::ending, "defeating the Hollow King reaches the ending");
    if (verbose) {
        if (failures.empty()) std::cout << "TRAVERSAL BOT: full playthrough succeeded\n";
        else { std::cout << "TRAVERSAL BOT: " << failures.size() << " failure(s)\n"; for (auto &f : failures) std::cout << "   - " << f << "\n"; }
    }
    return failures.empty();
}

// MARK: - Boss duel bot

inline bool runBossFightBot(bool verbose = true) {
    Game g; g.startNewRun(); g.enemies.clear();
    g.player.swordUpgraded = true; g.player.shieldUpgraded = true; g.items[0].collected = true; g.items[1].collected = true;
    g.player.pos = {1345, 480}; g.player.onGround = true; g.player.facing = 1;
    g.bgZone = Zone::throne; g.lastZone = Zone::throne; g.camera = {1216, 284}; g.zoneBannerTimer = 0; g.bigBannerTimer = 0;
    int frames = 0, deathFrames = 0, lastBossHp = g.boss.hp, lastHp = g.player.hp;
    while (frames < 60 * 240) {
        if (g.screen == ScreenState::ending) break;
        const Boss &b = g.boss; const Player &p = g.player;
        double dx = b.pos.x - p.pos.x, dist = std::fabs(dx);
        int bossDir = dx >= 0 ? K::Right : K::Left;
        std::optional<double> threatX; double threatDist = 999;
        for (const Projectile &pr : g.projectiles) {
            if (pr.friendly) continue;
            double d = std::fabs(pr.pos.x - p.pos.x);
            bool approaching = pr.kind == ProjectileKind::shockwave ? d < 90 : ((pr.pos.x - p.pos.x) * pr.vel.dx < 0 && d < 110);
            if (approaching && d < threatDist) { threatDist = d; threatX = pr.pos.x; }
        }
        std::vector<int> held, press;
        auto dangerState = [](BossState s) {
            return s == BossState::intro || s == BossState::phaseShift || s == BossState::cleaveWindup || s == BossState::cleaveActive ||
                   s == BossState::dashWindup || s == BossState::dashActive || s == BossState::leapCrouch || s == BossState::leapAir ||
                   s == BossState::volleyWindup || s == BossState::volleyRecover;
        };
        bool danger = dangerState(b.state) || threatX.has_value();
        if (p.dead) break;
        if (danger) {
            held.push_back(K::Block);
            if (threatX) { if (*threatX > p.pos.x + 2) held.push_back(K::Right); else if (*threatX < p.pos.x - 2) held.push_back(K::Left); }
            else held.push_back(bossDir);
        } else {
            bool safe = b.state == BossState::idle || b.state == BossState::cleaveRecover || b.state == BossState::dashRecover || b.state == BossState::leapRecover;
            if (safe) {
                if (dist > 34) held.push_back(bossDir);
                else if (dist < 24) held.push_back(dx >= 0 ? K::Left : K::Right);
                if (dist <= 41 && dist >= 16 && p.attackCooldown <= 0 && p.attackTimer <= 0 && p.guardBroken <= 0) press.push_back(K::Attack);
                if (p.guardMeter < 22 && dist < 70) held = {dx >= 0 ? K::Left : K::Right};
            } else {
                if (p.pos.x < 1320) held.push_back(K::Right);
            }
        }
        if (p.guardBroken > 0.0 && b.state == BossState::dashActive && dist < 70 && p.dodgeCooldown <= 0 && p.dodgeTimer <= 0) {
            held = {b.pos.x > p.pos.x ? K::Left : K::Right}; press.push_back(K::Dodge);
        }
        g.step(mkInput(held, press), 1.0 / 60.0);
        ++frames;
        if (verbose && g.boss.hp < lastBossHp) {
            std::cout << "  t=" << (double(frames) / 60.0) << "s boss hp " << lastBossHp << " -> " << g.boss.hp << " (player hp=" << g.player.hp << " guard=" << g.player.guardMeter << " phase=" << g.boss.phase << ")\n";
            lastBossHp = g.boss.hp;
        }
        if (verbose && g.player.hp < lastHp) std::cout << "  t=" << (double(frames) / 60.0) << "s player hit: hp " << lastHp << " -> " << g.player.hp << "\n";
        if (g.player.dead) { ++deathFrames; if (deathFrames > 100) break; } else { lastHp = g.player.hp; }
    }
    double time = double(frames) / 60.0;
    if (g.screen == ScreenState::ending) {
        if (verbose) std::cout << "BOSS BOT: victory in " << time << "s with " << g.player.hp << "/6 hp left, deaths=" << g.stats.deaths << "\n";
        return true;
    }
    if (verbose) std::cout << "BOSS BOT: failed after " << time << "s (boss hp=" << g.boss.hp << " phase=" << g.boss.phase << " player hp=" << g.player.hp << ")\n";
    return false;
}

// MARK: - Self tests

inline int runSelfTests() {
    TestRunner t;
    // Map integrity
    {
        bool lenOK = true, charsOK = true;
        std::string allowed = "#=^WH.";
        for (int r = 0; r < MapData::height; ++r) {
            if (int(std::strlen(MapData::rows[r])) != MapData::width) lenOK = false;
            for (const char *p = MapData::rows[r]; *p; ++p) if (allowed.find(*p) == std::string::npos) charsOK = false;
        }
        t.check(lenOK, "every map row is 106 tiles wide");
        t.check(charsOK, "map uses only known tile characters");
        LevelMap m;
        t.check(m.rawTile(36, 28) == Tile::cracked && m.rawTile(37, 27) == Tile::cracked, "first cracked wall present");
        t.check(m.rawTile(56, 28) == Tile::cracked && m.rawTile(57, 29) == Tile::cracked, "second cracked gate present");
        t.check(m.rawTile(63, 28) == Tile::ward && m.rawTile(64, 29) == Tile::ward, "hex ward present");
        t.check(m.rawTile(22, 30) == Tile::empty && m.rawTile(23, 30) == Tile::empty, "catacomb shaft is open at the surface");
        t.check(m.rawTile(23, 37) == Tile::platform && m.rawTile(23, 34) == Tile::platform && m.rawTile(23, 31) == Tile::platform, "catacomb platform ladder present");
        t.check(m.rawTile(56, 37) == Tile::platform && m.rawTile(56, 34) == Tile::platform && m.rawTile(56, 32) == Tile::platform, "reliquary platform ladder present");
        LevelMap m2 = m; m2.setArenaGate(true);
        t.check(m2.isSolid(78, 27) && m2.isSolid(79, 29), "arena gate closes both columns");
        m2.setArenaGate(false);
        t.check(!m2.isSolid(78, 28) && m2.rawTile(78, 28) == Tile::empty, "arena gate reopens cleanly");
        t.check(m.tileAt(-1, 10) == Tile::solid && m.tileAt(10, -5) == Tile::empty, "map bounds behave like rock below and sky above");
        Game g; bool spawnsOK = true;
        for (auto &cp : g.checkpoints) if (!g.map.isSolid(int(cp.respawnX / 16), int(cp.floorY / 16))) spawnsOK = false;
        t.check(spawnsOK, "every checkpoint respawn is above solid ground");
    }
    // Movement and jumping
    {
        Game g = freshRun();
        placeAt(g, 96, 480); simGame(g, 45, {K::Right});
        t.check(g.player.pos.x > 166, "holding right moves the knight");
        t.check(near(g.player.pos.y, 480), "ground collision keeps feet on the floor");
        JumpRes full = jumpTest(g, 200, 480, 0); double fh = 480 - full.peak;
        t.check(full.landed && fh > 55 && fh < 82, "full jump clears three tiles without clearing four", std::to_string(fh));
        JumpRes tap = jumpTest(g, 200, 480, 0, 3); double th = 480 - tap.peak;
        t.check(tap.landed && th < 45 && th < fh, "short hop cuts jump height");
        placeAt(g, 560, 480); simGame(g, 40, {K::Right});
        t.check(g.player.pos.x <= 571.1, "the cracked wall stops the hero");
    }
    // Drop-through
    {
        Game g = freshRun(); placeAt(g, 912, 512); simGame(g, 5);
        t.check(g.player.onGround && near(g.player.pos.y, 512), "standing on one-way platform");
        simGame(g, 1, {K::Down, K::Jump}, {K::Jump}); simGame(g, 30);
        t.check(g.player.pos.y > 535 && near(g.player.pos.y, 544), "down + jump drops through one platform only", std::to_string(g.player.pos.y));
    }
    // Catacomb ladder
    {
        Game g = freshRun();
        auto a = jumpTest(g, 384, 640, 0); t.check(a.landed && near(a.y, 592), "catacombs: floor -> ladder 1 (592)");
        auto b = jumpTest(g, 384, 592, 0); t.check(b.landed && near(b.y, 544), "catacombs: ladder 1 -> ladder 2 (544)");
        auto c = jumpTest(g, 384, 544, 0); t.check(c.landed && near(c.y, 496), "catacombs: ladder 2 -> ladder 3 (496)");
        auto d = jumpTest(g, 386, 496, 1); t.check(d.landed && near(d.y, 480) && d.x > 420, "catacombs: ladder 3 -> surface (480)");
    }
    // Reliquary ladder (gate is always broken before the hero can enter)
    {
        Game g = freshRun(); g.map.shatterCracked(56, 28);
        auto a = jumpTest(g, 912, 640, 0); t.check(a.landed && near(a.y, 592), "reliquary: floor -> ladder 1 (592)");
        auto b = jumpTest(g, 912, 592, 0); t.check(b.landed && near(b.y, 544), "reliquary: ladder 1 -> ladder 2 (544)");
        auto c = jumpTest(g, 912, 544, 0); t.check(c.landed && near(c.y, 512), "reliquary: ladder 2 -> ladder 3 (512)");
        auto d = jumpTest(g, 912, 512, 1); t.check(d.landed && near(d.y, 480) && d.x > 930, "reliquary: ladder 3 -> ledge (480)");
    }
    // Optional motes, blocks and spikes bridge
    {
        Game g = freshRun();
        auto a = jumpTest(g, 9.5 * 16, 480, 0); t.check(a.landed && near(a.y, 432), "gatehouse: floor -> low platform (432)");
        auto b = jumpTest(g, 9.5 * 16, 432, 0); t.check(b.landed && near(b.y, 384) && g.motes[0].collected, "gatehouse: low platform -> mote platform and collect mote 1");
        auto c = jumpTest(g, 43.0 * 16, 640, 0); t.check(c.landed && near(c.y, 592), "catacombs: floor -> optional platform (592)");
        auto d = jumpTest(g, 43.0 * 16, 592, 0); t.check(d.landed && near(d.y, 544) && g.motes[1].collected, "catacombs: optional platform -> mote 2");
        auto e = jumpTest(g, 696, 480, 1); t.check(e.landed && near(e.y, 480) && e.x > 736, "ramparts: jump clears the knee-high block");
        auto q = jumpTest(g, 1078, 608, 1); t.check(q.landed && near(q.y, 576) && q.x > 1104 && q.x < 1200, "reliquary: block -> spike bridge (576)");
        simGame(g, 22, {K::Left}); t.check(g.motes[2].collected, "reliquary: walking along bridge collects mote 3");
        t.check(g.player.hp == g.player.maxHp, "reliquary: spike bridge can be crossed unharmed");
    }
    // Spikes, rest and respawn
    {
        Game g = freshRun(); placeAt(g, 36.5 * 16, 640); simGame(g, 24);
        t.check(g.player.hp == g.player.maxHp - 1, "spikes deal exactly one heart");
        placeAt(g, 28.5 * 16, 640); simGame(g, 2, {K::Interact}, {K::Interact});
        t.check(g.respawnIndex == 1 && g.player.hp == g.player.maxHp, "E rests at the catacomb shrine and heals");
        placeAt(g, 36.5 * 16, 640); g.player.swordUpgraded = true; g.player.shieldUpgraded = true; g.player.hp = 1; simGame(g, 30);
        t.check(g.player.dead && g.stats.deaths == 1, "lethal spikes begin the death state");
        simGame(g, 110);
        t.check(!g.player.dead && g.screen == ScreenState::playing, "hero respawns after the death fade");
        t.check(near(g.player.pos.x, 29.6 * 16, 1.5) && near(g.player.pos.y, 640), "respawn uses the rested shrine");
        t.check(g.player.hp == g.player.maxHp && g.player.swordUpgraded && g.player.shieldUpgraded, "respawn keeps upgrades and heals");
    }
    // Pickups
    {
        Game g = freshRun(); placeAt(g, 792, 608); simGame(g, 3);
        t.check(g.player.swordUpgraded && g.items[0].collected, "Emberbrand pickup upgrades the sword");
        placeAt(g, 1232, 624); simGame(g, 10);
        t.check(g.player.shieldUpgraded && g.items[1].collected, "Aegis Core pickup upgrades the shield");
        t.check(g.player.hp == g.player.maxHp, "pickups restore health");
    }
    // Sword combat and cracked walls
    {
        Game g = freshRun(true); g.enemies.erase(std::remove_if(g.enemies.begin(), g.enemies.end(), [](const Enemy &e) { return !(e.kind == EnemyKind::husk && e.home.x < 300); }), g.enemies.end());
        placeAt(g, 172, 480, 1); simGame(g, 2);
        if (!g.enemies.empty()) { g.enemies[0].pos = {198, 480}; g.enemies[0].state = EnemyState::patrol; g.enemies[0].vel = {0, 0}; g.enemies[0].cooldown = 5; }
        simGame(g, 1, {}, {K::Attack}); simGame(g, 14);
        t.check(!g.enemies.empty() && g.enemies[0].hp == 2, "one sword slash deals 1 damage to an Ash Husk");
        int guard = 0;
        while (!g.enemies.empty() && g.enemies[0].state != EnemyState::dead && guard < 8) {
            g.enemies[0].pos = {g.player.pos.x + 25, 480}; g.enemies[0].cooldown = 5;
            g.player.pos = {172, 480}; g.player.vel = {0, 0}; g.player.facing = 1; g.player.attackCooldown = 0; g.player.attackTimer = 0;
            simGame(g, 1, {}, {K::Attack}); simGame(g, 15); ++guard;
        }
        t.check(!g.enemies.empty() && g.enemies[0].state == EnemyState::dead, "Ash Husk dies after three base slashes");
        Game g2 = freshRun(); placeAt(g2, 567, 480, 1); simGame(g2, 1, {}, {K::Attack}); simGame(g2, 16);
        t.check(g2.map.rawTile(36, 28) == Tile::cracked, "base sword cannot break cracked stone");
        t.check(g2.toastText.find("CRACKED") != std::string::npos || g2.wallHintCooldown > 0, "cracked wall gives a hint");
        g2.player.swordUpgraded = true; g2.player.attackCooldown = 0; g2.player.attackTimer = 0; g2.player.attackBuffer = 0;
        simGame(g2, 1, {}, {K::Attack}); simGame(g2, 16);
        bool gone = true; for (int r = 27; r <= 29; ++r) for (int c = 36; c <= 37; ++c) if (g2.map.rawTile(c, r) != Tile::empty) gone = false;
        t.check(gone, "Emberbrand shatters the entire cracked wall cluster");
        Game g3 = freshRun(true); g3.enemies.erase(std::remove_if(g3.enemies.begin(), g3.enemies.end(), [](const Enemy &e) { return !(e.kind == EnemyKind::husk && e.home.x < 300); }), g3.enemies.end());
        placeAt(g3, 172, 480, 1); simGame(g3, 2); g3.player.swordUpgraded = true;
        if (!g3.enemies.empty()) { g3.enemies[0].pos = {198, 480}; g3.enemies[0].state = EnemyState::patrol; g3.enemies[0].cooldown = 5; }
        simGame(g3, 1, {}, {K::Attack}); simGame(g3, 14);
        t.check(!g3.enemies.empty() && g3.enemies[0].hp == 1, "Emberbrand deals 2 damage per slash");
    }
    // Block, dodge, guard break, reflection
    {
        Game g = freshRun(); placeAt(g, 200, 480, 1); simGame(g, 1, {}, {K::Dodge});
        g.projectiles.push_back(testBolt(g.player.pos.x + 22, g.player.pos.y - 10, -120)); simGame(g, 8);
        t.check(g.player.hp == g.player.maxHp, "dodge roll i-frames pass through a bolt");
        Game gb = freshRun(); placeAt(gb, 200, 480, 1); simGame(gb, 6, {K::Block}, {K::Block});
        t.check(gb.player.blocking, "holding K raises the shield");
        gb.projectiles.push_back(testBolt(218, 470, -120)); simGame(gb, 10, {K::Block});
        t.check(gb.player.hp == gb.player.maxHp, "plain shield blocks a frontal bolt without damage");
        t.check(gb.player.guardMeter < 90, "blocking spends guard");
        t.check(gb.projectiles.empty(), "plain shield destroys a blocked bolt");
        t.check(gb.player.onGround && std::fabs(gb.player.pos.x - 200) < 0.5, "blocking roots the hero in place");
        Game gr = freshRun(); gr.player.shieldUpgraded = true; placeAt(gr, 200, 480, 1); simGame(gr, 6, {K::Block}, {K::Block});
        gr.projectiles.push_back(testBolt(218, 470, -120)); simGame(gr, 10, {K::Block});
        t.check(gr.player.hp == gr.player.maxHp, "Aegis Core blocks a frontal bolt");
        t.check(!gr.projectiles.empty() && gr.projectiles[0].friendly && gr.projectiles[0].kind == ProjectileKind::bolt, "Aegis Core reflects a blocked bolt");
        t.check(gr.player.guardMeter > gb.player.guardMeter, "upgraded shield spends less guard");
        Game gback = freshRun(); placeAt(gback, 200, 480, 1); simGame(gback, 6, {K::Block}, {K::Block});
        gback.projectiles.push_back(testBolt(184, 470, 120)); simGame(gback, 10, {K::Block});
        t.check(gback.player.hp == gback.player.maxHp - 1, "shield only blocks attacks from the front");
        Game gg = freshRun(); placeAt(gg, 200, 480, 1); simGame(gg, 6, {K::Block}, {K::Block});
        gg.player.guardMeter = 8; gg.projectiles.push_back(testBolt(218, 470, -120)); simGame(gg, 10, {K::Block});
        t.check(gg.player.hp == gg.player.maxHp, "a guard-breaking block still prevents damage");
        t.check(gg.player.guardBroken > 0 && !gg.player.blocking, "empty guard breaks and drops the shield");
        Game gt = freshRun(); placeAt(gt, 200, 480, 1); simGame(gt, 6, {K::Block}, {K::Block}); simGame(gt, 4, {K::Block, K::Left});
        t.check(gt.player.facing == -1, "holding a direction while blocking turns the shield");
        gt.projectiles.push_back(testBolt(182, 470, 120)); simGame(gt, 10, {K::Block, K::Left});
        t.check(gt.player.hp == gt.player.maxHp, "turned shield blocks from the new facing");
    }
    // Hex ward
    {
        Game gw = freshRun(); placeAt(gw, 998, 480, 1); simGame(gw, 10, {K::Block}, {K::Block});
        t.check(gw.map.rawTile(63, 28) == Tile::ward, "plain shield cannot unmake the hex ward");
        t.check(gw.toastText.find("PLAIN") != std::string::npos || gw.wardHintCooldown > 0, "ward gives a hint when denied");
        Game gw2 = freshRun(); gw2.player.shieldUpgraded = true; placeAt(gw2, 998, 480, 1); simGame(gw2, 12, {K::Block}, {K::Block});
        bool gone = true; for (int r = 27; r <= 29; ++r) for (int c = 63; c <= 64; ++c) if (gw2.map.rawTile(c, r) != Tile::empty) gone = false;
        t.check(gone && gw2.wardBroken, "Aegis Core shatters the hex ward while blocking");
        simGame(gw2, 30, {K::Right});
        t.check(gw2.player.pos.x > 1044, "shattered ward opens the way to the king's approach");
    }
    // Enemy behaviours
    {
        Game gh = freshRun(true); gh.enemies.erase(std::remove_if(gh.enemies.begin(), gh.enemies.end(), [](const Enemy &e) { return !(e.kind == EnemyKind::husk && e.home.x < 300); }), gh.enemies.end());
        placeAt(gh, 166, 480, 1); bool sw = false, sl = false, td = false;
        for (int i = 0; i < 120; ++i) { gh.step(InputState(), 1.0 / 60.0); if (!gh.enemies.empty() && gh.enemies[0].state == EnemyState::windup) sw = true; if (!gh.enemies.empty() && gh.enemies[0].state == EnemyState::lunge) sl = true; if (gh.player.hp < gh.player.maxHp) td = true; }
        t.check(sw && sl, "Ash Husk winds up then lunges at the hero");
        t.check(td, "Ash Husk lunge can hurt the hero");
        Game gbat = freshRun(true); gbat.enemies.erase(std::remove_if(gbat.enemies.begin(), gbat.enemies.end(), [](const Enemy &e) { return !(e.kind == EnemyKind::bat && e.home.x < 540); }), gbat.enemies.end());
        placeAt(gbat, 512, 640); bool sawSwoop = false;
        for (int i = 0; i < 70; ++i) { gbat.step(InputState(), 1.0 / 60.0); if (!gbat.enemies.empty() && gbat.enemies[0].state == EnemyState::swoop) { sawSwoop = true; break; } }
        t.check(sawSwoop, "Cinder Bat swoops when the hero comes near");
        if (!gbat.enemies.empty()) { gbat.enemies[0].pos = {gbat.player.pos.x + 18, gbat.player.pos.y - 10}; gbat.enemies[0].state = EnemyState::hover; gbat.enemies[0].cooldown = 5; gbat.enemies[0].hp = 1; }
        gbat.player.facing = 1; gbat.player.attackCooldown = 0; simGame(gbat, 1, {}, {K::Attack}); simGame(gbat, 12);
        t.check(!gbat.enemies.empty() && gbat.enemies[0].state == EnemyState::dead, "Cinder Bat can be destroyed by a slash");
        Game gs = freshRun(true); gs.enemies.erase(std::remove_if(gs.enemies.begin(), gs.enemies.end(), [](const Enemy &e) { return !(e.kind == EnemyKind::sentinel && std::fabs(e.home.x - 760) < 2); }), gs.enemies.end());
        gs.player.shieldUpgraded = true; placeAt(gs, 745, 480, 1); bool aim = false, bolt = false;
        for (int i = 0; i < 130; ++i) {
            gs.step(mkInput({K::Block}), 1.0 / 60.0);
            if (!gs.enemies.empty() && gs.enemies[0].state == EnemyState::aim) aim = true;
            for (auto &pr : gs.projectiles) if (pr.kind == ProjectileKind::bolt) bolt = true;
            if (!gs.enemies.empty() && gs.enemies[0].hp < gs.enemies[0].maxHp) break;
        }
        t.check(aim, "Rune Sentinel aims before firing");
        t.check(bolt, "Rune Sentinel fires bolts");
        t.check(gs.player.hp == gs.player.maxHp, "raised Aegis blocks sentinel bolts");
        t.check(!gs.enemies.empty() && gs.enemies[0].hp < 4, "reflected sentinel bolt hurts the sentinel");
    }
    // Boss fight
    {
        Game g = freshRun(); g.player.swordUpgraded = true; g.player.shieldUpgraded = true; g.items[0].collected = true; g.items[1].collected = true;
        placeAt(g, 1345, 480, 1); simGame(g, 3);
        t.check(g.boss.active && g.boss.state == BossState::intro, "stepping into the throne room wakes the Hollow King");
        bool gateClosed = true; for (int r = 27; r <= 29; ++r) for (int c = 78; c <= 79; ++c) if (g.map.rawTile(c, r) != Tile::gate) gateClosed = false;
        t.check(gateClosed, "arena gate lowers when the fight begins");
        simGame(g, 115); t.check(g.boss.state != BossState::intro, "intro ends and the boss starts attacking");
        g.player.hp = g.player.maxHp; g.player.iFrames = 0; g.boss.state = BossState::idle; g.boss.idleCooldown = 5; g.boss.timer = 0; g.boss.phase = 1; g.boss.hp = 20; g.boss.hpChip = 20; g.boss.invuln = 0;
        g.debugDamageBoss(2); t.check(g.boss.hp == 18, "sword hit removes boss health");
        g.boss.hp = 16; g.boss.hpChip = 16; g.boss.phase = 1; g.boss.state = BossState::idle; g.boss.idleCooldown = 5; g.boss.invuln = 0; g.boss.pendingPhaseShift = false;
        g.debugDamageBoss(2); t.check(g.boss.hp == 14 && g.boss.state == BossState::phaseShift, "crossing half health starts the phase shift");
        g.debugDamageBoss(2); t.check(g.boss.hp == 14, "boss is invulnerable during the phase shift");
        simGame(g, 70); t.check(g.boss.phase == 2, "phase 2 begins after the shift");
        g.player.hp = g.player.maxHp; g.player.iFrames = 0; g.player.pos = {1390, 480}; g.boss.state = BossState::idle; g.boss.idleCooldown = 0.05; g.boss.timer = 0;
        bool sawAttack = false;
        for (int i = 0; i < 260; ++i) { g.step(InputState(), 1.0 / 60.0); if (g.boss.state == BossState::cleaveActive || g.boss.state == BossState::dashActive || g.boss.state == BossState::leapAir || g.boss.state == BossState::volleyRecover) { sawAttack = true; break; } if (g.screen == ScreenState::ending) break; }
        t.check(sawAttack, "phase 2 boss performs attacks");
        g.player.hp = g.player.maxHp; g.boss.state = BossState::idle; g.boss.idleCooldown = 5; g.boss.active = true; g.boss.alive = true; g.debugKillBoss();
        t.check(g.boss.state == BossState::dying, "lethal damage starts the boss death sequence");
        int f = 0; while (g.screen != ScreenState::ending && f < 260) { g.step(InputState(), 1.0 / 60.0); ++f; }
        t.check(g.screen == ScreenState::ending && g.bossDefeated, "boss death leads to the ending screen");
        t.check(g.stats.time > 0, "run time recorded");
        for (int i = 0; i < 45; ++i) g.step(InputState(), 1.0 / 60.0);
        InputState enter; enter.confirmPressed = true; g.step(enter, 1.0 / 60.0);
        t.check(g.screen == ScreenState::playing && !g.bossDefeated && !g.player.swordUpgraded && near(g.player.pos.x, 4.6 * 16, 1.5), "Enter on ending starts a fresh run");
        bool reset = true; for (auto &it : g.items) if (it.collected) reset = false; for (auto &m : g.motes) if (m.collected) reset = false;
        t.check(reset && g.stats.motes == 0 && g.stats.kills == 0, "new run restores relics, motes and stats");
        placeAt(g, 792, 608); simGame(g, 3); t.check(g.player.swordUpgraded, "Emberbrand can be collected again on a new run");
    }
    // Boss death resets encounter
    {
        Game g = freshRun(); g.player.swordUpgraded = true; g.player.shieldUpgraded = true; g.items[0].collected = true; g.items[1].collected = true;
        placeAt(g, 1345, 480, 1); simGame(g, 4);
        t.check(g.boss.active, "boss active before forced death");
        g.debugKillPlayerForTest(); simGame(g, 110);
        t.check(!g.player.dead, "hero respawns after dying to the boss");
        t.check(!g.boss.active && g.boss.state == BossState::dormant && g.boss.hp == g.boss.maxHp, "boss resets after a player death");
        bool gateOpen = true; for (int r = 27; r <= 29; ++r) for (int c = 78; c <= 79; ++c) if (g.map.rawTile(c, r) != Tile::empty) gateOpen = false;
        t.check(gateOpen, "arena gate reopens after a player death");
        t.check(g.player.hp == g.player.maxHp && g.player.swordUpgraded && g.player.shieldUpgraded, "respawn after boss keeps upgrades");
    }
    // Long boss stress simulation
    {
        Game g = freshRun(); g.player.swordUpgraded = true; g.player.shieldUpgraded = true; g.items[0].collected = true; g.items[1].collected = true;
        placeAt(g, 1345, 480, 1); simGame(g, 110); g.player.maxHp = 999; g.player.hp = 999; g.player.iFrames = 0;
        bool sc = false, sd = false, sl = false, sv = false, ss = false, p2 = false; int moveDir = 1;
        for (int f = 0; f < 4200; ++f) {
            if (g.screen == ScreenState::ending) break;
            if (g.player.pos.x < 1320) moveDir = 1; if (g.player.pos.x > 1600) moveDir = -1;
            if (f % 210 == 110) moveDir = -moveDir;
            if (f == 540) { g.player.hp = 999; g.player.iFrames = 0; g.boss.hp = 16; g.boss.phase = 1; g.boss.invuln = 0; g.debugDamageBoss(2); }
            std::vector<int> held{moveDir > 0 ? K::Right : K::Left}; if (f % 170 < 22) held.push_back(K::Block);
            g.step(mkInput(held), 1.0 / 60.0);
            switch (g.boss.state) {
                case BossState::cleaveActive: sc = true; break; case BossState::dashActive: sd = true; break;
                case BossState::leapAir: sl = true; break; case BossState::volleyWindup: case BossState::volleyRecover: sv = true; break;
                case BossState::phaseShift: ss = true; break; default: break;
            }
            if (g.boss.phase == 2) p2 = true; g.player.hp = 999;
        }
        t.check(sc && sd && sl && sv, "long boss simulation cycles through cleave, dash, leap and volley");
        t.check(ss && p2, "long boss simulation reaches phase 2");
        t.check(g.projectiles.size() < 30 && g.particles.size() <= 650, "projectiles and particles stay bounded");
        t.check(g.boss.pos.x >= g.arenaMinX - 1 && g.boss.pos.x <= g.arenaMaxX + 1, "boss stays inside the arena");
    }
    // Pause
    {
        Game g = freshRun(); placeAt(g, 200, 480); simGame(g, 1, {}, {K::Escape});
        t.check(g.screen == ScreenState::paused, "Esc pauses the game");
        double xp = g.player.pos.x; simGame(g, 20, {K::Right}); t.check(near(g.player.pos.x, xp, 0.01), "gameplay is frozen while paused");
        simGame(g, 1, {}, {K::Escape}); t.check(g.screen == ScreenState::playing, "Esc resumes the game");
        simGame(g, 20, {K::Right}); t.check(g.player.pos.x > xp + 20, "hero moves again after resume");
    }
    // Bots
    {
        t.check(runTraversalBot(false), "traversal bot completes the whole keep from start to ending");
        t.check(runBossFightBot(false), "duel bot defeats the Hollow King with the upgraded sword and shield");
    }
    std::cout << "\nRESULT: " << t.passed << " passed, " << t.failed << " failed\n";
    return t.failed == 0 ? 0 : 1;
}

// Aegis of Ash — headless test & developer harness (builds natively on macOS/Linux with clang++/g++).
// The Windows GUI executable uses the exact same portable game headers.
#include <filesystem>
#include "tests.hpp"

static void save(Game &g, const std::string &dir, const std::string &name) {
    g.render();
    std::string path = dir + "/" + name + ".bmp";
    if (g.fb.writeBMP(path)) std::cout << "wrote " << path << "\n";
    else std::cout << "FAILED " << path << "\n";
}

static int runRenderScenarios(const std::string &dir) {
    std::filesystem::create_directories(dir);
    {
        Game g; simGame(g, 50); save(g, dir, "01_title");
    }
    {
        Game g; g.startNewRun(); placeAt(g, 140, 480); simGame(g, 34); save(g, dir, "02_gatehouse_banner");
    }
    {
        Game g; g.startNewRun(); placeAt(g, 140, 480); g.lastZone = Zone::gatehouse; g.zoneBannerTimer = 0; g.bigBannerTimer = 0;
        simGame(g, 20);
        g.player.iFrames = 0; g.player.hp = g.player.maxHp;
        placeAt(g, 142, 480, 1);
        if (!g.enemies.empty()) { g.enemies[0].pos = {264, 480}; g.enemies[0].facing = -1; g.enemies[0].state = EnemyState::patrol; g.enemies[0].cooldown = 4; g.enemies[0].vel = {0, 0}; }
        g.zoneBannerTimer = 0; g.bigBannerTimer = 0; g.player.animTime = 0.6;
        save(g, dir, "03_gatehouse");
    }
    {
        Game g; g.startNewRun(); g.bgZone = Zone::catacombs; g.lastZone = Zone::catacombs;
        placeAt(g, 31.0 * 16, 640); g.camera = {352, 402}; simGame(g, 20);
        placeAt(g, 31.0 * 16, 640, 1, false); g.camera = {352, 402}; g.bigBannerTimer = 0; g.zoneBannerTimer = 0;
        save(g, dir, "04_catacombs");
    }
    {
        Game g; g.startNewRun(); placeAt(g, 792, 608); g.bgZone = Zone::catacombs; g.lastZone = Zone::catacombs;
        simGame(g, 8); save(g, dir, "05_emberbrand_pickup");
    }
    {
        Game g; g.startNewRun(); g.player.swordUpgraded = true; g.items[0].collected = true; g.bgZone = Zone::ramparts; g.lastZone = Zone::ramparts;
        placeAt(g, 43.0 * 16, 480); simGame(g, 20); placeAt(g, 43.0 * 16, 480);
        g.zoneBannerTimer = 0; g.bigBannerTimer = 0; save(g, dir, "06_ramparts");
    }
    {
        Game g; g.startNewRun(); g.player.swordUpgraded = true; g.items[0].collected = true; g.bgZone = Zone::reliquary; g.lastZone = Zone::reliquary;
        placeAt(g, 70.0 * 16, 640, 1); g.camera = {880, 402}; simGame(g, 20);
        placeAt(g, 70.0 * 16, 640, 1, false); g.camera = {880, 402}; g.zoneBannerTimer = 0; g.bigBannerTimer = 0;
        save(g, dir, "07_reliquary");
    }
    {
        Game g; g.startNewRun(); g.player.swordUpgraded = true; g.player.shieldUpgraded = true;
        g.items[0].collected = true; g.items[1].collected = true;
        placeAt(g, 990, 480, 1); g.bgZone = Zone::ramparts; g.lastZone = Zone::ramparts; g.camera = {700, 322};
        simGame(g, 4, {K::Block}, {K::Block}); g.bigBannerTimer = 0; g.zoneBannerTimer = 0; g.toastTimer = 0;
        save(g, dir, "08_ward_before");
    }
    {
        Game g; g.startNewRun(); g.player.swordUpgraded = true; g.player.shieldUpgraded = true;
        g.items[0].collected = true; g.items[1].collected = true;
        placeAt(g, 996, 480, 1); g.bgZone = Zone::ramparts; g.lastZone = Zone::ramparts; g.camera = {700, 322};
        for (int i = 0; i < 14; ++i) g.step(mkInput({K::Block, K::Right}), 1.0 / 60.0);
        save(g, dir, "09_ward_shatter");
    }
    {
        Game g; g.startNewRun(); g.player.swordUpgraded = true; g.player.shieldUpgraded = true;
        g.items[0].collected = true; g.items[1].collected = true;
        placeAt(g, 1345, 480, 1); g.bgZone = Zone::throne; g.lastZone = Zone::throne; simGame(g, 110);
        save(g, dir, "10_boss_intro");
    }
    {
        Game g; g.startNewRun(); g.player.swordUpgraded = true; g.player.shieldUpgraded = true;
        g.items[0].collected = true; g.items[1].collected = true;
        placeAt(g, 1330, 480, 1); g.bgZone = Zone::throne; g.lastZone = Zone::throne; simGame(g, 105);
        g.bigBannerTimer = 0; g.zoneBannerTimer = 0; g.toastTimer = 0;
        g.player.hp = g.player.maxHp; g.player.iFrames = 0; g.player.pos = {1365, 480}; g.player.vel = {0, 0}; g.player.facing = 1;
        g.boss.pos = {1460, 480}; g.boss.facing = -1; g.boss.phase = 1; g.boss.hp = 24; g.boss.hpChip = 24;
        g.boss.state = BossState::cleaveActive; g.boss.stateTime = 0.11; g.boss.timer = 0.08;
        g.boss.swingHitPlayer = true; g.boss.contactCooldown = 5; g.boss.invuln = 5;
        g.camera = {1216, 284};
        save(g, dir, "11_boss_cleave");
    }
    {
        Game g; g.startNewRun(); g.player.swordUpgraded = true; g.player.shieldUpgraded = true;
        g.items[0].collected = true; g.items[1].collected = true;
        placeAt(g, 1370, 480, 1); g.bgZone = Zone::throne; g.lastZone = Zone::throne; simGame(g, 105);
        g.boss.phase = 2; g.boss.hp = 15; g.boss.hpChip = 15; g.boss.state = BossState::volleyWindup;
        g.boss.timer = 0.50; g.boss.stateTime = 0.2; g.boss.idleCooldown = 0.0;
        g.boss.pos = {1560, 480}; g.boss.facing = -1; g.boss.contactCooldown = 5;
        placeAt(g, 1390, 480, 1, false); g.camera = {1216, 284}; g.bigBannerTimer = 0; g.zoneBannerTimer = 0; g.toastTimer = 0;
        simGame(g, 26, {K::Block}, {K::Block});
        save(g, dir, "12_boss_phase2");
    }
    {
        Game g; g.startNewRun(); g.player.swordUpgraded = true; g.items[0].collected = true; g.stats.motes = 1;
        placeAt(g, 31.0 * 16, 640); g.bgZone = Zone::catacombs; g.lastZone = Zone::catacombs; simGame(g, 20);
        simGame(g, 2, {}, {K::Escape}); save(g, dir, "13_pause");
    }
    {
        Game g; g.startNewRun(); g.player.swordUpgraded = true; g.player.shieldUpgraded = true;
        g.items[0].collected = true; g.items[1].collected = true; g.stats.motes = 2; g.stats.kills = 11;
        placeAt(g, 1390, 480, 1); g.bgZone = Zone::throne; g.lastZone = Zone::throne; simGame(g, 100);
        g.player.hp = g.player.maxHp; g.boss.hp = 1; g.boss.state = BossState::idle; g.boss.idleCooldown = 5.0;
        g.boss.pos = {1400, 480}; g.boss.facing = -1; g.boss.invuln = 0; g.boss.active = true; g.boss.alive = true;
        g.debugKillBoss();
        for (int i = 0; i < 400 && g.screen != ScreenState::ending; ++i) g.step(InputState(), 1.0 / 60.0);
        for (int i = 0; i < 40; ++i) g.step(InputState(), 1.0 / 60.0);
        save(g, dir, "14_ending");
    }
    return 0;
}

int main(int argc, char **argv) {
    std::string mode = argc >= 2 ? argv[1] : "";
    if (mode == "--render" && argc >= 3) return runRenderScenarios(argv[2]);
    if (mode == "--selftest") return runSelfTests();
    if (mode == "--bot") return runTraversalBot(true) ? 0 : 1;
    if (mode == "--bossbot") return runBossFightBot(true) ? 0 : 1;
    std::cout << "Aegis of Ash harness: --render <dir> | --selftest | --bot | --bossbot\n";
    return 0;
}

// Aegis of Ash — game data structures and the Game class (logic split across game_*.ipp).
#pragma once
#include "core.hpp"
#include "pixel_font.hpp"
#include "world.hpp"
#include "draw.hpp"

enum class ScreenState { title, playing, paused, ending };
enum class HitOutcome { ignored, dodged, blocked, damaged };
enum class PlayerPose { idle, run, jump, fall, attack, block, dodge, hurt };
enum class EnemyKind { husk, bat, sentinel };
enum class EnemyState { patrol, chase, windup, lunge, recover, hover, swoop, retreat, aim, fireRecover, hurt, dead };
enum class BossState {
    dormant, intro, idle,
    cleaveWindup, cleaveActive, cleaveRecover,
    dashWindup, dashActive, dashRecover,
    leapCrouch, leapAir, leapRecover,
    volleyWindup, volleyRecover,
    phaseShift, dying, dead
};
enum class BossMove { cleave, dash, leap, volley };
enum class ParticleKind { square, spark, ember, dust, debris, wisp };
enum class ProjectileKind { bolt, ember, shockwave };

struct RunStats { int kills = 0, deaths = 0, motes = 0; double time = 0.0; };
struct Checkpoint { double shrineX = 0, floorY = 0, respawnX = 0; std::string name; };
struct EmberMote { double x = 0, y = 0; bool collected = false; };
struct WorldItem { ItemKind kind = ItemKind::sword; double x = 0, y = 0; bool collected = false; };

struct Particle {
    double x = 0, y = 0, vx = 0, vy = 0;
    double life = 0, maxLife = 0;
    Pixel color = 0xFFFFFFFFu;
    double size = 1, gravity = 0, drag = 0;
    ParticleKind kind = ParticleKind::square;
};

struct Projectile {
    Point pos;
    Vec vel;
    double radius = 3;
    bool friendly = false;
    ProjectileKind kind = ProjectileKind::bolt;
    int damage = 1;
    bool reflectable = true;
    double life = 2.5, age = 0, anim = 0;
};

struct Player {
    Point pos;
    Vec vel;
    double w = 10, h = 20;
    int facing = 1;
    bool onGround = false;
    double coyote = 0, jumpBuffer = 0, dropTimer = 0;
    bool jumpCutAvailable = false;
    int hp = 6, maxHp = 6;
    double guardMeter = 100, guardRegenDelay = 0, guardBroken = 0;
    bool blocking = false;
    double blockFlash = 0;
    double attackBuffer = 0, attackTimer = 0;
    double attackDuration = 0.26;
    double attackCooldown = 0;
    int attackSerial = 0;
    std::vector<int> attackHitEnemies;
    bool attackHitBoss = false;
    double dodgeTimer = 0;
    double dodgeDuration = 0.26;
    double dodgeCooldown = 0;
    int dodgeDir = 1;
    bool airDodgeUsed = false;
    double iFrames = 0, hurtTimer = 0;
    bool dead = false;
    double deathTimer = 0, animTime = 0;
    bool swordUpgraded = false, shieldUpgraded = false;
    double stepDustTimer = 0, guardFlash = 0;

    Point center() const { return {pos.x, pos.y - h * 0.5}; }
    Rect box() const { return {pos.x - w * 0.5, pos.y - h, w, h}; }
    double attackElapsed() const { return attackDuration - attackTimer; }
    bool isDodgeInvulnerable() const { return dodgeTimer > 0.04; }
    bool hitEnemy(int id) const { return std::find(attackHitEnemies.begin(), attackHitEnemies.end(), id) != attackHitEnemies.end(); }
};

struct EnemySpawn { EnemyKind kind = EnemyKind::husk; double x = 0, y = 0, minX = 0, maxX = 0; int facing = -1; };

struct Enemy {
    int id = 0;
    EnemyKind kind = EnemyKind::husk;
    Point home;
    double patrolMinX = 0, patrolMaxX = 0, phase = 0;
    Point pos;
    Vec vel;
    double w = 12, h = 18;
    int facing = -1;
    int hp = 1, maxHp = 1;
    EnemyState state = EnemyState::patrol;
    double timer = 0, cooldown = 0, contactCooldown = 0;
    bool onGround = false;
    double animTime = 0, flash = 0, deadTimer = 0;
    bool isGone = false;
    double stateTime = 0;
};

struct Boss {
    Point pos{1600, 480};
    Vec vel;
    double w = 24, h = 42;
    int facing = -1;
    int hp = 30;
    int maxHp = 30;
    int phase = 1;
    BossState state = BossState::dormant;
    double timer = 0, stateTime = 0, idleCooldown = 0.8;
    std::optional<BossMove> lastMove;
    bool swingHitPlayer = false;
    double flash = 0, invuln = 0, contactCooldown = 0;
    bool active = false, alive = true, pendingPhaseShift = false;
    int comboLeft = 0;
    double leapTargetX = 0, animTime = 0;
    double hpChip = 30, deathFxTimer = 0;
    bool sweepSoundPlayed = false;
    Rect box() const { return {pos.x - 12, pos.y - h, 24, h}; }
    Point center() const { return {pos.x, pos.y - 26}; }
    bool canBeHit() const {
        if (!(active && alive && invuln <= 0)) return false;
        switch (state) {
            case BossState::intro: case BossState::phaseShift: case BossState::dying:
            case BossState::dead: case BossState::dormant: return false;
            default: return true;
        }
    }
};

struct Game {
    Framebuffer fb;
    ScreenState screen = ScreenState::title;
    double uiTime = 0, runTime = 0, titleKnightTime = 0;
    LevelMap map;
    Player player;
    std::vector<Enemy> enemies;
    std::vector<EnemySpawn> enemySpawns;
    Boss boss;
    std::vector<Projectile> projectiles;
    std::vector<Particle> particles;
    std::vector<EmberMote> motes;
    std::vector<WorldItem> items;
    std::vector<Checkpoint> checkpoints;
    int respawnIndex = 0;

    Point camera{0, 322};
    double shakeTime = 0, shakeDuration = 0, shakeMag = 0;
    Point shakeOffset;
    double hitstop = 0, fadeIn = 0;
    RNG rng{0xA63E51F0ULL};
    Zone bgZone = Zone::gatehouse;
    std::optional<Zone> lastZone;
    bool bossDefeated = false, wardBroken = false;
    RunStats stats;
    int nextEnemyId = 1;
    double endingTimer = 0;

    std::string zoneBannerTitle, zoneBannerSubtitle;
    double zoneBannerTimer = 0, zoneBannerDuration = 3.4;
    std::string bigBannerTitle;
    std::vector<std::string> bigBannerLines;
    Pixel bigBannerColor = rgb(0xFFD36A);
    double bigBannerTimer = 0, bigBannerDuration = 4.4;
    std::string toastText;
    double toastTimer = 0, toastDuration = 2.6;
    std::optional<std::string> checkpointPrompt;
    int checkpointPromptIndex = -1;
    double hintCooldown = 0, wardHintCooldown = 0, wallHintCooldown = 0, guardBreakToastCooldown = 0;

    std::function<void(SoundEffect)> onSound;
    std::function<void()> requestQuit;
    bool debugFreezeTimer = false;

    const double arenaMinX = 80 * 16 + 18;
    const double arenaMaxX = 103 * 16 - 18;
    const double arenaFloorY = 30 * 16;
    const double arenaTriggerX = 80 * 16 + 12;
    const double gravity = 1100, maxFall = 560, moveSpeed = 140, groundAccel = 1900, airAccel = 1350;
    const double groundFriction = 2200, airFriction = 420, jumpSpeed = 390, dodgeSpeed = 330;

    Game();
    void initSetup();

    // Setup / reset
    void buildEnemies();
    void resetBoss();
    void resetNewRun();
    void resetTitleScene();
    void startNewRun();
    void returnToTitle();

    // Main step
    void step(const InputState &input, double dt);
    void stepEnding(const InputState &input, double dt);
    void stepPlaying(const InputState &input, double dt);
    void updateMessaging(double dt);
    void showToast(const std::string &text, double duration = 2.6);
    void showBigBanner(const std::string &title, const std::vector<std::string> &lines, Pixel color, double duration = 4.4);
    void showZone(Zone zone);
    void play(SoundEffect s) { if (onSound) onSound(s); }

    // Camera & shake
    double clampCameraX(double x) const;
    double clampCameraY(double y) const;
    void updateCamera(double dt, bool snap = false);
    void addShake(double magnitude, double duration = 0.22);
    void updateShake(double dt);
    int cameraShakeX() const { return int(std::round(camera.x + shakeOffset.x)); }
    int cameraShakeY() const { return int(std::round(camera.y + shakeOffset.y)); }

    // Zone & boss trigger
    void checkBossTrigger();
    void startBossFight();
    void checkZoneChange();

    // Player
    void updatePlayer(const InputState &input, double dt);
    bool isStandingOnPlatformOnly() const;
    void startDodge(int dir);
    void startAttack();
    Rect swordHitbox() const;
    void processSwordHits();
    void onCrackedBroken(const std::vector<std::pair<int,int>> &removed);
    void handleWardAndHints();
    void handlePickups();
    void collectItem(ItemKind kind, Point point);
    void handleCheckpoint(const InputState &input);
    void restAtCheckpoint(int index);
    double blockCost(bool isProjectile, bool heavy) const;
    HitOutcome resolvePlayerHit(int amount, double sourceX, double sourceY, bool blockable, bool heavy, bool isProjectile = false);
    void startPlayerDeath();
    void performRespawn(bool manual);
    void checkPlayerSpikes();
    void updateSpikes();

    // Enemies
    Rect enemyBodyBox(const Enemy &e) const;
    void updateEnemies(double dt);
    void enemyCommonTimers(int i, double dt);
    void updateHusk(int i, double dt);
    void updateSentinel(int i, double dt);
    bool sentinelHasLineOfSight(const Enemy &e) const;
    void fireSentinelBolt(int i);
    void integrateBat(int i, double dt);
    void updateBat(int i, double dt);
    void resolveEnemyContact(int i);
    void damageEnemy(int i, int amount, double fromX);

    // Boss
    void updateDyingBoss(double dt);
    void finishRun();
    void bossMoveX(double speed, double dt);
    void chooseBossMove();
    void afterBossAttack();
    void startPhaseShift();
    void fireBossVolley();
    void onBossLand();
    void updateBoss(double dt);
    bool bossContactDamaging() const;
    Rect bossCleaveHitbox() const;
    Rect bossDashHitbox() const;
    void damageBoss(int amount, bool reflected);
    void startBossDeath();
    void debugKillBoss() { startBossDeath(); }
    void debugDamageBoss(int amount, bool reflected = false) { boss.invuln = 0; damageBoss(amount, reflected); }
    void debugKillPlayerForTest();
    std::optional<Point> nearestReflectTarget(Point point) const;
    void updateProjectiles(double dt);

    // Particles
    void addParticle(const Particle &p);
    void spawnBurst(Point point, int count, const std::vector<Pixel> &colors, double speedLo, double speedHi,
                    double lifeLo, double lifeHi, int sizeLo, int sizeHi, double gravity, ParticleKind kind);
    void burst(Point point, int count, std::initializer_list<Pixel> colors, double speedLo, double speedHi,
               double lifeLo, double lifeHi, int sizeLo, int sizeHi, double gravity, ParticleKind kind) {
        spawnBurst(point, count, std::vector<Pixel>(colors), speedLo, speedHi, lifeLo, lifeHi, sizeLo, sizeHi, gravity, kind);
    }
    void spawnDust(Point point, int count, int dir);
    void spawnPuff(Point point, Pixel color);
    void spawnClang(Point point, Pixel color);
    void updateParticles(double dt);

    // Rendering (defined in render.hpp and related headers)
    void render();
    void renderWorld();
    PlayerPose currentPlayerPose() const;
    void drawSurfaceEarthCover(Point cam, Zone viewZone);
    void drawUndergroundTopCover(Point cam);
    void drawWorldDecor(Point cam, Zone viewZone);
    void drawVisibleTiles(Point cam);
    void drawSolidBlock(int col, int row, int sx, int sy, const TilePalette &pal, uint32_t h, bool cracked = false);
    void drawTile(Tile tile, int col, int row, int sx, int sy);
    std::string computeRank() const;
    static std::string formatTime(double t);
    void renderHUD();
    void drawZoneBanner();
    void drawBigBanner();
    static int titleWidth(const std::string &text);
    std::string currentObjective() const;
    void renderPauseOverlay();
    void renderEndingOverlay();
    void renderTitleScreen();

    // Helpers to construct projectiles
    Projectile makeProjectile(Point pos, Vec vel, double radius, bool friendly, ProjectileKind kind, int damage, bool reflectable, double life) const;
};

// Logic implementation chunks (included after the declarations above).
#include "game_core.ipp"
#include "game_enemies.ipp"
#include "game_boss.ipp"

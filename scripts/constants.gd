extends RefCounted
# Shared enums and gameplay tuning constants for Aegis of Ash.

const Data = preload("res://scripts/data.gd")
const Progression = Data.Progression

enum HitOutcome { IGNORED, DODGED, BLOCKED, DAMAGED }
enum PlayerPose { IDLE, RUN, JUMP, FALL, ATTACK, BLOCK, DODGE, HURT }
enum EnemyKind { HUSK, BAT, SENTINEL }
enum EnemyState { PATROL, CHASE, WINDUP, LUNGE, RECOVER, HOVER, SWOOP, RETREAT, AIM, FIRE_RECOVER, HURT, DEAD }
enum BossState {
	DORMANT, INTRO, IDLE,
	CLEAVE_WINDUP, CLEAVE_ACTIVE, CLEAVE_RECOVER,
	DASH_WINDUP, DASH_ACTIVE, DASH_RECOVER,
	LEAP_CROUCH, LEAP_AIR, LEAP_RECOVER,
	VOLLEY_WINDUP, VOLLEY_RECOVER,
	PHASE_SHIFT, DYING, DEAD
}
enum BossMove { CLEAVE, DASH, LEAP, VOLLEY }
enum ParticleKind { SQUARE, SPARK, EMBER, DUST, DEBRIS, WISP }
enum ProjectileKind { BOLT, EMBER, SHOCKWAVE }
enum SoundEffect {
	JUMP, ATTACK, HIT, HURT, BLOCK, GUARD_BREAK, DODGE, PICKUP, SHATTER, REFLECT,
	BOSS_ROAR, BOSS_SLAM, BOSS_CAST, BOSS_HIT, BOSS_DEATH, DEATH, REST, WARD, DENY, DENY_SOFT,
	SELECT, STEP, MOTE
}

# World/arena geometry.
const SURFACE_ROW := 30
const ARENA_EDGE_MARGIN := 18.0
const ARENA_TRIGGER_MARGIN := 12.0
const ARENA_MIN_X := 80.0 * Data.TILE + ARENA_EDGE_MARGIN
const ARENA_MAX_X := 103.0 * Data.TILE - ARENA_EDGE_MARGIN
const ARENA_FLOOR_Y := 30.0 * Data.TILE
const ARENA_TRIGGER_X := 80.0 * Data.TILE + ARENA_TRIGGER_MARGIN
const ARENA_TRIGGER_RIGHT_MARGIN := 30.0
const ARENA_TRIGGER_FLOOR_TOLERANCE := 2.0
const ARENA_DASH_MARGIN := 12.0
const ARENA_LEAP_TARGET_MARGIN := 18.0

# Gate tiles (column, row) used to detect a shattered doorway.
const GATE1_TILES := [Vector2i(36, 28), Vector2i(37, 28)]
const GATE2_TILES := [Vector2i(56, 28), Vector2i(57, 28)]
const GATE3_TILES := [Vector2i(63, 28), Vector2i(64, 28)]

# Room transition threshold positions (world pixels).
const ROOM_UNDERGROUND_CLEAR_Y := 480.5
const GATE1_HUB_RIGHT_X := 575.0
const GATE1_ENTER_MIN_X := 578.0
const GATE1_ENTER_MAX_X := 700.0
const GATE1_RAMPARTS_LEFT_X := 609.0
const GATE1_RETURN_MAX_X := 574.0
const GATE1_RETURN_MIN_X := 500.0
const GATE3_RAMPARTS_RIGHT_X := 1007.0
const GATE3_ENTER_MIN_X := 1042.0
const GATE3_ENTER_MAX_X := 1120.0
const GATE3_APPROACH_LEFT_X := 1041.0
const GATE3_RETURN_MAX_X := 1038.0
const GATE3_RETURN_MIN_X := 950.0
const SHAFT_MIN_X := 340.0
const SHAFT_MAX_X := 430.0
const FLOOR_GATE_MIN_X := 880.0
const FLOOR_GATE_MAX_X := 945.0

# Player body dimensions, movement timing and guard tuning.
const PLAYER_WIDTH := 10.0
const PLAYER_HEIGHT := 20.0
# Base character resource capacities come from the progression catalog.
const PLAYER_MAX_HP := Data.Progression.HEALTH_BASE
const PLAYER_STAMINA_MAX := Data.Progression.VIGOR_BASE
const PLAYER_STAMINA_ATTACK_COST := 10.0
const PLAYER_STAMINA_DODGE_COST := 10.0
const PLAYER_STAMINA_BLOCK_TIER_COST := 10.0
const PLAYER_STAMINA_BLOCK_REGEN_DELAY := 0.7
const PLAYER_STAMINA_BREAK_DURATION := 0.82
const PLAYER_STAMINA_BREAK_REFILL := 40.0
const PLAYER_STAMINA_REGEN_DELAY := 0.2
# Slower passive refill so stamina spending has more weight.
const PLAYER_STAMINA_REGEN_RATE := 15.0
# Legacy guard aliases kept for compatibility; guard is now stamina.
const PLAYER_GUARD_MAX := PLAYER_STAMINA_MAX
const PLAYER_GUARD_BREAK_REFILL := PLAYER_STAMINA_BREAK_REFILL
const PLAYER_GUARD_REGEN_DELAY := PLAYER_STAMINA_REGEN_DELAY
const PLAYER_GUARD_REGEN_RATE := PLAYER_STAMINA_REGEN_RATE
const PLAYER_DODGE_DURATION := 0.26
const PLAYER_DODGE_COOLDOWN := 0.46
const PLAYER_DODGE_CANCEL_COOLDOWN := 0.12
const PLAYER_DODGE_END_SPEED := 92.0
const PLAYER_DODGE_IFRAME_CUTOFF := 0.04
const PLAYER_JUMP_CUT_SPEED := 150.0
const PLAYER_ATTACK_MOVE_SPEED := 46.0
const PLAYER_COYOTE_TIME := 0.10
const PLAYER_JUMP_BUFFER_TIME := 0.12
const PLAYER_ATTACK_BUFFER_TIME := 0.14
const PLAYER_DROP_TIME := 0.085
const PLAYER_STEP_DUST_INTERVAL := 0.18
const PLAYER_STEP_DUST_SPEED := 60.0
const PLAYER_LAND_DUST_SPEED := 240.0
const PLAYER_HURT_TIME := 0.24
const PLAYER_IFRAME_TIME := 0.95
const PLAYER_HURT_KNOCKBACK_X := 155.0
const PLAYER_HURT_KNOCKBACK_Y := -180.0
const MAX_MOTES := 3
const MOTE_DROP_CHANCE := 0.2
const GRAVITY := 1100.0
const MAX_FALL := 560.0
const MOVE_SPEED := 140.0
const GROUND_ACCEL := 1900.0
const AIR_ACCEL := 1350.0
const GROUND_FRICTION := 2200.0
const AIR_FRICTION := 420.0
const JUMP_SPEED := 390.0
const DODGE_SPEED := 330.0

# Enemy base stats shared by spawning and damage handling.
const HUSK_HP := 3
const HUSK_WIDTH := 11.0
const HUSK_HEIGHT := 18.0
const SENTINEL_HP := 4
const SENTINEL_WIDTH := 12.0
const SENTINEL_HEIGHT := 22.0
const BAT_HP := 2
const BAT_WIDTH := 10.0
const BAT_HEIGHT := 8.0
const ENEMY_HURT_TIME := 0.22
# Flames currency rewards by enemy damage tier; the boss uses a fixed amount.
const ENEMY_FLAMES_BAT := 100
const ENEMY_FLAMES_HUSK := 200
const ENEMY_FLAMES_SENTINEL := 300
const BOSS_FLAMES_REWARD := 1500

# Boss base dimensions, movement speeds and shared timings.
const BOSS_SPAWN_X := 1600.0
const BOSS_SPAWN_RESET_MARGIN := 80.0
const BOSS_WIDTH := 24.0
const BOSS_HEIGHT := 42.0
const BOSS_MAX_HP := 30
const BOSS_HP_CHIP_RATE := 4.0
const BOSS_IDLE_SPEED_P1 := 42.0
const BOSS_IDLE_SPEED_P2 := 60.0
const BOSS_DASH_SPEED_P1 := 365.0
const BOSS_DASH_SPEED_P2 := 440.0
const BOSS_VOLLEY_SPEED_P1 := 124.0
const BOSS_VOLLEY_SPEED_P2 := 142.0
const BOSS_SHOCKWAVE_SPEED_P1 := 158.0
const BOSS_SHOCKWAVE_SPEED_P2 := 198.0
const BOSS_CONTACT_COOLDOWN_BLOCKED := 0.65
const BOSS_CONTACT_COOLDOWN_HIT := 0.8
const BOSS_CONTACT_COOLDOWN_OTHER := 0.2

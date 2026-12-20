extends RefCounted
# Player damage resolution, guard costs, death, respawn and spike handling.

const Data = preload("res://scripts/data.gd")
const World = preload("res://scripts/world.gd")
const Constants = preload("res://scripts/constants.gd")
const Entities = preload("res://scripts/entities.gd")

const HitOutcome = Constants.HitOutcome
const ParticleKind = Constants.ParticleKind
const SoundEffect = Constants.SoundEffect
const PLAYER_HURT_TIME = Constants.PLAYER_HURT_TIME
const PLAYER_IFRAME_TIME = Constants.PLAYER_IFRAME_TIME
const PLAYER_HURT_KNOCKBACK_X = Constants.PLAYER_HURT_KNOCKBACK_X
const PLAYER_HURT_KNOCKBACK_Y = Constants.PLAYER_HURT_KNOCKBACK_Y
const Checkpoint = Entities.Checkpoint
const PlayerData = Entities.PlayerData
static func block_cost(g, is_projectile: bool, heavy: bool) -> float:
	var cost: float
	if is_projectile:
		cost = 18.0
	elif heavy:
		cost = 34.0
	else:
		cost = 25.0
	if g.player.equipped_shield == Data.ShieldKind.AEGIS_CORE:
		cost *= 0.55
	return maxf(8.0, round(cost))

static func resolve_player_hit(g, damage_kind: int, source_x: float, source_y: float, blockable: bool, heavy: bool, is_projectile: bool = false, raw_hearts: float = -1.0) -> int:
	if g.player.dead:
		return HitOutcome.IGNORED
	if g.player.is_dodge_invulnerable():
		return HitOutcome.DODGED
	if g.player.i_frames > 0.0:
		return HitOutcome.IGNORED
	if blockable and g.player.blocking and g.player.equipped_shield != Data.ShieldKind.NO_SHIELD and g.player.guard_broken <= 0.0:
		var dx: float = source_x - g.player.pos.x
		var facing: float = float(g.player.facing)
		if dx * facing >= -5.0:
			var cost: float = g.block_cost(is_projectile, heavy)
			g.player.guard_meter = maxf(0.0, g.player.guard_meter - cost)
			g.player.guard_regen_delay = 0.7
			g.player.block_flash = 0.2
			g.player.guard_flash = 0.25
			var bp := Vector2(g.player.pos.x + facing * 13.0, g.player.pos.y - 12.0 - g.rng.range(-5.0, 5.0))
			if g.player.equipped_shield == Data.ShieldKind.AEGIS_CORE:
				g.spawn_burst(bp, 12 if heavy else 8, [Data.rgb(0x8DF4FF), Data.rgb(0xFFE08A), Data.rgb(0xFFFFFF)], 35.0, 130.0, 0.16, 0.36, 1, 2, 160.0, ParticleKind.SPARK)
			else:
				g.spawn_burst(bp, 12 if heavy else 8, [Data.rgb(0xC6D6E8), Data.rgb(0xFFF3D0), Data.rgb(0x8AA3C2)], 35.0, 130.0, 0.16, 0.36, 1, 2, 160.0, ParticleKind.SPARK)
			g.add_shake(4.0 if heavy else 2.4, 0.18)
			g.hitstop = maxf(g.hitstop, 0.055 if heavy else 0.03)
			g.play(SoundEffect.BLOCK)
			if g.player.guard_meter <= 0.0:
				g.player.guard_broken = 0.82
				g.player.blocking = false
				g.player.guard_flash = 0.5
				g.spawn_burst(Vector2(g.player.pos.x, g.player.pos.y - 12.0), 14, [Data.rgb(0xFFFFFF), Data.rgb(0x8DF4FF), Data.rgb(0xFF8A5A)], 30.0, 110.0, 0.25, 0.5, 1, 2, 80.0, ParticleKind.SPARK)
				g.show_toast("GUARD BROKEN!", 1.5)
				g.play(SoundEffect.GUARD_BREAK)
			return HitOutcome.BLOCKED
	var dmg_hearts: float = raw_hearts
	if dmg_hearts < 0.0:
		dmg_hearts = Data.damage_taken_hearts(damage_kind, g.player.equipped_armor)
	dmg_hearts = maxf(0.5, dmg_hearts)
	g.player.hp = maxf(0.0, g.player.hp - dmg_hearts)
	g.player.i_frames = PLAYER_IFRAME_TIME
	g.player.hurt_timer = PLAYER_HURT_TIME
	g.player.blocking = false
	g.player.attack_timer = 0.0
	g.player.attack_buffer = 0.0
	var dir: float = 1.0 if g.player.pos.x >= source_x else -1.0
	g.player.vel.x = dir * PLAYER_HURT_KNOCKBACK_X
	g.player.vel.y = PLAYER_HURT_KNOCKBACK_Y
	g.player.on_ground = false
	g.spawn_burst(g.player.center(), 10, [Data.rgb(0xFF5A5A), Data.rgb(0xFFD0A0), Data.rgb(0xFF9B4A)], 30.0, 120.0, 0.2, 0.5, 1, 2, 220.0, ParticleKind.SPARK)
	g.add_shake(6.0 if heavy else 4.4, 0.28)
	g.hitstop = maxf(g.hitstop, 0.08 if heavy else 0.05)
	g.play(SoundEffect.HURT)
	if g.player.hp <= 0.0:
		g.start_player_death()
	return HitOutcome.DAMAGED

static func start_player_death(g) -> void:
	if g.player.dead:
		return
	g.player.dead = true
	g.player.death_timer = 0.0
	g.player.hp = 0.0
	g.player.blocking = false
	g.stats.deaths += 1
	g.spawn_burst(g.player.center(), 32, [Data.rgb(0xFFE08A), Data.rgb(0xFF8A3C), Data.rgb(0xC4453C), Data.rgb(0xFFFFFF)], 20.0, 140.0, 0.4, 1.1, 1, 3, -25.0, ParticleKind.EMBER)
	g.add_shake(7.0, 0.45)
	g.play(SoundEffect.DEATH)

static func debug_kill_player_for_test(g) -> void:
	g.player.i_frames = 0.0
	g.player.hp = 0.5
	g.resolve_player_hit(Data.DamageKind.MEDIUM, g.player.pos.x + 20.0, g.player.pos.y - 10.0, false, true)

static func perform_respawn(g, manual: bool) -> void:
	var cp: Checkpoint = g.checkpoints[g.respawn_index]
	var keep_weapons: Array[bool] = g.player.owned_weapons.duplicate()
	var keep_shields: Array[bool] = g.player.owned_shields.duplicate()
	var keep_armors: Array[bool] = g.player.owned_armors.duplicate()
	if g.player.equipped_weapon == Data.WeaponKind.EMBERBRAND:
		keep_weapons[Data.WeaponKind.EMBERBRAND] = true
	if g.player.equipped_shield == Data.ShieldKind.AEGIS_CORE:
		keep_shields[Data.ShieldKind.AEGIS_CORE] = true
	if g.player.equipped_armor == Data.ArmorKind.MAIL:
		keep_armors[Data.ArmorKind.MAIL] = true
	if g.player.equipped_armor == Data.ArmorKind.PLATE:
		keep_armors[Data.ArmorKind.PLATE] = true
	var keep_max: int = g.player.max_hp
	var fresh := PlayerData.new()
	fresh.owned_weapons = keep_weapons
	fresh.owned_shields = keep_shields
	fresh.owned_armors = keep_armors
	fresh.equipped_weapon = g.player.equipped_weapon
	fresh.equipped_shield = g.player.equipped_shield
	fresh.equipped_armor = g.player.equipped_armor
	fresh.max_hp = keep_max
	fresh.hp = keep_max
	fresh.pos = Vector2(cp.respawn_x, cp.floor_y)
	fresh.facing = 1
	fresh.i_frames = 0.4 if manual else 1.0
	g.player = fresh
	g.current_room = g.checkpoint_room(cp)
	g.current_area = Data.ROOM_AREA[g.current_room]
	g.transition_active = false
	g.transition_t = 0.0
	g.transition_dir = Vector2i.ZERO
	g.transition_visual_start = 0.0
	g.build_enemies()
	g.projectiles.clear()
	if not g.boss_defeated:
		g.reset_boss()
		g.map.set_arena_gate(false)
	g.hitstop = 0.0
	g.shake_time = 0.0
	g.shake_offset = Vector2.ZERO
	g.fade_in = 0.35 if manual else 0.85
	g.has_checkpoint_prompt = false
	g.checkpoint_prompt = ""
	g.checkpoint_prompt_index = -1
	g.last_zone = Data.zone_for_player(g.player.pos.x, g.player.pos.y)
	g.bg_zone = g.last_zone
	g.camera = Vector2(g.clamp_camera_x(g.player.pos.x - 220.0), g.clamp_camera_y(g.player.pos.y - 166.0))
	g.update_camera(1.0 / 60.0, true)
	g.spawn_burst(Vector2(cp.shrine_x, cp.floor_y - 12.0), 16, [Data.rgb(0x8DF4FF), Data.rgb(0xFFE08A), Data.rgb(0xFFFFFF)], 15.0, 65.0, 0.35, 0.8, 1, 2, -25.0, ParticleKind.EMBER)
	g.toast_timer = 0.0
	g.zone_banner_timer = 0.0
	g.big_banner_timer = 0.0
	g.show_toast("THE EMBER REKINDLES", 2.0)

static func check_player_spikes(g) -> void:
	if g.player.dead or g.player.i_frames > 0.0 or g.player.is_dodge_invulnerable():
		return
	var probe: Rect2 = World.rect_offset(World.rect_inset(g.player.box(), 2.0, 0.0), 0.0, 2.0)
	var hits: Array = g.map.tiles_overlapping(probe)
	for t in hits:
		if t.tile == Data.Tile.SPIKE:
			var outcome: int = g.resolve_player_hit(Data.DamageKind.WEAK, g.player.pos.x, g.player.pos.y + 30.0, false, false, false, 1.0)
			if outcome == HitOutcome.DAMAGED:
				g.player.vel.y = -260.0
				g.player.vel.x = 0.0
				g.player.on_ground = false
			break

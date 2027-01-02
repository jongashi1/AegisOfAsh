extends RefCounted
# Player movement, weapon handling, ward hints, pickups and checkpoints.

const Data = preload("res://scripts/data.gd")
const World = preload("res://scripts/world.gd")
const Constants = preload("res://scripts/constants.gd")
const Entities = preload("res://scripts/entities.gd")
const Progression = Data.Progression

const EnemyState = Constants.EnemyState
const ParticleKind = Constants.ParticleKind
const SoundEffect = Constants.SoundEffect
const PLAYER_STAMINA_ATTACK_COST = Constants.PLAYER_STAMINA_ATTACK_COST
const PLAYER_STAMINA_DODGE_COST = Constants.PLAYER_STAMINA_DODGE_COST
const PLAYER_STAMINA_BLOCK_REGEN_DELAY = Constants.PLAYER_STAMINA_BLOCK_REGEN_DELAY
const PLAYER_STAMINA_BREAK_DURATION = Constants.PLAYER_STAMINA_BREAK_DURATION
const PLAYER_STAMINA_BREAK_REFILL = Constants.PLAYER_STAMINA_BREAK_REFILL
const PLAYER_STAMINA_REGEN_DELAY = Constants.PLAYER_STAMINA_REGEN_DELAY
const PLAYER_STAMINA_REGEN_RATE = Constants.PLAYER_STAMINA_REGEN_RATE
const PLAYER_DODGE_COOLDOWN = Constants.PLAYER_DODGE_COOLDOWN
const PLAYER_DODGE_CANCEL_COOLDOWN = Constants.PLAYER_DODGE_CANCEL_COOLDOWN
const PLAYER_DODGE_END_SPEED = Constants.PLAYER_DODGE_END_SPEED
const PLAYER_JUMP_CUT_SPEED = Constants.PLAYER_JUMP_CUT_SPEED
const PLAYER_ATTACK_MOVE_SPEED = Constants.PLAYER_ATTACK_MOVE_SPEED
const PLAYER_COYOTE_TIME = Constants.PLAYER_COYOTE_TIME
const PLAYER_JUMP_BUFFER_TIME = Constants.PLAYER_JUMP_BUFFER_TIME
const PLAYER_ATTACK_BUFFER_TIME = Constants.PLAYER_ATTACK_BUFFER_TIME
const PLAYER_DROP_TIME = Constants.PLAYER_DROP_TIME
const PLAYER_STEP_DUST_INTERVAL = Constants.PLAYER_STEP_DUST_INTERVAL
const PLAYER_STEP_DUST_SPEED = Constants.PLAYER_STEP_DUST_SPEED
const PLAYER_LAND_DUST_SPEED = Constants.PLAYER_LAND_DUST_SPEED
const MAX_MOTES = Constants.MAX_MOTES
const MOTE_DROP_CHANCE = Constants.MOTE_DROP_CHANCE
const GRAVITY = Constants.GRAVITY
const MAX_FALL = Constants.MAX_FALL
const MOVE_SPEED = Constants.MOVE_SPEED
const GROUND_ACCEL = Constants.GROUND_ACCEL
const AIR_ACCEL = Constants.AIR_ACCEL
const GROUND_FRICTION = Constants.GROUND_FRICTION
const AIR_FRICTION = Constants.AIR_FRICTION
const JUMP_SPEED = Constants.JUMP_SPEED
const DODGE_SPEED = Constants.DODGE_SPEED
const InputState = Entities.InputState
const Checkpoint = Entities.Checkpoint
const EmberMote = Entities.EmberMote
const WorldItem = Entities.WorldItem
const PlayerData = Entities.PlayerData
const EnemyData = Entities.EnemyData
static func update_player(g, input: InputState, dt: float) -> void:
	g.player.anim_time += dt
	if g.player.attack_cooldown > 0.0: g.player.attack_cooldown = maxf(0.0, g.player.attack_cooldown - dt)
	if g.player.dodge_cooldown > 0.0: g.player.dodge_cooldown = maxf(0.0, g.player.dodge_cooldown - dt)
	if g.player.i_frames > 0.0: g.player.i_frames = maxf(0.0, g.player.i_frames - dt)
	if g.player.hurt_timer > 0.0: g.player.hurt_timer = maxf(0.0, g.player.hurt_timer - dt)
	if g.player.block_flash > 0.0: g.player.block_flash = maxf(0.0, g.player.block_flash - dt)
	if g.player.stamina_flash > 0.0: g.player.stamina_flash = maxf(0.0, g.player.stamina_flash - dt)
	if g.player.drop_timer > 0.0: g.player.drop_timer = maxf(0.0, g.player.drop_timer - dt)
	if g.player.stamina_broken > 0.0:
		g.player.stamina_broken = maxf(0.0, g.player.stamina_broken - dt)
		if g.player.stamina_broken == 0.0:
			g.player.stamina = minf(g.player.stamina_max, PLAYER_STAMINA_BREAK_REFILL)
			g.player.stamina_regen_delay = PLAYER_STAMINA_REGEN_DELAY
	if g.player.stamina_regen_delay > 0.0:
		g.player.stamina_regen_delay = maxf(0.0, g.player.stamina_regen_delay - dt)
	elif not g.player.blocking and g.player.stamina_broken <= 0.0:
		g.player.stamina = minf(g.player.stamina_max, g.player.stamina + PLAYER_STAMINA_REGEN_RATE * dt)

	if input.heal_pressed:
		g.use_ember_mote()
	if input.jump_pressed: g.player.jump_buffer = PLAYER_JUMP_BUFFER_TIME
	if input.attack_pressed: g.player.attack_buffer = PLAYER_ATTACK_BUFFER_TIME
	g.player.jump_buffer = maxf(0.0, g.player.jump_buffer - dt)
	g.player.attack_buffer = maxf(0.0, g.player.attack_buffer - dt)
	if g.player.on_ground:
		g.player.coyote = PLAYER_COYOTE_TIME
		if g.player.air_dodge_used and g.player.dodge_timer <= 0.0:
			g.player.air_dodge_used = false
	else:
		g.player.coyote = maxf(0.0, g.player.coyote - dt)

	var move_input: int = (1 if input.right else 0) - (1 if input.left else 0)
	var can_control: bool = g.player.hurt_timer <= 0.0
	if input.dodge_pressed and can_control and g.player.stamina >= PLAYER_STAMINA_DODGE_COST and g.player.dodge_cooldown <= 0.0 and g.player.dodge_timer <= 0.0 and (g.player.on_ground or not g.player.air_dodge_used):
		g.start_dodge(move_input if move_input != 0 else g.player.facing)
	if g.player.dodge_timer > 0.0 and g.player.dodge_timer - dt <= 0.0:
		g.player.dodge_timer = 0.0
		g.player.vel.x = float(g.player.dodge_dir) * PLAYER_DODGE_END_SPEED
		g.player.vel.y = 0.0
		g.player.dodge_cooldown = maxf(g.player.dodge_cooldown, Progression.effective_dodge_cooldown(g.player.progression, PLAYER_DODGE_CANCEL_COOLDOWN))
		g.spawn_dust(Vector2(g.player.pos.x, g.player.pos.y), 3, -g.player.dodge_dir)
	elif g.player.dodge_timer > 0.0:
		g.player.dodge_timer = maxf(0.0, g.player.dodge_timer - dt)

	var dodging: bool = g.player.dodge_timer > 0.0
	var want_block: bool = input.block_held and g.player.equipped_shield != Data.ShieldKind.NO_SHIELD and g.player.on_ground and g.player.stamina > 0.0 and g.player.stamina_broken <= 0.0 and not dodging and g.player.hurt_timer <= 0.0
	if dodging:
		g.player.blocking = false
		g.player.attack_buffer = 0.0
	elif want_block:
		if not g.player.blocking:
			g.player.blocking = true
			g.spawn_dust(Vector2(g.player.pos.x, g.player.pos.y), 2, 0)
		if move_input != 0:
			g.player.facing = move_input
		g.player.attack_buffer = 0.0
	else:
		g.player.blocking = false
	if not dodging and not g.player.blocking and g.player.stamina_broken <= 0.0 and g.player.hurt_timer <= 0.0 and g.player.attack_buffer > 0.0 and g.player.attack_cooldown <= 0.0 and g.player.stamina >= PLAYER_STAMINA_ATTACK_COST:
		g.start_attack()
	if not dodging and not g.player.blocking and g.player.attack_timer <= 0.0 and g.player.hurt_timer <= 0.0 and move_input != 0:
		g.player.facing = move_input

	# Pressing / holding Down drops through one-way platforms. The latch makes
	# sure holding Down does not chain through several platforms at once.
	if not input.down:
		g.player.down_drop_latched = false
	if input.down and not g.player.down_drop_latched and not dodging and not g.player.blocking and g.player.hurt_timer <= 0.0 and g.player.on_ground and g.is_standing_on_platform_only():
		g.start_platform_drop()
		g.player.down_drop_latched = true

	if g.player.jump_buffer > 0.0 and g.player.coyote > 0.0 and not dodging and not g.player.blocking and g.player.hurt_timer <= 0.0:
		if input.down and g.player.on_ground and g.is_standing_on_platform_only():
			g.start_platform_drop()
			g.player.down_drop_latched = true
		else:
			g.player.vel.y = -g.player_jump_speed()
			g.player.on_ground = false
			g.player.coyote = 0.0
			g.player.jump_buffer = 0.0
			g.player.jump_cut_available = true
			g.spawn_dust(Vector2(g.player.pos.x, g.player.pos.y), 4, 0)
			g.play(SoundEffect.JUMP)
	if g.player.jump_cut_available:
		if not input.jump_held and g.player.vel.y < -PLAYER_JUMP_CUT_SPEED:
			g.player.vel.y = -PLAYER_JUMP_CUT_SPEED
			g.player.jump_cut_available = false
		elif g.player.vel.y >= 0.0:
			g.player.jump_cut_available = false

	if dodging:
		g.player.vel.x = float(g.player.dodge_dir) * DODGE_SPEED
		g.player.vel.y = 0.0
	else:
		if g.player.hurt_timer > 0.0:
			g.player.vel.x *= exp(-3.2 * dt)
		else:
			var move_speed: float = g.player_move_speed()
			var attack_move_speed: float = move_speed * (PLAYER_ATTACK_MOVE_SPEED / MOVE_SPEED)
			var max_speed: float = 0.0 if g.player.blocking else float(move_input) * (attack_move_speed if (g.player.attack_timer > 0.0 and g.player.on_ground) else move_speed)
			var accel: float
			if g.player.on_ground:
				accel = GROUND_FRICTION if max_speed == 0.0 else GROUND_ACCEL
			else:
				accel = AIR_FRICTION if max_speed == 0.0 else AIR_ACCEL
			if g.player.vel.x < max_speed:
				g.player.vel.x = minf(max_speed, g.player.vel.x + accel * dt)
			elif g.player.vel.x > max_speed:
				g.player.vel.x = maxf(max_speed, g.player.vel.x - accel * dt)
		g.player.vel.y += GRAVITY * dt
		if g.player.vel.y > MAX_FALL:
			g.player.vel.y = MAX_FALL

	var fall_speed_before: float = g.player.vel.y
	var res: World.BodyResult = World.move_body(g.player.pos, g.player.vel, g.player.w, g.player.h, dt, g.map, true, g.player.drop_timer > 0.0)
	g.player.pos = res.pos
	g.player.vel = res.vel
	if res.hit_wall and dodging:
		g.player.dodge_timer = 0.0
		g.player.vel.x = 0.0
		g.spawn_dust(Vector2(g.player.pos.x + float(g.player.dodge_dir) * 5.0, g.player.pos.y), 3, -g.player.dodge_dir)
	if dodging:
		if not res.on_ground:
			if not (g.player.on_ground and g.player.drop_timer <= 0.0):
				g.player.on_ground = res.on_ground
	else:
		g.player.on_ground = res.on_ground
	if res.landed:
		g.player.air_dodge_used = false
		g.player.jump_cut_available = false
		if fall_speed_before > PLAYER_LAND_DUST_SPEED:
			g.spawn_dust(Vector2(g.player.pos.x, g.player.pos.y), 6, 0)
	if res.hit_ceiling:
		g.player.jump_cut_available = false
	var max_x: float = float(Data.MAP_PIXEL_WIDTH) - g.player.w * 0.5
	g.player.pos.x = clampf(g.player.pos.x, g.player.w * 0.5, max_x)
	if dodging and g.player.dodge_timer == 0.0 and g.player.on_ground:
		g.player.on_ground = true

	if g.player.on_ground and absf(g.player.vel.x) > PLAYER_STEP_DUST_SPEED and not dodging:
		g.player.step_dust_timer -= dt
		if g.player.step_dust_timer <= 0.0:
			g.player.step_dust_timer = PLAYER_STEP_DUST_INTERVAL
			g.spawn_dust(Vector2(g.player.pos.x - float(g.player.facing) * 4.0, g.player.pos.y), 1, -g.player.facing)

	if g.player.attack_timer > 0.0:
		g.player.attack_timer = maxf(0.0, g.player.attack_timer - dt)
		var elapsed: float = g.player.attack_elapsed()
		var time_scale: float = g.player.attack_duration / Data.ATTACK_BASE_DURATION
		if elapsed >= Data.ATTACK_HIT_START * time_scale and elapsed <= Data.ATTACK_HIT_END * time_scale:
			g.process_sword_hits()
	g.check_player_spikes()

static func start_platform_drop(g) -> void:
	g.player.drop_timer = PLAYER_DROP_TIME
	g.player.pos.y += 1.5
	g.player.on_ground = false
	g.player.coyote = 0.0
	g.player.jump_buffer = 0.0
	g.player.vel.y = 50.0
	g.spawn_dust(Vector2(g.player.pos.x, g.player.pos.y), 4, 0)
	g.play(SoundEffect.DODGE)

static func is_standing_on_platform_only(g) -> bool:
	var T := float(Data.TILE)
	var row := floori((g.player.pos.y + 2.0) / T)
	var c0 := floori((g.player.pos.x - g.player.w * 0.5 + 1.0) / T)
	var c1 := floori((g.player.pos.x + g.player.w * 0.5 - 1.0) / T)
	var has_platform := false
	for c in range(c0, c1 + 1):
		if g.map.raw_tile(c, row) == Data.Tile.PLATFORM:
			has_platform = true
		if g.map.is_solid(c, row):
			return false
	return has_platform

static func start_dodge(g, dir: int) -> bool:
	if g.player.stamina < PLAYER_STAMINA_DODGE_COST:
		return false
	g.player.stamina = maxf(0.0, g.player.stamina - PLAYER_STAMINA_DODGE_COST)
	g.player.dodge_dir = g.player.facing if dir == 0 else dir
	g.player.facing = g.player.dodge_dir
	g.player.dodge_timer = g.player.dodge_duration
	g.player.dodge_cooldown = player_dodge_cooldown(g)
	g.player.blocking = false
	g.player.attack_timer = 0.0
	g.player.air_dodge_used = true
	g.player.vel.y = 0.0
	g.spawn_burst(Vector2(g.player.pos.x, g.player.pos.y - 8.0), 5, [Data.rgb(0x8E86B5), Data.rgb(0x4A456C)], 12.0, 42.0, 0.16, 0.3, 1, 2, 0.0, ParticleKind.DUST)
	g.play(SoundEffect.DODGE)
	return true

static func equipped_weapon_kind(g) -> int:
	return g.player.equipped_weapon

static func weapon_attack_speed(g) -> float:
	var speed: float = Data.weapon_attack_speed(g.equipped_weapon_kind())
	if g.player.equipped_shield == Data.ShieldKind.NO_SHIELD:
		speed += Data.NO_SHIELD_ATTACK_SPEED_BONUS
	if g.player.equipped_armor == Data.ArmorKind.NO_ARMOR:
		speed += Data.NO_ARMOR_ATTACK_SPEED_BONUS
	return speed

static func player_move_speed(g) -> float:
	var speed: float = MOVE_SPEED
	if g.player.equipped_armor == Data.ArmorKind.NO_ARMOR:
		speed *= Data.NO_ARMOR_MOVE_SPEED_MULT
	return Progression.effective_move_speed(g.player.progression, speed)


static func player_dodge_cooldown(g) -> float:
	return Progression.effective_dodge_cooldown(g.player.progression, PLAYER_DODGE_COOLDOWN)

static func player_jump_speed(g) -> float:
	var speed: float = JUMP_SPEED
	if g.player.equipped_armor == Data.ArmorKind.NO_ARMOR:
		speed *= Data.NO_ARMOR_JUMP_SPEED_MULT
	return speed

static func start_attack(g) -> bool:
	if g.player.stamina < PLAYER_STAMINA_ATTACK_COST:
		return false
	g.player.stamina = maxf(0.0, g.player.stamina - PLAYER_STAMINA_ATTACK_COST)
	var speed: float = maxf(0.01, g.weapon_attack_speed())
	g.player.attack_duration = Data.ATTACK_BASE_DURATION / speed
	g.player.attack_timer = g.player.attack_duration
	g.player.attack_cooldown = Data.ATTACK_BASE_COOLDOWN / speed
	g.player.attack_buffer = 0.0
	g.player.attack_hit_enemies.clear()
	g.player.attack_hit_boss = false
	g.player.attack_serial += 1
	g.play(SoundEffect.ATTACK)
	return true

static func weapon_range_level(g) -> float:
	var kind: int = g.equipped_weapon_kind()
	if kind == Data.WeaponKind.FIST and g.player.equipped_armor == Data.ArmorKind.STRAWLET:
		return Data.GUM_FIST_RANGE_LEVEL
	return Data.weapon_range(kind)

static func weapon_range_px(g) -> float:
	var kind: int = g.equipped_weapon_kind()
	if kind == Data.WeaponKind.FIST and g.player.equipped_armor == Data.ArmorKind.STRAWLET:
		return Data.GUM_FIST_RANGE_PX
	return Data.weapon_range_px(kind)

static func sword_hitbox(g) -> Rect2:
	var range_px: float = g.weapon_range_px()
	var kind: int = g.equipped_weapon_kind()
	var height: float = Data.weapon_hitbox_height(kind)
	if g.player.facing > 0:
		return Rect2(g.player.pos.x + g.player.w * 0.5 - 3.0, g.player.pos.y - height - 3.0, range_px, height)
	return Rect2(g.player.pos.x - g.player.w * 0.5 + 3.0 - range_px, g.player.pos.y - height - 3.0, range_px, height)

static func weapon_damage_split(g) -> Dictionary:
	var kind: int = g.equipped_weapon_kind()
	return Progression.effective_weapon_damage_split(
		g.player.progression,
		Data.weapon_physical(kind),
		Data.weapon_magical(kind))

static func process_sword_hits(g) -> void:
	var hb: Rect2 = g.sword_hitbox()
	var split: Dictionary = g.weapon_damage_split()
	var phys: float = float(split["physical"])
	var mag: float = float(split["magical"])
	var hit_enemy_or_boss := false
	for i in range(g.enemies.size()):
		var e: EnemyData = g.enemies[i]
		if e.is_gone or e.state == EnemyState.DEAD or g.enemy_room(e) != g.current_room:
			continue
		if g.player.hit_enemy(e.id):
			continue
		if hb.intersects(g.enemy_body_box(e)):
			g.player.attack_hit_enemies.append(e.id)
			g.damage_enemy_split(i, phys, mag, g.player.pos.x)
			hit_enemy_or_boss = true
	if g.boss.can_be_hit() and not g.player.attack_hit_boss and hb.intersects(World.rect_inset(g.boss.box(), 1.0, 1.0)):
		g.player.attack_hit_boss = true
		g.damage_boss_split(phys, mag, false)
		hit_enemy_or_boss = true
	var overlapped: Array = g.map.tiles_overlapping(hb)
	for t in overlapped:
		if t.tile == Data.Tile.CRACKED:
			if g.player.equipped_weapon == Data.WeaponKind.EMBERBRAND:
				var removed: Array = g.map.shatter_cracked(t.col, t.row)
				if not removed.is_empty():
					g.on_cracked_broken(removed)
			elif g.wall_hint_cooldown <= 0.0:
				g.wall_hint_cooldown = 2.6
				g.spawn_clang(Vector2(float(t.col) * float(Data.TILE) + (0.0 if g.player.facing > 0 else float(Data.TILE)), g.player.pos.y - 12.0), Data.rgb(0xFFD28A))
				g.add_shake(1.5)
				g.show_toast("CRACKED STONE. A SHARPER BLADE COULD SUNDER IT.", 2.6)
				g.play(SoundEffect.DENY_SOFT)
		elif t.tile == Data.Tile.WARD:
			if g.ward_hint_cooldown <= 0.0:
				g.ward_hint_cooldown = 2.4
				g.spawn_clang(Vector2(g.player.pos.x + float(g.player.facing) * float(Data.TILE), g.player.pos.y - 12.0), Data.rgb(0xFF6BDB))
				g.add_shake(1.5)
				if g.player.equipped_shield == Data.ShieldKind.AEGIS_CORE:
					g.show_toast("STEEL CANNOT UNMAKE A HEX WARD. RAISE THE AEGIS [K]!", 2.8)
				else:
					g.show_toast("STEEL IS NOTHING TO A HEX WARD.", 2.4)
				g.play(SoundEffect.DENY)
	if hit_enemy_or_boss:
		g.hitstop = maxf(g.hitstop, 0.035)
		g.add_shake(1.4, 0.12)

static func on_cracked_broken(g, removed: Array) -> void:
	var half_tile: float = float(Data.TILE) * 0.5
	for cr in removed:
		var center := Vector2(float(cr.x) * float(Data.TILE) + half_tile, float(cr.y) * float(Data.TILE) + half_tile)
		g.spawn_burst(center, 5, [Data.rgb(0x8A6A72), Data.rgb(0x5A4350), Data.rgb(0xFFB057)], 25.0, 80.0, 0.3, 0.6, 1, 2, 240.0, ParticleKind.DEBRIS)
	g.add_shake(4.5, 0.3)
	g.hitstop = maxf(g.hitstop, 0.06)
	g.play(SoundEffect.SHATTER)

static func handle_ward_and_hints(g) -> void:
	var p: PlayerData = g.player
	var T := float(Data.TILE)
	var half_tile: float = T * 0.5
	var has_near_ward := false
	var near_ward := Vector2i.ZERO
	var min_dist := 999.0
	var probe_cols := [floori((p.pos.x - 24.0) / T), floori(p.pos.x / T), floori((p.pos.x + 24.0) / T)]
	var probe_rows := [floori((p.pos.y - 30.0) / T), floori((p.pos.y - 14.0) / T), floori((p.pos.y - 2.0) / T)]
	for r in probe_rows:
		for c in probe_cols:
			if g.map.raw_tile(c, r) == Data.Tile.WARD:
				var cx := float(c) * T + half_tile
				var cy := float(r) * T + half_tile
				var d: float = absf(cx - p.pos.x) + absf(cy - (p.pos.y - 12.0))
				if d < min_dist:
					min_dist = d
					has_near_ward = true
					near_ward = Vector2i(c, r)
	if not has_near_ward:
		return
	var wc: int = near_ward.x
	var wr: int = near_ward.y
	if p.equipped_shield == Data.ShieldKind.AEGIS_CORE and p.blocking and p.stamina_broken <= 0.0:
		var front_x: float = p.pos.x + float(p.facing) * 12.0
		var fcol := floori(front_x / T)
		var frow0 := floori((p.pos.y - 24.0) / T)
		var frow1 := floori((p.pos.y - 2.0) / T)
		var has_target := false
		var target := Vector2i.ZERO
		for r in range(frow0, frow1 + 1):
			if g.map.raw_tile(fcol, r) == Data.Tile.WARD:
				has_target = true
				target = Vector2i(fcol, r)
				break
		if not has_target and absf(float(wc) * T - front_x) < 14.0:
			has_target = true
			target = Vector2i(wc, wr)
		if has_target:
			var removed: Array = g.map.shatter_ward(target.x, target.y)
			if not removed.is_empty():
				g.ward_broken = true
				for cr in removed:
					var center := Vector2(float(cr.x) * T + half_tile, float(cr.y) * T + half_tile)
					g.spawn_burst(center, 10, [Data.rgb(0xFF6BDB), Data.rgb(0x9C62FF), Data.rgb(0x8DF4FF), Data.rgb(0xFFFFFF)], 30.0, 120.0, 0.35, 0.8, 1, 3, 40.0, ParticleKind.SPARK)
				g.add_shake(6.0, 0.4)
				g.hitstop = maxf(g.hitstop, 0.08)
				g.player.i_frames = maxf(g.player.i_frames, 0.3)
				g.big_banner_timer = 0.0
				if target.y >= 36:
					g.show_toast("THE HEX WARD SHATTERS. A HIDDEN VAULT OPENS.", 3.0)
				else:
					g.show_toast("THE HEX WARD SHATTERS. THE KING'S APPROACH IS OPEN.", 3.4)
				g.play(SoundEffect.SHATTER)
	elif p.equipped_shield == Data.ShieldKind.AEGIS_CORE and g.ward_hint_cooldown <= 0.0:
		g.ward_hint_cooldown = 3.4
		g.show_toast("HOLD K AND FACE THE WARD TO SHATTER IT WITH THE AEGIS.", 3.0)
	elif p.equipped_shield == Data.ShieldKind.NO_SHIELD and g.ward_hint_cooldown <= 0.0:
		g.ward_hint_cooldown = 3.4
		g.show_toast("%s. ONLY THE %s CAN UNMAKE THIS WARD." % [
			Data.equipment_name(Data.EquipSlot.SHIELD, Data.ShieldKind.NO_SHIELD),
			Data.equipment_name(Data.EquipSlot.SHIELD, Data.ShieldKind.AEGIS_CORE),
		], 3.0)
	elif p.equipped_shield != Data.ShieldKind.AEGIS_CORE and g.ward_hint_cooldown <= 0.0 and p.blocking:
		g.ward_hint_cooldown = 3.4
		g.show_toast("YOUR SHIELD IS TOO PLAIN. THE %s COULD UNMAKE IT." % Data.equipment_name(Data.EquipSlot.SHIELD, Data.ShieldKind.AEGIS_CORE), 3.0)

static func handle_pickups(g) -> void:
	var c: Vector2 = g.player.center()
	var max_motes: int = g.max_motes()
	for i in range(g.items.size()):
		if g.items[i].collected:
			continue
		var it: WorldItem = g.items[i]
		if g.item_room(it) != g.current_room:
			continue
		if it.kind == Data.ItemKind.MOTE and g.stats.motes >= max_motes:
			continue
		if c.distance_to(Vector2(it.x, it.y)) < 17.0:
			g.items[i].collected = true
			g.collect_item(it.kind, Vector2(it.x, it.y))
	for i in range(g.motes.size()):
		if g.motes[i].collected or g.stats.motes >= max_motes:
			continue
		var m: EmberMote = g.motes[i]
		if g.mote_room(m) != g.current_room:
			continue
		if c.distance_to(Vector2(m.x, m.y)) < 15.0:
			g.motes[i].collected = true
			g.stats.motes += 1
			g.spawn_burst(Vector2(m.x, m.y), 14, [Data.rgb(0xFFE08A), Data.rgb(0xFF9B4A), Data.rgb(0xFFFFFF)], 20.0, 75.0, 0.3, 0.7, 1, 2, -20.0, ParticleKind.EMBER)
			g.show_toast("EMBER MOTE CLAIMED  -  PRESS H TO HEAL", 1.2)
			g.play(SoundEffect.MOTE)

static func pending_mote_count(g) -> int:
	var n := 0
	for m in g.motes:
		if not m.collected:
			n += 1
	return n

static func maybe_drop_mote(g, point: Vector2) -> bool:
	if g.stats.motes + g.pending_mote_count() >= g.max_motes():
		return false
	if not g.rng.chance(MOTE_DROP_CHANCE):
		return false
	var m := EmberMote.new(point.x, point.y, false)
	m.room = Data.room_for_position(m.x, m.y)
	g.motes.append(m)
	return true

static func use_ember_mote(g) -> void:
	if g.stats.motes <= 0:
		g.show_toast("NO EMBER MOTE TO SPEND", 1.4)
		g.play(SoundEffect.DENY_SOFT)
		return
	if g.player.hp >= g.player.max_hp:
		g.show_toast("ALREADY AT FULL HEALTH", 1.4)
		g.play(SoundEffect.DENY_SOFT)
		return
	g.stats.motes -= 1
	var heal_amount: float = Progression.effective_mote_heal_amount(g.player.progression)
	g.player.hp = minf(float(g.player.max_hp), g.player.hp + heal_amount)
	g.spawn_burst(g.player.center(), 16, [Data.rgb(0xFFE08A), Data.rgb(0xFF9B4A), Data.rgb(0xFFFFFF), Data.rgb(0xFFC9A0)], 18.0, 65.0, 0.3, 0.7, 1, 2, -25.0, ParticleKind.EMBER)
	var restored_text: String = "TWO HEARTS RESTORED" if heal_amount >= 2.0 else "ONE HEART RESTORED"
	g.show_toast("EMBER MOTE SPENT  -  " + restored_text, 1.8)
	g.play(SoundEffect.REST)

static func collect_item(g, kind: int, point: Vector2) -> void:
	if kind == Data.ItemKind.SWORD:
		g.player.owned_weapons[Data.WeaponKind.EMBERBRAND] = true
		g.player.equipped_weapon = Data.WeaponKind.EMBERBRAND
		g.player.hp = g.player.max_hp
		g.player.stamina = g.player.stamina_max
		g.spawn_burst(point, 34, [Data.rgb(0xFFD36A), Data.rgb(0xFF8A2E), Data.rgb(0xFFFFFF), Data.rgb(0xFFE9A8)], 25.0, 135.0, 0.4, 1.0, 1, 3, 20.0, ParticleKind.EMBER)
		g.add_shake(5.0, 0.35)
		g.hitstop = maxf(g.hitstop, 0.07)
		g.show_big_banner(Data.equipment_name(Data.EquipSlot.WEAPON, Data.WeaponKind.EMBERBRAND), ["YOUR SWORD TAKES AN EMBER EDGE.", "J SLASHES HARDER AND SHATTERS CRACKED STONE."], Data.rgb(0xFFC857), 2.6)
		g.play(SoundEffect.PICKUP)
	elif kind == Data.ItemKind.SHIELD:
		g.player.owned_shields[Data.ShieldKind.AEGIS_CORE] = true
		g.player.equipped_shield = Data.ShieldKind.AEGIS_CORE
		g.player.hp = g.player.max_hp
		g.player.stamina = g.player.stamina_max
		g.spawn_burst(point, 34, [Data.rgb(0x8DF4FF), Data.rgb(0xFFE08A), Data.rgb(0xFFFFFF), Data.rgb(0x6FE3D4)], 25.0, 135.0, 0.4, 1.0, 1, 3, 20.0, ParticleKind.EMBER)
		g.add_shake(5.0, 0.35)
		g.hitstop = maxf(g.hitstop, 0.07)
		g.show_big_banner(Data.equipment_name(Data.EquipSlot.SHIELD, Data.ShieldKind.AEGIS_CORE), ["YOUR SHIELD BECOMES A DAWNING WALL.", "HOLD K TO REFLECT BOLTS AND SHATTER HEX WARDS."], Data.rgb(0x8DF4FF), 2.6)
		g.play(SoundEffect.PICKUP)
	elif kind == Data.ItemKind.ARMOR_MAIL:
		g.player.owned_armors[Data.ArmorKind.MAIL] = true
		if g.player.equipped_armor == Data.ArmorKind.GARB:
			g._equip_armor(Data.ArmorKind.MAIL)
		g.player.hp = g.player.max_hp
		g.spawn_burst(point, 28, [Data.rgb(0xB8C8E0), Data.rgb(0xFFFFFF), Data.rgb(0x6A7C99)], 25.0, 120.0, 0.4, 0.9, 1, 3, 20.0, ParticleKind.EMBER)
		g.add_shake(4.0, 0.3)
		g.show_big_banner(Data.equipment_name(Data.EquipSlot.ARMOR, Data.ArmorKind.MAIL), [
			"A HIDDEN ARMOR RELIC.",
			"PROTECTION: %s." % str(Data.equipment_def(Data.EquipSlot.ARMOR, Data.ArmorKind.MAIL).get("protection", "")),
		], Data.rgb(0xA9BEDB), 2.2)
		g.play(SoundEffect.PICKUP)
	elif kind == Data.ItemKind.ARMOR_PLATE:
		g.player.owned_armors[Data.ArmorKind.PLATE] = true
		g._equip_armor(Data.ArmorKind.PLATE)
		g.player.hp = g.player.max_hp
		g.spawn_burst(point, 28, [Data.rgb(0xFFB05A), Data.rgb(0xFFE08A), Data.rgb(0xFFFFFF)], 25.0, 120.0, 0.4, 0.9, 1, 3, 20.0, ParticleKind.EMBER)
		g.add_shake(4.0, 0.3)
		g.show_big_banner(Data.equipment_name(Data.EquipSlot.ARMOR, Data.ArmorKind.PLATE), [
			"A HIDDEN ARMOR RELIC.",
			"PROTECTION: %s." % str(Data.equipment_def(Data.EquipSlot.ARMOR, Data.ArmorKind.PLATE).get("protection", "")),
		], Data.rgb(0xFFB35C), 2.2)
		g.play(SoundEffect.PICKUP)
	elif kind == Data.ItemKind.ARMOR_STRAWLET:
		g.player.owned_armors[Data.ArmorKind.STRAWLET] = true
		if g.player.equipped_armor == Data.ArmorKind.GARB:
			g._equip_armor(Data.ArmorKind.STRAWLET)
		g.player.hp = g.player.max_hp
		g.spawn_burst(point, 28, [Data.rgb(0xFFE45C), Data.rgb(0xFFC20E), Data.rgb(0xED1C24), Data.rgb(0xFFFFFF)], 25.0, 120.0, 0.4, 0.9, 1, 3, 20.0, ParticleKind.EMBER)
		g.add_shake(4.0, 0.3)
		g.show_big_banner(Data.equipment_name(Data.EquipSlot.ARMOR, Data.ArmorKind.STRAWLET), [
			"A SIMPLE STRAW HAT.",
			"GUM: FIST RANGE BECOMES 4.0.",
		], Data.rgb(0xFFC20E), 2.2)
		g.play(SoundEffect.PICKUP)
	elif kind == Data.ItemKind.MOTE:
		g.stats.motes = mini(g.max_motes(), g.stats.motes + 1)
		g.spawn_burst(point, 14, [Data.rgb(0xFFE08A), Data.rgb(0xFF9B4A), Data.rgb(0xFFFFFF)], 20.0, 75.0, 0.3, 0.7, 1, 2, -20.0, ParticleKind.EMBER)
		g.show_toast("SECRET EMBER MOTE CLAIMED - PRESS H TO HEAL", 1.2)
		g.play(SoundEffect.MOTE)
	elif kind == Data.ItemKind.SPARK:
		# TODO: Add a gameplay way to obtain Sparks (enemy drops, rewards, secrets, etc.).
		g.add_sparks(1)
		g.spawn_burst(point, 12, [Data.rgb(0xFFF0A0), Data.rgb(0xFFC928), Data.rgb(0xFFFFFF)], 20.0, 70.0, 0.25, 0.6, 1, 2, -10.0, ParticleKind.SPARK)
		g.show_toast("SPARK CLAIMED  -  SPEND IN STATS", 1.4)
		g.play(SoundEffect.PICKUP)

static func handle_checkpoint(g, input: InputState) -> void:
	g.has_checkpoint_prompt = false
	g.checkpoint_prompt = ""
	g.checkpoint_prompt_index = -1
	if not (g.player.on_ground and not g.player.dead and g.player.hurt_timer <= 0.0):
		return
	for i in range(g.checkpoints.size()):
		var cp: Checkpoint = g.checkpoints[i]
		if g.checkpoint_room(cp) != g.current_room:
			continue
		if absf(g.player.pos.x - cp.shrine_x) < 22.0 and absf(g.player.pos.y - cp.floor_y) < 3.0:
			g.has_checkpoint_prompt = true
			g.checkpoint_prompt = "E - REST AT THE EMBER SHRINE"
			g.checkpoint_prompt_index = i
			if input.interact_pressed:
				g.rest_at_checkpoint(i)
			break

static func rest_at_checkpoint(g, index: int) -> void:
	g.respawn_index = index
	g.player.hp = g.player.max_hp
	g.player.stamina = g.player.stamina_max
	g.player.stamina_broken = 0.0
	g.player.attack_timer = 0.0
	g.player.dodge_timer = 0.0
	g.player.vel = Vector2.ZERO
	g.build_enemies()
	var kept: Array = []
	for pr in g.projectiles:
		if pr.friendly:
			kept.append(pr)
		else:
			g.spawn_puff(pr.pos, Data.rgb(0xFFB06A))
	g.projectiles = kept
	var cp: Checkpoint = g.checkpoints[index]
	var p := Vector2(cp.shrine_x, cp.floor_y - 10.0)
	g.spawn_burst(p, 18, [Data.rgb(0x8DF4FF), Data.rgb(0xFFE08A), Data.rgb(0xFFFFFF)], 15.0, 70.0, 0.3, 0.8, 1, 2, -30.0, ParticleKind.EMBER)
	g.add_shake(2.0, 0.2)
	g.show_toast("RESTED. THE EMBER REMEMBERS THIS PLACE.", 2.2)
	g.play(SoundEffect.REST)

extends RefCounted
# Boss spawning, state machine, attacks, damage and debug helpers.

const Data = preload("res://scripts/data.gd")
const World = preload("res://scripts/world.gd")
const Constants = preload("res://scripts/constants.gd")
const Entities = preload("res://scripts/entities.gd")

const HitOutcome = Constants.HitOutcome
const BossState = Constants.BossState
const BossMove = Constants.BossMove
const ParticleKind = Constants.ParticleKind
const ProjectileKind = Constants.ProjectileKind
const SoundEffect = Constants.SoundEffect
const ARENA_MIN_X = Constants.ARENA_MIN_X
const ARENA_MAX_X = Constants.ARENA_MAX_X
const ARENA_FLOOR_Y = Constants.ARENA_FLOOR_Y
const ARENA_DASH_MARGIN = Constants.ARENA_DASH_MARGIN
const ARENA_LEAP_TARGET_MARGIN = Constants.ARENA_LEAP_TARGET_MARGIN
const GRAVITY = Constants.GRAVITY
const BOSS_SPAWN_X = Constants.BOSS_SPAWN_X
const BOSS_SPAWN_RESET_MARGIN = Constants.BOSS_SPAWN_RESET_MARGIN
const BOSS_HP_CHIP_RATE = Constants.BOSS_HP_CHIP_RATE
const BOSS_IDLE_SPEED_P1 = Constants.BOSS_IDLE_SPEED_P1
const BOSS_IDLE_SPEED_P2 = Constants.BOSS_IDLE_SPEED_P2
const BOSS_DASH_SPEED_P1 = Constants.BOSS_DASH_SPEED_P1
const BOSS_DASH_SPEED_P2 = Constants.BOSS_DASH_SPEED_P2
const BOSS_VOLLEY_SPEED_P1 = Constants.BOSS_VOLLEY_SPEED_P1
const BOSS_VOLLEY_SPEED_P2 = Constants.BOSS_VOLLEY_SPEED_P2
const BOSS_SHOCKWAVE_SPEED_P1 = Constants.BOSS_SHOCKWAVE_SPEED_P1
const BOSS_SHOCKWAVE_SPEED_P2 = Constants.BOSS_SHOCKWAVE_SPEED_P2
const BOSS_CONTACT_COOLDOWN_BLOCKED = Constants.BOSS_CONTACT_COOLDOWN_BLOCKED
const BOSS_CONTACT_COOLDOWN_HIT = Constants.BOSS_CONTACT_COOLDOWN_HIT
const BOSS_CONTACT_COOLDOWN_OTHER = Constants.BOSS_CONTACT_COOLDOWN_OTHER
const BossData = Entities.BossData
static func reset_boss(g) -> void:
	g.boss = BossData.new()
	g.boss.pos = Vector2(BOSS_SPAWN_X, ARENA_FLOOR_Y)
	g.boss.hp_chip = float(g.boss.max_hp)

static func start_boss_fight(g) -> void:
	g.boss.active = true
	g.boss.alive = true
	g.boss.state = BossState.INTRO
	g.boss.timer = 1.65
	g.boss.state_time = 0.0
	g.boss.facing = -1
	g.boss.idle_cooldown = 0.5
	g.boss.last_move = -1
	if g.boss.pos.x < ARENA_MIN_X + BOSS_SPAWN_RESET_MARGIN:
		g.boss.pos.x = BOSS_SPAWN_X
	g.boss.pos.y = ARENA_FLOOR_Y
	g.map.set_arena_gate(true)
	g.add_shake(7.0, 0.5)
	g.show_big_banner("THE HOLLOW KING", ["LAST WARDEN OF THE EMBER CROWN"], Data.rgb(0xFF6B4A), 2.8)
	g.zone_banner_timer = 0.0
	g.spawn_burst(Vector2(g.boss.pos.x, g.boss.pos.y - 28.0), 26, [Data.rgb(0xFF6B4A), Data.rgb(0xFFB347), Data.rgb(0x7A2A4A)], 30.0, 120.0, 0.5, 1.1, 1, 2, 60.0, ParticleKind.EMBER)
	g.play(SoundEffect.BOSS_ROAR)

static func update_dying_boss(g, dt: float) -> void:
	g.boss.timer -= dt
	g.boss.anim_time += dt
	g.boss.state_time += dt
	if g.boss.flash > 0.0:
		g.boss.flash = maxf(0.0, g.boss.flash - dt)
	g.boss.death_fx_timer -= dt
	if g.boss.death_fx_timer <= 0.0:
		g.boss.death_fx_timer = 0.055
		var p := Vector2(g.boss.pos.x + g.rng.range(-13.0, 13.0), g.boss.pos.y - g.rng.range(8.0, 50.0))
		g.spawn_burst(p, 3, [Data.rgb(0xFFE08A), Data.rgb(0xFF7A2E), Data.rgb(0xFFF6D0), Data.rgb(0xC4453C)], 12.0, 75.0, 0.4, 1.0, 1, 3, -45.0, ParticleKind.EMBER)
		g.add_shake(g.rng.range(2.0, 5.0), 0.16)
	if g.boss.timer <= 0.0:
		g.finish_run()

static func finish_run(g) -> void:
	if g.screen == Data.ScreenState.ENDING:
		return
	g.boss.state = BossState.DEAD
	g.boss.alive = false
	g.boss_defeated = true
	g.stats.time = g.run_time
	g.ending_timer = 0.0
	g.screen = Data.ScreenState.ENDING
	g.play(SoundEffect.BOSS_DEATH)

static func boss_move_x(g, speed: float, dt: float) -> void:
	var dir: float = -1.0 if g.player.pos.x < g.boss.pos.x else 1.0
	g.boss.pos.x += dir * speed * dt
	g.boss.pos.x = clampf(g.boss.pos.x, ARENA_MIN_X, ARENA_MAX_X)

static func choose_boss_move(g) -> void:
	var dist: float = absf(g.player.pos.x - g.boss.pos.x)
	var options: Array = []
	if dist < 98.0:
		options.append(BossMove.CLEAVE)
		if g.boss.phase == 2:
			options.append(BossMove.CLEAVE)
	if dist > 54.0:
		options.append(BossMove.DASH)
		options.append(BossMove.LEAP)
	options.append(BossMove.VOLLEY)
	if g.boss.phase == 2:
		options.append(BossMove.DASH)
	if options.size() > 2 and g.boss.last_move != -1:
		options.erase(g.boss.last_move)
	if options.is_empty():
		options.append(BossMove.VOLLEY)
	var move: int = options[g.rng.int_range(0, options.size() - 1)]
	g.boss.last_move = move
	g.boss.swing_hit_player = false
	g.boss.state_time = 0.0
	g.boss.sweep_sound_played = false
	g.boss.facing = -1 if g.player.pos.x < g.boss.pos.x else 1
	match move:
		BossMove.CLEAVE:
			g.boss.state = BossState.CLEAVE_WINDUP
			g.boss.timer = 0.40 if g.boss.phase == 2 else 0.52
			g.boss.combo_left = 1 if g.boss.phase == 2 else 0
			g.play(SoundEffect.BOSS_CAST)
		BossMove.DASH:
			g.boss.state = BossState.DASH_WINDUP
			g.boss.timer = 0.34 if g.boss.phase == 2 else 0.46
			g.play(SoundEffect.BOSS_CAST)
		BossMove.LEAP:
			g.boss.state = BossState.LEAP_CROUCH
			g.boss.timer = 0.28 if g.boss.phase == 2 else 0.36
			g.play(SoundEffect.BOSS_CAST)
		BossMove.VOLLEY:
			g.boss.state = BossState.VOLLEY_WINDUP
			g.boss.timer = 0.42 if g.boss.phase == 2 else 0.52
			g.play(SoundEffect.BOSS_CAST)

static func after_boss_attack(g) -> void:
	g.boss.state = BossState.IDLE
	g.boss.state_time = 0.0
	g.boss.idle_cooldown = g.rng.range(0.24, 0.48) if g.boss.phase == 2 else g.rng.range(0.46, 0.80)
	g.boss.vel = Vector2.ZERO

static func start_phase_shift(g) -> void:
	g.boss.pending_phase_shift = false
	g.boss.phase = 1
	g.boss.state = BossState.PHASE_SHIFT
	g.boss.timer = 1.05
	g.boss.state_time = 0.0
	g.boss.vel = Vector2.ZERO
	g.boss.swing_hit_player = true
	g.boss.contact_cooldown = 99.0
	var kept: Array = []
	for pr in g.projectiles:
		if pr.friendly:
			kept.append(pr)
		else:
			g.spawn_puff(pr.pos, Data.rgb(0xFF8A4A))
	g.projectiles = kept
	g.add_shake(8.0, 0.55)
	g.spawn_burst(Vector2(g.boss.pos.x, g.boss.pos.y - 26.0), 40, [Data.rgb(0xFF6B35), Data.rgb(0xFFE08A), Data.rgb(0xB33A6A), Data.rgb(0xFFFFFF)], 35.0, 160.0, 0.4, 1.0, 1, 3, 30.0, ParticleKind.EMBER)
	g.show_toast("THE CROWN BLAZES WITH OLD FIRE!", 2.6)
	g.play(SoundEffect.BOSS_ROAR)

static func fire_boss_volley(g) -> void:
	var origin := Vector2(g.boss.pos.x + float(g.boss.facing) * 10.0, g.boss.pos.y - 34.0)
	var target: Vector2 = g.player.center()
	var base: float = atan2(target.y - origin.y, target.x - origin.x)
	var count: int = 5 if g.boss.phase == 2 else 3
	var spread: float = 0.44 if g.boss.phase == 2 else 0.24
	var speed: float = BOSS_VOLLEY_SPEED_P2 if g.boss.phase == 2 else BOSS_VOLLEY_SPEED_P1
	for j in range(count):
		var t: float = 0.0 if count == 1 else float(j) / float(count - 1) - 0.5
		var ang: float = base + t * 2.0 * spread
		var v := Vector2(cos(ang) * speed, sin(ang) * speed)
		var ember = g.make_projectile(origin, v, 4.0, false, ProjectileKind.EMBER, 1, true, 4.2)
		ember.damage_kind = Data.DamageKind.BOSS
		g.projectiles.append(ember)
	g.spawn_burst(origin, 12, [Data.rgb(0xFFD36A), Data.rgb(0xFF7A2E), Data.rgb(0xFFFFFF)], 30.0, 100.0, 0.15, 0.4, 1, 2, 0.0, ParticleKind.EMBER)
	g.add_shake(2.5, 0.2)

static func on_boss_land(g) -> void:
	var bx: float = g.boss.pos.x
	g.add_shake(8.0, 0.38)
	g.spawn_burst(Vector2(bx, ARENA_FLOOR_Y - 4.0), 24, [Data.rgb(0xFFB06A), Data.rgb(0x8E6A7A), Data.rgb(0xFFE08A), Data.rgb(0x4A3552)], 35.0, 160.0, 0.25, 0.6, 1, 3, 260.0, ParticleKind.DUST)
	var speed: float = BOSS_SHOCKWAVE_SPEED_P2 if g.boss.phase == 2 else BOSS_SHOCKWAVE_SPEED_P1
	var wave_l = g.make_projectile(Vector2(bx - float(Data.TILE), ARENA_FLOOR_Y - 9.0), Vector2(-speed, 0.0), 7.0, false, ProjectileKind.SHOCKWAVE, 1, false, 2.4)
	wave_l.damage_kind = Data.DamageKind.BOSS
	g.projectiles.append(wave_l)
	var wave_r = g.make_projectile(Vector2(bx + float(Data.TILE), ARENA_FLOOR_Y - 9.0), Vector2(speed, 0.0), 7.0, false, ProjectileKind.SHOCKWAVE, 1, false, 2.4)
	wave_r.damage_kind = Data.DamageKind.BOSS
	g.projectiles.append(wave_r)
	g.hitstop = maxf(g.hitstop, 0.05)
	g.play(SoundEffect.BOSS_SLAM)

static func update_boss(g, dt: float) -> void:
	if g.current_room != Data.Room.APPROACH:
		return
	var d: float = dt
	g.boss.anim_time += dt
	if g.boss.flash > 0.0:
		g.boss.flash = maxf(0.0, g.boss.flash - dt)
	if g.boss.invuln > 0.0:
		g.boss.invuln = maxf(0.0, g.boss.invuln - dt)
	if g.boss.contact_cooldown > 0.0 and g.boss.contact_cooldown < 90.0:
		g.boss.contact_cooldown = maxf(0.0, g.boss.contact_cooldown - dt)
	if g.boss.state == BossState.DORMANT or g.boss.state == BossState.DEAD or g.boss.state == BossState.DYING or not g.boss.active:
		return
	var px: float = g.player.pos.x
	g.boss.state_time += dt
	g.boss.timer -= dt

	match g.boss.state:
		BossState.INTRO:
			if g.boss.timer <= 0.0:
				g.boss.state = BossState.IDLE
				g.boss.state_time = 0.0
				g.boss.idle_cooldown = 0.45
				g.boss.contact_cooldown = 0.2
				g.boss.facing = -1 if px < g.boss.pos.x else 1
		BossState.PHASE_SHIFT:
			if g.boss.timer <= 0.0:
				g.boss.phase = 2
				g.boss.contact_cooldown = 0.3
				g.after_boss_attack()
				g.boss.idle_cooldown = 0.25
				g.spawn_burst(Vector2(g.boss.pos.x, g.boss.pos.y - 26.0), 30, [Data.rgb(0xFF6B35), Data.rgb(0xFFE08A), Data.rgb(0xFFFFFF)], 30.0, 140.0, 0.3, 0.8, 1, 3, 20.0, ParticleKind.EMBER)
				g.add_shake(5.0, 0.3)
		BossState.IDLE:
			if g.boss.timer <= 0.0 and g.boss.idle_cooldown > 0.0:
				g.boss.idle_cooldown = 0.0
			if g.boss.idle_cooldown > 0.0:
				g.boss.facing = -1 if px < g.boss.pos.x else 1
				g.boss.idle_cooldown -= dt
				var dist: float = absf(px - g.boss.pos.x)
				if dist > 78.0:
					g.boss_move_x(BOSS_IDLE_SPEED_P2 if g.boss.phase == 2 else BOSS_IDLE_SPEED_P1, dt)
				if g.boss.idle_cooldown <= 0.0:
					g.boss.idle_cooldown = 0.0
					g.choose_boss_move()
			else:
				g.choose_boss_move()
		BossState.CLEAVE_WINDUP:
			if g.boss.timer <= 0.0:
				g.boss.state = BossState.CLEAVE_ACTIVE
				g.boss.state_time = 0.0
				g.boss.timer = 0.17 if g.boss.phase == 2 else 0.19
				g.boss.swing_hit_player = false
				g.boss.sweep_sound_played = false
				g.add_shake(2.2, 0.15)
		BossState.CLEAVE_ACTIVE:
			if not g.boss.sweep_sound_played:
				g.boss.sweep_sound_played = true
				g.play(SoundEffect.ATTACK)
			if not g.boss.swing_hit_player and g.boss_cleave_hitbox().intersects(World.rect_inset(g.player.box(), -1.0, -1.0)):
				g.boss.swing_hit_player = true
				g.resolve_player_hit(Data.DamageKind.BOSS, g.boss.pos.x + float(g.boss.facing) * 38.0, g.boss.pos.y - 22.0, true, true)
			if g.boss.timer <= 0.0:
				if g.boss.phase == 2 and g.boss.combo_left > 0:
					g.boss.combo_left -= 1
					g.boss.state = BossState.CLEAVE_WINDUP
					g.boss.state_time = 0.0
					g.boss.timer = 0.26
					g.boss.facing = -1 if px < g.boss.pos.x else 1
					g.boss.swing_hit_player = false
					g.boss.sweep_sound_played = false
				else:
					g.boss.state = BossState.CLEAVE_RECOVER
					g.boss.state_time = 0.0
					g.boss.timer = 0.46 if g.boss.phase == 2 else 0.64
		BossState.CLEAVE_RECOVER:
			if g.boss.timer <= 0.0:
				g.after_boss_attack()
		BossState.DASH_WINDUP:
			if g.boss.timer <= 0.0:
				g.boss.state = BossState.DASH_ACTIVE
				g.boss.state_time = 0.0
				g.boss.timer = 0.5
				g.boss.swing_hit_player = false
				g.boss.sweep_sound_played = false
		BossState.DASH_ACTIVE:
			var speed: float = BOSS_DASH_SPEED_P2 if g.boss.phase == 2 else BOSS_DASH_SPEED_P1
			if not g.boss.sweep_sound_played:
				g.boss.sweep_sound_played = true
				g.play(SoundEffect.DODGE)
			g.boss.pos.x += float(g.boss.facing) * speed * d
			if g.rng.chance(0.55):
				g.spawn_burst(Vector2(g.boss.pos.x - float(g.boss.facing) * 8.0, ARENA_FLOOR_Y - 2.0), 1, [Data.rgb(0x8A6A7A), Data.rgb(0x5A4355)], 8.0, 30.0, 0.18, 0.32, 1, 2, -20.0, ParticleKind.DUST)
			var hit_boundary := false
			if g.boss.pos.x <= ARENA_MIN_X + ARENA_DASH_MARGIN:
				g.boss.pos.x = ARENA_MIN_X + ARENA_DASH_MARGIN
				hit_boundary = true
			if g.boss.pos.x >= ARENA_MAX_X - ARENA_DASH_MARGIN:
				g.boss.pos.x = ARENA_MAX_X - ARENA_DASH_MARGIN
				hit_boundary = true
			var rebounded := false
			if not g.boss.swing_hit_player and g.boss_dash_hitbox().intersects(World.rect_inset(g.player.box(), -1.0, -1.0)):
				g.boss.swing_hit_player = true
				var result: int = g.resolve_player_hit(Data.DamageKind.BOSS, g.boss.pos.x + float(g.boss.facing) * 24.0, g.boss.pos.y - 22.0, true, true)
				if result == HitOutcome.BLOCKED:
					rebounded = true
					g.boss.vel = Vector2.ZERO
					g.boss.state = BossState.DASH_RECOVER
					g.boss.state_time = 0.0
					g.boss.timer = 0.98
					g.add_shake(6.0, 0.32)
					g.show_toast("REBOUND! THE KING STAGGERS", 1.8)
					g.play(SoundEffect.GUARD_BREAK)
					g.spawn_burst(Vector2(g.boss.pos.x + float(g.boss.facing) * 26.0, g.boss.pos.y - 24.0), 20, [Data.rgb(0xFFFFFF), Data.rgb(0x8DF4FF), Data.rgb(0xFFE08A), Data.rgb(0xFF8A5A)], 35.0, 140.0, 0.25, 0.55, 1, 3, 160.0, ParticleKind.SPARK)
			if not rebounded:
				if hit_boundary:
					g.boss.state = BossState.DASH_RECOVER
					g.boss.state_time = 0.0
					g.boss.timer = 0.56 if g.boss.phase == 2 else 0.7
					g.add_shake(4.0, 0.25)
					g.spawn_burst(Vector2(g.boss.pos.x + float(g.boss.facing) * 12.0, ARENA_FLOOR_Y - 14.0), 12, [Data.rgb(0x8A6A7A), Data.rgb(0xB99AA0), Data.rgb(0x4A3552)], 25.0, 95.0, 0.25, 0.5, 1, 3, 200.0, ParticleKind.DEBRIS)
				elif g.boss.timer <= 0.0:
					g.boss.state = BossState.DASH_RECOVER
					g.boss.state_time = 0.0
					g.boss.timer = 0.42 if g.boss.phase == 2 else 0.56
		BossState.DASH_RECOVER:
			if g.boss.timer <= 0.0:
				g.after_boss_attack()
		BossState.LEAP_CROUCH:
			if g.boss.timer <= 0.0:
				var target: float = clampf(px, ARENA_MIN_X + ARENA_LEAP_TARGET_MARGIN, ARENA_MAX_X - ARENA_LEAP_TARGET_MARGIN)
				g.boss.leap_target_x = target
				var T: float = 0.72 if g.boss.phase == 2 else 0.80
				var y0: float = g.boss.pos.y
				g.boss.vel.y = (ARENA_FLOOR_Y - y0 - 0.5 * GRAVITY * T * T) / T
				g.boss.vel.x = (target - g.boss.pos.x) / T
				g.boss.state = BossState.LEAP_AIR
				g.boss.state_time = 0.0
				g.boss.timer = 1.4
				g.boss.swing_hit_player = false
				g.spawn_burst(Vector2(g.boss.pos.x, ARENA_FLOOR_Y - 2.0), 12, [Data.rgb(0x8A6A7A), Data.rgb(0x5A4355), Data.rgb(0xFFB06A)], 25.0, 90.0, 0.2, 0.45, 1, 3, 80.0, ParticleKind.DUST)
				g.play(SoundEffect.JUMP)
		BossState.LEAP_AIR:
			g.boss.vel.y += GRAVITY * d
			g.boss.pos.x += g.boss.vel.x * d
			g.boss.pos.y += g.boss.vel.y * d
			g.boss.pos.x = clampf(g.boss.pos.x, ARENA_MIN_X + ARENA_DASH_MARGIN, ARENA_MAX_X - ARENA_DASH_MARGIN)
			if not g.boss.swing_hit_player and g.boss.vel.y > -80.0 and World.rect_inset(g.boss.box(), 1.0, 1.0).intersects(World.rect_inset(g.player.box(), 1.0, 1.0)):
				g.boss.swing_hit_player = true
				g.resolve_player_hit(Data.DamageKind.BOSS, g.boss.pos.x, g.boss.pos.y - 20.0, true, true)
			if g.boss.pos.y >= ARENA_FLOOR_Y and g.boss.vel.y > 0.0:
				g.boss.pos.y = ARENA_FLOOR_Y
				g.boss.vel = Vector2.ZERO
				g.boss.state = BossState.LEAP_RECOVER
				g.boss.state_time = 0.0
				g.boss.timer = 0.58 if g.boss.phase == 2 else 0.82
				g.boss.swing_hit_player = false
				g.on_boss_land()
		BossState.LEAP_RECOVER:
			if g.boss.timer <= 0.0:
				g.after_boss_attack()
		BossState.VOLLEY_WINDUP:
			if g.boss.timer <= 0.0:
				g.fire_boss_volley()
				g.boss.state = BossState.VOLLEY_RECOVER
				g.boss.state_time = 0.0
				g.boss.timer = 0.48 if g.boss.phase == 2 else 0.62
				g.play(SoundEffect.BOSS_CAST)
		BossState.VOLLEY_RECOVER:
			if g.boss.timer <= 0.0:
				g.after_boss_attack()

	if g.boss.pending_phase_shift and g.boss.state != BossState.LEAP_AIR and g.boss.state != BossState.DYING and g.boss.state != BossState.DEAD:
		g.start_phase_shift()

	if g.boss_contact_damaging() and g.boss.contact_cooldown <= 0.0 and not g.player.dead:
		if World.rect_inset(g.boss.box(), 2.0, 2.0).intersects(World.rect_inset(g.player.box(), 2.0, 2.0)):
			var outcome: int = g.resolve_player_hit(Data.DamageKind.BOSS, g.boss.pos.x, g.boss.pos.y - 20.0, true, true)
			if outcome == HitOutcome.BLOCKED:
				g.boss.contact_cooldown = BOSS_CONTACT_COOLDOWN_BLOCKED
			elif outcome == HitOutcome.DAMAGED:
				g.boss.contact_cooldown = BOSS_CONTACT_COOLDOWN_HIT
			else:
				g.boss.contact_cooldown = BOSS_CONTACT_COOLDOWN_OTHER
	g.boss.hp_chip += (float(g.boss.hp) - g.boss.hp_chip) * minf(1.0, BOSS_HP_CHIP_RATE * d)

static func boss_contact_damaging(g) -> bool:
	if not (g.boss.alive and g.boss.active):
		return false
	match g.boss.state:
		BossState.IDLE, BossState.DASH_ACTIVE, BossState.LEAP_AIR, BossState.DASH_WINDUP:
			return true
		_:
			return false

static func boss_cleave_hitbox(g) -> Rect2:
	var near_x: float = g.boss.pos.x + float(g.boss.facing) * 14.0
	var far_x: float = g.boss.pos.x + float(g.boss.facing) * 84.0
	var min_x: float = minf(near_x, far_x) - 12.0
	var max_x: float = maxf(near_x, far_x) + 12.0
	return Rect2(min_x, g.boss.pos.y - 66.0, max_x - min_x, 68.0)

static func boss_dash_hitbox(g) -> Rect2:
	var x0: float = g.boss.pos.x + float(g.boss.facing) * 6.0
	var x1: float = g.boss.pos.x + float(g.boss.facing) * 48.0
	return Rect2(minf(x0, x1), g.boss.pos.y - 48.0, absf(x1 - x0), 48.0)

static func damage_boss_split(g, physical: float, magical: float, reflected: bool) -> void:
	if not g.boss.can_be_hit():
		return
	g.boss.last_physical_damage = physical
	g.boss.last_magical_damage = magical
	var amount: int = int(round(physical + magical))
	if amount <= 0:
		return
	g.boss.hp = maxi(0, g.boss.hp - amount)
	g.boss.flash = 0.14
	g.boss.invuln = 0.16 if reflected else 0.08
	var px: float = g.boss.pos.x + g.rng.range(-8.0, 8.0)
	var py: float = g.boss.pos.y - g.rng.range(14.0, 40.0)
	var point := Vector2(px, py)
	if reflected:
		g.spawn_burst(point, 18, [Data.rgb(0x8DF4FF), Data.rgb(0xFFE08A), Data.rgb(0xFFFFFF), Data.rgb(0x9C62FF)], 35.0, 150.0, 0.2, 0.5, 1, 3, 120.0, ParticleKind.SPARK)
	else:
		g.spawn_burst(point, 12, [Data.rgb(0xFFFFFF), Data.rgb(0xFFD36A), Data.rgb(0xFF7A4A)], 35.0, 150.0, 0.2, 0.5, 1, 3, 120.0, ParticleKind.SPARK)
	g.add_shake(5.0 if reflected else 2.8, 0.2)
	g.hitstop = maxf(g.hitstop, 0.06 if reflected else 0.04)
	g.play(SoundEffect.REFLECT if reflected else SoundEffect.BOSS_HIT)
	if g.boss.hp <= 0:
		g.start_boss_death()
		return
	if g.boss.phase == 1 and g.boss.hp <= g.boss.max_hp / 2:
		if g.boss.state == BossState.LEAP_AIR:
			g.boss.pending_phase_shift = true
		else:
			g.start_phase_shift()

static func start_boss_death(g) -> void:
	var was_alive: bool = g.boss.alive
	g.boss.hp = 0
	g.boss.alive = false
	g.boss.active = true
	if was_alive:
		g.add_flames(Constants.BOSS_FLAMES_REWARD)
	g.boss.state = BossState.DYING
	g.boss.timer = 2.15
	g.boss.state_time = 0.0
	g.boss.death_fx_timer = 0.0
	g.boss.vel = Vector2.ZERO
	g.boss.pos.y = ARENA_FLOOR_Y
	g.add_shake(9.0, 0.6)
	g.hitstop = 0.14
	g.player.i_frames = maxf(g.player.i_frames, 4.0)
	var kept: Array = []
	for pr in g.projectiles:
		if pr.friendly:
			kept.append(pr)
		else:
			g.spawn_puff(pr.pos, Data.rgb(0xFF8A4A))
	g.projectiles = kept
	g.play(SoundEffect.BOSS_DEATH)

static func debug_kill_boss(g) -> void:
	g.start_boss_death()

static func debug_damage_boss(g, amount: int, reflected: bool = false) -> void:
	g.boss.invuln = 0.0
	g.damage_boss_split(float(amount), 0.0, reflected)

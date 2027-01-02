extends RefCounted
# Enemy spawning, AI state machines, contact and damage helpers.

const Data = preload("res://scripts/data.gd")
const World = preload("res://scripts/world.gd")
const Constants = preload("res://scripts/constants.gd")
const Entities = preload("res://scripts/entities.gd")

const HitOutcome = Constants.HitOutcome
const EnemyKind = Constants.EnemyKind
const EnemyState = Constants.EnemyState
const ParticleKind = Constants.ParticleKind
const ProjectileKind = Constants.ProjectileKind
const SoundEffect = Constants.SoundEffect
const GRAVITY = Constants.GRAVITY
const HUSK_HP = Constants.HUSK_HP
const HUSK_WIDTH = Constants.HUSK_WIDTH
const HUSK_HEIGHT = Constants.HUSK_HEIGHT
const SENTINEL_HP = Constants.SENTINEL_HP
const SENTINEL_WIDTH = Constants.SENTINEL_WIDTH
const SENTINEL_HEIGHT = Constants.SENTINEL_HEIGHT
const BAT_HP = Constants.BAT_HP
const BAT_WIDTH = Constants.BAT_WIDTH
const BAT_HEIGHT = Constants.BAT_HEIGHT
const ENEMY_HURT_TIME = Constants.ENEMY_HURT_TIME
const EnemySpawn = Entities.EnemySpawn
const EnemyData = Entities.EnemyData
static func _enemy_kind_from_def(g, kind_name: String) -> int:
	match kind_name:
		"BAT":
			return EnemyKind.BAT
		"SENTINEL":
			return EnemyKind.SENTINEL
	return EnemyKind.HUSK

static func flame_reward_for_enemy(kind: int) -> int:
	match kind:
		EnemyKind.BAT:
			return Constants.ENEMY_FLAMES_BAT
		EnemyKind.HUSK:
			return Constants.ENEMY_FLAMES_HUSK
		EnemyKind.SENTINEL:
			return Constants.ENEMY_FLAMES_SENTINEL
	return 0


static func _make_spawn(g, kind: int, x: float, y: float, mn: float, mx: float, face: int) -> EnemySpawn:
	var s := EnemySpawn.new()
	s.kind = kind
	s.x = x
	s.y = y
	s.min_x = mn
	s.max_x = mx
	s.facing = face
	return s

static func build_enemies(g) -> void:
	g.next_enemy_id = 1
	g.enemies.clear()
	for sp in g.enemy_spawns:
		var e := EnemyData.new()
		e.id = g.next_enemy_id
		g.next_enemy_id += 1
		e.kind = sp.kind
		e.home = Vector2(sp.x, sp.y)
		e.room = Data.room_for_position(sp.x, sp.y)
		e.patrol_min_x = sp.min_x
		e.patrol_max_x = sp.max_x
		e.pos = Vector2(sp.x, sp.y)
		e.facing = sp.facing
		if sp.kind == EnemyKind.HUSK:
			e.phase = float(e.id) * 0.7
			e.w = HUSK_WIDTH
			e.h = HUSK_HEIGHT
			e.hp = HUSK_HP
			e.max_hp = HUSK_HP
			e.state = EnemyState.PATROL
		elif sp.kind == EnemyKind.SENTINEL:
			e.phase = float(e.id) * 0.7
			e.w = SENTINEL_WIDTH
			e.h = SENTINEL_HEIGHT
			e.hp = SENTINEL_HP
			e.max_hp = SENTINEL_HP
			e.state = EnemyState.PATROL
		else:
			e.phase = float(e.id) * 1.3
			e.w = BAT_WIDTH
			e.h = BAT_HEIGHT
			e.hp = BAT_HP
			e.max_hp = BAT_HP
			e.state = EnemyState.HOVER
		g.enemies.append(e)

static func enemy_body_box(g, e: EnemyData) -> Rect2:
	if e.kind == EnemyKind.BAT:
		return Rect2(e.pos.x - 5.0, e.pos.y - 4.0, 10.0, 8.0)
	if e.state == EnemyState.DEAD:
		return Rect2(0.0, 0.0, 0.0, 0.0)
	return Rect2(e.pos.x - e.w * 0.5, e.pos.y - e.h, e.w, e.h)

static func update_enemies(g, dt: float) -> void:
	for i in range(g.enemies.size()):
		if g.enemies[i].is_gone or g.enemy_room(g.enemies[i]) != g.current_room:
			continue
		match g.enemies[i].kind:
			EnemyKind.HUSK: g.update_husk(i, dt)
			EnemyKind.BAT: g.update_bat(i, dt)
			EnemyKind.SENTINEL: g.update_sentinel(i, dt)
	for i in range(g.enemies.size()):
		if not g.enemies[i].is_gone and g.enemies[i].state != EnemyState.DEAD and g.enemy_room(g.enemies[i]) == g.current_room:
			g.resolve_enemy_contact(i)
	# Compact the enemy list in place, preserving order while dropping gone enemies.
	var write_index := 0
	var enemy_count: int = g.enemies.size()
	for i in range(enemy_count):
		var e = g.enemies[i]
		if not e.is_gone:
			if write_index != i:
				g.enemies[write_index] = e
			write_index += 1
	if write_index < enemy_count:
		g.enemies.resize(write_index)

static func enemy_common_timers(g, i: int, dt: float) -> void:
	var e: EnemyData = g.enemies[i]
	e.anim_time += dt
	e.state_time += dt
	if e.flash > 0.0: e.flash = maxf(0.0, e.flash - dt)
	if e.cooldown > 0.0: e.cooldown = maxf(0.0, e.cooldown - dt)
	if e.contact_cooldown > 0.0: e.contact_cooldown = maxf(0.0, e.contact_cooldown - dt)

static func update_husk(g, i: int, dt: float) -> void:
	g.enemy_common_timers(i, dt)
	var e: EnemyData = g.enemies[i]
	var d: float = dt
	if e.state == EnemyState.DEAD:
		e.dead_timer -= dt
		if e.dead_timer <= 0.0:
			e.is_gone = true
		return
	if e.state == EnemyState.HURT:
		e.timer -= dt
		e.vel.y += GRAVITY * d
		e.vel.x *= exp(-4.0 * dt)
		var res: World.BodyResult = World.move_body(e.pos, e.vel, e.w, e.h, d, g.map)
		e.pos = res.pos
		e.vel = res.vel
		e.on_ground = res.on_ground
		if e.timer <= 0.0:
			e.state = EnemyState.PATROL
			e.state_time = 0.0
		return
	match e.state:
		EnemyState.WINDUP:
			e.timer -= dt
			e.vel.x = 0.0
			e.vel.y += GRAVITY * d
			var res: World.BodyResult = World.move_body(e.pos, e.vel, e.w, e.h, d, g.map)
			e.pos = res.pos
			e.vel = res.vel
			e.on_ground = res.on_ground
			if e.timer <= 0.0:
				e.state = EnemyState.LUNGE
				e.state_time = 0.0
				e.timer = 0.22
				e.vel.x = float(e.facing) * 148.0
				if e.facing > 0: e.pos.x += 2.0
				else: e.pos.x -= 2.0
				g.play(SoundEffect.DODGE)
				g.spawn_dust(Vector2(e.pos.x, e.pos.y), 3, -e.facing)
			return
		EnemyState.LUNGE:
			e.timer -= dt
			e.vel.y += GRAVITY * d
			var res: World.BodyResult = World.move_body(e.pos, e.vel, e.w, e.h, d, g.map)
			e.pos = res.pos
			e.vel = res.vel
			e.on_ground = res.on_ground
			e.contact_cooldown = 0.0
			if res.hit_wall or e.timer <= 0.0:
				e.state = EnemyState.RECOVER
				e.state_time = 0.0
				e.timer = 0.42
				e.vel.x = 0.0
			return
		EnemyState.RECOVER:
			e.timer -= dt
			e.vel.x *= exp(-9.0 * dt)
			e.vel.y += GRAVITY * d
			var res: World.BodyResult = World.move_body(e.pos, e.vel, e.w, e.h, d, g.map)
			e.pos = res.pos
			e.vel = res.vel
			e.on_ground = res.on_ground
			if e.timer <= 0.0:
				e.state = EnemyState.PATROL
				e.state_time = 0.0
			return
	var px: float = g.player.pos.x
	var py: float = g.player.pos.y
	var ex: float = e.pos.x
	var ey: float = e.pos.y
	var dx: float = px - ex
	var dy: float = py - ey
	var aggro: bool = not g.player.dead and absf(dx) < 125.0 and absf(dy) < 46.0
	if aggro:
		e.state = EnemyState.CHASE
		if absf(dx) > 4.0:
			e.facing = 1 if dx > 0.0 else -1
		if absf(dx) > 38.0:
			e.vel.x = float(e.facing) * 50.0
		else:
			e.vel.x = 0.0
			if e.cooldown <= 0.0 and absf(dy) < 32.0:
				e.state = EnemyState.WINDUP
				e.state_time = 0.0
				e.timer = 0.38
				e.cooldown = 0.95
				e.vel.x = 0.0
				return
	else:
		if e.state == EnemyState.CHASE:
			e.state_time = 0.0
		e.state = EnemyState.PATROL
		if ex <= e.patrol_min_x + 2.0:
			e.facing = 1
		elif ex >= e.patrol_max_x - 2.0:
			e.facing = -1
		e.vel.x = float(e.facing) * 25.0
	e.vel.y += GRAVITY * d
	var res2: World.BodyResult = World.move_body(e.pos, e.vel, e.w, e.h, d, g.map)
	if res2.hit_wall and e.state == EnemyState.PATROL:
		e.facing = -e.facing
		e.vel.x = 0.0
	var x: float = res2.pos.x
	if e.state == EnemyState.CHASE:
		x = clampf(x, e.patrol_min_x, e.patrol_max_x)
	else:
		if x < e.patrol_min_x:
			x = e.patrol_min_x
			e.facing = 1
		if x > e.patrol_max_x:
			x = e.patrol_max_x
			e.facing = -1
	e.pos = Vector2(x, res2.pos.y)
	e.vel = res2.vel
	e.on_ground = res2.on_ground

static func update_sentinel(g, i: int, dt: float) -> void:
	g.enemy_common_timers(i, dt)
	var e: EnemyData = g.enemies[i]
	var d: float = dt
	if e.state == EnemyState.DEAD:
		e.dead_timer -= dt
		if e.dead_timer <= 0.0:
			e.is_gone = true
		return
	if e.state == EnemyState.HURT:
		e.timer -= dt
		e.vel.x = 0.0
		e.vel.y += GRAVITY * d
		var res: World.BodyResult = World.move_body(e.pos, e.vel, e.w, e.h, d, g.map)
		e.pos = res.pos
		e.vel = res.vel
		if e.timer <= 0.0:
			e.state = EnemyState.PATROL
			e.state_time = 0.0
		return
	e.vel.x = 0.0
	e.vel.y += GRAVITY * d
	var res2: World.BodyResult = World.move_body(e.pos, e.vel, e.w, e.h, d, g.map)
	e.pos = res2.pos
	e.vel = res2.vel
	e.on_ground = res2.on_ground
	if e.state == EnemyState.AIM:
		e.timer -= dt
		if e.timer > 0.14:
			if absf(g.player.pos.x - e.pos.x) > 3.0:
				e.facing = 1 if g.player.pos.x > e.pos.x else -1
		if e.timer <= 0.0:
			g.fire_sentinel_bolt(i)
			e.state = EnemyState.FIRE_RECOVER
			e.state_time = 0.0
			e.timer = 0.36
			e.cooldown = 1.95
		return
	if e.state == EnemyState.FIRE_RECOVER:
		e.timer -= dt
		if e.timer <= 0.0:
			e.state = EnemyState.PATROL
			e.state_time = 0.0
		return
	var dx: float = g.player.pos.x - e.pos.x
	var dy: float = g.player.pos.y - e.pos.y
	if not g.player.dead and absf(dx) < 195.0 and absf(dy) < 110.0:
		e.facing = 1 if dx > 0.0 else -1
		if e.cooldown <= 0.0 and g.sentinel_has_line_of_sight(e):
			e.state = EnemyState.AIM
			e.state_time = 0.0
			e.timer = 0.62

static func sentinel_has_line_of_sight(g, e: EnemyData) -> bool:
	var muzzle := Vector2(e.pos.x + float(e.facing) * 5.0, e.pos.y - 14.0)
	var target: Vector2 = g.player.center()
	var dx: float = target.x - muzzle.x
	var dy: float = target.y - muzzle.y
	var dist: float = sqrt(dx * dx + dy * dy)
	if dist < 1.0:
		return true
	var steps: int = int(dist / 6.0)
	if steps > 1:
		for s in range(1, steps):
			var t: float = float(s) / float(steps)
			if g.map.is_solid_at_world(muzzle.x + dx * t, muzzle.y + dy * t):
				return false
	return true

static func fire_sentinel_bolt(g, i: int) -> void:
	var e: EnemyData = g.enemies[i]
	var muzzle := Vector2(e.pos.x + float(e.facing) * 7.0, e.pos.y - 14.0)
	var target: Vector2 = g.player.center()
	var dx: float = target.x - muzzle.x
	var dy: float = target.y - muzzle.y
	var length: float = maxf(0.001, sqrt(dx * dx + dy * dy))
	var speed := 118.0
	var v := Vector2(dx / length * speed, dy / length * speed)
	var bolt = g.make_projectile(muzzle, v, 3.0, false, ProjectileKind.BOLT, 1, true, 3.2)
	bolt.damage_kind = Data.DamageKind.STRONG
	g.projectiles.append(bolt)
	g.spawn_burst(muzzle, 6, [Data.rgb(0xFF8A4A), Data.rgb(0xFFE08A), Data.rgb(0xFFFFFF)], 25.0, 80.0, 0.12, 0.28, 1, 2, 0.0, ParticleKind.SPARK)
	g.play(SoundEffect.BOSS_CAST)

static func integrate_bat(g, i: int, dt: float) -> void:
	var e: EnemyData = g.enemies[i]
	var nx: float = e.pos.x + e.vel.x * dt
	var ny: float = e.pos.y + e.vel.y * dt
	var min_x: float = e.patrol_min_x - 12.0
	var max_x: float = e.patrol_max_x + 12.0
	var x: float = nx
	var y: float = ny
	if g.map.is_solid_at_world(nx + (5.0 if e.vel.x > 0.0 else -5.0), e.pos.y) or nx < min_x or nx > max_x:
		e.vel.x *= -0.7
		x = e.pos.x
	if g.map.is_solid_at_world(x, ny + (5.0 if e.vel.y > 0.0 else -5.0)):
		e.vel.y *= -0.7
		y = e.pos.y
	e.pos = Vector2(x, y)

static func update_bat(g, i: int, dt: float) -> void:
	g.enemy_common_timers(i, dt)
	var e: EnemyData = g.enemies[i]
	var d: float = dt
	if e.state == EnemyState.DEAD:
		e.dead_timer -= dt
		e.vel.y += 340.0 * d
		e.pos.x += e.vel.x * d
		e.pos.y += e.vel.y * d
		if e.dead_timer <= 0.0:
			e.is_gone = true
		return
	if e.state == EnemyState.HURT:
		e.timer -= dt
		e.pos.x += e.vel.x * d
		e.pos.y += e.vel.y * d
		e.vel.x *= exp(-5.0 * dt)
		e.vel.y *= exp(-5.0 * dt)
		if e.timer <= 0.0:
			e.state = EnemyState.RETREAT
			e.state_time = 0.0
			e.cooldown = 0.8
		return
	var pc: Vector2 = g.player.center()
	var px: float = pc.x
	var py: float = pc.y
	var dx: float = px - e.pos.x
	var dy: float = py - e.pos.y
	var dist_to_player: float = sqrt(dx * dx + dy * dy)
	if e.state == EnemyState.HOVER:
		var t: float = e.anim_time + e.phase
		var cx: float = e.home.x + sin(t * 1.25 + e.phase) * 14.0
		var cy: float = e.home.y + sin(t * 2.15) * 7.0
		var k: float = minf(1.0, 4.5 * dt)
		e.pos.x += (cx - e.pos.x) * k
		e.pos.y += (cy - e.pos.y) * k
		e.vel = Vector2.ZERO
		e.facing = 1 if px >= e.pos.x else -1
		if not g.player.dead and dist_to_player < 138.0 and e.cooldown <= 0.0:
			e.state = EnemyState.SWOOP
			e.state_time = 0.0
			e.timer = 1.45
			var length: float = maxf(1.0, dist_to_player)
			e.vel = Vector2(dx / length * 72.0, dy / length * 72.0)
			g.play(SoundEffect.DODGE)
	elif e.state == EnemyState.SWOOP:
		e.timer -= dt
		var lead_x: float = px + g.player.vel.x * 0.10
		var lead_y: float = py - 4.0 + g.player.vel.y * 0.06
		var dir_x: float = lead_x - e.pos.x
		var dir_y: float = lead_y - e.pos.y
		var length: float = maxf(0.001, sqrt(dir_x * dir_x + dir_y * dir_y))
		dir_x /= length
		dir_y /= length
		e.vel.x += dir_x * 320.0 * d
		e.vel.y += dir_y * 320.0 * d
		var speed: float = sqrt(e.vel.x * e.vel.x + e.vel.y * e.vel.y)
		var cap := 94.0
		if speed > cap:
			e.vel.x *= cap / speed
			e.vel.y *= cap / speed
		e.facing = 1 if e.vel.x >= 0.0 else -1
		g.integrate_bat(i, dt)
		if e.timer <= 0.0:
			e.state = EnemyState.RETREAT
			e.state_time = 0.0
	elif e.state == EnemyState.RETREAT:
		var hx: float = e.home.x - e.pos.x
		var hy: float = e.home.y - e.pos.y
		var length: float = maxf(0.001, sqrt(hx * hx + hy * hy))
		var tvx: float = hx / length * 78.0
		var tvy: float = hy / length * 78.0
		e.vel.x += (tvx - e.vel.x) * minf(1.0, 6.0 * d)
		e.vel.y += (tvy - e.vel.y) * minf(1.0, 6.0 * d)
		e.facing = 1 if e.vel.x >= 0.0 else -1
		g.integrate_bat(i, dt)
		if Vector2(e.pos.x - e.home.x, e.pos.y - e.home.y).length() < 9.0 or e.state_time > 3.2:
			e.state = EnemyState.HOVER
			e.state_time = 0.0
			e.cooldown = 1.35

static func resolve_enemy_contact(g, i: int) -> void:
	var e: EnemyData = g.enemies[i]
	if e.contact_cooldown > 0.0 or g.player.dead:
		return
	var eb: Rect2 = World.rect_inset(g.enemy_body_box(e), 1.0, 1.0)
	var pb: Rect2 = World.rect_inset(g.player.box(), 2.0, 2.0)
	if not eb.intersects(pb):
		return
	var source_x: float = e.pos.x
	var source_y: float = e.pos.y - (0.0 if e.kind == EnemyKind.BAT else 8.0)
	# Bat swoops are weak, husk strikes are medium, sentinel contact is strong.
	var dmg_kind: int = Data.DamageKind.MEDIUM
	if e.kind == EnemyKind.BAT:
		dmg_kind = Data.DamageKind.WEAK
	elif e.kind == EnemyKind.SENTINEL:
		dmg_kind = Data.DamageKind.STRONG
	var outcome: int = g.resolve_player_hit(dmg_kind, source_x, source_y, true, false)
	if outcome == HitOutcome.BLOCKED:
		e.contact_cooldown = 0.65
		var dir: float = 1.0 if e.pos.x >= g.player.pos.x else -1.0
		if e.kind == EnemyKind.BAT:
			e.vel.x = dir * 120.0
			e.vel.y = -40.0
			e.state = EnemyState.RETREAT
			e.timer = 0.0
			e.state_time = 0.0
		elif e.kind == EnemyKind.HUSK:
			if e.state != EnemyState.HURT:
				e.state = EnemyState.RECOVER
				e.timer = 0.5
				e.state_time = 0.0
				e.vel.x = dir * 95.0
	elif outcome == HitOutcome.DAMAGED:
		e.contact_cooldown = 0.75
	else:
		e.contact_cooldown = 0.25

static func damage_enemy(g, i: int, amount: int, from_x: float) -> void:
	g.damage_enemy_split(i, float(amount), 0.0, from_x)

static func damage_enemy_split(g, i: int, physical: float, magical: float, from_x: float) -> void:
	if i < 0 or i >= g.enemies.size():
		return
	var e: EnemyData = g.enemies[i]
	if e.state == EnemyState.DEAD or e.is_gone:
		return
	e.last_physical_damage = physical
	e.last_magical_damage = magical
	var amount: int = int(round(physical + magical))
	if amount <= 0:
		return
	e.hp = maxi(0, e.hp - amount)
	e.flash = 0.13
	e.contact_cooldown = maxf(e.contact_cooldown, 0.25)
	var dir: float = 1.0 if e.pos.x >= from_x else -1.0
	var hit_point := Vector2(e.pos.x - dir * 2.0, e.pos.y - (0.0 if e.kind == EnemyKind.BAT else 11.0))
	var killed: bool = e.hp <= 0
	if killed:
		e.state = EnemyState.DEAD
		e.state_time = 0.0
		e.dead_timer = 0.42
		if e.kind == EnemyKind.BAT:
			e.vel = Vector2(dir * 90.0, -50.0)
		g.stats.kills += 1
		g.add_flames(flame_reward_for_enemy(e.kind))
		var drop_point := Vector2(e.pos.x, e.pos.y - (0.0 if e.kind == EnemyKind.BAT else 8.0))
		if g.maybe_drop_mote(drop_point):
			g.spawn_burst(drop_point, 8, [Data.rgb(0xFFE08A), Data.rgb(0xFF9B4A), Data.rgb(0xFFFFFF)], 12.0, 45.0, 0.25, 0.55, 1, 2, -15.0, ParticleKind.EMBER)
	if e.kind == EnemyKind.BAT:
		g.spawn_burst(hit_point, 9, [Data.rgb(0xFFD36A), Data.rgb(0xFF7A3C), Data.rgb(0xFFFFFF)], 35.0, 130.0, 0.16, 0.36, 1, 2, 140.0, ParticleKind.SPARK)
	else:
		g.spawn_burst(hit_point, 9, [Data.rgb(0xFFFFFF), Data.rgb(0xFFC56A), Data.rgb(0xFF7A5A)], 35.0, 130.0, 0.16, 0.36, 1, 2, 140.0, ParticleKind.SPARK)
	if killed:
		g.spawn_burst(Vector2(e.pos.x, e.pos.y - 8.0), 22, [Data.rgb(0xFFE08A), Data.rgb(0xFF8A3C), Data.rgb(0xB33A3A), Data.rgb(0xFFFFFF), Data.rgb(0x4A3552)], 25.0, 120.0, 0.35, 0.8, 1, 3, 110.0, ParticleKind.EMBER)
		g.add_shake(2.6, 0.18)
		g.play(SoundEffect.HIT)
		return
	if e.kind == EnemyKind.HUSK:
		e.state = EnemyState.HURT
		e.state_time = 0.0
		e.timer = ENEMY_HURT_TIME
		e.vel.x = dir * 125.0
		e.vel.y = -65.0
		e.facing = -1 if dir > 0.0 else 1
	elif e.kind == EnemyKind.BAT:
		e.state = EnemyState.HURT
		e.state_time = 0.0
		e.timer = ENEMY_HURT_TIME
		e.vel.x = dir * 150.0
		e.vel.y = -28.0
	else:
		e.state = EnemyState.HURT
		e.state_time = 0.0
		e.timer = 0.25
		e.vel.x = 0.0
	g.play(SoundEffect.HIT)

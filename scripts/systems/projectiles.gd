extends RefCounted
# Projectile creation, reflection targeting and update helpers.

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
const ARENA_FLOOR_Y = Constants.ARENA_FLOOR_Y
const Projectile = Entities.Projectile
static func nearest_reflect_target(g, point: Vector2):
	if g.boss.active and g.boss.alive:
		return g.boss.center()
	var best = null
	var best_d := 1e300
	for e in g.enemies:
		if e.state == EnemyState.DEAD or e.is_gone:
			continue
		var p: Vector2 = e.pos if e.kind == EnemyKind.BAT else Vector2(e.pos.x, e.pos.y - 10.0)
		var dist: float = p.distance_to(point)
		if dist < best_d:
			best_d = dist
			best = p
	return best

static func make_projectile(g, pos: Vector2, vel: Vector2, radius: float, friendly: bool, kind: int, damage: int, reflectable: bool, life: float) -> Projectile:
	var p := Projectile.new()
	p.pos = pos
	p.vel = vel
	p.radius = radius
	p.friendly = friendly
	p.kind = kind
	p.damage = damage
	p.reflectable = reflectable
	p.life = life
	return p

static func update_projectiles(g, dt: float) -> void:
	var d: float = dt
	var i := 0
	while i < g.projectiles.size():
		var pr: Projectile = g.projectiles[i]
		pr.age += dt
		pr.life -= dt
		pr.anim += dt
		var remove: bool = pr.life <= 0.0
		if pr.kind == ProjectileKind.SHOCKWAVE:
			pr.pos.x += pr.vel.x * d
			if pr.age > 0.04:
				var ahead: float = pr.pos.x + (9.0 if pr.vel.x > 0.0 else -9.0)
				if g.map.is_solid_at_world(ahead, pr.pos.y):
					remove = true
					g.spawn_burst(pr.pos, 7, [Data.rgb(0xFF9B4A), Data.rgb(0xFFE08A), Data.rgb(0x6A3A55)], 20.0, 80.0, 0.2, 0.45, 1, 2, 80.0, ParticleKind.SPARK)
		else:
			pr.pos.x += pr.vel.x * d
			pr.pos.y += pr.vel.y * d
			var c := floori(pr.pos.x / float(Data.TILE))
			var r := floori(pr.pos.y / float(Data.TILE))
			if g.map.is_solid(c, r):
				remove = true
				if pr.friendly:
					g.spawn_burst(pr.pos, 6, [Data.rgb(0x8DF4FF), Data.rgb(0xFFE08A), Data.rgb(0xFFFFFF)], 20.0, 75.0, 0.15, 0.35, 1, 2, 80.0, ParticleKind.SPARK)
				else:
					g.spawn_burst(pr.pos, 6, [Data.rgb(0xFF9B4A), Data.rgb(0xFFE08A), Data.rgb(0xFF6B4A)], 20.0, 75.0, 0.15, 0.35, 1, 2, 80.0, ParticleKind.SPARK)
		if not remove:
			var hit_rect: Rect2
			if pr.kind == ProjectileKind.SHOCKWAVE:
				hit_rect = Rect2(pr.pos.x - 8.0, ARENA_FLOOR_Y - 24.0, float(Data.TILE), 24.0)
			else:
				var r: float = pr.radius + 2.0
				hit_rect = Rect2(pr.pos.x - r, pr.pos.y - r, r * 2.0, r * 2.0)
			if not pr.friendly:
				if hit_rect.intersects(World.rect_inset(g.player.box(), -1.0, -1.0)) and not g.player.dead:
					var source_x: float = pr.pos.x if pr.kind == ProjectileKind.SHOCKWAVE else pr.pos.x - pr.vel.x * 0.08
					var dmg_type: int = Data.DamageType.PHYSICAL if pr.kind == ProjectileKind.SHOCKWAVE else Data.DamageType.MAGICAL
					var outcome: int = g.resolve_player_hit(pr.damage_kind, source_x, pr.pos.y, true, true, pr.kind != ProjectileKind.SHOCKWAVE, -1.0, dmg_type)
					if outcome == HitOutcome.BLOCKED:
						if g.player.equipped_shield == Data.ShieldKind.AEGIS_CORE and pr.reflectable:
							pr.friendly = true
							pr.damage = 2
							pr.life = 3.2
							pr.age = 0.0
							var speed := 196.0
							var target = g.nearest_reflect_target(pr.pos)
							if target != null:
								var dx: float = target.x - pr.pos.x
								var dy: float = target.y - pr.pos.y
								var length: float = maxf(0.001, sqrt(dx * dx + dy * dy))
								pr.vel = Vector2(dx / length * speed, dy / length * speed)
							else:
								pr.vel = Vector2(float(g.player.facing) * speed, -24.0)
							pr.radius += 1.0
							g.spawn_burst(pr.pos, 14, [Data.rgb(0x8DF4FF), Data.rgb(0xFFE9A8), Data.rgb(0xFFFFFF)], 30.0, 120.0, 0.2, 0.45, 1, 2, 0.0, ParticleKind.SPARK)
							g.add_shake(2.5, 0.18)
							g.play(SoundEffect.REFLECT)
							pr.pos.x += float(g.player.facing) * 8.0
						else:
							remove = true
							g.spawn_burst(pr.pos, 10, [Data.rgb(0xFFE9A8), Data.rgb(0xFFB06A), Data.rgb(0xFFFFFF)], 25.0, 90.0, 0.15, 0.35, 1, 2, 160.0, ParticleKind.SPARK)
					elif outcome == HitOutcome.DAMAGED:
						remove = true
			else:
				var did_hit := false
				for ei in range(g.enemies.size()):
					if g.enemies[ei].is_gone or g.enemies[ei].state == EnemyState.DEAD or g.enemy_room(g.enemies[ei]) != g.current_room:
						continue
					if hit_rect.intersects(g.enemy_body_box(g.enemies[ei])):
						# Reflected shield bolts carry magical damage.
						g.damage_enemy_split(ei, 0.0, float(pr.damage), pr.pos.x - pr.vel.x * 0.05)
						did_hit = true
						break
				if not did_hit and g.boss.can_be_hit() and hit_rect.intersects(World.rect_inset(g.boss.box(), 1.0, 1.0)):
					g.damage_boss_split(0.0, float(pr.damage), true)
					did_hit = true
				if did_hit:
					remove = true
					g.spawn_burst(pr.pos, 12, [Data.rgb(0x8DF4FF), Data.rgb(0xFFE08A), Data.rgb(0xFFFFFF)], 30.0, 120.0, 0.2, 0.45, 1, 2, 60.0, ParticleKind.SPARK)
		if remove:
			g.projectiles.remove_at(i)
		else:
			g.projectiles[i] = pr
			i += 1

extends RefCounted
# Particle spawning and simulation helpers.

const Data = preload("res://scripts/data.gd")
const Constants = preload("res://scripts/constants.gd")
const Entities = preload("res://scripts/entities.gd")

const ParticleKind = Constants.ParticleKind
const Particle = Entities.Particle
static func add_particle(g, p: Particle) -> void:
	# Drop oldest entries in place instead of allocating a new sliced array.
	while g.particles.size() > 650:
		g.particles.remove_at(0)
	g.particles.append(p)

static func spawn_burst(g, point: Vector2, count: int, colors: Array, speed_lo: float, speed_hi: float, life_lo: float, life_hi: float, size_lo: int, size_hi: int, gravity: float, kind: int) -> void:
	if colors.is_empty():
		return
	for k in range(count):
		var ang: float = g.rng.range(0.0, PI * 2.0)
		var sp: float = g.rng.range(speed_lo, speed_hi)
		var lf: float = g.rng.range(life_lo, life_hi)
		var color: Color = colors[g.rng.int_range(0, colors.size() - 1)]
		var sz: float = float(g.rng.int_range(size_lo, size_hi))
		var p := Particle.new()
		p.x = point.x
		p.y = point.y
		p.vx = cos(ang) * sp
		p.vy = sin(ang) * sp
		p.life = lf
		p.max_life = lf
		p.color = color
		p.size = sz
		p.gravity = gravity
		p.drag = 1.4
		p.kind = kind
		g.add_particle(p)

static func spawn_dust(g, point: Vector2, count: int, dir: int) -> void:
	for k in range(count):
		var life: float = g.rng.range(0.22, 0.42)
		var vx: float = float(dir) * g.rng.range(10.0, 32.0) + g.rng.range(-10.0, 10.0)
		var xoff: float = g.rng.range(-4.0, 4.0)
		var vy: float = g.rng.range(-26.0, -8.0)
		var sz: float = float(g.rng.int_range(1, 2))
		var p := Particle.new()
		p.x = point.x + xoff
		p.y = point.y - 1.0
		p.vx = vx
		p.vy = vy
		p.life = life
		p.max_life = life
		p.color = Data.rgb(0x9A90B5)
		p.size = sz
		p.gravity = -10.0
		p.drag = 3.0
		p.kind = ParticleKind.DUST
		g.add_particle(p)

static func spawn_puff(g, point: Vector2, color: Color) -> void:
	g.spawn_burst(point, 6, [color, Data.rgb(0xFFFFFF)], 15.0, 55.0, 0.15, 0.32, 1, 2, 0.0, ParticleKind.SPARK)

static func spawn_clang(g, point: Vector2, color: Color) -> void:
	g.spawn_burst(point, 12, [color, Data.rgb(0xFFFFFF), Data.rgb(0xFFD3A0)], 35.0, 125.0, 0.15, 0.34, 1, 2, 180.0, ParticleKind.SPARK)
	g.hitstop = maxf(g.hitstop, 0.025)

static func update_particles(g, dt: float) -> void:
	var d: float = dt
	var particle_count: int = g.particles.size()
	var write_index := 0
	for i in range(particle_count):
		var p: Particle = g.particles[i]
		p.life -= dt
		if p.life <= 0.0:
			continue
		p.vy += p.gravity * d
		var drag: float = exp(-p.drag * dt)
		p.vx *= drag
		var vy_drag: float = 1.0 if (p.kind == ParticleKind.SPARK or p.kind == ParticleKind.DEBRIS) else drag
		p.vy *= vy_drag
		p.x += p.vx * d
		p.y += p.vy * d
		if write_index != i:
			g.particles[write_index] = p
		write_index += 1
	if write_index < particle_count:
		g.particles.resize(write_index)

extends RefCounted
# Particles and projectiles rendering.

const Data = preload("res://scripts/data.gd")
const D = preload("res://scripts/draw.gd")
const GS = preload("res://scripts/game_state.gd")


static func draw_particles(ci: CanvasItem, particles: Array, cam: Vector2) -> void:
	var cam_x: float = cam.x
	var cam_y: float = cam.y
	for p in particles:
		var sx: int = roundi(p.x - cam_x)
		var sy: int = roundi(p.y - cam_y)
		if sx < -16 or sx > Data.WIDTH + 16 or sy < -16 or sy > Data.HEIGHT + 16:
			continue
		var ratio: float = clampf(p.life / maxf(0.001, p.max_life), 0.0, 1.0)
		var sz: int = maxi(1, roundi(p.size))
		match p.kind:
			GS.ParticleKind.SQUARE, GS.ParticleKind.DEBRIS:
				var a: int = clampi(int(ratio * 255.0), 0, 255)
				if ratio < 0.999:
					D.blend_rect(ci, sx - int(sz / 2.0), sy - int(sz / 2.0), sz, sz, p.color, a)
				else:
					D.rect(ci, sx - int(sz / 2.0), sy - int(sz / 2.0), sz, sz, p.color)
			GS.ParticleKind.SPARK:
				var a2: int = clampi(int((0.35 + ratio * 0.65) * 255.0), 0, 255)
				if sz >= 2:
					D.blend_rect(ci, sx - int(sz / 2.0), sy - int(sz / 2.0), sz, sz, p.color, a2)
				else:
					D.blend_px(ci, sx, sy, p.color, a2)
				if sz >= 2:
					D.blend_px(ci, sx, sy, Data.rgb(0xFFFFFF), a2)
			GS.ParticleKind.EMBER:
				var a3: int = clampi(int(ratio * 210.0), 0, 255)
				D.blend_circle(ci, sx, sy, sz + 2, p.color, int(float(a3) * 0.35))
				D.blend_rect(ci, sx - int(sz / 2.0), sy - int(sz / 2.0), sz, sz, p.color, clampi(int(ratio * 255.0), 0, 255))
				if ratio > 0.45:
					D.blend_px(ci, sx, sy - 1, Data.rgb(0xFFFFFF), int(float(a3) * 0.9))
			GS.ParticleKind.DUST:
				var a4: int = clampi(int(ratio * 150.0), 0, 255)
				D.blend_rect(ci, sx - sz, sy - 1, sz * 2, 2, p.color, a4)
			GS.ParticleKind.WISP:
				D.blend_px(ci, sx, sy, p.color, clampi(int(ratio * 190.0), 0, 255))


static func draw_projectile(ci: CanvasItem, pr, cam: Vector2, time: float) -> void:
	var cx: int = roundi(pr.pos.x - cam.x)
	var cy: int = roundi(pr.pos.y - cam.y)
	var friendly: bool = pr.friendly
	if pr.kind == GS.ProjectileKind.BOLT:
		var speed: float = maxf(0.001, sqrt(pr.vel.x * pr.vel.x + pr.vel.y * pr.vel.y))
		var ux: float = pr.vel.x / speed
		var uy: float = pr.vel.y / speed
		var tail_len: float = 18.0 if friendly else 14.0
		var d := 2.0
		while d < tail_len:
			var t: float = d / tail_len
			var px: int = roundi(float(cx) - ux * d)
			var py: int = roundi(float(cy) - uy * d)
			var c: Color
			if friendly:
				c = Data.rgb(0xE9FFFC) if d < 8.0 else Data.rgb(0x6FE8F0)
			else:
				c = Data.rgb(0xFFE08A) if d < 8.0 else Data.rgb(0xFF7A3A)
			D.blend_px(ci, px, py, c, int((1.0 - t) * 200.0))
			d += 1.5
		var fx: int = roundi(float(cx) - ux * 8.0)
		var fy: int = roundi(float(cy) - uy * 8.0)
		D.px(ci, fx, fy, Data.rgb(0xFFE08A) if friendly else Data.rgb(0xE8E0C8))
		D.px(ci, fx + roundi(uy * 2.0), fy - roundi(ux * 2.0), Data.rgb(0xFFE08A) if friendly else Data.rgb(0xC8BFA8))
		D.px(ci, fx - roundi(uy * 2.0), fy + roundi(ux * 2.0), Data.rgb(0xFFE08A) if friendly else Data.rgb(0xC8BFA8))
		var steps := 9
		for s in range(steps + 1):
			var t2: float = float(s) / float(steps)
			var px2: int = roundi(float(cx) - ux * (7.0 - t2 * 10.0))
			var py2: int = roundi(float(cy) - uy * (7.0 - t2 * 10.0))
			if friendly:
				D.px(ci, px2, py2, Data.rgb(0xE9FFFC) if t2 > 0.4 else Data.rgb(0x8DF4FF))
				D.px(ci, px2, py2 + 1, Data.rgb(0x3FA8C4))
			else:
				D.px(ci, px2, py2, Data.rgb(0xFFE08A) if t2 > 0.4 else Data.rgb(0xFF9B4A))
				D.px(ci, px2, py2 + 1, Data.rgb(0x6B2A2A))
		D.px(ci, cx, cy, Data.rgb(0xFFFFFF))
		D.px(ci, cx - roundi(ux), cy - roundi(uy), Data.rgb(0xFFFFFF))
		D.glow(ci, cx, cy, 11 if friendly else 8, Data.rgb(0x6FE8F0) if friendly else Data.rgb(0xFF8A3C), 34)
	elif pr.kind == GS.ProjectileKind.EMBER:
		var speed2: float = maxf(0.001, sqrt(pr.vel.x * pr.vel.x + pr.vel.y * pr.vel.y))
		var ux2: float = pr.vel.x / speed2
		var uy2: float = pr.vel.y / speed2
		for k in range(4):
			var d2: float = float(5 + k * 4)
			var wob: float = sin(time * 15.0 + float(k) * 1.7 + pr.age * 3.0)
			var px3: int = roundi(float(cx) - ux2 * d2 + wob * 2.0)
			var py3: int = roundi(float(cy) - uy2 * d2 + cos(time * 12.0 + float(k)) * 1.5)
			var col: Color
			if friendly:
				col = Data.rgb(0x8DF4FF) if k % 2 == 0 else Data.rgb(0xFFE08A)
			else:
				col = Data.rgb(0xFF9B3D) if k % 2 == 0 else Data.rgb(0xFF5A3A)
			D.blend_px(ci, px3, py3, col, 180 - k * 35)
		var r: int = 5 if friendly else 4
		var pulse: int = roundi(sin(time * 18.0 + float(cx) * 0.3))
		D.glow(ci, cx, cy, (14 if friendly else 11) + pulse, Data.rgb(0x6FE8F0) if friendly else Data.rgb(0xFF6B35), 50 if friendly else 42)
		D.circle(ci, cx, cy, r + 1 + (1 if pulse > 0 else 0), Data.rgb(0x2D8BA8) if friendly else Data.rgb(0x7A1F38))
		D.circle(ci, cx, cy, r, Data.rgb(0x63E3EC) if friendly else Data.rgb(0xFF6B35))
		D.circle(ci, cx, cy, maxi(1, r - 2), Data.rgb(0xB8FFFA) if friendly else Data.rgb(0xFFC24D))
		D.rect(ci, cx - 1, cy - 1, 2, 2, Data.rgb(0xFFFFFF) if friendly else Data.rgb(0xFFF6D8))
		for k in range(2):
			var a: float = time * 7.0 + float(k) * 2.4 + pr.age
			var px4: int = cx + roundi(cos(a) * float(r + 4))
			var py4: int = cy + roundi(sin(a) * float(r + 4))
			D.px(ci, px4, py4, Data.rgb(0xFFE08A))
	else:
		var ground_y: int = roundi(480.0 - cam.y)
		var dir: int = 1 if pr.vel.x >= 0.0 else -1
		D.glow(ci, cx, ground_y - 8, 24, Data.rgb(0xFF6B35), 38)
		var heights: Array = [8, 14, 19, 15, 9, 6]
		var widths: Array = [5, 7, 9, 8, 6, 4]
		for k in range(6):
			var base_off: int = (k * 4) - 10
			var h: int = heights[k] + roundi(sin(time * 24.0 + float(k) * 1.3) * 2.0)
			var w: int = widths[k]
			for row in range(h):
				var t: float = float(row) / float(maxi(1, h))
				var ww: int = maxi(1, roundi(float(w) * (1.0 - t) + 0.4))
				var lean: int = roundi(sin(time * 16.0 + float(k) * 0.9 + t * 2.4) * 2.2 * (1.0 - t))
				var x: int = cx + base_off - dir * roundi(t * 4.0) + lean
				var c: Color
				if row >= h - 3:
					c = Data.rgb(0xFFF6D8)
				elif row >= int(h / 2.0):
					c = Data.rgb(0xFFB347)
				elif row >= int(h / 4.0):
					c = Data.rgb(0xFF7A2E)
				else:
					c = Data.rgb(0xC23A3E)
				D.rect(ci, x - int(ww / 2.0), ground_y - 2 - row, ww, 1, c)
		D.rect(ci, cx - 13, ground_y - 3, 26, 2, Data.rgb(0xFF9B3D))
		D.rect(ci, cx - 9, ground_y - 4, 18, 1, Data.rgb(0xFFE08A))
		D.rect(ci, cx - 14, ground_y - 1, 28, 1, Data.rgb(0x6B2036))

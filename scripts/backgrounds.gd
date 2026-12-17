extends RefCounted
# Layered parallax backdrops for every zone and the title screen.

const Data = preload("res://scripts/data.gd")
const D = preload("res://scripts/draw.gd")


static func _wrap(v: int, m: int) -> int:
	return ((v % m) + m) % m


static func draw_stars(ci: CanvasItem, cam_x: int, time: float, count: int, seed_value: int, top: int, span: int, tint: Color) -> void:
	for i in range(count):
		var h: int = Data.hash2(i, seed_value)
		var bx: int = h % 640
		var by: int = top + int((h >> 9) % span)
		var x: int = _wrap(bx - int(float(cam_x) * 0.045), 520) - 20
		var tw: float = sin(time * (1.2 + float(i % 5) * 0.3) + float(i) * 1.7)
		if tw < -0.55:
			continue
		var c: Color = Data.rgb(0xFFE7C4) if i % 7 == 0 else tint
		ci.draw_rect(Rect2(x, by, 1, 1), c)
		if i % 13 == 0:
			ci.draw_rect(Rect2(x + 1, by, 1, 1), Data.with_alpha(c, 180))
			ci.draw_rect(Rect2(x - 1, by, 1, 1), Data.with_alpha(c, 150))
			ci.draw_rect(Rect2(x, by + 1, 1, 1), Data.with_alpha(c, 150))


static func draw_moon(ci: CanvasItem, cx: int, cy: int, r: int, core: Color, light: Color, shade: Color, glow_c: Color, strength: int = 34) -> void:
	var halo: Array = [[r * 3 + 26, int(float(strength) * 0.30)], [r * 2 + 14, int(float(strength) * 0.5)], [r + 8, strength]]
	for hh in halo:
		D.blend_circle(ci, cx, cy, hh[0], glow_c, hh[1])
	D.circle(ci, cx, cy, r + 2, Data.with_alpha(shade, 255))
	D.circle(ci, cx, cy, r, core)
	for deg in range(185, 301):
		var rad: float = float(deg) * PI / 180.0
		D.px(ci, cx + roundi(cos(rad) * float(r - 1)), cy + roundi(sin(rad) * float(r - 1)), light)
		if deg % 3 == 0:
			D.px(ci, cx + roundi(cos(rad) * float(r - 2)), cy + roundi(sin(rad) * float(r - 2)), light)
	D.blend_circle(ci, cx + int(r / 4.0), cy + int(r / 5.0), maxi(2, int(r / 4.0)), shade, 110)
	D.blend_circle(ci, cx - int(r / 3.0), cy - int(r / 5.0), maxi(1, int(r / 6.0)), shade, 90)
	D.blend_circle(ci, cx + int(r / 7.0), cy - int(r / 2.0), maxi(1, int(r / 8.0)), shade, 70)
	D.blend_circle(ci, cx - int(r / 5.0), cy + int(r / 3.0), maxi(1, int(r / 7.0)), shade, 80)
	D.px(ci, cx - r - 4, cy - int(r / 2.0), Data.rgb(0xFFF4D8))
	D.px(ci, cx + r + 3, cy + int(r / 3.0), Data.rgb(0xFFE8C0))
	D.px(ci, cx + int(r / 2.0), cy - r - 5, Data.rgb(0xFFF4D8))


static func draw_cloud_bands(ci: CanvasItem, cam_x: int, time: float, y_start: int, color_a: Color, color_b: Color, seed_value: int) -> void:
	for band in range(7):
		var h: int = Data.hash2(band, seed_value)
		var base_y: int = y_start + int(h % 80)
		var length: int = 70 + int((h >> 8) % 110)
		var drift: int = _wrap(int(time * (3.0 + float(band % 3) * 1.5) + float(cam_x) * 0.06 + float((h >> 16) % 400)), 700)
		var x: int = drift - 110
		var c: Color = color_a if band % 2 == 0 else color_b
		D.blend_rect(ci, x, base_y, length, 3, c, 46)
		D.blend_rect(ci, x + 12, base_y - 3, length - 26, 2, c, 34)
		D.blend_rect(ci, x + 24, base_y + 3, length - 40, 2, c, 28)
		D.blend_rect(ci, x - 90 + 700, base_y, length, 3, c, 46)


static func _curve_polygon(ci: CanvasItem, color: Color, top_points: Array) -> void:
	var pts := PackedVector2Array()
	for p in top_points:
		pts.append(Vector2(p[0], p[1]))
	pts.append(Vector2(Data.WIDTH, Data.HEIGHT + 4))
	pts.append(Vector2(0, Data.HEIGHT + 4))
	ci.draw_colored_polygon(pts, color)


static func draw_hills(ci: CanvasItem, cam_x: int, cam_y: int, horizon: int, parallax: float, base_height: float, amp: float, color: Color, seed_value: float) -> void:
	var shift: float = float(cam_x) * parallax
	var pts: Array = []
	for sx in range(0, Data.WIDTH + 1, 2):
		var wx: float = float(sx) + shift
		var h: float = base_height + amp * sin(wx * 0.017 + seed_value) + amp * 0.42 * sin(wx * 0.043 + seed_value * 1.9) + amp * 0.18 * sin(wx * 0.09 + seed_value * 0.7)
		var y: int = horizon - roundi(h)
		pts.append([sx, y])
	_curve_polygon(ci, color, pts)


static func draw_jagged_peaks(ci: CanvasItem, cam_x: int, horizon: int, parallax: float, base_y: int, height: float, color: Color, seed_value: float) -> void:
	var shift: float = float(cam_x) * parallax
	var pts: Array = []
	for sx in range(0, Data.WIDTH + 1, 2):
		var wx: float = float(sx) + shift
		var a: float = absf(sin(wx * 0.012 + seed_value))
		var b: float = absf(sin(wx * 0.029 + seed_value * 1.7))
		var c: float = absf(sin(wx * 0.061 + seed_value * 0.4))
		var h: float = height * (0.55 * a + 0.3 * b + 0.15 * c)
		pts.append([sx, base_y - roundi(h)])
	_curve_polygon(ci, color, pts)


static func draw_embers(ci: CanvasItem, cam_x: int, time: float, count: int, seed_value: int, hot: Color, cool: Color, min_y: int = 20, max_y: int = 262) -> void:
	var span: int = max_y - min_y
	for i in range(count):
		var h: int = Data.hash2(i, seed_value)
		var base_x: int = h % 520
		var offset_y: int = int((h >> 9) % maxi(1, span))
		var speed: float = 10.0 + float((h >> 17) % 17)
		var rise: int = int(fmod(time * speed + float(offset_y), float(span)))
		var y: int = max_y - rise
		var sway: int = roundi(sin(time * 1.4 + float(i) * 1.3) * 7.0)
		var x: int = _wrap(base_x + int(float(cam_x) * 0.28) + sway, 520) - 20
		var flick: float = sin(time * 6.0 + float(i) * 2.1)
		var c: Color = hot if flick > 0.2 else cool
		D.blend_px(ci, x, y, c, 90 + int((h >> 24) % 110))
		if i % 9 == 0 and flick > 0.4:
			D.blend_px(ci, x, y - 1, hot, 180)


static func draw_dust_motes(ci: CanvasItem, cam_x: int, time: float, count: int, seed_value: int, colors: Array, speed: float = 5.0) -> void:
	for i in range(count):
		var h: int = Data.hash2(i, seed_value)
		var bx: int = h % 500
		var by: int = int((h >> 10) % 250)
		var drift: int = roundi(sin(time * 0.7 + float(i) * 1.4) * 14.0 + time * speed)
		var rise: int = roundi(fmod(time * 4.0 + float(by), 270.0))
		var x: int = _wrap(bx + int(float(cam_x) * 0.25) + drift, 520) - 20
		var y: int = 270 - ((by + rise) % 280) + 5
		var c: Color = colors[i % colors.size()]
		D.blend_px(ci, x, y, c, 60 + int((h >> 20) % 120))


# MARK: Silhouette structures

static func draw_tower(ci: CanvasItem, x: int, base_y: int, w: int, h: int, color: Color, highlight, lit, spire: bool = true, seed_value: int = 0) -> void:
	if h <= 0 or w <= 0:
		return
	D.rect(ci, x, base_y - h, w, h, color)
	if highlight != null:
		D.v_line(ci, x, base_y - h, h, highlight)
	if spire:
		var roof_h: int = maxi(8, w * 2)
		for row in range(roof_h):
			var frac: float = float(roof_h - row) / float(roof_h)
			var ww: int = maxi(1, roundi(float(w) * frac))
			D.rect(ci, x + int(float(w - ww) / 2.0), base_y - h - row, ww, 1, color)
		D.rect(ci, x + int(w / 2.0), base_y - h - roof_h - 5, 1, 5, color)
		if highlight != null:
			D.px(ci, x + int(w / 2.0) + 1, base_y - h - roof_h - 3, highlight)
	else:
		for cx in range(0, w, 5):
			D.rect(ci, x + cx, base_y - h - 3, 3, 3, color)
	if lit != null:
		var hh: int = Data.hash2(x, base_y + seed_value)
		var wx: int = x + 3 + int(hh % maxi(1, w - 6))
		var wy: int = base_y - h + 8 + int((hh >> 5) % maxi(1, int(h / 3.0)))
		if wx > x + 1 and wx < x + w - 2:
			D.rect(ci, wx, wy, 2, 3, lit)
			D.blend_rect(ci, wx - 2, wy - 2, 6, 7, lit, 22)


static func draw_ruin_arch(ci: CanvasItem, x: int, base_y: int, w: int, h: int, thickness: int, color: Color, highlight) -> void:
	var pillar_h: int = h - int(w / 2.0)
	D.rect(ci, x, base_y - pillar_h, thickness, pillar_h, color)
	D.rect(ci, x + w - thickness, base_y - pillar_h, thickness, pillar_h, color)
	if highlight != null:
		D.v_line(ci, x, base_y - pillar_h, pillar_h, highlight)
		D.v_line(ci, x + w - thickness, base_y - pillar_h, pillar_h, highlight)
	var cx: int = x + int(w / 2.0)
	var cy: int = base_y - pillar_h
	var rx: float = float(w) / 2.0
	var ry: float = float(maxi(6, int(w / 3.0)))
	# Band between outer and inner elliptical arch, drawn as a single polygon.
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	var segs := 36
	for i in range(segs + 1):
		var rad: float = PI * float(i) / float(segs)
		var c: float = cos(rad)
		var s: float = sin(rad)
		outer.append(Vector2(float(cx) + c * rx, float(cy) - s * ry))
		var irx: float = maxf(0.0, rx - float(thickness))
		var iry: float = ry * (irx / rx)
		inner.append(Vector2(float(cx) + c * irx, float(cy) - s * iry))
	var poly := PackedVector2Array()
	for p in outer:
		poly.append(p)
	for i in range(inner.size() - 1, -1, -1):
		poly.append(inner[i])
	if poly.size() >= 3:
		ci.draw_colored_polygon(poly, color)
	# Cap the top of the arch.
	D.rect(ci, cx - 2, int(float(cy) - ry) - 2, 4, 5, color)


static func _arch_band(ci: CanvasItem, cx: float, cy: float, rx: float, ry: float, thickness: float, color: Color, from_deg: float, to_deg: float) -> void:
	var pts := PackedVector2Array()
	var segs: int = maxi(8, int(absf(to_deg - from_deg) / 4.0))
	for i in range(segs + 1):
		var rad: float = deg_to_rad(lerpf(from_deg, to_deg, float(i) / float(segs)))
		pts.append(Vector2(cx + cos(rad) * rx, cy - sin(rad) * ry))
	if thickness <= 1.0:
		ci.draw_polyline(pts, color, 1.0, false)
	else:
		ci.draw_polyline(pts, color, thickness, false)


static func draw_pillar_and_arch(ci: CanvasItem, x: int, top_y: int, bottom_y: int, pillar_w: int, color: Color, highlight: Color, arch_span: int, broken: bool = false) -> void:
	if broken:
		var cap_y: int = top_y + 62
		D.rect(ci, x, cap_y, pillar_w, bottom_y - cap_y, color)
		D.rect(ci, x, cap_y, int(pillar_w / 2.0), 6, color)
		D.rect(ci, x + int(pillar_w / 2.0), cap_y + 4, int(pillar_w / 2.0), 5, color)
		D.v_line(ci, x, cap_y + 6, bottom_y - cap_y - 6, highlight)
		return
	D.rect(ci, x, top_y, pillar_w, bottom_y - top_y, color)
	D.v_line(ci, x, top_y, bottom_y - top_y, highlight)
	D.v_line(ci, x + pillar_w - 1, top_y, bottom_y - top_y, highlight)
	D.rect(ci, x - 3, top_y - 4, pillar_w + 6, 5, color)
	D.rect(ci, x - 3, bottom_y - 6, pillar_w + 6, 6, color)
	D.h_line(ci, x - 2, top_y - 4, pillar_w + 4, highlight)
	D.h_line(ci, x - 2, bottom_y - 6, pillar_w + 4, highlight)
	var cx: float = float(x + pillar_w) + float(arch_span) / 2.0
	var cy: float = float(top_y + 2)
	var rx: float = float(arch_span) / 2.0
	var ry: float = minf(float(arch_span) * 0.42, 44.0)
	_arch_band_placeholder(ci, cx, cy, rx, ry, color, highlight)


# Helper to avoid naming collision with the static helper above.
static func _arch_band_placeholder(ci: CanvasItem, cx: float, cy: float, rx: float, ry: float, color: Color, highlight: Color) -> void:
	# Pillars are indexed from x; the arch spans from the pillar's right edge.
	var start_angle: float = 180.0
	var steps: int = 40
	var prev := Vector2(cx + cos(deg_to_rad(start_angle)) * rx, cy - sin(deg_to_rad(start_angle)) * ry)
	for s in range(1, steps + 1):
		var rad: float = PI * float(s) / float(steps)
		var ax: float = cx - cos(rad) * rx
		var ay: float = cy - sin(rad) * ry
		# Use small rects like the original to keep chunky pixel look.
		D.rect(ci, roundi(ax), roundi(ay) - 5, 3, 8, color)
		if s % 4 == 0:
			D.px(ci, roundi(ax), roundi(ay) - 5, highlight)
		prev = Vector2(ax, ay)


# MARK: Zone backgrounds

static func draw_gatehouse_background(ci: CanvasItem, cam_x: int, cam_y: int, time: float) -> void:
	D.fill_vertical_stops(ci, [[0.00, Data.rgb(0x0C0A1F)], [0.26, Data.rgb(0x181333)], [0.48, Data.rgb(0x2D1C49)], [0.64, Data.rgb(0x5A2E56)], [0.76, Data.rgb(0x9A4755)], [0.86, Data.rgb(0x4A2747)], [1.0, Data.rgb(0x241731)]])
	draw_stars(ci, cam_x, time, 70, 11, 6, 150, Data.rgb(0xC7C1E8))
	draw_moon(ci, 372 - int(float(cam_x) * 0.035), 64, 21, Data.rgb(0xFFE2A8), Data.rgb(0xFFF8E0), Data.rgb(0xD99468), Data.rgb(0xFF9B5A), 34)
	draw_cloud_bands(ci, cam_x, time, 92, Data.rgb(0xEA8E6A), Data.rgb(0x8A547E), 5)
	var horizon: int = 192 - int(float(cam_y - 322) * 0.18)
	draw_hills(ci, cam_x, cam_y, horizon, 0.10, 38.0, 14.0, Data.rgb(0x2C1E46), 0.7)
	var far_shift: int = int(float(cam_x) * 0.17) % 280
	for k in range(-1, 3):
		var base_x: int = k * 280 - far_shift
		var base_y: int = horizon - 26
		D.rect(ci, base_x + 30, base_y - 26, 162, 30, Data.rgb(0x1D1331))
		for mx in range(30, 192, 8):
			D.rect(ci, base_x + mx, base_y - 31, 5, 5, Data.rgb(0x1D1331))
		draw_tower(ci, base_x + 22, base_y + 4, 22, 64, Data.rgb(0x1B112E), Data.rgb(0x2A1B43), Data.rgb(0xFFB25C), true, k)
		draw_tower(ci, base_x + 92, base_y + 4, 28, 86, Data.rgb(0x190F2B), Data.rgb(0x2A1B43), Data.rgb(0xFFB25C), true, k + 4)
		draw_tower(ci, base_x + 156, base_y + 4, 22, 58, Data.rgb(0x1B112E), Data.rgb(0x2A1B43), Data.rgb(0xFFB25C), true, k + 9)
	draw_hills(ci, cam_x, cam_y, horizon + 30, 0.22, 26.0, 11.0, Data.rgb(0x211536), 2.4)
	var mid_shift: int = int(float(cam_x) * 0.42) % 290
	for k in range(-1, 3):
		var bx: int = k * 290 - mid_shift
		D.rect(ci, bx + 20, horizon + 30, 118, 60, Data.rgb(0x180F28))
		for mx in range(20, 136, 9):
			D.rect(ci, bx + mx, horizon + 25, 5, 6, Data.rgb(0x180F28))
		draw_ruin_arch(ci, bx + 150, horizon + 62, 84, 106, 11, Data.rgb(0x160E26), Data.rgb(0x261A3B))
		D.rect(ci, bx + 244, horizon + 52, 34, 38, Data.rgb(0x160E26))
		D.rect(ci, bx + 258, horizon + 44, 18, 10, Data.rgb(0x160E26))
	for i in range(5):
		var y: int = horizon + 32 + i * 10
		var drift: int = roundi(sin(time * 0.4 + float(i) * 1.3) * 16.0)
		D.blend_rect(ci, -20 + drift, y, 280, 3, Data.rgb(0xE59B8A), 14)
		D.blend_rect(ci, 190 - drift, y + 4, 300, 3, Data.rgb(0xBF87B0), 12)
	draw_embers(ci, cam_x, time, 26, 31, Data.rgb(0xFFD08A), Data.rgb(0xFF8A4A), 80, 260)


static func draw_catacombs_background(ci: CanvasItem, cam_x: int, cam_y: int, time: float) -> void:
	D.fill_vertical_stops(ci, [[0.00, Data.rgb(0x06050F)], [0.25, Data.rgb(0x0B0A19)], [0.55, Data.rgb(0x131026)], [0.82, Data.rgb(0x19152F)], [1.0, Data.rgb(0x0C0A18)]])
	for y in range(12, 270, 16):
		D.blend_h_line(ci, 0, y, Data.WIDTH, Data.rgb(0x2A2548), 38)
		var off: int = int((y / 16) % 2) * 14
		for x in range(-off, Data.WIDTH, 28):
			var hx: int = _wrap(x + int(float(cam_x) * 0.12), 40)
			if hx < 20:
				D.blend_rect(ci, x, y, 1, 16, Data.rgb(0x2A2548), 30)
	var far_shift: int = int(float(cam_x) * 0.25) % 150
	for k in range(-1, 5):
		var bx: int = k * 150 - far_shift
		draw_ruin_arch(ci, bx + 28, 280, 94, 190, 12, Data.rgb(0x110E23), Data.rgb(0x1B1733))
	var mid_shift: int = int(float(cam_x) * 0.52) % 210
	for k in range(-1, 4):
		var bx2: int = k * 210 - mid_shift
		var broken: bool = (k % 2 == 0)
		draw_pillar_and_arch(ci, bx2 + 28, 18, 280, 26, Data.rgb(0x1D1834), Data.rgb(0x30294F), 156, broken)
	var chain_shift: int = int(float(cam_x) * 0.58) % 170
	for k in range(-1, 5):
		var bx3: int = k * 170 - chain_shift + 90
		var length: int = 60 + int(Data.hash2(k + 7, 44) % 60)
		D.v_line(ci, bx3, 0, length, Data.rgb(0x2B2645))
		for cy in range(4, length, 7):
			D.rect(ci, bx3 - 1, cy, 3, 3, Data.rgb(0x3A3458))
			D.px(ci, bx3, cy + 1, Data.rgb(0x141126))
		D.rect(ci, bx3 - 2, length, 5, 2, Data.rgb(0x3A3458))
		D.px(ci, bx3 - 2, length + 2, Data.rgb(0x3A3458))
	var near_shift: int = int(float(cam_x) * 0.72) % 230
	for k in range(-1, 4):
		var bx4: int = k * 230 - near_shift
		var gy := 246
		D.circle(ci, bx4 + 70, gy - 8, 5, Data.rgb(0x2E2B47))
		D.rect(ci, bx4 + 66, gy - 5, 8, 4, Data.rgb(0x2E2B47))
		D.px(ci, bx4 + 68, gy - 9, Data.rgb(0x0F0D1E))
		D.px(ci, bx4 + 72, gy - 9, Data.rgb(0x0F0D1E))
		D.rect(ci, bx4 + 58, gy - 3, 13, 2, Data.rgb(0x2A2742))
		D.rect(ci, bx4 + 78, gy - 4, 10, 2, Data.rgb(0x2A2742))
		var gx: int = bx4 + 150
		D.glow(ci, gx, gy - 2, 28, Data.rgb(0x3A9C98), 26)
		for j in range(7):
			var mx: int = gx - 16 + j * 5 + int(Data.hash2(j, k + 3) % 3)
			var mh: int = 2 + int(Data.hash2(j, k + 9) % 5)
			D.rect(ci, mx, gy - mh, 2, mh, Data.rgb(0x3E8A86))
			D.px(ci, mx, gy - mh, Data.rgb(0x7ED8C8))
	for i in range(4):
		var drift: int = roundi(sin(time * 0.3 + float(i)) * 20.0)
		D.blend_rect(ci, -30 + drift + i * 16, 214 + i * 11, 320, 4, Data.rgb(0x44608A), 10)
		D.blend_rect(ci, 200 - drift, 222 + i * 9, 300, 3, Data.rgb(0x6A7AA8), 8)
	draw_dust_motes(ci, cam_x, time, 34, 71, [Data.rgb(0x8FD8CC), Data.rgb(0xB9B3E0), Data.rgb(0xE6B06A), Data.rgb(0x6A9BA0)], 3.0)


static func draw_ramparts_background(ci: CanvasItem, cam_x: int, cam_y: int, time: float) -> void:
	D.fill_vertical_stops(ci, [[0.00, Data.rgb(0x160C28)], [0.25, Data.rgb(0x321741)], [0.48, Data.rgb(0x65284A)], [0.64, Data.rgb(0xA24045)], [0.78, Data.rgb(0xDB7549)], [0.90, Data.rgb(0x70324A)], [1.0, Data.rgb(0x2A1830)]])
	draw_stars(ci, cam_x, time, 26, 23, 4, 100, Data.rgb(0xE0C6E0))
	var sun_x: int = 96 - int(float(cam_x) * 0.03)
	draw_moon(ci, sun_x, 118, 25, Data.rgb(0xFFE6A8), Data.rgb(0xFFF7DA), Data.rgb(0xE9975C), Data.rgb(0xFF8A4A), 38)
	draw_cloud_bands(ci, cam_x, time, 70, Data.rgb(0xFFB36A), Data.rgb(0xA8506E), 14)
	var horizon: int = 198 - int(float(cam_y - 322) * 0.18)
	draw_jagged_peaks(ci, cam_x, horizon, 0.08, horizon + 22, 98.0, Data.rgb(0x3D1E44), 0.8)
	draw_jagged_peaks(ci, cam_x, horizon, 0.13, horizon + 36, 68.0, Data.rgb(0x2E1638), 2.1)
	var keep_shift: int = int(float(cam_x) * 0.19) % 420
	for k in range(-1, 2):
		var bx: int = k * 420 - keep_shift + 250
		var base_y: int = horizon - 14
		D.rect(ci, bx - 24, base_y - 22, 92, 26, Data.rgb(0x251232))
		for mx in range(-24, 68, 8):
			D.rect(ci, bx + mx, base_y - 27, 5, 5, Data.rgb(0x251232))
		draw_tower(ci, bx - 28, base_y + 2, 20, 54, Data.rgb(0x21102E), Data.rgb(0x3A1C42), Data.rgb(0xFFC06A), true, k + 2)
		draw_tower(ci, bx + 6, base_y + 2, 24, 78, Data.rgb(0x1E0E2B), Data.rgb(0x3A1C42), Data.rgb(0xFFC06A), true, k + 6)
		draw_tower(ci, bx + 44, base_y + 2, 18, 48, Data.rgb(0x21102E), Data.rgb(0x3A1C42), Data.rgb(0xFFC06A), true, k + 11)
	draw_hills(ci, cam_x, cam_y, horizon + 28, 0.22, 24.0, 12.0, Data.rgb(0x241330), 3.6)
	var wall_shift: int = int(float(cam_x) * 0.4) % 300
	for k in range(-1, 3):
		var bx2: int = k * 300 - wall_shift
		var base_y2: int = horizon + 56
		D.rect(ci, bx2 + 10, base_y2 - 30, 96, 70, Data.rgb(0x1B0E27))
		for mx in range(10, 106, 9):
			D.rect(ci, bx2 + mx, base_y2 - 36, 5, 6, Data.rgb(0x1B0E27))
		D.h_line(ci, bx2 + 10, base_y2 - 30, 96, Data.rgb(0x321B3C))
		D.rect(ci, bx2 + 70, base_y2 - 26, 14, 14, Data.rgb(0x12091C))
		var pole_x: int = bx2 + 134
		D.rect(ci, pole_x, base_y2 - 90, 2, 88, Data.rgb(0x160C22))
		var wave: int = roundi(sin(time * 2.6 + float(k)) * 3.0)
		D.rect(ci, pole_x + 2, base_y2 - 88, 30, 21, Data.rgb(0x7B2439))
		D.rect(ci, pole_x + 2, base_y2 - 88, 30, 3, Data.rgb(0xB13A46))
		for i in range(4):
			D.rect(ci, pole_x + 30 + int(wave / 2.0), base_y2 - 85 + i * 5, 4 - (i % 2), 4, Data.rgb(0x5A1A31))
		D.rect(ci, pole_x + 13, base_y2 - 82, 5, 9, Data.rgb(0xD8A552))
		D.rect(ci, pole_x + 11, base_y2 - 79, 9, 2, Data.rgb(0xD8A552))
		D.rect(ci, pole_x + 14, base_y2 - 76, 3, 4, Data.rgb(0xB9873E))
		draw_ruin_arch(ci, bx2 + 186, base_y2 + 22, 72, 92, 10, Data.rgb(0x180C24), Data.rgb(0x2D1838))
	for i in range(5):
		var y: int = horizon + 30 + i * 10
		var drift: int = roundi(sin(time * 0.45 + float(i) * 1.1) * 18.0)
		D.blend_rect(ci, -20 + drift, y, 300, 3, Data.rgb(0xF2A47A), 15)
		D.blend_rect(ci, 200 - drift, y + 4, 300, 3, Data.rgb(0xD28A9E), 11)
	draw_embers(ci, cam_x, time, 32, 53, Data.rgb(0xFFE0A0), Data.rgb(0xFF8A4A), 70, 262)


static func _reliquary_window(ci: CanvasItem, cx: int, w_top: int, w_bot: int, half: int) -> void:
	var pts := PackedVector2Array()
	var steps := 18
	# Build arch outline polygon (outer frame), then interior glass.
	for pass_i in range(2):
		var grow: int = 3 if pass_i == 0 else 0
		pts = PackedVector2Array()
		for i in range(steps + 1):
			var y: int = w_top + int(float(i) / float(steps) * 36.0)
			var hw: int = maxi(2, roundi(float(half) * float(i) / float(steps))) + grow
			pts.append(Vector2(cx - hw, y))
		pts.append(Vector2(cx - half - grow, w_bot))
		pts.append(Vector2(cx + half + grow, w_bot))
		for i in range(steps, -1, -1):
			var y2: int = w_top + int(float(i) / float(steps) * 36.0)
			var hw2: int = maxi(2, roundi(float(half) * float(i) / float(steps))) + grow
			pts.append(Vector2(cx + hw2, y2))
		if pass_i == 0:
			ci.draw_colored_polygon(pts, Data.rgb(0x0D2531))
		else:
			ci.draw_colored_polygon(pts, Data.rgb(0x1B586A))
	# Stained glass panes.
	var row_i := 0
	var y = w_top + 2
	while y < w_bot - 2:
		var hw_cur: int
		if y < w_top + 36:
			hw_cur = maxi(2, roundi(float(half) * float(y - w_top) / 36.0))
		else:
			hw_cur = half
		var col_i := 0
		var x := cx - hw_cur + 2
		while x < cx + hw_cur - 1:
			var w: int = mini(6, cx + hw_cur - x)
			var c: Color
			if col_i % 5 == 0:
				c = Data.rgb(0xD8B25E)
			elif row_i % 4 == 0:
				c = Data.rgb(0x2C8996)
			elif col_i % 2 == 0:
				c = Data.rgb(0x247987)
			else:
				c = Data.rgb(0x1B586A)
			ci.draw_rect(Rect2(x, y, w, 6), c)
			x += 6
			col_i += 1
		y += 6
		row_i += 1
	# Mullions and frame.
	D.rect(ci, cx - 1, w_top + 12, 2, w_bot - w_top - 12, Data.rgb(0x0A1B26))
	D.rect(ci, cx - half, 104, half * 2, 2, Data.rgb(0x0A1B26))
	D.rect(ci, cx - half, 136, half * 2, 2, Data.rgb(0x0A1B26))
	D.rect(ci, cx - half - 6, w_bot, half * 2 + 12, 4, Data.rgb(0x183C4A))
	D.h_line(ci, cx - half - 6, w_bot, half * 2 + 12, Data.rgb(0x2E6675))


static func draw_reliquary_background(ci: CanvasItem, cam_x: int, cam_y: int, time: float) -> void:
	D.fill_vertical_stops(ci, [[0.00, Data.rgb(0x040C15)], [0.24, Data.rgb(0x081724)], [0.52, Data.rgb(0x0C2231)], [0.80, Data.rgb(0x113041)], [1.0, Data.rgb(0x081520)]])
	for y in range(10, 270, 20):
		D.blend_h_line(ci, 0, y, Data.WIDTH, Data.rgb(0x1E4C5C), 28)
		var off: int = int((y / 20) % 2) * 16
		for x in range(-off, Data.WIDTH, 34):
			var hx: int = _wrap(x + int(float(cam_x) * 0.1), 46)
			if hx < 23:
				D.blend_rect(ci, x, y, 1, 20, Data.rgb(0x1E4C5C), 24)
	var win_shift: int = int(float(cam_x) * 0.2) % 180
	for k in range(-1, 4):
		var bx: int = k * 180 - win_shift
		var cx: int = bx + 88
		D.glow(ci, cx, 96, 65, Data.rgb(0x2A9AA8), 22)
		_reliquary_window(ci, cx, 34, 164, 22)
	var mid_shift: int = int(float(cam_x) * 0.5) % 200
	for k in range(-1, 4):
		var bx2: int = k * 200 - mid_shift
		draw_pillar_and_arch(ci, bx2 + 24, 10, 280, 28, Data.rgb(0x102D3A), Data.rgb(0x1F4B5B), 148)
		var lx: int = bx2 + 112
		var sway: int = roundi(sin(time * 1.1 + float(k)) * 2.0)
		D.v_line(ci, lx + sway, 0, 44, Data.rgb(0x214A58))
		D.rect(ci, lx + sway - 3, 44, 7, 7, Data.rgb(0x0B1F2A))
		D.rect(ci, lx + sway - 2, 45, 5, 5, Data.rgb(0x2E8996))
		D.rect(ci, lx + sway - 1, 46, 3, 3, Data.rgb(0xB8FFF5))
		D.glow(ci, lx + sway, 48, 24, Data.rgb(0x5FE3DA), 30)
	var sig_x: Array = [62.0 * 16.0, 69.5 * 16.0, 76.0 * 16.0]
	var sig_y: Array = [122, 100, 116]
	var sig_r: Array = [30, 22, 26]
	for i in range(3):
		var sx: int = int(sig_x[i] * 0.72 - float(cam_x) * 0.62)
		var sy: int = sig_y[i] - int(float(cam_y - 402) * 0.35)
		if sx < -50 or sx > Data.WIDTH + 50:
			continue
		var pulse: int = 70 + int((sin(time * 2.2 + float(i) * 1.4) + 1.0) * 30.0)
		var R: int = sig_r[i]
		D.blend_circle(ci, sx, sy, R + 8, Data.rgb(0x4FD8D0), 10)
		D.blend_ring(ci, sx, sy, R, Data.rgb(0x7DECE2), pulse)
		D.blend_ring(ci, sx, sy, R - 6, Data.rgb(0xD6B866), int(float(pulse) * 0.65))
		for k in range(6):
			var a: float = time * 0.5 * (1.0 if i % 2 == 0 else -1.0) + float(k) * PI / 3.0 + float(i)
			D.px(ci, sx + roundi(cos(a) * float(R)), sy + roundi(sin(a) * float(R)), Data.rgb(0xE6FFFA))
			D.px(ci, sx + roundi(cos(a + 0.35) * float(R - 3)), sy + roundi(sin(a + 0.35) * float(R - 3)), Data.rgb(0x7DECE2))
		D.rect(ci, sx - 2, sy - 4, 4, 8, Data.with_alpha(Data.rgb(0x8DF4E8), pulse))
		D.rect(ci, sx - 4, sy - 2, 8, 4, Data.with_alpha(Data.rgb(0xD6B866), pulse))
		D.rect(ci, sx - 1, sy - 1, 2, 2, Data.rgb(0xFFFFFF))
	for i in range(5):
		var drift: int = roundi(sin(time * 0.35 + float(i) * 1.7) * 22.0)
		D.blend_rect(ci, -20 + drift, 214 + i * 10, 310, 3, Data.rgb(0x49B8C2), 12)
		D.blend_rect(ci, 190 - drift, 222 + i * 9, 320, 3, Data.rgb(0x86E8E2), 9)
	draw_dust_motes(ci, cam_x, time, 38, 97, [Data.rgb(0x8DF4E8), Data.rgb(0xF2D78A), Data.rgb(0xB7FFF7), Data.rgb(0x4FBAC4)], 4.0)


static func draw_approach_background(ci: CanvasItem, cam_x: int, cam_y: int, time: float) -> void:
	D.fill_vertical_stops(ci, [[0.00, Data.rgb(0x0A0718)], [0.24, Data.rgb(0x181029)], [0.48, Data.rgb(0x321435)], [0.66, Data.rgb(0x5C1D3D)], [0.80, Data.rgb(0x93303F)], [0.90, Data.rgb(0x5A2239)], [1.0, Data.rgb(0x23142B)]])
	draw_stars(ci, cam_x, time, 40, 37, 4, 120, Data.rgb(0xD9B6D8))
	var moon_x: int = 386 - int(float(cam_x) * 0.035)
	draw_moon(ci, moon_x, 64, 23, Data.rgb(0xFFB06A), Data.rgb(0xFFE4B8), Data.rgb(0xB6464A), Data.rgb(0xFF5A4A), 36)
	D.blend_circle(ci, moon_x + 9, 59, 18, Data.rgb(0x160D26), 150)
	draw_cloud_bands(ci, cam_x, time, 86, Data.rgb(0xD0636A), Data.rgb(0x74386A), 27)
	var horizon: int = 194 - int(float(cam_y - 322) * 0.18)
	draw_hills(ci, cam_x, cam_y, horizon, 0.10, 32.0, 12.0, Data.rgb(0x281538), 1.9)
	var far_shift: int = int(float(cam_x) * 0.17) % 330
	for k in range(-1, 3):
		var bx: int = k * 330 - far_shift + 120
		var base_y: int = horizon - 8
		D.rect(ci, bx, base_y - 34, 150, 42, Data.rgb(0x1B0F2A))
		for mx in range(0, 150, 8):
			D.rect(ci, bx + mx, base_y - 39, 5, 6, Data.rgb(0x1B0F2A))
		draw_tower(ci, bx - 10, base_y + 6, 24, 62, Data.rgb(0x190D28), Data.rgb(0x2F1A40), Data.rgb(0xFF7A5C), true, k + 1)
		draw_tower(ci, bx + 52, base_y + 6, 32, 100, Data.rgb(0x170C26), Data.rgb(0x2F1A40), Data.rgb(0xFF7A5C), true, k + 5)
		draw_tower(ci, bx + 124, base_y + 6, 22, 54, Data.rgb(0x190D28), Data.rgb(0x2F1A40), Data.rgb(0xFF7A5C), true, k + 8)
		D.rect(ci, bx + 64, base_y - 150, 8, 56, Data.rgb(0x170C26))
		for row in range(28):
			var ww: int = maxi(1, roundi(8.0 * float(28 - row) / 28.0))
			D.rect(ci, bx + 68 - int(ww / 2.0), base_y - 150 - row, ww, 1, Data.rgb(0x170C26))
		D.px(ci, bx + 67, base_y - 180, Data.rgb(0xFF8A5A))
	draw_hills(ci, cam_x, cam_y, horizon + 30, 0.21, 22.0, 12.0, Data.rgb(0x21122F), 3.1)
	var mid_shift: int = int(float(cam_x) * 0.4) % 250
	for k in range(-1, 3):
		var bx2: int = k * 250 - mid_shift
		var base_y2: int = horizon + 62
		for pi in range(2):
			var px: int = bx2 + 20 + pi * 150
			D.rect(ci, px, 20, 26, base_y2 + 20, Data.rgb(0x140B21))
			D.rect(ci, px - 4, 76, 34, 7, Data.rgb(0x140B21))
			D.rect(ci, px - 4, base_y2 + 6, 34, 10, Data.rgb(0x140B21))
			D.v_line(ci, px, 82, base_y2 - 76, Data.rgb(0x261733))
			D.v_line(ci, px - 4, 76, 7, Data.rgb(0x2A1938))
			var wave: int = roundi(sin(time * 2.2 + float(k + pi)) * 3.0)
			D.rect(ci, px + 6, 100, 14, 34, Data.rgb(0x5C1730))
			D.rect(ci, px + 6, 100, 14, 3, Data.rgb(0xB4384A))
			D.rect(ci, px + 12 + int(wave / 2.0), 134, 7, 8, Data.rgb(0x451027))
			D.rect(ci, px + 10, 112, 6, 10, Data.rgb(0xC79A4B))
			D.rect(ci, px + 8, 115, 10, 3, Data.rgb(0xC79A4B))
			D.rect(ci, px + 11, 118, 4, 5, Data.rgb(0x8E6A36))
		var ax: int = bx2 + 50
		var aw := 120
		for row in range(34):
			var t: float = float(row) / 34.0
			var hw: int = roundi(float(aw / 2.0) * (1.0 - t))
			D.rect(ci, ax + int(aw / 2.0) - hw, 96 + row, hw * 2, 3, Data.rgb(0x140B21))
	for i in range(5):
		var y: int = horizon + 32 + i * 10
		var drift: int = roundi(sin(time * 0.4 + float(i) * 1.5) * 18.0)
		D.blend_rect(ci, -20 + drift, y, 300, 3, Data.rgb(0xD26A78), 14)
		D.blend_rect(ci, 200 - drift, y + 4, 300, 3, Data.rgb(0x8A4A8A), 11)
	draw_embers(ci, cam_x, time, 36, 63, Data.rgb(0xFFD08A), Data.rgb(0xFF6B4A), 70, 262)


static func _throne_window_shape(cx: float, win_top: int, win_bot: int, half_w: int, arch_h: int, extra: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var steps := 16
	for i in range(steps + 1):
		var t: float = float(i) / float(steps)
		var hw: int = maxi(2, roundi(float(half_w) * pow(t, 0.72))) + extra
		pts.append(Vector2(cx - float(hw), float(win_top) + t * float(arch_h)))
	pts.append(Vector2(cx - float(half_w + extra), float(win_bot)))
	pts.append(Vector2(cx + float(half_w + extra), float(win_bot)))
	for i in range(steps, -1, -1):
		var t2: float = float(i) / float(steps)
		var hw2: int = maxi(2, roundi(float(half_w) * pow(t2, 0.72))) + extra
		pts.append(Vector2(cx + float(hw2), float(win_top) + t2 * float(arch_h)))
	return pts


static func draw_throne_background(ci: CanvasItem, cam_x: int, cam_y: int, time: float, boss_active: bool, boss_phase: int) -> void:
	var hot: bool = boss_phase == 2
	if hot:
		D.fill_vertical_stops(ci, [[0.00, Data.rgb(0x150812)], [0.3, Data.rgb(0x27101F)], [0.6, Data.rgb(0x3A1428)], [0.85, Data.rgb(0x4C182B)], [1.0, Data.rgb(0x220D1A)]])
	else:
		D.fill_vertical_stops(ci, [[0.00, Data.rgb(0x0D0817)], [0.3, Data.rgb(0x1A0D25)], [0.6, Data.rgb(0x28112E)], [0.85, Data.rgb(0x351534)], [1.0, Data.rgb(0x190B20)]])
	var cx: int = cam_x
	var cy: int = cam_y
	var floor_y: int = 480 - cy
	var win_cx: int = roundi(1464.0 - float(cx))
	var win_top: int = 42 - int(float(cy - 284) * 0.45)
	var win_bot: int = floor_y - 22
	if win_cx > -120 and win_cx < Data.WIDTH + 120 and win_bot > win_top + 30:
		var arch_h := 58
		var half_w := 60
		D.glow(ci, win_cx, (win_top + win_bot) / 2 + 10, 120, Data.rgb(0x8A3FA0) if not hot else Data.rgb(0xFF5A35), 26)
		# Frame polygon
		ci.draw_colored_polygon(_throne_window_shape(float(win_cx), win_top, win_bot, half_w, arch_h, 7), Data.rgb(0x1B0F25))
		# Interior dark base
		ci.draw_colored_polygon(_throne_window_shape(float(win_cx), win_top, win_bot, half_w, arch_h, 0), Data.rgb(0x160C20))
		var hot_pal: Array = [Data.rgb(0xA8203C), Data.rgb(0xD2344A), Data.rgb(0xFF6A35), Data.rgb(0xFF9B45), Data.rgb(0x6A1E52), Data.rgb(0xFFC46A)]
		var cool_pal: Array = [Data.rgb(0x7A2548), Data.rgb(0xA62B4E), Data.rgb(0xC84558), Data.rgb(0xE07A4A), Data.rgb(0x452A6E), Data.rgb(0xD6A15A)]
		var pal: Array = hot_pal if hot else cool_pal
		# Mosaic panes inside the arch.
		var cell := 10
		var gy: int = win_top
		while gy < win_bot:
			var hw_cur: int
			if gy < win_top + arch_h:
				var t: float = float(gy - win_top) / float(arch_h)
				hw_cur = maxi(2, roundi(float(half_w - 2) * pow(t, 0.72)))
			else:
				hw_cur = half_w - 2
			var gx: int = -hw_cur + 2
			while gx < hw_cur - 2:
				var hsh: int = Data.hash2(int(float(gx + 200) / 16.0), int(float(gy - win_top) / 18.0))
				var c: Color = pal[hsh % 6]
				var depth: float = float(gy - win_top) / float(maxi(1, win_bot - win_top))
				var brightness: float = maxf(0.0, 1.0 - absf(float(gx)) / float(half_w)) * (0.55 + 0.45 * (1.0 - depth))
				if brightness > 0.55:
					c = Data.mix_color(c, Data.rgb(0xFFE6B0), 0.35)
				ci.draw_rect(Rect2(win_cx + gx, gy, mini(cell, hw_cur - gx), mini(cell, win_bot - gy)), c)
				gx += cell
			gy += cell
		# Lattice borders and mullions.
		var border_col: Color = Data.rgb(0x160C20)
		# Horizontal arches / panes
		for my in range(win_top + arch_h + 18, win_bot, 34):
			D.rect(ci, win_cx - half_w, my, half_w * 2, 3, border_col)
			D.h_line(ci, win_cx - half_w, my, half_w * 2, Data.rgb(0x33203F))
		for mx in [-36, -12, 12, 36]:
			D.rect(ci, win_cx + mx, win_top + 36, 3, win_bot - win_top - 36, border_col)
			D.v_line(ci, win_cx + mx, win_top + 38, win_bot - win_top - 38, Data.rgb(0x33203F))
		# Rose window boss.
		D.rect(ci, win_cx - 5, win_top + 76, 11, 11, border_col)
		D.rect(ci, win_cx - 3, win_top + 78, 7, 7, Data.rgb(0xFFD36A) if hot else Data.rgb(0xD6A15A))
		D.rect(ci, win_cx - 1, win_top + 80, 3, 3, Data.rgb(0xFFFFFF) if hot else Data.rgb(0xFFE8C0))
		D.rect(ci, win_cx - half_w - 12, win_bot, half_w * 2 + 24, 4, Data.rgb(0x2B1837))
		D.h_line(ci, win_cx - half_w - 12, win_bot, half_w * 2 + 24, Data.rgb(0x492E59))
		D.blend_rect(ci, win_cx - 46, win_bot, 92, 12, Data.rgb(0xFF7A4A) if hot else Data.rgb(0xB25A8A), 20)
	# Great pillars.
	for pillar_world_x in [1306, 1622]:
		var px: int = roundi(float(pillar_world_x) - float(cx))
		var top: int = 58 - int(float(cy - 284) * 0.45)
		if px < -40 or px > Data.WIDTH + 40:
			continue
		D.rect(ci, px, top, 26, floor_y - top + 10, Data.rgb(0x1A0F25))
		D.rect(ci, px - 4, top + 40, 34, 6, Data.rgb(0x281736))
		D.rect(ci, px - 5, floor_y - 64, 36, 8, Data.rgb(0x281736))
		D.v_line(ci, px, top, floor_y - top, Data.rgb(0x3A2448))
		D.v_line(ci, px + 25, top, floor_y - top, Data.rgb(0x0F0817))
		D.v_line(ci, px - 4, top + 40, 6, Data.rgb(0x4A2F5A))
		for row in range(24):
			var hw: int = roundi(10.0 * float(24 - row) / 24.0)
			D.rect(ci, px + 13 - hw, top - row, hw * 2, 1, Data.rgb(0x1A0F25))
	# Hanging banners.
	var banners: Array = [1362, 1572]
	for i in range(2):
		var bx: int = roundi(float(banners[i]) - float(cx))
		if bx < -40 or bx > Data.WIDTH + 40:
			continue
		var top2: int = 74 - int(float(cy - 284) * 0.45)
		var wave: int = roundi(sin(time * 2.0 + float(i) * 1.7) * 3.0)
		D.rect(ci, bx - 16, top2 - 4, 34, 4, Data.rgb(0x2C1A39))
		D.rect(ci, bx - 12, top2, 26, 62, Data.rgb(0x5E1830))
		D.rect(ci, bx - 12, top2, 26, 5, Data.rgb(0xA82D46))
		D.rect(ci, bx - 12, top2, 3, 62, Data.rgb(0x7A203C))
		D.rect(ci, bx + 10, top2, 4, 62, Data.rgb(0x3E1025))
		D.rect(ci, bx - 10 + wave, top2 + 62, 8, 8, Data.rgb(0x4A1228))
		D.rect(ci, bx + 2 + wave, top2 + 62, 8, 12, Data.rgb(0x3E1025))
		D.rect(ci, bx - 2 + wave, top2 + 64, 5, 5, Data.rgb(0x5E1830))
		D.rect(ci, bx - 7, top2 + 22, 16, 3, Data.rgb(0xD6A755))
		D.rect(ci, bx - 7, top2 + 22, 3, 10, Data.rgb(0xD6A755))
		D.rect(ci, bx + 6, top2 + 22, 3, 10, Data.rgb(0xD6A755))
		D.rect(ci, bx - 2, top2 + 22, 3, 10, Data.rgb(0xD6A755))
		D.rect(ci, bx - 8, top2 + 30, 18, 2, Data.rgb(0xB8863E))
		D.px(ci, bx + 1, top2 + 35, Data.rgb(0xFFE08A) if hot else Data.rgb(0xFFC46A))
	# Throne.
	var tx: int = roundi(1608.0 - float(cx))
	if tx > -100 and tx < Data.WIDTH + 100:
		var base: int = floor_y
		D.glow(ci, tx, base - 46, 58, Data.rgb(0xFF5A2E) if hot else Data.rgb(0x8A3FA0), 36 if hot else 24)
		D.rect(ci, tx - 34, base - 6, 68, 6, Data.rgb(0x130B1C))
		D.rect(ci, tx - 28, base - 10, 56, 5, Data.rgb(0x21132F))
		D.rect(ci, tx - 28, base - 10, 56, 1, Data.rgb(0x3D2850))
		D.rect(ci, tx - 20, base - 86, 40, 78, Data.rgb(0x0D0816))
		D.rect(ci, tx - 17, base - 84, 34, 74, Data.rgb(0x241531))
		D.rect(ci, tx - 12, base - 78, 24, 52, Data.rgb(0x3B1B36))
		D.rect(ci, tx - 8, base - 74, 16, 44, Data.rgb(0x551F36))
		var spikes: Array = [[-17, 14], [-8, 24], [0, 32], [8, 24], [17, 14]]
		for spike in spikes:
			var dx: int = spike[0]
			var h: int = spike[1]
			D.rect(ci, tx + dx - 2, base - 86 - h, 4, h + 2, Data.rgb(0x0D0816))
			D.rect(ci, tx + dx - 1, base - 86 - h + 1, 2, h, Data.rgb(0x3D2850))
			D.px(ci, tx + dx, base - 88 - h, Data.rgb(0xFF9B3D) if hot else Data.rgb(0xC44A79))
			D.px(ci, tx + dx, base - 89 - h, Data.rgb(0xFFE08A) if hot else Data.rgb(0x8A3FA0))
		D.rect(ci, tx - 27, base - 44, 11, 8, Data.rgb(0x0D0816))
		D.rect(ci, tx - 26, base - 43, 8, 5, Data.rgb(0x3D2850))
		D.rect(ci, tx + 16, base - 44, 11, 8, Data.rgb(0x0D0816))
		D.rect(ci, tx + 18, base - 43, 8, 5, Data.rgb(0x3D2850))
		D.rect(ci, tx - 25, base - 38, 6, 32, Data.rgb(0x1A0F25))
		D.rect(ci, tx + 19, base - 38, 6, 32, Data.rgb(0x1A0F25))
		D.rect(ci, tx - 5, base - 64, 10, 10, Data.rgb(0x0D0816))
		D.rect(ci, tx - 4, base - 63, 8, 8, Data.rgb(0xFF7A35) if hot else Data.rgb(0xC44A79))
		D.rect(ci, tx - 2, base - 61, 4, 4, Data.rgb(0xFFE9B0) if hot else Data.rgb(0xF2C36A))
		var fl1: int = roundi(sin(time * 14.0) * 1.2)
		D.rect(ci, tx - 24, base - 50, 5, 6, Data.rgb(0x1A0F25))
		D.rect(ci, tx - 23, base - 54, 3, 4, Data.rgb(0xC4453C))
		D.rect(ci, tx - 23 + (0 if fl1 > 0 else 1), base - 58, 2, 4, Data.rgb(0xFFB347) if hot else Data.rgb(0xE0604A))
		D.px(ci, tx - 22, base - 59, Data.rgb(0xFFE9B0))
		D.rect(ci, tx + 20, base - 50, 5, 6, Data.rgb(0x1A0F25))
		D.rect(ci, tx + 21, base - 54, 3, 4, Data.rgb(0xC4453C))
		D.rect(ci, tx + 21 + (1 if fl1 > 0 else 0), base - 58, 2, 4, Data.rgb(0xFFB347) if hot else Data.rgb(0xE0604A))
		D.px(ci, tx + 23, base - 59, Data.rgb(0xFFE9B0))
		D.glow(ci, tx - 22, base - 55, 14, Data.rgb(0xFF7A3C) if hot else Data.rgb(0xE0604A), 34)
		D.glow(ci, tx + 22, base - 55, 14, Data.rgb(0xFF7A3C) if hot else Data.rgb(0xE0604A), 34)
	if floor_y > 0 and floor_y < Data.HEIGHT:
		D.blend_rect(ci, 0, floor_y - 18, Data.WIDTH, 18, Data.rgb(0xFF5A2E) if hot else Data.rgb(0x8A3FA0), 16 if hot else 10)
	draw_embers(ci, cam_x, time, 46 if hot else 30, 83, Data.rgb(0xFFE0A0) if hot else Data.rgb(0xFFC46A), Data.rgb(0xFF6B35) if hot else Data.rgb(0xC44A79), 40, maxi(120, floor_y))
	if hot:
		D.blend_rect(ci, 0, 0, Data.WIDTH, Data.HEIGHT, Data.rgb(0xFF3A22), 10 + int((sin(time * 5.0) + 1.0) * 5.0))


static func draw_zone_background(ci: CanvasItem, zone: int, cam_x: int, cam_y: int, time: float, boss_active: bool, boss_phase: int) -> void:
	match zone:
		Data.Zone.GATEHOUSE: draw_gatehouse_background(ci, cam_x, cam_y, time)
		Data.Zone.CATACOMBS: draw_catacombs_background(ci, cam_x, cam_y, time)
		Data.Zone.RAMPARTS: draw_ramparts_background(ci, cam_x, cam_y, time)
		Data.Zone.RELIQUARY: draw_reliquary_background(ci, cam_x, cam_y, time)
		Data.Zone.APPROACH: draw_approach_background(ci, cam_x, cam_y, time)
		Data.Zone.THRONE: draw_throne_background(ci, cam_x, cam_y, time, boss_active, boss_phase)


# MARK: Title backdrop

static func draw_title_backdrop(ci: CanvasItem, time: float) -> void:
	D.fill_vertical_stops(ci, [[0.00, Data.rgb(0x080713)], [0.24, Data.rgb(0x15112C)], [0.46, Data.rgb(0x2E1B43)], [0.64, Data.rgb(0x5C284D)], [0.77, Data.rgb(0xA2424C)], [0.87, Data.rgb(0x4A2140)], [1.0, Data.rgb(0x160D22)]])
	draw_stars(ci, 0, time, 95, 3, 4, 165, Data.rgb(0xCFC8EA))
	var mx := 356
	var my := 74
	var mr := 32
	D.glow(ci, mx, my, mr * 3 + 24, Data.rgb(0xFF8A4A), 34)
	D.ring(ci, mx, my, mr + 10, Data.with_alpha(Data.rgb(0xFFC67A), 100))
	for deg in range(200, 331, 5):
		var rad: float = float(deg) * PI / 180.0
		D.px(ci, mx + roundi(cos(rad) * float(mr + 12)), my + roundi(sin(rad) * float(mr + 12)), Data.rgb(0xFFE0A8))
	draw_moon(ci, mx, my, mr, Data.rgb(0xFFD48A), Data.rgb(0xFFF4D2), Data.rgb(0xD98358), Data.rgb(0xFF8A4A), 30)
	D.blend_circle(ci, mx + 13, my - 6, 24, Data.rgb(0x1D1238), 140)
	draw_cloud_bands(ci, 120, time, 88, Data.rgb(0xE58B6A), Data.rgb(0x7B4B7E), 8)
	# Distant ridge.
	var ridge := PackedVector2Array()
	for sx in range(0, Data.WIDTH + 1, 2):
		var wx: float = float(sx)
		var h: float = 34.0 + 16.0 * sin(wx * 0.022 + 0.6) + 8.0 * sin(wx * 0.057 + 1.9) + 4.0 * sin(wx * 0.11)
		ridge.append(Vector2(sx, 214.0 - h))
	ridge.append(Vector2(Data.WIDTH, 270))
	ridge.append(Vector2(0, 270))
	ci.draw_colored_polygon(ridge, Data.rgb(0x221437))
	var crags: Array = [[220, 198, 46], [268, 190, 60], [320, 200, 120], [430, 196, 50]]
	for cr in crags:
		D.rect(ci, cr[0], cr[1], cr[2], 270 - cr[1], Data.rgb(0x1A0F2B))
	D.rect(ci, 250, 196, 220, 30, Data.rgb(0x1A0F2B))
	for x in range(250, 470, 8):
		D.rect(ci, x, 191, 5, 6, Data.rgb(0x1A0F2B))
	draw_tower(ci, 252, 200, 24, 58, Data.rgb(0x180E29), Data.rgb(0x2B1A43), Data.rgb(0xFFB45C), true, 1)
	draw_tower(ci, 300, 200, 30, 96, Data.rgb(0x160D27), Data.rgb(0x2B1A43), Data.rgb(0xFFB45C), true, 2)
	draw_tower(ci, 348, 200, 22, 68, Data.rgb(0x180E29), Data.rgb(0x2B1A43), Data.rgb(0xFFB45C), true, 3)
	draw_tower(ci, 386, 200, 34, 118, Data.rgb(0x140C24), Data.rgb(0x2B1A43), Data.rgb(0xFFB45C), true, 4)
	draw_tower(ci, 432, 200, 22, 56, Data.rgb(0x180E29), Data.rgb(0x2B1A43), Data.rgb(0xFFB45C), true, 5)
	D.rect(ci, 402, 70, 8, 76, Data.rgb(0x140C24))
	for row in range(36):
		var ww: int = maxi(1, roundi(10.0 * float(36 - row) / 36.0))
		D.rect(ci, 406 - int(ww / 2.0), 70 - row, ww, 1, Data.rgb(0x140C24))
	D.rect(ci, 405, 28, 2, 8, Data.rgb(0xC98A4A))
	D.px(ci, 406, 28, Data.rgb(0xFFE0A8))
	D.rect(ci, 276, 190, 110, 5, Data.rgb(0x160C26))
	for wx in [262, 270, 312, 326, 360, 398, 416, 444]:
		D.rect(ci, wx, 162 + (wx % 13), 2, 3, Data.rgb(0xFFB45C))
		D.blend_rect(ci, wx - 2, 160 + (wx % 13), 6, 7, Data.rgb(0xFFB45C), 20)
	draw_ruin_arch(ci, 418, 252, 66, 86, 9, Data.rgb(0x120A1E), Data.rgb(0x231633))
	# Foreground hill silhouette.
	var fg := PackedVector2Array()
	for sx in range(0, Data.WIDTH + 1, 2):
		var wx2: float = float(sx)
		var y: float
		if wx2 < 180.0:
			y = 226.0 - roundi(7.0 * sin(wx2 * 0.035 + 0.5) + wx2 * 0.03)
		else:
			var t: float = (wx2 - 180.0) / 300.0
			y = 232.0 + roundi(t * 48.0 + 4.0 * sin(wx2 * 0.05))
		if y < 269.0:
			fg.append(Vector2(sx, y))
	fg.append(Vector2(Data.WIDTH, 270))
	fg.append(Vector2(0, 270))
	ci.draw_colored_polygon(fg, Data.rgb(0x0C0816))
	for sx in range(0, Data.WIDTH, 2):
		var wx3: float = float(sx)
		var yy: int
		if wx3 < 180.0:
			yy = 226 - roundi(7.0 * sin(wx3 * 0.035 + 0.5) + wx3 * 0.03)
		else:
			var t2: float = (wx3 - 180.0) / 300.0
			yy = 232 + roundi(t2 * 48.0 + 4.0 * sin(wx3 * 0.05))
		D.px(ci, sx, yy, Data.rgb(0x2B1B3E))
		if sx % 7 == 0:
			var gh: int = 2 + int(Data.hash2(sx, 7) % 4)
			D.v_line(ci, sx, yy - gh, gh, Data.rgb(0x1B112B))
			D.px(ci, sx + 1, yy - gh, Data.rgb(0x3A2850))
	var swx := 273
	var swy := 253
	D.rect(ci, swx - 1, swy - 26, 3, 24, Data.rgb(0x0C0816))
	D.rect(ci, swx, swy - 24, 1, 20, Data.rgb(0x4A4360))
	D.rect(ci, swx - 5, swy - 20, 11, 2, Data.rgb(0x0C0816))
	D.rect(ci, swx - 4, swy - 20, 8, 1, Data.rgb(0x6A5A54))
	D.px(ci, swx, swy - 26, Data.rgb(0xFFB86A))
	for i in range(5):
		var drift: int = roundi(sin(time * 0.45 + float(i) * 1.2) * 20.0)
		D.blend_rect(ci, -20 + drift, 216 + i * 9, 300, 3, Data.rgb(0xE08A7A), 12)
		D.blend_rect(ci, 210 - drift, 222 + i * 8, 300, 3, Data.rgb(0xA26A9A), 10)
	draw_embers(ci, 0, time, 40, 101, Data.rgb(0xFFE0A0), Data.rgb(0xFF8A4A), 50, 260)

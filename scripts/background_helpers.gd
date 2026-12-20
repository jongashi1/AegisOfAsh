extends RefCounted
# Shared procedural drawing helpers for the per-level background painters.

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

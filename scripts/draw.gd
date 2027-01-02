extends RefCounted
# Shared pixel drawing helpers: primitives, glows, flames, torches, icons and relics.

const Data = preload("res://scripts/data.gd")
const Assets = preload("res://scripts/assets.gd")


static func rect(ci: CanvasItem, x: int, y: int, w: int, h: int, c: Color) -> void:
	if w <= 0 or h <= 0:
		return
	ci.draw_rect(Rect2(x, y, w, h), c)


static func blend_rect(ci: CanvasItem, x: int, y: int, w: int, h: int, c: Color, a: int) -> void:
	if w <= 0 or h <= 0 or a <= 0:
		return
	ci.draw_rect(Rect2(x, y, w, h), Color(c.r, c.g, c.b, float(a) / 255.0))


static func px(ci: CanvasItem, x: int, y: int, c: Color) -> void:
	ci.draw_rect(Rect2(x, y, 1, 1), c)


static func blend_px(ci: CanvasItem, x: int, y: int, c: Color, a: int) -> void:
	if a <= 0:
		return
	ci.draw_rect(Rect2(x, y, 1, 1), Color(c.r, c.g, c.b, float(a) / 255.0))


static func h_line(ci: CanvasItem, x: int, y: int, w: int, c: Color) -> void:
	ci.draw_rect(Rect2(x, y, w, 1), c)


static func v_line(ci: CanvasItem, x: int, y: int, h: int, c: Color) -> void:
	ci.draw_rect(Rect2(x, y, 1, h), c)


static func blend_h_line(ci: CanvasItem, x: int, y: int, w: int, c: Color, a: int) -> void:
	ci.draw_rect(Rect2(x, y, w, 1), Color(c.r, c.g, c.b, float(a) / 255.0))


static func gradient_rect(ci: CanvasItem, x: int, y: int, w: int, h: int, top: Color, bottom: Color) -> void:
	if h <= 0 or w <= 0:
		return
	var pts := PackedVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)])
	ci.draw_polygon(pts, PackedColorArray([top, top, bottom, bottom]))


static func fill_vertical_stops(ci: CanvasItem, stops: Array) -> void:
	if stops.size() < 2:
		return
	var H := float(Data.HEIGHT)
	for i in range(stops.size() - 1):
		var t0: float = stops[i][0]
		var c0: Color = stops[i][1]
		var t1: float = stops[i + 1][0]
		var c1: Color = stops[i + 1][1]
		var y0: float = t0 * H
		var y1: float = t1 * H
		if y0 < 0.0:
			var f: float = clampf((0.0 - y0) / maxf(0.0001, y1 - y0), 0.0, 1.0)
			c0 = c0.lerp(c1, f)
			y0 = 0.0
		if y1 > H:
			var f2: float = clampf((H - y0) / maxf(0.0001, y1 - y0), 0.0, 1.0)
			c1 = c0.lerp(c1, f2)
			y1 = H
		if y1 <= y0:
			continue
		var pts := PackedVector2Array([Vector2(0, y0), Vector2(Data.WIDTH, y0), Vector2(Data.WIDTH, y1), Vector2(0, y1)])
		ci.draw_polygon(pts, PackedColorArray([c0, c0, c1, c1]))


static func line(ci: CanvasItem, x0: int, y0: int, x1: int, y1: int, c: Color) -> void:
	var x: int = x0
	var y: int = y0
	var dx: int = absi(x1 - x0)
	var sx: int = 1 if x0 < x1 else -1
	var dy: int = -absi(y1 - y0)
	var sy: int = 1 if y0 < y1 else -1
	var err: int = dx + dy
	while true:
		ci.draw_rect(Rect2(x, y, 1, 1), c)
		if x == x1 and y == y1:
			break
		var e2: int = 2 * err
		if e2 >= dy:
			err += dy
			x += sx
		if e2 <= dx:
			err += dx
			y += sy


static func circle(ci: CanvasItem, cx: int, cy: int, r: int, c: Color) -> void:
	if r <= 0:
		ci.draw_rect(Rect2(cx, cy, 1, 1), c)
		return
	var rr: int = r * r + r
	for dy in range(-r, r + 1):
		var span: int = int(sqrt(float(maxi(0, rr - dy * dy))))
		ci.draw_rect(Rect2(cx - span, cy + dy, span * 2 + 1, 1), c)


static func blend_circle(ci: CanvasItem, cx: int, cy: int, r: int, c: Color, alpha: int) -> void:
	if r <= 0 or alpha <= 0:
		return
	var col := Color(c.r, c.g, c.b, float(alpha) / 255.0)
	var rr: int = r * r + r
	for dy in range(-r, r + 1):
		var span: int = int(sqrt(float(maxi(0, rr - dy * dy))))
		ci.draw_rect(Rect2(cx - span, cy + dy, span * 2 + 1, 1), col)


static func ring(ci: CanvasItem, cx: int, cy: int, r: int, c: Color) -> void:
	if r <= 0:
		return
	var x: int = r
	var y: int = 0
	var err: int = 1 - r
	while x >= y:
		ci.draw_rect(Rect2(cx + x, cy + y, 1, 1), c)
		ci.draw_rect(Rect2(cx + y, cy + x, 1, 1), c)
		ci.draw_rect(Rect2(cx - y, cy + x, 1, 1), c)
		ci.draw_rect(Rect2(cx - x, cy + y, 1, 1), c)
		ci.draw_rect(Rect2(cx - x, cy - y, 1, 1), c)
		ci.draw_rect(Rect2(cx - y, cy - x, 1, 1), c)
		ci.draw_rect(Rect2(cx + y, cy - x, 1, 1), c)
		ci.draw_rect(Rect2(cx + x, cy - y, 1, 1), c)
		y += 1
		if err < 0:
			err += 2 * y + 1
		else:
			x -= 1
			err += 2 * (y - x) + 1


static func blend_ring(ci: CanvasItem, cx: int, cy: int, r: int, c: Color, alpha: int) -> void:
	if r <= 0 or alpha <= 0:
		return
	var col := Color(c.r, c.g, c.b, float(alpha) / 255.0)
	var x: int = r
	var y: int = 0
	var err: int = 1 - r
	while x >= y:
		ci.draw_rect(Rect2(cx + x, cy + y, 1, 1), col)
		ci.draw_rect(Rect2(cx + y, cy + x, 1, 1), col)
		ci.draw_rect(Rect2(cx - y, cy + x, 1, 1), col)
		ci.draw_rect(Rect2(cx - x, cy + y, 1, 1), col)
		ci.draw_rect(Rect2(cx - x, cy - y, 1, 1), col)
		ci.draw_rect(Rect2(cx - y, cy - x, 1, 1), col)
		ci.draw_rect(Rect2(cx + y, cy - x, 1, 1), col)
		ci.draw_rect(Rect2(cx + x, cy - y, 1, 1), col)
		y += 1
		if err < 0:
			err += 2 * y + 1
		else:
			x -= 1
			err += 2 * (y - x) + 1


static func world_shadow(ci: CanvasItem, cx: int, y: int, width: int, alpha: int = 86) -> void:
	blend_rect(ci, cx - width / 2, y - 1, width, 2, Data.rgb(0x05030A), alpha)
	blend_rect(ci, cx - width / 2 + 2, y - 2, width - 4, 1, Data.rgb(0x05030A), int(float(alpha) * 0.6))


static func glow(ci: CanvasItem, cx: int, cy: int, radius: int, color: Color, strength: int) -> void:
	blend_circle(ci, cx, cy, radius, color, int(float(strength) * 0.35))
	blend_circle(ci, cx, cy, int(float(radius) * 0.66), color, int(float(strength) * 0.55))
	blend_circle(ci, cx, cy, int(float(radius) * 0.38), color, strength)


static func flame_flicker_should_draw(seed_value: float, dy: int, time: float) -> bool:
	if dy < 6:
		return true
	var n: float = sin(time * 23.0 + seed_value * 3.1 + float(dy)) + sin(time * 13.7 + seed_value)
	return n > -0.9


static func draw_flame(ci: CanvasItem, cx: int, base_y: int, time: float, seed_value: float, outer: Color, core: Color, with_glow: bool = true, glow_color = null, scale: int = 1) -> void:
	if with_glow:
		var gc: Color = outer if glow_color == null else glow_color
		glow(ci, cx, base_y - 5 * scale, 16 * scale, gc, 30)
	var t: float = time * 11.0 + seed_value
	var sway: int = roundi(sin(t) * 1.4)
	var flick: int = roundi(sin(t * 1.9 + 0.7) * 1.0)
	var outer_rows: Array = [
		[0, 6, int(sway / 2.0)], [1, 8, 0], [2, 8, 0], [3, 6, int(sway / 2.0)], [4, 6, int(sway / 2.0)],
		[5, 4, sway], [6, 4, sway], [7, 2, sway + flick], [8, 2, sway + flick]
	]
	for r in outer_rows:
		var dw: int = r[1]
		if dw <= 0:
			continue
		var rx: int = cx + (r[2] - int(dw / 2.0)) * scale
		var ry: int = base_y - (r[0] + 1) * scale
		if flame_flicker_should_draw(seed_value, r[0], time):
			ci.draw_rect(Rect2(rx, ry, dw * scale, scale), outer)
	var core_rows: Array = [[0, 4, 0], [1, 4, 0], [2, 4, 0], [3, 2, int(sway / 2.0)], [4, 2, int(sway / 2.0)], [5, 2, sway + int(flick / 2.0)]]
	for r in core_rows:
		var dw2: int = r[1]
		var px2: int = cx + (r[2] - int(dw2 / 2.0)) * scale
		var py2: int = base_y - (r[0] + 1) * scale
		ci.draw_rect(Rect2(px2, py2, dw2 * scale, scale), core)
	ci.draw_rect(Rect2(cx + (sway - 1) * scale, base_y - 3 * scale, maxi(1, int(scale / 2.0)), maxi(1, int(scale / 2.0))), Data.rgb(0xFFFFFF))
	var rise: int = int(fmod(time * 18.0 + seed_value * 7.0, 22.0))
	if rise < 8:
		blend_px(ci, cx + int(sin(t * 2.2) * 3.0) * scale, base_y - (10 + rise) * scale, outer, 180 - rise * 20)


static func draw_torch(ci: CanvasItem, world_x: float, world_y: float, cam: Vector2, theme: Dictionary, time: float, seed_value: float) -> void:
	var x: int = roundi(world_x - cam.x)
	var y: int = roundi(world_y - cam.y)
	rect(ci, x - 7, y - 13, 15, 26, Data.rgb(0x0D0B17))
	rect(ci, x - 6, y - 12, 13, 24, Data.rgb(0x1B1830))
	v_line(ci, x - 6, y - 12, 24, Data.rgb(0x2D2848))
	v_line(ci, x + 6, y - 12, 24, Data.rgb(0x0C0A16))
	h_line(ci, x - 6, y - 12, 13, Data.rgb(0x383056))
	h_line(ci, x - 6, y + 11, 13, Data.rgb(0x0A0813))
	blend_h_line(ci, x - 6, y - 3, 13, Data.rgb(0x3B3458), 140)
	blend_h_line(ci, x - 6, y + 5, 13, Data.rgb(0x0B0916), 140)
	px(ci, x - 4, y - 8, Data.rgb(0x4A4068))
	px(ci, x + 3, y + 2, Data.rgb(0x4A4068))
	rect(ci, x - 1, y - 1, 2, 7, Data.rgb(0x17121F))
	rect(ci, x - 4, y - 5, 8, 4, Data.rgb(0x2A2233))
	rect(ci, x - 5, y - 6, 10, 2, Data.rgb(0x4B3E55))
	h_line(ci, x - 4, y - 6, 8, Data.rgb(0x77647D))
	draw_flame(ci, x, y - 6, time, seed_value, theme.flame_outer, theme.flame_core, true, theme.glow, 1)


# MARK: Hearts & icons

const HEART_ROWS := [".XX...XX.", "XXXX.XXXX", "XXXXXXXXX", "XXXXXXXXX", ".XXXXXXX.", "..XXXXX..", "...XXX...", "....X...."]


static func draw_heart(ci: CanvasItem, x: int, y: int, fill: float, pulse: bool = false, capacity: float = 1.0) -> void:
	# fill is in hearts: 1.0 = full, 0.5 = left half filled, 0.0 = empty.
	# A 0.5 capacity slot (from fractional max health) draws only its left half.
	var half_slot: bool = capacity < 0.999
	var full_c: Color = Data.rgb(0xFF8A72) if pulse else Data.rgb(0xEA4E55)
	var outline: Color = Data.rgb(0x120B19)
	for ry in range(8):
		var row: String = HEART_ROWS[ry]
		for rx in range(9):
			if row[rx] != "X":
				continue
			if half_slot and rx >= 5:
				continue
			var lit: bool = fill >= 1.0 or (fill >= 0.5 and rx <= 3)
			var c: Color
			if lit:
				c = full_c
				if ry == 0 or (rx <= 1 and ry <= 2):
					c = Data.rgb(0xFFC2A6)
				if ry >= 5 or rx >= 7:
					c = Data.rgb(0xA82C42)
			else:
				c = Data.rgb(0x2A1C32)
				if ry == 0 or (rx <= 1 and ry <= 2):
					c = outline
				if ry >= 5 or rx >= 7:
					c = Data.rgb(0x1E1326)
			ci.draw_rect(Rect2(x + rx, y + ry, 1, 1), c)
	px(ci, x + 3, y + 7, outline)
	px(ci, x + 5, y + 7, outline)
	if fill >= 1.0:
		px(ci, x + 2, y + 1, Data.rgb(0xFFF0DC))
		px(ci, x + 1, y + 2, Data.rgb(0xFFF0DC))


const ICON_SWORD := ["....XXX..", "...XXXXX.", "..XXXXXX.", ".XXXXXX..", ".XXXXX...", "..XXX....", ".GXXX....", "GGXGG....", ".GGG.....", "..G.G...."]
const ICON_SHIELD := [".XXXXXXX.", "XXXXXXXXX", "XX.XXX.XX", "XX.XXX.XX", "XXXXXXXXX", ".XXXXXXX.", ".XXXXXXX.", "..XXXXX..", "...XXX...", "....X...."]
const ICON_MOTE := ["...X...", "..XXX..", ".XXXXX.", ".XXOXX.", "..XXX..", "...X..."]


static func draw_sword_icon(ci: CanvasItem, x: int, y: int, upgraded: bool) -> void:
	var blade: Color = Data.rgb(0xFFC56A) if upgraded else Data.rgb(0xA7B6CB)
	var blade_hi: Color = Data.rgb(0xFFF2C4) if upgraded else Data.rgb(0xE9F2F5)
	var blade_dark: Color = Data.rgb(0xC46A2E) if upgraded else Data.rgb(0x66768F)
	var guard_color: Color = Data.rgb(0xFFE08A) if upgraded else Data.rgb(0x9A7A55)
	var grip: Color = Data.rgb(0x4A3442)
	for ry in range(10):
		var row: String = ICON_SWORD[ry]
		for rx in range(9):
			var ch: String = row[rx]
			if ch == ".":
				continue
			if ch == "X":
				var c: Color = blade
				if rx >= 3 and rx <= 5 and ry <= 2:
					c = blade_hi
				if rx <= 2 or ry >= 4:
					c = blade_dark
				px(ci, x + rx, y + ry, c)
			elif ch == "G":
				px(ci, x + rx, y + ry, guard_color if ry >= 6 else grip)
	if upgraded:
		px(ci, x + 8, y, Data.rgb(0xFFFFFF))
		px(ci, x + 9, y, Data.rgb(0xFFE9A8))
		px(ci, x + 2, y - 1, Data.rgb(0xFFE9A8))


static func draw_shield_icon(ci: CanvasItem, x: int, y: int, upgraded: bool) -> void:
	var rim: Color = Data.rgb(0xFFE08A) if upgraded else Data.rgb(0x7F97B8)
	var rim_dark: Color = Data.rgb(0xB8772E) if upgraded else Data.rgb(0x4E6482)
	var face: Color = Data.rgb(0xFFF1C6) if upgraded else Data.rgb(0x4E6482)
	var face_dark: Color = Data.rgb(0xE5B252) if upgraded else Data.rgb(0x3A4D68)
	var gem: Color = Data.rgb(0x7CFFF0) if upgraded else Data.rgb(0x9DAFC8)
	for ry in range(10):
		var row: String = ICON_SHIELD[ry]
		for rx in range(9):
			if row[rx] != "X":
				continue
			var edge: bool = rx == 0 or rx == 8 or ry == 0 or ry >= 7
			var c: Color
			if ry == 0 and rx >= 2 and rx <= 6:
				c = rim_dark
			elif edge:
				c = rim
			else:
				c = face
			if ry >= 5:
				c = rim_dark
			if not edge and ry >= 3 and ry <= 5 and rx >= 3 and rx <= 5:
				c = face_dark
			px(ci, x + rx, y + ry, c)
	rect(ci, x + 4, y + 3, 2, 3, gem)
	px(ci, x + 4, y + 3, Data.rgb(0xFFFFFF))
	if upgraded:
		px(ci, x + 1, y + 2, Data.rgb(0xFFFFFF))
		px(ci, x + 2, y + 1, Data.rgb(0xFFF8DA))
		px(ci, x + 8, y + 1, Data.rgb(0x8DF4FF))


static func draw_mote_icon(ci: CanvasItem, x: int, y: int, color: Color) -> void:
	for ry in range(6):
		var row: String = ICON_MOTE[ry]
		for rx in range(7):
			var ch: String = row[rx]
			if ch == ".":
				continue
			px(ci, x + rx, y + ry, Data.rgb(0xFFFFFF) if ch == "O" else color)


# MARK: Shrines, motes and relics

static func draw_shrine(ci: CanvasItem, screen_x: int, floor_screen_y: int, time: float, active: bool, theme: Dictionary) -> void:
	var base: int = floor_screen_y
	rect(ci, screen_x - 8, base - 5, 16, 5, Data.rgb(0x1C1728))
	rect(ci, screen_x - 7, base - 5, 14, 3, Data.rgb(0x3B344F))
	rect(ci, screen_x - 6, base - 5, 12, 1, Data.rgb(0x6A6084))
	rect(ci, screen_x - 5, base - 8, 10, 3, Data.rgb(0x2A2339))
	rect(ci, screen_x - 4, base - 8, 8, 1, Data.rgb(0x574C6C))
	rect(ci, screen_x - 5, base - 10, 10, 2, Data.rgb(0x463B5A))
	rect(ci, screen_x - 4, base - 11, 8, 1, Data.rgb(0x776789))
	rect(ci, screen_x - 3, base - 10, 6, 1, Data.rgb(0x9FF6F0) if active else Data.rgb(0xE0A65A))
	var outer: Color = Data.rgb(0x5FE6DF) if active else theme.flame_outer
	var core: Color = Data.rgb(0xEAFFFC) if active else theme.flame_core
	draw_flame(ci, screen_x, base - 10, time, 1.7 if active else 4.2, outer, core, true, Data.rgb(0x6FF5EC) if active else theme.glow, 1)
	if active:
		var pulse: int = int(time * 3.0) % 2
		px(ci, screen_x - 8, base - 12 + pulse, Data.rgb(0x9FF6F0))
		px(ci, screen_x + 8, base - 12 + pulse, Data.rgb(0x9FF6F0))
		px(ci, screen_x - 9, base - 8 - pulse, Data.rgb(0x5FE6DF))
		px(ci, screen_x + 9, base - 8 - pulse, Data.rgb(0x5FE6DF))


static func draw_spark_icon(ci: CanvasItem, x: int, y: int) -> void:
	var art := [
		"...O...",
		"..YYY..",
		".YYBYY.",
		"OYYBBBYO",
		".YYBYY.",
		"..YYY..",
		"...O...",
	]
	var palette := {
		"O": Data.rgb(0xFF7E00),
		"Y": Data.rgb(0xFFC20E),
		"B": Data.rgb(0xFFF200),
	}
	for ry in range(art.size()):
		var row: String = art[ry]
		for rx in range(row.length()):
			var ch: String = row[rx]
			if palette.has(ch):
				px(ci, x + rx, y + ry, palette[ch])


static func draw_strawlmet_icon(ci: CanvasItem, x: int, y: int) -> void:
	var art := [
		"..........YYYYY..........",
		"........YYYYYYYYY........",
		".......YYYYYYYYYYY.......",
		"......YYYYYYYYYYYYY......",
		".....YYYYYYYYYYYYYYY.....",
		".....YYYYYYYYYYYYYYY.....",
		"....YYYYYYYYYYYYYYYYY....",
		"....RRRRRRRRRRRRRRRRR....",
		"....RRRRRRRRRRRRRRRRR....",
		"YYYYYYYYYYYYYYYYYYYYYYYYY",
		"YYYYYYYYYYYYYYYYYYYYYYYYY",
	]
	var palette := {
		"Y": Data.rgb(0xFFC20E),
		"R": Data.rgb(0xED1C24),
	}
	for ry in range(art.size()):
		var row: String = art[ry]
		for rx in range(row.length()):
			var ch: String = row[rx]
			if palette.has(ch):
				px(ci, x + rx, y + ry, palette[ch])


static func draw_flames_icon(ci: CanvasItem, x: int, y: int, alpha: float = 1.0) -> void:
	var art := [
		"....A.....",
		".....A....",
		"....ABA...",
		"...ABBA...",
		"..ABBA....",
		".ABBBA..A.",
		"ABBCBBAABA",
		"ABCCCBBBBA",
		"ABCCCCBCBA",
		"ABBCCCCCBA",
		".ABCDEDBA.",
		"..ADEEDA..",
		"...AAAA...",
	]
	var palette := {
		"A": Data.rgb(0xED1C24, int(255.0 * alpha)),
		"B": Data.rgb(0xFF7E00, int(255.0 * alpha)),
		"C": Data.rgb(0xFFC20E, int(255.0 * alpha)),
		"D": Data.rgb(0xFFF200, int(255.0 * alpha)),
		"E": Data.rgb(0xFFFFFF, int(255.0 * alpha)),
	}
	for ry in range(art.size()):
		var row: String = art[ry]
		for rx in range(row.length()):
			var ch: String = row[rx]
			if palette.has(ch):
				px(ci, x + rx, y + ry, palette[ch])


static func draw_mote(ci: CanvasItem, screen_x: int, screen_y: int, time: float, seed_value: float) -> void:
	var bob: int = roundi(sin(time * 3.0 + seed_value) * 2.0)
	var y: int = screen_y + bob
	glow(ci, screen_x, y, 10, Data.rgb(0xFFB04A), 42)
	var sway: int = roundi(sin(time * 5.0 + seed_value) * 1.0)
	rect(ci, screen_x - 2, y - 1, 4, 4, Data.rgb(0xFF9A3C))
	rect(ci, screen_x - 1, y - 4, 2, 3, Data.rgb(0xFFB84D))
	px(ci, screen_x + sway, y - 5, Data.rgb(0xFFD36A))
	px(ci, screen_x, y - 1, Data.rgb(0xFFF3C4))
	px(ci, screen_x, y, Data.rgb(0xFFFFFF))
	px(ci, screen_x, y + 1, Data.rgb(0xFFD36A))
	var a: float = time * 4.4 + seed_value
	var ox: int = roundi(cos(a) * 7.0)
	var oy: int = roundi(sin(a * 1.3) * 4.0)
	px(ci, screen_x + ox, y + oy, Data.rgb(0xFFF6D0))


static func ember_plate_texture() -> Texture2D:
	return Assets.ember_plate_texture()


static func iron_mail_texture() -> Texture2D:
	return Assets.iron_mail_texture()


static func aegis_core_texture() -> Texture2D:
	return Assets.aegis_core_texture()


static func emberbrand_texture() -> Texture2D:
	return Assets.emberbrand_texture()


static func draw_world_item(ci: CanvasItem, kind: int, screen_x: int, screen_y: int, time: float) -> void:
	if kind == Data.ItemKind.MOTE:
		draw_mote(ci, screen_x, screen_y, time, 0.9)
		return
	if kind == Data.ItemKind.SPARK:
		var spark_bob: int = roundi(sin(time * 3.0) * 2.0)
		var spark_y: int = screen_y + spark_bob
		glow(ci, screen_x, spark_y, 16, Data.rgb(0xFFC928), 40)
		var spark_tex: Texture2D = Assets.spark_texture()
		if spark_tex != null:
			ci.draw_texture_rect(spark_tex, Rect2(screen_x - 3 - 54, spark_y - 3 - 33, 100, 100), false, Color(1, 1, 1, 1))
		else:
			draw_spark_icon(ci, screen_x - 3, spark_y - 3)
		for k in range(3):
			var a: float = time * 3.2 + float(k) * 2.1
			var sx: int = screen_x + roundi(cos(a) * 11.0)
			var sy: int = spark_y + roundi(sin(a * 1.5) * 5.0)
			px(ci, sx, sy, Data.rgb(0xFFF3C4) if k % 2 == 0 else Data.rgb(0xFFD36A))
		return
	var ped_y: int = screen_y + 14
	rect(ci, screen_x - 9, ped_y, 18, 4, Data.rgb(0x17121F))
	rect(ci, screen_x - 8, ped_y, 16, 3, Data.rgb(0x393049))
	rect(ci, screen_x - 7, ped_y, 14, 1, Data.rgb(0x6D5C84))
	rect(ci, screen_x - 5, ped_y + 4, 10, 2, Data.rgb(0x241D30))
	rect(ci, screen_x - 4, ped_y + 4, 8, 1, Data.rgb(0x473B5A))
	var bob: int = roundi(sin(time * 2.6) * 2.0)
	var cy: int = screen_y + bob
	if kind == Data.ItemKind.SWORD:
		glow(ci, screen_x, cy, 26, Data.rgb(0xFF8A2E), 44)
		var sword_tex: Texture2D = emberbrand_texture()
		if sword_tex != null:
			# Visible 16x20 icon at (39, 34) inside the supplied 100x100 art.
			ci.draw_texture_rect(sword_tex, Rect2(screen_x - 8 - 39, cy - 10 - 34, 100, 100), false, Color(1, 1, 1, 1))
		else:
			rect(ci, screen_x - 5, cy - 3, 10, 6, Data.rgb(0x8A3A20))
			rect(ci, screen_x - 4, cy - 5, 8, 10, Data.rgb(0xD9652B))
			rect(ci, screen_x - 3, cy - 4, 6, 8, Data.rgb(0xFF9B3D))
			rect(ci, screen_x - 2, cy - 3, 3, 4, Data.rgb(0xFFD36A))
			rect(ci, screen_x - 1, cy - 2, 2, 3, Data.rgb(0xFFF8DC))
			rect(ci, screen_x - 6, cy - 1, 1, 3, Data.rgb(0xFFB347))
			rect(ci, screen_x + 5, cy - 2, 1, 4, Data.rgb(0xB54A22))
			px(ci, screen_x + 1, cy + 2, Data.rgb(0xFFE9A8))
		for k in range(3):
			var a: float = time * 2.4 + float(k) * 2.1
			var sx: int = screen_x + roundi(cos(a) * 14.0)
			var sy: int = cy + roundi(sin(a * 1.4) * 6.0) - 2
			blend_px(ci, sx, sy, Data.rgb(0xFFE9A8), 220)
	elif kind == Data.ItemKind.ARMOR_STRAWLET:
		glow(ci, screen_x, cy, 26, Data.rgb(0xFFC20E), 44)
		var strawl_tex: Texture2D = Assets.strawlmet_texture()
		if strawl_tex != null:
			# Visible 25x11 hat at (30, 25) inside the supplied 100x100 art.
			ci.draw_texture_rect(strawl_tex, Rect2(screen_x - 12 - 30, cy - 5 - 25, 100, 100), false, Color(1, 1, 1, 1))
		else:
			draw_strawlmet_icon(ci, screen_x - 12, cy - 5)
		for k in range(3):
			var a_straw: float = time * 2.2 + float(k) * 2.1
			var sx_straw: int = screen_x + roundi(cos(a_straw) * 14.0)
			var sy_straw: int = cy + roundi(sin(a_straw * 1.4) * 6.0) - 2
			blend_px(ci, sx_straw, sy_straw, Data.rgb(0xFFE45C), 220)
	elif kind == Data.ItemKind.SHIELD:
		glow(ci, screen_x, cy, 28, Data.rgb(0x62E8F0), 44)
		var shield_tex: Texture2D = aegis_core_texture()
		if shield_tex != null:
			# Visible 13x12 icon at (50, 46) inside the supplied 100x100 art,
			# centered on the relic's bobbing pickup point.
			ci.draw_texture_rect(shield_tex, Rect2(screen_x - 6 - 50, cy - 6 - 46, 100, 100), false, Color(1, 1, 1, 1))
		else:
			var row_widths: Array = [12, 14, 14, 14, 14, 12, 12, 10, 8, 8, 6, 4, 2]
			for i in range(13):
				var w: int = row_widths[i]
				var ry: int = cy - 7 + i
				var start: int = screen_x - int(w / 2.0)
				var c: Color
				if i == 0 or i >= 10:
					c = Data.rgb(0xFFE08A)
				elif i == 1 or i == 3:
					c = Data.rgb(0xFFF3C4)
				elif i == 2 or i == 4:
					c = Data.rgb(0xE7B04E)
				elif i >= 7:
					c = Data.rgb(0xC58A3D)
				else:
					c = Data.rgb(0xFFF3C4)
				rect(ci, start, ry, w, 1, c)
			rect(ci, screen_x - 2, cy - 4, 5, 6, Data.rgb(0x2FA8B5))
			rect(ci, screen_x - 1, cy - 3, 3, 4, Data.rgb(0x7CFFF0))
			px(ci, screen_x, cy - 2, Data.rgb(0xFFFFFF))
			px(ci, screen_x + 1, cy - 1, Data.rgb(0xD6FFFB))
		for k in range(4):
			var a2: float = time * 1.7 + float(k) * 1.57
			var sx2: int = screen_x + roundi(cos(a2) * 16.0)
			var sy2: int = cy + roundi(sin(a2 * 1.6) * 8.0) - 1
			px(ci, sx2, sy2, Data.rgb(0xFFFFFF) if k % 2 == 0 else Data.rgb(0x8DF4FF))
	else:
		var is_plate: bool = kind == Data.ItemKind.ARMOR_PLATE
		var main_c: Color = Data.rgb(0xD9824A) if is_plate else Data.rgb(0x8FA0B8)
		var hi_c: Color = Data.rgb(0xFFE0A0) if is_plate else Data.rgb(0xD8E4F0)
		var dark_c: Color = Data.rgb(0x8A3F34) if is_plate else Data.rgb(0x566680)
		var trim_c: Color = Data.rgb(0xFFC56A) if is_plate else Data.rgb(0xC9A45C)
		var glow_c: Color = Data.rgb(0xFF8A3C) if is_plate else Data.rgb(0x7FB6E8)
		glow(ci, screen_x, cy, 26, glow_c, 44)
		if is_plate:
			var plate_tex: Texture2D = ember_plate_texture()
			if plate_tex != null:
				# Visible 15x18 icon at (36, 35) inside the supplied 100x100 art,
				# centered on the relic's bobbing pickup point.
				ci.draw_texture_rect(plate_tex, Rect2(screen_x - 7 - 36, cy - 9 - 35, 100, 100), false, Color(1, 1, 1, 1))
				return
		else:
			var mail_tex: Texture2D = iron_mail_texture()
			if mail_tex != null:
				# Visible 15x15 icon at (47, 35) inside the supplied 100x100 art,
				# centered on the relic's bobbing pickup point.
				ci.draw_texture_rect(mail_tex, Rect2(screen_x - 7 - 47, cy - 7 - 35, 100, 100), false, Color(1, 1, 1, 1))
				return
		# Chestplate silhouette with pauldrons and a bright trim.
		rect(ci, screen_x - 6, cy - 5, 4, 4, main_c)
		rect(ci, screen_x + 2, cy - 5, 4, 4, main_c)
		rect(ci, screen_x - 5, cy - 6, 3, 1, hi_c)
		rect(ci, screen_x + 2, cy - 6, 3, 1, hi_c)
		rect(ci, screen_x - 4, cy - 3, 8, 9, dark_c)
		rect(ci, screen_x - 3, cy - 3, 6, 8, main_c)
		rect(ci, screen_x - 3, cy - 3, 2, 6, hi_c)
		rect(ci, screen_x + 1, cy - 1, 2, 5, dark_c)
		rect(ci, screen_x - 4, cy + 2, 8, 1, trim_c)
		rect(ci, screen_x - 1, cy - 3, 2, 5, trim_c)
		px(ci, screen_x - 2, cy - 2, Data.rgb(0xFFFFFF))
		for k in range(3):
			var a3: float = time * 2.0 + float(k) * 2.1
			var sx3: int = screen_x + roundi(cos(a3) * 13.0)
			var sy3: int = cy + roundi(sin(a3 * 1.3) * 6.0) - 2
			blend_px(ci, sx3, sy3, hi_c, 210)

extends RefCounted
# Procedural background painter for The Reliquary.

const Data = preload("res://scripts/data.gd")
const D = preload("res://scripts/draw.gd")
const H = preload("res://scripts/background_helpers.gd")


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


static func draw_background(ci: CanvasItem, cam_x: int, cam_y: int, time: float) -> void:
	D.fill_vertical_stops(ci, [[0.00, Data.rgb(0x040C15)], [0.24, Data.rgb(0x081724)], [0.52, Data.rgb(0x0C2231)], [0.80, Data.rgb(0x113041)], [1.0, Data.rgb(0x081520)]])
	for y in range(10, 270, 20):
		D.blend_h_line(ci, 0, y, Data.WIDTH, Data.rgb(0x1E4C5C), 28)
		var off: int = int((y / 20) % 2) * 16
		for x in range(-off, Data.WIDTH, 34):
			var hx: int = H._wrap(x + int(float(cam_x) * 0.1), 46)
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
		H.draw_pillar_and_arch(ci, bx2 + 24, 10, 280, 28, Data.rgb(0x102D3A), Data.rgb(0x1F4B5B), 148)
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
	H.draw_dust_motes(ci, cam_x, time, 38, 97, [Data.rgb(0x8DF4E8), Data.rgb(0xF2D78A), Data.rgb(0xB7FFF7), Data.rgb(0x4FBAC4)], 4.0)

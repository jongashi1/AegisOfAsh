extends RefCounted
# Procedural background painter for The King's Approach.

const Data = preload("res://scripts/data.gd")
const D = preload("res://scripts/draw.gd")
const H = preload("res://scripts/background_helpers.gd")


static func draw_background(ci: CanvasItem, cam_x: int, cam_y: int, time: float) -> void:
	D.fill_vertical_stops(ci, [[0.00, Data.rgb(0x0A0718)], [0.24, Data.rgb(0x181029)], [0.48, Data.rgb(0x321435)], [0.66, Data.rgb(0x5C1D3D)], [0.80, Data.rgb(0x93303F)], [0.90, Data.rgb(0x5A2239)], [1.0, Data.rgb(0x23142B)]])
	H.draw_stars(ci, cam_x, time, 40, 37, 4, 120, Data.rgb(0xD9B6D8))
	var moon_x: int = 386 - int(float(cam_x) * 0.035)
	H.draw_moon(ci, moon_x, 64, 23, Data.rgb(0xFFB06A), Data.rgb(0xFFE4B8), Data.rgb(0xB6464A), Data.rgb(0xFF5A4A), 36)
	D.blend_circle(ci, moon_x + 9, 59, 18, Data.rgb(0x160D26), 150)
	H.draw_cloud_bands(ci, cam_x, time, 86, Data.rgb(0xD0636A), Data.rgb(0x74386A), 27)
	var horizon: int = 194 - int(float(cam_y - 322) * 0.18)
	H.draw_hills(ci, cam_x, cam_y, horizon, 0.10, 32.0, 12.0, Data.rgb(0x281538), 1.9)
	var far_shift: int = int(float(cam_x) * 0.17) % 330
	for k in range(-1, 3):
		var bx: int = k * 330 - far_shift + 120
		var base_y: int = horizon - 8
		D.rect(ci, bx, base_y - 34, 150, 42, Data.rgb(0x1B0F2A))
		for mx in range(0, 150, 8):
			D.rect(ci, bx + mx, base_y - 39, 5, 6, Data.rgb(0x1B0F2A))
		H.draw_tower(ci, bx - 10, base_y + 6, 24, 62, Data.rgb(0x190D28), Data.rgb(0x2F1A40), Data.rgb(0xFF7A5C), true, k + 1)
		H.draw_tower(ci, bx + 52, base_y + 6, 32, 100, Data.rgb(0x170C26), Data.rgb(0x2F1A40), Data.rgb(0xFF7A5C), true, k + 5)
		H.draw_tower(ci, bx + 124, base_y + 6, 22, 54, Data.rgb(0x190D28), Data.rgb(0x2F1A40), Data.rgb(0xFF7A5C), true, k + 8)
		D.rect(ci, bx + 64, base_y - 150, 8, 56, Data.rgb(0x170C26))
		for row in range(28):
			var ww: int = maxi(1, roundi(8.0 * float(28 - row) / 28.0))
			D.rect(ci, bx + 68 - int(ww / 2.0), base_y - 150 - row, ww, 1, Data.rgb(0x170C26))
		D.px(ci, bx + 67, base_y - 180, Data.rgb(0xFF8A5A))
	H.draw_hills(ci, cam_x, cam_y, horizon + 30, 0.21, 22.0, 12.0, Data.rgb(0x21122F), 3.1)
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
	H.draw_embers(ci, cam_x, time, 36, 63, Data.rgb(0xFFD08A), Data.rgb(0xFF6B4A), 70, 262)

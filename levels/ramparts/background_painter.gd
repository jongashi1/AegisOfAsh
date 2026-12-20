extends RefCounted
# Procedural background painter for The Broken Ramparts.

const Data = preload("res://scripts/data.gd")
const D = preload("res://scripts/draw.gd")
const H = preload("res://scripts/background_helpers.gd")


static func draw_background(ci: CanvasItem, cam_x: int, cam_y: int, time: float) -> void:
	D.fill_vertical_stops(ci, [[0.00, Data.rgb(0x160C28)], [0.25, Data.rgb(0x321741)], [0.48, Data.rgb(0x65284A)], [0.64, Data.rgb(0xA24045)], [0.78, Data.rgb(0xDB7549)], [0.90, Data.rgb(0x70324A)], [1.0, Data.rgb(0x2A1830)]])
	H.draw_stars(ci, cam_x, time, 26, 23, 4, 100, Data.rgb(0xE0C6E0))
	var sun_x: int = 96 - int(float(cam_x) * 0.03)
	H.draw_moon(ci, sun_x, 118, 25, Data.rgb(0xFFE6A8), Data.rgb(0xFFF7DA), Data.rgb(0xE9975C), Data.rgb(0xFF8A4A), 38)
	H.draw_cloud_bands(ci, cam_x, time, 70, Data.rgb(0xFFB36A), Data.rgb(0xA8506E), 14)
	var horizon: int = 198 - int(float(cam_y - 322) * 0.18)
	H.draw_jagged_peaks(ci, cam_x, horizon, 0.08, horizon + 22, 98.0, Data.rgb(0x3D1E44), 0.8)
	H.draw_jagged_peaks(ci, cam_x, horizon, 0.13, horizon + 36, 68.0, Data.rgb(0x2E1638), 2.1)
	var keep_shift: int = int(float(cam_x) * 0.19) % 420
	for k in range(-1, 2):
		var bx: int = k * 420 - keep_shift + 250
		var base_y: int = horizon - 14
		D.rect(ci, bx - 24, base_y - 22, 92, 26, Data.rgb(0x251232))
		for mx in range(-24, 68, 8):
			D.rect(ci, bx + mx, base_y - 27, 5, 5, Data.rgb(0x251232))
		H.draw_tower(ci, bx - 28, base_y + 2, 20, 54, Data.rgb(0x21102E), Data.rgb(0x3A1C42), Data.rgb(0xFFC06A), true, k + 2)
		H.draw_tower(ci, bx + 6, base_y + 2, 24, 78, Data.rgb(0x1E0E2B), Data.rgb(0x3A1C42), Data.rgb(0xFFC06A), true, k + 6)
		H.draw_tower(ci, bx + 44, base_y + 2, 18, 48, Data.rgb(0x21102E), Data.rgb(0x3A1C42), Data.rgb(0xFFC06A), true, k + 11)
	H.draw_hills(ci, cam_x, cam_y, horizon + 28, 0.22, 24.0, 12.0, Data.rgb(0x241330), 3.6)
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
		H.draw_ruin_arch(ci, bx2 + 186, base_y2 + 22, 72, 92, 10, Data.rgb(0x180C24), Data.rgb(0x2D1838))
	for i in range(5):
		var y: int = horizon + 30 + i * 10
		var drift: int = roundi(sin(time * 0.45 + float(i) * 1.1) * 18.0)
		D.blend_rect(ci, -20 + drift, y, 300, 3, Data.rgb(0xF2A47A), 15)
		D.blend_rect(ci, 200 - drift, y + 4, 300, 3, Data.rgb(0xD28A9E), 11)
	H.draw_embers(ci, cam_x, time, 32, 53, Data.rgb(0xFFE0A0), Data.rgb(0xFF8A4A), 70, 262)

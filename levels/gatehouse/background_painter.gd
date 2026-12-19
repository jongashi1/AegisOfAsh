extends RefCounted
# Procedural background painter for The Ashen Gate (Gatehouse).

const Data = preload("res://scripts/data.gd")
const D = preload("res://scripts/draw.gd")
const H = preload("res://scripts/background_helpers.gd")


static func draw_background(ci: CanvasItem, cam_x: int, cam_y: int, time: float) -> void:
	D.fill_vertical_stops(ci, [[0.00, Data.rgb(0x0C0A1F)], [0.26, Data.rgb(0x181333)], [0.48, Data.rgb(0x2D1C49)], [0.64, Data.rgb(0x5A2E56)], [0.76, Data.rgb(0x9A4755)], [0.86, Data.rgb(0x4A2747)], [1.0, Data.rgb(0x241731)]])
	H.draw_stars(ci, cam_x, time, 70, 11, 6, 150, Data.rgb(0xC7C1E8))
	H.draw_moon(ci, 372 - int(float(cam_x) * 0.035), 64, 21, Data.rgb(0xFFE2A8), Data.rgb(0xFFF8E0), Data.rgb(0xD99468), Data.rgb(0xFF9B5A), 34)
	H.draw_cloud_bands(ci, cam_x, time, 92, Data.rgb(0xEA8E6A), Data.rgb(0x8A547E), 5)
	var horizon: int = 192 - int(float(cam_y - 322) * 0.18)
	H.draw_hills(ci, cam_x, cam_y, horizon, 0.10, 38.0, 14.0, Data.rgb(0x2C1E46), 0.7)
	var far_shift: int = int(float(cam_x) * 0.17) % 280
	for k in range(-1, 3):
		var base_x: int = k * 280 - far_shift
		var base_y: int = horizon - 26
		D.rect(ci, base_x + 30, base_y - 26, 162, 30, Data.rgb(0x1D1331))
		for mx in range(30, 192, 8):
			D.rect(ci, base_x + mx, base_y - 31, 5, 5, Data.rgb(0x1D1331))
		H.draw_tower(ci, base_x + 22, base_y + 4, 22, 64, Data.rgb(0x1B112E), Data.rgb(0x2A1B43), Data.rgb(0xFFB25C), true, k)
		H.draw_tower(ci, base_x + 92, base_y + 4, 28, 86, Data.rgb(0x190F2B), Data.rgb(0x2A1B43), Data.rgb(0xFFB25C), true, k + 4)
		H.draw_tower(ci, base_x + 156, base_y + 4, 22, 58, Data.rgb(0x1B112E), Data.rgb(0x2A1B43), Data.rgb(0xFFB25C), true, k + 9)
	H.draw_hills(ci, cam_x, cam_y, horizon + 30, 0.22, 26.0, 11.0, Data.rgb(0x211536), 2.4)
	var mid_shift: int = int(float(cam_x) * 0.42) % 290
	for k in range(-1, 3):
		var bx: int = k * 290 - mid_shift
		D.rect(ci, bx + 20, horizon + 30, 118, 60, Data.rgb(0x180F28))
		for mx in range(20, 136, 9):
			D.rect(ci, bx + mx, horizon + 25, 5, 6, Data.rgb(0x180F28))
		H.draw_ruin_arch(ci, bx + 150, horizon + 62, 84, 106, 11, Data.rgb(0x160E26), Data.rgb(0x261A3B))
		D.rect(ci, bx + 244, horizon + 52, 34, 38, Data.rgb(0x160E26))
		D.rect(ci, bx + 258, horizon + 44, 18, 10, Data.rgb(0x160E26))
	for i in range(5):
		var y: int = horizon + 32 + i * 10
		var drift: int = roundi(sin(time * 0.4 + float(i) * 1.3) * 16.0)
		D.blend_rect(ci, -20 + drift, y, 280, 3, Data.rgb(0xE59B8A), 14)
		D.blend_rect(ci, 190 - drift, y + 4, 300, 3, Data.rgb(0xBF87B0), 12)
	H.draw_embers(ci, cam_x, time, 26, 31, Data.rgb(0xFFD08A), Data.rgb(0xFF8A4A), 80, 260)

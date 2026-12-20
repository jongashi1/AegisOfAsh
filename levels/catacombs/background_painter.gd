extends RefCounted
# Procedural background painter for The Catacombs.

const Data = preload("res://scripts/data.gd")
const D = preload("res://scripts/draw.gd")
const H = preload("res://scripts/background_helpers.gd")


static func draw_background(ci: CanvasItem, cam_x: int, cam_y: int, time: float) -> void:
	D.fill_vertical_stops(ci, [[0.00, Data.rgb(0x06050F)], [0.25, Data.rgb(0x0B0A19)], [0.55, Data.rgb(0x131026)], [0.82, Data.rgb(0x19152F)], [1.0, Data.rgb(0x0C0A18)]])
	for y in range(12, 270, 16):
		D.blend_h_line(ci, 0, y, Data.WIDTH, Data.rgb(0x2A2548), 38)
		var off: int = int((y / 16) % 2) * 14
		for x in range(-off, Data.WIDTH, 28):
			var hx: int = H._wrap(x + int(float(cam_x) * 0.12), 40)
			if hx < 20:
				D.blend_rect(ci, x, y, 1, 16, Data.rgb(0x2A2548), 30)
	var far_shift: int = int(float(cam_x) * 0.25) % 150
	for k in range(-1, 5):
		var bx: int = k * 150 - far_shift
		H.draw_ruin_arch(ci, bx + 28, 280, 94, 190, 12, Data.rgb(0x110E23), Data.rgb(0x1B1733))
	var mid_shift: int = int(float(cam_x) * 0.52) % 210
	for k in range(-1, 4):
		var bx2: int = k * 210 - mid_shift
		var broken: bool = (k % 2 == 0)
		H.draw_pillar_and_arch(ci, bx2 + 28, 18, 280, 26, Data.rgb(0x1D1834), Data.rgb(0x30294F), 156, broken)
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
	H.draw_dust_motes(ci, cam_x, time, 34, 71, [Data.rgb(0x8FD8CC), Data.rgb(0xB9B3E0), Data.rgb(0xE6B06A), Data.rgb(0x6A9BA0)], 3.0)

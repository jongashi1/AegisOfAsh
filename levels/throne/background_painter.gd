extends RefCounted
# Procedural background painter for The Throne of Ash.

const Data = preload("res://scripts/data.gd")
const D = preload("res://scripts/draw.gd")
const H = preload("res://scripts/background_helpers.gd")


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


static func draw_background(ci: CanvasItem, cam_x: int, cam_y: int, time: float, boss_active: bool, boss_phase: int) -> void:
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
	H.draw_embers(ci, cam_x, time, 46 if hot else 30, 83, Data.rgb(0xFFE0A0) if hot else Data.rgb(0xFFC46A), Data.rgb(0xFF6B35) if hot else Data.rgb(0xC44A79), 40, maxi(120, floor_y))
	if hot:
		D.blend_rect(ci, 0, 0, Data.WIDTH, Data.HEIGHT, Data.rgb(0xFF3A22), 10 + int((sin(time * 5.0) + 1.0) * 5.0))

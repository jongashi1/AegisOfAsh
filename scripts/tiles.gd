extends RefCounted
# Tile rendering for the world.

const Data = preload("res://scripts/data.gd")
const D = preload("res://scripts/draw.gd")


static func draw_solid_block(ci: CanvasItem, map, col: int, row: int, sx: int, sy: int, pal: Dictionary, h: int, cracked: bool, ui_time: float) -> void:
	var base: Color = pal.base if (h & 1) == 0 else pal.base2
	D.rect(ci, sx, sy, 16, 16, base)
	if ((h >> 1) & 1) == 0:
		D.rect(ci, sx + 1, sy + 1, 6, 5, Data.mix_color(base, pal.base2, 0.55))
	if ((h >> 2) & 1) == 0:
		D.rect(ci, sx + 9, sy + 9, 6, 6, Data.mix_color(base, pal.base, 0.35))
	var line_y: int = 7 + int(h % 2)
	D.h_line(ci, sx, sy + line_y, 16, pal.mortar)
	var top_joint: int = 2 + int((h >> 4) % 11)
	var bot_joint: int = 2 + int((h >> 9) % 11)
	D.v_line(ci, sx + top_joint, sy, line_y, pal.mortar)
	D.v_line(ci, sx + bot_joint, sy + line_y + 1, 15 - line_y, pal.mortar)
	var px1: int = int((h >> 13) % 14) + 1
	var py1: int = int((h >> 17) % 5) + 1
	D.px(ci, sx + px1, sy + py1, pal.light)
	D.px(ci, sx + 14 - px1 + 1, sy + 11 + int((h >> 21) % 3), pal.dark)
	D.px(ci, sx + 4 + int((h >> 23) % 7), sy + 12, Data.mix_color(pal.base, pal.dark, 0.5))
	var top_open: bool = not map.is_solid(col, row - 1)
	var left_open: bool = not map.is_solid(col - 1, row)
	var right_open: bool = not map.is_solid(col + 1, row)
	var bottom_open: bool = not map.is_solid(col, row + 1)
	if top_open:
		D.rect(ci, sx, sy, 16, 2, pal.light)
		D.h_line(ci, sx, sy, 16, pal.lightest)
		D.px(ci, sx + int((h >> 5) % 5) + 1, sy + 2, pal.lightest)
		D.px(ci, sx + 10 + int((h >> 8) % 4), sy + 2, pal.light)
		D.h_line(ci, sx, sy + 2, 16, Data.mix_color(base, pal.light, 0.45))
	if left_open:
		D.rect(ci, sx, sy + (3 if top_open else 0), 1, 13 if top_open else 16, pal.light)
	if right_open:
		D.rect(ci, sx + 15, sy + (3 if top_open else 0), 1, 13 if top_open else 16, pal.dark)
	if bottom_open:
		D.rect(ci, sx, sy + 13, 16, 3, pal.dark)
		D.h_line(ci, sx, sy + 15, 16, Data.rgb(0x0B0814))
		D.h_line(ci, sx, sy + 13, 16, Data.mix_color(base, pal.dark, 0.65))
	if cracked:
		var pulse: float = 0.55 + 0.45 * sin(ui_time * 4.5 + float(col) * 0.7 + float(row) * 0.5)
		var glow_color: Color = Data.mix_color(Data.rgb(0x8A4A2E), Data.rgb(0xFFB24A), pulse)
		var dark: Color = Data.rgb(0x2A1A2A)
		var cracks: Array = [
			[[3, 1], [6, 5], [4, 8], [8, 11], [6, 15]],
			[[6, 5], [11, 3], [13, 6], [0, 0], [0, 0]],
			[[4, 8], [1, 11], [0, 0], [0, 0], [0, 0]],
			[[8, 11], [13, 9], [0, 0], [0, 0], [0, 0]],
		]
		var lens: Array = [5, 3, 2, 2]
		for pi in range(4):
			for k in range(lens[pi] - 1):
				var ax: int = cracks[pi][k][0]
				var ay: int = cracks[pi][k][1]
				var bx: int = cracks[pi][k + 1][0]
				var by: int = cracks[pi][k + 1][1]
				D.line(ci, sx + ax, sy + ay, sx + bx, sy + by, dark)
				D.line(ci, sx + ax + 1, sy + ay, sx + bx + 1, sy + by, dark)
		for pi in range(4):
			for k in range(lens[pi]):
				if (k + col + row) % 2 != 0:
					continue
				var px: int = cracks[pi][k][0]
				var py: int = cracks[pi][k][1]
				D.px(ci, sx + px, sy + py, glow_color)
				if py > 3:
					D.px(ci, sx + px, sy + py + 1, Data.mix_color(Data.rgb(0x7A3A2A), glow_color, 0.5))
		D.rect(ci, sx, sy, 16, 1, Data.mix_color(pal.lightest, Data.rgb(0xFFB24A), pulse * 0.6))
		D.rect(ci, sx, sy + 15, 16, 1, Data.rgb(0x2A1A2A))


static func draw_tile(ci: CanvasItem, map, tile: int, col: int, row: int, sx: int, sy: int, ui_time: float, zone_override: int = -1) -> void:
	var h: int = Data.hash2(col, row)
	match tile:
		Data.Tile.EMPTY:
			pass
		Data.Tile.SOLID:
			var z: int = zone_override if zone_override >= 0 else Data.zone_for_tile(col, row)
			var theme: Dictionary = Data.zone_theme(z)
			var t: Array = theme.tile
			var pal := {"base": t[0], "base2": t[1], "light": t[2], "lightest": t[3], "dark": t[4], "mortar": t[5]}
			draw_solid_block(ci, map, col, row, sx, sy, pal, h, false, ui_time)
		Data.Tile.CRACKED:
			var pal2 := {
				"base": Data.rgb(0x5B4652), "base2": Data.rgb(0x523E4B), "light": Data.rgb(0x8E6E78),
				"lightest": Data.rgb(0xC29A96), "dark": Data.rgb(0x2A1B2B), "mortar": Data.rgb(0x3C2B3A)
			}
			draw_solid_block(ci, map, col, row, sx, sy, pal2, h, true, ui_time)
		Data.Tile.PLATFORM:
			var z2: int = zone_override if zone_override >= 0 else Data.zone_for_tile(col, row)
			var pp: Array = Data.zone_theme(z2).platform
			var main_c: Color = pp[0]
			var light_c: Color = pp[1]
			var dark_c: Color = pp[2]
			var accent_c: Color = pp[3]
			D.rect(ci, sx, sy, 16, 4, Data.rgb(0x0C0814))
			D.rect(ci, sx, sy, 16, 3, main_c)
			D.h_line(ci, sx, sy, 16, light_c)
			D.h_line(ci, sx, sy + 3, 16, dark_c)
			D.h_line(ci, sx, sy + 2, 16, Data.mix_color(main_c, dark_c, 0.5))
			D.rect(ci, sx + 2, sy + 4, 2, 2, dark_c)
			D.rect(ci, sx + 12, sy + 4, 2, 2, dark_c)
			D.px(ci, sx + 7, sy + 1, accent_c)
			D.px(ci, sx + 8, sy + 1, accent_c)
			if col % 2 == 0:
				D.px(ci, sx, sy, Data.rgb(0x140E1C))
			else:
				D.px(ci, sx + 15, sy, Data.rgb(0x140E1C))
		Data.Tile.SPIKE:
			var outline: Color = Data.rgb(0x120E1C)
			var steel: Color = Data.rgb(0xB6C3D8)
			var dark: Color = Data.rgb(0x68748F)
			var tip: Color = Data.rgb(0xF2F7FA)
			D.rect(ci, sx, sy + 15, 16, 1, outline)
			D.rect(ci, sx, sy + 13, 16, 2, Data.rgb(0x2B253C))
			for i in range(4):
				var base_x: int = i * 4
				var hh: int = 8 + int(Data.hash2(col * 4 + i, row) % 5)
				for r in range(hh):
					var yy: int = sy + 14 - r
					var frac: float = float(r) / float(maxi(1, hh - 1))
					var w: int = maxi(1, roundi(1.0 + frac * 2.6))
					var xoff: int = int(float(4 - w) / 2.0)
					var px: int = sx + base_x + xoff
					var c: Color
					if r == hh - 1:
						c = tip
					elif r == hh - 2:
						c = steel
					elif w >= 3:
						c = steel
						D.rect(ci, px, yy, 1, 1, dark)
					else:
						c = dark
					D.rect(ci, px, yy, w, 1, c)
					if w >= 2:
						D.px(ci, px, yy, tip if r >= hh - 3 else steel)
		Data.Tile.WARD:
			var pulse: float = 0.5 + 0.5 * sin(ui_time * 5.0 + float(row) * 0.8 + float(col) * 0.35)
			var border: Color = Data.mix_color(Data.rgb(0x9B3DE0), Data.rgb(0xFF6BDB), pulse)
			var core: Color = Data.mix_color(Data.rgb(0x6A2BD0), Data.rgb(0xFFB6F2), pulse * 0.85)
			var cyan: Color = Data.rgb(0x7CF4FF)
			D.rect(ci, sx, sy, 16, 16, Data.rgb(0x170D2C))
			D.rect(ci, sx, sy, 16, 1, border)
			D.h_line(ci, sx, sy + 1, 16, Data.rgb(0x4A2A7A))
			for x in [2, 3, 11, 12]:
				var cc: Color = border if (x == 2 or x == 11) else Data.mix_color(Data.rgb(0x5A2A9A), core, 0.5)
				D.v_line(ci, sx + x, sy + 2, 12, cc)
			D.rect(ci, sx + 5, sy + 5, 6, 6, Data.rgb(0x1A0D30))
			D.rect(ci, sx + 6, sy + 4, 4, 8, core)
			D.rect(ci, sx + 4, sy + 6, 8, 4, core)
			D.rect(ci, sx + 6, sy + 6, 4, 4, Data.rgb(0x1A0D30))
			D.px(ci, sx + 7, sy + 7, cyan)
			D.px(ci, sx + 8, sy + 7, Data.rgb(0xFFFFFF))
			D.px(ci, sx + 7, sy + 8, Data.rgb(0xFFFFFF))
			D.px(ci, sx + 8, sy + 8, cyan)
			var flow: int = int(ui_time * 20.0 + float(row * 3 + col)) % 16
			D.px(ci, sx + 2, sy + 14 - flow % 12, cyan)
			D.px(ci, sx + 13, sy + 2 + (flow + 5) % 12, core)
			D.px(ci, sx + 8, sy + 14 - (flow + 8) % 12, border)
			var sp: int = Data.hash2(col * 3 + int(ui_time * 8.0), row * 5)
			if sp % 4 == 0:
				D.px(ci, sx + int(sp % 14) + 1, sy + int((sp >> 5) % 14) + 1, Data.rgb(0xFFFFFF))
			D.rect(ci, sx, sy + 15, 16, 1, Data.rgb(0x3D1B6E))
			D.v_line(ci, sx, sy, 16, Data.rgb(0x261240))
			D.v_line(ci, sx + 15, sy, 16, Data.rgb(0x3A1B68))
		Data.Tile.GATE:
			D.rect(ci, sx, sy, 16, 16, Data.rgb(0x0A0711))
			for bx in [1, 6, 11]:
				D.rect(ci, sx + bx + 2, sy, 3, 16, Data.rgb(0x2C2538))
				D.h_line(ci, sx + bx + 2, sy, 3, Data.rgb(0x0A0711))
				D.v_line(ci, sx + bx + 2, sy + 1, 15, Data.rgb(0x65597C))
				D.v_line(ci, sx + bx + 4, sy + 1, 15, Data.rgb(0x16111F))
				D.rect(ci, sx + bx + 2, sy + 7, 3, 2, Data.rgb(0x8A7CA0))
			D.rect(ci, sx, sy + 2, 16, 3, Data.rgb(0x3B334E))
			D.h_line(ci, sx, sy + 2, 16, Data.rgb(0x7C6E95))
			D.h_line(ci, sx, sy + 4, 16, Data.rgb(0x17121F))
			D.rect(ci, sx, sy + 10, 16, 3, Data.rgb(0x3B334E))
			D.h_line(ci, sx, sy + 10, 16, Data.rgb(0x7C6E95))
			D.h_line(ci, sx, sy + 12, 16, Data.rgb(0x17121F))
			for rx in [2, 6, 10, 14]:
				D.px(ci, sx + rx, sy + 3, Data.rgb(0xC4B5D0))
				D.px(ci, sx + rx, sy + 11, Data.rgb(0xC4B5D0))

extends RefCounted
# Dispatches the per-level background painters (stored in each level folder)
# and paints the title-screen backdrop. Used by the background pre-render tool.

const Data = preload("res://scripts/data.gd")
const D = preload("res://scripts/draw.gd")
const H = preload("res://scripts/background_helpers.gd")

const GatehousePainter = preload("res://levels/gatehouse/background_painter.gd")
const CatacombsPainter = preload("res://levels/catacombs/background_painter.gd")
const RampartsPainter = preload("res://levels/ramparts/background_painter.gd")
const ReliquaryPainter = preload("res://levels/reliquary/background_painter.gd")
const ApproachPainter = preload("res://levels/approach/background_painter.gd")
const ThronePainter = preload("res://levels/throne/background_painter.gd")


# Legacy generic dispatch retained for tooling; tests/gen_backgrounds.gd calls
# the named per-level wrappers below instead.
static func draw_zone_background(ci: CanvasItem, zone: int, cam_x: int, cam_y: int, time: float, boss_active: bool, boss_phase: int) -> void:
	match zone:
		Data.Zone.GATEHOUSE: GatehousePainter.draw_background(ci, cam_x, cam_y, time)
		Data.Zone.CATACOMBS: CatacombsPainter.draw_background(ci, cam_x, cam_y, time)
		Data.Zone.RAMPARTS: RampartsPainter.draw_background(ci, cam_x, cam_y, time)
		Data.Zone.RELIQUARY: ReliquaryPainter.draw_background(ci, cam_x, cam_y, time)
		Data.Zone.APPROACH: ApproachPainter.draw_background(ci, cam_x, cam_y, time)
		Data.Zone.THRONE: ThronePainter.draw_background(ci, cam_x, cam_y, time, boss_active, boss_phase)


# Named wrappers kept for tools/tests that paint a single level.

static func draw_gatehouse_background(ci: CanvasItem, cam_x: int, cam_y: int, time: float) -> void:
	GatehousePainter.draw_background(ci, cam_x, cam_y, time)


static func draw_catacombs_background(ci: CanvasItem, cam_x: int, cam_y: int, time: float) -> void:
	CatacombsPainter.draw_background(ci, cam_x, cam_y, time)


static func draw_ramparts_background(ci: CanvasItem, cam_x: int, cam_y: int, time: float) -> void:
	RampartsPainter.draw_background(ci, cam_x, cam_y, time)


static func draw_reliquary_background(ci: CanvasItem, cam_x: int, cam_y: int, time: float) -> void:
	ReliquaryPainter.draw_background(ci, cam_x, cam_y, time)


static func draw_approach_background(ci: CanvasItem, cam_x: int, cam_y: int, time: float) -> void:
	ApproachPainter.draw_background(ci, cam_x, cam_y, time)


static func draw_throne_background(ci: CanvasItem, cam_x: int, cam_y: int, time: float, boss_active: bool, boss_phase: int) -> void:
	ThronePainter.draw_background(ci, cam_x, cam_y, time, boss_active, boss_phase)


# MARK: Title backdrop

static func draw_title_backdrop(ci: CanvasItem, time: float) -> void:
	D.fill_vertical_stops(ci, [[0.00, Data.rgb(0x080713)], [0.24, Data.rgb(0x15112C)], [0.46, Data.rgb(0x2E1B43)], [0.64, Data.rgb(0x5C284D)], [0.77, Data.rgb(0xA2424C)], [0.87, Data.rgb(0x4A2140)], [1.0, Data.rgb(0x160D22)]])
	H.draw_stars(ci, 0, time, 95, 3, 4, 165, Data.rgb(0xCFC8EA))
	var mx := 356
	var my := 74
	var mr := 32
	D.glow(ci, mx, my, mr * 3 + 24, Data.rgb(0xFF8A4A), 34)
	D.ring(ci, mx, my, mr + 10, Data.with_alpha(Data.rgb(0xFFC67A), 100))
	for deg in range(200, 331, 5):
		var rad: float = float(deg) * PI / 180.0
		D.px(ci, mx + roundi(cos(rad) * float(mr + 12)), my + roundi(sin(rad) * float(mr + 12)), Data.rgb(0xFFE0A8))
	H.draw_moon(ci, mx, my, mr, Data.rgb(0xFFD48A), Data.rgb(0xFFF4D2), Data.rgb(0xD98358), Data.rgb(0xFF8A4A), 30)
	D.blend_circle(ci, mx + 13, my - 6, 24, Data.rgb(0x1D1238), 140)
	H.draw_cloud_bands(ci, 120, time, 88, Data.rgb(0xE58B6A), Data.rgb(0x7B4B7E), 8)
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
	H.draw_tower(ci, 252, 200, 24, 58, Data.rgb(0x180E29), Data.rgb(0x2B1A43), Data.rgb(0xFFB45C), true, 1)
	H.draw_tower(ci, 300, 200, 30, 96, Data.rgb(0x160D27), Data.rgb(0x2B1A43), Data.rgb(0xFFB45C), true, 2)
	H.draw_tower(ci, 348, 200, 22, 68, Data.rgb(0x180E29), Data.rgb(0x2B1A43), Data.rgb(0xFFB45C), true, 3)
	H.draw_tower(ci, 386, 200, 34, 118, Data.rgb(0x140C24), Data.rgb(0x2B1A43), Data.rgb(0xFFB45C), true, 4)
	H.draw_tower(ci, 432, 200, 22, 56, Data.rgb(0x180E29), Data.rgb(0x2B1A43), Data.rgb(0xFFB45C), true, 5)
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
	H.draw_ruin_arch(ci, 418, 252, 66, 86, 9, Data.rgb(0x120A1E), Data.rgb(0x231633))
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
	H.draw_embers(ci, 0, time, 40, 101, Data.rgb(0xFFE0A0), Data.rgb(0xFF8A4A), 50, 260)

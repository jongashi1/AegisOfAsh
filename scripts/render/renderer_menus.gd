extends RefCounted
# Title screen, menus, options, pause overlay and ending overlay.

const Data = preload("res://scripts/data.gd")
const D = preload("res://scripts/draw.gd")
const PixelFont = preload("res://scripts/pixel_font.gd")
const GS = preload("res://scripts/game_state.gd")
const Sprites = preload("res://scripts/sprites.gd")
const Assets = preload("res://scripts/render/renderer_assets.gd")
const Style = preload("res://scripts/render/renderer_style.gd")

const COLOR_FRAME_DARK = Style.COLOR_FRAME_DARK
const COLOR_GOLD = Style.COLOR_GOLD
const COLOR_GOLD_LIGHT = Style.COLOR_GOLD_LIGHT
const COLOR_DIVIDER = Style.COLOR_DIVIDER
const COLOR_TEXT_SHADOW = Style.COLOR_TEXT_SHADOW
const COLOR_OVERLAY_DARK = Style.COLOR_OVERLAY_DARK

static func draw_pause_button(ci: CanvasItem, index: int, label: String, selected: bool, hovered: bool) -> void:
	var r: Rect2 = Data.pause_button_rect(index)
	var bx: int = int(r.position.x)
	var by: int = int(r.position.y)
	var bw: int = int(r.size.x)
	var bh: int = int(r.size.y)
	if selected:
		D.rect(ci, bx - 1, by - 1, bw + 2, bh + 2, Data.rgb(COLOR_GOLD))
	elif hovered:
		D.rect(ci, bx - 1, by - 1, bw + 2, bh + 2, Data.rgb(0x8D6B45))
	D.rect(ci, bx, by, bw, bh, Data.rgb(0x2E2046) if selected else Data.rgb(0x1B132A))
	D.h_line(ci, bx + 2, by + 2, bw - 4, Data.rgb(0x5A4378) if selected else Data.rgb(0x32264A))
	var ty: int = by + int((bh - PixelFont.height(1)) / 2.0)
	if selected:
		D.rect(ci, bx + 7, by + int((bh - 3) / 2.0), 3, 3, Data.rgb(COLOR_GOLD_LIGHT))
		D.rect(ci, bx + 8, by + int((bh - 3) / 2.0) + 1, 1, 1, Data.rgb(0xFFF8E4))
		PixelFont.draw(ci, label, bx + int(bw / 2.0) + 2, ty, Data.rgb(0xFFF4D0), 1, PixelFont.ALIGN_CENTER, Data.rgb(COLOR_TEXT_SHADOW))
	elif hovered:
		PixelFont.draw(ci, label, bx + int(bw / 2.0), ty, Data.rgb(0xFFE4B0), 1, PixelFont.ALIGN_CENTER, Data.rgb(COLOR_TEXT_SHADOW))
	else:
		PixelFont.draw(ci, label, bx + int(bw / 2.0), ty, Data.rgb(0xCFC0E0), 1, PixelFont.ALIGN_CENTER, Data.rgb(COLOR_TEXT_SHADOW))

static func render_pause_overlay(ci: CanvasItem, g) -> void:
	D.blend_rect(ci, 0, 0, Data.WIDTH, Data.HEIGHT, Data.rgb(COLOR_OVERLAY_DARK), 172)
	var px := 100
	var py := 24
	var pw := 280
	var ph := 222
	D.rect(ci, px - 2, py - 2, pw + 4, ph + 4, Data.rgb(COLOR_FRAME_DARK))
	D.rect(ci, px, py, pw, ph, Data.rgb(0x181126))
	D.rect(ci, px, py, pw, ph, Data.rgb(0x221832))
	D.rect(ci, px + 2, py + 2, pw - 4, ph - 4, Data.rgb(0x171024))
	D.h_line(ci, px, py, pw, Data.rgb(COLOR_GOLD))
	D.h_line(ci, px, py + ph - 1, pw, Data.rgb(COLOR_GOLD))
	D.v_line(ci, px, py, ph, Data.rgb(COLOR_GOLD))
	D.v_line(ci, px + pw - 1, py, ph, Data.rgb(COLOR_GOLD))
	D.h_line(ci, px + 6, py + 5, pw - 12, Data.rgb(0x6E4E35))
	D.h_line(ci, px + 6, py + ph - 6, pw - 12, Data.rgb(0x6E4E35))
	for dx in [px + 8, px + pw - 11]:
		D.rect(ci, dx, py + 8, 3, 3, Data.rgb(COLOR_GOLD_LIGHT))
		D.rect(ci, dx, py + ph - 11, 3, 3, Data.rgb(COLOR_GOLD_LIGHT))
	PixelFont.draw_outlined(ci, "PAUSED", int(Data.WIDTH / 2.0), py + 20, Data.rgb(0xFFE2A8), Data.rgb(0x1A0F26), Data.rgb(0x08050D), 3, PixelFont.ALIGN_CENTER, Data.rgb(0xFFF8E4))
	D.h_line(ci, px + 18, py + 56, pw - 36, Data.rgb(COLOR_DIVIDER))
	draw_pause_button(ci, Data.PauseButton.RESUME, "RESUME", g.pause_selection == Data.PauseButton.RESUME, g.pause_hover == Data.PauseButton.RESUME)
	draw_pause_button(ci, Data.PauseButton.RESTART, "RESTART", g.pause_selection == Data.PauseButton.RESTART, g.pause_hover == Data.PauseButton.RESTART)
	draw_pause_button(ci, Data.PauseButton.MAIN_MENU, "MAIN MENU", g.pause_selection == Data.PauseButton.MAIN_MENU, g.pause_hover == Data.PauseButton.MAIN_MENU)
	draw_pause_button(ci, Data.PauseButton.OPTIONS, "OPTIONS", g.pause_selection == Data.PauseButton.OPTIONS, g.pause_hover == Data.PauseButton.OPTIONS)
	draw_pause_button(ci, Data.PauseButton.QUIT, "QUIT", g.pause_selection == Data.PauseButton.QUIT, g.pause_hover == Data.PauseButton.QUIT)

static func render_ending_overlay(ci: CanvasItem, g) -> void:
	D.blend_rect(ci, 0, 0, Data.WIDTH, Data.HEIGHT, Data.rgb(COLOR_OVERLAY_DARK), 190)
	var px := 52
	var py := 18
	var pw := 376
	var ph := 236
	D.rect(ci, px - 2, py - 2, pw + 4, ph + 4, Data.rgb(0x0B0712))
	D.rect(ci, px, py, pw, ph, Data.rgb(0x1A1226))
	D.rect(ci, px + 2, py + 2, pw - 4, ph - 4, Data.rgb(0x140E1F))
	D.h_line(ci, px, py, pw, Data.rgb(COLOR_GOLD))
	D.h_line(ci, px, py + ph - 1, pw, Data.rgb(COLOR_GOLD))
	D.v_line(ci, px, py, ph, Data.rgb(COLOR_GOLD))
	D.v_line(ci, px + pw - 1, py, ph, Data.rgb(COLOR_GOLD))
	D.h_line(ci, px + 7, py + 6, pw - 14, Data.rgb(0x6E4E35))
	D.h_line(ci, px + 7, py + ph - 7, pw - 14, Data.rgb(0x6E4E35))
	for dx in [px + 10, px + pw - 13]:
		D.rect(ci, dx, py + 9, 3, 3, Data.rgb(COLOR_GOLD_LIGHT))
		D.rect(ci, dx, py + ph - 12, 3, 3, Data.rgb(COLOR_GOLD_LIGHT))
	D.blend_circle(ci, int(Data.WIDTH / 2.0), py + 34, 90, Data.rgb(0xFF8A4A), 12)
	PixelFont.draw_outlined(ci, "THE KEEP IS QUIET", int(Data.WIDTH / 2.0), py + 17, Data.rgb(0xFFE2A8), Data.rgb(0x1A0F26), Data.rgb(0x08050D), 2, PixelFont.ALIGN_CENTER, Data.rgb(0xFFF8E4))
	var sub: String = "THE HOLLOW KING FALLS. THE EMBER CROWN IS BROKEN." if g.boss_defeated else "THE EMBER FADES..."
	PixelFont.draw(ci, sub, int(Data.WIDTH / 2.0), py + 38, Data.rgb(0xD5C7E4), 1, PixelFont.ALIGN_CENTER, Data.rgb(0x09060F))
	var div_y: int = py + 54
	D.h_line(ci, px + 28, div_y, pw - 96, Data.rgb(0x4A3A64))
	D.h_line(ci, px + 68 + 32, div_y, pw - 96, Data.rgb(0x4A3A64))
	D.rect(ci, int(Data.WIDTH / 2.0) - 2, div_y - 2, 4, 4, Data.rgb(COLOR_GOLD))
	D.rect(ci, int(Data.WIDTH / 2.0) - 1, div_y - 1, 2, 2, Data.rgb(0xFFF0C8))
	var rank: String = g.compute_rank()
	var rows: Array = [
		["TIME", GS.format_time(g.stats.time)], ["FOES FELLED", str(g.stats.kills)], ["FALLEN", str(g.stats.deaths)],
		["EMBER MOTES", "%d / %d" % [g.stats.motes, g.max_motes()]], ["RANK", rank],
	]
	var sy: int = py + 66
	var left_label: int = px + 38
	var left_value: int = int(Data.WIDTH / 2.0) - 18
	var right_label: int = int(Data.WIDTH / 2.0) + 20
	var right_value: int = px + pw - 38
	for i in range(5):
		var col: int = i % 2
		var row: int = int(i / 2.0)
		var label_x: int = left_label if col == 0 else right_label
		var value_x: int = left_value if col == 0 else right_value
		var y: int = sy + row * 15
		PixelFont.draw(ci, rows[i][0], label_x, y, Data.rgb(0xA99BC2))
		var val_color: Color = Data.rgb(COLOR_GOLD_LIGHT) if rows[i][0] == "RANK" else Data.rgb(0xF6EAD6)
		PixelFont.draw(ci, rows[i][1], value_x, y, val_color, 1, PixelFont.ALIGN_RIGHT, Data.rgb(0x08050F))
		D.h_line(ci, label_x, y + 10, value_x - label_x, Data.rgb(0x2E2444))
	var medal_y: int = py + 124
	var rank_color: Color
	if rank == "S":
		rank_color = Data.rgb(COLOR_GOLD_LIGHT)
	elif rank == "A":
		rank_color = Data.rgb(0xFFB45A)
	elif rank == "B":
		rank_color = Data.rgb(0x8DF4FF)
	else:
		rank_color = Data.rgb(0xB8B0D0)
	D.glow(ci, int(Data.WIDTH / 2.0), medal_y + 7, 28, rank_color, 30)
	D.ring(ci, int(Data.WIDTH / 2.0), medal_y + 7, 17, Data.with_alpha(rank_color, 180))
	D.ring(ci, int(Data.WIDTH / 2.0), medal_y + 7, 15, Data.with_alpha(rank_color, 110))
	PixelFont.draw_outlined(ci, rank, int(Data.WIDTH / 2.0), medal_y - 6, rank_color, Data.rgb(0x170E22), Data.rgb(0x09060F), 3, PixelFont.ALIGN_CENTER, Data.rgb(0xFFF8E4))
	PixelFont.draw(ci, "RANK", int(Data.WIDTH / 2.0), medal_y + 28, Data.rgb(0xA99BC2), 1, PixelFont.ALIGN_CENTER)
	var l1 := "THE LAST EMBER WAKES TO A QUIETER DAWN."
	var l2: String
	if g.stats.deaths == 0:
		l2 = "NOT ONCE DID THE EMBER FALTER."
	else:
		l2 = "THE KEEP REMEMBERS THOSE WHO ROSE AGAIN."
	PixelFont.draw(ci, l1, int(Data.WIDTH / 2.0), py + 162, Data.rgb(0xE5D7C6), 1, PixelFont.ALIGN_CENTER)
	PixelFont.draw(ci, l2, int(Data.WIDTH / 2.0), py + 174, Data.rgb(0xC4B6D8), 1, PixelFont.ALIGN_CENTER)
	var prompt := "ENTER / TAP - RISE AGAIN      ESC - QUIT"
	if int(g.ui_time * 2.2) % 2 == 0:
		PixelFont.draw(ci, prompt, int(Data.WIDTH / 2.0), py + ph - 25, Data.rgb(0xFFF0CC), 1, PixelFont.ALIGN_CENTER, Data.rgb(0x07050D))
	else:
		PixelFont.draw(ci, prompt, int(Data.WIDTH / 2.0), py + ph - 25, Data.rgb(0xC7B389), 1, PixelFont.ALIGN_CENTER, Data.rgb(0x07050D))

static func render_title_backdrop(ci: CanvasItem, g) -> void:
	Assets.draw_background_picture(ci, "title")
	for x in range(38, 147):
		var edge: float = maxf(0.0, absf(float(x - 92)) - 24.0) / 26.0
		var y: int = 201 + roundi(pow(edge, 1.75) * 34.0 + 1.5 * sin(float(x) * 0.33))
		D.v_line(ci, x, y, 270 - y, Data.rgb(COLOR_TEXT_SHADOW))
		D.px(ci, x, y, Data.rgb(0x2C1C40))
		if x % 6 == 0:
			D.px(ci, x, y - 1, Data.rgb(0x3E2A57))
			D.v_line(ci, x, y - 2, 2, Data.rgb(0x1A1129))
	D.glow(ci, 58, 196, 24, Data.rgb(0xFF9B4A), 34)
	D.draw_flame(ci, 58, 204, g.ui_time, 2.3, Data.rgb(0xFF9B3D), Data.rgb(0xFFE9A8), false, null, 1)
	D.rect(ci, 54, 203, 9, 2, Data.rgb(0x140D1E))
	D.rect(ci, 55, 204, 7, 2, Data.rgb(0x5A4050))
	var sx := 92
	var sy := 203
	D.world_shadow(ci, sx, sy + 1, 30, 110)
	Sprites.draw_player_sprite(ci, sx, sy, 1, GS.PlayerPose.IDLE, g.ui_time, 0.0, false, false, 0.0, 0.0, 0.0, false, 2)
	D.blend_circle(ci, sx + 18, sy - 24, 24, Data.rgb(0xFF9B4A), 12)

static func render_title_screen(ci: CanvasItem, g) -> void:
	render_title_backdrop(ci, g)
	match g.menu_page:
		Data.MenuPage.MAIN:
			render_main_menu(ci, g)
		Data.MenuPage.PLAY:
			render_play_menu(ci, g)
		Data.MenuPage.MORE:
			render_more_menu(ci, g)
		Data.MenuPage.AREAS:
			render_areas_menu(ci, g)

static func render_main_menu(ci: CanvasItem, g) -> void:
	var title_x: int = int(Data.WIDTH / 2.0)
	PixelFont.draw_outlined(ci, "AEGIS", title_x, 18, Data.rgb(0xF2C15A), Data.rgb(0x170D22), Data.rgb(0x511A2C), 7, PixelFont.ALIGN_CENTER, Data.rgb(0xFFF4CC))
	PixelFont.draw_outlined(ci, "OF ASH", title_x, 72, Data.rgb(0xF7E1B2), Data.rgb(0x170D22), Data.rgb(0x511A2C), 5, PixelFont.ALIGN_CENTER, Data.rgb(0xFFFBF0))
	var labels: Array = ["PLAY", "OPTIONS", "EDITOR", "QUIT"]
	for i in range(labels.size()):
		var r: Rect2 = Data.menu_button_rect(Data.MenuPage.MAIN, i)
		Style.draw_menu_button(ci, r, labels[i], int(g.menu_selection) == i, int(g.menu_hover) == i, 2)

static func render_play_menu(ci: CanvasItem, g) -> void:
	D.blend_rect(ci, 0, 0, Data.WIDTH, Data.HEIGHT, Data.rgb(COLOR_OVERLAY_DARK), 150)
	Style.draw_menu_panel(ci, 130, 54, 220, 172)
	var cx: int = int(Data.WIDTH / 2.0)
	PixelFont.draw_outlined(ci, "PLAY", cx, 66, Data.rgb(0xFFE2A8), Data.rgb(0x1A0F26), Data.rgb(0x08050D), 3, PixelFont.ALIGN_CENTER, Data.rgb(0xFFF8E4))
	PixelFont.draw(ci, "CHOOSE YOUR PATH", cx, 98, Data.rgb(0xA99BC2), 1, PixelFont.ALIGN_CENTER)
	D.h_line(ci, 152, 110, 176, Data.rgb(COLOR_DIVIDER))
	var labels: Array = ["NEW GAME", "AREAS", "BACK"]
	for i in range(labels.size()):
		var r: Rect2 = Data.menu_button_rect(Data.MenuPage.PLAY, i)
		Style.draw_menu_button(ci, r, labels[i], int(g.menu_selection) == i, int(g.menu_hover) == i)

static func render_more_menu(ci: CanvasItem, g) -> void:
	D.blend_rect(ci, 0, 0, Data.WIDTH, Data.HEIGHT, Data.rgb(COLOR_OVERLAY_DARK), 150)
	var panel: Rect2 = Data.OPTIONS_PANEL
	var px: int = int(panel.position.x)
	var py: int = int(panel.position.y)
	var pw: int = int(panel.size.x)
	var ph: int = int(panel.size.y)
	Style.draw_menu_panel(ci, px, py, pw, ph)
	var cx: int = int(Data.WIDTH / 2.0)
	PixelFont.draw_outlined(ci, "OPTIONS", cx, py + 7, Data.rgb(0xFFE2A8), Data.rgb(0x1A0F26), Data.rgb(0x08050D), 2, PixelFont.ALIGN_CENTER, Data.rgb(0xFFF8E4))
	PixelFont.draw(ci, "REMAP KEYBOARD AND CONTROLLER CONTROLS", cx, py + 24, Data.rgb(0xA99BC2), 1, PixelFont.ALIGN_CENTER)
	PixelFont.draw(ci, "ACTION", px + 24, py + 37, Data.rgb(0x8C82A6))
	PixelFont.draw(ci, "KEYBOARD", 246, py + 37, Data.rgb(0x8C82A6))
	PixelFont.draw(ci, "CONTROLLER", 384, py + 37, Data.rgb(0x8C82A6))
	D.h_line(ci, px + 14, 55, pw - 28, Data.rgb(COLOR_DIVIDER))
	var controls = g.controls
	var capturing: int = int(controls.capturing_action)
	var action_count: int = Data.options_action_count()
	for i in range(action_count):
		var row: Rect2 = Data.options_row_rect(i)
		var rx: int = int(row.position.x)
		var ry: int = int(row.position.y)
		var rw: int = int(row.size.x)
		var rh: int = int(row.size.y)
		var selected: bool = int(g.menu_selection) == i and capturing < 0
		var hovered: bool = int(g.menu_hover) == i and capturing < 0
		var is_capturing: bool = capturing == i
		if selected or is_capturing:
			D.rect(ci, rx, ry, rw, rh - 1, Data.rgb(0x2E2046))
			D.h_line(ci, rx + 2, ry, rw - 4, Data.rgb(0x5A4378))
		elif hovered:
			D.rect(ci, rx, ry, rw, rh - 1, Data.rgb(0x241A38))
		var action_id: String = str(Data.CONTROL_ACTIONS[i]["id"])
		var label: String = str(Data.CONTROL_ACTIONS[i]["label"])
		var ty: int = ry + 2
		var label_color: Color = Data.rgb(0xFFF4D0) if (selected or is_capturing) else Data.rgb(0xFFD98A)
		PixelFont.draw(ci, label, rx + 12, ty, label_color, 1, PixelFont.ALIGN_LEFT, Data.rgb(COLOR_TEXT_SHADOW))
		if is_capturing:
			var dots: String = "." if int(g.ui_time * 4.0) % 2 == 0 else ""
			PixelFont.draw(ci, "PRESS KEY OR BUTTON" + dots, 246, ty, Data.rgb(COLOR_GOLD_LIGHT), 1, PixelFont.ALIGN_LEFT, Data.rgb(COLOR_TEXT_SHADOW))
		else:
			var key_color: Color = Data.rgb(0xFFE4B0) if selected else Data.rgb(0xE8E0F2)
			var pad_color: Color = Data.rgb(0xFFE4B0) if selected else Data.rgb(0xC8E8E4)
			PixelFont.draw(ci, controls.keys_text(action_id), 246, ty, key_color, 1, PixelFont.ALIGN_LEFT, Data.rgb(COLOR_TEXT_SHADOW))
			PixelFont.draw(ci, controls.buttons_text(action_id), 384, ty, pad_color, 1, PixelFont.ALIGN_LEFT, Data.rgb(COLOR_TEXT_SHADOW))
	D.h_line(ci, px + 14, 205, pw - 28, Data.rgb(COLOR_DIVIDER))
	if capturing >= 0:
		PixelFont.draw(ci, "PRESS A KEY OR BUTTON  -  ESC CANCELS", cx, 210, Data.rgb(COLOR_GOLD_LIGHT), 1, PixelFont.ALIGN_CENTER, Data.rgb(COLOR_TEXT_SHADOW))
	else:
		PixelFont.draw(ci, "SELECT A CONTROL, THEN PRESS CONFIRM TO REBIND", cx, 210, Data.rgb(0x8C82A6), 1, PixelFont.ALIGN_CENTER)
	var reset_idx: int = Data.options_reset_index()
	var back_idx: int = Data.options_back_index()
	Style.draw_menu_button(ci, Data.OPTIONS_RESET_RECT, "RESET DEFAULTS", int(g.menu_selection) == reset_idx, int(g.menu_hover) == reset_idx)
	Style.draw_menu_button(ci, Data.OPTIONS_BACK_RECT, "BACK", int(g.menu_selection) == back_idx, int(g.menu_hover) == back_idx)

static func render_areas_menu(ci: CanvasItem, g) -> void:
	D.blend_rect(ci, 0, 0, Data.WIDTH, Data.HEIGHT, Data.rgb(COLOR_OVERLAY_DARK), 150)
	Style.draw_menu_panel(ci, 90, 26, 300, 224)
	var cx: int = int(Data.WIDTH / 2.0)
	PixelFont.draw_outlined(ci, "AREAS", cx, 38, Data.rgb(0xFFE2A8), Data.rgb(0x1A0F26), Data.rgb(0x08050D), 3, PixelFont.ALIGN_CENTER, Data.rgb(0xFFF8E4))
	PixelFont.draw(ci, "SELECT AN AREA, THEN A LEVEL", cx, 67, Data.rgb(0xA99BC2), 1, PixelFont.ALIGN_CENTER)
	D.h_line(ci, 112, 78, 256, Data.rgb(COLOR_DIVIDER))

	var items: Array = Data.areas_menu_items(g.menu_area_expanded)
	for i in range(items.size()):
		var item: Dictionary = items[i]
		var item_type: String = str(item["type"])
		var selected: bool = int(g.menu_selection) == i
		var hovered: bool = int(g.menu_hover) == i
		var r: Rect2 = Data.areas_menu_rect(i, g.menu_area_expanded)

		if item_type == "level":
			# Indented level row (smaller, nested under an area).
			var label: String = "  " + str(item["label"])
			Style.draw_menu_button(ci, r, label, selected, hovered)
		elif item_type == "area":
			var area_index: int = int(item["area"])
			var expanded: bool = int(g.menu_area_expanded) == area_index
			var prefix: String = "- " if expanded else "+ "
			Style.draw_menu_button(ci, r, prefix + str(item["label"]), selected, hovered)
		else:
			Style.draw_menu_button(ci, r, str(item["label"]), selected, hovered)

	PixelFont.draw(ci, "ESC - BACK", cx, 232, Data.rgb(0x8C82A6), 1, PixelFont.ALIGN_CENTER)

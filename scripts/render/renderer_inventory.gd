extends RefCounted
# Item artwork helpers, inventory screens and stats overlay.

const Data = preload("res://scripts/data.gd")
const D = preload("res://scripts/draw.gd")
const PixelFont = preload("res://scripts/pixel_font.gd")
const Assets = preload("res://scripts/render/renderer_assets.gd")
const Style = preload("res://scripts/render/renderer_style.gd")

const COLOR_FRAME_DARK = Style.COLOR_FRAME_DARK
const COLOR_GOLD = Style.COLOR_GOLD
const COLOR_GOLD_DARK = Style.COLOR_GOLD_DARK
const COLOR_GOLD_LIGHT = Style.COLOR_GOLD_LIGHT
const COLOR_DIVIDER = Style.COLOR_DIVIDER
const COLOR_TEXT_SHADOW = Style.COLOR_TEXT_SHADOW
const COLOR_OVERLAY_DARK = Style.COLOR_OVERLAY_DARK

const ARMOR_ICON := [
	".XXXXXXX.",
	"XXXXXXXXX",
	"XX.....XX",
	"XX.....XX",
	"XXXXXXXXX",
	".XXXXXXX.",
	".XX...XX.",
	".XX...XX.",
	".XX...XX.",
	"..X...X..",
]

static func draw_armor_icon(ci: CanvasItem, x: int, y: int, tier: int) -> void:
	if tier == Data.ArmorKind.NO_ARMOR:
		var no_armor_tex: Texture2D = Assets.no_armor_texture()
		if no_armor_tex != null:
			# The supplied 100x100 art has its 15x12 crossed-out armor icon at (37, 41);
			# center it over the old 9x10 icon footprint at (x, y).
			ci.draw_texture_rect(no_armor_tex, Rect2(x - 3 - 37, y - 1 - 41, 100, 100), false, Color(1, 1, 1, 1))
			return
		var dim: Color = Data.rgb(0x5A4E6E)
		var dark: Color = Data.rgb(0x1B132A)
		for ry in range(10):
			var row: String = ARMOR_ICON[ry]
			for rx in range(9):
				if row[rx] == ".":
					continue
				D.px(ci, x + rx, y + ry, dim if (ry <= 1 or rx == 4) else dark)
		D.line(ci, x - 1, y + 9, x + 9, y - 1, Data.rgb(0xB0606A))
		D.line(ci, x, y + 10, x + 10, y, Data.rgb(0x6E3A4A))
		return
	if tier == Data.ArmorKind.STRAWLET:
		var straw_tex: Texture2D = Assets.strawlmet_texture()
		if straw_tex != null:
			# The supplied 100x100 art has its 25x11 hat at (30, 25).
			ci.draw_texture_rect(straw_tex, Rect2(x - 8 - 30, y - 25, 100, 100), false, Color(1, 1, 1, 1))
			return
		D.draw_strawlmet_icon(ci, x - 8, y)
		return
	if tier == Data.ArmorKind.GARB:
		var tex: Texture2D = Assets.leather_set_texture()
		if tex != null:
			# The supplied 100x100 art has its 13x12 Leather Set icon at (25, 37);
			# center it over the old 9x10 icon footprint at (x, y).
			ci.draw_texture_rect(tex, Rect2(x - 2 - 25, y - 1 - 37, 100, 100), false, Color(1, 1, 1, 1))
			return
	elif tier == Data.ArmorKind.MAIL:
		var mail_tex: Texture2D = Assets.iron_mail_texture()
		if mail_tex != null:
			# The supplied 100x100 art has its 15x15 Iron Mail icon at (47, 35);
			# center it over the old 9x10 icon footprint at (x, y).
			ci.draw_texture_rect(mail_tex, Rect2(x - 3 - 47, y - 3 - 35, 100, 100), false, Color(1, 1, 1, 1))
			return
	elif tier == Data.ArmorKind.PLATE:
		var plate_tex: Texture2D = Assets.ember_plate_texture()
		if plate_tex != null:
			# The supplied 100x100 art has its 15x18 Ember Plate icon at (36, 35);
			# center it over the old 9x10 icon footprint at (x, y).
			ci.draw_texture_rect(plate_tex, Rect2(x - 3 - 36, y - 4 - 35, 100, 100), false, Color(1, 1, 1, 1))
			return
	var main: Color
	var hi: Color
	var dark: Color
	var trim: Color
	match tier:
		Data.ArmorKind.MAIL:
			main = Data.rgb(0x8FA0B8); hi = Data.rgb(0xD8E4F0); dark = Data.rgb(0x566680); trim = Data.rgb(0xC9A45C)
		Data.ArmorKind.PLATE:
			main = Data.rgb(0xD9824A); hi = Data.rgb(0xFFE0A0); dark = Data.rgb(0x8A3F34); trim = Data.rgb(0xFFC56A)
		_:
			main = Data.rgb(0xA87F5E); hi = Data.rgb(0xE2C29C); dark = Data.rgb(0x6B5140); trim = Data.rgb(0xD9A45C)
	for ry in range(10):
		var row: String = ARMOR_ICON[ry]
		for rx in range(9):
			var ch: String = row[rx]
			if ch == ".":
				continue
			var c: Color = main
			if ry <= 1 or rx == 4:
				c = hi
			if ry >= 6:
				c = dark
			if ry == 4 and (rx <= 1 or rx >= 7 or rx == 4):
				c = trim
			D.px(ci, x + rx, y + ry, c)

static func draw_equipment_icon(ci: CanvasItem, slot: int, item: int, center_x: int, center_y: int) -> void:
	if slot == Data.EquipSlot.WEAPON:
		if item == Data.WeaponKind.WORN_BLADE:
			Assets.draw_worn_blade_icon(ci, center_x - 5, center_y - 5)
		elif item == Data.WeaponKind.FIST:
			Assets.draw_fist_icon(ci, center_x - 5, center_y - 7)
		else:
			Assets.draw_emberbrand_icon(ci, center_x - 8, center_y - 10)
	elif slot == Data.EquipSlot.SHIELD:
		if item == Data.ShieldKind.NO_SHIELD:
			Assets.draw_no_shield_icon(ci, center_x - 5, center_y - 5)
		elif item == Data.ShieldKind.PLAIN_SHIELD:
			Assets.draw_plain_shield_icon(ci, center_x - 5, center_y - 6)
		else:
			Assets.draw_aegis_core_icon(ci, center_x - 6, center_y - 6)
	else:
		draw_armor_icon(ci, center_x - 4, center_y - 5, item)

static func item_art_bounds(slot: int, item: int) -> Vector2i:
	match slot:
		Data.EquipSlot.WEAPON:
			match item:
				Data.WeaponKind.WORN_BLADE:
					return Vector2i(11, 11)
				Data.WeaponKind.EMBERBRAND:
					return Vector2i(16, 20)
				Data.WeaponKind.FIST:
					return Vector2i(10, 15)
		Data.EquipSlot.SHIELD:
			match item:
				Data.ShieldKind.PLAIN_SHIELD:
					return Vector2i(11, 13)
				Data.ShieldKind.AEGIS_CORE:
					return Vector2i(13, 12)
				Data.ShieldKind.NO_SHIELD:
					return Vector2i(11, 11)
				_:
					return Vector2i(12, 12)
		Data.EquipSlot.ARMOR:
			match item:
				Data.ArmorKind.GARB:
					return Vector2i(13, 12)
				Data.ArmorKind.MAIL:
					return Vector2i(15, 15)
				Data.ArmorKind.PLATE:
					return Vector2i(15, 18)
				Data.ArmorKind.NO_ARMOR:
					return Vector2i(15, 12)
				Data.ArmorKind.STRAWLET:
					return Vector2i(25, 11)
				_:
					return Vector2i(12, 12)
	return Vector2i(12, 12)

static func item_preview_scale(slot: int, item: int) -> int:
	var bounds: Vector2i = item_art_bounds(slot, item)
	# Integer upscaling keeps every source pixel crisp inside the compact preview case.
	return maxi(1, mini(60 / bounds.x, 40 / bounds.y))

static func item_grid_scale(slot: int, item: int) -> int:
	# 1:1 source pixels keep the compact grid icons crisp and consistent.
	return 1

static func item_texture_rect(slot: int, item: int) -> Rect2:
	match slot:
		Data.EquipSlot.WEAPON:
			match item:
				Data.WeaponKind.WORN_BLADE:
					return Rect2(52, 18, 11, 11)
				Data.WeaponKind.EMBERBRAND:
					return Rect2(39, 34, 16, 20)
				Data.WeaponKind.FIST:
					return Rect2(52, 32, 10, 15)
		Data.EquipSlot.SHIELD:
			match item:
				Data.ShieldKind.PLAIN_SHIELD:
					return Rect2(65, 28, 11, 13)
				Data.ShieldKind.NO_SHIELD:
					return Rect2(35, 17, 11, 11)
				_:
					return Rect2(50, 46, 13, 12)
		Data.EquipSlot.ARMOR:
			match item:
				Data.ArmorKind.GARB:
					return Rect2(25, 37, 13, 12)
				Data.ArmorKind.MAIL:
					return Rect2(47, 35, 15, 15)
				Data.ArmorKind.PLATE:
					return Rect2(36, 35, 15, 18)
				Data.ArmorKind.NO_ARMOR:
					return Rect2(37, 41, 15, 12)
				Data.ArmorKind.STRAWLET:
					return Rect2(30, 25, 25, 11)
	return Rect2()

static func item_texture(slot: int, item: int) -> Texture2D:
	if slot == Data.EquipSlot.WEAPON:
		match item:
			Data.WeaponKind.WORN_BLADE:
				return Assets.worn_blade_texture()
			Data.WeaponKind.EMBERBRAND:
				return Assets.emberbrand_texture()
			Data.WeaponKind.FIST:
				return Assets.fist_texture()
		return null
	if slot == Data.EquipSlot.SHIELD:
		match item:
			Data.ShieldKind.PLAIN_SHIELD:
				return Assets.plain_shield_texture()
			Data.ShieldKind.AEGIS_CORE:
				return Assets.aegis_core_texture()
			Data.ShieldKind.NO_SHIELD:
				return Assets.no_shield_texture()
		return null
	match item:
		Data.ArmorKind.GARB:
			return Assets.leather_set_texture()
		Data.ArmorKind.MAIL:
			return Assets.iron_mail_texture()
		Data.ArmorKind.PLATE:
			return Assets.ember_plate_texture()
		Data.ArmorKind.NO_ARMOR:
			return Assets.no_armor_texture()
		Data.ArmorKind.STRAWLET:
			return Assets.strawlmet_texture()
	return null

static func _scaled_px(ci: CanvasItem, ax: int, ay: int, x: int, y: int, s: int, c: Color) -> void:
	D.rect(ci, ax + x * s, ay + y * s, s, s, c)

static func _scaled_rect(ci: CanvasItem, ax: int, ay: int, x: int, y: int, w: int, h: int, s: int, c: Color) -> void:
	D.rect(ci, ax + x * s, ay + y * s, w * s, h * s, c)

static func draw_no_shield_art(ci: CanvasItem, ax: int, ay: int, s: int) -> void:
	var tex: Texture2D = Assets.no_shield_texture()
	if tex != null:
		# The supplied 100x100 art has its 11x11 crossed-out shield at (35, 17).
		ci.draw_texture_rect_region(tex, Rect2(ax, ay, 11 * s, 11 * s), Rect2(35, 17, 11, 11))
		return
	# Fallback procedural art when the image asset is missing.
	var dim: Color = Data.rgb(0x5A4E6E)
	var dark: Color = Data.rgb(0x1B132A)
	_scaled_rect(ci, ax, ay, 2, 0, 7, 8, s, dark)
	_scaled_rect(ci, ax, ay, 3, 8, 5, 1, s, dark)
	_scaled_rect(ci, ax, ay, 4, 9, 3, 1, s, dark)
	_scaled_px(ci, ax, ay, 5, 10, s, dark)
	_scaled_rect(ci, ax, ay, 2, 0, 1, 8, s, dim)
	_scaled_rect(ci, ax, ay, 8, 0, 1, 8, s, dim)
	_scaled_rect(ci, ax, ay, 2, 0, 7, 1, s, dim)
	_scaled_rect(ci, ax, ay, 3, 8, 5, 1, s, dim)
	for i in range(11):
		_scaled_px(ci, ax, ay, i, 10 - i, s, Data.rgb(0xB0606A))
	for i in range(11):
		_scaled_px(ci, ax, ay, 1 + i, 10 - i, s, Data.rgb(0x6E3A4A))

static func draw_no_armor_art(ci: CanvasItem, ax: int, ay: int, s: int) -> void:
	var tex: Texture2D = Assets.no_armor_texture()
	if tex != null:
		# The supplied 100x100 art has its 15x12 crossed-out armor icon at (37, 41).
		ci.draw_texture_rect_region(tex, Rect2(ax, ay, 15 * s, 12 * s), Rect2(37, 41, 15, 12))
		return
	# Fallback procedural art when the image asset is missing.
	var main: Color = Data.rgb(0x5A4E6E)
	var dark: Color = Data.rgb(0x1B132A)
	for ry in range(10):
		var row: String = ARMOR_ICON[ry]
		for rx in range(9):
			if row[rx] == ".":
				continue
			_scaled_px(ci, ax, ay, 1 + rx, 1 + ry, s, main if (ry <= 1 or rx == 4) else dark)
	for i in range(11):
		_scaled_px(ci, ax, ay, i, 10 - i, s, Data.rgb(0xB0606A))
	for i in range(11):
		_scaled_px(ci, ax, ay, 1 + i, 11 - i, s, Data.rgb(0x6E3A4A))

static func draw_item_art_centered(ci: CanvasItem, slot: int, item: int, cx: int, cy: int, scale: int) -> void:
	var bounds: Vector2i = item_art_bounds(slot, item)
	var w: int = bounds.x * scale
	var h: int = bounds.y * scale
	var ax: int = cx - int(w / 2.0)
	var ay: int = cy - int(h / 2.0)
	if slot == Data.EquipSlot.SHIELD and item == Data.ShieldKind.NO_SHIELD:
		draw_no_shield_art(ci, ax, ay, scale)
		return
	if slot == Data.EquipSlot.ARMOR and item == Data.ArmorKind.NO_ARMOR:
		draw_no_armor_art(ci, ax, ay, scale)
		return
	var tex: Texture2D = item_texture(slot, item)
	if tex != null:
		ci.draw_texture_rect_region(tex, Rect2(ax, ay, w, h), item_texture_rect(slot, item))
		return
	# Fallback to the procedural icons if an image asset is missing.
	if slot == Data.EquipSlot.WEAPON:
		if item == Data.WeaponKind.WORN_BLADE:
			D.draw_sword_icon(ci, ax, ay, false)
		else:
			D.draw_sword_icon(ci, ax, ay, true)
	elif slot == Data.EquipSlot.SHIELD:
		D.draw_shield_icon(ci, ax, ay, item == Data.ShieldKind.AEGIS_CORE)
	else:
		draw_armor_icon(ci, ax + int(w / 2.0) - 4, ay + int(h / 2.0) - 5, item)

static func draw_inventory_tab(ci: CanvasItem, slot: int, selected: bool, hovered: bool) -> void:
	var r: Rect2 = Data.inventory_tab_draw_rect(slot, selected)
	var x: int = int(r.position.x)
	var y: int = int(r.position.y)
	var w: int = int(r.size.x)
	var h: int = int(r.size.y)
	var label: String = str(Data.INVENTORY_TAB_LABELS[slot])
	var label_scale: int = 2 if PixelFont.width(label, 2) <= w - 8 else 1
	var label_y: int = y + int((h - PixelFont.height(label_scale)) / 2.0)
	var cx: int = x + int(w / 2.0)
	D.rect(ci, x - 1, y - 1, w + 2, h + 2, Data.rgb(COLOR_FRAME_DARK))
	if selected:
		# Enlarged, gold-lit tab for the active category.
		D.rect(ci, x, y, w, h, Data.rgb(COLOR_GOLD))
		D.rect(ci, x + 1, y + 1, w - 2, h - 2, Data.rgb(COLOR_GOLD_LIGHT))
		D.rect(ci, x + 2, y + 2, w - 4, h - 4, Data.rgb(0x3A2848))
		D.gradient_rect(ci, x + 3, y + 3, w - 6, h - 6, Data.rgb(0x4C3560), Data.rgb(0x2A1D3C))
		D.h_line(ci, x + 5, y + 5, w - 10, Data.rgb(0xFFF4CC))
		D.h_line(ci, x + 5, y + h - 6, w - 10, Data.rgb(COLOR_GOLD_DARK))
		PixelFont.draw(ci, label, cx, label_y, Data.rgb(0xFFF4D0), label_scale, PixelFont.ALIGN_CENTER, Data.rgb(COLOR_TEXT_SHADOW))
		# A small notch underlines the active tab and points toward its grid.
		D.rect(ci, cx - 5, y + h - 1, 11, 1, Data.rgb(COLOR_GOLD_LIGHT))
		D.rect(ci, cx - 3, y + h, 7, 1, Data.rgb(COLOR_GOLD_LIGHT))
		D.rect(ci, cx - 1, y + h + 1, 3, 1, Data.rgb(COLOR_GOLD_LIGHT))
	else:
		D.rect(ci, x, y, w, h, Data.rgb(0xC99A56) if hovered else Data.rgb(0x4E3E6C))
		D.rect(ci, x + 1, y + 1, w - 2, h - 2, Data.rgb(0x2A2040) if hovered else Data.rgb(0x1B132A))
		D.h_line(ci, x + 4, y + 3, w - 8, Data.rgb(0x4A3866) if hovered else Data.rgb(0x30244A))
		PixelFont.draw(ci, label, cx, label_y, Data.rgb(0xFFF0C8) if hovered else Data.rgb(0xC0B0DA), label_scale, PixelFont.ALIGN_CENTER, Data.rgb(COLOR_TEXT_SHADOW))

static func draw_inventory_page_tab(ci: CanvasItem, index: int, selected: bool, hovered: bool) -> void:
	var r: Rect2 = Data.inventory_page_rect(index)
	var x: int = int(r.position.x)
	var y: int = int(r.position.y)
	var w: int = int(r.size.x)
	var h: int = int(r.size.y)
	var label: String = str(Data.INVENTORY_MENU_OPTIONS[index])
	var label_scale: int = 2 if PixelFont.width(label, 2) <= w - 8 else 1
	var label_y: int = y + int((h - PixelFont.height(label_scale)) / 2.0)
	var cx: int = x + int(w / 2.0)
	D.rect(ci, x - 1, y - 1, w + 2, h + 2, Data.rgb(COLOR_FRAME_DARK))
	if selected:
		D.rect(ci, x, y, w, h, Data.rgb(COLOR_GOLD))
		D.rect(ci, x + 1, y + 1, w - 2, h - 2, Data.rgb(COLOR_GOLD_LIGHT))
		D.rect(ci, x + 2, y + 2, w - 4, h - 4, Data.rgb(0x3A2848))
		D.gradient_rect(ci, x + 3, y + 3, w - 6, h - 6, Data.rgb(0x4C3560), Data.rgb(0x2A1D3C))
		D.h_line(ci, x + 5, y + 4, w - 10, Data.rgb(0xFFF4CC))
		PixelFont.draw(ci, label, cx, label_y, Data.rgb(0xFFF4D0), label_scale, PixelFont.ALIGN_CENTER, Data.rgb(COLOR_TEXT_SHADOW))
		# The active page tab connects visually to the panel below.
		D.rect(ci, cx - 7, y + h - 1, 15, 1, Data.rgb(COLOR_GOLD_LIGHT))
		D.rect(ci, cx - 4, y + h, 9, 1, Data.rgb(COLOR_GOLD_LIGHT))
		D.rect(ci, cx - 1, y + h + 1, 3, 1, Data.rgb(COLOR_GOLD_LIGHT))
	else:
		D.rect(ci, x, y, w, h, Data.rgb(0xC99A56) if hovered else Data.rgb(0x4E3E6C))
		D.rect(ci, x + 1, y + 1, w - 2, h - 2, Data.rgb(0x2A2040) if hovered else Data.rgb(0x1B132A))
		D.h_line(ci, x + 4, y + 3, w - 8, Data.rgb(0x4A3866) if hovered else Data.rgb(0x30244A))
		PixelFont.draw(ci, label, cx, label_y, Data.rgb(0xFFF0C8) if hovered else Data.rgb(0xC0B0DA), label_scale, PixelFont.ALIGN_CENTER, Data.rgb(COLOR_TEXT_SHADOW))

static func draw_inventory_nav(ci: CanvasItem, g) -> void:
	var active_index: int = 0 if int(g.inventory_page) == Data.InventoryPage.INVENTORY else 1
	for i in range(Data.INVENTORY_MENU_OPTIONS.size()):
		draw_inventory_page_tab(ci, i, i == active_index, int(g.inventory_menu_hover) == i)

static func draw_inventory_description_box(ci: CanvasItem, g, slot: int, item: int) -> void:
	var text: String = Data.equipment_short_description(slot, item)
	if text == "":
		return
	var hovered: bool = bool(g.inventory_hover_description)
	if bool(g.inventory_description_open):
		var r: Rect2 = Data.inventory_description_box_rect()
		var bx: int = int(r.position.x)
		var by: int = int(r.position.y)
		var bw: int = int(r.size.x)
		var bh: int = int(r.size.y)
		D.rect(ci, bx - 2, by - 2, bw + 4, bh + 4, Data.rgb(COLOR_FRAME_DARK))
		D.rect(ci, bx, by, bw, bh, Data.rgb(0x1A1226))
		D.rect(ci, bx + 1, by + 1, bw - 2, bh - 2, Data.rgb(0x241A38))
		D.h_line(ci, bx, by, bw, Data.rgb(COLOR_GOLD_LIGHT) if hovered else Data.rgb(COLOR_GOLD))
		D.h_line(ci, bx, by + bh - 1, bw, Data.rgb(COLOR_GOLD_DARK))
		D.v_line(ci, bx, by, bh, Data.rgb(COLOR_GOLD_LIGHT) if hovered else Data.rgb(COLOR_GOLD))
		D.v_line(ci, bx + bw - 1, by, bh, Data.rgb(COLOR_GOLD_LIGHT) if hovered else Data.rgb(COLOR_GOLD))
		var lines: Array = wrap_inventory_text(text, 36)
		for i in range(mini(lines.size(), 2)):
			PixelFont.draw(ci, str(lines[i]), bx + 4, by + 4 + i * 8, Data.rgb(0xFFF4D0), 1, PixelFont.ALIGN_LEFT, Data.rgb(COLOR_TEXT_SHADOW))
	else:
		var r: Rect2 = Data.inventory_description_toggle_rect()
		var bx: int = int(r.position.x)
		var by: int = int(r.position.y)
		var bw: int = int(r.size.x)
		var bh: int = int(r.size.y)
		D.rect(ci, bx - 1, by - 1, bw + 2, bh + 2, Data.rgb(COLOR_FRAME_DARK))
		D.rect(ci, bx, by, bw, bh, Data.rgb(0x3A2848) if hovered else Data.rgb(0x1B132A))
		D.h_line(ci, bx, by, bw, Data.rgb(COLOR_GOLD_LIGHT) if hovered else Data.rgb(COLOR_GOLD))
		D.h_line(ci, bx, by + bh - 1, bw, Data.rgb(COLOR_GOLD_DARK))
		D.v_line(ci, bx, by, bh, Data.rgb(COLOR_GOLD_LIGHT) if hovered else Data.rgb(COLOR_GOLD))
		D.v_line(ci, bx + bw - 1, by, bh, Data.rgb(COLOR_GOLD_LIGHT) if hovered else Data.rgb(COLOR_GOLD))
		PixelFont.draw(ci, "INFO", bx + int(bw / 2.0), by + 4, Data.rgb(0xFFF0C8) if hovered else Data.rgb(0xD8C8EC), 1, PixelFont.ALIGN_CENTER, Data.rgb(COLOR_TEXT_SHADOW))


static func draw_inventory_preview(ci: CanvasItem, g, slot: int, item: int) -> void:
	var r: Rect2 = Data.inventory_preview_rect()
	var rx: int = int(r.position.x)
	var ry: int = int(r.position.y)
	var rw: int = int(r.size.x)
	var rh: int = int(r.size.y)
	var accent: Color = Data.equipment_accent(slot, item)
	# Display case frame.
	D.rect(ci, rx - 2, ry - 2, rw + 4, rh + 4, Data.rgb(COLOR_FRAME_DARK))
	D.rect(ci, rx, ry, rw, rh, Data.rgb(0x1A1226))
	D.gradient_rect(ci, rx + 2, ry + 2, rw - 4, rh - 4, Data.rgb(0x2C2142), Data.rgb(0x100B1B))
	D.h_line(ci, rx, ry, rw, Data.rgb(COLOR_GOLD))
	D.h_line(ci, rx, ry + rh - 1, rw, Data.rgb(COLOR_GOLD_DARK))
	D.v_line(ci, rx, ry, rh, Data.rgb(COLOR_GOLD))
	D.v_line(ci, rx + rw - 1, ry, rh, Data.rgb(COLOR_GOLD))
	D.h_line(ci, rx + 3, ry + 3, rw - 6, Data.rgb(0x6E4E35))
	D.h_line(ci, rx + 3, ry + rh - 4, rw - 6, Data.rgb(0x6E4E35))
	for corner in [[rx + 5, ry + 5], [rx + rw - 8, ry + 5], [rx + 5, ry + rh - 8], [rx + rw - 8, ry + rh - 8]]:
		D.rect(ci, int(corner[0]), int(corner[1]), 3, 3, Data.rgb(COLOR_GOLD_LIGHT))
		D.px(ci, int(corner[0]) + 1, int(corner[1]) + 1, Data.rgb(0xFFF8E4))
	var cx: int = rx + int(rw / 2.0)
	var cy: int = ry + int((rh - 20) / 2.0)
	# Accent backlight behind the compact preview item.
	D.glow(ci, cx, cy, 28, accent, 28)
	draw_item_art_centered(ci, slot, item, cx, cy, item_preview_scale(slot, item))
	# Animated glints keep the preview lively while pixels stay on-grid.
	var glint_offsets: Array = [[-78, -18], [80, -20], [74, 14], [-76, 12]]
	var phase: int = int(g.ui_time * 4.0) % 4
	for i in range(glint_offsets.size()):
		var step: int = (phase + i) % 4
		if step > 1:
			continue
		var gx: int = cx + int(glint_offsets[i][0])
		var gy: int = cy + int(glint_offsets[i][1])
		var a: Color = Data.with_alpha(Data.rgb(0xFFFFFF), 235 if step == 0 else 120)
		var a2: Color = Data.with_alpha(accent, 190 if step == 0 else 90)
		D.px(ci, gx, gy, a)
		D.px(ci, gx - 1, gy, a2)
		D.px(ci, gx + 1, gy, a2)
		D.px(ci, gx, gy - 1, a2)
		D.px(ci, gx, gy + 1, a2)

static func wrap_inventory_text(text: String, max_chars: int) -> Array:
	var lines: Array = []
	var current: String = ""
	for word in text.split(" ", false):
		var w: String = str(word)
		if current == "":
			current = w
		elif current.length() + 1 + w.length() <= max_chars:
			current += " " + w
		else:
			lines.append(current)
			current = w
	if current != "":
		lines.append(current)
	return lines

static func draw_inventory_detail(ci: CanvasItem, slot: int, item: int, current_item: int) -> void:
	var r: Rect2 = Data.inventory_detail_rect()
	var rx: int = int(r.position.x)
	var ry: int = int(r.position.y)
	var rw: int = int(r.size.x)
	var rh: int = int(r.size.y)
	D.rect(ci, rx - 2, ry - 2, rw + 4, rh + 4, Data.rgb(COLOR_FRAME_DARK))
	D.rect(ci, rx, ry, rw, rh, Data.rgb(0x1A1226))
	D.rect(ci, rx + 2, ry + 2, rw - 4, rh - 4, Data.rgb(0x151022))
	D.h_line(ci, rx, ry, rw, Data.rgb(COLOR_GOLD))
	D.h_line(ci, rx, ry + rh - 1, rw, Data.rgb(COLOR_GOLD_DARK))
	D.v_line(ci, rx, ry, rh, Data.rgb(COLOR_GOLD))
	D.v_line(ci, rx + rw - 1, ry, rh, Data.rgb(COLOR_GOLD))
	for corner in [[rx + 4, ry + 4], [rx + rw - 7, ry + 4]]:
		D.rect(ci, int(corner[0]), int(corner[1]), 3, 3, Data.rgb(COLOR_GOLD))
	var left: int = rx + 8
	var right: int = rx + rw - 8
	var text_w: int = right - left
	var equipped: bool = item == current_item
	PixelFont.draw(ci, Data.equipment_name(slot, item), left, ry + 7, Data.rgb(0xFFE2A8), 1, PixelFont.ALIGN_LEFT, Data.rgb(COLOR_TEXT_SHADOW))
	PixelFont.draw(ci, "EQUIPPED" if equipped else "OWNED", right, ry + 7, Data.rgb(0x9BE8B0) if equipped else Data.rgb(0x9A8CB8), 1, PixelFont.ALIGN_RIGHT, Data.rgb(COLOR_TEXT_SHADOW))
	D.h_line(ci, left, ry + 16, text_w, Data.rgb(COLOR_DIVIDER))
	# Stats block. Weapons show four rows (physical, magical, range, speed).
	PixelFont.draw(ci, "STATS", left, ry + 20, Data.rgb(COLOR_GOLD), 1, PixelFont.ALIGN_LEFT, Data.rgb(COLOR_TEXT_SHADOW))
	var stats: Array = Data.equipment_stats(slot, item)
	for i in range(mini(stats.size(), 4)):
		var row: Array = stats[i]
		var label_text: String = str(row[0])
		var value_text: String = str(row[1])
		var row_y: int = ry + 29 + i * 9
		PixelFont.draw(ci, label_text, left, row_y, Data.rgb(0xB8ABD0), 1, PixelFont.ALIGN_LEFT, Data.rgb(COLOR_TEXT_SHADOW))
		PixelFont.draw(ci, value_text, right, row_y, Data.rgb(0xFFF4D0), 1, PixelFont.ALIGN_RIGHT, Data.rgb(COLOR_TEXT_SHADOW))
		var dot_x: int = left + PixelFont.width(label_text) + 5
		var dot_end: int = right - PixelFont.width(value_text) - 5
		while dot_x <= dot_end:
			D.px(ci, dot_x, row_y + 6, Data.rgb(COLOR_DIVIDER))
			dot_x += 3
	var ability_name: String = Data.equipment_ability_name(slot, item)
	var ability_text: String = Data.equipment_ability(slot, item)
	if ability_name != "" or ability_text != "":
		D.h_line(ci, left, ry + 65, text_w, Data.rgb(COLOR_DIVIDER))
		# Special ability block.
		PixelFont.draw(ci, "SPECIAL ABILITY", left, ry + 68, Data.rgb(COLOR_GOLD), 1, PixelFont.ALIGN_LEFT, Data.rgb(COLOR_TEXT_SHADOW))
		PixelFont.draw(ci, ability_name, left, ry + 77, Data.rgb(0xFFF0C8), 1, PixelFont.ALIGN_LEFT, Data.rgb(COLOR_TEXT_SHADOW))
		var wrap_chars: int = maxi(8, int((text_w + 1) / 6))
		var ability_lines: Array = wrap_inventory_text(ability_text, wrap_chars)
		for i in range(mini(ability_lines.size(), 3)):
			PixelFont.draw(ci, str(ability_lines[i]), left, ry + 87 + i * 9, Data.rgb(0xC8E8E4), 1, PixelFont.ALIGN_LEFT, Data.rgb(COLOR_TEXT_SHADOW))

static func draw_inventory_primary_button(ci: CanvasItem, rect: Rect2, label: String, hovered: bool) -> void:
	var bx: int = int(rect.position.x)
	var by: int = int(rect.position.y)
	var bw: int = int(rect.size.x)
	var bh: int = int(rect.size.y)
	D.rect(ci, bx - 2, by - 2, bw + 4, bh + 4, Data.rgb(COLOR_FRAME_DARK))
	D.rect(ci, bx - 1, by - 1, bw + 2, bh + 2, Data.rgb(0xFFF0C0) if hovered else Data.rgb(COLOR_GOLD))
	D.rect(ci, bx, by, bw, bh, Data.rgb(COLOR_GOLD) if hovered else Data.rgb(0xB98543))
	D.rect(ci, bx + 1, by + 1, bw - 2, bh - 2, Data.rgb(0x4C3560) if hovered else Data.rgb(0x33234C))
	D.h_line(ci, bx + 3, by + 2, bw - 6, Data.rgb(0x6B4F7A))
	D.rect(ci, bx + 5, by + int((bh - 3) / 2.0), 3, 3, Data.rgb(COLOR_GOLD_LIGHT))
	PixelFont.draw(ci, label, bx + int(bw / 2.0), by + int((bh - PixelFont.height(1)) / 2.0), Data.rgb(0xFFF8E4) if hovered else Data.rgb(0xFFF0D0), 1, PixelFont.ALIGN_CENTER, Data.rgb(COLOR_TEXT_SHADOW))

static func draw_inventory_equipped_button(ci: CanvasItem, rect: Rect2, label: String) -> void:
	var bx: int = int(rect.position.x)
	var by: int = int(rect.position.y)
	var bw: int = int(rect.size.x)
	var bh: int = int(rect.size.y)
	D.rect(ci, bx - 2, by - 2, bw + 4, bh + 4, Data.rgb(COLOR_FRAME_DARK))
	D.rect(ci, bx - 1, by - 1, bw + 2, bh + 2, Data.rgb(0x3F6350))
	D.rect(ci, bx, by, bw, bh, Data.rgb(0x5E9A78))
	D.rect(ci, bx + 1, by + 1, bw - 2, bh - 2, Data.rgb(0x1D2F28))
	D.rect(ci, bx + 5, by + int((bh - 3) / 2.0), 3, 3, Data.rgb(0xBFE8CC))
	PixelFont.draw(ci, label, bx + int(bw / 2.0), by + int((bh - PixelFont.height(1)) / 2.0), Data.rgb(0xC8F2D6), 1, PixelFont.ALIGN_CENTER, Data.rgb(COLOR_TEXT_SHADOW))

static func choice_item_scale(slot: int, item: int) -> int:
	var bounds: Vector2i = item_art_bounds(slot, item)
	return maxi(1, mini(3, mini(48 / bounds.x, 46 / bounds.y)))

static func render_inventory_choice_overlay(ci: CanvasItem, g) -> void:
	render_inventory_overlay(ci, g)

static func draw_flames_counter(ci: CanvasItem, g) -> void:
	var text: String = "%s %d" % ["FLAMES", g.flame_count()]
	var tw: int = PixelFont.width(text)
	var right: int = Data.WIDTH - 16
	var text_x: int = right - tw
	Assets.draw_flames_icon(ci, text_x - 14, 16)
	PixelFont.draw(ci, text, text_x, 19, Data.rgb(0xFFD08A), 1, PixelFont.ALIGN_LEFT, Data.rgb(COLOR_TEXT_SHADOW))


static func render_stats_overlay(ci: CanvasItem, g) -> void:
	D.blend_rect(ci, 0, 0, Data.WIDTH, Data.HEIGHT, Data.rgb(COLOR_OVERLAY_DARK), 196)
	var panel: Rect2 = Data.inventory_panel_rect()
	Style.draw_menu_panel(ci, int(panel.position.x), int(panel.position.y), int(panel.size.x), int(panel.size.y))
	draw_inventory_nav(ci, g)
	var spark_count: int = g.player.progression.spark_count()
	Assets.draw_spark_icon(ci, 20, 19)
	PixelFont.draw(ci, "%s %d" % [Data.SPARK_NAME, spark_count], 32, 19, Data.rgb(0xFFF0A0), 1, PixelFont.ALIGN_LEFT, Data.rgb(COLOR_TEXT_SHADOW))
	var rx := 22
	var ry := 42
	var rw := 442
	var rh := 196
	D.rect(ci, rx - 2, ry - 2, rw + 4, rh + 4, Data.rgb(COLOR_FRAME_DARK))
	D.rect(ci, rx, ry, rw, rh, Data.rgb(0x1A1226))
	D.rect(ci, rx + 2, ry + 2, rw - 4, rh - 4, Data.rgb(0x151022))
	D.h_line(ci, rx, ry, rw, Data.rgb(COLOR_GOLD))
	D.h_line(ci, rx, ry + rh - 1, rw, Data.rgb(COLOR_GOLD_DARK))
	D.v_line(ci, rx, ry, rh, Data.rgb(COLOR_GOLD))
	D.v_line(ci, rx + rw - 1, ry, rh, Data.rgb(COLOR_GOLD))
	for corner in [[rx + 4, ry + 4], [rx + rw - 7, ry + 4], [rx + 4, ry + rh - 7], [rx + rw - 7, ry + rh - 7]]:
		D.rect(ci, int(corner[0]), int(corner[1]), 3, 3, Data.rgb(COLOR_GOLD))
	var progression = g.player.progression
	var left: int = rx + 14
	var right: int = rx + rw - 14
	var bar_w: int = right - left
	var active_index: int = int(g.inventory_stats_hover)
	if active_index < 0:
		active_index = int(g.inventory_stats_index)
	active_index = clampi(active_index, 0, Data.Progression.STAT_COUNT - 1)
	for i in range(Data.Progression.STAT_COUNT):
		var entry = progression.get_stat(i)
		if entry == null:
			continue
		var rr: Rect2 = Data.inventory_stats_row_rect(i)
		var row_y: int = int(rr.position.y) + 2
		if i == active_index:
			D.blend_rect(ci, int(rr.position.x), int(rr.position.y), int(rr.size.x), int(rr.size.y) - 2, Data.rgb(0x4C3560), 120)
			D.rect(ci, left - 6, row_y - 1, 3, 15, Data.rgb(COLOR_GOLD_LIGHT))
		PixelFont.draw(ci, entry.label, left, row_y, Data.rgb(COLOR_GOLD), 1, PixelFont.ALIGN_LEFT, Data.rgb(COLOR_TEXT_SHADOW))
		var value_text: String = Data.Progression.format_stat_value(entry.current_value())
		PixelFont.draw(ci, value_text, right, row_y, Data.rgb(0xFFF4D0), 1, PixelFont.ALIGN_RIGHT, Data.rgb(COLOR_TEXT_SHADOW))
		var detail: String = "+%s   LEVEL %d/%d" % [
			Data.Progression.format_stat_value(entry.increment),
			entry.upgrade_level,
			entry.max_upgrade_level,
		]
		PixelFont.draw(ci, detail, left, row_y + 8, Data.rgb(0xB8ABD0), 1, PixelFont.ALIGN_LEFT, Data.rgb(COLOR_TEXT_SHADOW))
		var bar_y: int = row_y + 16
		D.rect(ci, left, bar_y, bar_w, 3, Data.rgb(0x261D33))
		var ratio: float = float(entry.upgrade_level) / float(maxi(1, entry.max_upgrade_level))
		var fill_w: int = roundi(float(bar_w) * clampf(ratio, 0.0, 1.0))
		if fill_w > 0:
			D.rect(ci, left, bar_y, fill_w, 3, Data.rgb(COLOR_GOLD))
			D.h_line(ci, left, bar_y, fill_w, Data.rgb(COLOR_GOLD_LIGHT))
		if i < Data.Progression.STAT_COUNT - 1:
			D.h_line(ci, left, int(rr.position.y) + 21, bar_w, Data.rgb(COLOR_DIVIDER))
	# Effect tooltip for the hovered or selected stat.
	var tooltip := Rect2(30, 188, 430, 44)
	var tx: int = int(tooltip.position.x)
	var ty: int = int(tooltip.position.y)
	var tw: int = int(tooltip.size.x)
	var th: int = int(tooltip.size.y)
	D.rect(ci, tx - 1, ty - 1, tw + 2, th + 2, Data.rgb(COLOR_FRAME_DARK))
	D.rect(ci, tx, ty, tw, th, Data.rgb(0x1A1226))
	D.rect(ci, tx + 1, ty + 1, tw - 2, th - 2, Data.rgb(0x241A38))
	D.h_line(ci, tx, ty, tw, Data.rgb(COLOR_GOLD))
	D.h_line(ci, tx, ty + th - 1, tw, Data.rgb(COLOR_GOLD_DARK))
	D.v_line(ci, tx, ty, th, Data.rgb(COLOR_GOLD))
	D.v_line(ci, tx + tw - 1, ty, th, Data.rgb(COLOR_GOLD))
	PixelFont.draw(ci, Data.Progression.stat_label(active_index), tx + 8, ty + 6, Data.rgb(COLOR_GOLD_LIGHT), 1, PixelFont.ALIGN_LEFT, Data.rgb(COLOR_TEXT_SHADOW))
	var effect_lines: Array = wrap_inventory_text(Data.Progression.stat_effect(active_index), 66)
	for i in range(mini(effect_lines.size(), 2)):
		PixelFont.draw(ci, str(effect_lines[i]), tx + 8, ty + 17 + i * 9, Data.rgb(0xEDE2D4), 1, PixelFont.ALIGN_LEFT, Data.rgb(COLOR_TEXT_SHADOW))
	var can_spend: bool = progression.can_spend_spark(g.inventory_stats_index)
	Style.draw_menu_button(ci, Data.inventory_stats_spend_rect(), "SPEND 1 SPARK", false, bool(g.inventory_hover_stats_spend) and can_spend)
	Style.draw_menu_button(ci, Data.inventory_close_rect(), "CLOSE", false, bool(g.inventory_hover_close))

static func render_inventory_overlay(ci: CanvasItem, g) -> void:
	if g.inventory_page == Data.InventoryPage.STATS:
		render_stats_overlay(ci, g)
		return
	D.blend_rect(ci, 0, 0, Data.WIDTH, Data.HEIGHT, Data.rgb(COLOR_OVERLAY_DARK), 196)
	var panel: Rect2 = Data.inventory_panel_rect()
	Style.draw_menu_panel(ci, int(panel.position.x), int(panel.position.y), int(panel.size.x), int(panel.size.y))
	draw_inventory_nav(ci, g)
	draw_flames_counter(ci, g)
	var slot: int = clampi(int(g.inventory_slot), 0, Data.EQUIP_SLOT_COUNT - 1)
	var options: Array = g.equipment_options(slot)
	var current_item: int = int(g.equipment_current(slot))
	var selected_item: int = int(g.inventory_item)
	if not options.has(selected_item):
		selected_item = current_item
	if not options.has(selected_item) and not options.is_empty():
		selected_item = int(options[0])
	var hovered_item: int = int(g.inventory_hover_item)

	# Divider between the item grid and the item-information column.
	D.v_line(ci, 207, 42, 196, Data.rgb(COLOR_DIVIDER))
	D.v_line(ci, 208, 44, 192, Data.rgb(0x241A38))

	# Category tabs across the top of the left panel.
	for i in range(Data.EQUIP_SLOT_COUNT):
		draw_inventory_tab(ci, i, i == slot, int(g.inventory_hover_tab) == i)

	# 6 columns x 5 rows of compact square item slots. Owned items fill the
	# squares from the top-left; the remaining squares stay empty.
	for i in range(Data.INVENTORY_GRID_COUNT):
		var gr: Rect2 = Data.inventory_grid_rect(i)
		var gx: int = int(gr.position.x)
		var gy: int = int(gr.position.y)
		var gs: int = int(gr.size.x)
		var owned: bool = i < options.size()
		var item_id: int = int(options[i]) if owned else -1
		var is_selected: bool = owned and item_id == selected_item
		var is_hovered: bool = owned and item_id == hovered_item
		var is_equipped: bool = owned and item_id == current_item
		D.rect(ci, gx - 1, gy - 1, gs + 2, gs + 2, Data.rgb(COLOR_FRAME_DARK))
		if not owned:
			# Empty slot: dark square with a faint bevelled rim.
			D.rect(ci, gx, gy, gs, gs, Data.rgb(0x3A2E52))
			D.rect(ci, gx + 1, gy + 1, gs - 2, gs - 2, Data.rgb(0x161024))
			D.h_line(ci, gx + 2, gy + 2, gs - 4, Data.rgb(0x241B39))
			D.v_line(ci, gx + 2, gy + 2, gs - 4, Data.rgb(0x241B39))
			D.h_line(ci, gx + 2, gy + gs - 3, gs - 4, Data.rgb(0x0E0A18))
			D.v_line(ci, gx + gs - 3, gy + 2, gs - 4, Data.rgb(0x0E0A18))
			continue
		if is_selected:
			# Gold frame marks the selected square.
			D.rect(ci, gx - 2, gy - 2, gs + 4, gs + 4, Data.rgb(0xFFD36A))
			D.rect(ci, gx, gy, gs, gs, Data.rgb(0x6B5232))
			D.rect(ci, gx + 1, gy + 1, gs - 2, gs - 2, Data.rgb(0x1E1730))
			D.h_line(ci, gx + 3, gy + 3, gs - 6, Data.rgb(0x5A4378))
			D.v_line(ci, gx + 3, gy + 3, gs - 6, Data.rgb(0x4A3866))
		elif is_hovered:
			D.rect(ci, gx, gy, gs, gs, Data.rgb(0xC99A56))
			D.rect(ci, gx + 1, gy + 1, gs - 2, gs - 2, Data.rgb(0x2A2040))
			D.h_line(ci, gx + 3, gy + 3, gs - 6, Data.rgb(0x4A3866))
		else:
			D.rect(ci, gx, gy, gs, gs, Data.rgb(0x66528A))
			D.rect(ci, gx + 1, gy + 1, gs - 2, gs - 2, Data.rgb(0x1E1730))
			D.h_line(ci, gx + 3, gy + 3, gs - 6, Data.rgb(0x3A2C54))
		# Inner bevel.
		D.h_line(ci, gx + 2, gy + gs - 3, gs - 4, Data.rgb(0x0E0A18))
		D.v_line(ci, gx + gs - 3, gy + 2, gs - 4, Data.rgb(0x0E0A18))
		var icon_cx: int = gx + int(gs / 2.0)
		var icon_cy: int = gy + int(gs / 2.0)
		if is_selected:
			D.glow(ci, icon_cx, icon_cy, 11, Data.equipment_accent(slot, item_id), 20)
		draw_item_art_centered(ci, slot, item_id, icon_cx, icon_cy, item_grid_scale(slot, item_id))
		if is_equipped:
			# A small gold pip in the corner marks the equipped item.
			D.rect(ci, gx + gs - 9, gy + 4, 5, 5, Data.rgb(COLOR_FRAME_DARK))
			D.rect(ci, gx + gs - 8, gy + 5, 3, 3, Data.rgb(COLOR_GOLD_LIGHT))
			D.px(ci, gx + gs - 7, gy + 6, Data.rgb(0xFFFBE8))

	# Right column: compact preview, description box, stats + special ability, actions.
	draw_inventory_preview(ci, g, slot, selected_item)
	draw_inventory_description_box(ci, g, slot, selected_item)
	draw_inventory_detail(ci, slot, selected_item, current_item)
	var equip_rect: Rect2 = Data.inventory_equip_rect()
	if selected_item == current_item:
		draw_inventory_equipped_button(ci, equip_rect, "EQUIPPED")
	else:
		draw_inventory_primary_button(ci, equip_rect, "EQUIP", bool(g.inventory_hover_equip))
	Style.draw_menu_button(ci, Data.inventory_close_rect(), "CLOSE", false, bool(g.inventory_hover_close))

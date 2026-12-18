extends RefCounted
# Shared constants, map data, zone helpers and palettes for Aegis of Ash.

const WIDTH := 480
const HEIGHT := 270
const TILE := 16
const MAP_WIDTH := 106
const MAP_HEIGHT := 42

enum ScreenState { TITLE, PLAYING, PAUSED, INVENTORY, ENDING }
enum PauseButton { RESUME, RESTART, MAIN_MENU, QUIT }
const PAUSE_BUTTON_COUNT := 4
enum EquipSlot { WEAPON, SHIELD, ARMOR }
enum WeaponKind { WORN_BLADE, EMBERBRAND }
enum ShieldKind { PLAIN_SHIELD, AEGIS_CORE }
enum ArmorKind { GARB, MAIL, PLATE }
# Outgoing weapon damage split, indexed by WeaponKind (physical, magical).
# Worn Blade is physical-only (1 total); Emberbrand is 50/50 (1 + 1 = 2 total).
const WEAPON_PHYSICAL := [1.0, 1.0]
const WEAPON_MAGICAL := [0.0, 1.0]
# Displayed Range stat (1 = base, 2 = upgraded) and the unchanged hitbox size
# in pixels used by the simulation.
const WEAPON_RANGE := [1, 2]
const WEAPON_RANGE_PX := [34.0, 38.0]
const EQUIP_SLOT_COUNT := 3
const ARMOR_COUNT := 3
const BASE_MAX_HP := 6
# Protection tiers for Leather Set / Iron Mail / Ember Plate. Armor no longer
# changes heart capacity; it reduces damage taken instead.
const ARMOR_PROTECTION := [0, 1, 2]
const ARMOR_PROTECTION_LABEL := ["LOW", "MEDIUM", "HIGH"]
enum DamageKind { WEAK, MEDIUM, STRONG, BOSS }
# Rows = damage kind (weak/medium/strong/boss), columns = armor tier (low/medium/high).
# Values are hearts of damage taken; the minimum is always half a heart.
const ARMOR_DAMAGE_HEARTS := [
	[1.0, 0.5, 0.5],
	[1.0, 1.0, 0.5],
	[2.0, 1.0, 0.5],
	[2.0, 2.0, 1.0],
]

static func damage_taken_hearts(kind: int, armor: int) -> float:
	var tier: int = clampi(armor, 0, ARMOR_COUNT - 1)
	var dmg_kind: int = clampi(kind, DamageKind.WEAK, DamageKind.BOSS)
	return maxf(0.5, float(ARMOR_DAMAGE_HEARTS[dmg_kind][tier]))
enum MenuPage { MAIN, PLAY, MORE, AREAS }
enum MainMenuButton { PLAY, MORE, QUIT }
enum PlayMenuButton { NEW_GAME, AREAS, BACK }
enum MoreMenuButton { BACK }

# Areas shown in the Areas menu. Each area expands to reveal its levels.
const AREA_DEFS := [
	{
		"name": "AREA I - THE ASHEN GATE",
		"levels": [
			{"label": "ASHEN GATE", "checkpoint": 0},
			{"label": "CATACOMBS", "checkpoint": 1},
			{"label": "RAMPARTS", "checkpoint": 2},
			{"label": "RELIQUARY", "checkpoint": 3},
			{"label": "KING'S APPROACH", "checkpoint": 4},
		],
	},
]

# Remappable actions shown in the options screen. Each entry carries the
# default keyboard keys and controller buttons for that action.
const CONTROL_ACTIONS := [
	{"id": "left", "label": "MOVE LEFT", "keys": [KEY_A, KEY_LEFT], "buttons": [JOY_BUTTON_DPAD_LEFT]},
	{"id": "right", "label": "MOVE RIGHT", "keys": [KEY_D, KEY_RIGHT], "buttons": [JOY_BUTTON_DPAD_RIGHT]},
	{"id": "jump", "label": "JUMP", "keys": [KEY_SPACE, KEY_W, KEY_UP], "buttons": [JOY_BUTTON_DPAD_UP]},
	{"id": "down", "label": "DROP / DOWN", "keys": [KEY_S, KEY_DOWN], "buttons": [JOY_BUTTON_DPAD_DOWN]},
	{"id": "attack", "label": "ATTACK", "keys": [KEY_J, KEY_Z], "buttons": [JOY_BUTTON_A]},
	{"id": "block", "label": "BLOCK", "keys": [KEY_K, KEY_X], "buttons": [JOY_BUTTON_Y]},
	{"id": "dodge", "label": "DODGE ROLL", "keys": [KEY_L, KEY_C, KEY_SHIFT], "buttons": [JOY_BUTTON_B]},
	{"id": "heal", "label": "HEAL", "keys": [KEY_H], "buttons": [JOY_BUTTON_X]},
	{"id": "interact", "label": "INTERACT", "keys": [KEY_E, KEY_ENTER, KEY_KP_ENTER], "buttons": []},
	{"id": "inventory", "label": "INVENTORY", "keys": [KEY_TAB], "buttons": [JOY_BUTTON_BACK]},
	{"id": "pause", "label": "PAUSE / BACK", "keys": [KEY_ESCAPE, KEY_P], "buttons": [JOY_BUTTON_START]},
	{"id": "restart", "label": "RESTART (PAUSED)", "keys": [KEY_R], "buttons": []},
	{"id": "confirm", "label": "CONFIRM / MENUS", "keys": [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE], "buttons": [JOY_BUTTON_A]},
]

const OPTIONS_PANEL := Rect2(26, 8, 428, 254)
const OPTIONS_ROW_X := 38
const OPTIONS_ROW_Y := 59
const OPTIONS_ROW_W := 404
const OPTIONS_ROW_H := 11
const OPTIONS_RESET_RECT := Rect2(102, 224, 126, 22)
const OPTIONS_BACK_RECT := Rect2(252, 224, 126, 22)

# On-screen touch controls (logical 480x270 canvas coordinates). Touch input
# always follows the current remappings for these actions.
const TOUCH_BUTTONS := [
	{"action": "left", "label": "<", "x": 44, "y": 224, "r": 26},
	{"action": "right", "label": ">", "x": 106, "y": 224, "r": 26},
	{"action": "down", "label": "DN", "x": 75, "y": 166, "r": 20},
	{"action": "attack", "label": "ATK", "x": 444, "y": 222, "r": 30},
	{"action": "jump", "label": "JMP", "x": 382, "y": 234, "r": 24},
	{"action": "block", "label": "BLK", "x": 428, "y": 164, "r": 22},
	{"action": "dodge", "label": "DGE", "x": 376, "y": 176, "r": 21},
	{"action": "heal", "label": "HEAL", "x": 328, "y": 204, "r": 18},
	{"action": "interact", "label": "USE", "x": 328, "y": 246, "r": 16},
	{"action": "inventory", "label": "BAG", "x": 418, "y": 42, "r": 14},
	{"action": "pause", "label": "II", "x": 450, "y": 42, "r": 14},
]


static func touch_action_at(pos: Vector2, slop: float = 3.0) -> String:
	for button in TOUCH_BUTTONS:
		var dx: float = pos.x - float(button["x"])
		var dy: float = pos.y - float(button["y"])
		var radius: float = float(button["r"]) + slop
		if dx * dx + dy * dy <= radius * radius:
			return str(button["action"])
	return ""


static func options_action_count() -> int:
	return CONTROL_ACTIONS.size()


static func options_reset_index() -> int:
	return CONTROL_ACTIONS.size()


static func options_back_index() -> int:
	return CONTROL_ACTIONS.size() + 1


static func options_item_count() -> int:
	return CONTROL_ACTIONS.size() + 2


static func options_row_rect(index: int) -> Rect2:
	return Rect2(OPTIONS_ROW_X, OPTIONS_ROW_Y + index * OPTIONS_ROW_H, OPTIONS_ROW_W, OPTIONS_ROW_H)
enum Zone { GATEHOUSE, CATACOMBS, RAMPARTS, RELIQUARY, APPROACH, THRONE }
enum Tile { EMPTY, SOLID, PLATFORM, SPIKE, CRACKED, WARD, GATE }
enum ItemKind { SWORD, SHIELD, ARMOR_MAIL, ARMOR_PLATE, MOTE }

# Pause menu button hitboxes in logical 480x270 canvas coordinates.
static func pause_button_rect(index: int) -> Rect2:
	match index:
		PauseButton.RESUME:
			return Rect2(90, 214, 62, 18)
		PauseButton.RESTART:
			return Rect2(160, 214, 74, 18)
		PauseButton.MAIN_MENU:
			return Rect2(242, 214, 84, 18)
		PauseButton.QUIT:
			return Rect2(334, 214, 56, 18)
	return Rect2()


static func pause_button_at(pos: Vector2) -> int:
	for i in range(PAUSE_BUTTON_COUNT):
		if pause_button_rect(i).has_point(pos):
			return i
	return -1


static func menu_button_count(page: int, expanded_area: int = -1) -> int:
	match page:
		MenuPage.MAIN:
			return 3
		MenuPage.PLAY:
			return 3
		MenuPage.MORE:
			return options_item_count()
		MenuPage.AREAS:
			return areas_menu_count(expanded_area)
	return 0


static func menu_button_rect(page: int, index: int, expanded_area: int = -1) -> Rect2:
	match page:
		MenuPage.MAIN:
			match index:
				MainMenuButton.PLAY:
					return Rect2(180, 130, 120, 24)
				MainMenuButton.MORE:
					return Rect2(180, 160, 120, 24)
				MainMenuButton.QUIT:
					return Rect2(180, 190, 120, 24)
		MenuPage.PLAY:
			match index:
				PlayMenuButton.NEW_GAME:
					return Rect2(160, 120, 160, 22)
				PlayMenuButton.AREAS:
					return Rect2(160, 148, 160, 22)
				PlayMenuButton.BACK:
					return Rect2(160, 176, 160, 22)
		MenuPage.MORE:
			if index >= 0 and index < options_action_count():
				return options_row_rect(index)
			if index == options_reset_index():
				return OPTIONS_RESET_RECT
			if index == options_back_index():
				return OPTIONS_BACK_RECT
			return Rect2()
		MenuPage.AREAS:
			return areas_menu_rect(index, expanded_area)
	return Rect2()


static func menu_button_at(page: int, pos: Vector2, expanded_area: int = -1) -> int:
	for i in range(menu_button_count(page, expanded_area)):
		if menu_button_rect(page, i, expanded_area).has_point(pos):
			return i
	return -1


static func areas_menu_items(expanded_area: int) -> Array:
	var items: Array = []
	for area_index in range(AREA_DEFS.size()):
		var area_def: Dictionary = AREA_DEFS[area_index]
		items.append({"type": "area", "area": area_index, "label": str(area_def["name"])})
		if expanded_area == area_index:
			for level_def in area_def["levels"]:
				items.append({
					"type": "level",
					"area": area_index,
					"label": str(level_def["label"]),
					"checkpoint": int(level_def["checkpoint"]),
				})
	items.append({"type": "back", "label": "BACK"})
	return items


static func areas_menu_count(expanded_area: int) -> int:
	return areas_menu_items(expanded_area).size()


static func areas_menu_rect(index: int, expanded_area: int) -> Rect2:
	var items: Array = areas_menu_items(expanded_area)
	var top := 84
	var row_h := 20
	var level_h := 18
	var y := top
	for i in range(items.size()):
		var item: Dictionary = items[i]
		var is_level: bool = str(item["type"]) == "level"
		var h: int = level_h if is_level else row_h
		if i == index:
			var w := 214 if is_level else 260
			var x := int((WIDTH - w) / 2.0)
			return Rect2(x, y, w, h)
		y += h + 2
	# Fallback (should not happen)
	return Rect2(110, top + index * 22, 260, 20)


static func areas_menu_item_at(pos: Vector2, expanded_area: int) -> int:
	for i in range(areas_menu_count(expanded_area)):
		if areas_menu_rect(i, expanded_area).has_point(pos):
			return i
	return -1


# Inventory menu geometry in logical 480x270 canvas coordinates.
static func inventory_slot_rect(slot: int) -> Rect2:
	match slot:
		EquipSlot.WEAPON:
			return Rect2(60, 80, 116, 82)
		EquipSlot.SHIELD:
			return Rect2(182, 80, 116, 82)
		EquipSlot.ARMOR:
			return Rect2(304, 80, 116, 82)
	return Rect2()


static func inventory_slot_at(pos: Vector2) -> int:
	for i in range(EQUIP_SLOT_COUNT):
		if inventory_slot_rect(i).has_point(pos):
			return i
	return -1


static func inventory_arrow_rect(slot: int, dir: int) -> Rect2:
	var r: Rect2 = inventory_slot_rect(slot)
	if dir < 0:
		return Rect2(r.position.x + 4, r.position.y + 30, 20, 20)
	return Rect2(r.position.x + r.size.x - 24, r.position.y + 30, 20, 20)


static func inventory_arrow_at(pos: Vector2) -> Vector2i:
	for i in range(EQUIP_SLOT_COUNT):
		if inventory_arrow_rect(i, -1).has_point(pos):
			return Vector2i(i, -1)
		if inventory_arrow_rect(i, 1).has_point(pos):
			return Vector2i(i, 1)
	return Vector2i(-1, 0)


static func inventory_close_rect() -> Rect2:
	return Rect2(195, 218, 90, 20)


# Equipment selection grid popup within the inventory overlay.
const INVENTORY_GRID_RECT := Rect2(104, 54, 272, 158)
const INVENTORY_GRID_COLS := 2


static func inventory_grid_cell_rect(index: int, count: int) -> Rect2:
	var cell_w := 118.0
	var cell_h := 48.0
	var gap_x := 8.0
	var gap_y := 8.0
	var col: int = index % INVENTORY_GRID_COLS
	var row: int = int(index / INVENTORY_GRID_COLS)
	var items_in_row: int = mini(INVENTORY_GRID_COLS, maxi(0, count - row * INVENTORY_GRID_COLS))
	var row_width: float = cell_w * float(maxi(1, items_in_row)) + gap_x * float(maxi(0, items_in_row - 1))
	var start_x: float = INVENTORY_GRID_RECT.position.x + (INVENTORY_GRID_RECT.size.x - row_width) * 0.5
	return Rect2(
		start_x + float(col) * (cell_w + gap_x),
		INVENTORY_GRID_RECT.position.y + 28.0 + float(row) * (cell_h + gap_y),
		cell_w,
		cell_h
	)


static func inventory_grid_item_at(pos: Vector2, count: int) -> int:
	for i in range(count):
		if inventory_grid_cell_rect(i, count).has_point(pos):
			return i
	return -1


static func equipment_name(slot: int, item: int) -> String:
	match slot:
		EquipSlot.WEAPON:
			return "WORN BLADE" if item == WeaponKind.WORN_BLADE else "EMBERBRAND"
		EquipSlot.SHIELD:
			return "PLAIN SHIELD" if item == ShieldKind.PLAIN_SHIELD else "AEGIS CORE"
		EquipSlot.ARMOR:
			match item:
				ArmorKind.GARB:
					return "LEATHER SET"
				ArmorKind.MAIL:
					return "IRON MAIL"
				ArmorKind.PLATE:
					return "EMBER PLATE"
	return ""


static func equipment_desc(slot: int, item: int) -> String:
	match slot:
		EquipSlot.WEAPON:
			if item == WeaponKind.WORN_BLADE:
				return "PHYSICAL 1  RANGE 1  -  RELIABLE STEEL"
			return "PHYS 1 + MAG 1  RANGE 2  -  EMBER EDGE"
		EquipSlot.SHIELD:
			if item == ShieldKind.PLAIN_SHIELD:
				return "BLOCKS FRONT ATTACKS  -  NO REFLECTION"
			return "REFLECTS BOLTS AND SHATTERS HEX WARDS"
		EquipSlot.ARMOR:
			var tier: int = clampi(item, 0, ARMOR_COUNT - 1)
			var protection: String = str(ARMOR_PROTECTION_LABEL[tier])
			match item:
				ArmorKind.GARB:
					return "PROTECTION: %s  -  LIGHT LEATHER ARMOR" % protection
				ArmorKind.MAIL:
					return "PROTECTION: %s  -  STURDY IRON MAIL" % protection
				ArmorKind.PLATE:
					return "PROTECTION: %s  -  EMBER-FORGED PLATE" % protection
	return ""


const MAP_ROWS := [
	"..............................................................................############################",
	"..............................................................................############################",
	"..............................................................................############################",
	"..............................................................................############################",
	"..............................................................................############################",
	"..............................................................................############################",
	"..............................................................................############################",
	"..............................................................................############################",
	"..............................................................................############################",
	"..............................................................................############################",
	"..............................................................................############################",
	"..............................................................................############################",
	"..............................................................................############################",
	"..............................................................................############################",
	"..............................................................................############################",
	"..............................................................................############################",
	"..............................................................................############################",
	"..............................................................................##.......................###",
	"...............======.........................................................##.......................###",
	"..............................................................................##.......................###",
	"....................................##........................................##.......................###",
	"............====....................##........................................##.......................###",
	"....................................##............########....................##.......................###",
	"#######.............................##............##....WW............####....##.......................###",
	"#######.===.........................##............##....WW............####....##......====...====......###",
	"#######.............................##............##....WW.........===####....##.......................###",
	"#######.............................##............##########..........####....##.......................###",
	"#....WW.===.........................WW..................WW.....HH..==.####..........====......====.....###",
	"#....WW.............................WW......##..........WW..==.HH.....####.............................###",
	"#....WW.............................WW......##..........WW.....HH.....###..............................###",
	"######################....##############################..################################################",
	"#################......==.#####.....................####......................############################",
	"#################.........#####.....................####==....................############################",
	"#################.........#####.....................####................##################################",
	"#################===...==.#####............===......####==..............WW..H.############################",
	"#################.............................###..#####................WW..H.############################",
	"#################.............................##....####.............===WW..H.############################",
	"#################.====.==.........==...==.==..WW....####==..............##################################",
	"#################.............................WW....####........==###...##################################",
	"#################.^^^...............^^^.......WW....####..........###^^^##################################",
	"##########################################################################################################",
	"##########################################################################################################",
]

static func rgb(hex: int, alpha: int = 255) -> Color:
	return Color8((hex >> 16) & 0xFF, (hex >> 8) & 0xFF, hex & 0xFF, alpha)

static func with_alpha(c: Color, alpha: int) -> Color:
	return Color(c.r, c.g, c.b, float(alpha) / 255.0)

static func mix_color(a: Color, b: Color, t: float) -> Color:
	var tt := clampf(t, 0.0, 1.0)
	return Color(a.r + (b.r - a.r) * tt, a.g + (b.g - a.g) * tt, a.b + (b.b - a.b) * tt, 1.0)

static func zone_title(z: int) -> String:
	match z:
		Zone.GATEHOUSE: return "THE ASHEN GATE"
		Zone.CATACOMBS: return "THE CATACOMBS"
		Zone.RAMPARTS: return "THE BROKEN RAMPARTS"
		Zone.RELIQUARY: return "THE RELIQUARY"
		Zone.APPROACH: return "THE KING'S APPROACH"
		Zone.THRONE: return "THE THRONE OF ASH"
	return ""

static func zone_subtitle(z: int) -> String:
	match z:
		Zone.GATEHOUSE: return "WHERE THE LAST EMBER WAKES"
		Zone.CATACOMBS: return "OLD FIRES STIR BENEATH THE KEEP"
		Zone.RAMPARTS: return "A WHETTED BLADE MAY CLEAVE THE WAY"
		Zone.RELIQUARY: return "A WARD SLEEPS AROUND THE AEGIS CORE"
		Zone.APPROACH: return "ONLY THE HOLLOW KING REMAINS"
		Zone.THRONE: return "THE EMBER CROWN REMEMBERS ITS LORD"
	return ""

static func zone_is_underground(z: int) -> bool:
	return z == Zone.CATACOMBS or z == Zone.RELIQUARY

const AREA_COUNT := 3

# The keep is split into three separate areas. Each area gathers one surface
# zone with its underground counterpart and has its own camera bounds.
#   Area 0: The Ashen Gate + The Catacombs
#   Area 1: The Broken Ramparts + The Reliquary
#   Area 2: The King's Approach + The Throne of Ash
const AREA_CAMERA := [
	{"min_x": 0.0, "max_x": 352.0, "min_y": 0.0, "max_y": 402.0},
	{"min_x": 576.0, "max_x": 784.0, "min_y": 0.0, "max_y": 402.0},
	{"min_x": 1024.0, "max_x": 1216.0, "min_y": 0.0, "max_y": 402.0},
]

static func area_for_zone(z: int) -> int:
	match z:
		Zone.GATEHOUSE, Zone.CATACOMBS:
			return 0
		Zone.RAMPARTS, Zone.RELIQUARY:
			return 1
		Zone.APPROACH, Zone.THRONE:
			return 2
	return 0

static func area_for_position(x: float, y: float) -> int:
	return area_for_zone(zone_for_player(x, y))

# Rooms are the actual camera/visibility spaces used by the room-transition
# system. Several rooms can belong to one macro area (surface + underground).
enum Room { GATEHOUSE, CATACOMBS, RAMPARTS, RELIQUARY, APPROACH }

const ROOM_AREA := [0, 0, 1, 1, 2]
const ROOM_SURFACE := [true, false, true, false, true]

# Camera bounds are kept inside the room so the next room can never leak into
# view before the player walks through its doorway.
const ROOM_CAMERA := [
	{"min_x": 0.0, "max_x": 128.0, "min_y": 0.0, "max_y": 322.0},      # GATEHOUSE
	{"min_x": 0.0, "max_x": 352.0, "min_y": 300.0, "max_y": 402.0},    # CATACOMBS
	{"min_x": 568.0, "max_x": 568.0, "min_y": 0.0, "max_y": 322.0},    # RAMPARTS (narrow room: fixed framing)
	{"min_x": 840.0, "max_x": 840.0, "min_y": 402.0, "max_y": 402.0},  # RELIQUARY (single framed cave)
	{"min_x": 1008.0, "max_x": 1216.0, "min_y": 0.0, "max_y": 322.0},  # APPROACH + THRONE
]

static func room_for_zone(z: int) -> int:
	match z:
		Zone.GATEHOUSE: return Room.GATEHOUSE
		Zone.CATACOMBS: return Room.CATACOMBS
		Zone.RAMPARTS: return Room.RAMPARTS
		Zone.RELIQUARY: return Room.RELIQUARY
		Zone.APPROACH, Zone.THRONE: return Room.APPROACH
	return Room.GATEHOUSE

static func room_for_position(x: float, y: float) -> int:
	return room_for_zone(zone_for_player(x, y))

static func room_is_surface(room: int) -> bool:
	return room == Room.GATEHOUSE or room == Room.RAMPARTS or room == Room.APPROACH

static func room_is_underground(room: int) -> bool:
	return room == Room.CATACOMBS or room == Room.RELIQUARY

static func zone_for_player(x: float, y: float) -> int:
	if y > 486.0:
		return Zone.CATACOMBS if x < 54.0 * 16.0 else Zone.RELIQUARY
	if x < 36.0 * 16.0:
		return Zone.GATEHOUSE
	if x < 65.0 * 16.0:
		return Zone.RAMPARTS
	if x < 80.0 * 16.0:
		return Zone.APPROACH
	return Zone.THRONE

static func zone_for_tile(col: int, row: int) -> int:
	if row >= 31:
		if col <= 51:
			return Zone.CATACOMBS
		if col <= 78:
			return Zone.RELIQUARY
		return Zone.THRONE
	if col < 36:
		return Zone.GATEHOUSE
	if col < 65:
		return Zone.RAMPARTS
	if col < 78:
		return Zone.APPROACH
	return Zone.THRONE

static var _themes: Dictionary = {}

static func _theme(tile: Array, platform: Array, fo: int, fc: int, glow: int) -> Dictionary:
	return {
		"tile": tile,
		"platform": platform,
		"flame_outer": rgb(fo),
		"flame_core": rgb(fc),
		"glow": rgb(glow),
	}

static func zone_theme(zone: int) -> Dictionary:
	if _themes.is_empty():
		_themes[Zone.GATEHOUSE] = _theme(
			[rgb(0x3B3552), rgb(0x342F4A), rgb(0x625B80), rgb(0x8B82A6), rgb(0x262238), rgb(0x2C2840)],
			[rgb(0x9A6A45), rgb(0xD3A16A), rgb(0x5A3A2B), rgb(0xE8BC72)], 0xFF8A3C, 0xFFE39A, 0xFF9B4A)
		_themes[Zone.CATACOMBS] = _theme(
			[rgb(0x2B2B46), rgb(0x252540), rgb(0x4B4B6C), rgb(0x6E6E91), rgb(0x18182A), rgb(0x202036)],
			[rgb(0x7D6350), rgb(0xBC9C76), rgb(0x46352D), rgb(0x6EC6B8)], 0xFF9B3D, 0xFFE7A6, 0xF2A24A)
		_themes[Zone.RAMPARTS] = _theme(
			[rgb(0x4B3A49), rgb(0x433342), rgb(0x765F6D), rgb(0x9D8188), rgb(0x2C202D), rgb(0x382A37)],
			[rgb(0x8E6346), rgb(0xC99A64), rgb(0x523528), rgb(0xE8AE5E)], 0xFF8438, 0xFFE08A, 0xFF9A4D)
		_themes[Zone.RELIQUARY] = _theme(
			[rgb(0x27414C), rgb(0x213842), rgb(0x456976), rgb(0x6B96A0), rgb(0x14252F), rgb(0x1B303A)],
			[rgb(0x4A7B83), rgb(0x8BC8C5), rgb(0x27444D), rgb(0xA7F4E6)], 0x63E3DA, 0xE4FFFA, 0x6DEBE0)
		_themes[Zone.APPROACH] = _theme(
			[rgb(0x3E2D44), rgb(0x37283D), rgb(0x6A4E6E), rgb(0x927098), rgb(0x241729), rgb(0x2F2135)],
			[rgb(0x7D5450), rgb(0xC18D7A), rgb(0x472E32), rgb(0xF0A05A)], 0xFF7E3A, 0xFFE08A, 0xFF8E4D)
		_themes[Zone.THRONE] = _theme(
			[rgb(0x30233A), rgb(0x291E33), rgb(0x553D61), rgb(0x7D5B85), rgb(0x190F21), rgb(0x22172B)],
			[rgb(0x4E3E65), rgb(0x8B72A6), rgb(0x2A2038), rgb(0xF08A4B)], 0xFF6B35, 0xFFE08A, 0xF0763A)
	return _themes.get(zone, _themes[Zone.GATEHOUSE])

static func hash2(a: int, b: int) -> int:
	var n: int = ((a * 374761393) + (b * 668265263)) & 0xFFFFFFFF
	n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
	n = n ^ (n >> 16)
	return n & 0xFFFFFFFF

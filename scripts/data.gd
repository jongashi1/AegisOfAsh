extends RefCounted
# Shared constants, map data, zone helpers and palettes for Aegis of Ash.

const Levels = preload("res://levels/levels.gd")

const WIDTH := 480
const HEIGHT := 270
const TILE := 16
const MAP_WIDTH := 106
const MAP_HEIGHT := 42

enum ScreenState { TITLE, PLAYING, PAUSED, INVENTORY, ENDING }
enum InventoryPage { CHOICE, INVENTORY, STATS }
enum PauseButton { RESUME, RESTART, MAIN_MENU, OPTIONS, QUIT }
const PAUSE_BUTTON_COUNT := 5
enum EquipSlot { WEAPON, SHIELD, ARMOR }
enum WeaponKind { WORN_BLADE, EMBERBRAND, FIST }
enum ShieldKind { PLAIN_SHIELD, AEGIS_CORE, NO_SHIELD }
enum ArmorKind { GARB, MAIL, PLATE, NO_ARMOR }
# Outgoing weapon damage split, indexed by WeaponKind (physical, magical).
# Worn Blade is physical-only (1 total); Emberbrand is 50/50 (1 + 1 = 2 total);
# Fist is a weak physical-only bare-handed poke.
const WEAPON_PHYSICAL := [1.0, 1.0, 0.5]
const WEAPON_MAGICAL := [0.0, 1.0, 0.0]
# Displayed Range stat (1 = base, 2 = upgraded, 0.5 = minimal) and hitbox size in pixels.
const WEAPON_RANGE := [1, 2, 0.5]
const WEAPON_RANGE_PX := [34.0, 38.0, 17.0]
# Attack speed multiplier for every weapon, indexed by WeaponKind. Higher values
# shorten the swing animation, active hit window and recovery cooldown.
const WEAPON_ATTACK_SPEED := [0.7, 1.0, 0.5]
# Base attack timing in seconds before the equipped weapon's speed multiplier.
const ATTACK_BASE_DURATION := 0.26
const ATTACK_BASE_COOLDOWN := 0.315
const ATTACK_HIT_START := 0.045
const ATTACK_HIT_END := 0.19
# Additional attack speed granted while fighting without an equipped shield.
const NO_SHIELD_ATTACK_SPEED_BONUS := 0.3
# Bonuses for choosing NO ARMOR. Movement and jump scaling are internal and
# surfaced qualitatively in the NO ARMOR equipment description.
const NO_ARMOR_ATTACK_SPEED_BONUS := 0.5
const NO_ARMOR_MOVE_SPEED_MULT := 1.3
const NO_ARMOR_JUMP_SPEED_MULT := 1.12
# Damage taken with NONE protection (NO ARMOR), indexed by
# DamageKind (weak, medium, strong, boss) in hearts.
const ARMOR_NONE_DAMAGE_HEARTS := [1.5, 2.0, 2.5, 3.0]

static func weapon_attack_speed(kind: int) -> float:
	var i: int = clampi(kind, 0, WEAPON_ATTACK_SPEED.size() - 1)
	return float(WEAPON_ATTACK_SPEED[i])

static func attack_speed_label(kind: int) -> String:
	var text: String = "%.2f" % weapon_attack_speed(kind)
	if text.ends_with("0"):
		text = text.substr(0, text.length() - 1)
	return text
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
	var dmg_kind: int = clampi(kind, DamageKind.WEAK, DamageKind.BOSS)
	if armor == ArmorKind.NO_ARMOR:
		return maxf(0.5, float(ARMOR_NONE_DAMAGE_HEARTS[dmg_kind]))
	var tier: int = clampi(armor, 0, ARMOR_COUNT - 1)
	return maxf(0.5, float(ARMOR_DAMAGE_HEARTS[dmg_kind][tier]))
enum MenuPage { MAIN, PLAY, MORE, AREAS }
enum MainMenuButton { PLAY, MORE, QUIT }
enum PlayMenuButton { NEW_GAME, AREAS, BACK }
enum MoreMenuButton { BACK }

# Areas shown in the Areas menu. Each area expands to reveal its levels.
# Level labels come from each level folder's definition.
static var AREA_DEFS: Array = []


static func _ensure_area_defs() -> void:
	if AREA_DEFS.is_empty():
		AREA_DEFS.append({
			"name": "AREA I - THE ASHEN GATE",
			"levels": Levels.menu_levels(),
		})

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
			return Rect2(160, 96, 160, 20)
		PauseButton.RESTART:
			return Rect2(160, 122, 160, 20)
		PauseButton.MAIN_MENU:
			return Rect2(160, 148, 160, 20)
		PauseButton.OPTIONS:
			return Rect2(160, 174, 160, 20)
		PauseButton.QUIT:
			return Rect2(160, 200, 160, 20)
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
	_ensure_area_defs()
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


# Tab menu geometry: currently equipped gear above Inventory/Stats buttons.
const INVENTORY_MENU_OPTIONS := ["INVENTORY", "STATS"]
const INVENTORY_MENU_PANEL := Rect2(50, 24, 380, 222)


static func inventory_slot_rect(slot: int) -> Rect2:
	match slot:
		EquipSlot.WEAPON:
			return Rect2(60, 80, 116, 82)
		EquipSlot.SHIELD:
			return Rect2(182, 80, 116, 82)
		EquipSlot.ARMOR:
			return Rect2(304, 80, 116, 82)
	return Rect2()


static func inventory_menu_rect(index: int) -> Rect2:
	match index:
		0:
			return Rect2(160, 174, 160, 24)
		1:
			return Rect2(160, 206, 160, 24)
	return Rect2()


static func inventory_menu_at(pos: Vector2) -> int:
	for i in range(INVENTORY_MENU_OPTIONS.size()):
		if inventory_menu_rect(i).has_point(pos):
			return i
	return -1


# Inventory menu geometry in logical 480x270 canvas coordinates.
# Left panel: 3 category tabs above a 6x5 grid of 37x37 item squares.
# Right panel: large item preview above the stats and special ability.
const INVENTORY_COLS := 6
const INVENTORY_ROWS := 5
const INVENTORY_GRID_COUNT := 30
const INVENTORY_TAB_LABELS := ["WEAPON", "SHIELD", "ARMOUR"]
const INVENTORY_TAB_W := 84
const INVENTORY_TAB_H := 28
const INVENTORY_TAB_GAP := 6
const INVENTORY_TAB_X := 17
const INVENTORY_TAB_Y := 15
const INVENTORY_GRID_X := 32
const INVENTORY_GRID_Y := 50
const INVENTORY_SLOT_SIZE := 37
const INVENTORY_SLOT_GAP := 3


static func inventory_panel_rect() -> Rect2:
	return Rect2(6, 4, 468, 262)


static func inventory_left_rect() -> Rect2:
	return Rect2(16, 12, 268, 244)


static func inventory_right_rect() -> Rect2:
	return Rect2(290, 12, 168, 242)


static func inventory_preview_rect() -> Rect2:
	return Rect2(290, 14, 168, 94)


static func inventory_detail_rect() -> Rect2:
	return Rect2(290, 114, 168, 120)


static func inventory_equip_rect() -> Rect2:
	return Rect2(290, 239, 72, 15)


static func inventory_back_rect() -> Rect2:
	return Rect2(366, 239, 44, 15)


static func inventory_close_rect() -> Rect2:
	return Rect2(414, 239, 44, 15)


static func inventory_tab_rect(slot: int) -> Rect2:
	if slot < 0 or slot >= EQUIP_SLOT_COUNT:
		return Rect2()
	return Rect2(INVENTORY_TAB_X + slot * (INVENTORY_TAB_W + INVENTORY_TAB_GAP), INVENTORY_TAB_Y, INVENTORY_TAB_W, INVENTORY_TAB_H)


# The active tab is drawn enlarged around its hit rectangle.
static func inventory_tab_draw_rect(slot: int, selected: bool) -> Rect2:
	var r: Rect2 = inventory_tab_rect(slot)
	if not selected:
		return r
	return Rect2(r.position.x - 3.0, r.position.y - 4.0, r.size.x + 6.0, r.size.y + 8.0)


static func inventory_tab_at(pos: Vector2) -> int:
	for i in range(EQUIP_SLOT_COUNT):
		if inventory_tab_rect(i).has_point(pos):
			return i
	return -1


static func inventory_grid_rect(index: int) -> Rect2:
	if index < 0 or index >= INVENTORY_GRID_COUNT:
		return Rect2()
	var col: int = index % INVENTORY_COLS
	var row: int = index / INVENTORY_COLS
	return Rect2(INVENTORY_GRID_X + col * (INVENTORY_SLOT_SIZE + INVENTORY_SLOT_GAP), INVENTORY_GRID_Y + row * (INVENTORY_SLOT_SIZE + INVENTORY_SLOT_GAP), INVENTORY_SLOT_SIZE, INVENTORY_SLOT_SIZE)


static func inventory_grid_at(pos: Vector2) -> int:
	for i in range(INVENTORY_GRID_COUNT):
		if inventory_grid_rect(i).has_point(pos):
			return i
	return -1


static func equipment_name(slot: int, item: int) -> String:
	match slot:
		EquipSlot.WEAPON:
			match item:
				WeaponKind.WORN_BLADE:
					return "WORN BLADE"
				WeaponKind.EMBERBRAND:
					return "EMBERBRAND"
				WeaponKind.FIST:
					return "FIST"
		EquipSlot.SHIELD:
			match item:
				ShieldKind.PLAIN_SHIELD:
					return "PLAIN SHIELD"
				ShieldKind.AEGIS_CORE:
					return "AEGIS CORE"
				ShieldKind.NO_SHIELD:
					return "NO SHIELD"
		EquipSlot.ARMOR:
			match item:
				ArmorKind.GARB:
					return "LEATHER SET"
				ArmorKind.MAIL:
					return "IRON MAIL"
				ArmorKind.PLATE:
					return "EMBER PLATE"
				ArmorKind.NO_ARMOR:
					return "NO ARMOR"
	return ""


static func equipment_desc(slot: int, item: int) -> String:
	match slot:
		EquipSlot.WEAPON:
			var speed: String = attack_speed_label(item)
			match item:
				WeaponKind.WORN_BLADE:
					return "PHYSICAL 1  RANGE 1  ATTACK SPEED %s  -  RELIABLE STEEL" % speed
				WeaponKind.EMBERBRAND:
					return "PHYS 1 + MAG 1  RANGE 2  ATTACK SPEED %s  -  EMBER EDGE" % speed
				WeaponKind.FIST:
					return "PHYSICAL 0.5  RANGE 0.5  ATTACK SPEED %s  -  BARE-KNUCKLE POKE" % speed
		EquipSlot.SHIELD:
			if item == ShieldKind.NO_SHIELD:
				return "NO SHIELD  -  CANNOT BLOCK OR REFLECT"
			if item == ShieldKind.PLAIN_SHIELD:
				return "BLOCKS FRONT ATTACKS  -  NO REFLECTION"
			return "REFLECTS BOLTS AND SHATTERS HEX WARDS"
		EquipSlot.ARMOR:
			if item == ArmorKind.NO_ARMOR:
				return "NO ARMOR  -  PROTECTION: NONE"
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


# Inventory detail entries: [stat label, value] rows for every equipment item.
static func equipment_stats(slot: int, item: int) -> Array:
	match slot:
		EquipSlot.WEAPON:
			match item:
				WeaponKind.WORN_BLADE:
					return [["PHYSICAL DAMAGE", "1"], ["MAGICAL DAMAGE", "0"], ["RANGE", "1"], ["ATTACK SPEED", "0.7"]]
				WeaponKind.EMBERBRAND:
					return [["PHYSICAL DAMAGE", "1"], ["MAGICAL DAMAGE", "1"], ["RANGE", "2"], ["ATTACK SPEED", "1.0"]]
				WeaponKind.FIST:
					return [["PHYSICAL DAMAGE", "0.5"], ["MAGICAL DAMAGE", "0"], ["RANGE", "0.5"], ["ATTACK SPEED", "0.5"]]
		EquipSlot.SHIELD:
			match item:
				ShieldKind.PLAIN_SHIELD:
					return [["BLOCK", "FRONT"], ["GUARD COST", "100%"], ["REFLECT BOLTS", "NO"]]
				ShieldKind.AEGIS_CORE:
					return [["BLOCK", "FRONT"], ["GUARD COST", "55%"], ["REFLECT BOLTS", "YES"]]
				ShieldKind.NO_SHIELD:
					return [["BLOCK", "NONE"], ["REFLECT BOLTS", "NO"]]
		EquipSlot.ARMOR:
			match item:
				ArmorKind.GARB:
					return [["PROTECTION", "LOW"], ["STRONG DAMAGE", "2"], ["BOSS DAMAGE", "2"]]
				ArmorKind.MAIL:
					return [["PROTECTION", "MEDIUM"], ["STRONG DAMAGE", "1"], ["BOSS DAMAGE", "2"]]
				ArmorKind.PLATE:
					return [["PROTECTION", "HIGH"], ["STRONG DAMAGE", "0.5"], ["BOSS DAMAGE", "1"]]
				ArmorKind.NO_ARMOR:
					return [["PROTECTION", "NONE"]]
	return []


static func equipment_ability_name(slot: int, item: int) -> String:
	if slot == EquipSlot.SHIELD:
		if item == ShieldKind.AEGIS_CORE:
			return "REFLECTION"
		if item == ShieldKind.NO_SHIELD:
			return "FREE HAND"
	elif slot == EquipSlot.ARMOR and item == ArmorKind.NO_ARMOR:
		return "LIGHTWEIGHT"
	return ""


static func equipment_ability(slot: int, item: int) -> String:
	if slot == EquipSlot.SHIELD:
		if item == ShieldKind.AEGIS_CORE:
			return "REFLECTS ENEMY BOLTS AND SHATTERS HEX WARDS."
		if item == ShieldKind.NO_SHIELD:
			return "ADDS 0.3 ATTACK SPEED."
	elif slot == EquipSlot.ARMOR and item == ArmorKind.NO_ARMOR:
		return "ADDS 0.5 ATTACK SPEED AND IMPROVES MOVEMENT."
	return ""


static func equipment_accent(slot: int, item: int) -> Color:
	match slot:
		EquipSlot.WEAPON:
			match item:
				WeaponKind.WORN_BLADE:
					return rgb(0xA7B6CB)
				WeaponKind.EMBERBRAND:
					return rgb(0xFF8A3D)
				WeaponKind.FIST:
					return rgb(0xE2A06A)
		EquipSlot.SHIELD:
			match item:
				ShieldKind.PLAIN_SHIELD:
					return rgb(0x7F97B8)
				ShieldKind.AEGIS_CORE:
					return rgb(0x7CFFF0)
				ShieldKind.NO_SHIELD:
					return rgb(0xB0606A)
		EquipSlot.ARMOR:
			match item:
				ArmorKind.GARB:
					return rgb(0xE2C29C)
				ArmorKind.MAIL:
					return rgb(0xA9C4DE)
				ArmorKind.PLATE:
					return rgb(0xFF8A4A)
				ArmorKind.NO_ARMOR:
					return rgb(0x9A8CB8)
	return Color.WHITE


static var MAP_ROWS: Array = Levels.map_rows()

static func rgb(hex: int, alpha: int = 255) -> Color:
	return Color8((hex >> 16) & 0xFF, (hex >> 8) & 0xFF, hex & 0xFF, alpha)

static func with_alpha(c: Color, alpha: int) -> Color:
	return Color(c.r, c.g, c.b, float(alpha) / 255.0)

static func mix_color(a: Color, b: Color, t: float) -> Color:
	var tt := clampf(t, 0.0, 1.0)
	return Color(a.r + (b.r - a.r) * tt, a.g + (b.g - a.g) * tt, a.b + (b.b - a.b) * tt, 1.0)

static func zone_title(z: int) -> String:
	return str(Levels.for_zone(z).get("title", ""))

static func zone_subtitle(z: int) -> String:
	return str(Levels.for_zone(z).get("subtitle", ""))

static func zone_is_underground(z: int) -> bool:
	return not bool(Levels.for_zone(z).get("surface", true))

const AREA_COUNT := 3

# The keep is split into three separate areas. Each area gathers one surface
# zone with its underground counterpart and has its own camera bounds.
#   Area 0: The Ashen Gate + The Catacombs
#   Area 1: The Broken Ramparts + The Reliquary
#   Area 2: The King's Approach + The Throne of Ash
static var AREA_CAMERA: Array = Levels.area_cameras()

static func area_for_zone(z: int) -> int:
	var def: Dictionary = Levels.for_zone(z)
	if def.is_empty():
		return 0
	return int(def.get("area", 0))

static func area_for_position(x: float, y: float) -> int:
	return area_for_zone(zone_for_player(x, y))

# Rooms are the actual camera/visibility spaces used by the room-transition
# system. Several rooms can belong to one macro area (surface + underground).
enum Room { GATEHOUSE, CATACOMBS, RAMPARTS, RELIQUARY, APPROACH }

const ROOM_AREA := [0, 0, 1, 1, 2]
const ROOM_SURFACE := [true, false, true, false, true]

# Camera bounds are kept inside the room so the next room can never leak into
# view before the player walks through its doorway.
static var ROOM_CAMERA: Array = Levels.room_cameras()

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
		for def in Levels.all():
			var src: Dictionary = def["theme"]
			var tile_cols: Array = []
			for c in src["tile"]:
				tile_cols.append(rgb(int(c)))
			var plat_cols: Array = []
			for c in src["platform"]:
				plat_cols.append(rgb(int(c)))
			_themes[int(def["zone"])] = _theme(
				tile_cols,
				plat_cols,
				int(src["flame_outer"]),
				int(src["flame_core"]),
				int(src["glow"]))
	return _themes.get(zone, _themes.get(Zone.GATEHOUSE, {}))


static func level_defs() -> Array:
	return Levels.all()


static func background_path(zone: int, variant: String = "default") -> String:
	var def: Dictionary = Levels.for_zone(zone)
	var backgrounds: Dictionary = def.get("backgrounds", {})
	return str(backgrounds.get(variant, backgrounds.get("default", "")))


static func room_tile_bounds(room: int) -> Dictionary:
	return Levels.room_tile_bounds(room)


static func hash2(a: int, b: int) -> int:
	var n: int = ((a * 374761393) + (b * 668265263)) & 0xFFFFFFFF
	n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
	n = n ^ (n >> 16)
	return n & 0xFFFFFFFF

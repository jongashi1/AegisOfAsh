extends RefCounted
# Shared constants, map data, zone helpers and palettes for Aegis of Ash.

const Levels = preload("res://levels/levels.gd")
const Progression = preload("res://scripts/progression.gd")

const WIDTH := 480
const HEIGHT := 270
const TILE := 16
const MAP_WIDTH := 106
const MAP_HEIGHT := 42
const MAP_PIXEL_WIDTH := MAP_WIDTH * TILE
const MAP_PIXEL_HEIGHT := MAP_HEIGHT * TILE

enum ScreenState { TITLE, PLAYING, PAUSED, INVENTORY, ENDING }
enum InventoryPage { CHOICE, INVENTORY, STATS }
enum PauseButton { RESUME, RESTART, MAIN_MENU, OPTIONS, QUIT }
const PAUSE_BUTTON_COUNT := 5
enum EquipSlot { WEAPON, SHIELD, ARMOR }
enum WeaponKind { WORN_BLADE, EMBERBRAND, FIST }
enum ShieldKind { PLAIN_SHIELD, AEGIS_CORE, NO_SHIELD }
# GARB is the starting Leather Set (display name); NO_ARMOR means unequipped.
enum ArmorKind { GARB, MAIL, PLATE, NO_ARMOR, STRAWLET }

const EQUIP_SLOT_COUNT := 3
const ARMOR_COUNT := 3
# Starting maximum health comes from the centralized progression catalog.
const BASE_MAX_HP := Progression.HEALTH_BASE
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
# Strawlmet's Gum ability extends the Fist weapon's reach.
const GUM_FIST_RANGE_LEVEL := 4.0
const GUM_FIST_RANGE_PX := 136.0
enum DamageKind { WEAK, MEDIUM, STRONG, BOSS }
enum DamageType { PHYSICAL, MAGICAL }
enum BlockType { NONE, FRONT, BACK, FULL }
enum BlockDamage { NONE, PHYSICAL, MAGICAL, BOTH }
# Damage taken with NONE protection (NO ARMOR), indexed by
# DamageKind (weak, medium, strong, boss) in hearts.
const ARMOR_NONE_DAMAGE_HEARTS := [1.5, 2.0, 2.5, 3.0]
# Rows = damage kind (weak/medium/strong/boss), columns = armor tier (low/medium/high).
# Values are hearts of damage taken; the minimum is always half a heart.
const ARMOR_DAMAGE_HEARTS := [
	[1.0, 0.5, 0.5],
	[1.0, 1.0, 0.5],
	[2.0, 1.0, 0.5],
	[2.0, 2.0, 1.0],
]

# Single metadata catalog for every equipment item, keyed by EquipSlot then item
# kind. Display text, accents, abilities and weapon numeric stats live here so
# descriptions, stat rows and runtime weapon helpers stay in sync.
const EQUIPMENT_CATALOG := {
	EquipSlot.WEAPON: {
		WeaponKind.WORN_BLADE: {
			"name": "WORN BLADE",
			"accent": 0xA7B6CB,
			"description": "PHYSICAL {physical}  RANGE {range}  ATTACK SPEED {speed}  -  RELIABLE STEEL",
			"short_description": "Good old sword. Not the best, not the worst.",
			"ability_name": "",
			"ability": "",
			"physical": 1.0,
			"magical": 0.0,
			"range": 1,
			"range_px": 34.0,
			"attack_speed": 0.7,
			"hitbox_height": 28.0,
		},
		WeaponKind.EMBERBRAND: {
			"name": "EMBERBRAND",
			"accent": 0xFF8A3D,
			"description": "PHYS {physical} + MAG {magical}  RANGE {range}  ATTACK SPEED {speed}  -  EMBER EDGE",
			"short_description": "It's lit.",
			"ability_name": "",
			"ability": "",
			"physical": 1.0,
			"magical": 1.0,
			"range": 2,
			"range_px": 38.0,
			"attack_speed": 1.0,
			"hitbox_height": 30.0,
		},
		WeaponKind.FIST: {
			"name": "FIST",
			"accent": 0xE2A06A,
			"description": "PHYSICAL {physical}  RANGE {range}  ATTACK SPEED {speed}  -  BARE-KNUCKLE POKE",
			"short_description": "Original weapon of mankind.",
			"ability_name": "",
			"ability": "",
			"physical": 0.5,
			"magical": 0.0,
			"range": 0.5,
			"range_px": 17.0,
			"attack_speed": 0.5,
			"hitbox_height": 24.0,
		},
	},
	EquipSlot.SHIELD: {
		ShieldKind.PLAIN_SHIELD: {
			"name": "PLAIN SHIELD",
			"accent": 0x7F97B8,
			"description": "BLOCKS FRONT ATTACKS  -  NO REFLECTION",
			"short_description": "Good old shield. Not the best, not the worst.",
			"ability_name": "",
			"ability": "",
			"block_type": "FRONT",
			"block_damage": "BOTH",
			"block_cost_pct": 0,
			"reflects_bolts": false,
		},
		ShieldKind.AEGIS_CORE: {
			"name": "AEGIS CORE",
			"accent": 0x7CFFF0,
			"description": "REFLECTS BOLTS AND SHATTERS HEX WARDS",
			"short_description": "Ensure that whatever goes around comes around.",
			"ability_name": "REFLECTION",
			"ability": "REFLECTS ENEMY BOLTS AND SHATTERS HEX WARDS.",
			"block_type": "FRONT",
			"block_damage": "BOTH",
			"block_cost_pct": -20,
			"reflects_bolts": true,
		},
		ShieldKind.NO_SHIELD: {
			"name": "NO SHIELD",
			"accent": 0xB0606A,
			"description": "NO SHIELD  -  CANNOT BLOCK OR REFLECT",
			"ability_name": "FREE HAND",
			"ability": "ADDS {bonus} ATTACK SPEED.",
			"block_type": "NONE",
			"reflects_bolts": false,
		},
	},
	EquipSlot.ARMOR: {
		ArmorKind.GARB: {
			"name": "LEATHER SET",
			"accent": 0xE2C29C,
			"description": "PROTECTION: {protection}  -  LIGHT LEATHER ARMOR",
			"short_description": "Good old armor. Not the best, not the worst.",
			"ability_name": "",
			"ability": "",
			"protection": "LOW",
			"protection_tier": 0,
		},
		ArmorKind.MAIL: {
			"name": "IRON MAIL",
			"accent": 0xA9C4DE,
			"description": "PROTECTION: {protection}  -  STURDY IRON MAIL",
			"short_description": "Armor worn by Tony Spark also known as Fe-Male.",
			"ability_name": "",
			"ability": "",
			"protection": "MEDIUM",
			"protection_tier": 1,
		},
		ArmorKind.PLATE: {
			"name": "EMBER PLATE",
			"accent": 0xFF8A4A,
			"description": "PROTECTION: {protection}  -  EMBER-FORGED PLATE",
			"short_description": "Powerful armor forged in ancient times.",
			"ability_name": "",
			"ability": "",
			"protection": "HIGH",
			"protection_tier": 2,
		},
		ArmorKind.NO_ARMOR: {
			"name": "NO ARMOR",
			"accent": 0x9A8CB8,
			"description": "NO ARMOR  -  PROTECTION: NONE",
			"ability_name": "LIGHTWEIGHT",
			"ability": "ADDS {bonus} ATTACK SPEED AND IMPROVES MOVEMENT.",
			"protection": "NONE",
		},
		ArmorKind.STRAWLET: {
			"name": "STRAWLET",
			"accent": 0xFFC20E,
			"description": "PROTECTION: {protection}  -  A SIMPLE STRAW HAT",
			"short_description": "A simple straw hat, looks like something a pirate would wear.",
			"ability_name": "GUM",
			"ability": "INCREASES FIST RANGE TO 4.0.",
			"protection": "LOW",
			"protection_tier": 0,
		},
	},
}

# Compatibility arrays derived from the catalog so existing public names keep
# working without duplicating weapon or protection values.
const WEAPON_PHYSICAL := [
	EQUIPMENT_CATALOG[EquipSlot.WEAPON][WeaponKind.WORN_BLADE]["physical"],
	EQUIPMENT_CATALOG[EquipSlot.WEAPON][WeaponKind.EMBERBRAND]["physical"],
	EQUIPMENT_CATALOG[EquipSlot.WEAPON][WeaponKind.FIST]["physical"],
]
const WEAPON_MAGICAL := [
	EQUIPMENT_CATALOG[EquipSlot.WEAPON][WeaponKind.WORN_BLADE]["magical"],
	EQUIPMENT_CATALOG[EquipSlot.WEAPON][WeaponKind.EMBERBRAND]["magical"],
	EQUIPMENT_CATALOG[EquipSlot.WEAPON][WeaponKind.FIST]["magical"],
]
const WEAPON_RANGE := [
	EQUIPMENT_CATALOG[EquipSlot.WEAPON][WeaponKind.WORN_BLADE]["range"],
	EQUIPMENT_CATALOG[EquipSlot.WEAPON][WeaponKind.EMBERBRAND]["range"],
	EQUIPMENT_CATALOG[EquipSlot.WEAPON][WeaponKind.FIST]["range"],
]
const WEAPON_RANGE_PX := [
	EQUIPMENT_CATALOG[EquipSlot.WEAPON][WeaponKind.WORN_BLADE]["range_px"],
	EQUIPMENT_CATALOG[EquipSlot.WEAPON][WeaponKind.EMBERBRAND]["range_px"],
	EQUIPMENT_CATALOG[EquipSlot.WEAPON][WeaponKind.FIST]["range_px"],
]
const WEAPON_ATTACK_SPEED := [
	EQUIPMENT_CATALOG[EquipSlot.WEAPON][WeaponKind.WORN_BLADE]["attack_speed"],
	EQUIPMENT_CATALOG[EquipSlot.WEAPON][WeaponKind.EMBERBRAND]["attack_speed"],
	EQUIPMENT_CATALOG[EquipSlot.WEAPON][WeaponKind.FIST]["attack_speed"],
]
const ARMOR_PROTECTION := [
	EQUIPMENT_CATALOG[EquipSlot.ARMOR][ArmorKind.GARB]["protection_tier"],
	EQUIPMENT_CATALOG[EquipSlot.ARMOR][ArmorKind.MAIL]["protection_tier"],
	EQUIPMENT_CATALOG[EquipSlot.ARMOR][ArmorKind.PLATE]["protection_tier"],
]
const ARMOR_PROTECTION_LABEL := [
	EQUIPMENT_CATALOG[EquipSlot.ARMOR][ArmorKind.GARB]["protection"],
	EQUIPMENT_CATALOG[EquipSlot.ARMOR][ArmorKind.MAIL]["protection"],
	EQUIPMENT_CATALOG[EquipSlot.ARMOR][ArmorKind.PLATE]["protection"],
]

static func damage_taken_hearts(kind: int, armor: int) -> float:
	var dmg_kind: int = clampi(kind, DamageKind.WEAK, DamageKind.BOSS)
	if armor == ArmorKind.NO_ARMOR:
		return maxf(0.5, float(ARMOR_NONE_DAMAGE_HEARTS[dmg_kind]))
	var tier: int = clampi(armor, 0, ARMOR_COUNT - 1)
	if EQUIPMENT_CATALOG[EquipSlot.ARMOR].has(armor):
		var def: Dictionary = EQUIPMENT_CATALOG[EquipSlot.ARMOR][armor]
		if def.has("protection_tier"):
			tier = clampi(int(def["protection_tier"]), 0, ARMOR_COUNT - 1)
	return maxf(0.5, float(ARMOR_DAMAGE_HEARTS[dmg_kind][tier]))

static func equipment_def(slot: int, item: int) -> Dictionary:
	if not EQUIPMENT_CATALOG.has(slot):
		return {}
	var slot_defs: Dictionary = EQUIPMENT_CATALOG[slot]
	return slot_defs.get(item, {})

static func weapon_attack_speed(kind: int) -> float:
	var i: int = clampi(kind, 0, WeaponKind.size() - 1)
	return float(equipment_def(EquipSlot.WEAPON, i).get("attack_speed", 0.0))

static func attack_speed_label(kind: int) -> String:
	var text: String = "%.2f" % weapon_attack_speed(kind)
	if text.ends_with("0"):
		text = text.substr(0, text.length() - 1)
	return text

static func stat_number_label(value: float) -> String:
	var text: String = "%.2f" % value
	if text.ends_with("0"):
		text = text.substr(0, text.length() - 1)
	if text.ends_with(".0"):
		text = text.substr(0, text.length() - 2)
	return text

static func weapon_physical(kind: int) -> float:
	return float(equipment_def(EquipSlot.WEAPON, kind).get("physical", 0.0))

static func weapon_magical(kind: int) -> float:
	return float(equipment_def(EquipSlot.WEAPON, kind).get("magical", 0.0))

static func weapon_range(kind: int) -> float:
	return float(equipment_def(EquipSlot.WEAPON, kind).get("range", 0.0))

static func weapon_range_px(kind: int) -> float:
	return float(equipment_def(EquipSlot.WEAPON, kind).get("range_px", 0.0))

static func weapon_hitbox_height(kind: int) -> float:
	return float(equipment_def(EquipSlot.WEAPON, kind).get("hitbox_height", 0.0))
enum MenuPage { MAIN, PLAY, MORE, AREAS }
enum MainMenuButton { PLAY, MORE, EDITOR, QUIT }
enum PlayMenuButton { NEW_GAME, AREAS, BACK }
enum MoreMenuButton { BACK }

# Areas shown in the Areas menu. The current chapter-select UI intentionally
# groups every checkpointed level from Levels.menu_levels() under one AREA I
# header. The world still tracks three macro areas via AREA_COUNT / ROOM_AREA
# and each level's "area" field; splitting the menu into three headers would
# change the existing menu flow and tests.
static var AREA_DEFS: Array = []
static var _areas_menu_cache: Dictionary = {}


static func _ensure_area_defs() -> void:
	if AREA_DEFS.is_empty():
		AREA_DEFS.append({
			"name": "AREA I - THE ASHEN GATE",
			"levels": Levels.menu_levels(),
		})
		_areas_menu_cache.clear()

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
# SWORD is the legacy serialized ItemKind name for the Emberbrand pickup; both
# the enum value and the "SWORD" level-data string are kept for compatibility.
# SPARK is a progression currency item.
enum ItemKind { SWORD, SHIELD, ARMOR_MAIL, ARMOR_PLATE, MOTE, SPARK, ARMOR_STRAWLET }
# TODO: Add a gameplay way to obtain Sparks (enemy drops, rewards, secrets, etc.).
# No pickup/drop source is intentionally defined yet.
const SPARK_NAME := "SPARK"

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
			return 4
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
					return Rect2(180, 220, 120, 24)
				MainMenuButton.EDITOR:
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
	if _areas_menu_cache.has(expanded_area):
		return _areas_menu_cache[expanded_area]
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
	_areas_menu_cache[expanded_area] = items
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


# Tab interface geometry in logical 480x270 canvas coordinates.
# Top navigation: INVENTORY / STATS tabs shared by both pages.
# Inventory page: 3 category tabs above a 6x5 grid of 28x28 item squares on
# the left; a compact item preview above a wide item-information panel on the right.
const INVENTORY_MENU_OPTIONS := ["INVENTORY", "STATS"]
const INVENTORY_MENU_PANEL := Rect2(6, 4, 468, 262)
const INVENTORY_PAGE_TAB_W := 116
const INVENTORY_PAGE_TAB_H := 22
const INVENTORY_PAGE_TAB_GAP := 6
const INVENTORY_PAGE_TAB_X := 121
const INVENTORY_PAGE_TAB_Y := 12


static func inventory_page_rect(index: int) -> Rect2:
	if index < 0 or index >= INVENTORY_MENU_OPTIONS.size():
		return Rect2()
	return Rect2(
		INVENTORY_PAGE_TAB_X + index * (INVENTORY_PAGE_TAB_W + INVENTORY_PAGE_TAB_GAP),
		INVENTORY_PAGE_TAB_Y,
		INVENTORY_PAGE_TAB_W,
		INVENTORY_PAGE_TAB_H)


static func inventory_nav_rect(index: int) -> Rect2:
	return inventory_page_rect(index)


static func inventory_page_at(pos: Vector2) -> int:
	for i in range(INVENTORY_MENU_OPTIONS.size()):
		if inventory_page_rect(i).has_point(pos):
			return i
	return -1


static func inventory_nav_at(pos: Vector2) -> int:
	return inventory_page_at(pos)


# Compatibility aliases for the primary Inventory/Stats navigation tabs.
static func inventory_menu_rect(index: int) -> Rect2:
	return inventory_page_rect(index)


static func inventory_menu_at(pos: Vector2) -> int:
	return inventory_page_at(pos)


static func inventory_slot_rect(slot: int) -> Rect2:
	match slot:
		EquipSlot.WEAPON:
			return Rect2(60, 80, 116, 82)
		EquipSlot.SHIELD:
			return Rect2(182, 80, 116, 82)
		EquipSlot.ARMOR:
			return Rect2(304, 80, 116, 82)
	return Rect2()


# Inventory page geometry in logical 480x270 canvas coordinates.
# Left panel: 3 category tabs above a 6x5 grid of 28x28 item squares.
# Right panel: compact item preview above the stats and special ability.
const INVENTORY_COLS := 6
const INVENTORY_ROWS := 5
const INVENTORY_GRID_COUNT := 30
# Inventory category display labels use US "ARMOR", matching code identifiers.
const INVENTORY_TAB_LABELS := ["WEAPON", "SHIELD", "ARMOR"]
const INVENTORY_TAB_W := 58
const INVENTORY_TAB_H := 22
const INVENTORY_TAB_GAP := 4
const INVENTORY_TAB_X := 22
const INVENTORY_TAB_Y := 42
const INVENTORY_GRID_X := 22
const INVENTORY_GRID_Y := 76
const INVENTORY_SLOT_SIZE := 28
const INVENTORY_SLOT_GAP := 2


static func inventory_panel_rect() -> Rect2:
	return Rect2(6, 4, 468, 262)


static func inventory_left_rect() -> Rect2:
	return Rect2(16, 40, 192, 194)


static func inventory_right_rect() -> Rect2:
	return Rect2(216, 42, 248, 196)


static func inventory_preview_rect() -> Rect2:
	return Rect2(216, 42, 248, 70)


static func inventory_detail_rect() -> Rect2:
	return Rect2(216, 114, 248, 124)


static func inventory_description_toggle_rect() -> Rect2:
	return Rect2(300, 89, 80, 14)


static func inventory_description_box_rect() -> Rect2:
	return Rect2(228, 88, 224, 22)


static func inventory_equip_rect() -> Rect2:
	return Rect2(216, 243, 114, 15)


static func inventory_back_rect() -> Rect2:
	# The intermediate choice menu is gone; kept as an empty legacy helper.
	return Rect2()


static func inventory_close_rect() -> Rect2:
	return Rect2(406, 243, 58, 15)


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


const INVENTORY_STATS_ROW_X := 30
const INVENTORY_STATS_ROW_Y := 46
const INVENTORY_STATS_ROW_W := 430
const INVENTORY_STATS_ROW_H := 23
const INVENTORY_STATS_ROW_GAP := 0


static func inventory_stats_row_rect(index: int) -> Rect2:
	if index < 0 or index >= Progression.STAT_COUNT:
		return Rect2()
	return Rect2(
		INVENTORY_STATS_ROW_X,
		INVENTORY_STATS_ROW_Y + index * (INVENTORY_STATS_ROW_H + INVENTORY_STATS_ROW_GAP),
		INVENTORY_STATS_ROW_W,
		INVENTORY_STATS_ROW_H)


static func inventory_stats_row_at(pos: Vector2) -> int:
	for i in range(Progression.STAT_COUNT):
		if inventory_stats_row_rect(i).has_point(pos):
			return i
	return -1


static func inventory_stats_spend_rect() -> Rect2:
	return Rect2(252, 243, 148, 15)


static func equipment_name(slot: int, item: int) -> String:
	var def: Dictionary = equipment_def(slot, item)
	return str(def.get("name", ""))


static func _equipment_template_values(slot: int, item: int, def: Dictionary) -> Dictionary:
	var speed_text: String = ""
	if slot == EquipSlot.WEAPON:
		speed_text = attack_speed_label(item)
	var values: Dictionary = {
		"name": str(def.get("name", "")),
		"physical": stat_number_label(float(def.get("physical", 0.0))),
		"magical": stat_number_label(float(def.get("magical", 0.0))),
		"range": stat_number_label(float(def.get("range", 0.0))),
		"speed": speed_text,
		"protection": str(def.get("protection", "")),
		"bonus": "",
	}
	if slot == EquipSlot.SHIELD:
		values["bonus"] = stat_number_label(NO_SHIELD_ATTACK_SPEED_BONUS)
	elif slot == EquipSlot.ARMOR:
		values["bonus"] = stat_number_label(NO_ARMOR_ATTACK_SPEED_BONUS)
	return values


static func _format_template(template: String, values: Dictionary) -> String:
	var result: String = template
	for key in values.keys():
		result = result.replace("{" + str(key) + "}", str(values[key]))
	return result


static func equipment_desc(slot: int, item: int) -> String:
	var def: Dictionary = equipment_def(slot, item)
	if def.is_empty():
		return ""
	var template: String = str(def.get("description", ""))
	return _format_template(template, _equipment_template_values(slot, item, def))


static func equipment_short_description(slot: int, item: int) -> String:
	var def: Dictionary = equipment_def(slot, item)
	if def.is_empty():
		return ""
	return str(def.get("short_description", ""))


# Inventory detail entries: [stat label, value] rows for every equipment item.
static func equipment_stats(slot: int, item: int) -> Array:
	var def: Dictionary = equipment_def(slot, item)
	if def.is_empty():
		return []
	match slot:
		EquipSlot.WEAPON:
			return [
				["PHYSICAL DAMAGE", stat_number_label(float(def.get("physical", 0.0)))],
				["MAGICAL DAMAGE", stat_number_label(float(def.get("magical", 0.0)))],
				["RANGE", stat_number_label(float(def.get("range", 0.0)))],
				["ATTACK SPEED", attack_speed_label(item)],
			]
		EquipSlot.SHIELD:
			var shield_rows: Array = [["BLOCK TYPE", str(def.get("block_type", "NONE"))]]
			if def.has("block_damage"):
				shield_rows.append(["BLOCK DAMAGE", str(def["block_damage"])])
			if def.has("block_cost_pct"):
				shield_rows.append(["BLOCK COST", format_signed_percent(int(def["block_cost_pct"]))])
			return shield_rows
		EquipSlot.ARMOR:
			# Protection is the only armor stat; the damage matrix remains an
			# internal gameplay rule, not an inventory stat row.
			return [["PROTECTION", str(def.get("protection", "NONE"))]]
	return []


static func equipment_ability_name(slot: int, item: int) -> String:
	var def: Dictionary = equipment_def(slot, item)
	return str(def.get("ability_name", ""))


static func equipment_ability(slot: int, item: int) -> String:
	var def: Dictionary = equipment_def(slot, item)
	if def.is_empty():
		return ""
	var template: String = str(def.get("ability", ""))
	if template == "":
		return ""
	return _format_template(template, _equipment_template_values(slot, item, def))


static func equipment_accent(slot: int, item: int) -> Color:
	var def: Dictionary = equipment_def(slot, item)
	if def.is_empty():
		return Color.WHITE
	return rgb(int(def.get("accent", 0xFFFFFF)))


static func format_signed_percent(pct: int) -> String:
	return "%+d%%" % pct


static func shield_block_type(item: int) -> String:
	return str(equipment_def(EquipSlot.SHIELD, item).get("block_type", "NONE"))


static func shield_block_damage(item: int) -> String:
	return str(equipment_def(EquipSlot.SHIELD, item).get("block_damage", "NONE"))


static func shield_block_cost_pct(item: int) -> int:
	return int(equipment_def(EquipSlot.SHIELD, item).get("block_cost_pct", 0))


static func shield_blocks_direction(item: int, dx: float, facing: int) -> bool:
	var f: float = float(facing)
	match shield_block_type(item):
		"FRONT":
			return dx * f >= -5.0
		"BACK":
			return dx * f <= 5.0
		"FULL":
			return true
	return false


static func shield_blocks_damage_type(item: int, damage_type: int) -> bool:
	var blocks: String = shield_block_damage(item)
	if blocks == "BOTH":
		return true
	if blocks == "PHYSICAL":
		return damage_type == DamageType.PHYSICAL
	if blocks == "MAGICAL":
		return damage_type == DamageType.MAGICAL
	return false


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

# Public zone/area helper retained for callers; current systems use Level
# definitions and ROOM_SURFACE/ROOM_AREA directly.
static func zone_is_underground(z: int) -> bool:
	return not bool(Levels.for_zone(z).get("surface", true))

const AREA_COUNT := 3

# The keep is split into three separate areas. Each area gathers one surface
# zone with its underground counterpart.
#   Area 0: The Ashen Gate + The Catacombs
#   Area 1: The Broken Ramparts + The Reliquary
#   Area 2: The King's Approach + The Throne of Ash
static func area_for_zone(z: int) -> int:
	var def: Dictionary = Levels.for_zone(z)
	if def.is_empty():
		return 0
	return int(def.get("area", 0))

# Retained public helper; current gameplay tracks room/area through
# ROOM_AREA and current_room rather than position-to-area queries.
static func area_for_position(x: float, y: float) -> int:
	return area_for_zone(zone_for_player(x, y))

# Rooms are the actual camera/visibility spaces used by the room-transition
# system. Several rooms can belong to one macro area (surface + underground).
enum Room { GATEHOUSE, CATACOMBS, RAMPARTS, RELIQUARY, APPROACH }

const ROOM_AREA := [0, 0, 1, 1, 2]
const ROOM_SURFACE := [true, false, true, false, true]

static func _fallback_room_camera() -> Dictionary:
	return {
		"min_x": 0.0,
		"max_x": maxf(0.0, float(MAP_PIXEL_WIDTH - WIDTH)),
		"min_y": 0.0,
		"max_y": maxf(0.0, float(MAP_PIXEL_HEIGHT - HEIGHT)),
	}

static func _is_valid_room_camera(camera) -> bool:
	if not (camera is Dictionary):
		return false
	var cam: Dictionary = camera
	for key in ["min_x", "max_x", "min_y", "max_y"]:
		if not cam.has(key):
			return false
	return float(cam["min_x"]) <= float(cam["max_x"]) and float(cam["min_y"]) <= float(cam["max_y"])

static func _build_room_cameras() -> Array:
	var cams: Array = Levels.room_cameras()
	while cams.size() < Room.size():
		cams.append({})
	for room in range(cams.size()):
		if not _is_valid_room_camera(cams[room]):
			push_error("Room %d is missing valid camera bounds; using fallback bounds." % room)
			cams[room] = _fallback_room_camera()
	return cams

# Camera bounds are kept inside the room so the next room can never leak into
# view before the player walks through its doorway. Missing/invalid entries
# are replaced with safe fallback bounds with an error above.
static var ROOM_CAMERA: Array = _build_room_cameras()

static func room_camera(room_id: int) -> Dictionary:
	if room_id < 0 or room_id >= ROOM_CAMERA.size() or not _is_valid_room_camera(ROOM_CAMERA[room_id]):
		push_error("Invalid room id %d for camera lookup; using fallback bounds." % room_id)
		return _fallback_room_camera()
	return ROOM_CAMERA[room_id]

static func room_for_zone(z: int) -> int:
	var def: Dictionary = Levels.for_zone(z)
	if def.is_empty():
		push_error("Unknown zone for room lookup: %d" % z)
		return Room.GATEHOUSE
	var room: int = int(def.get("room", -1))
	if room < 0 or room >= Room.size():
		push_error("Zone %d has invalid room %d" % [z, room])
		return Room.GATEHOUSE
	return room

static func room_for_position(x: float, y: float) -> int:
	return room_for_zone(zone_for_player(x, y))

static func room_is_surface(room: int) -> bool:
	return room == Room.GATEHOUSE or room == Room.RAMPARTS or room == Room.APPROACH

# Retained public predicate; renderer currently uses ROOM_SURFACE through the
# surface/underground transition cover logic.
static func room_is_underground(room: int) -> bool:
	return room == Room.CATACOMBS or room == Room.RELIQUARY

# Authoritative zone partition thresholds. Player coordinates are continuous
# world pixels (feet position), while tile coordinates are discrete columns
# and rows; the edge values differ slightly to preserve existing transitions
# and tile rendering behavior.
const ZONE_UNDERGROUND_PLAYER_Y := 486.0
const ZONE_CATACOMBS_PLAYER_MAX_X := 54.0 * TILE
const ZONE_GATEHOUSE_PLAYER_MAX_X := 36.0 * TILE
const ZONE_RAMPARTS_PLAYER_MAX_X := 65.0 * TILE
const ZONE_APPROACH_PLAYER_MAX_X := 80.0 * TILE
const ZONE_UNDERGROUND_ROW := 31
const ZONE_CATACOMBS_MAX_COL := 51
const ZONE_RELIQUARY_MAX_COL := 78
const ZONE_GATEHOUSE_MAX_COL := 36
const ZONE_RAMPARTS_MAX_COL := 65
const ZONE_APPROACH_MAX_COL := 78

static func zone_for_player(x: float, y: float) -> int:
	if y > ZONE_UNDERGROUND_PLAYER_Y:
		return Zone.CATACOMBS if x < ZONE_CATACOMBS_PLAYER_MAX_X else Zone.RELIQUARY
	if x < ZONE_GATEHOUSE_PLAYER_MAX_X:
		return Zone.GATEHOUSE
	if x < ZONE_RAMPARTS_PLAYER_MAX_X:
		return Zone.RAMPARTS
	if x < ZONE_APPROACH_PLAYER_MAX_X:
		return Zone.APPROACH
	return Zone.THRONE

static func zone_for_tile(col: int, row: int) -> int:
	if row >= ZONE_UNDERGROUND_ROW:
		if col <= ZONE_CATACOMBS_MAX_COL:
			return Zone.CATACOMBS
		if col <= ZONE_RELIQUARY_MAX_COL:
			return Zone.RELIQUARY
		return Zone.THRONE
	if col < ZONE_GATEHOUSE_MAX_COL:
		return Zone.GATEHOUSE
	if col < ZONE_RAMPARTS_MAX_COL:
		return Zone.RAMPARTS
	if col < ZONE_APPROACH_MAX_COL:
		return Zone.APPROACH
	return Zone.THRONE

static var _levels_validated: bool = false
static var _levels_valid: bool = false

# Validates all level registry metadata and map geometry. Errors are reported
# with push_error and cached so repeated GameState construction stays cheap.
static func validate_levels(force: bool = false) -> bool:
	if _levels_validated and not force:
		return _levels_valid
	_levels_validated = true
	var ok: bool = true
	if Levels.MAP_WIDTH != MAP_WIDTH or Levels.MAP_HEIGHT != MAP_HEIGHT:
		push_error("Level validation: registry map size %dx%d does not match Data map size %dx%d" % [Levels.MAP_WIDTH, Levels.MAP_HEIGHT, MAP_WIDTH, MAP_HEIGHT])
		ok = false
	var defs: Array = Levels.all()
	if defs.is_empty():
		push_error("Level validation: no level definitions registered")
		_levels_valid = false
		return false
	var seen_zones: Dictionary = {}
	var entered_rooms: Dictionary = {}
	var checkpoint_count: int = 0
	for def in defs:
		var level_id: String = str(def.get("id", "<unknown>"))
		var zone: int = -1
		if not def.has("zone"):
			push_error("Level validation: %s is missing zone" % level_id)
			ok = false
		else:
			zone = int(def["zone"])
			if zone < 0 or zone >= Zone.size():
				push_error("Level validation: %s zone %d is not a Data.Zone entry" % [level_id, zone])
				ok = false
			elif seen_zones.has(zone):
				push_error("Level validation: %s zone %d duplicates %s" % [level_id, zone, str(seen_zones[zone])])
				ok = false
			else:
				seen_zones[zone] = level_id
		var room: int = -1
		if not def.has("room"):
			push_error("Level validation: %s is missing room" % level_id)
			ok = false
		else:
			room = int(def["room"])
			if room < 0 or room >= Room.size():
				push_error("Level validation: %s room %d is not a Data.Room entry" % [level_id, room])
				ok = false
				room = -1
			else:
				entered_rooms[room] = true
		if not def.has("area"):
			push_error("Level validation: %s is missing area" % level_id)
			ok = false
		else:
			var area: int = int(def["area"])
			if area < 0 or area >= AREA_COUNT:
				push_error("Level validation: %s area %d is outside 0..%d" % [level_id, area, AREA_COUNT - 1])
				ok = false
			elif room >= 0 and area != int(ROOM_AREA[room]):
				push_error("Level validation: %s room %d area %d does not match ROOM_AREA[%d] = %d" % [level_id, room, area, room, int(ROOM_AREA[room])])
				ok = false
		if def.has("surface") and room >= 0 and bool(def["surface"]) != bool(ROOM_SURFACE[room]):
			push_error("Level validation: %s surface %s does not match ROOM_SURFACE[%d]" % [level_id, str(def["surface"]), room])
			ok = false
		if not def.has("map_rect") or not (def["map_rect"] is Dictionary):
			push_error("Level validation: %s is missing a valid map_rect dictionary" % level_id)
			ok = false
		else:
			var rect: Dictionary = def["map_rect"]
			var rect_keys_ok: bool = true
			for key in ["col", "row", "cols", "rows"]:
				if not rect.has(key):
					push_error("Level validation: %s map_rect is missing '%s'" % [level_id, key])
					ok = false
					rect_keys_ok = false
			if rect_keys_ok:
				var col0: int = int(rect["col"])
				var row0: int = int(rect["row"])
				var cols: int = int(rect["cols"])
				var rows_count: int = int(rect["rows"])
				if cols <= 0 or rows_count <= 0:
					push_error("Level validation: %s map_rect has non-positive size %dx%d" % [level_id, cols, rows_count])
					ok = false
				if col0 < 0 or row0 < 0 or col0 + cols > MAP_WIDTH or row0 + rows_count > MAP_HEIGHT:
					push_error("Level validation: %s map_rect (%d,%d %dx%d) does not fit within %dx%d" % [level_id, col0, row0, cols, rows_count, MAP_WIDTH, MAP_HEIGHT])
					ok = false
				var map_path: String = str(def.get("map_path", ""))
				var lines: Array = []
				if map_path != "":
					lines = Levels.read_map_lines(map_path)
				if lines.is_empty():
					push_error("Level validation: %s map file is missing or empty: %s" % [level_id, map_path])
					ok = false
				else:
					if lines.size() != rows_count:
						push_error("Level validation: %s map file %s has %d rows, map_rect expects %d" % [level_id, map_path, lines.size(), rows_count])
						ok = false
					for i in range(lines.size()):
						var src: String = str(lines[i])
						if cols > 0 and src.length() != cols:
							push_error("Level validation: %s map file %s row %d has %d columns, map_rect expects %d" % [level_id, map_path, i, src.length(), cols])
							ok = false
		if def.has("tile_bounds"):
			var tb: Dictionary = def["tile_bounds"]
			var tb_keys_ok: bool = true
			for key in ["min_col", "max_col", "min_row", "max_row"]:
				if not tb.has(key):
					push_error("Level validation: %s tile_bounds is missing '%s'" % [level_id, key])
					ok = false
					tb_keys_ok = false
			if tb_keys_ok:
				if int(tb["min_col"]) > int(tb["max_col"]) or int(tb["min_row"]) > int(tb["max_row"]):
					push_error("Level validation: %s tile_bounds has min > max" % level_id)
					ok = false
				if int(tb["min_col"]) < 0 or int(tb["min_row"]) < 0 or int(tb["max_col"]) >= MAP_WIDTH or int(tb["max_row"]) >= MAP_HEIGHT:
					push_error("Level validation: %s tile_bounds lies outside %dx%d" % [level_id, MAP_WIDTH, MAP_HEIGHT])
					ok = false
		if def.has("checkpoint"):
			checkpoint_count += 1
			if not (def["checkpoint"] is Dictionary):
				push_error("Level validation: %s checkpoint must be a dictionary" % level_id)
				ok = false
			else:
				var cp: Dictionary = def["checkpoint"]
				var cp_keys_ok: bool = true
				for key in ["shrine_x", "floor_y", "respawn_x", "name"]:
					if not cp.has(key):
						push_error("Level validation: %s checkpoint is missing '%s'" % [level_id, key])
						ok = false
						cp_keys_ok = false
				if cp_keys_ok:
					var shrine_x: float = float(cp["shrine_x"])
					var floor_y: float = float(cp["floor_y"])
					var respawn_x: float = float(cp["respawn_x"])
					if not def.has("tile_bounds"):
						push_error("Level validation: %s has a checkpoint but no tile_bounds" % level_id)
						ok = false
					else:
						var bounds: Dictionary = def["tile_bounds"]
						if bounds.has("min_col") and bounds.has("max_col") and bounds.has("min_row") and bounds.has("max_row"):
							var world_min_x: float = float(int(bounds["min_col"])) * float(TILE)
							var world_max_x: float = float(int(bounds["max_col"]) + 1) * float(TILE)
							var world_min_y: float = float(int(bounds["min_row"])) * float(TILE)
							var world_max_y: float = float(int(bounds["max_row"]) + 1) * float(TILE)
							for point in [[shrine_x, floor_y], [respawn_x, floor_y]]:
								var px: float = float(point[0])
								var py: float = float(point[1])
								if px < world_min_x or px > world_max_x or py < world_min_y or py > world_max_y:
									push_error("Level validation: %s checkpoint point (%.1f, %.1f) is outside room %d tile bounds" % [level_id, px, py, room])
									ok = false
					if room >= 0:
						if room_for_position(shrine_x, floor_y - 1.0) != room:
							push_error("Level validation: %s checkpoint shrine is not in its declared room %d" % [level_id, room])
							ok = false
						if room_for_position(respawn_x, floor_y - 1.0) != room:
							push_error("Level validation: %s checkpoint respawn is not in its declared room %d" % [level_id, room])
							ok = false
	if checkpoint_count == 0:
		push_error("Level validation: no checkpoints defined")
		ok = false
	var raw_cameras: Array = Levels.room_cameras()
	for room_key in entered_rooms.keys():
		var room_id: int = int(room_key)
		if room_id < 0 or room_id >= raw_cameras.size() or not _is_valid_room_camera(raw_cameras[room_id]):
			push_error("Level validation: entered room %d has missing or invalid ROOM_CAMERA bounds" % room_id)
			ok = false
	_levels_valid = ok
	return ok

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

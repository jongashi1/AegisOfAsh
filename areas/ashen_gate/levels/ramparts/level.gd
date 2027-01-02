extends RefCounted
# Level definition for The Broken Ramparts.
# Numeric IDs match Data.Zone, Data.Room and the macro-area index.

const TILE_PX := 16.0

const DATA := {
	"id": "ramparts",
	"zone": 2,
	"room": 2,
	"area": 1,
	"surface": true,
	"menu_label": "RAMPARTS",
	"title": "THE BROKEN RAMPARTS",
	"subtitle": "A WHETTED BLADE MAY CLEAVE THE WAY",
	"map_path": "res://areas/ashen_gate/levels/ramparts/map.txt",
	"map_rect": {"col": 36, "row": 0, "cols": 29, "rows": 31},
	"backgrounds": {
		"default": "res://levels/ramparts/ramparts.png",
	},
	"tile_bounds": {"min_col": 36, "max_col": 64, "min_row": 0, "max_row": 30},
	"room_camera": {"min_x": 568.0, "max_x": 568.0, "min_y": 0.0, "max_y": 322.0},
	"theme": {
		"tile": [0x4B3A49, 0x433342, 0x765F6D, 0x9D8188, 0x2C202D, 0x382A37],
		"platform": [0x8E6346, 0xC99A64, 0x523528, 0xE8AE5E],
		"flame_outer": 0xFF8438,
		"flame_core": 0xFFE08A,
		"glow": 0xFF9A4D,
	},
	"checkpoint": {
		"shrine_x": 624.0,
		"floor_y": 480.0,
		"respawn_x": 644.0,
		"name": "RAMPARTS",
	},
	"enemies": [
		{"kind": "HUSK", "x": 836.0, "y": 480.0, "min_x": 812.0, "max_x": 858.0, "facing": -1},
		{"kind": "SENTINEL", "x": 980.0, "y": 480.0, "min_x": 980.0, "max_x": 980.0, "facing": -1},
		{"kind": "BAT", "x": 940.0, "y": 336.0, "min_x": 920.0, "max_x": 962.0, "facing": -1},
	],
	"items": [
		{"kind": "MOTE", "x": 848.0, "y": 390.0, "order": 6},
		{"kind": "MOTE", "x": 880.0, "y": 390.0, "order": 7},
		{"kind": "ARMOR_STRAWLET", "x": 864.0, "y": 390.0, "order": 8},
	],
	"surface_torches": [
		[41.5 * TILE_PX, 480.0], [52.5 * TILE_PX, 480.0], [58.5 * TILE_PX, 480.0],
	],
	"wall_torches": [],
}

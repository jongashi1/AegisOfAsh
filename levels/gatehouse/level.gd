extends RefCounted
# Level definition for The Ashen Gate (Gatehouse).
# Numeric IDs match Data.Zone, Data.Room and the macro-area index.

const DATA := {
	"id": "gatehouse",
	"zone": 0,
	"room": 0,
	"area": 0,
	"surface": true,
	"menu_label": "ASHEN GATE",
	"title": "THE ASHEN GATE",
	"subtitle": "WHERE THE LAST EMBER WAKES",
	"map_path": "res://levels/gatehouse/map.txt",
	"map_rect": {"col": 0, "row": 0, "cols": 36, "rows": 31},
	"backgrounds": {
		"default": "res://levels/gatehouse/gatehouse.png",
	},
	"tile_bounds": {"min_col": 0, "max_col": 37, "min_row": 0, "max_row": 30},
	"room_camera": {"min_x": 0.0, "max_x": 128.0, "min_y": 0.0, "max_y": 322.0},
	"area_camera": {"min_x": 0.0, "max_x": 352.0, "min_y": 0.0, "max_y": 402.0},
	"theme": {
		"tile": [0x3B3552, 0x342F4A, 0x625B80, 0x8B82A6, 0x262238, 0x2C2840],
		"platform": [0x9A6A45, 0xD3A16A, 0x5A3A2B, 0xE8BC72],
		"flame_outer": 0xFF8A3C,
		"flame_core": 0xFFE39A,
		"glow": 0xFF9B4A,
	},
	"checkpoint": {
		"shrine_x": 120.0,
		"floor_y": 480.0,
		"respawn_x": 136.0,
		"name": "ASHEN GATE",
	},
	"enemies": [
		{"kind": "HUSK", "x": 302.0, "y": 480.0, "min_x": 288.0, "max_x": 318.0, "facing": -1},
		{"kind": "HUSK", "x": 500.0, "y": 480.0, "min_x": 450.0, "max_x": 545.0, "facing": -1},
		{"kind": "BAT", "x": 260.0, "y": 330.0, "min_x": 240.0, "max_x": 290.0, "facing": -1},
	],
	"items": [
		{"kind": "ARMOR_MAIL", "x": 48.0, "y": 444.0, "order": 2},
		{"kind": "MOTE", "x": 264.0, "y": 262.0, "order": 4},
	],
	"surface_torches": [[14.5 * 16.0, 480.0], [33.0 * 16.0, 480.0]],
	"wall_torches": [],
}

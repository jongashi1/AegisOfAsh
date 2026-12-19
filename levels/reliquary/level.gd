extends RefCounted
# Level definition for The Reliquary.
# Numeric IDs match Data.Zone, Data.Room and the macro-area index.

const DATA := {
	"id": "reliquary",
	"zone": 3,
	"room": 3,
	"area": 1,
	"surface": false,
	"menu_label": "RELIQUARY",
	"title": "THE RELIQUARY",
	"subtitle": "A WARD SLEEPS AROUND THE AEGIS CORE",
	"map_path": "res://levels/reliquary/map.txt",
	"map_rect": {"col": 52, "row": 31, "cols": 26, "rows": 11},
	"backgrounds": {
		"default": "res://levels/reliquary/reliquary.png",
	},
	"tile_bounds": {"min_col": 52, "max_col": 105, "min_row": 30, "max_row": 41},
	"room_camera": {"min_x": 840.0, "max_x": 840.0, "min_y": 402.0, "max_y": 402.0},
	"area_camera": {"min_x": 576.0, "max_x": 784.0, "min_y": 0.0, "max_y": 402.0},
	"theme": {
		"tile": [0x27414C, 0x213842, 0x456976, 0x6B96A0, 0x14252F, 0x1B303A],
		"platform": [0x4A7B83, 0x8BC8C5, 0x27444D, 0xA7F4E6],
		"flame_outer": 0x63E3DA,
		"flame_core": 0xE4FFFA,
		"glow": 0x6DEBE0,
	},
	"checkpoint": {
		"shrine_x": 936.0,
		"floor_y": 640.0,
		"respawn_x": 952.0,
		"name": "RELIQUARY",
	},
	"enemies": [
		{"kind": "BAT", "x": 1095.0, "y": 535.0, "min_x": 1075.0, "max_x": 1140.0, "facing": -1},
		{"kind": "SENTINEL", "x": 1216.0, "y": 528.0, "min_x": 1216.0, "max_x": 1216.0, "facing": -1},
	],
	"items": [
		{"kind": "SHIELD", "x": 1200.0, "y": 566.0, "order": 1},
		{"kind": "ARMOR_PLATE", "x": 1240.0, "y": 566.0, "order": 3},
	],
	"surface_torches": [],
	"wall_torches": [
		[60.4 * 16.0, 532.0], [68.2 * 16.0, 528.0], [70.3 * 16.0, 516.0],
	],
}

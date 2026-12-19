extends RefCounted
# Level definition for The King's Approach.
# Numeric IDs match Data.Zone, Data.Room and the macro-area index.

const DATA := {
	"id": "approach",
	"zone": 4,
	"room": 4,
	"area": 2,
	"surface": true,
	"menu_label": "KING'S APPROACH",
	"title": "THE KING'S APPROACH",
	"subtitle": "ONLY THE HOLLOW KING REMAINS",
	"map_path": "res://levels/approach/map.txt",
	"map_rect": {"col": 65, "row": 0, "cols": 13, "rows": 31},
	"backgrounds": {
		"default": "res://levels/approach/approach.png",
	},
	"tile_bounds": {"min_col": 63, "max_col": 105, "min_row": 0, "max_row": 30},
	"room_camera": {"min_x": 1008.0, "max_x": 1216.0, "min_y": 0.0, "max_y": 322.0},
	"area_camera": {"min_x": 1024.0, "max_x": 1216.0, "min_y": 0.0, "max_y": 402.0},
	"theme": {
		"tile": [0x3E2D44, 0x37283D, 0x6A4E6E, 0x927098, 0x241729, 0x2F2135],
		"platform": [0x7D5450, 0xC18D7A, 0x472E32, 0xF0A05A],
		"flame_outer": 0xFF7E3A,
		"flame_core": 0xFFE08A,
		"glow": 0xFF8E4D,
	},
	"checkpoint": {
		"shrine_x": 1056.0,
		"floor_y": 480.0,
		"respawn_x": 1072.0,
		"name": "KING'S APPROACH",
	},
	"enemies": [
		{"kind": "BAT", "x": 1218.0, "y": 404.0, "min_x": 1195.0, "max_x": 1238.0, "facing": -1},
		{"kind": "SENTINEL", "x": 1224.0, "y": 480.0, "min_x": 1224.0, "max_x": 1224.0, "facing": -1},
	],
	"items": [],
	"surface_torches": [[65.3 * 16.0, 480.0], [72.4 * 16.0, 480.0]],
	"wall_torches": [],
}

extends RefCounted
# Level definition for The Throne of Ash (boss arena, shares the Approach room).
# Numeric IDs match Data.Zone, Data.Room and the macro-area index.

const DATA := {
	"id": "throne",
	"zone": 5,
	"room": 4,
	"area": 2,
	"surface": true,
	"title": "THE THRONE OF ASH",
	"subtitle": "THE EMBER CROWN REMEMBERS ITS LORD",
	"map_path": "res://levels/throne/map.txt",
	"map_rect": {"col": 78, "row": 0, "cols": 28, "rows": 42},
	"backgrounds": {
		"default": "res://levels/throne/throne.png",
		"hot": "res://levels/throne/throne_hot.png",
	},
	"area_camera": {"min_x": 1024.0, "max_x": 1216.0, "min_y": 0.0, "max_y": 402.0},
	"theme": {
		"tile": [0x30233A, 0x291E33, 0x553D61, 0x7D5B85, 0x190F21, 0x22172B],
		"platform": [0x4E3E65, 0x8B72A6, 0x2A2038, 0xF08A4B],
		"flame_outer": 0xFF6B35,
		"flame_core": 0xFFE08A,
		"glow": 0xF0763A,
	},
	"enemies": [],
	"items": [],
	"surface_torches": [[82.6 * 16.0, 480.0], [99.2 * 16.0, 480.0]],
	"wall_torches": [],
}

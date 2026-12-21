extends RefCounted
# Level definition for The Catacombs.
# Numeric IDs match Data.Zone, Data.Room and the macro-area index.

const TILE_PX := 16.0

const DATA := {
	"id": "catacombs",
	"zone": 1,
	"room": 1,
	"area": 0,
	"surface": false,
	"menu_label": "CATACOMBS",
	"title": "THE CATACOMBS",
	"subtitle": "OLD FIRES STIR BENEATH THE KEEP",
	"map_path": "res://areas/ashen_gate/levels/catacombs/map.txt",
	"map_rect": {"col": 0, "row": 31, "cols": 52, "rows": 11},
	"backgrounds": {
		"default": "res://levels/catacombs/catacombs.png",
	},
	"tile_bounds": {"min_col": 0, "max_col": 51, "min_row": 30, "max_row": 41},
	"room_camera": {"min_x": 0.0, "max_x": 352.0, "min_y": 300.0, "max_y": 402.0},
	"theme": {
		"tile": [0x2B2B46, 0x252540, 0x4B4B6C, 0x6E6E91, 0x18182A, 0x202036],
		"platform": [0x7D6350, 0xBC9C76, 0x46352D, 0x6EC6B8],
		"flame_outer": 0xFF9B3D,
		"flame_core": 0xFFE7A6,
		"glow": 0xF2A24A,
	},
	"checkpoint": {
		"shrine_x": 440.0,
		"floor_y": 640.0,
		"respawn_x": 456.0,
		"name": "CATACOMBS",
	},
	"enemies": [
		{"kind": "BAT", "x": 290.0, "y": 528.0, "min_x": 280.0, "max_x": 320.0, "facing": -1},
		{"kind": "HUSK", "x": 690.0, "y": 640.0, "min_x": 660.0, "max_x": 725.0, "facing": -1},
		{"kind": "BAT", "x": 610.0, "y": 560.0, "min_x": 565.0, "max_x": 635.0, "facing": -1},
		{"kind": "SENTINEL", "x": 824.0, "y": 560.0, "min_x": 824.0, "max_x": 824.0, "facing": -1},
	],
	"items": [
		# "SWORD" is the legacy serialized ItemKind name for Emberbrand.
		{"kind": "SWORD", "x": 800.0, "y": 604.0, "order": 0},
		{"kind": "MOTE", "x": 288.0, "y": 518.0, "order": 5},
	],
	"surface_torches": [],
	"wall_torches": [
		[19.6 * TILE_PX, 530.0], [33.4 * TILE_PX, 530.0], [41.5 * TILE_PX, 528.0],
		[48.8 * TILE_PX, 530.0],
	],
}

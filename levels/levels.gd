extends RefCounted
# Registry for the per-level folders under res://levels/.
# Each folder holds its own level.gd, map.txt, background picture and
# background painter. The shared world grid is assembled from those pieces.

const MAP_WIDTH := 106
const MAP_HEIGHT := 42

const Gatehouse = preload("res://levels/gatehouse/level.gd")
const Catacombs = preload("res://levels/catacombs/level.gd")
const Ramparts = preload("res://levels/ramparts/level.gd")
const Reliquary = preload("res://levels/reliquary/level.gd")
const Approach = preload("res://levels/approach/level.gd")
const Throne = preload("res://levels/throne/level.gd")

static var _defs: Array = []
static var _map_rows: Array = []


static func all() -> Array:
	if _defs.is_empty():
		_defs = [
			Gatehouse.DATA,
			Catacombs.DATA,
			Ramparts.DATA,
			Reliquary.DATA,
			Approach.DATA,
			Throne.DATA,
		]
	return _defs


static func for_zone(zone: int) -> Dictionary:
	for def in all():
		if int(def["zone"]) == zone:
			return def
	return {}


static func map_rows() -> Array:
	if not _map_rows.is_empty():
		return _map_rows
	var grid: Array = []
	for r in range(MAP_HEIGHT):
		grid.append(".".repeat(MAP_WIDTH))
	for def in all():
		var rect: Dictionary = def["map_rect"]
		var col0: int = int(rect["col"])
		var row0: int = int(rect["row"])
		var cols: int = int(rect["cols"])
		var rows_count: int = int(rect["rows"])
		var path: String = str(def["map_path"])
		var text: String = FileAccess.get_file_as_string(path)
		if text == "":
			push_error("Level map is missing or empty: %s" % path)
			continue
		var lines: Array = []
		for raw_line in text.split("\n"):
			var line: String = str(raw_line).strip_edges()
			if line != "":
				lines.append(line)
		if lines.size() != rows_count:
			push_error("Level map %s has %d rows, expected %d" % [path, lines.size(), rows_count])
			continue
		for i in range(rows_count):
			var src: String = str(lines[i])
			if src.length() != cols:
				push_error("Level map %s row %d has %d columns, expected %d" % [path, i, src.length(), cols])
				continue
			var r: int = row0 + i
			if r < 0 or r >= MAP_HEIGHT or col0 < 0 or col0 + cols > MAP_WIDTH:
				push_error("Level map %s region is outside the world grid" % path)
				continue
			grid[r] = grid[r].substr(0, col0) + src + grid[r].substr(col0 + cols)
	_map_rows = grid
	return _map_rows


static func menu_levels() -> Array:
	var out: Array = []
	var checkpoint_index: int = 0
	for def in all():
		if not def.has("checkpoint"):
			continue
		out.append({
			"label": str(def.get("menu_label", def["title"])),
			"checkpoint": checkpoint_index,
		})
		checkpoint_index += 1
	return out


static func room_cameras() -> Array:
	var cams: Array = []
	for def in all():
		if not def.has("room_camera"):
			continue
		var room: int = int(def["room"])
		while cams.size() <= room:
			cams.append({})
		cams[room] = def["room_camera"]
	return cams


static func area_cameras() -> Array:
	var cams: Array = []
	for def in all():
		if not def.has("area_camera"):
			continue
		var area: int = int(def["area"])
		while cams.size() <= area:
			cams.append({})
		cams[area] = def["area_camera"]
	return cams


static func room_tile_bounds(room: int) -> Dictionary:
	for def in all():
		if int(def["room"]) == room and def.has("tile_bounds"):
			return def["tile_bounds"]
	return {"min_col": 0, "max_col": MAP_WIDTH - 1, "min_row": 0, "max_row": MAP_HEIGHT - 1}

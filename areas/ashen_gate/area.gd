extends RefCounted
# Level 1 is a single area containing six sections. Coordinates remain in
# the shared world grid so doors, transitions and encounter triggers line up.
const ID := "ashen_gate"
const TITLE := "The Ashen Gate"
const LEVELS := [
	preload("res://areas/ashen_gate/levels/gatehouse/level.gd"),
	preload("res://areas/ashen_gate/levels/catacombs/level.gd"),
	preload("res://areas/ashen_gate/levels/ramparts/level.gd"),
	preload("res://areas/ashen_gate/levels/reliquary/level.gd"),
	preload("res://areas/ashen_gate/levels/approach/level.gd"),
	preload("res://areas/ashen_gate/levels/throne/level.gd"),
]
const WIDTH := 106
const HEIGHT := 42
const SCENES := [
	"res://areas/ashen_gate/levels/gatehouse/level.tscn",
	"res://areas/ashen_gate/levels/catacombs/level.tscn",
	"res://areas/ashen_gate/levels/ramparts/level.tscn",
	"res://areas/ashen_gate/levels/reliquary/level.tscn",
	"res://areas/ashen_gate/levels/approach/level.tscn",
	"res://areas/ashen_gate/levels/throne/level.tscn",
]

static var _definitions: Array = []
static var _rows: Array = []

static func properties(state: SceneState, node: int) -> Dictionary:
	var result := {}
	for i in range(state.get_node_property_count(node)):
		result[str(state.get_node_property_name(node, i))] = state.get_node_property_value(node, i)
	return result

static func asset_properties(state: SceneState, node: int) -> Dictionary:
	var result := properties(state, node)
	if not result.has("category"):
		var instance: PackedScene = state.get_node_instance(node)
		if instance != null:
			var defaults := properties(instance.get_state(), 0)
			defaults.merge(result, true)
			return defaults
	return result

static func definitions() -> Array:
	if not _definitions.is_empty():
		return _definitions
	for path in SCENES:
		var state: SceneState = load(path).get_state()
		var root := properties(state, 0)
		var definition: Dictionary = root["metadata/definition"].duplicate(true)
		definition.erase("checkpoint")
		for key in ["enemies", "items", "surface_torches", "wall_torches"]:
			definition[key] = []
		var records := {}
		for i in range(1, state.get_node_count()):
			var p := asset_properties(state, i)
			var category: String = str(p.get("category", ""))
			if not category in ["checkpoint", "enemy", "pickup", "decor"]:
				continue
			var record: Dictionary = p.get("record", {}).duplicate(true)
			var position: Vector2 = p.get("position", Vector2.ZERO)
			var origin: Vector2 = p.get("original_position", position)
			var delta := position - origin
			var index := int(p.get("record_index", 0))
			if index < 0:
				index = 100000 + i
			var value := int(p.get("asset_value", 0))
			if record.is_empty():
				match category:
					"checkpoint":
						record = {"name": "Checkpoint", "shrine_x": position.x, "floor_y": position.y, "respawn_x": position.x + 16}
					"enemy":
						record = {"x": position.x, "y": position.y, "min_x": position.x - 16, "max_x": position.x + 16, "facing": -1}
					"pickup":
						record = {"x": position.x, "y": position.y, "order": index}
					"decor":
						record = {"x": position.x, "y": position.y, "source": "surface_torches" if value == 0 else "wall_torches"}
			if category == "enemy":
				record["kind"] = ["HUSK", "BAT", "SENTINEL"][clampi(value, 0, 2)]
			elif category == "pickup":
				record["kind"] = ["SWORD", "SHIELD", "ARMOR_MAIL", "ARMOR_PLATE", "MOTE", "ARMOR_STRAWLET"][clampi(value, 0, 5)]
			if category == "checkpoint":
				record["shrine_x"] = float(record["shrine_x"]) + delta.x
				record["floor_y"] = float(record["floor_y"]) + delta.y
				record["respawn_x"] = float(record["respawn_x"]) + delta.x
				definition["checkpoint"] = record
				continue
			var key := "enemies" if category == "enemy" else ("items" if category == "pickup" else str(record.get("source", "surface_torches")))
			if not records.has(key):
				records[key] = {}
			if category == "decor":
				records[key][index] = [float(record["x"]) + delta.x, float(record["y"]) + delta.y]
			else:
				record["x"] = float(record["x"]) + delta.x
				record["y"] = float(record["y"]) + delta.y
				if category == "enemy":
					record["min_x"] = float(record["min_x"]) + delta.x
					record["max_x"] = float(record["max_x"]) + delta.x
				records[key][index] = record
		for key in records:
			var indices: Array = records[key].keys()
			indices.sort()
			for index in indices:
				definition[key].append(records[key][index])
		_definitions.append(definition)
	return _definitions

static func map_rows() -> Array:
	if not _rows.is_empty():
		return _rows
	var rows: Array = []
	for y in range(HEIGHT):
		rows.append(".".repeat(WIDTH))
	for path in SCENES:
		var state: SceneState = load(path).get_state()
		for i in range(1, state.get_node_count()):
			var p := asset_properties(state, i)
			if str(p.get("category", "")) != "tile":
				continue
			var pos: Vector2 = p.get("position", Vector2.ZERO)
			var x := roundi(pos.x / 16.0)
			var y := roundi(pos.y / 16.0)
			var value := int(p.get("asset_value", 0))
			if x < 0 or x >= WIDTH or y < 0 or y >= HEIGHT or value < 0 or value > 5:
				continue
			var row: String = rows[y]
			rows[y] = row.substr(0, x) + ".#=^WH"[value] + row.substr(x + 1)
	_rows = rows
	return _rows

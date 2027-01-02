extends RefCounted
# Editable copies are stored under user:// and never modify official levels.

const World = preload("res://scripts/world.gd")
const Data = preload("res://scripts/data.gd")
const Levels = preload("res://levels/levels.gd")
const AreaReplica = preload("res://areas/ashen_gate/area.gd")
const MAX_WIDTH := 256
const MAX_HEIGHT := 96
const DIR := "user://custom_levels"
const CATALOG_PATH := "user://level_catalog.json"
const SYMBOLS := ".#=^WH"
const BUILTINS := [
	{"name": "Empty", "base": "tile", "value": 0, "color": "141321"},
	{"name": "Stone", "base": "tile", "value": 1, "color": "635b80"},
	{"name": "Platform", "base": "tile", "value": 2, "color": "c18d58"},
	{"name": "Spikes", "base": "tile", "value": 3, "color": "dc6860"},
	{"name": "Cracked stone", "base": "tile", "value": 4, "color": "a77b64"},
	{"name": "Ward", "base": "tile", "value": 5, "color": "62c9c1"},
	{"name": "Player start", "base": "start", "value": 0, "color": "ffe096"},
	{"name": "Exit", "base": "exit", "value": 0, "color": "77ddb4"},
	{"name": "Checkpoint", "base": "checkpoint", "value": 0, "color": "f19a52"},
	{"name": "Husk", "base": "enemy", "value": 0, "color": "d06474"},
	{"name": "Bat", "base": "enemy", "value": 1, "color": "b786df"},
	{"name": "Sentinel", "base": "enemy", "value": 2, "color": "bd827c"},
	{"name": "Mote", "base": "pickup", "value": 0, "color": "ffb45d"},
	{"name": "Standing torch", "base": "decor", "value": 0, "color": "ffb45d"},
	{"name": "Wall torch", "base": "decor", "value": 1, "color": "ffb45d"},
	{"name": "Sword pickup", "base": "pickup", "value": 0, "color": "ffb45d", "item_kind": "SWORD"},
	{"name": "Shield pickup", "base": "pickup", "value": 0, "color": "ffb45d", "item_kind": "SHIELD"},
	{"name": "Mail pickup", "base": "pickup", "value": 0, "color": "ffb45d", "item_kind": "ARMOR_MAIL"},
	{"name": "Plate pickup", "base": "pickup", "value": 0, "color": "ffb45d", "item_kind": "ARMOR_PLATE"},
	{"name": "Strawlmet pickup", "base": "pickup", "value": 0, "color": "ffc20e", "item_kind": "ARMOR_STRAWLET"},
]

var title := "Untitled"
var width := 80
var height := 32
# Each cell contains a catalogue index. Objects occupy a separate layer.
var cells: Array = []
var objects: Array = []
var catalog: Array = []
var background := "gatehouse"
var official_style := false
var exact_area := false

func _init() -> void:
	catalog = BUILTINS.duplicate(true)
	var extra = read_json(CATALOG_PATH)
	if extra is Array:
		for entry in extra:
			if valid_entry(entry):
				catalog.append(entry)
	new_blank()

func new_blank() -> void:
	title = "Untitled"
	width = 80
	height = 32
	background = "gatehouse"
	official_style = false
	exact_area = false
	cells.resize(width * height)
	cells.fill(0)
	for y in range(height - 2, height):
		for x in range(width):
			cells[y * width + x] = 1
	objects = [{"id": 6, "x": 3, "y": height - 3}, {"id": 7, "x": width - 4, "y": height - 3}]

func valid_entry(entry) -> bool:
	if not entry is Dictionary:
		return false
	if not str(entry.get("base", "")) in ["tile", "start", "exit", "checkpoint", "enemy", "pickup", "decor"]:
		return false
	var v := int(entry.get("value", -1))
	return not str(entry.get("name", "")).strip_edges().is_empty() and v >= 0 and (str(entry.base) != "tile" or v <= 5) and (str(entry.base) != "enemy" or v <= 2)

func add_entry(entry: Dictionary) -> bool:
	if not valid_entry(entry):
		return false
	catalog.append(entry.duplicate(true))
	return write_json(CATALOG_PATH, catalog.slice(BUILTINS.size()))

func paint(x: int, y: int, id: int, erase: bool) -> void:
	if x < 0 or y < 0 or x >= width or y >= height or id < 0 or id >= catalog.size():
		return
	exact_area = false
	if erase:
		cells[y * width + x] = 0
		objects = objects.filter(func(o): return int(o.x) != x or int(o.y) != y)
	elif catalog[id].base == "tile":
		cells[y * width + x] = id
	else:
		if catalog[id].base in ["start", "exit"]:
			var base: String = catalog[id].base
			objects = objects.filter(func(o): return catalog[int(o.id)].base != base)
		objects = objects.filter(func(o): return int(o.x) != x or int(o.y) != y)
		objects.append({"id": id, "x": x, "y": y})

func resize_level(new_width: int, new_height: int) -> void:
	exact_area = false
	new_width = clampi(new_width, 8, MAX_WIDTH)
	new_height = clampi(new_height, 8, MAX_HEIGHT)
	var next: Array = []
	next.resize(new_width * new_height)
	next.fill(0)
	for y in range(mini(height, new_height)):
		for x in range(mini(width, new_width)):
			next[y * new_width + x] = cells[y * width + x]
	objects = objects.filter(func(o): return int(o.x) < new_width and int(o.y) < new_height)
	cells = next
	width = new_width
	height = new_height

func to_map():
	var m = World.LevelMap.new()
	m.width = width
	m.height = height
	m.tiles.resize(width * height)
	for i in range(cells.size()):
		m.tiles[i] = int(catalog[int(cells[i])].value)
	return m

func find_object(base: String) -> Vector2i:
	for o in objects:
		if catalog[int(o.id)].base == base:
			return Vector2i(int(o.x), int(o.y))
	return Vector2i(-1, -1)

func import_official() -> void:
	var m = World.LevelMap.new(AreaReplica.map_rows())
	width = m.width
	height = m.height
	title = "Ashen Gate copy"
	background = "gatehouse"
	official_style = true
	exact_area = true
	cells.resize(width * height)
	for i in range(cells.size()):
		cells[i] = int(m.tiles[i]) if int(m.tiles[i]) <= 5 else 0
	objects = [{"id": 6, "x": 8, "y": 29, "px": 136.0, "py": 480.0}]
	for def in AreaReplica.definitions():
		for torch in def.get("surface_torches", []):
			objects.append({"id": 13, "x": floori(float(torch[0]) / 16), "y": floori(float(torch[1]) / 16) - 1, "px": float(torch[0]), "py": float(torch[1])})
		for torch in def.get("wall_torches", []):
			objects.append({"id": 14, "x": floori(float(torch[0]) / 16), "y": floori(float(torch[1]) / 16), "px": float(torch[0]), "py": float(torch[1])})
		if def.has("checkpoint"):
			var cp: Dictionary = def.checkpoint
			objects.append({"id": 8, "x": floori(float(cp.shrine_x) / 16.0), "y": floori(float(cp.floor_y) / 16.0) - 1, "px": float(cp.shrine_x), "py": float(cp.floor_y)})
		for e in def.get("enemies", []):
			var kind := str(e.kind)
			var id := 10 if kind == "BAT" else (11 if kind == "SENTINEL" else 9)
			objects.append({"id": id, "x": floori(float(e.x) / 16.0), "y": floori(float(e.y) / 16.0) - 1, "px": float(e.x), "py": float(e.y)})
		for item in def.get("items", []):
			var label := str(item.get("kind", "Pickup")).replace("_", " ").capitalize()
			var id := -1
			for i in range(catalog.size()):
				if catalog[i].base == "pickup" and (catalog[i].name == label or str(catalog[i].get("item_kind", "")) == str(item.kind)):
					id = i
					break
			if id < 0:
				id = catalog.size()
				catalog.append({"name": label, "base": "pickup", "value": 0, "color": "ffb45d", "item_kind": str(item.kind)})
			var x := floori(float(item.x) / 16.0)
			var y := floori(float(item.y) / 16.0)
			if x >= 0 and x < width and y >= 0 and y < height:
				objects.append({"id": id, "x": x, "y": y, "px": float(item.x), "py": float(item.y)})

static func read_json(path: String):
	if not FileAccess.file_exists(path):
		return null
	return JSON.parse_string(FileAccess.get_file_as_string(path))

static func write_json(path: String, data) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data, "\t"))
	return true

func save_level() -> bool:
	if DirAccess.make_dir_recursive_absolute(DIR) != OK:
		return false
	var key := title.to_lower().validate_filename().replace(".", "_").replace("/", "_")
	if key.is_empty():
		return false
	return write_json(DIR.path_join(key + ".json"), {"version": 1, "title": title, "width": width, "height": height, "cells": cells, "objects": objects, "catalog": catalog, "background": background, "official_style": official_style, "exact_area": exact_area})

func load_level(path: String) -> bool:
	var d = read_json(path)
	if not d is Dictionary or int(d.get("version", 0)) != 1:
		return false
	var w := int(d.get("width", 0))
	var h := int(d.get("height", 0))
	if w < 8 or w > MAX_WIDTH or h < 8 or h > MAX_HEIGHT:
		return false
	if not d.get("catalog") is Array or not d.get("cells") is Array or not d.get("objects") is Array:
		return false
	var cat: Array = d.catalog
	if cat.size() < BUILTINS.size() or d.cells.size() != w * h:
		return false
	for entry in cat:
		if not valid_entry(entry):
			return false
	for id in d.cells:
		if int(id) < 0 or int(id) >= cat.size() or cat[int(id)].base != "tile":
			return false
	for o in d.objects:
		if not o is Dictionary or int(o.get("id", -1)) < 0 or int(o.id) >= cat.size() or int(o.get("x", -1)) < 0 or int(o.x) >= w or int(o.get("y", -1)) < 0 or int(o.y) >= h:
			return false
	title = str(d.get("title", "Custom"))
	width = w
	height = h
	catalog = cat
	cells = d.cells
	objects = d.objects
	background = str(d.get("background", "gatehouse"))
	official_style = bool(d.get("official_style", false))
	# Only trust the exact-area flag when the saved document matches the
	# bundled area. A modified JSON file must not silently launch another map.
	exact_area = false
	if bool(d.get("exact_area", false)):
		var reference = get_script().new()
		reference.import_official()
		exact_area = width == reference.width and height == reference.height and cells == reference.cells and objects == reference.objects and official_style
	return true

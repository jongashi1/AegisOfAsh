extends Control
signal closed
signal sound_requested(effect: int)
signal play_area_requested

const Document = preload("res://scripts/editor/level_document.gd")
const World = preload("res://scripts/world.gd")
const Tiles = preload("res://scripts/tiles.gd")
const Sprites = preload("res://scripts/sprites.gd")
const Draw = preload("res://scripts/draw.gd")
const Data = preload("res://scripts/data.gd")
const Entities = preload("res://scripts/entities.gd")
const Constants = preload("res://scripts/constants.gd")
const WorldRender = preload("res://scripts/render/renderer_world.gd")
const GRID := Rect2(16, 100, 864, 540)
const CELL := 24.0
const SAVE_DIR := "user://custom_levels"
const BACKGROUNDS := ["gatehouse", "catacombs", "ramparts", "reliquary", "approach", "throne"]

var doc = Document.new()
var selected := 1
var offset := Vector2i.ZERO
var playing := false
var play_map
var hero := Vector2.ZERO
var velocity := Vector2.ZERO
var grounded := false
var checkpoint := Vector2.ZERO
var camera := Vector2.ZERO
var painting := false
var erasing := false
var last_cell := Vector2i(-1, -1)
var status := "Paint with left mouse. Erase with right mouse. Scroll to pan."
var palette: ItemList
var title_edit: LineEdit
var background_select: OptionButton
var load_dialog: ConfirmationDialog
var files: ItemList
var catalog_dialog: ConfirmationDialog
var entry_name: LineEdit
var entry_base: OptionButton
var entry_color: ColorPickerButton
var entry_type: OptionButton
var play_button: Button
var resize_dialog: ConfirmationDialog
var width_input: SpinBox
var height_input: SpinBox
var enemy_positions: Array[Vector2] = []
var enemy_kinds: Array[int] = []
var collected: Dictionary = {}
var preview_time := 0.0
var backdrop: Texture2D
var render_map
var preview_enemy = Entities.EnemyData.new()
var view_time := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bar := HBoxContainer.new()
	add_child(bar)
	bar.position = Vector2(16, 12)
	bar.add_theme_constant_override("separation", 8)
	add_button(bar, "New", func(): doc.new_blank(); offset = Vector2i.ZERO; refresh())
	add_button(bar, "Copy Level 1", func(): doc.import_official(); offset = Vector2i.ZERO; refresh())
	add_button(bar, "Save", save_level)
	add_button(bar, "Load", show_load)
	add_button(bar, "Size", show_size)
	play_button = add_button(bar, "Playtest", toggle_play)
	add_button(bar, "Back to menu", func(): closed.emit())
	title_edit = LineEdit.new()
	add_child(title_edit)
	title_edit.position = Vector2(16, 55)
	title_edit.size = Vector2(300, 34)
	title_edit.text_changed.connect(func(t): doc.title = t)
	background_select = OptionButton.new()
	add_child(background_select)
	background_select.position = Vector2(330, 55)
	for bg in BACKGROUNDS:
		background_select.add_item(bg.capitalize())
	background_select.item_selected.connect(func(i): doc.background = BACKGROUNDS[i]; doc.official_style = false; doc.exact_area = false; queue_redraw())
	var side := VBoxContainer.new()
	add_child(side)
	side.position = Vector2(900, 20)
	side.size = Vector2(360, 660)
	var heading := Label.new()
	heading.text = "CATALOGUE"
	side.add_child(heading)
	palette = ItemList.new()
	palette.custom_minimum_size = Vector2(340, 480)
	side.add_child(palette)
	palette.item_selected.connect(func(i): selected = i; queue_redraw())
	add_button(side, "Add catalogue entry", show_catalog)
	build_dialogs()
	refresh()

func add_button(parent: Control, label: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = label
	parent.add_child(b)
	b.pressed.connect(action)
	return b

func refresh() -> void:
	render_map = doc.to_map()
	title_edit.text = doc.title
	background_select.select(maxi(0, BACKGROUNDS.find(doc.background)))
	palette.clear()
	for entry in doc.catalog:
		palette.add_item(str(entry.name) + "  [" + str(entry.base) + "]")
	selected = clampi(selected, 0, doc.catalog.size() - 1)
	palette.select(selected)
	status = "Level: " + doc.title
	queue_redraw()

func build_dialogs() -> void:
	resize_dialog = ConfirmationDialog.new()
	resize_dialog.title = "Level dimensions"
	add_child(resize_dialog)
	var dimensions := VBoxContainer.new()
	resize_dialog.add_child(dimensions)
	width_input = SpinBox.new()
	width_input.prefix = "Width"
	width_input.min_value = 8
	width_input.max_value = Document.MAX_WIDTH
	dimensions.add_child(width_input)
	height_input = SpinBox.new()
	height_input.prefix = "Height"
	height_input.min_value = 8
	height_input.max_value = Document.MAX_HEIGHT
	dimensions.add_child(height_input)
	resize_dialog.confirmed.connect(func():
		doc.resize_level(int(width_input.value), int(height_input.value))
		render_map = doc.to_map()
		offset = Vector2i.ZERO
		status = "Level resized."
		queue_redraw()
	)
	load_dialog = ConfirmationDialog.new()
	load_dialog.title = "Load local level"
	add_child(load_dialog)
	files = ItemList.new()
	files.custom_minimum_size = Vector2(380, 260)
	load_dialog.add_child(files)
	load_dialog.confirmed.connect(load_selected)
	catalog_dialog = ConfirmationDialog.new()
	catalog_dialog.title = "Add catalogue entry"
	add_child(catalog_dialog)
	var box := VBoxContainer.new()
	catalog_dialog.add_child(box)
	entry_name = LineEdit.new()
	entry_name.placeholder_text = "Entry name"
	box.add_child(entry_name)
	entry_base = OptionButton.new()
	for base in ["tile", "start", "exit", "checkpoint", "enemy", "pickup", "decor"]:
		entry_base.add_item(base)
	box.add_child(entry_base)
	entry_base.item_selected.connect(func(_i): update_entry_types())
	entry_type = OptionButton.new()
	box.add_child(entry_type)
	entry_color = ColorPickerButton.new()
	entry_color.color = Color.CORAL
	entry_color.custom_minimum_size.y = 32
	box.add_child(entry_color)
	update_entry_types()
	catalog_dialog.confirmed.connect(add_catalog_entry)

func show_size() -> void:
	width_input.value = doc.width
	height_input.value = doc.height
	resize_dialog.popup_centered(Vector2i(280, 160))

func update_entry_types() -> void:
	entry_type.clear()
	var options: Array = ["Empty"]
	if entry_base.selected == 0:
		options = ["Empty", "Stone", "Platform", "Spikes", "Cracked stone", "Ward"]
	elif entry_base.selected == 4:
		options = ["Husk", "Bat", "Sentinel"]
	elif entry_base.selected == 6:
		options = ["Standing torch", "Wall torch"]
	for option in options:
		entry_type.add_item(option)

func show_catalog() -> void:
	entry_name.text = ""
	catalog_dialog.popup_centered(Vector2i(380, 230))

func add_catalog_entry() -> void:
	var bases := ["tile", "start", "exit", "checkpoint", "enemy", "pickup", "decor"]
	var entry := {"name": entry_name.text.strip_edges().left(32), "base": bases[entry_base.selected], "value": entry_type.selected, "color": entry_color.color.to_html(false)}
	if doc.add_entry(entry):
		selected = doc.catalog.size() - 1
		refresh()
	else:
		status = "Enter a name and check catalogue storage permissions."

func save_level() -> void:
	if not doc.exact_area and (doc.find_object("start").x < 0 or doc.find_object("exit").x < 0):
		status = "Place a player start and an exit before saving."
		return
	status = "Saved " + doc.title if doc.save_level() else "Could not save. Check the level name."

func show_load() -> void:
	files.clear()
	var dir := DirAccess.open(SAVE_DIR)
	if dir != null:
		for file in dir.get_files():
			if file.ends_with(".json"):
				files.add_item(file)
	load_dialog.popup_centered(Vector2i(420, 320))

func load_selected() -> void:
	var selection := files.get_selected_items()
	if selection.is_empty():
		status = "No level selected."
		return
	if doc.load_level(SAVE_DIR.path_join(files.get_item_text(selection[0]))):
		playing = false
		offset = Vector2i.ZERO
		refresh()
	else:
		status = "Could not read that level."

func toggle_play() -> void:
	if playing:
		playing = false
		play_button.text = "Playtest"
		status = "Returned to editor."
	else:
		if doc.exact_area:
			play_area_requested.emit()
			return
		var start: Vector2i = doc.find_object("start")
		if start.x < 0 or doc.find_object("exit").x < 0:
			status = "Place a player start and an exit first."
			return
		play_map = doc.to_map()
		enemy_positions.clear()
		enemy_kinds.clear()
		collected.clear()
		preview_time = 0.0
		for o in doc.objects:
			if doc.catalog[int(o.id)].base == "enemy":
				enemy_positions.append(Vector2(float(o.get("px", (float(o.x) + 0.5) * 16)), float(o.get("py", (float(o.y) + 1) * 16))))
				enemy_kinds.append(int(doc.catalog[int(o.id)].value))
		hero = Vector2((start.x + 0.5) * 16, (start.y + 1) * 16)
		checkpoint = hero
		velocity = Vector2.ZERO
		grounded = false
		playing = true
		play_button.text = "Stop playtest"
		sound_requested.emit(Constants.SoundEffect.SELECT)
		status = "Move A/D or arrows. Jump Space/W. Reach the green exit."
	queue_redraw()

func cell_at(pos: Vector2) -> Vector2i:
	return offset + Vector2i(floori((pos.x - GRID.position.x) / CELL), floori((pos.y - GRID.position.y) / CELL))

func paint_at(pos: Vector2) -> void:
	if not GRID.has_point(pos):
		return
	var cell := cell_at(pos)
	if cell != last_cell:
		doc.paint(cell.x, cell.y, selected, erasing)
		render_map = doc.to_map()
		last_cell = cell
		queue_redraw()

func _input(event: InputEvent) -> void:
	if not is_node_ready() or not is_visible_in_tree():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if playing:
				toggle_play()
			else:
				closed.emit()
			get_viewport().set_input_as_handled()
			return
		if not playing and not title_edit.has_focus() and not catalog_dialog.visible and not load_dialog.visible:
			var pan := Vector2i.ZERO
			match event.keycode:
				KEY_LEFT: pan.x = -4
				KEY_RIGHT: pan.x = 4
				KEY_UP: pan.y = -4
				KEY_DOWN: pan.y = 4
			if pan != Vector2i.ZERO:
				pan_view(pan)
				get_viewport().set_input_as_handled()
	if event is InputEventMouseButton:
		if not event.pressed:
			painting = false
			last_cell = Vector2i(-1, -1)
		elif not playing and GRID.has_point(event.position):
			if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
				var direction := -1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1
				pan_view(Vector2i(direction * 5, 0) if event.shift_pressed else Vector2i(0, direction * 4))
			elif event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
				painting = true
				erasing = event.button_index == MOUSE_BUTTON_RIGHT
				last_cell = Vector2i(-1, -1)
				paint_at(event.position)
	elif event is InputEventMouseMotion and painting and not playing:
		paint_at(event.position)

func pan_view(delta: Vector2i) -> void:
	offset.x = clampi(offset.x + delta.x, 0, maxi(0, doc.width - 1))
	offset.y = clampi(offset.y + delta.y, 0, maxi(0, doc.height - 1))
	queue_redraw()

func _physics_process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	view_time += dt
	if not playing:
		if Engine.get_physics_frames() % 6 == 0:
			queue_redraw()
		return
	preview_time += dt
	var direction := Input.get_axis("ui_left", "ui_right")
	if Input.is_key_pressed(KEY_A): direction -= 1
	if Input.is_key_pressed(KEY_D): direction += 1
	velocity.x = clampf(direction, -1, 1) * 140.0
	velocity.y = minf(560.0, velocity.y + 1100.0 * dt)
	if grounded and (Input.is_action_just_pressed("ui_accept") or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_SPACE)):
		velocity.y = -390.0
		sound_requested.emit(Constants.SoundEffect.JUMP)
	var result = World.move_body(hero, velocity, 10, 20, dt, play_map)
	hero = result.pos
	velocity = result.vel
	grounded = result.on_ground
	var p := Vector2i(floori(hero.x / 16), floori((hero.y - 3) / 16))
	if hero.y > doc.height * 16 + 32 or play_map.raw_tile(p.x, p.y) == 3:
		hero = checkpoint
		velocity = Vector2.ZERO
	for o in doc.objects:
		if absf(hero.x - (float(o.x) + 0.5) * 16) < 12 and absf(hero.y - (float(o.y) + 1) * 16) < 20:
			var base: String = doc.catalog[int(o.id)].base
			if base == "checkpoint":
				checkpoint = Vector2((float(o.x) + 0.5) * 16, (float(o.y) + 1) * 16)
			elif base == "exit":
				toggle_play()
				status = "Exit reached! Playtest complete."
				return
			elif base == "pickup":
				collected[Vector2i(int(o.x), int(o.y))] = true
	for i in range(enemy_positions.size()):
		var p_enemy: Vector2 = enemy_positions[i] + Vector2(sin(preview_time * 1.5 + i) * 12.0, 0)
		if absf(hero.x - p_enemy.x) < 12 and absf(hero.y - p_enemy.y) < 20:
			hero = checkpoint
			velocity = Vector2.ZERO
	camera = hero - Vector2(GRID.size.x / 3, GRID.size.y / 3)
	camera.x = clampf(camera.x, 0, maxf(0, doc.width * 16 - GRID.size.x / 1.5))
	camera.y = clampf(camera.y, 0, maxf(0, doc.height * 16 - GRID.size.y / 1.5))
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#181421"))
	draw_rect(GRID, Color("#100e19"))
	var zone: int = maxi(0, BACKGROUNDS.find(doc.background))
	if doc.official_style:
		var focus := camera + GRID.size / 3 if playing else Vector2(offset) * 16 + GRID.size / 3
		zone = Data.zone_for_player(focus.x, focus.y)
	var picture: String = Data.background_path(zone)
	if not picture.is_empty():
		backdrop = load(picture) as Texture2D
		if backdrop != null:
			draw_texture_rect(backdrop, GRID, false)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var origin := GRID.position
	var scale_factor := 1.5
	var view := Vector2(offset) * 16
	if playing:
		view = camera
	draw_set_transform(origin - view * scale_factor, 0, Vector2.ONE * scale_factor)
	# Only draw visible cells.
	var x0 := maxi(0, floori(view.x / 16))
	var y0 := maxi(0, floori(view.y / 16))
	var x1 := mini(doc.width, x0 + ceili(GRID.size.x / CELL) + 2)
	var y1 := mini(doc.height, y0 + ceili(GRID.size.y / CELL) + 2)
	for y in range(y0, y1):
		for x in range(x0, x1):
			var entry: Dictionary = doc.catalog[int(doc.cells[y * doc.width + x])]
			var rect := Rect2(x * 16, y * 16, 16, 16)
			if int(entry.value) != 0 and render_map != null:
				Tiles.draw_tile(self, render_map, int(entry.value), x, y, x * 16, y * 16, view_time, -1 if doc.official_style else zone)
			if not playing:
				draw_rect(rect, Color(0.45, 0.4, 0.55, 0.22), false, 0.7)
	for o in doc.objects:
		var entry: Dictionary = doc.catalog[int(o.id)]
		if playing and entry.base == "enemy":
			continue
		if playing and entry.base == "pickup" and collected.has(Vector2i(int(o.x), int(o.y))):
			continue
		var sx := roundi(float(o.get("px", int(o.x) * 16 + 8)))
		var sy := roundi(float(o.get("py", (int(o.y) + 1) * 16)))
		match str(entry.base):
			"checkpoint":
				var object_zone := Data.zone_for_player(sx, sy - 1) if doc.official_style else zone
				Draw.draw_shrine(self, sx, sy, view_time, true, Data.zone_theme(object_zone))
			"decor":
				var object_zone := Data.zone_for_player(sx, sy - 1) if doc.official_style else zone
				var theme := Data.zone_theme(object_zone)
				if int(entry.value) == 0:
					WorldRender.draw_surface_torch(self, sx, sy, view_time, theme, float(sx) * 0.01)
				else:
					Draw.draw_torch(self, sx, sy, Vector2.ZERO, theme, view_time, float(sx) * 0.01)
			"pickup":
				if not playing or not collected.has(Vector2i(int(o.x), int(o.y))):
					var item_kind := int(Data.ItemKind.get(str(entry.get("item_kind", "MOTE")), Data.ItemKind.MOTE))
					Draw.draw_world_item(self, item_kind, sx, sy if o.has("py") else sy - 8, view_time)
			"enemy":
				if not playing:
					draw_enemy_preview(int(entry.value), sx, sy, sx, sy)
			"start":
				if not playing:
					Sprites.draw_player_sprite(self, sx, sy, 1, Constants.PlayerPose.IDLE, view_time, 0.0, false, false, 0.0, 0.0)
			"exit":
				draw_rect(Rect2(sx - 5, sy - 16, 10, 16), Color("#77ddb4"), false, 2)
	if playing:
		for i in range(enemy_positions.size()):
			var p_enemy: Vector2 = enemy_positions[i] + Vector2(sin(preview_time * 1.5 + i) * 12.0, -7)
			draw_enemy_preview(enemy_kinds[i], roundi(p_enemy.x), roundi(p_enemy.y + 7), roundi(hero.x), roundi(hero.y))
		Sprites.draw_player_sprite(self, roundi(hero.x), roundi(hero.y), 1 if velocity.x >= 0 else -1, Constants.PlayerPose.RUN if absf(velocity.x) > 1 else Constants.PlayerPose.IDLE, view_time, 0.0, false, false, velocity.y, 0.0)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	# Mask the canvas outside the editing viewport.
	draw_rect(Rect2(0, 0, size.x, GRID.position.y), Color("#181421"))
	draw_rect(Rect2(0, GRID.end.y, size.x, maxf(0, size.y - GRID.end.y)), Color("#181421"))
	draw_rect(Rect2(GRID.end.x, GRID.position.y, size.x - GRID.end.x, GRID.size.y), Color("#181421"))
	draw_rect(Rect2(0, GRID.position.y, GRID.position.x, GRID.size.y), Color("#181421"))
	draw_rect(GRID, Color("#766281"), false, 2)
	draw_string(ThemeDB.fallback_font, Vector2(16, 670), status, HORIZONTAL_ALIGNMENT_LEFT, 860, 16, Color("#f4d49a"))
	draw_string(ThemeDB.fallback_font, Vector2(16, 698), "Arrows pan • Shift + wheel pans horizontally • Esc returns", HORIZONTAL_ALIGNMENT_LEFT, 860, 14, Color("#b6a8c5"))

func draw_enemy_preview(kind: int, x: int, y: int, px: int, py: int) -> void:
	preview_enemy.kind = kind
	preview_enemy.state = Constants.EnemyState.HOVER if kind == 1 else Constants.EnemyState.PATROL
	preview_enemy.anim_time = view_time
	preview_enemy.phase = float(x) * 0.1
	Sprites.draw_enemy_sprite(self, preview_enemy, x, y, view_time, px, py)

extends Node2D
# Aegis of Ash - Godot front-end: fixed-timestep loop, input mapping, audio and drawing.

const Data = preload("res://scripts/data.gd")
const GS = preload("res://scripts/game_state.gd")
const Renderer = preload("res://scripts/renderer.gd")
const GameAudio = preload("res://scripts/audio.gd")
const LevelEditor = preload("res://scripts/editor/level_editor.gd")
@export var start_native_area := false

# Declarative mapping from remappable action ids to InputState fields. Held
# actions are continuous; pressed actions emit once per fixed simulation step.
const HELD_ACTION_FIELDS := {
	"left": ["left"],
	"right": ["right"],
	"down": ["down"],
	"jump": ["up", "jump_held"],
	"attack": ["attack_held"],
	"block": ["block_held"],
	"dodge": ["dodge_held"],
}
const PRESSED_ACTION_FIELDS := {
	"jump": ["jump_pressed"],
	"attack": ["attack_pressed"],
	"block": ["block_pressed"],
	"dodge": ["dodge_pressed"],
	"interact": ["interact_pressed"],
	"pause": ["pause_pressed"],
	"confirm": ["confirm_pressed"],
	"restart": ["restart_pressed"],
	"heal": ["heal_pressed"],
	"inventory": ["inventory_pressed"],
	"left": ["menu_left_pressed"],
	"right": ["menu_right_pressed"],
	"down": ["menu_down_pressed"],
}
# Touch controls mirror these subset actions; menu-only and restart/confirm
# inputs stay keyboard/controller-only, matching the original behavior.
const TOUCH_HELD_ACTIONS := ["left", "right", "down", "jump", "attack", "block", "dodge"]
const TOUCH_PRESSED_ACTIONS := ["jump", "attack", "block", "dodge", "interact", "pause", "heal", "inventory"]

var state
var audio: Node
var held: Dictionary = {}
var pressed: Dictionary = {}
var joy_held: Dictionary = {}
var joy_pressed: Dictionary = {}
var touch_actions: Dictionary = {}
var touch_new_press: Dictionary = {}
var accumulator: float = 0.0
var quit_requested: bool = false
var mouse_pos: Vector2 = Vector2(-1, -1)
var mouse_clicked: bool = false
var editor: Control
var editor_layer: CanvasLayer
var area_playing := false
var editor_game_state


func open_level_editor() -> void:
	editor_layer = CanvasLayer.new()
	editor_layer.layer = 20
	add_child(editor_layer)
	editor = LevelEditor.new()
	editor_layer.add_child(editor)
	editor.connect("closed", close_level_editor)
	editor.connect("sound_requested", _on_sound)
	editor.connect("play_area_requested", play_area_replica)


func play_area_replica() -> void:
	if area_playing:
		return
	editor_game_state = state
	state = GS.new()
	state.controls = editor_game_state.controls
	state.show_touch_controls = editor_game_state.show_touch_controls
	state.sound_played.connect(_on_sound)
	state.start_area_replica()
	area_playing = true
	editor_layer.visible = false
	held.clear()
	pressed.clear()
	joy_held.clear()
	joy_pressed.clear()
	accumulator = 0.0


func return_to_area_editor() -> void:
	state = editor_game_state
	editor_game_state = null
	area_playing = false
	editor_layer.visible = true
	held.clear()
	pressed.clear()
	joy_held.clear()
	joy_pressed.clear()
	mouse_clicked = false
	accumulator = 0.0
	queue_redraw()


func close_level_editor() -> void:
	editor_layer.queue_free()
	editor = null
	editor_layer = null
	held.clear()
	pressed.clear()
	joy_held.clear()
	joy_pressed.clear()
	state.editor_requested = false



func _ready() -> void:
	state = GS.new()
	state.controls.load_from_disk()
	state.show_touch_controls = OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
	audio = GameAudio.new()
	audio.name = "Audio"
	add_child(audio)
	state.sound_played.connect(_on_sound)
	if start_native_area:
		state.start_area_replica()
	# Make sure this node receives key events and redraws every frame.
	set_process_input(true)
	set_process(true)
	get_tree().auto_accept_quit = false
	# Center the window on the primary screen.
	var win := get_window()
	if win != null:
		var screen_id := DisplayServer.window_get_current_screen()
		var screen_size := DisplayServer.screen_get_size(screen_id)
		var win_size := win.size
		win.position = Vector2i(maxi(0, int((screen_size.x - win_size.x) / 2.0)), maxi(0, int((screen_size.y - win_size.y) / 2.0)))


func _on_sound(effect: int) -> void:
	if audio != null:
		audio.play_sfx(effect)


func _input(event: InputEvent) -> void:
	if editor != null and not area_playing:
		return
	if event is InputEventKey:
		var ke: InputEventKey = event
		var code: int = ke.keycode
		if code == 0:
			code = ke.physical_keycode
		if ke.echo:
			return
		if ke.pressed:
			# Window-level keys are handled immediately and not passed to gameplay.
			if code == KEY_F or code == KEY_F11:
				_toggle_fullscreen()
				return
			if code == KEY_M:
				if audio != null:
					audio.toggle_mute()
				return
			if not held.has(code):
				pressed[code] = true
			held[code] = true
		else:
			held.erase(code)
	elif event is InputEventJoypadButton:
		var jb: InputEventJoypadButton = event
		var button: int = jb.button_index
		if jb.pressed:
			if not joy_held.has(button):
				joy_pressed[button] = true
			joy_held[button] = true
		else:
			joy_held.erase(button)
	elif event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event
		mouse_pos = mm.position
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		mouse_pos = mb.position
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			mouse_clicked = true
	elif event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event
		var touch_index: int = st.index
		if st.pressed:
			var lp: Vector2 = _logical_from_viewport(st.position)
			if state != null and state.screen == Data.ScreenState.PLAYING:
				var action: String = Data.touch_action_at(lp)
				if action != "":
					touch_actions[touch_index] = action
					touch_new_press[action] = true
					return
			# Menus, pause, inventory and ending use the pointer click path.
			mouse_pos = st.position
			mouse_clicked = true
		else:
			touch_actions.erase(touch_index)
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event
		var drag_index: int = sd.index
		if touch_actions.has(drag_index):
			if state != null and state.screen == Data.ScreenState.PLAYING:
				var lp2: Vector2 = _logical_from_viewport(sd.position)
				var old_action: String = str(touch_actions[drag_index])
				var new_action: String = Data.touch_action_at(lp2)
				if new_action != old_action:
					touch_actions[drag_index] = new_action
					if new_action != "":
						touch_new_press[new_action] = true
			else:
				touch_actions[drag_index] = ""
		else:
			mouse_pos = sd.position


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		held.clear()
		pressed.clear()
		joy_held.clear()
		joy_pressed.clear()
		touch_actions.clear()
		touch_new_press.clear()
		mouse_clicked = false
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		_quit_gracefully()


func _quit_gracefully() -> void:
	if quit_requested:
		return
	quit_requested = true
	if audio != null:
		audio.shutdown()
	# Let the audio server release playbacks before the tree is torn down.
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().quit()


func _toggle_fullscreen() -> void:
	var win := get_window()
	if win == null:
		return
	if win.mode == Window.MODE_FULLSCREEN or win.mode == Window.MODE_EXCLUSIVE_FULLSCREEN:
		win.mode = Window.MODE_WINDOWED
	else:
		win.mode = Window.MODE_FULLSCREEN


func _action_held(action: String) -> bool:
	return state.controls.action_held(action, held, joy_held)


func _action_pressed(action: String) -> bool:
	return state.controls.action_pressed(action, pressed, joy_pressed)


func _touch_held_actions() -> Dictionary:
	var result: Dictionary = {}
	for action in touch_actions.values():
		if str(action) != "":
			result[str(action)] = true
	return result


func _held_action_active(action: String, touch_held: Dictionary) -> bool:
	return _action_held(action) or (TOUCH_HELD_ACTIONS.has(action) and touch_held.has(action))


func _pressed_action_active(action: String, touch_pressed: Dictionary) -> bool:
	return _action_pressed(action) or (TOUCH_PRESSED_ACTIONS.has(action) and touch_pressed.has(action))


func _build_input() -> GS.InputState:
	var inp := GS.InputState.new()
	var touch_held: Dictionary = _touch_held_actions()
	var touch_pressed: Dictionary = touch_new_press
	state.touch_active_actions = touch_held
	for action in HELD_ACTION_FIELDS:
		var active: bool = _held_action_active(action, touch_held)
		for field in HELD_ACTION_FIELDS[action]:
			inp.set(field, active)
	for action in PRESSED_ACTION_FIELDS:
		var active: bool = _pressed_action_active(action, touch_pressed)
		for field in PRESSED_ACTION_FIELDS[action]:
			inp.set(field, active)
	inp.quit_pressed = pressed.has(KEY_Q)
	# Space is both Jump and Confirm; Confirm takes priority in menus.
	inp.menu_up_pressed = inp.jump_pressed and not inp.confirm_pressed
	# Inventory/Stats page switching (keyboard Q/E or Page Up/Down, controller shoulders).
	inp.menu_page_prev_pressed = pressed.has(KEY_Q) or pressed.has(KEY_PAGEUP) or pressed.has(KEY_BRACKETLEFT) or joy_pressed.has(JOY_BUTTON_LEFT_SHOULDER)
	inp.menu_page_next_pressed = pressed.has(KEY_E) or pressed.has(KEY_PAGEDOWN) or pressed.has(KEY_BRACKETRIGHT) or joy_pressed.has(JOY_BUTTON_RIGHT_SHOULDER)
	inp.pointer_pressed = mouse_clicked
	inp.pointer_pos = _pointer_logical_pos()
	inp.cancel_pressed = pressed.has(KEY_ESCAPE)
	if not pressed.is_empty():
		inp.captured_key = int(pressed.keys()[0])
	if not joy_pressed.is_empty():
		inp.captured_joy_button = int(joy_pressed.keys()[0])
	return inp


func _logical_from_viewport(pos: Vector2) -> Vector2:
	if pos.x < 0.0 or pos.y < 0.0:
		return Vector2(-1, -1)
	var vp_size := get_viewport_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		return Vector2(-1, -1)
	return Vector2(pos.x * float(Data.WIDTH) / vp_size.x, pos.y * float(Data.HEIGHT) / vp_size.y)


func _pointer_logical_pos() -> Vector2:
	return _logical_from_viewport(mouse_pos)


func _process(delta: float) -> void:
	if quit_requested:
		return
	if editor != null and not area_playing:
		accumulator = 0.0
		return
	var frame_dt: float = minf(delta, 0.1)
	accumulator += frame_dt
	var fixed := 1.0 / 60.0
	var steps := 0
	# Pressed edges are consumed by the first fixed step that runs; held input
	# persists. If the frame runs zero steps, edges stay queued for the next
	# step so a quick tap is never dropped.
	while accumulator >= fixed and steps < 5:
		var inp: GS.InputState = _build_input()
		pressed.clear()
		joy_pressed.clear()
		touch_new_press.clear()
		mouse_clicked = false
		state.step(inp, fixed)
		if area_playing and state.screen == Data.ScreenState.TITLE:
			return_to_area_editor()
			return
		if state.editor_requested:
			state.editor_requested = false
			open_level_editor()
			accumulator = 0.0
			return
		if state.controls.dirty:
			state.controls.save_to_disk()
		accumulator -= fixed
		steps += 1
		if state._wants_quit(inp):
			_quit_gracefully()
			return
	if steps == 5:
		accumulator = 0.0
	if steps > 0:
		queue_redraw()


func _draw() -> void:
	Renderer.draw_frame(self, state)

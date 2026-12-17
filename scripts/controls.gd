extends RefCounted
# Remappable keyboard and controller bindings for Aegis of Ash.

const Data = preload("res://scripts/data.gd")
const SAVE_PATH := "user://controls.cfg"

var key_bindings: Dictionary = {}
var button_bindings: Dictionary = {}
var capturing_action: int = -1
var dirty: bool = false


func _init() -> void:
	reset_defaults(false)


func action_count() -> int:
	return Data.CONTROL_ACTIONS.size()


func action_id(index: int) -> String:
	if index < 0 or index >= Data.CONTROL_ACTIONS.size():
		return ""
	return str(Data.CONTROL_ACTIONS[index]["id"])


func reset_defaults(mark_dirty: bool = true) -> void:
	key_bindings.clear()
	button_bindings.clear()
	for action in Data.CONTROL_ACTIONS:
		var id: String = str(action["id"])
		key_bindings[id] = (action["keys"] as Array).duplicate()
		button_bindings[id] = (action["buttons"] as Array).duplicate()
	capturing_action = -1
	if mark_dirty:
		dirty = true


func start_capture(index: int) -> void:
	if index < 0 or index >= action_count():
		return
	capturing_action = index


func cancel_capture() -> void:
	capturing_action = -1


func is_capturing() -> bool:
	return capturing_action >= 0


func bind_key(index: int, keycode: int) -> void:
	if index < 0 or index >= action_count():
		return
	if keycode == KEY_NONE or keycode == KEY_ESCAPE:
		return
	var id: String = action_id(index)
	var old_keys: Array = (key_bindings.get(id, []) as Array).duplicate()
	var fallback: int = int(old_keys[0]) if not old_keys.is_empty() else KEY_NONE
	# Steal the key from any other action so no key triggers two actions.
	for other in key_bindings.keys():
		if other == id:
			continue
		var other_keys: Array = key_bindings[other]
		if other_keys.has(keycode):
			other_keys.erase(keycode)
			if other_keys.is_empty() and fallback != KEY_NONE and fallback != keycode and not _key_used_by_other(fallback, id, other):
				other_keys.append(fallback)
	key_bindings[id] = [keycode]
	capturing_action = -1
	dirty = true


func bind_button(index: int, button: int) -> void:
	if index < 0 or index >= action_count():
		return
	if button < 0:
		return
	var id: String = action_id(index)
	var old_buttons: Array = (button_bindings.get(id, []) as Array).duplicate()
	var fallback: int = int(old_buttons[0]) if not old_buttons.is_empty() else -1
	# Steal the button from any other action so no button triggers two actions.
	for other in button_bindings.keys():
		if other == id:
			continue
		var other_buttons: Array = button_bindings[other]
		if other_buttons.has(button):
			other_buttons.erase(button)
			if other_buttons.is_empty() and fallback >= 0 and fallback != button and not _button_used_by_other(fallback, id, other):
				other_buttons.append(fallback)
	button_bindings[id] = [button]
	capturing_action = -1
	dirty = true


func _key_used_by_other(keycode: int, skip_a: String, skip_b: String) -> bool:
	for id in key_bindings.keys():
		if id == skip_a or id == skip_b:
			continue
		if (key_bindings[id] as Array).has(keycode):
			return true
	return false


func _button_used_by_other(button: int, skip_a: String, skip_b: String) -> bool:
	for id in button_bindings.keys():
		if id == skip_a or id == skip_b:
			continue
		if (button_bindings[id] as Array).has(button):
			return true
	return false


func action_held(action: String, held_keys: Dictionary, held_buttons: Dictionary) -> bool:
	for code in key_bindings.get(action, []):
		if held_keys.has(int(code)):
			return true
	for button in button_bindings.get(action, []):
		if held_buttons.has(int(button)):
			return true
	return false


func action_pressed(action: String, pressed_keys: Dictionary, pressed_buttons: Dictionary) -> bool:
	for code in key_bindings.get(action, []):
		if pressed_keys.has(int(code)):
			return true
	for button in button_bindings.get(action, []):
		if pressed_buttons.has(int(button)):
			return true
	return false


func key_name(code: int) -> String:
	var text: String = OS.get_keycode_string(code)
	if text == "":
		return "KEY %d" % code
	return text.to_upper()


func button_name(button: int) -> String:
	match button:
		JOY_BUTTON_A: return "A"
		JOY_BUTTON_B: return "B"
		JOY_BUTTON_X: return "X"
		JOY_BUTTON_Y: return "Y"
		JOY_BUTTON_BACK: return "BACK"
		JOY_BUTTON_GUIDE: return "GUIDE"
		JOY_BUTTON_START: return "START"
		JOY_BUTTON_LEFT_STICK: return "L3"
		JOY_BUTTON_RIGHT_STICK: return "R3"
		JOY_BUTTON_LEFT_SHOULDER: return "LB"
		JOY_BUTTON_RIGHT_SHOULDER: return "RB"
		JOY_BUTTON_DPAD_UP: return "UP"
		JOY_BUTTON_DPAD_DOWN: return "DOWN"
		JOY_BUTTON_DPAD_LEFT: return "LEFT"
		JOY_BUTTON_DPAD_RIGHT: return "RIGHT"
	return "BTN %d" % button


func keys_text(action: String) -> String:
	var parts: Array = []
	for code in key_bindings.get(action, []):
		parts.append(key_name(int(code)))
	if parts.is_empty():
		return "---"
	return " / ".join(parts)


func buttons_text(action: String) -> String:
	var parts: Array = []
	for button in button_bindings.get(action, []):
		parts.append(button_name(int(button)))
	if parts.is_empty():
		return "---"
	return " / ".join(parts)


func save_to_disk() -> void:
	var cfg := ConfigFile.new()
	for action in Data.CONTROL_ACTIONS:
		var id: String = str(action["id"])
		cfg.set_value("keys", id, key_bindings.get(id, []))
		cfg.set_value("buttons", id, button_bindings.get(id, []))
	cfg.save(SAVE_PATH)
	dirty = false


func load_from_disk() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	for action in Data.CONTROL_ACTIONS:
		var id: String = str(action["id"])
		if cfg.has_section_key("keys", id):
			var saved_keys = cfg.get_value("keys", id, [])
			if typeof(saved_keys) == TYPE_ARRAY:
				var cleaned: Array = []
				for code in saved_keys:
					var n: int = int(code)
					if n > 0 and n != KEY_ESCAPE:
						cleaned.append(n)
				if not cleaned.is_empty():
					key_bindings[id] = cleaned
		if cfg.has_section_key("buttons", id):
			var saved_buttons = cfg.get_value("buttons", id, [])
			if typeof(saved_buttons) == TYPE_ARRAY:
				var cleaned_b: Array = []
				for button in saved_buttons:
					var b: int = int(button)
					if b >= 0:
						cleaned_b.append(b)
				button_bindings[id] = cleaned_b
	dirty = false

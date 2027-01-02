extends RefCounted
# Shared input, simulation and setup helpers for development tests.

const Data = preload("res://scripts/data.gd")
const GS = preload("res://scripts/game_state.gd")


static func near(a: float, b: float, tol: float = 0.75) -> bool:
	return absf(a - b) <= tol


static func mk_input(held: Array = [], press: Array = []) -> GS.InputState:
	var inp: GS.InputState = GS.InputState.new()
	inp.left = held.has("left")
	inp.right = held.has("right")
	inp.down = held.has("down")
	inp.up = held.has("up")
	inp.jump_held = held.has("jump")
	inp.attack_held = held.has("attack")
	inp.block_held = held.has("block")
	inp.dodge_held = held.has("dodge")
	inp.jump_pressed = press.has("jump")
	inp.attack_pressed = press.has("attack")
	inp.block_pressed = press.has("block")
	inp.dodge_pressed = press.has("dodge")
	inp.interact_pressed = press.has("interact") or press.has("enter")
	inp.pause_pressed = press.has("escape")
	inp.confirm_pressed = press.has("enter") or press.has("jump")
	inp.restart_pressed = press.has("restart")
	inp.heal_pressed = press.has("heal")
	inp.inventory_pressed = press.has("inventory")
	return inp


static func open_inventory(g) -> void:
	sim_game(g, 1, [], ["inventory"])


static func press_page_next() -> GS.InputState:
	var inp: GS.InputState = GS.InputState.new()
	inp.menu_page_next_pressed = true
	return inp


static func press_page_prev() -> GS.InputState:
	var inp: GS.InputState = GS.InputState.new()
	inp.menu_page_prev_pressed = true
	return inp


static func step_keys(g, held: Array = [], press: Array = []) -> void:
	g.step(mk_input(held, press), 1.0 / 60.0)


static func sim_game(g, frames: int, held: Array = [], press: Array = []) -> int:
	var n := 0
	for f in range(frames):
		if g.screen == Data.ScreenState.ENDING or g.screen == Data.ScreenState.TITLE:
			break
		g.step(mk_input(held, press if f == 0 else []), 1.0 / 60.0)
		n += 1
	return n


static func fresh_run(enemies: bool = false):
	var g = GS.new()
	g.auto_transitions = false
	g.start_new_run()
	if not enemies:
		g.enemies.clear()
	g.last_zone = Data.zone_for_player(g.player.pos.x, g.player.pos.y)
	g.zone_banner_timer = 0.0
	g.big_banner_timer = 0.0
	g.toast_timer = 0.0
	return g

extends SceneTree
# Port of the original headless self-test suite, run with:
#   godot --headless --path godot --script res://tests/test_runner.gd

const Data = preload("res://scripts/data.gd")
const GS = preload("res://scripts/game_state.gd")
const World = preload("res://scripts/world.gd")
const RendererStatic = preload("res://scripts/renderer.gd")
const TestHelpers = preload("res://tests/test_helpers.gd")

var passed := 0
var failed := 0


func check(cond: bool, name: String, detail: String = "") -> void:
	if cond:
		passed += 1
		print("PASS  ", name)
	else:
		failed += 1
		print("FAIL  ", name, "  ", detail)


func near(a: float, b: float, tol: float = 0.75) -> bool:
	return TestHelpers.near(a, b, tol)


func mk_input(held: Array = [], press: Array = []) -> GS.InputState:
	return TestHelpers.mk_input(held, press)


func step_keys(g, held: Array = [], press: Array = []) -> void:
	TestHelpers.step_keys(g, held, press)


func settle(g, frames: int = 8) -> void:
	for i in range(frames):
		step_keys(g)


func sim_game(g, frames: int, held: Array = [], press: Array = []) -> int:
	return TestHelpers.sim_game(g, frames, held, press)


func snap_camera(g) -> void:
	var max_x: float = float(Data.MAP_WIDTH * 16 - 480)
	var max_y: float = float(Data.MAP_HEIGHT * 16 - 270)
	g.camera = Vector2(clampf(g.player.pos.x + float(g.player.facing) * 22.0 - 240.0, 0.0, max_x), clampf(g.player.pos.y - 166.0, 0.0, max_y))


func place_at(g, x: float, y: float, facing: int = 1, snap: bool = true) -> void:
	var p = g.player
	p.pos = Vector2(x, y)
	p.vel = Vector2.ZERO
	p.on_ground = true
	p.facing = facing
	p.i_frames = 0.0
	p.hurt_timer = 0.0
	p.attack_timer = 0.0
	p.attack_buffer = 0.0
	p.attack_cooldown = 0.0
	p.dodge_timer = 0.0
	p.dodge_cooldown = 0.0
	p.blocking = false
	p.drop_timer = 0.0
	p.stamina_broken = 0.0
	p.stamina = p.stamina_max
	p.hp = p.max_hp
	p.dead = false
	g.current_room = Data.room_for_position(x, y)
	g.current_area = Data.ROOM_AREA[g.current_room]
	if snap:
		snap_camera(g)


func fresh_run(enemies: bool = false):
	return TestHelpers.fresh_run(enemies)


func open_inventory_screen(g) -> void:
	sim_game(g, 1, [], ["inventory"])


func _click_inventory_at(g, pos: Vector2) -> void:
	var inp: GS.InputState = GS.InputState.new()
	inp.pointer_pressed = true
	inp.pointer_pos = pos
	g.step(inp, 1.0 / 60.0)


func _hover_inventory_at(g, pos: Vector2) -> void:
	var inp: GS.InputState = GS.InputState.new()
	inp.pointer_pos = pos
	g.step(inp, 1.0 / 60.0)


func test_bolt(x: float, y: float, vx: float, vy: float = 0.0, kind: int = 0, reflectable: bool = true):
	var p = GS.Projectile.new()
	p.pos = Vector2(x, y)
	p.vel = Vector2(vx, vy)
	p.radius = 3.0
	p.friendly = false
	p.kind = kind
	p.damage = 1
	p.reflectable = reflectable
	p.life = 2.5
	return p


func jump_test(g, start_x: float, start_y: float, dir: int, hold_jump: int = 34, max_frames: int = 120, facing: int = 0) -> Dictionary:
	place_at(g, start_x, start_y, facing if facing != 0 else (-1 if dir < 0 else 1))
	for i in range(3):
		step_keys(g)
	var dir_key: String = "right" if dir > 0 else ("left" if dir < 0 else "")
	var peak: float = g.player.pos.y
	var landed := false
	var frames := 0
	for f in range(max_frames):
		var held: Array = []
		var press: Array = []
		if dir_key != "":
			held.append(dir_key)
		if f < hold_jump:
			held.append("jump")
		if f == 0:
			press.append("jump")
		g.step(mk_input(held, press), 1.0 / 60.0)
		peak = minf(peak, g.player.pos.y)
		frames = f + 1
		if f > 3 and g.player.on_ground and g.player.vel.y >= 0.0:
			landed = true
			break
	step_keys(g)
	return {"x": g.player.pos.x, "y": g.player.pos.y, "peak": peak, "landed": landed, "frames": frames, "hp": g.player.hp}


func _initialize() -> void:
	run_all()
	_section("Room Transitions and Camera")
	run_transition_tests()
	print("\nRESULT: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)


func filter_enemies(g, pred: Callable) -> void:
	var keep: Array = []
	for e in g.enemies:
		if pred.call(e):
			keep.append(e)
	g.enemies = keep


func _section(title: String) -> void:
	print("\n=== %s ===" % title)


func run_all() -> void:
	_section("World Layout, Movement, and Platforming")
	test_map_layout_and_spawn_integrity()
	test_player_movement_and_jumping()
	test_platform_drop_behavior()
	test_catacombs_ladder_routes()
	test_reliquary_ladder_routes()
	test_world_platform_routes_and_motes()

	_section("Hazards, Checkpoints, and Pickups")
	test_spikes_shrine_and_respawn()
	test_relic_pickups()

	_section("Combat and Shield Mechanics")
	test_sword_combat_and_cracked_walls()
	test_dodge_blocking_and_shield_reflection()
	test_hex_ward_and_aegis()

	_section("Enemy Encounters")
	test_enemy_behaviors()

	_section("Boss Encounter and Simulation")
	test_boss_encounter_and_ending()
	test_boss_death_and_respawn()
	test_boss_long_simulation()

	_section("Pause and Main Menus")
	test_pause_and_resume()
	test_pause_menu_controls()
	test_main_menu_and_areas_navigation()

	_section("Ember Motes and Inventory")
	test_ember_motes_and_healing()
	test_inventory_grid_and_equipment()

	_section("Secret Vaults and Routes")
	test_checkpoints_and_secret_vaults()
	test_secret_traversal_routes()

	_section("Armor, Weapons, and Equipment Options")
	test_armor_protection_and_damage_matrix()
	test_strawlmet_armor()
	test_weapon_damage_split_and_range()
	test_weapon_attack_speed()
	test_no_shield_equipment()
	test_no_armor_equipment()

	_section("Equipment Menu and Fist Weapon")
	test_equipment_menu_and_stats_screen()
	test_fist_weapon()

	_section("Character Progression")
	test_character_progression()
	test_progression_gameplay_effects()
	test_stamina_system()
	test_spark_item_and_level_up()
	test_flames_currency()

	_section("Controls and Remapping")
	test_control_remapping()

func test_control_remapping() -> void:
	var g = GS.new()
	g.menu_page = Data.MenuPage.MORE
	g.step(press_only("menu_down_pressed"), 1.0 / 60.0)
	check(g.menu_selection == 1, "options menu navigates through remappable controls")
	g.menu_selection = 0
	g.step(press_only("confirm_pressed"), 1.0 / 60.0)
	check(g.controls.is_capturing() and g.controls.capturing_action == 0, "confirm on a control row starts listening for a binding")
	var cap: GS.InputState = GS.InputState.new()
	cap.captured_key = KEY_Q
	g.step(cap, 1.0 / 60.0)
	check(not g.controls.is_capturing() and g.controls.key_bindings["left"] == [KEY_Q], "captured key replaces the action binding")
	var held_keys: Dictionary = {KEY_Q: true}
	check(g.controls.action_held("left", held_keys, {}), "remapped key drives the action")
	g.menu_selection = 4
	g.step(press_only("confirm_pressed"), 1.0 / 60.0)
	check(g.controls.capturing_action == 4, "selecting another row listens for its binding")
	cap = GS.InputState.new()
	cap.captured_key = KEY_H
	g.step(cap, 1.0 / 60.0)
	check(g.controls.key_bindings["attack"] == [KEY_H] and not g.controls.key_bindings["heal"].has(KEY_H), "rebinding steals the key from the previous action")
	g.menu_selection = 4
	g.step(press_only("confirm_pressed"), 1.0 / 60.0)
	cap = GS.InputState.new()
	cap.captured_joy_button = JOY_BUTTON_X
	g.step(cap, 1.0 / 60.0)
	check(g.controls.button_bindings["attack"] == [JOY_BUTTON_X], "captured controller button replaces the pad binding")
	g.menu_selection = 4
	g.step(press_only("confirm_pressed"), 1.0 / 60.0)
	cap = GS.InputState.new()
	cap.cancel_pressed = true
	cap.captured_key = KEY_R
	g.step(cap, 1.0 / 60.0)
	check(not g.controls.is_capturing() and g.controls.key_bindings["attack"] == [KEY_H], "Escape cancels a pending rebind")
	g.menu_selection = Data.options_reset_index()
	g.step(press_only("confirm_pressed"), 1.0 / 60.0)
	check(g.controls.key_bindings["left"] == [KEY_A, KEY_LEFT] and g.controls.button_bindings["attack"] == [JOY_BUTTON_A], "reset restores all default bindings")
	g.menu_selection = Data.options_back_index()
	g.step(press_only("confirm_pressed"), 1.0 / 60.0)
	check(g.menu_page == Data.MenuPage.MAIN, "options Back returns to the main menu")


func test_map_layout_and_spawn_integrity() -> void:
	var len_ok := true
	var chars_ok := true
	var allowed := "#=^WH."
	for r in range(Data.MAP_HEIGHT):
		var row: String = Data.MAP_ROWS[r]
		if row.length() != Data.MAP_WIDTH:
			len_ok = false
		for i in range(row.length()):
			if allowed.find(row[i]) < 0:
				chars_ok = false
	check(len_ok, "every map row is 106 tiles wide")
	check(chars_ok, "map uses only known tile characters")
	var m = World.LevelMap.new()
	check(m.raw_tile(36, 28) == Data.Tile.CRACKED and m.raw_tile(37, 27) == Data.Tile.CRACKED, "first cracked wall present")
	check(m.raw_tile(56, 28) == Data.Tile.CRACKED and m.raw_tile(57, 29) == Data.Tile.CRACKED, "second cracked gate present")
	check(m.raw_tile(63, 28) == Data.Tile.WARD and m.raw_tile(64, 29) == Data.Tile.WARD, "hex ward present")
	check(m.raw_tile(22, 30) == Data.Tile.EMPTY and m.raw_tile(23, 30) == Data.Tile.EMPTY, "catacomb shaft is open at the surface")
	check(m.raw_tile(23, 37) == Data.Tile.PLATFORM and m.raw_tile(23, 34) == Data.Tile.PLATFORM and m.raw_tile(23, 31) == Data.Tile.PLATFORM, "catacomb platform ladder present")
	check(m.raw_tile(56, 37) == Data.Tile.PLATFORM and m.raw_tile(56, 34) == Data.Tile.PLATFORM and m.raw_tile(56, 32) == Data.Tile.PLATFORM, "reliquary platform ladder present")
	m.set_arena_gate(true)
	check(m.is_solid(78, 27) and m.is_solid(79, 29), "arena gate closes both columns")
	m.set_arena_gate(false)
	check(not m.is_solid(78, 28) and m.raw_tile(78, 28) == Data.Tile.EMPTY, "arena gate reopens cleanly")
	check(m.tile_at(-1, 10) == Data.Tile.SOLID and m.tile_at(10, -5) == Data.Tile.EMPTY, "map bounds behave like rock below and sky above")
	var g = GS.new()
	var spawns_ok := true
	for cp in g.checkpoints:
		if not g.map.is_solid(int(cp.respawn_x / 16.0), int(cp.floor_y / 16.0)):
			spawns_ok = false
	check(spawns_ok, "every checkpoint respawn is above solid ground")

func test_player_movement_and_jumping() -> void:
	var g = fresh_run()
	place_at(g, 160, 480)
	sim_game(g, 45, ["right"])
	check(g.player.pos.x > 230.0, "holding right moves the knight")
	check(near(g.player.pos.y, 480), "ground collision keeps feet on the floor")
	var full: Dictionary = jump_test(g, 200, 480, 0)
	var fh: float = 480.0 - full.peak
	check(full.landed and fh > 55.0 and fh < 82.0, "full jump clears three tiles without clearing four", str(fh))
	var tap: Dictionary = jump_test(g, 200, 480, 0, 3)
	var th: float = 480.0 - tap.peak
	check(tap.landed and th < 45.0 and th < fh, "short hop cuts jump height")
	place_at(g, 560, 480)
	sim_game(g, 40, ["right"])
	check(g.player.pos.x <= 571.1, "the cracked wall stops the hero", str(g.player.pos.x))

func test_platform_drop_behavior() -> void:
	var g = fresh_run()
	place_at(g, 912, 512)
	sim_game(g, 5)
	check(g.player.on_ground and near(g.player.pos.y, 512), "standing on one-way platform")
	sim_game(g, 1, ["down", "jump"], ["jump"])
	sim_game(g, 30)
	check(g.player.pos.y > 535.0 and near(g.player.pos.y, 544), "down + jump drops through one platform only", str(g.player.pos.y))
	var gd = fresh_run()
	place_at(gd, 912, 512)
	sim_game(gd, 5)
	sim_game(gd, 3, ["down"])
	sim_game(gd, 24, ["down"])
	check(gd.player.on_ground and near(gd.player.pos.y, 544), "pressing Down alone drops through one platform", str(gd.player.pos.y))
	sim_game(gd, 40, ["down"])
	check(gd.player.on_ground and near(gd.player.pos.y, 544), "holding Down does not chain through several platforms", str(gd.player.pos.y))
	sim_game(gd, 2, [], [])
	sim_game(gd, 3, ["down"])
	sim_game(gd, 24, ["down"])
	check(gd.player.on_ground and near(gd.player.pos.y, 592), "releasing and pressing Down again drops to the next platform", str(gd.player.pos.y))

func test_catacombs_ladder_routes() -> void:
	var g = fresh_run()
	var a: Dictionary = jump_test(g, 384, 640, 0)
	check(a.landed and near(a.y, 592), "catacombs: floor -> ladder 1 (592)")
	var b: Dictionary = jump_test(g, 384, 592, 0)
	check(b.landed and near(b.y, 544), "catacombs: ladder 1 -> ladder 2 (544)")
	var c: Dictionary = jump_test(g, 384, 544, 0)
	check(c.landed and near(c.y, 496), "catacombs: ladder 2 -> ladder 3 (496)")
	var d: Dictionary = jump_test(g, 386, 496, 1)
	check(d.landed and near(d.y, 480) and d.x > 420, "catacombs: ladder 3 -> surface (480)")

func test_reliquary_ladder_routes() -> void:
	var g = fresh_run()
	g.map.shatter_cracked(56, 28)
	var a: Dictionary = jump_test(g, 912, 640, 0)
	check(a.landed and near(a.y, 592), "reliquary: floor -> ladder 1 (592)")
	var b: Dictionary = jump_test(g, 912, 592, 0)
	check(b.landed and near(b.y, 544), "reliquary: ladder 1 -> ladder 2 (544)")
	var c: Dictionary = jump_test(g, 912, 544, 0)
	check(c.landed and near(c.y, 512), "reliquary: ladder 2 -> ladder 3 (512)")
	var d: Dictionary = jump_test(g, 912, 512, 1)
	check(d.landed and near(d.y, 480) and d.x > 930, "reliquary: ladder 3 -> ledge (480)")

func test_world_platform_routes_and_motes() -> void:
	var g = fresh_run()
	var a: Dictionary = jump_test(g, 9.5 * 16.0, 480, 0)
	check(a.landed and near(a.y, 432), "gatehouse: floor -> low platform (432)")
	var b: Dictionary = jump_test(g, 9.5 * 16.0, 432, 0)
	check(b.landed and near(b.y, 384), "gatehouse: low platform -> upper platform (384)")
	var c: Dictionary = jump_test(g, 43.0 * 16.0, 640, 0)
	check(c.landed and near(c.y, 592), "catacombs: floor -> optional platform (592)")
	var d: Dictionary = jump_test(g, 43.0 * 16.0, 592, 0)
	check(d.landed and near(d.y, 544), "catacombs: optional platform -> upper platform (544)")
	var e: Dictionary = jump_test(g, 696, 480, 1)
	check(e.landed and near(e.y, 480) and e.x > 736, "ramparts: jump clears the knee-high block")
	var q: Dictionary = jump_test(g, 1078, 608, 1)
	check(q.landed and near(q.y, 576) and q.x > 1104 and q.x < 1200, "reliquary: block -> spike bridge (576)")
	sim_game(g, 22, ["left"])
	check(g.player.hp == g.player.max_hp, "reliquary: spike bridge can be crossed unharmed")
	check(g.motes.is_empty(), "no ember motes spawn naturally in the world")

func test_spikes_shrine_and_respawn() -> void:
	var g = fresh_run()
	place_at(g, 36.5 * 16.0, 640)
	sim_game(g, 24)
	check(near(g.player.hp, g.player.max_hp - 1, 0.001), "spikes deal exactly one heart", str(g.player.hp))
	place_at(g, 28.5 * 16.0, 640)
	sim_game(g, 2, ["interact"], ["interact"])
	check(g.respawn_index == 1 and g.player.hp == g.player.max_hp, "E rests at the catacomb shrine and heals")
	place_at(g, 36.5 * 16.0, 640)
	g.player.sword_upgraded = true
	g.player.shield_upgraded = true
	g.player.hp = 1
	sim_game(g, 30)
	check(g.player.dead and g.stats.deaths == 1, "lethal spikes begin the death state")
	sim_game(g, 110)
	check(not g.player.dead and g.screen == Data.ScreenState.PLAYING, "hero respawns after the death fade")
	check(near(g.player.pos.x, 456.0, 1.5) and near(g.player.pos.y, 640), "respawn uses the rested shrine")
	check(g.player.hp == g.player.max_hp and g.player.sword_upgraded and g.player.shield_upgraded, "respawn keeps upgrades and heals")

func test_relic_pickups() -> void:
	var g = fresh_run()
	place_at(g, 800, 608)
	sim_game(g, 3)
	check(g.player.sword_upgraded and g.items[0].collected, "Emberbrand pickup upgrades the sword")
	place_at(g, 1200, 592)
	sim_game(g, 10)
	check(g.player.shield_upgraded and g.items[1].collected, "Aegis Core pickup upgrades the shield")
	check(g.player.hp == g.player.max_hp, "pickups restore health")

func test_sword_combat_and_cracked_walls() -> void:
	var g = fresh_run(true)
	filter_enemies(g, func(e): return e.kind == GS.EnemyKind.HUSK and e.home.x < 400.0)
	place_at(g, 172, 480, 1)
	sim_game(g, 2)
	if not g.enemies.is_empty():
		g.enemies[0].pos = Vector2(198, 480)
		g.enemies[0].patrol_min_x = 150.0
		g.enemies[0].patrol_max_x = 250.0
		g.enemies[0].state = GS.EnemyState.PATROL
		g.enemies[0].vel = Vector2.ZERO
		g.enemies[0].cooldown = 5.0
	sim_game(g, 1, [], ["attack"])
	sim_game(g, 14)
	check(not g.enemies.is_empty() and g.enemies[0].hp == 2, "one sword slash deals 1 damage to an Ash Husk", str(g.enemies[0].hp if not g.enemies.is_empty() else -1))
	var guard := 0
	while not g.enemies.is_empty() and g.enemies[0].state != GS.EnemyState.DEAD and guard < 8:
		g.enemies[0].pos = Vector2(g.player.pos.x + 25.0, 480)
		g.enemies[0].patrol_min_x = 150.0
		g.enemies[0].patrol_max_x = 250.0
		g.enemies[0].cooldown = 5.0
		g.player.pos = Vector2(172, 480)
		g.player.vel = Vector2.ZERO
		g.player.facing = 1
		g.player.attack_cooldown = 0.0
		g.player.attack_timer = 0.0
		sim_game(g, 1, [], ["attack"])
		sim_game(g, 15)
		guard += 1
	check(not g.enemies.is_empty() and g.enemies[0].state == GS.EnemyState.DEAD, "Ash Husk dies after three base slashes")
	var g2 = fresh_run()
	place_at(g2, 567, 480, 1)
	sim_game(g2, 1, [], ["attack"])
	sim_game(g2, 16)
	check(g2.map.raw_tile(36, 28) == Data.Tile.CRACKED, "base sword cannot break cracked stone")
	check(g2.toast_text.find("CRACKED") >= 0 or g2.wall_hint_cooldown > 0.0, "cracked wall gives a hint")
	g2.player.sword_upgraded = true
	g2.player.attack_cooldown = 0.0
	g2.player.attack_timer = 0.0
	g2.player.attack_buffer = 0.0
	sim_game(g2, 1, [], ["attack"])
	sim_game(g2, 16)
	var gone := true
	for r in range(27, 30):
		for c in range(36, 38):
			if g2.map.raw_tile(c, r) != Data.Tile.EMPTY:
				gone = false
	check(gone, "Emberbrand shatters the entire cracked wall cluster")
	var g3 = fresh_run(true)
	filter_enemies(g3, func(e): return e.kind == GS.EnemyKind.HUSK and e.home.x < 400.0)
	place_at(g3, 172, 480, 1)
	sim_game(g3, 2)
	g3.player.sword_upgraded = true
	if not g3.enemies.is_empty():
		g3.enemies[0].pos = Vector2(198, 480)
		g3.enemies[0].patrol_min_x = 150.0
		g3.enemies[0].patrol_max_x = 250.0
		g3.enemies[0].state = GS.EnemyState.PATROL
		g3.enemies[0].cooldown = 5.0
	sim_game(g3, 1, [], ["attack"])
	sim_game(g3, 14)
	check(not g3.enemies.is_empty() and g3.enemies[0].hp == 1, "Emberbrand deals 2 damage per slash")

func test_dodge_blocking_and_shield_reflection() -> void:
	var plain_rows: Array = Data.equipment_stats(Data.EquipSlot.SHIELD, Data.ShieldKind.PLAIN_SHIELD)
	var aegis_rows: Array = Data.equipment_stats(Data.EquipSlot.SHIELD, Data.ShieldKind.AEGIS_CORE)
	var no_shield_rows: Array = Data.equipment_stats(Data.EquipSlot.SHIELD, Data.ShieldKind.NO_SHIELD)
	check(plain_rows == [["BLOCK TYPE", "FRONT"], ["BLOCK DAMAGE", "BOTH"], ["BLOCK COST", "+0%"]], "Plain Shield lists standardized front/both/+0% block stats")
	check(aegis_rows == [["BLOCK TYPE", "FRONT"], ["BLOCK DAMAGE", "BOTH"], ["BLOCK COST", "-20%"]], "Aegis Core lists standardized front/both/-20% block stats")
	check(no_shield_rows == [["BLOCK TYPE", "NONE"]], "NO SHIELD lists only a NONE block type and no block stats")
	check(Data.shield_blocks_direction(Data.ShieldKind.PLAIN_SHIELD, 10.0, 1) and not Data.shield_blocks_direction(Data.ShieldKind.PLAIN_SHIELD, -10.0, 1), "front shields block only attacks from their facing side")
	check(Data.shield_blocks_damage_type(Data.ShieldKind.PLAIN_SHIELD, Data.DamageType.PHYSICAL) and Data.shield_blocks_damage_type(Data.ShieldKind.AEGIS_CORE, Data.DamageType.MAGICAL), "BOTH shields block physical and magical damage")
	var g = fresh_run()
	place_at(g, 200, 480, 1)
	sim_game(g, 1, [], ["dodge"])
	g.projectiles.append(test_bolt(g.player.pos.x + 22.0, g.player.pos.y - 10.0, -120.0))
	sim_game(g, 8)
	check(g.player.hp == g.player.max_hp, "dodge roll i-frames pass through a bolt")
	var gb = fresh_run()
	place_at(gb, 200, 480, 1)
	sim_game(gb, 6, ["block"], ["block"])
	check(gb.player.blocking, "holding K raises the shield")
	gb.projectiles.append(test_bolt(218, 470, -120))
	sim_game(gb, 10, ["block"])
	check(gb.player.hp == gb.player.max_hp, "plain shield blocks a frontal bolt without damage")
	check(near(gb.player.stamina, 30.0, 0.001), "blocking a medium-tier hit spends 20 stamina")
	check(gb.projectiles.is_empty(), "plain shield destroys a blocked bolt")
	check(gb.player.on_ground and absf(gb.player.pos.x - 200.0) < 0.5, "blocking roots the hero in place")
	var gr = fresh_run()
	gr.player.shield_upgraded = true
	place_at(gr, 200, 480, 1)
	sim_game(gr, 6, ["block"], ["block"])
	gr.projectiles.append(test_bolt(218, 470, -120))
	sim_game(gr, 10, ["block"])
	check(gr.player.hp == gr.player.max_hp, "Aegis Core blocks a frontal bolt")
	check(not gr.projectiles.is_empty() and gr.projectiles[0].friendly and gr.projectiles[0].kind == GS.ProjectileKind.BOLT, "Aegis Core reflects a blocked bolt")
	check(near(gr.player.stamina, 34.0, 0.001), "Aegis Core reduces stamina block cost by 20%")
	var gback = fresh_run()
	place_at(gback, 200, 480, 1)
	sim_game(gback, 6, ["block"], ["block"])
	gback.projectiles.append(test_bolt(184, 470, 120))
	sim_game(gback, 10, ["block"])
	check(near(gback.player.hp, gback.player.max_hp - 1, 0.001), "shield only blocks attacks from the front")
	var gg = fresh_run()
	place_at(gg, 200, 480, 1)
	sim_game(gg, 6, ["block"], ["block"])
	gg.player.stamina = 8.0
	gg.projectiles.append(test_bolt(218, 470, -120))
	sim_game(gg, 10, ["block"])
	check(gg.player.hp == gg.player.max_hp, "a stamina-exhausting block still prevents damage")
	check(gg.player.stamina_broken > 0.0 and not gg.player.blocking, "empty stamina breaks and drops the shield")
	var gt = fresh_run()
	place_at(gt, 200, 480, 1)
	sim_game(gt, 6, ["block"], ["block"])
	sim_game(gt, 4, ["block", "left"])
	check(gt.player.facing == -1, "holding a direction while blocking turns the shield")
	gt.projectiles.append(test_bolt(182, 470, 120))
	sim_game(gt, 10, ["block", "left"])
	check(gt.player.hp == gt.player.max_hp, "turned shield blocks from the new facing")

func test_hex_ward_and_aegis() -> void:
	var gw = fresh_run()
	place_at(gw, 998, 480, 1)
	sim_game(gw, 10, ["block"], ["block"])
	check(gw.map.raw_tile(63, 28) == Data.Tile.WARD, "plain shield cannot unmake the hex ward")
	check(gw.toast_text.find("PLAIN") >= 0 or gw.ward_hint_cooldown > 0.0, "ward gives a hint when denied")
	var gw2 = fresh_run()
	gw2.player.shield_upgraded = true
	place_at(gw2, 998, 480, 1)
	sim_game(gw2, 12, ["block"], ["block"])
	var gone := true
	for r in range(27, 30):
		for c in range(63, 65):
			if gw2.map.raw_tile(c, r) != Data.Tile.EMPTY:
				gone = false
	check(gone and gw2.ward_broken, "Aegis Core shatters the hex ward while blocking")
	sim_game(gw2, 30, ["right"])
	check(gw2.player.pos.x > 1044.0, "shattered ward opens the way to the king's approach")

func test_enemy_behaviors() -> void:
	var gh = fresh_run(true)
	filter_enemies(gh, func(e): return e.kind == GS.EnemyKind.HUSK and e.home.x < 400.0)
	place_at(gh, 260, 480, 1)
	var sw := false
	var sl := false
	var td := false
	for i in range(120):
		gh.step(GS.InputState.new(), 1.0 / 60.0)
		if not gh.enemies.is_empty() and gh.enemies[0].state == GS.EnemyState.WINDUP:
			sw = true
		if not gh.enemies.is_empty() and gh.enemies[0].state == GS.EnemyState.LUNGE:
			sl = true
		if gh.player.hp < gh.player.max_hp:
			td = true
	check(sw and sl, "Ash Husk winds up then lunges at the hero")
	check(td, "Ash Husk lunge can hurt the hero")
	var gbat = fresh_run(true)
	filter_enemies(gbat, func(e): return e.kind == GS.EnemyKind.BAT and absf(e.home.x - 290.0) < 2.0)
	place_at(gbat, 348, 640)
	var saw_swoop := false
	for i in range(70):
		gbat.step(GS.InputState.new(), 1.0 / 60.0)
		if not gbat.enemies.is_empty() and gbat.enemies[0].state == GS.EnemyState.SWOOP:
			saw_swoop = true
			break
	check(saw_swoop, "Cinder Bat swoops when the hero comes near")
	if not gbat.enemies.is_empty():
		gbat.enemies[0].pos = Vector2(gbat.player.pos.x + 18.0, gbat.player.pos.y - 10.0)
		gbat.enemies[0].home = gbat.enemies[0].pos
		gbat.enemies[0].state = GS.EnemyState.HOVER
		gbat.enemies[0].cooldown = 5.0
		gbat.enemies[0].hp = 1
	gbat.player.facing = 1
	gbat.player.attack_cooldown = 0.0
	sim_game(gbat, 1, [], ["attack"])
	sim_game(gbat, 12)
	check(not gbat.enemies.is_empty() and gbat.enemies[0].state == GS.EnemyState.DEAD, "Cinder Bat can be destroyed by a slash")
	var gs = fresh_run(true)
	filter_enemies(gs, func(e): return e.kind == GS.EnemyKind.SENTINEL and absf(e.home.x - 980.0) < 2.0)
	gs.player.shield_upgraded = true
	place_at(gs, 936, 480, 1)
	var aim := false
	var bolt := false
	for i in range(130):
		gs.step(mk_input(["block"]), 1.0 / 60.0)
		if not gs.enemies.is_empty() and gs.enemies[0].state == GS.EnemyState.AIM:
			aim = true
		for pr in gs.projectiles:
			if pr.kind == GS.ProjectileKind.BOLT:
				bolt = true
		if not gs.enemies.is_empty() and gs.enemies[0].hp < gs.enemies[0].max_hp:
			break
	check(aim, "Rune Sentinel aims before firing")
	check(bolt, "Rune Sentinel fires bolts")
	check(gs.player.hp == gs.player.max_hp, "raised Aegis blocks sentinel bolts")
	check(not gs.enemies.is_empty() and gs.enemies[0].hp < 4, "reflected sentinel bolt hurts the sentinel")

func test_boss_encounter_and_ending() -> void:
	var g = fresh_run()
	g.player.sword_upgraded = true
	g.player.shield_upgraded = true
	g.items[0].collected = true
	g.items[1].collected = true
	place_at(g, 1345, 480, 1)
	sim_game(g, 3)
	check(g.boss.active and g.boss.state == GS.BossState.INTRO, "stepping into the throne room wakes the Hollow King")
	var gate_closed := true
	for r in range(27, 30):
		for c in range(78, 80):
			if g.map.raw_tile(c, r) != Data.Tile.GATE:
				gate_closed = false
	check(gate_closed, "arena gate lowers when the fight begins")
	sim_game(g, 115)
	check(g.boss.state != GS.BossState.INTRO, "intro ends and the boss starts attacking")
	g.player.hp = g.player.max_hp
	g.player.i_frames = 0.0
	g.boss.state = GS.BossState.IDLE
	g.boss.idle_cooldown = 5.0
	g.boss.timer = 0.0
	g.boss.phase = 1
	g.boss.hp = 20
	g.boss.hp_chip = 20.0
	g.boss.invuln = 0.0
	g.debug_damage_boss(2)
	check(g.boss.hp == 18, "sword hit removes boss health")
	g.boss.hp = 16
	g.boss.hp_chip = 16.0
	g.boss.phase = 1
	g.boss.state = GS.BossState.IDLE
	g.boss.idle_cooldown = 5.0
	g.boss.invuln = 0.0
	g.boss.pending_phase_shift = false
	g.debug_damage_boss(2)
	check(g.boss.hp == 14 and g.boss.state == GS.BossState.PHASE_SHIFT, "crossing half health starts the phase shift")
	g.debug_damage_boss(2)
	check(g.boss.hp == 14, "boss is invulnerable during the phase shift")
	sim_game(g, 70)
	check(g.boss.phase == 2, "phase 2 begins after the shift")
	g.player.hp = g.player.max_hp
	g.player.i_frames = 0.0
	g.player.pos = Vector2(1390, 480)
	g.boss.state = GS.BossState.IDLE
	g.boss.idle_cooldown = 0.05
	g.boss.timer = 0.0
	var saw_attack := false
	for i in range(260):
		g.step(GS.InputState.new(), 1.0 / 60.0)
		if g.boss.state == GS.BossState.CLEAVE_ACTIVE or g.boss.state == GS.BossState.DASH_ACTIVE or g.boss.state == GS.BossState.LEAP_AIR or g.boss.state == GS.BossState.VOLLEY_RECOVER:
			saw_attack = true
			break
		if g.screen == Data.ScreenState.ENDING:
			break
	check(saw_attack, "phase 2 boss performs attacks")
	g.player.hp = g.player.max_hp
	g.boss.state = GS.BossState.IDLE
	g.boss.idle_cooldown = 5.0
	g.boss.active = true
	g.boss.alive = true
	g.debug_kill_boss()
	check(g.boss.state == GS.BossState.DYING, "lethal damage starts the boss death sequence")
	var f := 0
	while g.screen != Data.ScreenState.ENDING and f < 260:
		g.step(GS.InputState.new(), 1.0 / 60.0)
		f += 1
	check(g.screen == Data.ScreenState.ENDING and g.boss_defeated, "boss death leads to the ending screen")
	check(g.stats.time > 0.0, "run time recorded")
	for i in range(45):
		g.step(GS.InputState.new(), 1.0 / 60.0)
	var enter: GS.InputState = GS.InputState.new()
	enter.confirm_pressed = true
	g.step(enter, 1.0 / 60.0)
	check(g.screen == Data.ScreenState.PLAYING and not g.boss_defeated and not g.player.sword_upgraded and near(g.player.pos.x, 136.0, 1.5), "Enter on ending starts a fresh run")
	var reset := true
	for it in g.items:
		if it.collected:
			reset = false
	for m in g.motes:
		if m.collected:
			reset = false
	check(reset and g.stats.motes == 0 and g.stats.kills == 0, "new run restores relics, motes and stats")
	place_at(g, 800, 608)
	sim_game(g, 3)
	check(g.player.sword_upgraded, "Emberbrand can be collected again on a new run")

func test_boss_death_and_respawn() -> void:
	var g = fresh_run()
	g.player.sword_upgraded = true
	g.player.shield_upgraded = true
	g.items[0].collected = true
	g.items[1].collected = true
	place_at(g, 1345, 480, 1)
	sim_game(g, 4)
	check(g.boss.active, "boss active before forced death")
	g.debug_kill_player_for_test()
	sim_game(g, 110)
	check(not g.player.dead, "hero respawns after dying to the boss")
	check(not g.boss.active and g.boss.state == GS.BossState.DORMANT and g.boss.hp == g.boss.max_hp, "boss resets after a player death")
	var gate_open := true
	for r in range(27, 30):
		for c in range(78, 80):
			if g.map.raw_tile(c, r) != Data.Tile.EMPTY:
				gate_open = false
	check(gate_open, "arena gate reopens after a player death")
	check(g.player.hp == g.player.max_hp and g.player.sword_upgraded and g.player.shield_upgraded, "respawn after boss keeps upgrades")

func test_boss_long_simulation() -> void:
	var g = fresh_run()
	g.player.sword_upgraded = true
	g.player.shield_upgraded = true
	g.items[0].collected = true
	g.items[1].collected = true
	place_at(g, 1345, 480, 1)
	sim_game(g, 110)
	g.player.max_hp = 999
	g.player.hp = 999
	g.player.i_frames = 0.0
	var sc := false
	var sd := false
	var sl := false
	var sv := false
	var ss := false
	var p2 := false
	var move_dir := 1
	for f in range(4200):
		if g.screen == Data.ScreenState.ENDING:
			break
		if g.player.pos.x < 1320.0:
			move_dir = 1
		if g.player.pos.x > 1600.0:
			move_dir = -1
		if f % 210 == 110:
			move_dir = -move_dir
		if f == 540:
			g.player.hp = 999
			g.player.i_frames = 0.0
			g.boss.hp = 16
			g.boss.phase = 1
			g.boss.invuln = 0.0
			g.debug_damage_boss(2)
		var held: Array = ["right" if move_dir > 0 else "left"]
		if f % 170 < 22:
			held.append("block")
		g.step(mk_input(held), 1.0 / 60.0)
		match g.boss.state:
			GS.BossState.CLEAVE_ACTIVE: sc = true
			GS.BossState.DASH_ACTIVE: sd = true
			GS.BossState.LEAP_AIR: sl = true
			GS.BossState.VOLLEY_WINDUP, GS.BossState.VOLLEY_RECOVER: sv = true
			GS.BossState.PHASE_SHIFT: ss = true
		if g.boss.phase == 2:
			p2 = true
		g.player.hp = 999
	check(sc and sd and sl and sv, "long boss simulation cycles through cleave, dash, leap and volley")
	check(ss and p2, "long boss simulation reaches phase 2")
	check(g.projectiles.size() < 30 and g.particles.size() <= 650, "projectiles and particles stay bounded")
	check(g.boss.pos.x >= GS.ARENA_MIN_X - 1.0 and g.boss.pos.x <= GS.ARENA_MAX_X + 1.0, "boss stays inside the arena")

func test_pause_and_resume() -> void:
	var g = fresh_run()
	place_at(g, 200, 480)
	sim_game(g, 1, [], ["escape"])
	check(g.screen == Data.ScreenState.PAUSED, "Esc pauses the game")
	var xp: float = g.player.pos.x
	sim_game(g, 20, ["right"])
	check(near(g.player.pos.x, xp, 0.01), "gameplay is frozen while paused")
	sim_game(g, 1, [], ["escape"])
	check(g.screen == Data.ScreenState.PLAYING, "Esc resumes the game")
	sim_game(g, 20, ["right"])
	check(g.player.pos.x > xp + 20.0, "hero moves again after resume")

func test_pause_menu_controls() -> void:
	var g = fresh_run()
	place_at(g, 200, 480)
	sim_game(g, 1, [], ["escape"])
	check(g.screen == Data.ScreenState.PAUSED and g.pause_selection == Data.PauseButton.RESUME, "pause menu opens on the resume button")
	sim_game(g, 1, [], ["enter"])
	check(g.screen == Data.ScreenState.PLAYING, "Enter activates the selected resume button")
	sim_game(g, 1, [], ["escape"])
	var quit_inp: GS.InputState = GS.InputState.new()
	quit_inp.quit_pressed = true
	g.step(quit_inp, 1.0 / 60.0)
	check(g._wants_quit(quit_inp), "Q quits from the pause menu")
	var nav_inp: GS.InputState = GS.InputState.new()
	nav_inp.menu_left_pressed = true
	g.step(nav_inp, 1.0 / 60.0)
	check(g.pause_selection == Data.PauseButton.QUIT, "left/up wraps the pause menu selection to quit")
	var confirm_inp: GS.InputState = GS.InputState.new()
	confirm_inp.confirm_pressed = true
	g.step(confirm_inp, 1.0 / 60.0)
	check(g._wants_quit(confirm_inp), "Enter on the quit button requests quit")
	var g2 = fresh_run()
	place_at(g2, 200, 480)
	sim_game(g2, 1, [], ["escape"])
	var click_quit: GS.InputState = GS.InputState.new()
	click_quit.pointer_pressed = true
	click_quit.pointer_pos = Data.pause_button_rect(Data.PauseButton.QUIT).get_center()
	g2.step(click_quit, 1.0 / 60.0)
	check(g2._wants_quit(click_quit), "clicking the quit button requests quit")
	var g3 = fresh_run()
	place_at(g3, 200, 480)
	sim_game(g3, 1, [], ["escape"])
	var click_resume: GS.InputState = GS.InputState.new()
	click_resume.pointer_pressed = true
	click_resume.pointer_pos = Data.pause_button_rect(Data.PauseButton.RESUME).get_center()
	g3.step(click_resume, 1.0 / 60.0)
	check(g3.screen == Data.ScreenState.PLAYING and not g3._wants_quit(click_resume), "clicking resume returns to gameplay")
	# Pause Options opens the same remapping screen as the main menu and backs out to pause.
	var g4 = fresh_run()
	place_at(g4, 200, 480)
	sim_game(g4, 1, [], ["escape"])
	var click_options: GS.InputState = GS.InputState.new()
	click_options.pointer_pressed = true
	click_options.pointer_pos = Data.pause_button_rect(Data.PauseButton.OPTIONS).get_center()
	g4.step(click_options, 1.0 / 60.0)
	check(g4.screen == Data.ScreenState.PAUSED and g4.pause_options_open and g4.menu_selection == 0, "pause Options opens the controls screen")
	var opts_down: GS.InputState = GS.InputState.new()
	opts_down.menu_down_pressed = true
	g4.step(opts_down, 1.0 / 60.0)
	check(g4.menu_selection == 1, "pause Options navigates the control rows")
	var opts_back: GS.InputState = GS.InputState.new()
	opts_back.pointer_pressed = true
	opts_back.pointer_pos = Data.OPTIONS_BACK_RECT.get_center()
	g4.step(opts_back, 1.0 / 60.0)
	check(g4.screen == Data.ScreenState.PAUSED and not g4.pause_options_open and g4.pause_selection == Data.PauseButton.OPTIONS, "Options Back returns to the pause menu")
	sim_game(g4, 1, [], ["escape"])
	check(g4.screen == Data.ScreenState.PLAYING, "Esc resumes from the pause menu after leaving Options")


func press_only(prop: String) -> GS.InputState:
	var inp: GS.InputState = GS.InputState.new()
	inp.set(prop, true)
	return inp


func test_main_menu_and_areas_navigation() -> void:
	var g = GS.new()
	check(g.screen == Data.ScreenState.TITLE and g.menu_page == Data.MenuPage.MAIN and g.menu_selection == 0, "main menu starts on Play")
	g.step(press_only("confirm_pressed"), 1.0 / 60.0)
	check(g.screen == Data.ScreenState.TITLE and g.menu_page == Data.MenuPage.PLAY, "Play opens the play screen")
	g.step(press_only("menu_down_pressed"), 1.0 / 60.0)
	check(g.menu_selection == Data.PlayMenuButton.AREAS, "down selects Areas")
	g.step(press_only("confirm_pressed"), 1.0 / 60.0)
	check(g.menu_page == Data.MenuPage.AREAS, "Areas opens the area screen")
	g.step(press_only("confirm_pressed"), 1.0 / 60.0)
	check(g.menu_area_expanded == 0, "confirming the area header expands its levels")
	g.step(press_only("menu_down_pressed"), 1.0 / 60.0)
	g.step(press_only("menu_down_pressed"), 1.0 / 60.0)
	g.step(press_only("menu_down_pressed"), 1.0 / 60.0)
	check(g.menu_selection == 3, "level selection moves through chapters")
	g.step(press_only("confirm_pressed"), 1.0 / 60.0)
	check(g.screen == Data.ScreenState.PLAYING and g.current_room == Data.Room.RAMPARTS and g.respawn_index == 2, "choosing a level starts there")
	g.step(mk_input([], ["escape"]), 1.0 / 60.0)
	g.step(press_only("menu_right_pressed"), 1.0 / 60.0)
	g.step(press_only("menu_right_pressed"), 1.0 / 60.0)
	check(g.pause_selection == Data.PauseButton.MAIN_MENU, "pause menu can select Main Menu")
	g.step(press_only("confirm_pressed"), 1.0 / 60.0)
	check(g.screen == Data.ScreenState.TITLE and g.menu_page == Data.MenuPage.MAIN, "pause Main Menu button returns to the title screen")
	g.step(press_only("menu_down_pressed"), 1.0 / 60.0)
	g.step(press_only("confirm_pressed"), 1.0 / 60.0)
	check(g.menu_page == Data.MenuPage.MORE, "Options opens the controls screen")
	var esc_back: GS.InputState = mk_input([], ["escape"])
	g.step(esc_back, 1.0 / 60.0)
	check(g.menu_page == Data.MenuPage.MAIN and not g._wants_quit(esc_back), "Esc on a submenu goes back without quitting")
	var esc_quit: GS.InputState = mk_input([], ["escape"])
	g.step(esc_quit, 1.0 / 60.0)
	check(g._wants_quit(esc_quit), "Esc on the main menu still quits")
	var g2 = GS.new()
	g2.step(press_only("menu_down_pressed"), 1.0 / 60.0)
	g2.step(press_only("menu_down_pressed"), 1.0 / 60.0)
	check(g2.menu_selection == Data.MainMenuButton.QUIT, "down selects Quit")
	var quit_inp: GS.InputState = press_only("confirm_pressed")
	g2.step(quit_inp, 1.0 / 60.0)
	check(g2._wants_quit(quit_inp), "Quit button on the main menu quits the game")
	var g3 = GS.new()
	g3.step(press_only("confirm_pressed"), 1.0 / 60.0)
	g3.step(press_only("confirm_pressed"), 1.0 / 60.0)
	check(g3.screen == Data.ScreenState.PLAYING, "Play > New Game starts a fresh run")


func test_ember_motes_and_healing() -> void:
	var g = fresh_run(true)
	place_at(g, 200, 480)
	check(g.motes.is_empty(), "fresh runs begin with no ember motes on the ground")
	g.enemies[0].hp = 1
	g.rng.state = 0
	g.damage_enemy(0, 1, 0)
	check(g.stats.kills == 1 and g.motes.size() == 1 and not g.motes[0].collected, "defeated enemies can drop an ember mote")
	var drop: GS.EmberMote = g.motes[0]
	place_at(g, drop.x, drop.y + 10.0)
	sim_game(g, 1)
	check(g.motes[0].collected and g.stats.motes == 1, "collecting a dropped ember mote stores a healing charge")
	g.player.hp = 2.0
	sim_game(g, 1, [], ["heal"])
	check(near(g.player.hp, 3.0, 0.001) and g.stats.motes == 0, "H spends an ember mote to restore one heart")
	sim_game(g, 1, [], ["heal"])
	check(near(g.player.hp, 3.0, 0.001) and g.stats.motes == 0, "H does nothing without an ember mote")
	g.stats.motes = 1
	g.player.hp = g.player.max_hp
	sim_game(g, 1, [], ["heal"])
	check(g.player.hp == g.player.max_hp and g.stats.motes == 1, "H does not spend a mote at full health")
	g.stats.motes = GS.MAX_MOTES
	g.enemies[1].hp = 1
	g.rng.state = 0
	g.damage_enemy(1, 1, 0)
	check(g.stats.kills == 2 and g.motes.size() == 1, "enemy kills cannot drop motes beyond the held cap")
	var g2 = fresh_run(true)
	g2.enemies[0].hp = 1
	g2.rng.state = 1
	g2.damage_enemy(0, 1, 0)
	check(g2.stats.kills == 1 and g2.motes.is_empty(), "ember mote drops are only a chance, not guaranteed")
	var g3 = fresh_run(true)
	for i in range(4):
		g3.enemies[i].hp = 1
		g3.rng.state = 0
		g3.damage_enemy(i, 1, 0)
	check(g3.motes.size() == GS.MAX_MOTES and g3.pending_mote_count() == GS.MAX_MOTES, "at most three ember motes can exist and be collected per run")
	# Ember Motes are healing-only and must not affect the ending rank.
	var gr = fresh_run()
	gr.stats.deaths = 0
	gr.stats.time = 300.0
	gr.stats.motes = 0
	check(gr.compute_rank() == "S", "S rank is achievable without hoarding any Ember Motes")
	gr.stats.motes = GS.MAX_MOTES
	check(gr.compute_rank() == "S", "hoarding Ember Motes does not change S rank")
	gr.stats.deaths = 4
	gr.stats.time = 900.0
	gr.stats.motes = GS.MAX_MOTES
	check(gr.compute_rank() == "C", "Ember Motes alone cannot raise a poor run's rank")
	gr.stats.motes = 0
	check(gr.compute_rank() == "C", "rank is identical with or without Ember Motes")


func test_inventory_grid_and_equipment() -> void:
	var g = fresh_run()
	place_at(g, 200, 480)
	sim_game(g, 1, [], ["inventory"])
	check(g.screen == Data.ScreenState.INVENTORY and g.inventory_page == Data.InventoryPage.INVENTORY, "Tab opens the Inventory page directly")
	check(g.inventory_slot == Data.EquipSlot.WEAPON and g.inventory_item == Data.WeaponKind.WORN_BLADE, "Inventory opens the weapon tab with the worn blade selected")
	var xp: float = g.player.pos.x
	sim_game(g, 20, ["right"])
	check(near(g.player.pos.x, xp, 0.01), "gameplay is frozen while the inventory is open")
	check(Data.INVENTORY_COLS == 6 and Data.INVENTORY_ROWS == 5 and Data.INVENTORY_GRID_COUNT == 30, "the item area is a 6x5 grid of thirty squares")
	check(Data.inventory_grid_rect(Data.INVENTORY_GRID_COUNT - 1).size == Vector2(Data.INVENTORY_SLOT_SIZE, Data.INVENTORY_SLOT_SIZE), "every grid slot is square")
	check(Data.inventory_tab_draw_rect(Data.EquipSlot.WEAPON, true).size.x > Data.inventory_tab_rect(Data.EquipSlot.WEAPON).size.x and Data.inventory_tab_draw_rect(Data.EquipSlot.WEAPON, true).size.y > Data.inventory_tab_rect(Data.EquipSlot.WEAPON).size.y, "the selected category tab is drawn enlarged")
	check(Data.inventory_preview_rect().size.y > 60 and Data.inventory_detail_rect().position.y > Data.inventory_preview_rect().position.y, "the right column stacks a large preview above the stats panel")
	check(g.equipment_options(Data.EquipSlot.WEAPON) == [Data.WeaponKind.FIST, Data.WeaponKind.WORN_BLADE], "Fist is pinned to the first weapon slot and locked gear stays hidden")
	g.step(press_only("confirm_pressed"), 1.0 / 60.0)
	check(not g.player.sword_upgraded and not g.player.emberbrand_owned and g.equipped_weapon_kind() == Data.WeaponKind.WORN_BLADE, "confirming the already-equipped worn blade changes nothing")
	g.step(press_only("menu_down_pressed"), 1.0 / 60.0)
	check(g.inventory_item == Data.WeaponKind.FIST and not g.player.fist_equipped, "selecting Fist previews it without equipping")
	g.step(press_only("confirm_pressed"), 1.0 / 60.0)
	check(g.player.fist_equipped and g.equipped_weapon_kind() == Data.WeaponKind.FIST, "confirm equips the Fist weapon")
	g.step(press_only("menu_right_pressed"), 1.0 / 60.0)
	check(g.inventory_slot == Data.EquipSlot.SHIELD and g.inventory_item == Data.ShieldKind.PLAIN_SHIELD, "right moves to the shield tab and selects the equipped shield")
	g.step(press_only("menu_right_pressed"), 1.0 / 60.0)
	check(g.inventory_slot == Data.EquipSlot.ARMOR and g.inventory_item == Data.ArmorKind.GARB, "right moves to the armor tab and selects the equipped armor")
	check(g.equipment_options(Data.EquipSlot.ARMOR) == [Data.ArmorKind.NO_ARMOR, Data.ArmorKind.GARB], "No Armor is pinned to the first armor slot and hidden armor stays locked")
	g.player.hp = 2.5
	g.player.mail_owned = true
	g.player.plate_owned = true
	g.step(press_only("menu_down_pressed"), 1.0 / 60.0)
	check(g.inventory_item == Data.ArmorKind.MAIL and g.player.armor == Data.ArmorKind.GARB, "selecting a square previews the item without equipping it")
	g.step(press_only("confirm_pressed"), 1.0 / 60.0)
	check(g.player.armor == Data.ArmorKind.MAIL and g.player.max_hp == 3 and near(g.player.hp, 2.5, 0.001), "confirm equips the selected armor without changing hearts or health")
	g.step(press_only("menu_down_pressed"), 1.0 / 60.0)
	g.step(press_only("confirm_pressed"), 1.0 / 60.0)
	check(g.player.armor == Data.ArmorKind.PLATE and g.player.max_hp == 3 and near(g.player.hp, 2.5, 0.001), "armor can be changed again to heavier plate")
	g.step(press_only("menu_down_pressed"), 1.0 / 60.0)
	g.step(press_only("menu_down_pressed"), 1.0 / 60.0)
	check(g.inventory_item == Data.ArmorKind.GARB, "armor selection wraps around the owned options")
	g.step(press_only("confirm_pressed"), 1.0 / 60.0)
	check(g.player.armor == Data.ArmorKind.GARB and g.player.max_hp == 3 and near(g.player.hp, 2.5, 0.001), "wrapped armor selection can be equipped")
	g.step(mk_input([], ["inventory"]), 1.0 / 60.0)
	check(g.screen == Data.ScreenState.PLAYING, "Tab closes the inventory menu")

	var g2 = fresh_run()
	place_at(g2, 200, 480)
	g2.player.sword_upgraded = true
	g2.player.shield_upgraded = true
	g2.player.mail_owned = true
	open_inventory_screen(g2)
	check(g2.inventory_item == Data.WeaponKind.EMBERBRAND and g2.equipment_options(Data.EquipSlot.WEAPON).size() == 3, "newly unlocked Emberbrand joins the weapon grid with Fist")
	g2.step(press_only("menu_up_pressed"), 1.0 / 60.0)
	check(g2.inventory_item == Data.WeaponKind.WORN_BLADE and g2.player.sword_upgraded, "selecting the worn blade only previews it while Emberbrand stays equipped")
	g2.step(press_only("confirm_pressed"), 1.0 / 60.0)
	check(not g2.player.sword_upgraded and g2.player.emberbrand_owned, "owned Emberbrand can be swapped for the worn blade")
	g2.step(press_only("menu_down_pressed"), 1.0 / 60.0)
	check(g2.inventory_item == Data.WeaponKind.EMBERBRAND and not g2.player.sword_upgraded, "weapon selection moves back to Emberbrand")
	g2.step(press_only("confirm_pressed"), 1.0 / 60.0)
	check(g2.player.sword_upgraded and not g2.player.fist_equipped, "confirm re-equips Emberbrand")
	# Mouse selection on the shield tab, squares, Equip button and Close button.
	_click_inventory_at(g2, Data.inventory_tab_rect(Data.EquipSlot.SHIELD).get_center())
	check(g2.inventory_slot == Data.EquipSlot.SHIELD and g2.inventory_item == Data.ShieldKind.AEGIS_CORE, "clicking the shield tab selects it and shows the equipped shield")
	_hover_inventory_at(g2, Data.inventory_grid_rect(1).get_center())
	check(g2.inventory_hover_item == Data.ShieldKind.PLAIN_SHIELD and g2.inventory_hover_tab == -1, "hovering an owned square marks its item")
	_click_inventory_at(g2, Data.inventory_grid_rect(1).get_center())
	check(g2.inventory_item == Data.ShieldKind.PLAIN_SHIELD and g2.player.shield_upgraded, "clicking an owned square selects it for preview")
	_hover_inventory_at(g2, Data.inventory_equip_rect().get_center())
	check(g2.inventory_hover_equip, "hovering Equip highlights the button")
	_click_inventory_at(g2, Data.inventory_equip_rect().get_center())
	check(not g2.player.shield_upgraded and g2.player.aegis_owned, "clicking Equip equips the selected shield")
	_click_inventory_at(g2, Data.inventory_grid_rect(2).get_center())
	check(g2.inventory_item == Data.ShieldKind.AEGIS_CORE and not g2.player.shield_upgraded, "clicking the Aegis Core square selects it")
	_click_inventory_at(g2, Data.inventory_grid_rect(2).get_center())
	check(g2.player.shield_upgraded, "clicking the selected square again equips it")
	_click_inventory_at(g2, Data.inventory_tab_rect(Data.EquipSlot.WEAPON).get_center())
	_click_inventory_at(g2, Data.inventory_grid_rect(1).get_center())
	check(g2.inventory_item == Data.WeaponKind.WORN_BLADE and g2.player.sword_upgraded, "clicking the worn blade square selects it")
	_click_inventory_at(g2, Data.inventory_grid_rect(1).get_center())
	check(not g2.player.sword_upgraded and g2.player.emberbrand_owned, "clicking the selected worn blade equips it")
	# Keyboard back to armor, select and equip Mail.
	g2.step(press_only("menu_right_pressed"), 1.0 / 60.0)
	g2.step(press_only("menu_right_pressed"), 1.0 / 60.0)
	g2.step(press_only("menu_down_pressed"), 1.0 / 60.0)
	check(g2.inventory_item == Data.ArmorKind.MAIL and g2.player.armor == Data.ArmorKind.GARB, "keyboard selects armor before equipping")
	g2.step(press_only("confirm_pressed"), 1.0 / 60.0)
	check(g2.player.armor == Data.ArmorKind.MAIL and g2.player.max_hp == 3, "changing armor works with upgraded gear without changing hearts")
	_hover_inventory_at(g2, Data.inventory_close_rect().get_center())
	check(g2.inventory_hover_close, "hovering Close highlights it")
	_click_inventory_at(g2, Data.inventory_close_rect().get_center())
	check(g2.screen == Data.ScreenState.PLAYING, "clicking Close leaves the inventory")
	g2.perform_respawn(true)
	check(g2.player.armor == Data.ArmorKind.MAIL and g2.player.max_hp == 3 and g2.player.emberbrand_owned and not g2.player.sword_upgraded, "respawn keeps armor and owned gear selection")
	# Every equipment item carries stats; only Aegis Core and No Shield have abilities.
	g2.player.plate_owned = true
	var all_have_stats := true
	var ability_items_ok := true
	for tab in range(Data.EQUIP_SLOT_COUNT):
		for item in g2.equipment_options(tab):
			if Data.equipment_stats(tab, int(item)).is_empty():
				all_have_stats = false
			var has_ability: bool = Data.equipment_ability_name(tab, int(item)) != "" or Data.equipment_ability(tab, int(item)) != ""
			var expected_ability: bool = (tab == Data.EquipSlot.SHIELD and (int(item) == Data.ShieldKind.AEGIS_CORE or int(item) == Data.ShieldKind.NO_SHIELD)) or (tab == Data.EquipSlot.ARMOR and (int(item) == Data.ArmorKind.NO_ARMOR or int(item) == Data.ArmorKind.STRAWLET))
			if has_ability != expected_ability:
				ability_items_ok = false
	check(all_have_stats, "weapon, shield and armor items all define stats")
	check(ability_items_ok, "only the Aegis Core, No Shield and No Armor define special abilities")
	check(Data.equipment_ability_name(Data.EquipSlot.SHIELD, Data.ShieldKind.AEGIS_CORE) == "REFLECTION" and Data.equipment_ability(Data.EquipSlot.SHIELD, Data.ShieldKind.AEGIS_CORE) != "", "Aegis Core special ability is Reflection")
	check(Data.equipment_ability_name(Data.EquipSlot.SHIELD, Data.ShieldKind.NO_SHIELD) == "FREE HAND" and Data.equipment_ability(Data.EquipSlot.SHIELD, Data.ShieldKind.NO_SHIELD).find("0.3 ATTACK SPEED") >= 0, "No Shield special ability is its attack speed boost")


func test_checkpoints_and_secret_vaults() -> void:
	# Every shrine is safe: idling at the respawn point with live enemies must
	# never cost health.
	var shrines_safe := true
	for i in range(GS.new().checkpoints.size()):
		var gs = fresh_run(true)
		var cp = gs.checkpoints[i]
		place_at(gs, cp.respawn_x, cp.floor_y, 1)
		sim_game(gs, 180)
		if gs.player.hp != gs.player.max_hp or gs.player.dead:
			shrines_safe = false
	check(shrines_safe, "all five checkpoint respawns are safe from nearby enemies")
	var gc = fresh_run()
	var cp_mismatch := false
	for i in range(gc.checkpoints.size()):
		var cp2 = gc.checkpoints[i]
		var expect_room: int = -1
		match i:
			0: expect_room = Data.Room.GATEHOUSE
			1: expect_room = Data.Room.CATACOMBS
			2: expect_room = Data.Room.RAMPARTS
			3: expect_room = Data.Room.RELIQUARY
			4: expect_room = Data.Room.APPROACH
		if gc.checkpoint_room(cp2) != expect_room:
			cp_mismatch = true
		if not gc.map.is_solid(int(cp2.respawn_x / 16.0), int(cp2.floor_y / 16.0)):
			cp_mismatch = true
	check(not cp_mismatch, "checkpoints live in their own rooms above solid ground")
	# Emberbrand vault: drop in through the roof hole, claim the blade, then
	# cut out through the cracked wall.
	var gv = fresh_run()
	place_at(gv, 800, 560, 1)
	gv.player.on_ground = false
	sim_game(gv, 45)
	check(gv.player.sword_upgraded and gv.map.raw_tile(46, 38) == Data.Tile.CRACKED, "Emberbrand vault can be entered from above and starts sealed")
	place_at(gv, 776, 640, -1)
	sim_game(gv, 1, [], ["attack"])
	sim_game(gv, 16)
	check(gv.map.raw_tile(46, 38) == Data.Tile.EMPTY and gv.map.raw_tile(47, 37) == Data.Tile.EMPTY, "Emberbrand shatters the vault's cracked exit wall")
	# Gatehouse cracked vault hides Iron Mail.
	var gm = fresh_run()
	gm.player.sword_upgraded = true
	place_at(gm, 140, 480, -1)
	sim_game(gm, 1, [], ["attack"])
	sim_game(gm, 16)
	check(gm.map.raw_tile(5, 28) == Data.Tile.EMPTY and gm.map.raw_tile(6, 29) == Data.Tile.EMPTY, "a hidden cracked vault in the Gatehouse needs Emberbrand")
	place_at(gm, 48, 462, 1)
	sim_game(gm, 3)
	check(gm.player.mail_owned and gm.player.armor == Data.ArmorKind.MAIL and gm.player.max_hp == 3, "Iron Mail armor is hidden in the Gatehouse vault")
	# Ramparts hidden vault: crack the side door, keep the floor gate intact,
	# and claim the two secret Ember Motes.
	var gr = fresh_run()
	gr.player.sword_upgraded = true
	place_at(gr, 948, 416, -1)
	sim_game(gr, 1, [], ["attack"])
	sim_game(gr, 16)
	check(gr.map.raw_tile(56, 24) == Data.Tile.EMPTY and gr.map.raw_tile(56, 28) == Data.Tile.CRACKED, "Ramparts side vault opens separately from the floor gate")
	place_at(gr, 848, 416, 1)
	sim_game(gr, 3)
	place_at(gr, 880, 416, 1)
	sim_game(gr, 3)
	check(gr.stats.motes == 2 and gr.items[6].collected and gr.items[7].collected, "Ramparts hidden vault holds two Ember Motes")
	place_at(gr, 864, 416, 1)
	sim_game(gr, 3)
	check(gr.items[8].collected and gr.player.strawlmet_owned and gr.player.armor == Data.ArmorKind.STRAWLET, "Ramparts hidden vault also holds the Strawlmet armor set")
	# Reliquary vault: break the cracked door, take the Aegis Core, then use it
	# to shatter the inner hex ward for Ember Plate.
	var gs = fresh_run()
	gs.player.sword_upgraded = true
	place_at(gs, 1140, 576, 1)
	sim_game(gs, 1, [], ["attack"])
	sim_game(gs, 16)
	check(gs.map.raw_tile(72, 35) == Data.Tile.EMPTY and gs.map.raw_tile(73, 35) == Data.Tile.EMPTY, "Reliquary vault cracked door yields to Emberbrand")
	place_at(gs, 1200, 592, 1)
	sim_game(gs, 3)
	check(gs.player.shield_upgraded and gs.map.raw_tile(76, 35) == Data.Tile.WARD, "Aegis Core sits behind the cracked door, sealed off from Ember Plate by a ward")
	place_at(gs, 1196, 592, 1)
	sim_game(gs, 12, ["block"], ["block"])
	check(gs.map.raw_tile(76, 35) == Data.Tile.EMPTY and gs.map.raw_tile(76, 36) == Data.Tile.EMPTY, "Aegis Core shatters the inner vault hex ward")
	place_at(gs, 1240, 592, 1)
	sim_game(gs, 3)
	check(gs.player.plate_owned and gs.player.armor == Data.ArmorKind.PLATE and gs.player.max_hp == 3, "Ember Plate armor is hidden behind the Reliquary ward")
	# Ember mote caches in the high Gatehouse and low Catacombs secrets.
	var gsec = fresh_run()
	place_at(gsec, 264, 280, 1)
	sim_game(gsec, 3)
	check(gsec.stats.motes == 1, "Gatehouse high-platform Mote cache can be claimed")
	place_at(gsec, 288, 536, 1)
	sim_game(gsec, 3)
	check(gsec.stats.motes == 2, "Catacombs spike-wing Mote cache can be claimed")


func test_secret_traversal_routes() -> void:
	# Verify the redesigned platform routes are physically climbable.
	var g = fresh_run()
	var gh1: Dictionary = jump_test(g, 160, 384, 1, 34)
	check(gh1.landed and near(gh1.y, 336, 0.5), "gatehouse high secret: row24 -> row21 platform", str(gh1))
	var gh2: Dictionary = jump_test(g, 220, 336, 1, 34)
	check(gh2.landed and near(gh2.y, 288, 0.5), "gatehouse high secret: row21 -> row18 cache platform", str(gh2))
	var cl1: Dictionary = jump_test(g, 344, 640, 0, 34)
	check(cl1.landed and near(cl1.y, 592, 0.5), "catacombs left wing: floor -> spike-span platform", str(cl1))
	var cl2: Dictionary = jump_test(g, 340, 592, -1, 34)
	check(cl2.landed and near(cl2.y, 544, 0.5), "catacombs left wing: platform -> upper Mote ledge", str(cl2))
	var cr1: Dictionary = jump_test(g, 560, 640, 0, 34)
	check(cr1.landed and near(cr1.y, 592, 0.5), "catacombs right wing: floor -> first platform", str(cr1))
	var cr2: Dictionary = jump_test(g, 566, 592, 1, 34)
	check(cr2.landed and near(cr2.y, 592, 0.5) and cr2.x >= 624.0 and cr2.hp == g.player.max_hp, "catacombs right wing: clear the spikes onto the far platform", str(cr2))
	var cr3: Dictionary = jump_test(g, 696, 592, 0, 34)
	check(cr3.landed and near(cr3.y, 544, 0.5), "catacombs right wing: climb to the vault roof route", str(cr3))
	place_at(g, 720, 544, 1)
	sim_game(g, 60, ["right"])
	check(near(g.player.pos.y, 640, 1.0) and g.player.pos.x > 768.0 and g.player.pos.x < 832.0, "catacombs vault roof walk drops cleanly into the Emberbrand vault", str(g.player.pos))
	var rr1: Dictionary = jump_test(g, 976, 480, 0, 34)
	check(rr1.landed and near(rr1.y, 448, 0.5), "ramparts secret: floor -> balcony platform", str(rr1))
	var rr2: Dictionary = jump_test(g, 972, 448, -1, 34)
	check(rr2.landed and near(rr2.y, 416, 0.5), "ramparts secret: balcony -> cracked vault ledge", str(rr2))
	var rl1: Dictionary = jump_test(g, 1040, 640, 0, 34)
	check(rl1.landed and near(rl1.y, 608, 0.5), "reliquary: floor -> step shelf", str(rl1))
	var rl2: Dictionary = jump_test(g, 1078, 608, 1, 34)
	check(rl2.landed and near(rl2.y, 576, 0.5), "reliquary: step shelf -> spike-bridge platform", str(rl2))
	var ap1: Dictionary = jump_test(g, 1090, 480, 0, 34)
	check(ap1.landed and near(ap1.y, 432, 0.5), "approach: floor -> low platform", str(ap1))
	var ap2: Dictionary = jump_test(g, 1090, 432, 0, 34)
	check(ap2.landed and near(ap2.y, 400, 0.5), "approach: low platform -> high platform", str(ap2))
	var ap3: Dictionary = jump_test(g, 1088, 400, 1, 34)
	check(ap3.landed and near(ap3.y, 368, 0.5) and ap3.x >= 1120.0, "approach: high platform -> divider wall top", str(ap3))


func test_armor_protection_and_damage_matrix() -> void:
	# Armor grants Protection, never extra hearts.
	var hearts_ok := true
	var g_arm = fresh_run()
	for tier in range(Data.ARMOR_COUNT):
		g_arm.player.armor = tier
		if g_arm.player.max_hp != 3:
			hearts_ok = false
	check(hearts_ok and Data.ARMOR_PROTECTION == [0, 1, 2], "armor tiers provide Low/Medium/High Protection without adding hearts")
	var armor_rows_ok := true
	for tier in range(Data.ARMOR_COUNT):
		var rows: Array = Data.equipment_stats(Data.EquipSlot.ARMOR, tier)
		if rows.size() != 1 or str(rows[0][0]) != "PROTECTION":
			armor_rows_ok = false
	check(armor_rows_ok, "Protection is the only armor stat shown in the inventory")
	# Damage matrix: Weak / Medium / Strong / Boss across Leather / Iron / Plate.
	var expected: Array = [
		[1.0, 0.5, 0.5],
		[1.0, 1.0, 0.5],
		[2.0, 1.0, 0.5],
		[2.0, 2.0, 1.0],
	]
	var matrix_ok := true
	var detail := ""
	for kind in range(4):
		for tier in range(Data.ARMOR_COUNT):
			var gm = fresh_run()
			place_at(gm, 200, 480, 1)
			gm.player.armor = tier
			gm.player.hp = float(gm.player.max_hp)
			var outcome: int = gm.resolve_player_hit(kind, 230.0, 470.0, false, false)
			var taken: float = float(gm.player.max_hp) - gm.player.hp
			if outcome != GS.HitOutcome.DAMAGED or not near(taken, float(expected[kind][tier]), 0.001):
				matrix_ok = false
				detail += " kind=%d tier=%d taken=%.2f" % [kind, tier, taken]
	check(matrix_ok, "weak/medium/strong/boss damage scales correctly across armor tiers", detail)
	# Boss attack sources deal Boss-tier damage.
	check(Data.damage_taken_hearts(Data.DamageKind.BOSS, Data.ArmorKind.GARB) == 2.0, "boss damage deals 2 hearts at low armor")
	check(Data.damage_taken_hearts(Data.DamageKind.BOSS, Data.ArmorKind.MAIL) == 2.0, "boss damage deals 2 hearts at medium armor")
	check(Data.damage_taken_hearts(Data.DamageKind.BOSS, Data.ArmorKind.PLATE) == 1.0, "boss damage deals 1 heart at high armor")
	# Safety floor: even stacked/unknown damage never drops below half a heart.
	var gmin = fresh_run()
	place_at(gmin, 200, 480, 1)
	gmin.player.armor = Data.ArmorKind.PLATE
	var before: float = gmin.player.hp
	gmin.resolve_player_hit(Data.DamageKind.WEAK, 230.0, 470.0, false, false)
	check(near(before - gmin.player.hp, 0.5, 0.001), "minimum enemy damage is half a heart")
	# Spikes remain a flat one-heart hazard regardless of armor.
	var gsp = fresh_run()
	gsp.player.armor = Data.ArmorKind.PLATE
	place_at(gsp, 36.5 * 16.0, 640)
	sim_game(gsp, 24)
	check(near(gsp.player.hp, gsp.player.max_hp - 1.0, 0.001), "spikes still deal one heart even in heavy armor")
	# Armor descriptions now advertise Protection instead of hearts.
	check(Data.equipment_desc(Data.EquipSlot.ARMOR, Data.ArmorKind.GARB).find("PROTECTION: LOW") >= 0, "Leather Set lists its Protection stat")
	check(Data.equipment_desc(Data.EquipSlot.ARMOR, Data.ArmorKind.MAIL).find("PROTECTION: MEDIUM") >= 0, "Iron Mail lists its Protection stat")
	check(Data.equipment_desc(Data.EquipSlot.ARMOR, Data.ArmorKind.PLATE).find("PROTECTION: HIGH") >= 0, "Ember Plate lists its Protection stat")


func test_strawlmet_armor() -> void:
	var g = fresh_run()
	place_at(g, 200, 480)
	check(Data.equipment_name(Data.EquipSlot.ARMOR, Data.ArmorKind.STRAWLET) == "STRAWLET", "Strawlmet is a named armor set")
	check(Data.equipment_short_description(Data.EquipSlot.ARMOR, Data.ArmorKind.STRAWLET) == "A simple straw hat, looks like something a pirate would wear.", "Strawlmet has its short description")
	check(Data.equipment_stats(Data.EquipSlot.ARMOR, Data.ArmorKind.STRAWLET) == [["PROTECTION", "LOW"]], "Strawlmet shows only the LOW Protection armor stat")
	check(Data.equipment_ability_name(Data.EquipSlot.ARMOR, Data.ArmorKind.STRAWLET) == "GUM" and Data.equipment_ability(Data.EquipSlot.ARMOR, Data.ArmorKind.STRAWLET).find("4.0") >= 0, "Strawlmet has the Gum Fist-range ability")
	check(Data.damage_taken_hearts(Data.DamageKind.BOSS, Data.ArmorKind.STRAWLET) == 2.0, "Strawlmet uses LOW Protection damage rules")
	g.player.armor = Data.ArmorKind.STRAWLET
	g._equip_item(Data.EquipSlot.WEAPON, Data.WeaponKind.FIST)
	check(g.equipment_options(Data.EquipSlot.ARMOR).has(Data.ArmorKind.STRAWLET), "owned Strawlmet appears in the armor inventory options")
	check(near(g.weapon_range_level(), 4.0, 0.001) and near(g.weapon_range_px(), 136.0, 0.001), "Strawlmet Gum raises Fist range to 4.0")
	g._equip_armor(Data.ArmorKind.GARB)
	check(near(g.weapon_range_level(), 0.5, 0.001) and near(g.weapon_range_px(), 17.0, 0.001), "Fist range returns to normal without Strawlmet")
	g.player.sword_upgraded = true
	g.player.armor = Data.ArmorKind.STRAWLET
	check(Data.weapon_range(Data.WeaponKind.EMBERBRAND) == 2.0 and near(g.weapon_range_level(), 2.0, 0.001), "Strawlmet Gum affects only the Fist weapon")
	g.player.armor = Data.ArmorKind.STRAWLET
	g.player.fist_equipped = true
	g.perform_respawn(true)
	check(g.player.strawlmet_owned and g.player.armor == Data.ArmorKind.STRAWLET, "respawn keeps Strawlmet owned and equipped")
	check(g.player.fist_equipped and near(g.weapon_range_level(), 4.0, 0.001), "respawn keeps the Gum Fist range effect")


func test_weapon_damage_split_and_range() -> void:
	# Worn Blade deals physical only; Emberbrand splits 50/50 physical/magical.
	var gw = fresh_run()
	var base_split: Dictionary = gw.weapon_damage_split()
	check(near(float(base_split["physical"]), 1.0, 0.001) and near(float(base_split["magical"]), 0.0, 0.001), "base sword damage is physical only")
	gw.player.sword_upgraded = true
	var up_split: Dictionary = gw.weapon_damage_split()
	check(near(float(up_split["physical"]), 1.0, 0.001) and near(float(up_split["magical"]), 1.0, 0.001), "Emberbrand deals 50/50 physical and magical damage")
	check(Data.equipment_desc(Data.EquipSlot.WEAPON, Data.WeaponKind.WORN_BLADE).find("PHYSICAL 1") >= 0, "Worn Blade description lists physical damage")
	check(Data.equipment_desc(Data.EquipSlot.WEAPON, Data.WeaponKind.EMBERBRAND).find("PHYS 1 + MAG 1") >= 0, "Emberbrand description lists its physical/magical split")
	# Range stat is 1/2 while the underlying hitbox size stays 34/38 pixels.
	check(gw.player.sword_upgraded and gw.weapon_range_level() == 2 and near(gw.weapon_range_px(), 38.0, 0.001), "upgraded sword displays Range 2 with unchanged 38px hitbox")
	check(near(gw.sword_hitbox().size.x, 38.0, 0.001), "upgraded sword hitbox width is unchanged")
	gw.player.sword_upgraded = false
	check(gw.weapon_range_level() == 1 and near(gw.weapon_range_px(), 34.0, 0.001), "base sword displays Range 1 with unchanged 34px hitbox")
	check(near(gw.sword_hitbox().size.x, 34.0, 0.001), "base sword hitbox width is unchanged")
	check(Data.equipment_desc(Data.EquipSlot.WEAPON, Data.WeaponKind.WORN_BLADE).find("RANGE 1") >= 0, "Worn Blade description lists Range 1")
	check(Data.equipment_desc(Data.EquipSlot.WEAPON, Data.WeaponKind.EMBERBRAND).find("RANGE 2") >= 0, "Emberbrand description lists Range 2")
	check(Data.equipment_desc(Data.EquipSlot.WEAPON, Data.WeaponKind.WORN_BLADE).find("REACH") < 0 and Data.equipment_desc(Data.EquipSlot.WEAPON, Data.WeaponKind.EMBERBRAND).find("REACH") < 0, "weapon descriptions no longer use the word Reach")
	# Verify real sword hits report the split components on enemies.
	var gh = fresh_run(true)
	filter_enemies(gh, func(e): return e.kind == GS.EnemyKind.HUSK and e.home.x < 400.0)
	place_at(gh, 172, 480, 1)
	if not gh.enemies.is_empty():
		gh.enemies[0].pos = Vector2(198, 480)
		gh.enemies[0].patrol_min_x = 150.0
		gh.enemies[0].patrol_max_x = 250.0
		gh.enemies[0].state = GS.EnemyState.PATROL
		gh.enemies[0].cooldown = 5.0
	sim_game(gh, 1, [], ["attack"])
	sim_game(gh, 15)
	check(not gh.enemies.is_empty() and near(gh.enemies[0].last_physical_damage, 1.0, 0.001) and near(gh.enemies[0].last_magical_damage, 0.0, 0.001), "base sword hit applies only physical damage")
	var gh2 = fresh_run(true)
	filter_enemies(gh2, func(e): return e.kind == GS.EnemyKind.HUSK and e.home.x < 400.0)
	place_at(gh2, 172, 480, 1)
	gh2.player.sword_upgraded = true
	if not gh2.enemies.is_empty():
		gh2.enemies[0].pos = Vector2(198, 480)
		gh2.enemies[0].patrol_min_x = 150.0
		gh2.enemies[0].patrol_max_x = 250.0
		gh2.enemies[0].state = GS.EnemyState.PATROL
		gh2.enemies[0].cooldown = 5.0
	sim_game(gh2, 1, [], ["attack"])
	sim_game(gh2, 15)
	check(not gh2.enemies.is_empty() and near(gh2.enemies[0].last_physical_damage, 1.0, 0.001) and near(gh2.enemies[0].last_magical_damage, 1.0, 0.001), "Emberbrand hit applies 1 physical + 1 magical damage")


func test_weapon_attack_speed() -> void:
	# Every weapon defines an attack speed value; faster weapons shorten their
	# swing animation, active hit window and recovery cooldown.
	check(Data.WEAPON_ATTACK_SPEED.size() == Data.WeaponKind.size(), "every weapon has an attack speed value")
	check(Data.weapon_attack_speed(Data.WeaponKind.WORN_BLADE) > 0.0 and Data.weapon_attack_speed(Data.WeaponKind.EMBERBRAND) > 0.0, "all weapon attack speed values are positive")
	check(near(Data.weapon_attack_speed(Data.WeaponKind.WORN_BLADE), 0.7, 0.001), "Worn Blade attack speed is 0.7")
	check(near(Data.weapon_attack_speed(Data.WeaponKind.EMBERBRAND), 1.0, 0.001), "Emberbrand attack speed is 1.0")
	check(Data.equipment_desc(Data.EquipSlot.WEAPON, Data.WeaponKind.WORN_BLADE).find("ATTACK SPEED 0.7") >= 0, "Worn Blade description lists its attack speed")
	check(Data.equipment_desc(Data.EquipSlot.WEAPON, Data.WeaponKind.EMBERBRAND).find("ATTACK SPEED 1.0") >= 0, "Emberbrand description lists its attack speed")
	var gw = fresh_run()
	place_at(gw, 200, 480, 1)
	check(near(gw.weapon_attack_speed(), 0.7, 0.001), "Worn Blade uses its attack speed value")
	gw.step(mk_input([], ["attack"]), 1.0 / 60.0)
	check(near(gw.player.attack_duration, Data.ATTACK_BASE_DURATION / 0.7, 0.001), "Worn Blade attack duration scales with attack speed")
	check(near(gw.player.attack_cooldown, Data.ATTACK_BASE_COOLDOWN / 0.7, 0.001), "Worn Blade attack cooldown scales with attack speed")
	var worn_frames := 0
	while gw.player.attack_timer > 0.0 and worn_frames < 120:
		gw.step(GS.InputState.new(), 1.0 / 60.0)
		worn_frames += 1
	var ge = fresh_run()
	place_at(ge, 200, 480, 1)
	ge.player.sword_upgraded = true
	check(near(ge.weapon_attack_speed(), 1.0, 0.001), "Emberbrand uses its attack speed value")
	ge.step(mk_input([], ["attack"]), 1.0 / 60.0)
	check(near(ge.player.attack_duration, Data.ATTACK_BASE_DURATION, 0.001), "Emberbrand uses the base attack duration")
	check(near(ge.player.attack_cooldown, Data.ATTACK_BASE_COOLDOWN, 0.001), "Emberbrand uses the base attack cooldown")
	var ember_frames := 0
	while ge.player.attack_timer > 0.0 and ember_frames < 120:
		ge.step(GS.InputState.new(), 1.0 / 60.0)
		ember_frames += 1
	check(ember_frames < worn_frames, "Emberbrand finishes its attack animation faster", "%d vs %d" % [ember_frames, worn_frames])


func test_no_shield_equipment() -> void:
	var g = fresh_run()
	place_at(g, 200, 480, 1)
	check(g.equipment_options(Data.EquipSlot.SHIELD).has(Data.ShieldKind.NO_SHIELD), "NO SHIELD is always available in the shield options")
	check(Data.equipment_name(Data.EquipSlot.SHIELD, Data.ShieldKind.NO_SHIELD) == "NO SHIELD", "NO SHIELD option has a name")
	check(Data.equipment_desc(Data.EquipSlot.SHIELD, Data.ShieldKind.NO_SHIELD).find("NO SHIELD") >= 0, "NO SHIELD description lists the option")
	var no_shield_stats: Array = Data.equipment_stats(Data.EquipSlot.SHIELD, Data.ShieldKind.NO_SHIELD)
	var no_shield_stats_ok := true
	for row in no_shield_stats:
		if str(row[0]) == "ATTACK SPEED":
			no_shield_stats_ok = false
	check(no_shield_stats_ok and Data.equipment_desc(Data.EquipSlot.SHIELD, Data.ShieldKind.NO_SHIELD).find("ATTACK SPEED") < 0, "NO SHIELD attack speed boost is not listed in its stats")
	check(Data.equipment_ability(Data.EquipSlot.SHIELD, Data.ShieldKind.NO_SHIELD).find("0.3 ATTACK SPEED") >= 0, "NO SHIELD attack speed boost is listed as its special ability")
	open_inventory_screen(g)
	g.step(press_only("menu_right_pressed"), 1.0 / 60.0)
	var click_no: GS.InputState = GS.InputState.new()
	click_no.pointer_pressed = true
	click_no.pointer_pos = Data.inventory_grid_rect(0).get_center()
	g.step(click_no, 1.0 / 60.0)
	check(g.inventory_slot == Data.EquipSlot.SHIELD and g.inventory_item == Data.ShieldKind.NO_SHIELD, "shield grid includes the NO SHIELD option")
	g.step(click_no, 1.0 / 60.0)
	check(not g.player.shield_equipped and g.equipped_shield_kind() == Data.ShieldKind.NO_SHIELD, "selecting NO SHIELD unequips the shield")
	check(near(g.weapon_attack_speed(), 1.0, 0.001), "NO SHIELD adds +0.3 attack speed to the Worn Blade")
	g.player.sword_upgraded = true
	check(near(g.weapon_attack_speed(), 1.3, 0.001), "NO SHIELD adds +0.3 attack speed to Emberbrand")
	g.player.sword_upgraded = false
	g.step(mk_input([], ["inventory"]), 1.0 / 60.0)
	place_at(g, 200, 480, 1)
	sim_game(g, 6, ["block"], ["block"])
	check(not g.player.blocking, "holding block with NO SHIELD does not raise a shield")
	g.projectiles.append(test_bolt(218, 470, -120))
	sim_game(g, 10, ["block"])
	check(near(g.player.hp, g.player.max_hp - 1.0, 0.001), "NO SHIELD cannot block a frontal bolt")
	var gb = fresh_run()
	gb.player.shield_equipped = false
	place_at(gb, 200, 480, 1)
	gb.step(mk_input([], ["attack"]), 1.0 / 60.0)
	check(near(gb.player.attack_duration, Data.ATTACK_BASE_DURATION / 1.0, 0.001), "NO SHIELD attack duration includes the +0.3 buff")
	check(near(gb.player.attack_cooldown, Data.ATTACK_BASE_COOLDOWN / 1.0, 0.001), "NO SHIELD attack cooldown includes the +0.3 buff")
	var gw = fresh_run()
	gw.player.shield_equipped = false
	place_at(gw, 998, 480, 1)
	sim_game(gw, 20, ["block"], ["block"])
	check(gw.map.raw_tile(63, 28) == Data.Tile.WARD and not gw.player.blocking, "NO SHIELD cannot shatter a hex ward")
	# Aegis Core stays owned and can be re-equipped from the grid.
	var gu = fresh_run()
	gu.player.aegis_owned = true
	gu.player.shield_upgraded = true
	place_at(gu, 200, 480, 1)
	open_inventory_screen(gu)
	gu.step(press_only("menu_right_pressed"), 1.0 / 60.0)
	var click_off: GS.InputState = GS.InputState.new()
	click_off.pointer_pressed = true
	click_off.pointer_pos = Data.inventory_grid_rect(0).get_center()
	gu.step(click_off, 1.0 / 60.0)
	check(gu.inventory_item == Data.ShieldKind.NO_SHIELD and gu.player.shield_equipped, "clicking NO SHIELD previews it without unequipping the Aegis Core")
	gu.step(click_off, 1.0 / 60.0)
	check(not gu.player.shield_equipped and gu.player.aegis_owned and gu.equipped_shield_kind() == Data.ShieldKind.NO_SHIELD, "NO SHIELD keeps the Aegis Core owned")
	var click_aegis: GS.InputState = GS.InputState.new()
	click_aegis.pointer_pressed = true
	click_aegis.pointer_pos = Data.inventory_grid_rect(2).get_center()
	gu.step(click_aegis, 1.0 / 60.0)
	check(gu.inventory_item == Data.ShieldKind.AEGIS_CORE and gu.equipped_shield_kind() == Data.ShieldKind.NO_SHIELD, "clicking the Aegis Core square previews it")
	gu.step(click_aegis, 1.0 / 60.0)
	check(gu.player.shield_equipped and gu.player.shield_upgraded and gu.equipped_shield_kind() == Data.ShieldKind.AEGIS_CORE, "Aegis Core can be re-equipped after choosing NO SHIELD")
	check(near(gu.weapon_attack_speed(), 0.7, 0.001), "re-equipping a shield removes the NO SHIELD attack speed buff")
	# Picking up the Aegis Core equips it even when no shield is carried.
	var gp = fresh_run()
	gp.player.shield_equipped = false
	gp.collect_item(Data.ItemKind.SHIELD, gp.player.center())
	check(gp.player.shield_equipped and gp.player.shield_upgraded and gp.player.aegis_owned, "Aegis Core pickup equips a shield when none is equipped")
	# The NO SHIELD selection survives respawning.
	var gr = fresh_run()
	gr.player.aegis_owned = true
	gr._equip_item(Data.EquipSlot.SHIELD, Data.ShieldKind.NO_SHIELD)
	gr.perform_respawn(true)
	check(not gr.player.shield_equipped and gr.player.aegis_owned and gr.equipped_shield_kind() == Data.ShieldKind.NO_SHIELD, "respawn keeps NO SHIELD selected")


func test_no_armor_equipment() -> void:
	var g = fresh_run()
	place_at(g, 200, 480, 1)
	check(g.equipment_options(Data.EquipSlot.ARMOR).has(Data.ArmorKind.NO_ARMOR), "NO ARMOR is always available in the armor options")
	check(Data.equipment_name(Data.EquipSlot.ARMOR, Data.ArmorKind.NO_ARMOR) == "NO ARMOR", "NO ARMOR option has a name")
	var no_armor_desc: String = Data.equipment_desc(Data.EquipSlot.ARMOR, Data.ArmorKind.NO_ARMOR)
	check(no_armor_desc.find("NO ARMOR") >= 0, "NO ARMOR description lists the option")
	check(no_armor_desc.find("PROTECTION: NONE") >= 0, "NO ARMOR description lists NONE protection")
	check(no_armor_desc.find("ATTACK SPEED") < 0 and no_armor_desc.find("MOVE") < 0 and no_armor_desc.find("JUMP") < 0, "NO ARMOR boosts are not listed as regular stats")
	var no_armor_stats: Array = Data.equipment_stats(Data.EquipSlot.ARMOR, Data.ArmorKind.NO_ARMOR)
	var no_armor_stats_ok := true
	for row in no_armor_stats:
		if str(row[0]) == "ATTACK SPEED" or str(row[0]) == "MOVE / JUMP":
			no_armor_stats_ok = false
	check(no_armor_stats_ok, "NO ARMOR attack speed and move/jump boosts are not stats")
	check(Data.equipment_ability_name(Data.EquipSlot.ARMOR, Data.ArmorKind.NO_ARMOR) == "LIGHTWEIGHT" and Data.equipment_ability(Data.EquipSlot.ARMOR, Data.ArmorKind.NO_ARMOR) == "ADDS 0.5 ATTACK SPEED AND IMPROVES MOVEMENT.", "NO ARMOR special ability is its attack speed and move/jump boost")
	# Select NO ARMOR from the armor grid via pointer.
	open_inventory_screen(g)
	g.step(press_only("menu_right_pressed"), 1.0 / 60.0)
	g.step(press_only("menu_right_pressed"), 1.0 / 60.0)
	var click_no_armor: GS.InputState = GS.InputState.new()
	click_no_armor.pointer_pressed = true
	click_no_armor.pointer_pos = Data.inventory_grid_rect(0).get_center()
	g.step(click_no_armor, 1.0 / 60.0)
	check(g.inventory_item == Data.ArmorKind.NO_ARMOR and g.player.armor == Data.ArmorKind.GARB, "clicking NO ARMOR previews it without equipping")
	g.step(click_no_armor, 1.0 / 60.0)
	check(g.player.armor == Data.ArmorKind.NO_ARMOR and g.player.max_hp == 3, "selecting NO ARMOR unequips armor without changing hearts")
	check(near(g.weapon_attack_speed(), 1.2, 0.001), "NO ARMOR adds +0.5 attack speed to the Worn Blade")
	g.player.sword_upgraded = true
	check(near(g.weapon_attack_speed(), 1.5, 0.001), "NO ARMOR adds +0.5 attack speed to Emberbrand")
	g.player.shield_equipped = false
	check(near(g.weapon_attack_speed(), 1.8, 0.001), "NO ARMOR and NO SHIELD attack speed bonuses stack")
	g.player.sword_upgraded = false
	g.player.shield_equipped = true
	# Attack timing and movement speed use the backend NO ARMOR bonuses.
	var ga = fresh_run()
	ga.player.armor = Data.ArmorKind.NO_ARMOR
	place_at(ga, 200, 480, 1)
	ga.step(mk_input([], ["attack"]), 1.0 / 60.0)
	check(near(ga.player.attack_duration, Data.ATTACK_BASE_DURATION / 1.2, 0.001), "NO ARMOR attack duration includes the +0.5 buff")
	check(near(ga.player.attack_cooldown, Data.ATTACK_BASE_COOLDOWN / 1.2, 0.001), "NO ARMOR attack cooldown includes the +0.5 buff")
	check(near(ga.player_move_speed(), GS.MOVE_SPEED * Data.NO_ARMOR_MOVE_SPEED_MULT, 0.001), "NO ARMOR increases the backend movement speed")
	check(near(ga.player_jump_speed(), GS.JUMP_SPEED * Data.NO_ARMOR_JUMP_SPEED_MULT, 0.001), "NO ARMOR increases the backend jump speed")
	var gm = fresh_run()
	place_at(gm, 180, 480, 1)
	sim_game(gm, 20, ["right"])
	var gn = fresh_run()
	gn.player.armor = Data.ArmorKind.NO_ARMOR
	place_at(gn, 180, 480, 1)
	sim_game(gn, 20, ["right"])
	check(gn.player.vel.x > gm.player.vel.x + 10.0, "NO ARMOR moves faster on the ground", "%f vs %f" % [gn.player.vel.x, gm.player.vel.x])
	var armored_jump = fresh_run()
	var armored_air: Dictionary = jump_test(armored_jump, 180, 480, 1)
	var no_armor_jump = fresh_run()
	no_armor_jump.player.armor = Data.ArmorKind.NO_ARMOR
	var no_armor_air: Dictionary = jump_test(no_armor_jump, 180, 480, 1)
	check(float(no_armor_air["peak"]) < float(armored_air["peak"]) - 5.0, "NO ARMOR jumps higher", "%f vs %f" % [no_armor_air["peak"], armored_air["peak"]])
	check(no_armor_air["x"] > armored_air["x"] + 10.0, "NO ARMOR jumps farther", "%f vs %f" % [no_armor_air["x"], armored_air["x"]])
	# Re-equipping armor removes the NO ARMOR bonuses; respawn keeps NO ARMOR selected.
	ga._equip_armor(Data.ArmorKind.GARB)
	check(ga.player.armor == Data.ArmorKind.GARB and near(ga.weapon_attack_speed(), 0.7, 0.001), "re-equipping armor removes the NO ARMOR attack speed buff")
	check(near(ga.player_move_speed(), GS.MOVE_SPEED, 0.001) and near(ga.player_jump_speed(), GS.JUMP_SPEED, 0.001), "re-equipping armor removes the movement and jump bonuses")
	var gr = fresh_run()
	gr.player.mail_owned = true
	gr.player.plate_owned = true
	gr._equip_armor(Data.ArmorKind.NO_ARMOR)
	gr.perform_respawn(true)
	check(gr.player.armor == Data.ArmorKind.NO_ARMOR and gr.player.mail_owned and gr.player.plate_owned, "respawn keeps NO ARMOR selected and owned armor intact")
	check(gr.equipment_options(Data.EquipSlot.ARMOR).has(Data.ArmorKind.MAIL), "owned armor remains selectable after NO ARMOR")
	# NO PROTECTION has been removed from the armor options.
	var gnp = fresh_run()
	gnp.player.mail_owned = true
	gnp.player.plate_owned = true
	var armor_opts: Array = gnp.equipment_options(Data.EquipSlot.ARMOR)
	check(armor_opts == [Data.ArmorKind.NO_ARMOR, Data.ArmorKind.GARB, Data.ArmorKind.MAIL, Data.ArmorKind.PLATE], "No Armor is pinned first and armor options only include real armor")
	var no_no_protection := true
	for opt in armor_opts:
		if Data.equipment_name(Data.EquipSlot.ARMOR, int(opt)) == "NO PROTECTION":
			no_no_protection = false
	check(no_no_protection, "NO PROTECTION is no longer an armor option")
	var gna = fresh_run()
	gna.player.armor = Data.ArmorKind.NO_ARMOR
	place_at(gna, 200, 480, 1)
	gna.resolve_player_hit(Data.DamageKind.WEAK, 230.0, 470.0, false, false)
	check(near(gna.player.max_hp - gna.player.hp, 1.5, 0.001), "NO ARMOR takes 1.5 hearts from a weak hit")
	check(near(gr.player_jump_speed(), GS.JUMP_SPEED * Data.NO_ARMOR_JUMP_SPEED_MULT, 0.001), "NO ARMOR keeps its jump bonus")

func test_equipment_menu_and_stats_screen() -> void:
	var g = fresh_run()
	place_at(g, 200, 480, 1)
	sim_game(g, 1, [], ["inventory"])
	check(g.screen == Data.ScreenState.INVENTORY and g.inventory_page == Data.InventoryPage.INVENTORY, "Tab opens the Inventory page directly")
	check(Data.INVENTORY_MENU_OPTIONS == ["INVENTORY", "STATS"], "Tab interface offers Inventory and Stats navigation")
	check(g.inventory_menu_selection == 0 and g.inventory_menu_hover == -1, "inventory page starts on the Inventory nav tab")
	check(Data.inventory_page_rect(0).size.x > 0 and not Data.inventory_page_rect(0).intersects(Data.inventory_page_rect(1)), "primary nav tabs have separate hit areas")
	var xp: float = g.player.pos.x
	sim_game(g, 10, ["right"])
	check(near(g.player.pos.x, xp, 0.01), "gameplay is frozen while the inventory interface is open")
	var next_page: GS.InputState = GS.InputState.new()
	next_page.menu_page_next_pressed = true
	g.step(next_page, 1.0 / 60.0)
	check(g.screen == Data.ScreenState.INVENTORY and g.inventory_page == Data.InventoryPage.STATS, "keyboard/controller page switch opens the stats screen")
	g.step(mk_input([], ["inventory"]), 1.0 / 60.0)
	check(g.screen == Data.ScreenState.PLAYING, "Tab closes the stats screen")
	sim_game(g, 1, [], ["inventory"])
	g.step(mk_input([], ["escape"]), 1.0 / 60.0)
	check(g.screen == Data.ScreenState.PLAYING, "Esc closes the inventory screen")
	# Pointer navigation between Inventory and Stats.
	sim_game(g, 1, [], ["inventory"])
	var click_stats: GS.InputState = GS.InputState.new()
	click_stats.pointer_pressed = true
	click_stats.pointer_pos = Data.inventory_page_rect(1).get_center()
	g.step(click_stats, 1.0 / 60.0)
	check(g.inventory_page == Data.InventoryPage.STATS and g.inventory_menu_selection == 1, "clicking Stats switches to the stats screen")
	_hover_inventory_at(g, Data.inventory_stats_row_rect(2).get_center())
	check(g.inventory_stats_hover == 2, "hovering a stat row targets it for the effect tooltip")
	var click_stat: GS.InputState = GS.InputState.new()
	click_stat.pointer_pressed = true
	click_stat.pointer_pos = Data.inventory_stats_row_rect(3).get_center()
	g.step(click_stat, 1.0 / 60.0)
	check(g.inventory_stats_index == 3 and g.inventory_stats_hover == 3, "clicking or tapping a stat selects it for the effect tooltip")
	var click_inv: GS.InputState = GS.InputState.new()
	click_inv.pointer_pressed = true
	click_inv.pointer_pos = Data.inventory_page_rect(0).get_center()
	g.step(click_inv, 1.0 / 60.0)
	check(g.inventory_page == Data.InventoryPage.INVENTORY and g.inventory_menu_selection == 0, "clicking Inventory returns to the inventory screen")
	g.step(click_stats, 1.0 / 60.0)
	var click_close: GS.InputState = GS.InputState.new()
	click_close.pointer_pressed = true
	click_close.pointer_pos = Data.inventory_close_rect().get_center()
	g.step(click_close, 1.0 / 60.0)
	check(g.screen == Data.ScreenState.PLAYING, "CLOSE button closes the stats screen")
	# Arrow keys on the Stats page return to Inventory; page selection is preserved.
	sim_game(g, 1, [], ["inventory"])
	g.step(press_only("menu_right_pressed"), 1.0 / 60.0)
	check(g.inventory_slot == Data.EquipSlot.SHIELD, "category tabs still switch within Inventory")
	g.step(next_page, 1.0 / 60.0)
	check(g.inventory_page == Data.InventoryPage.STATS, "page switch reaches Stats from any category")
	g.step(press_only("menu_down_pressed"), 1.0 / 60.0)
	check(g.inventory_stats_index == 1, "keyboard/controller selection moves down through stats")
	g.step(press_only("menu_up_pressed"), 1.0 / 60.0)
	check(g.inventory_stats_index == 0, "keyboard/controller selection moves back up through stats")
	g.step(press_only("menu_up_pressed"), 1.0 / 60.0)
	check(g.inventory_stats_index == Data.Progression.STAT_COUNT - 1, "stat selection wraps at the top")
	g.step(press_only("menu_down_pressed"), 1.0 / 60.0)
	check(g.inventory_stats_index == 0, "stat selection wraps at the bottom")
	var prev_page: GS.InputState = GS.InputState.new()
	prev_page.menu_page_prev_pressed = true
	g.step(prev_page, 1.0 / 60.0)
	check(g.inventory_page == Data.InventoryPage.INVENTORY and g.inventory_slot == Data.EquipSlot.SHIELD, "returning from Stats preserves the selected category")
	g.step(press_only("menu_left_pressed"), 1.0 / 60.0)
	check(g.inventory_slot == Data.EquipSlot.WEAPON and g.inventory_item == Data.WeaponKind.WORN_BLADE, "left wraps from the shield tab to the weapon tab")
	check(g.equipment_current(Data.EquipSlot.WEAPON) == Data.WeaponKind.WORN_BLADE and g.equipment_current(Data.EquipSlot.SHIELD) == Data.ShieldKind.PLAIN_SHIELD and g.equipment_current(Data.EquipSlot.ARMOR) == Data.ArmorKind.GARB, "inventory reads the currently equipped weapon, shield and armor")
	g.player.mail_owned = true
	_click_inventory_at(g, Data.inventory_tab_rect(Data.EquipSlot.ARMOR).get_center())
	g.step(press_only("menu_down_pressed"), 1.0 / 60.0)
	check(g.inventory_item == Data.ArmorKind.MAIL, "armor tab selects the next owned square")
	_click_inventory_at(g, Data.inventory_tab_rect(Data.EquipSlot.ARMOR).get_center())
	check(g.inventory_item == Data.ArmorKind.GARB, "clicking the active tab snaps selection back to the equipped item")
	_hover_inventory_at(g, Data.inventory_tab_rect(Data.EquipSlot.SHIELD).get_center())
	check(g.inventory_hover_tab == Data.EquipSlot.SHIELD, "hovering a category tab highlights it")
	_hover_inventory_at(g, Data.inventory_close_rect().get_center())
	check(g.inventory_hover_close, "hovering Close highlights it")
	_click_inventory_at(g, Data.inventory_close_rect().get_center())
	check(g.screen == Data.ScreenState.PLAYING, "clicking Close leaves the inventory")
	# Every item in the expanded catalog has non-empty detail data.
	var gd = fresh_run()
	gd.player.emberbrand_owned = true
	gd.player.aegis_owned = true
	gd.player.mail_owned = true
	gd.player.plate_owned = true
	var all_detail := true
	for tab in range(Data.EQUIP_SLOT_COUNT):
		for item in gd.equipment_options(tab):
			if Data.equipment_stats(tab, int(item)).is_empty() or Data.equipment_accent(tab, int(item)) == Color.WHITE:
				all_detail = false
	check(all_detail, "all owned gear defines stats and an accent colour")
	check(Data.equipment_short_description(Data.EquipSlot.WEAPON, Data.WeaponKind.WORN_BLADE) == "Good old sword. Not the best, not the worst.", "Worn Blade has its short inventory description")
	check(Data.equipment_short_description(Data.EquipSlot.WEAPON, Data.WeaponKind.EMBERBRAND) == "It's lit.", "Emberbrand has its short inventory description")
	check(Data.equipment_short_description(Data.EquipSlot.WEAPON, Data.WeaponKind.FIST) == "Original weapon of mankind.", "Fist has its short inventory description")
	check(Data.equipment_short_description(Data.EquipSlot.SHIELD, Data.ShieldKind.PLAIN_SHIELD) == "Good old shield. Not the best, not the worst.", "Plain Shield has its short inventory description")
	check(Data.equipment_short_description(Data.EquipSlot.SHIELD, Data.ShieldKind.AEGIS_CORE) == "Ensure that whatever goes around comes around.", "Aegis Core has its short inventory description")
	check(Data.equipment_short_description(Data.EquipSlot.ARMOR, Data.ArmorKind.GARB) == "Good old armor. Not the best, not the worst.", "Leather Set has its short inventory description")
	check(Data.equipment_short_description(Data.EquipSlot.ARMOR, Data.ArmorKind.MAIL) == "Armor worn by Tony Spark also known as Fe-Male.", "Iron Mail has its short inventory description")
	check(Data.equipment_short_description(Data.EquipSlot.ARMOR, Data.ArmorKind.PLATE) == "Powerful armor forged in ancient times.", "Ember Plate has its short inventory description")
	# Description box toggles on click/tap under the previewed item.
	var gdesc = fresh_run()
	place_at(gdesc, 200, 480)
	open_inventory_screen(gdesc)
	check(not gdesc.inventory_description_open, "inventory description box starts closed")
	_click_inventory_at(gdesc, Data.inventory_description_toggle_rect().get_center())
	check(gdesc.inventory_description_open and gdesc.inventory_hover_description, "clicking the box under the item opens its description box")
	_click_inventory_at(gdesc, Data.inventory_description_box_rect().get_center())
	check(not gdesc.inventory_description_open, "clicking the description box closes it again")
	check(Data.equipment_short_description(Data.EquipSlot.SHIELD, Data.ShieldKind.NO_SHIELD) == "" and Data.equipment_short_description(Data.EquipSlot.ARMOR, Data.ArmorKind.NO_ARMOR) == "", "NO SHIELD and NO ARMOR have no short descriptions")


func test_character_progression() -> void:
	var P = Data.Progression
	var Stat = P.Stat
	var g = fresh_run()
	place_at(g, 200, 480)
	check(g.player.max_hp == 3.0 and g.player.hp == 3.0, "new characters start with 3 maximum hearts")
	check(g.player.stamina_max == 50.0 and g.player.stamina == 50.0 and g.player.max_stamina == 50.0, "new characters start with 50 maximum stamina from Vigor")
	check(g.player.progression == g.progression and g.progression == g.character_progression, "game state exposes the player's centralized progression")
	var expected_ranges := [
		[Stat.HEALTH, 3.0, 8.0, 0.5, 10],
		[Stat.VIGOR, 50.0, 100.0, 5.0, 10],
		[Stat.PHYSICAL_STRENGTH, 0.0, 10.0, 1.0, 10],
		[Stat.MAGICAL_ATTUNEMENT, 0.0, 10.0, 1.0, 10],
		[Stat.ASHEN_KINSHIP, 3.0, 13.0, 1.0, 10],
		[Stat.AGILITY, 0.0, 10.0, 1.0, 10],
	]
	var ranges_ok := true
	for row in expected_ranges:
		var stat_id: int = int(row[0])
		if not is_equal_approx(P.stat_base_value(stat_id), float(row[1])) \
			or not is_equal_approx(P.stat_max_value(stat_id), float(row[2])) \
			or not is_equal_approx(P.stat_increment(stat_id), float(row[3])) \
			or P.stat_max_upgrade_level(stat_id) != int(row[4]):
			ranges_ok = false
	check(ranges_ok, "all six progression stats match their base, max, increment and 10-upgrade ranges")
	var health_stat = g.progression.get_stat(Stat.HEALTH)
	check(health_stat.base_value == 3.0 and health_stat.upgrade_level == 0 and health_stat.max_upgrade_level == 10, "each stat tracks base value, current upgrade level and maximum upgrade level")
	var effects_ok := true
	for stat_id in range(P.STAT_COUNT):
		if P.stat_effect(stat_id) == "":
			effects_ok = false
	check(effects_ok, "every stat defines an effect description for the Stats tooltip")

	# Health: +0.5 heart per level, 3 -> 8 hearts over 10 upgrades.
	g.upgrade_stat(Stat.HEALTH, 1)
	check(near(g.player.max_hp, 3.5, 0.001) and near(g.player.hp, 3.5, 0.001), "a health upgrade raises maximum health by half a heart")
	g.upgrade_stat(Stat.HEALTH, 9)
	check(near(g.player.max_hp, 8.0, 0.001) and near(g.player.hp, 8.0, 0.001), "ten health upgrades reach 8 maximum hearts")
	check(not g.upgrade_stat(Stat.HEALTH, 1) and near(g.player.max_hp, 8.0, 0.001), "health upgrades stop at the 8-heart cap")
	g.player.hp = 4.0
	var damage_before: float = g.player.hp
	g.resolve_player_hit(Data.DamageKind.WEAK, 230.0, 470.0, false, false, false, 0.5)
	check(near(damage_before - g.player.hp, 0.5, 0.001), "fractional maximum health still supports half-heart damage")

	# Vigor: stamina capacity 50 -> 100 in +5 steps.
	var gv = fresh_run()
	place_at(gv, 200, 480)
	gv.upgrade_stat(Stat.VIGOR, 2)
	check(near(gv.player.stamina_max, 60.0, 0.001) and near(gv.player.stamina, 60.0, 0.001), "Vigor upgrades raise stamina capacity by 5 per level")
	gv.upgrade_stat(Stat.VIGOR, 8)
	check(near(gv.player.stamina_max, 100.0, 0.001) and near(gv.player.stamina, 100.0, 0.001), "ten Vigor upgrades reach 100 stamina capacity")
	check(not gv.upgrade_stat(Stat.VIGOR, 1) and near(gv.player.stamina_max, 100.0, 0.001), "Vigor upgrades stop at the 100 cap")
	var gregen = fresh_run()
	place_at(gregen, 200, 480)
	gregen.player.stamina = 45.0
	sim_game(gregen, 60)
	check(near(gregen.player.stamina, 50.0, 0.001), "stamina regeneration clamps to the current Vigor capacity")
	gregen.upgrade_stat(Stat.VIGOR, 1)
	gregen.player.stamina = 52.0
	sim_game(gregen, 60)
	check(near(gregen.player.stamina, 55.0, 0.001), "stamina regeneration follows increased Vigor capacity")
	check(near(gregen.player.stamina_fraction(), 1.0, 0.001), "stamina HUD fraction uses the current Vigor maximum")

	# Non-resource stats.
	var gs = fresh_run()
	var StatInitial := [Stat.PHYSICAL_STRENGTH, Stat.MAGICAL_ATTUNEMENT, Stat.ASHEN_KINSHIP, Stat.AGILITY]
	var initial_values := [0.0, 0.0, 3.0, 0.0]
	var max_values := [10.0, 10.0, 13.0, 10.0]
	var other_ok := true
	for i in range(StatInitial.size()):
		var sid: int = int(StatInitial[i])
		if not is_equal_approx(gs.stat_value(sid), float(initial_values[i])):
			other_ok = false
		gs.upgrade_stat(sid, 10)
		if not is_equal_approx(gs.stat_value(sid), float(max_values[i])):
			other_ok = false
		if gs.upgrade_stat(sid, 1):
			other_ok = false
	check(other_ok, "strength, attunement, kinship and agility upgrade across 10 levels to their caps")

	# Run statistics stay separate from character progression.
	var grun = fresh_run()
	place_at(grun, 200, 480)
	grun.stats.kills = 4
	grun.stats.deaths = 2
	grun.stats.time = 123.5
	grun.upgrade_stat(Stat.HEALTH, 3)
	grun.upgrade_stat(Stat.VIGOR, 4)
	check(grun.stats.kills == 4 and grun.stats.deaths == 2 and near(grun.stats.time, 123.5, 0.001), "progression changes do not alter run statistics")
	check(grun.stats.kills == 4 and not grun.stats.has_method("upgrade_stat"), "run statistics remain separate from progression")

	# Progression survives respawning and resets on a new run.
	var gr = fresh_run()
	place_at(gr, 200, 480)
	gr.upgrade_stat(Stat.HEALTH, 4)
	gr.upgrade_stat(Stat.VIGOR, 4)
	gr.upgrade_stat(Stat.PHYSICAL_STRENGTH, 3)
	gr.player.hp = 1.0
	gr.perform_respawn(true)
	check(near(gr.player.max_hp, 5.0, 0.001) and near(gr.player.hp, 5.0, 0.001), "respawn preserves health upgrades and heals to maximum")
	check(near(gr.player.stamina_max, 70.0, 0.001) and near(gr.player.stamina, 70.0, 0.001), "respawn preserves Vigor upgrades and refills stamina")
	check(gr.stat_level(Stat.HEALTH) == 4 and gr.stat_level(Stat.VIGOR) == 4 and gr.stat_level(Stat.PHYSICAL_STRENGTH) == 3, "respawn preserves all progression levels")
	gr.start_new_run()
	check(near(gr.player.max_hp, 3.0, 0.001) and near(gr.player.stamina_max, 50.0, 0.001), "a new game resets base health and Vigor")
	check(gr.stat_level(Stat.HEALTH) == 0 and gr.stat_level(Stat.VIGOR) == 0 and gr.stat_level(Stat.PHYSICAL_STRENGTH) == 0, "a new game resets progression levels")
	check(gr.player.max_hp == 3.0 and gr.player.stamina_max == 50.0 and gr.player.progression.get_stat(Stat.AGILITY).upgrade_level == 0, "a new game starts with fresh progression state")


func test_progression_gameplay_effects() -> void:
	var P = Data.Progression
	var Stat = P.Stat
	# Starting stats reproduce the original gameplay baseline.
	var g0 = fresh_run()
	place_at(g0, 200, 480)
	var base_split: Dictionary = g0.weapon_damage_split()
	check(near(float(base_split["physical"]), 1.0, 0.001) and near(float(base_split["magical"]), 0.0, 0.001), "starting progression preserves baseline weapon damage")
	check(near(g0.player_move_speed(), GS.MOVE_SPEED, 0.001), "starting Agility preserves baseline movement speed")
	check(near(g0.player_dodge_cooldown(), GS.PLAYER_DODGE_COOLDOWN, 0.001), "starting Agility preserves baseline dodge cooldown")
	check(g0.max_motes() == GS.MAX_MOTES, "starting Ashen Kinship preserves the 3-mote carry cap")

	# Physical Strength: +5% physical weapon damage per point, max +50%.
	var gp = fresh_run()
	place_at(gp, 200, 480)
	gp.upgrade_stat(Stat.PHYSICAL_STRENGTH, 10)
	var sp: Dictionary = gp.weapon_damage_split()
	check(near(float(sp["physical"]), 1.5, 0.001) and near(float(sp["magical"]), 0.0, 0.001), "Physical Strength scales only physical weapon damage")
	gp.player.sword_upgraded = true
	sp = gp.weapon_damage_split()
	check(near(float(sp["physical"]), 1.5, 0.001) and near(float(sp["magical"]), 1.0, 0.001), "Physical Strength leaves Emberbrand magical damage unchanged")

	# Magical Attunement: +5% magical weapon damage per point, weapon only.
	var gm = fresh_run()
	gm.player.sword_upgraded = true
	gm.upgrade_stat(Stat.MAGICAL_ATTUNEMENT, 10)
	var sm: Dictionary = gm.weapon_damage_split()
	check(near(float(sm["physical"]), 1.0, 0.001) and near(float(sm["magical"]), 1.5, 0.001), "Magical Attunement scales only magical weapon damage")
	# Reflected bolts stay at their fixed 2 magical damage.
	var gref = fresh_run()
	gref.player.shield_upgraded = true
	place_at(gref, 200, 480, 1)
	gref.upgrade_stat(Stat.MAGICAL_ATTUNEMENT, 10)
	sim_game(gref, 6, ["block"], ["block"])
	gref.projectiles.append(test_bolt(218, 470, -120))
	sim_game(gref, 10, ["block"])
	check(not gref.projectiles.is_empty() and gref.projectiles[0].friendly and gref.projectiles[0].damage == 2, "Magical Attunement does not alter reflected bolt damage")

	# Fractional scaled weapon damage still combines and rounds once per hit.
	var gh = fresh_run(true)
	filter_enemies(gh, func(e): return e.kind == GS.EnemyKind.HUSK and e.home.x < 400.0)
	place_at(gh, 172, 480, 1)
	gh.player.sword_upgraded = true
	gh.upgrade_stat(Stat.PHYSICAL_STRENGTH, 10)
	if not gh.enemies.is_empty():
		gh.enemies[0].pos = Vector2(198, 480)
		gh.enemies[0].patrol_min_x = 150.0
		gh.enemies[0].patrol_max_x = 250.0
		gh.enemies[0].state = GS.EnemyState.PATROL
		gh.enemies[0].cooldown = 5.0
	sim_game(gh, 1, [], ["attack"])
	sim_game(gh, 15)
	check(not gh.enemies.is_empty() and near(gh.enemies[0].last_physical_damage, 1.5, 0.001) and near(gh.enemies[0].last_magical_damage, 1.0, 0.001), "scaled physical and magical weapon components stay separate on hit")

	# Agility: +2% movement speed and -2% dodge cooldown per point.
	var ga = fresh_run()
	place_at(ga, 200, 480)
	ga.upgrade_stat(Stat.AGILITY, 5)
	check(near(ga.player_move_speed(), GS.MOVE_SPEED * 1.10, 0.001), "Agility raises movement speed by 2% per point")
	check(near(ga.player_dodge_cooldown(), GS.PLAYER_DODGE_COOLDOWN * 0.90, 0.001), "Agility lowers dodge cooldown by 2% per point")
	ga.player.armor = Data.ArmorKind.NO_ARMOR
	check(near(ga.player_move_speed(), GS.MOVE_SPEED * Data.NO_ARMOR_MOVE_SPEED_MULT * 1.10, 0.001), "Agility stacks with the NO ARMOR movement bonus")
	ga.upgrade_stat(Stat.AGILITY, 5)
	check(near(ga.player_move_speed(), GS.MOVE_SPEED * Data.NO_ARMOR_MOVE_SPEED_MULT * 1.20, 0.001), "ten Agility upgrades reach +20% movement speed")
	ga.start_dodge(1)
	check(near(ga.player.dodge_cooldown, GS.PLAYER_DODGE_COOLDOWN * 0.80, 0.001), "dodge uses the Agility-adjusted cooldown")

	# Ashen Kinship: carry cap 3 -> 13; Ember Mote healing doubles at upgrade level 5.
	var gk = fresh_run()
	place_at(gk, 200, 480)
	gk.upgrade_stat(Stat.ASHEN_KINSHIP, 4)
	check(gk.max_motes() == 7, "Ashen Kinship upgrades raise Ember Mote carry capacity one per level")
	gk.upgrade_stat(Stat.ASHEN_KINSHIP, 1)
	check(gk.max_motes() == 8, "Ashen Kinship value 8 provides 8 mote slots at upgrade level 5")
	gk.stats.motes = 7
	gk.collect_item(Data.ItemKind.MOTE, gk.player.center())
	check(gk.stats.motes == 8, "collecting an Ember Mote can fill the expanded carry capacity")
	gk.stats.motes = 1
	gk.upgrade_stat(Stat.HEALTH, 10)
	gk.player.hp = 4.0
	gk.use_ember_mote()
	check(near(gk.player.hp, 6.0, 0.001), "Ember Mote healing doubles to two hearts at Kinship upgrade level 5")
	var gk2 = fresh_run()
	place_at(gk2, 200, 480)
	gk2.upgrade_stat(Stat.ASHEN_KINSHIP, 4)
	gk2.upgrade_stat(Stat.HEALTH, 10)
	gk2.stats.motes = 1
	gk2.player.hp = 4.0
	gk2.use_ember_mote()
	check(near(gk2.player.hp, 5.0, 0.001), "Ember Mote healing stays at one heart before Kinship upgrade level 5")
	gk2.upgrade_stat(Stat.ASHEN_KINSHIP, 6)
	check(gk2.max_motes() == 13, "ten Ashen Kinship upgrades reach the 13-mote cap")


func test_stamina_system() -> void:
	# Starting stamina.
	var g0 = fresh_run()
	place_at(g0, 200, 480)
	check(g0.player.stamina == 50.0 and g0.player.stamina_max == 50.0, "stamina starts at 50 from base Vigor")
	# Attack cost.
	var ga = fresh_run()
	place_at(ga, 200, 480)
	sim_game(ga, 1, [], ["attack"])
	check(ga.player.attack_timer > 0.0 and near(ga.player.stamina, 40.0, 0.001), "starting an attack consumes 10 stamina")
	var gai = fresh_run()
	place_at(gai, 200, 480)
	gai.player.stamina = 5.0
	sim_game(gai, 1, [], ["attack"])
	check(gai.player.attack_timer <= 0.0 and gai.player.stamina < 10.0, "attacks are blocked below 10 stamina")
	# Dodge cost.
	var gd = fresh_run()
	place_at(gd, 200, 480)
	sim_game(gd, 1, [], ["dodge"])
	check(gd.player.dodge_timer > 0.0 and near(gd.player.stamina, 40.0, 0.001), "starting a dodge consumes 10 stamina")
	var gdi = fresh_run()
	place_at(gdi, 200, 480)
	gdi.player.stamina = 5.0
	sim_game(gdi, 1, [], ["dodge"])
	check(gdi.player.dodge_timer <= 0.0 and gdi.player.stamina < 10.0, "dodges are blocked below 10 stamina")
	# Block cost by damage tier: 10/20/30/40, no Aegis discount.
	var gb = fresh_run()
	place_at(gb, 200, 480, 1)
	var tier_cases := [
		[Data.DamageKind.WEAK, 10.0],
		[Data.DamageKind.MEDIUM, 20.0],
		[Data.DamageKind.STRONG, 30.0],
		[Data.DamageKind.BOSS, 40.0],
	]
	var tiers_ok := true
	for row in tier_cases:
		gb.player.blocking = true
		gb.player.stamina = gb.player.stamina_max
		gb.player.stamina_broken = 0.0
		var before: float = gb.player.stamina
		var outcome: int = gb.resolve_player_hit(int(row[0]), gb.player.pos.x + 20.0, gb.player.pos.y - 10.0, true, int(row[0]) == Data.DamageKind.BOSS)
		if outcome != GS.HitOutcome.BLOCKED or not near(before - gb.player.stamina, float(row[1]), 0.001):
			tiers_ok = false
	check(tiers_ok, "blocking costs 10 stamina for weak damage and +10 per higher damage tier")
	gb.player.blocking = true
	gb.player.stamina = gb.player.stamina_max
	gb.player.stamina_broken = 0.0
	gb.player.equipped_shield = Data.ShieldKind.AEGIS_CORE
	var before_aegis: float = gb.player.stamina
	gb.resolve_player_hit(Data.DamageKind.BOSS, gb.player.pos.x + 20.0, gb.player.pos.y - 10.0, true, true)
	check(near(before_aegis - gb.player.stamina, 32.0, 0.001), "Aegis Core applies its -20% block cost to the BOSS tier")
	check(near(gb.player.stamina_regen_delay, 0.7, 0.001), "blocking applies the existing stamina regen delay")
	gb.player.equipped_shield = Data.ShieldKind.PLAIN_SHIELD
	check(near(gb.block_stamina_cost(Data.DamageKind.WEAK), 10.0, 0.001), "block cost base remains 10")
	gb.player.equipped_shield = Data.ShieldKind.AEGIS_CORE
	check(near(gb.block_stamina_cost(Data.DamageKind.WEAK), 8.0, 0.001), "shield block cost percentage scales final stamina cost")
	# Empty stamina block breaks and recovers via the existing break flow.
	var gbreak = fresh_run()
	place_at(gbreak, 200, 480, 1)
	gbreak.player.blocking = true
	gbreak.player.stamina = 10.0
	var hp_before: float = gbreak.player.hp
	gbreak.resolve_player_hit(Data.DamageKind.BOSS, gbreak.player.pos.x + 20.0, gbreak.player.pos.y - 10.0, true, true)
	check(gbreak.player.hp == hp_before and gbreak.player.stamina <= 0.0 and gbreak.player.stamina_broken > 0.0 and not gbreak.player.blocking, "a blocked hit that empties stamina exhausts the player without health damage")


func test_spark_item_and_level_up() -> void:
	var P = Data.Progression
	var Stat = P.Stat
	var g = fresh_run()
	place_at(g, 200, 480)
	check(g._item_kind_from_def("SPARK") == Data.ItemKind.SPARK, "SPARK is a recognized item kind")
	check(g.spark_count() == 0 and g.player.progression.sparks == 0, "new characters start with zero Sparks")
	g.collect_item(Data.ItemKind.SPARK, g.player.center())
	check(g.spark_count() == 1, "collecting a SPARK item adds one Spark to the progression wallet")
	check(g.spend_spark(Stat.HEALTH) and g.spark_count() == 0 and g.stat_level(Stat.HEALTH) == 1 and near(g.player.max_hp, 3.5, 0.001), "one Spark buys one stat upgrade level")
	check(not g.spend_spark(Stat.HEALTH) and g.spark_count() == 0 and g.stat_level(Stat.HEALTH) == 1, "spending requires an available Spark")
	g.add_sparks(2)
	check(g.spend_spark(Stat.VIGOR) and g.spark_count() == 1 and g.stat_level(Stat.VIGOR) == 1 and near(g.player.stamina_max, 55.0, 0.001), "Sparks can be spent on any chosen stat")
	g.upgrade_stat(Stat.AGILITY, 10)
	check(not g.spend_spark(Stat.AGILITY) and g.spark_count() == 1, "maxed stats do not consume Sparks")
	g.perform_respawn(true)
	check(g.spark_count() == 1 and g.stat_level(Stat.HEALTH) == 1 and g.stat_level(Stat.VIGOR) == 1, "respawn preserves Sparks and purchased stat levels")
	g.start_new_run()
	check(g.spark_count() == 0 and g.stat_level(Stat.HEALTH) == 0 and g.stat_level(Stat.VIGOR) == 0, "a new game resets Sparks and purchased progression")
	# Stats-page confirm spends one Spark on the selected stat.
	var gui = fresh_run()
	place_at(gui, 200, 480)
	open_inventory_screen(gui)
	var next_page: GS.InputState = GS.InputState.new()
	next_page.menu_page_next_pressed = true
	gui.step(next_page, 1.0 / 60.0)
	gui.add_sparks(1)
	check(gui.inventory_page == Data.InventoryPage.STATS and gui.inventory_stats_index == 0, "Stats page selects the first stat by default")
	gui.step(press_only("confirm_pressed"), 1.0 / 60.0)
	check(gui.spark_count() == 0 and gui.stat_level(Stat.HEALTH) == 1, "confirming on the Stats page spends one Spark on the selected stat")
	gui.add_sparks(1)
	var click_spend: GS.InputState = GS.InputState.new()
	click_spend.pointer_pressed = true
	click_spend.pointer_pos = Data.inventory_stats_spend_rect().get_center()
	gui.step(click_spend, 1.0 / 60.0)
	check(gui.spark_count() == 0 and gui.stat_level(Stat.HEALTH) == 2, "the Stats SPEND button spends one Spark on the selected stat")


func test_flames_currency() -> void:
	var g = fresh_run()
	place_at(g, 200, 480)
	check(g.flame_count() == 0 and g.player.progression.flames == 0, "new characters start with zero Flames")
	check(g.flame_reward_for_enemy(GS.EnemyKind.BAT) == 100, "BAT enemies award 100 Flames")
	check(g.flame_reward_for_enemy(GS.EnemyKind.HUSK) == 200, "HUSK enemies award 200 Flames")
	check(g.flame_reward_for_enemy(GS.EnemyKind.SENTINEL) == 300, "SENTINEL enemies award 300 Flames")
	# Killing an enemy awards its tier's Flames and starts the gain animation.
	var gh = fresh_run(true)
	filter_enemies(gh, func(e): return e.kind == GS.EnemyKind.HUSK and e.home.x < 400.0)
	gh.enemies[0].hp = 1
	gh.damage_enemy_split(0, 1.0, 0.0, 0.0)
	check(gh.flame_count() == 200, "killing an enemy adds its Flames reward")
	check(gh.flames_gain_anim_active and gh.flames_gain_anim_amount == 200 and gh.flames_gain_anim_end_total == 200, "gaining Flames starts the merged corner gain animation")
	# Boss has a separate fixed reward that is only granted once.
	var gb = fresh_run()
	gb.boss.active = true
	gb.boss.alive = true
	gb.debug_kill_boss()
	check(gb.flame_count() == 1500, "defeating the current boss awards 1500 Flames")
	gb.debug_kill_boss()
	check(gb.flame_count() == 1500, "the boss Flames reward is not granted twice")
	# Rapid gains merge into one animation, and all animation state clears after it finishes.
	var ga = fresh_run()
	place_at(ga, 200, 480)
	ga.add_flames(100)
	sim_game(ga, 10)
	ga.add_flames(200)
	check(ga.flames_gain_anim_active and ga.flames_gain_anim_amount == 300 and ga.flames_gain_anim_end_total == 300, "rapid Flames gains merge into one rolling counter")
	sim_game(ga, 60)
	check(ga.flame_count() == 300, "merged Flames remain in the currency total after the animation")
	check(not ga.flames_gain_anim_active and ga.flames_gain_anim_timer == 0.0 and ga.flames_gain_anim_amount == 0 and ga.flames_gain_anim_start_total == 0 and ga.flames_gain_anim_end_total == 0, "all Flames animation state clears after it finishes")
	# Persistence and reset.
	ga.perform_respawn(true)
	check(ga.flame_count() == 300, "respawn preserves Flames")
	ga.start_new_run()
	check(ga.flame_count() == 0 and not ga.flames_gain_anim_active, "a new game resets Flames and animation state")


func test_fist_weapon() -> void:
	var g = fresh_run()
	check(g.equipment_options(Data.EquipSlot.WEAPON).has(Data.WeaponKind.FIST), "Fist is always available in the weapon options")
	check(Data.equipment_name(Data.EquipSlot.WEAPON, Data.WeaponKind.FIST) == "FIST", "Fist has a name")
	var fist_desc: String = Data.equipment_desc(Data.EquipSlot.WEAPON, Data.WeaponKind.FIST)
	check(fist_desc.find("PHYSICAL 0.5") >= 0 and fist_desc.find("RANGE 0.5") >= 0, "Fist description lists its minimal stats")
	check(fist_desc.find("ATTACK SPEED 0.5") >= 0, "Fist description lists its slow attack speed")
	var fist_stats: Array = Data.equipment_stats(Data.EquipSlot.WEAPON, Data.WeaponKind.FIST)
	check(not fist_stats.is_empty(), "Fist defines inventory stats")
	check(fist_stats == [["PHYSICAL DAMAGE", "0.5"], ["MAGICAL DAMAGE", "0"], ["RANGE", "0.5"], ["ATTACK SPEED", "0.5"]], "Fist lists physical, magical, range and attack speed stats")
	var weapon_stat_rows_ok := true
	for weapon in [Data.WeaponKind.WORN_BLADE, Data.WeaponKind.EMBERBRAND, Data.WeaponKind.FIST]:
		var rows: Array = Data.equipment_stats(Data.EquipSlot.WEAPON, int(weapon))
		if rows.size() != 4 or str(rows[0][0]) != "PHYSICAL DAMAGE" or str(rows[1][0]) != "MAGICAL DAMAGE" or str(rows[2][0]) != "RANGE" or str(rows[3][0]) != "ATTACK SPEED":
			weapon_stat_rows_ok = false
	check(weapon_stat_rows_ok, "every weapon lists physical damage, magical damage, range and attack speed")
	check(Data.equipment_ability_name(Data.EquipSlot.WEAPON, Data.WeaponKind.FIST) == "" and Data.equipment_ability(Data.EquipSlot.WEAPON, Data.WeaponKind.FIST) == "", "Fist has no special ability")
	var g2 = fresh_run()
	place_at(g2, 200, 480, 1)
	g2._equip_item(Data.EquipSlot.WEAPON, Data.WeaponKind.FIST)
	check(g2.player.fist_equipped and not g2.player.sword_upgraded and g2.equipped_weapon_kind() == Data.WeaponKind.FIST, "equipping Fist makes it the active weapon")
	var split: Dictionary = g2.weapon_damage_split()
	check(near(float(split["physical"]), 0.5, 0.001) and near(float(split["magical"]), 0.0, 0.001), "Fist deals minimal 0.5 physical-only damage")
	check(near(g2.weapon_range_level(), 0.5, 0.001) and near(g2.weapon_range_px(), 17.0, 0.001), "Fist has minimal Range 0.5 with a short poke hitbox")
	check(near(g2.weapon_attack_speed(), 0.5, 0.001), "Fist uses its minimal 0.5 attack speed")
	g2.step(mk_input([], ["attack"]), 1.0 / 60.0)
	check(near(g2.player.attack_duration, Data.ATTACK_BASE_DURATION / 0.5, 0.001), "Fist attack duration scales with its attack speed")
	check(near(g2.player.attack_cooldown, Data.ATTACK_BASE_COOLDOWN / 0.5, 0.001), "Fist attack cooldown scales with its attack speed")
	check(near(g2.sword_hitbox().size.x, 17.0, 0.001), "Fist poke hitbox is shorter than the blade")
	g2.perform_respawn(true)
	check(g2.player.fist_equipped and g2.equipped_weapon_kind() == Data.WeaponKind.FIST, "respawn keeps Fist equipped")


func _run_transition(g, frames: int = 120) -> int:
	var n := 0
	while g.transition_active and n < frames:
		g.step(GS.InputState.new(), 1.0 / 60.0)
		n += 1
	return n


func _step_until_transition(g, held: Array = [], max_frames: int = 120):
	for i in range(max_frames):
		g.step(mk_input(held), 1.0 / 60.0)
		if g.transition_active:
			return true
	return false


func run_transition_tests() -> void:
	# Static room bounds hide adjacent rooms until the doorway is crossed.
	var gb = fresh_run()
	gb.auto_transitions = true
	place_at(gb, 560, 480, 1)
	for i in range(30):
		gb.step(mk_input(["right"]), 1.0 / 60.0)
	check(gb.current_room == Data.Room.GATEHOUSE and not gb.transition_active and gb.player.pos.x <= 575.0, "intact cracked wall keeps the next room closed and hidden")
	check(not RendererStatic.tile_visible_in_room(38, 30, Data.Room.GATEHOUSE), "gatehouse culls Ramparts tiles")
	check(RendererStatic.tile_visible_in_room(38, 30, Data.Room.RAMPARTS), "Ramparts renders its own tiles")
	check(Data.ROOM_CAMERA[Data.Room.GATEHOUSE].max_x + 480.0 == 608.0, "gatehouse camera edge aligns with the cracked-wall doorway")
	# Crossing gate 1 right: continuous walk, no teleport, eased camera pan.
	var g1 = fresh_run()
	g1.auto_transitions = true
	g1.upgrade_stat(Data.Progression.Stat.HEALTH, 2)
	g1.map.shatter_cracked(36, 28)
	place_at(g1, 560, 480, 1)
	g1.player.sword_upgraded = true
	g1.player.hp = 2.5
	var x_before: float = g1.player.pos.x
	var started: bool = _step_until_transition(g1, ["right"], 80)
	check(started and g1.transition_from_room == Data.Room.GATEHOUSE and g1.transition_to_room == Data.Room.RAMPARTS, "walking into the doorway starts the Gatehouse -> Ramparts transition")
	check(g1.transition_dir == Vector2i(1, 0), "gate 1 transition travels right")
	check(absf(g1.player.pos.x - x_before) < 80.0, "transition begins at the doorway without teleporting the player")
	var cam_start: float = g1.camera.x
	var prev_x: float = g1.player.pos.x
	var prev_cam: float = g1.camera.x
	var max_cam_step: float = 0.0
	var kept_control := true
	var frames_run := 0
	var max_player_step: float = 0.0
	while g1.transition_active and frames_run < 90:
		# Input stays live during the seamless handoff: holding right keeps
		# walking into the Ramparts while the camera/background blend absorbs it.
		g1.step(mk_input(["right"]), 1.0 / 60.0)
		frames_run += 1
		max_player_step = maxf(max_player_step, absf(g1.player.pos.x - prev_x))
		if g1.player.pos.x < prev_x - 0.001:
			kept_control = false
		max_cam_step = maxf(max_cam_step, absf(g1.camera.x - prev_cam))
		prev_x = g1.player.pos.x
		prev_cam = g1.camera.x
	check(not g1.transition_active and g1.current_room == Data.Room.RAMPARTS and g1.current_area == 1, "Gatehouse -> Ramparts transition finishes in the new room")
	check(kept_control, "player keeps full control during the room transition")
	check(max_player_step < 5.0, "player movement through the doorway stays continuous", str(max_player_step))
	check(g1.camera.x > cam_start + 100.0 and max_cam_step < 26.0, "camera pans smoothly from room to room without snapping", str(max_cam_step))
	check(g1.camera.x == Data.ROOM_CAMERA[Data.Room.RAMPARTS].min_x, "camera settles on the destination room bounds")
	check(near(g1.player.hp, 2.5, 0.001) and near(g1.player.max_hp, 4.0, 0.001) and g1.stat_level(Data.Progression.Stat.HEALTH) == 2 and g1.player.sword_upgraded, "character progression, health, upgrades and inventory are preserved across room transitions")
	check(g1.player.pos.x > 608.0 and g1.player.pos.x < 1040.0, "the knight emerges naturally inside the Ramparts")
	# Walking back left through gate 1 returns to the Gatehouse.
	place_at(g1, 602, 480, -1)
	check(_step_until_transition(g1, ["left"], 80), "walking back through gate 1 starts the return transition")
	var frame_count: int = _run_transition(g1)
	check(frame_count > 10 and g1.current_room == Data.Room.GATEHOUSE and g1.transition_dir == Vector2i.ZERO, "return transition completes in the Gatehouse")
	check(g1.player.pos.x < 576.0, "the knight emerges on the Gatehouse side of the doorway")
	# Gate 3: Ramparts <-> Approach, both directions.
	var g3 = fresh_run()
	g3.auto_transitions = true
	place_at(g3, 1008, 480, 1)
	g3.map.shatter_ward(63, 28)
	check(_step_until_transition(g3, ["right"], 80), "walking through the hex ward starts the Ramparts -> Approach transition")
	check(g3.transition_to_room == Data.Room.APPROACH and g3.transition_dir == Vector2i(1, 0), "hex ward transition heads right into the Approach")
	var cam3_start: float = g3.camera.x
	var cam3_prev := cam3_start
	var cam3_max_step: float = 0.0
	while g3.transition_active:
		g3.step(GS.InputState.new(), 1.0 / 60.0)
		cam3_max_step = maxf(cam3_max_step, absf(g3.camera.x - cam3_prev))
		cam3_prev = g3.camera.x
	check(g3.current_room == Data.Room.APPROACH and g3.current_area == 2, "Approach room is entered after the ward transition")
	check(g3.camera.x > cam3_start and cam3_max_step < 26.0, "Approach transition camera is smooth")
	place_at(g3, 1042, 480, -1)
	check(_step_until_transition(g3, ["left"], 80), "walking back through the hex ward starts the return transition")
	_run_transition(g3)
	check(g3.current_room == Data.Room.RAMPARTS and g3.player.pos.x < 1040.0, "the knight returns into the Ramparts through the right doorway")
	# Floor gate: Ramparts -> Reliquary down, then Reliquary -> Ramparts up.
	var g2 = fresh_run()
	g2.auto_transitions = true
	g2.player.shield_upgraded = true
	place_at(g2, 912, 480, 1)
	g2.map.shatter_cracked(56, 28)
	g2.player.on_ground = false
	g2.player.pos.y = 482.0
	var triggered := false
	for i in range(30):
		g2.step(GS.InputState.new(), 1.0 / 60.0)
		if g2.transition_active:
			triggered = true
			break
	check(triggered and g2.transition_from_room == Data.Room.RAMPARTS and g2.transition_to_room == Data.Room.RELIQUARY, "falling through the cracked floor gate starts a downward transition")
	check(g2.transition_dir == Vector2i(0, 1), "floor gate transition travels downward")
	var cam_y_start: float = g2.camera.y
	var prev_y_cam: float = cam_y_start
	var cam_y_max_step: float = 0.0
	while g2.transition_active:
		g2.step(GS.InputState.new(), 1.0 / 60.0)
		cam_y_max_step = maxf(cam_y_max_step, absf(g2.camera.y - prev_y_cam))
		prev_y_cam = g2.camera.y
	check(g2.current_room == Data.Room.RELIQUARY and g2.current_area == 1, "Reliquary is entered after the floor-gate transition")
	check(g2.camera.y > cam_y_start and cam_y_max_step < 8.0, "vertical camera easing is smooth", str(cam_y_max_step))
	check(g2.player.vel.y >= 0.0 and is_equal_approx(g2.camera.x, 840.0), "Reliquary camera settles on its framed bounds")
	for i in range(50):
		g2.step(GS.InputState.new(), 1.0 / 60.0)
	check(g2.player.on_ground and near(g2.player.pos.y, 512.0, 1.0) and g2.player.shield_upgraded, "the knight lands on the Reliquary ladder with state preserved", str(g2.player.pos.y))
	# Jump back up through the floor gate.
	g2.player.facing = 1
	var up_started := false
	for f in range(120):
		var held: Array = ["right"]
		if f < 24:
			held.append("jump")
		var inp := mk_input(held, ["jump"] if f == 0 else [])
		g2.step(inp, 1.0 / 60.0)
		if g2.transition_active:
			up_started = true
			break
	check(up_started and g2.transition_from_room == Data.Room.RELIQUARY and g2.transition_to_room == Data.Room.RAMPARTS and g2.transition_dir == Vector2i(0, -1), "jumping back through the floor gate starts the upward transition")
	_run_transition(g2)
	for i in range(60):
		if g2.player.on_ground and g2.current_room == Data.Room.RAMPARTS:
			break
		g2.step(GS.InputState.new(), 1.0 / 60.0)
	check(g2.current_room == Data.Room.RAMPARTS and g2.player.on_ground and near(g2.player.pos.y, 480.0, 1.0) and g2.player.pos.x >= 928.0, "the knight emerges safely on the Ramparts surface", str(g2.player.pos))
	# Open shaft between Gatehouse and Catacombs (down and up).
	var gs = fresh_run()
	gs.auto_transitions = true
	place_at(gs, 384, 480, 1)
	gs.player.on_ground = false
	var down_shaft := false
	for i in range(40):
		gs.step(GS.InputState.new(), 1.0 / 60.0)
		if gs.transition_active:
			down_shaft = true
			break
	check(down_shaft and gs.transition_to_room == Data.Room.CATACOMBS and gs.transition_dir == Vector2i(0, 1), "falling down the open shaft transitions into the Catacombs")
	_run_transition(gs)
	check(gs.current_room == Data.Room.CATACOMBS and gs.current_area == 0 and gs.player.pos.y >= 496.0, "the knight lands safely in the Catacombs")
	for i in range(40):
		gs.step(GS.InputState.new(), 1.0 / 60.0)
	var up_shaft := false
	for f in range(120):
		var held2: Array = ["right"]
		if f < 24:
			held2.append("jump")
		gs.step(mk_input(held2, ["jump"] if f == 0 else []), 1.0 / 60.0)
		if gs.transition_active:
			up_shaft = true
			break
	check(up_shaft and gs.transition_to_room == Data.Room.GATEHOUSE and gs.transition_dir == Vector2i(0, -1), "jumping out of the shaft transitions back to the Gatehouse")
	_run_transition(gs)
	for i in range(60):
		if gs.player.on_ground and gs.current_room == Data.Room.GATEHOUSE:
			break
		gs.step(GS.InputState.new(), 1.0 / 60.0)
	check(gs.current_room == Data.Room.GATEHOUSE and gs.player.on_ground and near(gs.player.pos.y, 480.0, 1.0) and gs.player.pos.x >= 416.0, "the knight climbs out safely onto the Gatehouse surface", str(gs.player.pos))
	# Jumping straight up from an underground room must not force a side hop.
	var gs_up = fresh_run()
	gs_up.auto_transitions = true
	place_at(gs_up, 912, 512, 1)
	gs_up.map.shatter_cracked(56, 28)
	var straight_x: float = gs_up.player.pos.x
	var max_side: float = 0.0
	var stayed_lower := true
	for f in range(90):
		var inp_j: GS.InputState = mk_input([], ["jump"] if f == 0 else [])
		gs_up.step(inp_j, 1.0 / 60.0)
		max_side = maxf(max_side, absf(gs_up.player.pos.x - straight_x))
		if gs_up.current_room != Data.Room.RELIQUARY or gs_up.transition_active:
			stayed_lower = false
	check(stayed_lower and near(gs_up.player.pos.y, 512.0, 1.0), "straight-up jump in Reliquary falls back instead of forcing exit")
	check(max_side < 0.5, "straight-up jump does not jerk the knight sideways", str(max_side))
	# Frame-rate independence: same transition duration at a different timestep.
	var ga = fresh_run()
	ga.auto_transitions = true
	ga.map.shatter_cracked(36, 28)
	place_at(ga, 565, 480, 1)
	_step_until_transition(ga, ["right"], 20)
	ga.step(GS.InputState.new(), 1.0 / 30.0)
	var frames30: int = 1
	while ga.transition_active and frames30 < 60:
		ga.step(GS.InputState.new(), 1.0 / 30.0)
		frames30 += 1
	check(not ga.transition_active and frames30 >= 24 and frames30 <= 30, "transition timing is frame-rate independent", str(frames30))

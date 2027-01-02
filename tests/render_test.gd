extends Node2D
# Drives a series of gameplay scenes through the real renderer to catch draw-time
# errors and (when run with a display) capture screenshots.
#   godot --path godot res://tests/render_test.tscn -- --shots <dir>

const Data = preload("res://scripts/data.gd")
const GS = preload("res://scripts/game_state.gd")
const Renderer = preload("res://scripts/renderer.gd")
const TestHelpers = preload("res://tests/test_helpers.gd")

var state
var shot_dir: String = ""
var shot_index: int = 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for i in range(args.size()):
		if args[i] == "--shots" and i + 1 < args.size():
			shot_dir = args[i + 1]
	if shot_dir != "":
		DirAccess.make_dir_recursive_absolute(shot_dir)
	state = GS.new()
	run_scenarios()


func _draw() -> void:
	Renderer.draw_frame(self, state)


func _sim(g, frames: int, held: Array = [], press: Array = []) -> void:
	TestHelpers.sim_game(g, frames, held, press)


func _place(g, x: float, y: float, facing: int = 1) -> void:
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
	g.update_camera(1.0 / 60.0, true)


func _fresh(enemies: bool = true):
	return TestHelpers.fresh_run(enemies)


func show_scene(name: String) -> void:
	queue_redraw()
	await get_tree().process_frame
	queue_redraw()
	await get_tree().process_frame
	if shot_dir != "":
		var img: Image = get_viewport().get_texture().get_image()
		if img != null:
			shot_index += 1
			img.save_png("%s/%02d_%s.png" % [shot_dir, shot_index, name])
	print("rendered: ", name)


func run_scenarios() -> void:
	# 1. Title / menus
	state = GS.new()
	await show_scene("title")
	state = GS.new()
	state.menu_page = Data.MenuPage.PLAY
	await show_scene("menu_play")
	state = GS.new()
	state.menu_page = Data.MenuPage.MORE
	await show_scene("menu_more")
	state = GS.new()
	state.menu_page = Data.MenuPage.AREAS
	state.menu_area_expanded = 0
	await show_scene("menu_areas")
	state = GS.new()
	state.start_new_run()
	state.show_touch_controls = true
	state.touch_active_actions = {"right": true, "attack": true}
	await show_scene("touch_controls")

	# 2. Gatehouse with zone banner
	var g = _fresh()
	_place(g, 140, 480)
	_sim(g, 34)
	state = g
	await show_scene("gatehouse_banner")

	# 3. Gatehouse combat
	g = _fresh()
	_place(g, 142, 480)
	_sim(g, 10)
	if not g.enemies.is_empty():
		g.enemies[0].pos = Vector2(264, 480)
		g.enemies[0].facing = -1
		g.enemies[0].state = GS.EnemyState.WINDUP
		g.enemies[0].timer = 0.2
	_sim(g, 2)
	state = g
	await show_scene("gatehouse_enemy")

	# 4. Catacombs
	g = _fresh()
	g.bg_zone = Data.Zone.CATACOMBS
	g.last_zone = Data.Zone.CATACOMBS
	_place(g, 31.0 * 16.0, 640.0)
	g.camera = Vector2(352, 402)
	_sim(g, 4)
	g.big_banner_timer = 0.0
	g.zone_banner_timer = 0.0
	_place(g, 31.0 * 16.0, 640.0)
	g.camera = Vector2(352, 402)
	state = g
	await show_scene("catacombs")

	# 5. Emberbrand pickup banner
	g = _fresh()
	_place(g, 792, 608)
	g.bg_zone = Data.Zone.CATACOMBS
	g.last_zone = Data.Zone.CATACOMBS
	_sim(g, 8)
	state = g
	await show_scene("emberbrand_pickup")

	# 6. Ramparts ward / shield
	g = _fresh()
	g.player.sword_upgraded = true
	g.player.shield_upgraded = true
	g.items[0].collected = true
	g.items[1].collected = true
	_place(g, 990, 480, 1)
	g.bg_zone = Data.Zone.RAMPARTS
	g.last_zone = Data.Zone.RAMPARTS
	g.camera = Vector2(700, 322)
	_sim(g, 4, ["block"], ["block"])
	g.big_banner_timer = 0.0
	g.zone_banner_timer = 0.0
	g.toast_timer = 0.0
	state = g
	await show_scene("ramparts_ward")

	# 7. Reliquary
	g = _fresh()
	g.player.sword_upgraded = true
	g.items[0].collected = true
	_place(g, 59.0 * 16.0, 640.0, 1)
	g.bg_zone = Data.Zone.RELIQUARY
	g.last_zone = Data.Zone.RELIQUARY
	g.camera = Vector2(840, 402)
	_sim(g, 4)
	g.zone_banner_timer = 0.0
	g.big_banner_timer = 0.0
	_place(g, 59.0 * 16.0, 640.0, 1)
	g.camera = Vector2(840, 402)
	state = g
	await show_scene("reliquary")

	# 8. Approach
	g = _fresh()
	_place(g, 68.0 * 16.0, 480.0, 1)
	_sim(g, 10)
	g.zone_banner_timer = 0.0
	g.big_banner_timer = 0.0
	state = g
	await show_scene("approach")

	# 9. Boss intro
	g = _fresh()
	g.player.sword_upgraded = true
	g.player.shield_upgraded = true
	_place(g, 1345, 480, 1)
	g.bg_zone = Data.Zone.THRONE
	g.last_zone = Data.Zone.THRONE
	_sim(g, 40)
	state = g
	await show_scene("boss_intro")

	# 10. Boss cleave
	g = _fresh()
	g.player.sword_upgraded = true
	g.player.shield_upgraded = true
	_place(g, 1365, 480, 1)
	g.bg_zone = Data.Zone.THRONE
	g.last_zone = Data.Zone.THRONE
	_sim(g, 105)
	g.big_banner_timer = 0.0
	g.zone_banner_timer = 0.0
	g.toast_timer = 0.0
	_place(g, 1365, 480, 1)
	g.boss.pos = Vector2(1460, 480)
	g.boss.facing = -1
	g.boss.phase = 1
	g.boss.hp = 24
	g.boss.hp_chip = 24.0
	g.boss.state = GS.BossState.CLEAVE_ACTIVE
	g.boss.state_time = 0.11
	g.boss.timer = 0.08
	g.boss.swing_hit_player = true
	g.boss.contact_cooldown = 5.0
	g.boss.invuln = 5.0
	g.camera = Vector2(1216, 284)
	state = g
	await show_scene("boss_cleave")

	# 11. Boss phase 2 volley
	g = _fresh()
	g.player.sword_upgraded = true
	g.player.shield_upgraded = true
	_place(g, 1390, 480, 1)
	g.bg_zone = Data.Zone.THRONE
	g.last_zone = Data.Zone.THRONE
	_sim(g, 105)
	g.boss.phase = 2
	g.boss.hp = 15
	g.boss.hp_chip = 15.0
	g.boss.state = GS.BossState.VOLLEY_WINDUP
	g.boss.timer = 0.50
	g.boss.state_time = 0.2
	g.boss.idle_cooldown = 0.0
	g.boss.pos = Vector2(1560, 480)
	g.boss.facing = -1
	g.boss.contact_cooldown = 5.0
	_place(g, 1390, 480, 1)
	g.camera = Vector2(1216, 284)
	g.big_banner_timer = 0.0
	g.zone_banner_timer = 0.0
	g.toast_timer = 0.0
	_sim(g, 26, ["block"], ["block"])
	state = g
	await show_scene("boss_phase2")

	# 12. Boss dash + leap telegraph
	g = _fresh()
	_place(g, 1370, 480, 1)
	g.bg_zone = Data.Zone.THRONE
	g.last_zone = Data.Zone.THRONE
	_sim(g, 105)
	g.big_banner_timer = 0.0
	g.zone_banner_timer = 0.0
	_place(g, 1370, 480, 1)
	g.boss.pos = Vector2(1560, 480)
	g.boss.facing = -1
	g.boss.state = GS.BossState.LEAP_AIR
	g.boss.timer = 0.4
	g.boss.state_time = 0.2
	g.boss.vel = Vector2(-100, -200)
	g.boss.pos = Vector2(1500, 360)
	g.boss.contact_cooldown = 5.0
	g.camera = Vector2(1216, 284)
	state = g
	await show_scene("boss_leap")

	# 13. Pause
	g = _fresh()
	g.player.sword_upgraded = true
	g.player.shield_upgraded = true
	g.stats.motes = 1
	_place(g, 31.0 * 16.0, 640.0)
	g.bg_zone = Data.Zone.CATACOMBS
	g.last_zone = Data.Zone.CATACOMBS
	_sim(g, 4)
	_sim(g, 2, [], ["escape"])
	state = g
	await show_scene("pause")

	# 13a. Pause Options (same screen as main-menu Options)
	g.pause_selection = Data.PauseButton.OPTIONS
	g.step(GS.InputState.new(), 1.0 / 60.0)
	var pause_confirm: GS.InputState = GS.InputState.new()
	pause_confirm.confirm_pressed = true
	g.step(pause_confirm, 1.0 / 60.0)
	state = g
	await show_scene("pause_options")

	# 13b. Tab inventory default view and Stats screen
	g = _fresh()
	g.player.sword_upgraded = true
	g.player.shield_upgraded = true
	g.player.emberbrand_owned = true
	g.player.aegis_owned = true
	g.player.mail_owned = true
	g.player.plate_owned = true
	g.player.armor = Data.ArmorKind.PLATE
	g.player.upgrade_stat(Data.Progression.Stat.HEALTH, 3)
	g.player.upgrade_stat(Data.Progression.Stat.VIGOR, 4)
	g.player.upgrade_stat(Data.Progression.Stat.PHYSICAL_STRENGTH, 2)
	g.player.upgrade_stat(Data.Progression.Stat.MAGICAL_ATTUNEMENT, 1)
	g.player.upgrade_stat(Data.Progression.Stat.ASHEN_KINSHIP, 2)
	g.player.upgrade_stat(Data.Progression.Stat.AGILITY, 3)
	g.add_sparks(2)
	g.add_flames(1500)
	g.player.stamina = g.player.stamina_max
	g.player.hp = g.player.max_hp
	_place(g, 200, 480)
	g.screen = Data.ScreenState.INVENTORY
	g.inventory_page = Data.InventoryPage.INVENTORY
	g.inventory_menu_selection = 0
	state = g
	await show_scene("inventory_default")

	g.inventory_page = Data.InventoryPage.STATS
	g.inventory_menu_selection = 1
	state = g
	await show_scene("stats")

	# 13c. Inventory
	g = _fresh()
	g.player.sword_upgraded = true
	g.player.shield_upgraded = true
	g.player.emberbrand_owned = true
	g.player.aegis_owned = true
	g.player.mail_owned = true
	g.player.plate_owned = true
	g.player.armor = Data.ArmorKind.PLATE
	g.player.hp = g.player.max_hp
	_place(g, 31.0 * 16.0, 640.0)
	g.screen = Data.ScreenState.INVENTORY
	g.inventory_page = Data.InventoryPage.INVENTORY
	g.inventory_slot = Data.EquipSlot.ARMOR
	g.inventory_item = Data.ArmorKind.PLATE
	state = g
	await show_scene("inventory")

	g = _fresh()
	_place(g, 200, 480)
	g.screen = Data.ScreenState.INVENTORY
	g.inventory_page = Data.InventoryPage.INVENTORY
	g.inventory_slot = Data.EquipSlot.WEAPON
	g.inventory_item = Data.WeaponKind.WORN_BLADE
	state = g
	await show_scene("inventory_worn_blade")

	g = _fresh()
	g.player.sword_upgraded = true
	g.player.emberbrand_owned = true
	g.player.mail_owned = true
	g.player.plate_owned = true
	g.player.armor = Data.ArmorKind.MAIL
	g.player.hp = g.player.max_hp
	_place(g, 200, 480)
	g.screen = Data.ScreenState.INVENTORY
	g.inventory_page = Data.InventoryPage.INVENTORY
	g.inventory_slot = Data.EquipSlot.WEAPON
	g.inventory_item = Data.WeaponKind.WORN_BLADE
	state = g
	await show_scene("inventory_emberbrand")

	g = _fresh()
	g.player.shield_upgraded = true
	g.player.aegis_owned = true
	_place(g, 200, 480)
	g.screen = Data.ScreenState.INVENTORY
	g.inventory_page = Data.InventoryPage.INVENTORY
	g.inventory_slot = Data.EquipSlot.SHIELD
	g.inventory_item = Data.ShieldKind.AEGIS_CORE
	state = g
	await show_scene("inventory_shield")

	g = _fresh()
	g.player.fist_equipped = true
	_place(g, 200, 480)
	g.screen = Data.ScreenState.INVENTORY
	g.inventory_page = Data.InventoryPage.INVENTORY
	g.inventory_slot = Data.EquipSlot.WEAPON
	g.inventory_item = Data.WeaponKind.FIST
	state = g
	await show_scene("inventory_fist")

	g = _fresh()
	g.player.armor = Data.ArmorKind.STRAWLET
	_place(g, 200, 480)
	g.screen = Data.ScreenState.INVENTORY
	g.inventory_page = Data.InventoryPage.INVENTORY
	g.inventory_slot = Data.EquipSlot.ARMOR
	g.inventory_item = Data.ArmorKind.STRAWLET
	state = g
	await show_scene("inventory_strawlet")

	# 14. Ending
	g = _fresh()
	g.player.sword_upgraded = true
	g.player.shield_upgraded = true
	g.stats.motes = 2
	g.stats.kills = 11
	_place(g, 1390, 480, 1)
	g.bg_zone = Data.Zone.THRONE
	g.last_zone = Data.Zone.THRONE
	_sim(g, 100)
	g.player.hp = g.player.max_hp
	g.boss.hp = 1
	g.boss.state = GS.BossState.IDLE
	g.boss.idle_cooldown = 5.0
	g.boss.pos = Vector2(1400, 480)
	g.boss.facing = -1
	g.boss.invuln = 0.0
	g.boss.active = true
	g.boss.alive = true
	g.debug_kill_boss()
	for i in range(400):
		if g.screen == Data.ScreenState.ENDING:
			break
		g.step(GS.InputState.new(), 1.0 / 60.0)
	for i in range(40):
		g.step(GS.InputState.new(), 1.0 / 60.0)
	state = g
	await show_scene("ending")

	# 15. Player poses (attack, block, dodge, hurt, jump)
	g = _fresh()
	g.player.sword_upgraded = true
	g.player.shield_upgraded = true
	_place(g, 200, 480, 1)
	g.zone_banner_timer = 0.0
	g.big_banner_timer = 0.0
	g.step(TestHelpers.mk_input([], ["attack"]), 1.0 / 60.0)
	for i in range(7):
		g.step(GS.InputState.new(), 1.0 / 60.0)
	state = g
	await show_scene("player_attack")

	g = _fresh()
	g.player.fist_equipped = true
	g.player.shield_upgraded = true
	_place(g, 200, 480, 1)
	g.zone_banner_timer = 0.0
	g.big_banner_timer = 0.0
	g.step(TestHelpers.mk_input([], ["attack"]), 1.0 / 60.0)
	for i in range(7):
		g.step(GS.InputState.new(), 1.0 / 60.0)
	state = g
	await show_scene("player_fist_attack")

	g = _fresh()
	g.player.fist_equipped = true
	g.player.armor = Data.ArmorKind.STRAWLET
	g.player.shield_upgraded = true
	_place(g, 200, 480, 1)
	g.zone_banner_timer = 0.0
	g.big_banner_timer = 0.0
	g.step(TestHelpers.mk_input([], ["attack"]), 1.0 / 60.0)
	for i in range(16):
		g.step(GS.InputState.new(), 1.0 / 60.0)
	state = g
	await show_scene("player_gum_attack")

	# 16. Catacombs motes / platforms / bat
	g = _fresh()
	_place(g, 43.0 * 16.0, 544.0)
	g.bg_zone = Data.Zone.CATACOMBS
	g.last_zone = Data.Zone.CATACOMBS
	g.camera = Vector2(688 - 240, 544 - 166)
	g.zone_banner_timer = 0.0
	_sim(g, 3)
	state = g
	await show_scene("catacombs_mote")

	print("render scenarios complete")
	get_tree().quit()

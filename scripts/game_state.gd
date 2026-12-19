extends RefCounted
# Aegis of Ash - complete game rules and simulation (renderer-agnostic).

const Data = preload("res://scripts/data.gd")
const World = preload("res://scripts/world.gd")
const Controls = preload("res://scripts/controls.gd")

signal sound_played(effect: int)

enum HitOutcome { IGNORED, DODGED, BLOCKED, DAMAGED }
enum PlayerPose { IDLE, RUN, JUMP, FALL, ATTACK, BLOCK, DODGE, HURT }
enum EnemyKind { HUSK, BAT, SENTINEL }
enum EnemyState { PATROL, CHASE, WINDUP, LUNGE, RECOVER, HOVER, SWOOP, RETREAT, AIM, FIRE_RECOVER, HURT, DEAD }
enum BossState {
	DORMANT, INTRO, IDLE,
	CLEAVE_WINDUP, CLEAVE_ACTIVE, CLEAVE_RECOVER,
	DASH_WINDUP, DASH_ACTIVE, DASH_RECOVER,
	LEAP_CROUCH, LEAP_AIR, LEAP_RECOVER,
	VOLLEY_WINDUP, VOLLEY_RECOVER,
	PHASE_SHIFT, DYING, DEAD
}
enum BossMove { CLEAVE, DASH, LEAP, VOLLEY }
enum ParticleKind { SQUARE, SPARK, EMBER, DUST, DEBRIS, WISP }
enum ProjectileKind { BOLT, EMBER, SHOCKWAVE }
enum SoundEffect {
	JUMP, ATTACK, HIT, HURT, BLOCK, GUARD_BREAK, DODGE, PICKUP, SHATTER, REFLECT,
	BOSS_ROAR, BOSS_SLAM, BOSS_CAST, BOSS_HIT, BOSS_DEATH, DEATH, REST, WARD, DENY, DENY_SOFT,
	SELECT, STEP, MOTE
}

const ARENA_MIN_X := 80.0 * 16.0 + 18.0
const ARENA_MAX_X := 103.0 * 16.0 - 18.0
const ARENA_FLOOR_Y := 30.0 * 16.0
const ARENA_TRIGGER_X := 80.0 * 16.0 + 12.0
const MAX_MOTES := 3
const MOTE_DROP_CHANCE := 0.2
const GRAVITY := 1100.0
const MAX_FALL := 560.0
const MOVE_SPEED := 140.0
const GROUND_ACCEL := 1900.0
const AIR_ACCEL := 1350.0
const GROUND_FRICTION := 2200.0
const AIR_FRICTION := 420.0
const JUMP_SPEED := 390.0
const DODGE_SPEED := 330.0


class RNG extends RefCounted:
	var state: int

	func _init(seed_value: int = 0xC0FFEE1234) -> void:
		state = seed_value

	func next() -> int:
		# 64-bit wrap-around LCG, matching the original C++ RNG.
		state = state * 6364136223846793005 + 1442695040888963407
		return ((state >> 32) & 0xFFFFFFFF)

	func dbl() -> float:
		return float(next()) / float(0xFFFFFFFF)

	func range(a: float, b: float) -> float:
		return a + (b - a) * dbl()

	func int_range(a: int, b: int) -> int:
		if b <= a:
			return a
		return a + int(next() % (b - a + 1))

	func chance(p: float) -> bool:
		return dbl() < p


class InputState extends RefCounted:
	var left: bool = false
	var right: bool = false
	var down: bool = false
	var up: bool = false
	var jump_pressed: bool = false
	var jump_held: bool = false
	var attack_pressed: bool = false
	var attack_held: bool = false
	var block_pressed: bool = false
	var block_held: bool = false
	var dodge_pressed: bool = false
	var dodge_held: bool = false
	var interact_pressed: bool = false
	var pause_pressed: bool = false
	var confirm_pressed: bool = false
	var restart_pressed: bool = false
	var heal_pressed: bool = false
	var inventory_pressed: bool = false
	var quit_pressed: bool = false
	var menu_left_pressed: bool = false
	var menu_right_pressed: bool = false
	var menu_up_pressed: bool = false
	var menu_down_pressed: bool = false
	var pointer_pressed: bool = false
	var pointer_pos: Vector2 = Vector2(-1, -1)
	var mute_pressed: bool = false
	var captured_key: int = -1
	var captured_joy_button: int = -1
	var cancel_pressed: bool = false


class RunStats extends RefCounted:
	var kills: int = 0
	var deaths: int = 0
	var motes: int = 0
	var time: float = 0.0


class Checkpoint extends RefCounted:
	var shrine_x: float = 0.0
	var floor_y: float = 0.0
	var respawn_x: float = 0.0
	var name: String = ""

	func _init(sx: float = 0.0, fy: float = 0.0, rx: float = 0.0, n: String = "") -> void:
		shrine_x = sx
		floor_y = fy
		respawn_x = rx
		name = n


class EmberMote extends RefCounted:
	var x: float = 0.0
	var y: float = 0.0
	var collected: bool = false

	func _init(px: float = 0.0, py: float = 0.0, c: bool = false) -> void:
		x = px
		y = py
		collected = c


class WorldItem extends RefCounted:
	var kind: int = Data.ItemKind.SWORD
	var x: float = 0.0
	var y: float = 0.0
	var collected: bool = false

	func _init(k: int = Data.ItemKind.SWORD, px: float = 0.0, py: float = 0.0, c: bool = false) -> void:
		kind = k
		x = px
		y = py
		collected = c


class Particle extends RefCounted:
	var x: float = 0.0
	var y: float = 0.0
	var vx: float = 0.0
	var vy: float = 0.0
	var life: float = 0.0
	var max_life: float = 0.0
	var color: Color = Color.WHITE
	var size: float = 1.0
	var gravity: float = 0.0
	var drag: float = 0.0
	var kind: int = 0


class Projectile extends RefCounted:
	var pos: Vector2 = Vector2.ZERO
	var vel: Vector2 = Vector2.ZERO
	var radius: float = 3.0
	var friendly: bool = false
	var kind: int = 0
	var damage: int = 1
	var damage_kind: int = Data.DamageKind.MEDIUM
	var reflectable: bool = true
	var life: float = 2.5
	var age: float = 0.0
	var anim: float = 0.0


class PlayerData extends RefCounted:
	var pos: Vector2 = Vector2.ZERO
	var vel: Vector2 = Vector2.ZERO
	var w: float = 10.0
	var h: float = 20.0
	var facing: int = 1
	var on_ground: bool = false
	var coyote: float = 0.0
	var jump_buffer: float = 0.0
	var drop_timer: float = 0.0
	var jump_cut_available: bool = false
	var hp: float = 6.0
	var max_hp: int = 6
	var guard_meter: float = 100.0
	var guard_regen_delay: float = 0.0
	var guard_broken: float = 0.0
	var blocking: bool = false
	var block_flash: float = 0.0
	var attack_buffer: float = 0.0
	var attack_timer: float = 0.0
	var attack_duration: float = Data.ATTACK_BASE_DURATION
	var attack_cooldown: float = 0.0
	var attack_serial: int = 0
	var attack_hit_enemies: Array = []
	var attack_hit_boss: bool = false
	var dodge_timer: float = 0.0
	var dodge_duration: float = 0.26
	var dodge_cooldown: float = 0.0
	var dodge_dir: int = 1
	var air_dodge_used: bool = false
	var i_frames: float = 0.0
	var hurt_timer: float = 0.0
	var dead: bool = false
	var death_timer: float = 0.0
	var anim_time: float = 0.0
	var sword_upgraded: bool = false
	var fist_equipped: bool = false
	var shield_upgraded: bool = false
	var shield_equipped: bool = true
	var emberbrand_owned: bool = false
	var aegis_owned: bool = false
	var mail_owned: bool = false
	var plate_owned: bool = false
	var armor: int = Data.ArmorKind.GARB
	var step_dust_timer: float = 0.0
	var guard_flash: float = 0.0
	var down_drop_latched: bool = false

	func center() -> Vector2:
		return Vector2(pos.x, pos.y - h * 0.5)

	func box() -> World.RectD:
		return World.RectD.new(pos.x - w * 0.5, pos.y - h, w, h)

	func attack_elapsed() -> float:
		return attack_duration - attack_timer

	func is_dodge_invulnerable() -> bool:
		return dodge_timer > 0.04

	func hit_enemy(id: int) -> bool:
		return attack_hit_enemies.has(id)


class EnemySpawn extends RefCounted:
	var kind: int = EnemyKind.HUSK
	var x: float = 0.0
	var y: float = 0.0
	var min_x: float = 0.0
	var max_x: float = 0.0
	var facing: int = -1


class EnemyData extends RefCounted:
	var id: int = 0
	var kind: int = EnemyKind.HUSK
	var home: Vector2 = Vector2.ZERO
	var patrol_min_x: float = 0.0
	var patrol_max_x: float = 0.0
	var phase: float = 0.0
	var pos: Vector2 = Vector2.ZERO
	var vel: Vector2 = Vector2.ZERO
	var w: float = 12.0
	var h: float = 18.0
	var facing: int = -1
	var hp: int = 1
	var max_hp: int = 1
	var state: int = EnemyState.PATROL
	var timer: float = 0.0
	var cooldown: float = 0.0
	var contact_cooldown: float = 0.0
	var on_ground: bool = false
	var anim_time: float = 0.0
	var flash: float = 0.0
	var dead_timer: float = 0.0
	var is_gone: bool = false
	var state_time: float = 0.0
	var last_physical_damage: float = 0.0
	var last_magical_damage: float = 0.0


class BossData extends RefCounted:
	var pos: Vector2 = Vector2(1600, 480)
	var vel: Vector2 = Vector2.ZERO
	var w: float = 24.0
	var h: float = 42.0
	var facing: int = -1
	var hp: int = 30
	var max_hp: int = 30
	var phase: int = 1
	var state: int = BossState.DORMANT
	var timer: float = 0.0
	var state_time: float = 0.0
	var idle_cooldown: float = 0.8
	var last_move: int = -1
	var swing_hit_player: bool = false
	var flash: float = 0.0
	var invuln: float = 0.0
	var contact_cooldown: float = 0.0
	var active: bool = false
	var alive: bool = true
	var pending_phase_shift: bool = false
	var combo_left: int = 0
	var leap_target_x: float = 0.0
	var anim_time: float = 0.0
	var hp_chip: float = 30.0
	var death_fx_timer: float = 0.0
	var sweep_sound_played: bool = false
	var last_physical_damage: float = 0.0
	var last_magical_damage: float = 0.0

	func box() -> World.RectD:
		return World.RectD.new(pos.x - 12.0, pos.y - h, 24.0, h)

	func center() -> Vector2:
		return Vector2(pos.x, pos.y - 26.0)

	func can_be_hit() -> bool:
		if not (active and alive and invuln <= 0.0):
			return false
		match state:
			BossState.INTRO, BossState.PHASE_SHIFT, BossState.DYING, BossState.DEAD, BossState.DORMANT:
				return false
			_:
				return true


var map: World.LevelMap
var controls = Controls.new()
var show_touch_controls: bool = false
var touch_active_actions: Dictionary = {}
var screen: int = Data.ScreenState.TITLE
var menu_page: int = Data.MenuPage.MAIN
var menu_selection: int = 0
var menu_hover: int = -1
var menu_area_expanded: int = -1
var pause_selection: int = Data.PauseButton.RESUME
var pause_hover: int = -1
var pause_options_open: bool = false
var inventory_page: int = Data.InventoryPage.CHOICE
var inventory_menu_selection: int = 0
var inventory_menu_hover: int = -1
var inventory_slot: int = Data.EquipSlot.WEAPON
var inventory_item: int = Data.WeaponKind.WORN_BLADE
var inventory_hover_tab: int = -1
var inventory_hover_item: int = -1
var inventory_hover_equip: bool = false
var inventory_hover_back: bool = false
var inventory_hover_close: bool = false
var quit_confirmed: bool = false
var ui_time: float = 0.0
var run_time: float = 0.0
var title_knight_time: float = 0.0
var player: PlayerData = PlayerData.new()
var enemies: Array = []
var enemy_spawns: Array = []
var boss: BossData = BossData.new()
var projectiles: Array = []
var particles: Array = []
var motes: Array = []
var items: Array = []
var checkpoints: Array = []
var respawn_index: int = 0

var camera: Vector2 = Vector2(0, 322)
var shake_time: float = 0.0
var shake_duration: float = 0.0
var shake_mag: float = 0.0
var shake_offset: Vector2 = Vector2.ZERO
var hitstop: float = 0.0
var fade_in: float = 0.0
var rng: RNG = RNG.new(0xA63E51F0)
var bg_zone: int = Data.Zone.GATEHOUSE
var last_zone: int = -1
var boss_defeated: bool = false
var ward_broken: bool = false
var stats: RunStats = RunStats.new()
var next_enemy_id: int = 1
var ending_timer: float = 0.0

var zone_banner_title: String = ""
var zone_banner_subtitle: String = ""
var zone_banner_timer: float = 0.0
var zone_banner_duration: float = 3.4
var big_banner_title: String = ""
var big_banner_lines: Array = []
var big_banner_color: Color = Data.rgb(0xFFD36A)
var big_banner_timer: float = 0.0
var big_banner_duration: float = 4.4
var toast_text: String = ""
var toast_timer: float = 0.0
var toast_duration: float = 2.6
var has_checkpoint_prompt: bool = false
var checkpoint_prompt: String = ""
var checkpoint_prompt_index: int = -1
var hint_cooldown: float = 0.0
var ward_hint_cooldown: float = 0.0
var wall_hint_cooldown: float = 0.0
var guard_break_toast_cooldown: float = 0.0

# Separate rooms / areas and smooth doorway transitions between them.
var current_room: int = Data.Room.GATEHOUSE
var current_area: int = 0
var auto_transitions: bool = true
var transition_active: bool = false
var transition_t: float = 0.0
var transition_duration: float = 0.9
var transition_from_room: int = 0
var transition_to_room: int = 0
var transition_dir: Vector2i = Vector2i.ZERO
var transition_start_camera: Vector2 = Vector2.ZERO
var transition_visual_start: float = 0.0


func _init() -> void:
	init_setup()


func play(s: int) -> void:
	sound_played.emit(s)


func _enemy_kind_from_def(kind_name: String) -> int:
	match kind_name:
		"BAT":
			return EnemyKind.BAT
		"SENTINEL":
			return EnemyKind.SENTINEL
	return EnemyKind.HUSK


func _item_kind_from_def(kind_name: String) -> int:
	match kind_name:
		"SHIELD":
			return Data.ItemKind.SHIELD
		"ARMOR_MAIL":
			return Data.ItemKind.ARMOR_MAIL
		"ARMOR_PLATE":
			return Data.ItemKind.ARMOR_PLATE
		"MOTE":
			return Data.ItemKind.MOTE
	return Data.ItemKind.SWORD


func init_setup() -> void:
	# Safe shrines, enemy spawns and world items come from each level folder's
	# definition (res://levels/<level>/level.gd).
	checkpoints = []
	enemy_spawns = []
	items = []
	var raw_items: Array = []
	for def in Data.level_defs():
		if def.has("checkpoint"):
			var cp_def: Dictionary = def["checkpoint"]
			checkpoints.append(Checkpoint.new(
				float(cp_def["shrine_x"]),
				float(cp_def["floor_y"]),
				float(cp_def["respawn_x"]),
				str(cp_def["name"])))
		for sp in def.get("enemies", []):
			enemy_spawns.append(_make_spawn(
				_enemy_kind_from_def(str(sp["kind"])),
				float(sp["x"]),
				float(sp["y"]),
				float(sp["min_x"]),
				float(sp["max_x"]),
				int(sp["facing"])))
		for it in def.get("items", []):
			raw_items.append(it)
	raw_items.sort_custom(func(a, b): return int(a["order"]) < int(b["order"]))
	for it in raw_items:
		items.append(WorldItem.new(
			_item_kind_from_def(str(it["kind"])),
			float(it["x"]),
			float(it["y"]),
			false))
	motes = []
	reset_new_run()
	screen = Data.ScreenState.TITLE
	reset_title_scene()


func _make_spawn(kind: int, x: float, y: float, mn: float, mx: float, face: int) -> EnemySpawn:
	var s := EnemySpawn.new()
	s.kind = kind
	s.x = x
	s.y = y
	s.min_x = mn
	s.max_x = mx
	s.facing = face
	return s


func build_enemies() -> void:
	next_enemy_id = 1
	enemies.clear()
	for sp in enemy_spawns:
		var e := EnemyData.new()
		e.id = next_enemy_id
		next_enemy_id += 1
		e.kind = sp.kind
		e.home = Vector2(sp.x, sp.y)
		e.patrol_min_x = sp.min_x
		e.patrol_max_x = sp.max_x
		e.pos = Vector2(sp.x, sp.y)
		e.facing = sp.facing
		if sp.kind == EnemyKind.HUSK:
			e.phase = float(e.id) * 0.7
			e.w = 11.0
			e.h = 18.0
			e.hp = 3
			e.max_hp = 3
			e.state = EnemyState.PATROL
		elif sp.kind == EnemyKind.SENTINEL:
			e.phase = float(e.id) * 0.7
			e.w = 12.0
			e.h = 22.0
			e.hp = 4
			e.max_hp = 4
			e.state = EnemyState.PATROL
		else:
			e.phase = float(e.id) * 1.3
			e.w = 10.0
			e.h = 8.0
			e.hp = 2
			e.max_hp = 2
			e.state = EnemyState.HOVER
		enemies.append(e)


func reset_boss() -> void:
	boss = BossData.new()
	boss.pos = Vector2(1600.0, ARENA_FLOOR_Y)
	boss.hp_chip = float(boss.max_hp)


func reset_new_run() -> void:
	map = World.LevelMap.new()
	particles.clear()
	projectiles.clear()
	hitstop = 0.0
	shake_time = 0.0
	shake_offset = Vector2.ZERO
	boss_defeated = false
	ward_broken = false
	stats = RunStats.new()
	run_time = 0.0
	ending_timer = 0.0
	pause_selection = Data.PauseButton.RESUME
	pause_hover = -1
	pause_options_open = false
	quit_confirmed = false
	respawn_index = 0
	for it in items:
		it.collected = false
	motes.clear()
	last_zone = -1
	bg_zone = Data.Zone.GATEHOUSE
	zone_banner_timer = 0.0
	big_banner_timer = 0.0
	toast_timer = 0.0
	has_checkpoint_prompt = false
	checkpoint_prompt = ""
	checkpoint_prompt_index = -1
	hint_cooldown = 0.0
	ward_hint_cooldown = 0.0
	wall_hint_cooldown = 0.0
	fade_in = 0.0
	current_room = Data.Room.GATEHOUSE
	current_area = 0
	transition_active = false
	transition_t = 0.0
	transition_dir = Vector2i.ZERO
	transition_visual_start = 0.0
	transition_from_room = current_room
	transition_to_room = current_room
	reset_boss()
	build_enemies()
	player = PlayerData.new()
	var cp: Checkpoint = checkpoints[0]
	player.pos = Vector2(cp.respawn_x, cp.floor_y)
	player.facing = 1
	camera = Vector2(clamp_camera_x(player.pos.x - 240.0 + 20.0), clamp_camera_y(player.pos.y - 166.0))
	screen = Data.ScreenState.PLAYING
	update_camera(1.0 / 60.0, true)


func reset_title_scene() -> void:
	reset_new_run()
	controls.cancel_capture()
	pause_options_open = false
	screen = Data.ScreenState.TITLE
	menu_page = Data.MenuPage.MAIN
	menu_selection = 0
	menu_hover = -1
	menu_area_expanded = -1
	player.pos = Vector2(118.0, 224.0)
	player.facing = 1
	title_knight_time = 0.0


func start_new_run() -> void:
	reset_new_run()
	play(SoundEffect.SELECT)


func start_level(checkpoint_index: int) -> void:
	reset_new_run()
	respawn_index = clampi(checkpoint_index, 0, checkpoints.size() - 1)
	var cp: Checkpoint = checkpoints[respawn_index]
	player.pos = Vector2(cp.respawn_x, cp.floor_y)
	player.facing = 1
	current_room = checkpoint_room(cp)
	current_area = Data.ROOM_AREA[current_room]
	bg_zone = Data.zone_for_player(player.pos.x, player.pos.y)
	last_zone = bg_zone
	camera = Vector2(clamp_camera_x(player.pos.x - 220.0), clamp_camera_y(player.pos.y - 166.0))
	update_camera(1.0 / 60.0, true)
	play(SoundEffect.SELECT)


func return_to_title() -> void:
	reset_title_scene()


# MARK: Main step

func step(input: InputState, dt: float) -> void:
	ui_time += dt
	match screen:
		Data.ScreenState.TITLE:
			title_knight_time += dt
			player.anim_time += dt
			_step_title_menu(input)
		Data.ScreenState.PLAYING:
			step_playing(input, dt)
		Data.ScreenState.PAUSED:
			_step_paused(input)
		Data.ScreenState.INVENTORY:
			_step_inventory(input)
		Data.ScreenState.ENDING:
			step_ending(input, dt)


func _step_title_menu(input: InputState) -> void:
	if menu_page == Data.MenuPage.MORE:
		_step_options_menu(input)
		return
	if menu_page == Data.MenuPage.AREAS:
		_step_areas_menu(input)
		return
	var count: int = Data.menu_button_count(menu_page, menu_area_expanded)
	if count <= 0:
		return
	menu_hover = Data.menu_button_at(menu_page, input.pointer_pos, menu_area_expanded)
	if input.pointer_pressed and menu_hover >= 0:
		menu_selection = menu_hover
		_activate_menu_button(menu_selection)
		return
	if input.pause_pressed:
		if menu_page == Data.MenuPage.MAIN:
			quit_confirmed = true
		else:
			_back_to_main_menu()
		return
	if input.menu_left_pressed or input.menu_up_pressed:
		menu_selection = (menu_selection + count - 1) % count
		play(SoundEffect.SELECT)
	elif input.menu_right_pressed or input.menu_down_pressed:
		menu_selection = (menu_selection + 1) % count
		play(SoundEffect.SELECT)
	elif input.confirm_pressed:
		_activate_menu_button(menu_selection)


func _step_options_menu(input: InputState, from_pause: bool = false) -> void:
	if controls.is_capturing():
		if input.cancel_pressed or input.pointer_pressed:
			controls.cancel_capture()
			play(SoundEffect.SELECT)
			return
		if input.captured_key >= 0:
			controls.bind_key(controls.capturing_action, input.captured_key)
			play(SoundEffect.SELECT)
			return
		if input.captured_joy_button >= 0:
			controls.bind_button(controls.capturing_action, input.captured_joy_button)
			play(SoundEffect.SELECT)
			return
		return
	var count: int = Data.menu_button_count(Data.MenuPage.MORE)
	menu_selection = clampi(menu_selection, 0, count - 1)
	menu_hover = Data.menu_button_at(Data.MenuPage.MORE, input.pointer_pos)
	if input.pointer_pressed and menu_hover >= 0:
		menu_selection = menu_hover
		_activate_options_item(menu_selection, from_pause)
		return
	if input.pause_pressed:
		_leave_options_menu(from_pause)
		return
	if input.menu_left_pressed or input.menu_up_pressed:
		menu_selection = (menu_selection + count - 1) % count
		play(SoundEffect.SELECT)
	elif input.menu_right_pressed or input.menu_down_pressed:
		menu_selection = (menu_selection + 1) % count
		play(SoundEffect.SELECT)
	elif input.confirm_pressed:
		_activate_options_item(menu_selection, from_pause)


func _activate_options_item(index: int, from_pause: bool = false) -> void:
	if index >= 0 and index < Data.options_action_count():
		controls.start_capture(index)
		play(SoundEffect.SELECT)
	elif index == Data.options_reset_index():
		controls.reset_defaults()
		play(SoundEffect.SELECT)
	elif index == Data.options_back_index():
		_leave_options_menu(from_pause)


func _leave_options_menu(from_pause: bool) -> void:
	if from_pause or pause_options_open:
		controls.cancel_capture()
		pause_options_open = false
		menu_selection = 0
		menu_hover = -1
		pause_selection = Data.PauseButton.OPTIONS
		pause_hover = -1
		play(SoundEffect.SELECT)
	else:
		_back_to_main_menu()


func _back_to_main_menu() -> void:
	controls.cancel_capture()
	menu_page = Data.MenuPage.MAIN
	menu_selection = 0
	menu_hover = -1
	menu_area_expanded = -1
	play(SoundEffect.SELECT)


func _open_menu_page(page: int) -> void:
	controls.cancel_capture()
	menu_page = page
	menu_selection = 0
	menu_hover = -1
	if page == Data.MenuPage.AREAS:
		menu_area_expanded = -1
	play(SoundEffect.SELECT)


func _activate_menu_button(index: int) -> void:
	match menu_page:
		Data.MenuPage.MAIN:
			match index:
				Data.MainMenuButton.PLAY:
					_open_menu_page(Data.MenuPage.PLAY)
				Data.MainMenuButton.MORE:
					_open_menu_page(Data.MenuPage.MORE)
				Data.MainMenuButton.QUIT:
					quit_confirmed = true
		Data.MenuPage.PLAY:
			match index:
				Data.PlayMenuButton.NEW_GAME:
					start_new_run()
				Data.PlayMenuButton.AREAS:
					_open_menu_page(Data.MenuPage.AREAS)
				Data.PlayMenuButton.BACK:
					_back_to_main_menu()
		Data.MenuPage.MORE:
			_activate_options_item(index)
		Data.MenuPage.AREAS:
			_activate_areas_menu_item(index)


func _step_areas_menu(input: InputState) -> void:
	var items: Array = Data.areas_menu_items(menu_area_expanded)
	var count: int = items.size()
	if count <= 0:
		return
	menu_selection = clampi(menu_selection, 0, count - 1)
	menu_hover = Data.areas_menu_item_at(input.pointer_pos, menu_area_expanded)
	if input.pointer_pressed and menu_hover >= 0:
		menu_selection = menu_hover
		_activate_areas_menu_item(menu_selection)
		return
	if input.pause_pressed:
		_open_menu_page(Data.MenuPage.PLAY)
		return
	if input.menu_left_pressed or input.menu_up_pressed:
		menu_selection = (menu_selection + count - 1) % count
		play(SoundEffect.SELECT)
	elif input.menu_right_pressed or input.menu_down_pressed:
		menu_selection = (menu_selection + 1) % count
		play(SoundEffect.SELECT)
	elif input.confirm_pressed:
		_activate_areas_menu_item(menu_selection)


func _activate_areas_menu_item(index: int) -> void:
	var items: Array = Data.areas_menu_items(menu_area_expanded)
	if index < 0 or index >= items.size():
		return
	var item: Dictionary = items[index]
	match str(item["type"]):
		"area":
			var area_index: int = int(item["area"])
			if menu_area_expanded == area_index:
				menu_area_expanded = -1
			else:
				menu_area_expanded = area_index
			# Keep selection on the same area header after expanding/collapsing.
			var new_items: Array = Data.areas_menu_items(menu_area_expanded)
			menu_selection = 0
			for i in range(new_items.size()):
				var it: Dictionary = new_items[i]
				if str(it["type"]) == "area" and int(it["area"]) == area_index:
					menu_selection = i
					break
			menu_hover = -1
			play(SoundEffect.SELECT)
		"level":
			start_level(int(item["checkpoint"]))
		"back":
			_open_menu_page(Data.MenuPage.PLAY)


func _step_paused(input: InputState) -> void:
	if pause_options_open:
		_step_options_menu(input, true)
		return
	pause_hover = Data.pause_button_at(input.pointer_pos)
	if input.quit_pressed:
		quit_confirmed = true
		return
	if input.pointer_pressed and pause_hover >= 0:
		pause_selection = pause_hover
		_activate_pause_selection()
		return
	if input.menu_left_pressed or input.menu_up_pressed:
		pause_selection = (pause_selection + Data.PAUSE_BUTTON_COUNT - 1) % Data.PAUSE_BUTTON_COUNT
		play(SoundEffect.SELECT)
	elif input.menu_right_pressed or input.menu_down_pressed:
		pause_selection = (pause_selection + 1) % Data.PAUSE_BUTTON_COUNT
		play(SoundEffect.SELECT)
	elif input.restart_pressed:
		_activate_pause_selection_at(Data.PauseButton.RESTART)
	elif input.pause_pressed:
		screen = Data.ScreenState.PLAYING
		play(SoundEffect.SELECT)
	elif input.confirm_pressed:
		_activate_pause_selection()


func _activate_pause_selection() -> void:
	_activate_pause_selection_at(pause_selection)


func _activate_pause_selection_at(index: int) -> void:
	match index:
		Data.PauseButton.RESUME:
			screen = Data.ScreenState.PLAYING
			play(SoundEffect.SELECT)
		Data.PauseButton.RESTART:
			screen = Data.ScreenState.PLAYING
			perform_respawn(true)
		Data.PauseButton.MAIN_MENU:
			return_to_title()
			play(SoundEffect.SELECT)
		Data.PauseButton.OPTIONS:
			pause_options_open = true
			controls.cancel_capture()
			menu_selection = 0
			menu_hover = -1
			pause_hover = -1
			play(SoundEffect.SELECT)
		Data.PauseButton.QUIT:
			quit_confirmed = true


func _clear_inventory_hover() -> void:
	inventory_hover_tab = -1
	inventory_hover_item = -1
	inventory_hover_equip = false
	inventory_hover_back = false
	inventory_hover_close = false


func _open_inventory() -> void:
	if player.sword_upgraded:
		player.emberbrand_owned = true
	if player.shield_upgraded:
		player.aegis_owned = true
	screen = Data.ScreenState.INVENTORY
	inventory_page = Data.InventoryPage.CHOICE
	inventory_menu_selection = 0
	inventory_menu_hover = -1
	inventory_slot = Data.EquipSlot.WEAPON
	inventory_item = equipment_current(Data.EquipSlot.WEAPON)
	_clear_inventory_hover()
	play(SoundEffect.SELECT)


func _close_inventory() -> void:
	screen = Data.ScreenState.PLAYING
	inventory_menu_hover = -1
	_clear_inventory_hover()
	play(SoundEffect.SELECT)


func _back_to_inventory_menu() -> void:
	inventory_page = Data.InventoryPage.CHOICE
	inventory_menu_selection = 0
	inventory_menu_hover = -1
	_clear_inventory_hover()
	play(SoundEffect.SELECT)


func _choose_inventory_page(index: int) -> void:
	if index == 0:
		inventory_page = Data.InventoryPage.INVENTORY
		inventory_slot = Data.EquipSlot.WEAPON
		inventory_item = equipment_current(Data.EquipSlot.WEAPON)
		_clear_inventory_hover()
		play(SoundEffect.SELECT)
	elif index == 1:
		inventory_page = Data.InventoryPage.STATS
		inventory_hover_close = false
		play(SoundEffect.SELECT)


func _step_inventory_choice(input: InputState) -> void:
	var count: int = Data.INVENTORY_MENU_OPTIONS.size()
	inventory_menu_hover = Data.inventory_menu_at(input.pointer_pos)
	if input.pointer_pressed:
		if inventory_menu_hover >= 0:
			inventory_menu_selection = inventory_menu_hover
			_choose_inventory_page(inventory_menu_selection)
			return
	if input.inventory_pressed or input.pause_pressed:
		_close_inventory()
		return
	if input.menu_left_pressed or input.menu_up_pressed:
		inventory_menu_selection = (inventory_menu_selection + count - 1) % count
		play(SoundEffect.SELECT)
	elif input.menu_right_pressed or input.menu_down_pressed:
		inventory_menu_selection = (inventory_menu_selection + 1) % count
		play(SoundEffect.SELECT)
	elif input.confirm_pressed:
		_choose_inventory_page(inventory_menu_selection)


func _step_inventory_stats(input: InputState) -> void:
	inventory_hover_close = Data.inventory_close_rect().has_point(input.pointer_pos)
	if input.pointer_pressed and inventory_hover_close:
		_close_inventory()
		return
	if input.inventory_pressed or input.pause_pressed:
		_close_inventory()


func _select_inventory_tab(slot: int) -> void:
	if slot < 0 or slot >= Data.EQUIP_SLOT_COUNT:
		return
	inventory_slot = slot
	inventory_item = equipment_current(slot)
	var options: Array = equipment_options(slot)
	if not options.has(inventory_item) and not options.is_empty():
		inventory_item = int(options[0])


func _equip_inventory_selection() -> bool:
	if inventory_item == equipment_current(inventory_slot):
		play(SoundEffect.DENY_SOFT)
		return false
	if not equipment_options(inventory_slot).has(inventory_item):
		play(SoundEffect.DENY_SOFT)
		return false
	_equip_item(inventory_slot, inventory_item)
	play(SoundEffect.SELECT)
	return true


func _cycle_inventory_selection(dir: int) -> void:
	var options: Array = equipment_options(inventory_slot)
	if options.size() <= 1:
		play(SoundEffect.DENY_SOFT)
		return
	var idx: int = options.find(inventory_item)
	if idx < 0:
		idx = 0
	else:
		idx = (idx + dir + options.size()) % options.size()
	inventory_item = int(options[idx])
	play(SoundEffect.SELECT)


func _step_inventory(input: InputState) -> void:
	if inventory_page == Data.InventoryPage.CHOICE:
		_step_inventory_choice(input)
		return
	if inventory_page == Data.InventoryPage.STATS:
		_step_inventory_stats(input)
		return
	_clear_inventory_hover()
	var pos: Vector2 = input.pointer_pos
	var hovered_tab: int = Data.inventory_tab_at(pos)
	var hovered_grid: int = Data.inventory_grid_at(pos)
	var options: Array = equipment_options(inventory_slot)
	inventory_hover_tab = hovered_tab
	inventory_hover_equip = Data.inventory_equip_rect().has_point(pos)
	inventory_hover_back = Data.inventory_back_rect().has_point(pos)
	inventory_hover_close = Data.inventory_close_rect().has_point(pos)
	if hovered_grid >= 0 and hovered_grid < options.size():
		inventory_hover_item = int(options[hovered_grid])
	if input.pointer_pressed:
		if inventory_hover_close:
			_close_inventory()
			return
		if inventory_hover_back:
			_back_to_inventory_menu()
			return
		if inventory_hover_equip:
			_equip_inventory_selection()
			return
		if hovered_tab >= 0:
			if hovered_tab != inventory_slot:
				_select_inventory_tab(hovered_tab)
				play(SoundEffect.SELECT)
			elif inventory_item != equipment_current(hovered_tab):
				# Clicking the active tab snaps selection back to what is equipped.
				inventory_item = equipment_current(hovered_tab)
				play(SoundEffect.SELECT)
			return
		if hovered_grid >= 0:
			if hovered_grid < options.size():
				var clicked_item: int = int(options[hovered_grid])
				if clicked_item == inventory_item:
					# A second click on the selected square equips it.
					_equip_inventory_selection()
				else:
					inventory_item = clicked_item
					play(SoundEffect.SELECT)
			else:
				play(SoundEffect.DENY_SOFT)
			return
	if input.inventory_pressed or input.pause_pressed:
		_close_inventory()
		return
	if input.menu_left_pressed:
		_select_inventory_tab((inventory_slot + Data.EQUIP_SLOT_COUNT - 1) % Data.EQUIP_SLOT_COUNT)
		play(SoundEffect.SELECT)
	elif input.menu_right_pressed:
		_select_inventory_tab((inventory_slot + 1) % Data.EQUIP_SLOT_COUNT)
		play(SoundEffect.SELECT)
	elif input.menu_up_pressed:
		_cycle_inventory_selection(-1)
	elif input.menu_down_pressed:
		_cycle_inventory_selection(1)
	elif input.confirm_pressed:
		_equip_inventory_selection()


func equipment_current(slot: int) -> int:
	match slot:
		Data.EquipSlot.WEAPON:
			return equipped_weapon_kind()
		Data.EquipSlot.SHIELD:
			return equipped_shield_kind()
		Data.EquipSlot.ARMOR:
			return player.armor
	return 0


func equipped_shield_kind() -> int:
	if not player.shield_equipped:
		return Data.ShieldKind.NO_SHIELD
	return Data.ShieldKind.AEGIS_CORE if player.shield_upgraded else Data.ShieldKind.PLAIN_SHIELD


func equipment_options(slot: int) -> Array:
	match slot:
		Data.EquipSlot.WEAPON:
			var weapons: Array = [Data.WeaponKind.FIST]
			weapons.append(Data.WeaponKind.WORN_BLADE)
			if player.emberbrand_owned or player.sword_upgraded:
				weapons.append(Data.WeaponKind.EMBERBRAND)
			return weapons
		Data.EquipSlot.SHIELD:
			var shields: Array = [Data.ShieldKind.NO_SHIELD]
			shields.append(Data.ShieldKind.PLAIN_SHIELD)
			if player.aegis_owned or player.shield_upgraded:
				shields.append(Data.ShieldKind.AEGIS_CORE)
			return shields
		Data.EquipSlot.ARMOR:
			var armors: Array = [Data.ArmorKind.NO_ARMOR]
			armors.append(Data.ArmorKind.GARB)
			if player.mail_owned or player.armor == Data.ArmorKind.MAIL:
				armors.append(Data.ArmorKind.MAIL)
			if player.plate_owned or player.armor == Data.ArmorKind.PLATE:
				armors.append(Data.ArmorKind.PLATE)
			return armors
	return []


func _equip_item(slot: int, item: int) -> void:
	match slot:
		Data.EquipSlot.WEAPON:
			player.sword_upgraded = item == Data.WeaponKind.EMBERBRAND
			player.fist_equipped = item == Data.WeaponKind.FIST
			if item == Data.WeaponKind.EMBERBRAND:
				player.emberbrand_owned = true
		Data.EquipSlot.SHIELD:
			match item:
				Data.ShieldKind.NO_SHIELD:
					player.shield_upgraded = false
					player.shield_equipped = false
					player.blocking = false
				Data.ShieldKind.AEGIS_CORE:
					player.shield_upgraded = true
					player.shield_equipped = true
					player.aegis_owned = true
				_:
					player.shield_upgraded = false
					player.shield_equipped = true
		Data.EquipSlot.ARMOR:
			_equip_armor(item)


func _equip_armor(index: int) -> void:
	if index != Data.ArmorKind.NO_ARMOR:
		index = clampi(index, 0, Data.ARMOR_COUNT - 1)
	if index == player.armor:
		return
	# Armor changes Protection only; heart capacity stays fixed.
	player.armor = index


func _wants_quit(input: InputState) -> bool:
	if quit_confirmed:
		return true
	return input.pause_pressed and screen == Data.ScreenState.ENDING


func step_ending(input: InputState, dt: float) -> void:
	ending_timer += dt
	update_particles(dt)
	if (input.confirm_pressed or input.pointer_pressed) and ending_timer > 0.6:
		start_new_run()


func step_playing(input: InputState, dt: float) -> void:
	run_time += dt
	update_messaging(dt)
	update_shake(dt)
	if fade_in > 0.0:
		fade_in = maxf(0.0, fade_in - dt)
	if boss.state == BossState.DYING:
		update_dying_boss(dt)
		update_particles(dt)
		update_camera(dt)
		return
	if player.dead:
		player.death_timer += dt
		update_particles(dt)
		update_shake(dt)
		if player.death_timer >= 1.55:
			perform_respawn(false)
		return
	if input.inventory_pressed:
		_open_inventory()
		return
	if input.pause_pressed:
		screen = Data.ScreenState.PAUSED
		pause_selection = Data.PauseButton.RESUME
		pause_hover = -1
		play(SoundEffect.SELECT)
		return
	if hitstop > 0.0:
		hitstop -= dt
		return
	var prev_player_y: float = player.pos.y
	update_player(input, dt)
	if player.dead:
		update_particles(dt)
		update_shake(dt)
		return
	# Room changes never lock input; they only begin a gentle camera/visual
	# handoff while the knight keeps walking or falling naturally.
	check_room_transition(prev_player_y)
	if transition_active:
		update_transition(dt)
	else:
		update_camera(dt)
	handle_ward_and_hints()
	handle_pickups()
	handle_checkpoint(input)
	update_enemies(dt)
	update_boss(dt)
	if screen == Data.ScreenState.ENDING:
		return
	update_projectiles(dt)
	check_boss_trigger()
	check_zone_change()
	update_particles(dt)
	update_spikes()
	boss.hp_chip += (float(boss.hp) - boss.hp_chip) * minf(1.0, dt * 4.0)


func update_messaging(dt: float) -> void:
	if zone_banner_timer > 0.0:
		zone_banner_timer = maxf(0.0, zone_banner_timer - dt)
	if big_banner_timer > 0.0:
		big_banner_timer = maxf(0.0, big_banner_timer - dt)
	if toast_timer > 0.0:
		toast_timer = maxf(0.0, toast_timer - dt)
	if hint_cooldown > 0.0:
		hint_cooldown -= dt
	if ward_hint_cooldown > 0.0:
		ward_hint_cooldown -= dt
	if wall_hint_cooldown > 0.0:
		wall_hint_cooldown -= dt
	if guard_break_toast_cooldown > 0.0:
		guard_break_toast_cooldown -= dt


func show_toast(text: String, duration: float = 2.6) -> void:
	toast_text = text
	toast_timer = duration
	toast_duration = duration


func show_big_banner(title: String, lines: Array, color: Color, duration: float = 4.4) -> void:
	big_banner_title = title
	big_banner_lines = lines
	big_banner_color = color
	big_banner_timer = duration
	big_banner_duration = duration


func show_zone(zone: int) -> void:
	zone_banner_title = Data.zone_title(zone)
	zone_banner_subtitle = Data.zone_subtitle(zone)
	zone_banner_timer = zone_banner_duration


# MARK: Camera & shake

func clamp_camera_x(x: float) -> float:
	var a: Dictionary = Data.ROOM_CAMERA[current_room]
	return clampf(x, a.min_x, a.max_x)


func clamp_camera_y(y: float) -> float:
	var a: Dictionary = Data.ROOM_CAMERA[current_room]
	return clampf(y, a.min_y, a.max_y)


func room_camera_target(room_id: int, pos: Vector2, facing: int) -> Vector2:
	var a: Dictionary = Data.ROOM_CAMERA[room_id]
	if room_id == Data.Room.APPROACH and ((boss.active and (boss.alive or boss.state == BossState.DYING)) or screen == Data.ScreenState.ENDING):
		return Vector2(a.max_x, 284.0)
	var tx: float = clampf(pos.x + float(facing) * 22.0 - float(Data.WIDTH) * 0.5, a.min_x, a.max_x)
	var ty: float = clampf(pos.y - 166.0, a.min_y, a.max_y)
	return Vector2(tx, ty)


func update_camera(dt: float, snap: bool = false) -> void:
	var target: Vector2 = room_camera_target(current_room, player.pos, player.facing)
	if snap:
		camera = target
		return
	var k: float = 1.0 - exp(-(6.5 if boss.active else 8.0) * dt)
	camera.x += (target.x - camera.x) * k
	camera.y += (target.y - camera.y) * k


static func transition_ease(t: float) -> float:
	# Smootherstep: zero velocity and acceleration at both ends.
	var x: float = clampf(t, 0.0, 1.0)
	return x * x * x * (x * (x * 6.0 - 15.0) + 10.0)


func add_shake(magnitude: float, duration: float = 0.22) -> void:
	if magnitude >= shake_mag or shake_time <= 0.0:
		shake_mag = magnitude
		shake_time = duration
		shake_duration = duration


func update_shake(dt: float) -> void:
	if shake_time > 0.0:
		shake_time = maxf(0.0, shake_time - dt)
		var strength: float = shake_mag * (shake_time / maxf(0.001, shake_duration))
		shake_offset = Vector2(float(rng.int_range(-100, 100)) / 100.0 * strength, float(rng.int_range(-100, 100)) / 100.0 * strength)
	else:
		shake_offset = Vector2.ZERO
		shake_mag = 0.0


func camera_shake_x() -> int:
	return roundi(camera.x + shake_offset.x)


func camera_shake_y() -> int:
	return roundi(camera.y + shake_offset.y)


# MARK: Zone & boss trigger

func check_boss_trigger() -> void:
	if boss_defeated or boss.active or boss.state != BossState.DORMANT:
		return
	if player.pos.x >= ARENA_TRIGGER_X and player.pos.x < ARENA_MAX_X + 30.0 and player.pos.y <= ARENA_FLOOR_Y + 2.0:
		start_boss_fight()


func start_boss_fight() -> void:
	boss.active = true
	boss.alive = true
	boss.state = BossState.INTRO
	boss.timer = 1.65
	boss.state_time = 0.0
	boss.facing = -1
	boss.idle_cooldown = 0.5
	boss.last_move = -1
	if boss.pos.x < ARENA_MIN_X + 80.0:
		boss.pos.x = 1600.0
	boss.pos.y = ARENA_FLOOR_Y
	map.set_arena_gate(true)
	add_shake(7.0, 0.5)
	show_big_banner("THE HOLLOW KING", ["LAST WARDEN OF THE EMBER CROWN"], Data.rgb(0xFF6B4A), 2.8)
	zone_banner_timer = 0.0
	burst(Vector2(boss.pos.x, boss.pos.y - 28.0), 26, [Data.rgb(0xFF6B4A), Data.rgb(0xFFB347), Data.rgb(0x7A2A4A)], 30.0, 120.0, 0.5, 1.1, 1, 2, 60.0, ParticleKind.EMBER)
	play(SoundEffect.BOSS_ROAR)


func check_zone_change() -> void:
	var z: int = Data.zone_for_player(player.pos.x, player.pos.y)
	bg_zone = z
	# Hold the zone title until the soft camera/background handoff finishes so
	# entering a new room feels continuous rather than interrupted.
	if transition_active:
		return
	if last_zone == -1 or last_zone != z:
		last_zone = z
		if not boss.active and big_banner_timer <= 0.0 and zone_banner_timer <= 0.0:
			show_zone(z)


# MARK: Separate areas & sliding transitions

func gate1_broken() -> bool:
	return map.raw_tile(36, 28) == Data.Tile.EMPTY and map.raw_tile(37, 28) == Data.Tile.EMPTY


func gate2_broken() -> bool:
	return map.raw_tile(56, 28) == Data.Tile.EMPTY and map.raw_tile(57, 28) == Data.Tile.EMPTY


func gate3_broken() -> bool:
	return map.raw_tile(63, 28) == Data.Tile.EMPTY and map.raw_tile(64, 28) == Data.Tile.EMPTY


func enemy_room(e: EnemyData) -> int:
	return Data.room_for_position(e.home.x, e.home.y)


func checkpoint_room(cp: Checkpoint) -> int:
	return Data.room_for_position(cp.shrine_x, cp.floor_y - 1.0)


func item_room(it: WorldItem) -> int:
	return Data.room_for_position(it.x, it.y)


func mote_room(m: EmberMote) -> int:
	return Data.room_for_position(m.x, m.y)


# Backwards-compatible names for tools/tests that still ask for the macro area.
func enemy_area(e: EnemyData) -> int:
	return Data.ROOM_AREA[enemy_room(e)]


func checkpoint_area(cp: Checkpoint) -> int:
	return Data.ROOM_AREA[checkpoint_room(cp)]


func item_area(it: WorldItem) -> int:
	return Data.ROOM_AREA[item_room(it)]


func mote_area(m: EmberMote) -> int:
	return Data.ROOM_AREA[mote_room(m)]


func transition_visual_mix() -> float:
	return clampf(lerpf(transition_visual_start, 1.0, transition_ease(transition_t)), 0.0, 1.0)


func start_transition(to_room: int, dir: Vector2i) -> void:
	# Seamless handoff: the destination room becomes active immediately and the
	# knight keeps full control. No scripted walk, no input lock, no teleport.
	# A single gentle camera/background blend absorbs the room change.
	# If the player doubles back mid-blend, continue from the current visual
	# mix so the background/covers never pop.
	if transition_active:
		transition_visual_start = clampf(1.0 - transition_visual_mix(), 0.0, 1.0)
	else:
		transition_visual_start = 0.0
	var from_room: int = current_room
	transition_active = true
	transition_t = 0.0
	transition_from_room = from_room
	transition_to_room = to_room
	transition_dir = dir
	transition_start_camera = camera
	current_room = to_room
	current_area = Data.ROOM_AREA[current_room]
	shake_time = 0.0
	shake_mag = 0.0
	shake_offset = Vector2.ZERO
	# Enemy projectiles from the old room are dismissed softly.
	var kept: Array = []
	for pr in projectiles:
		if pr.friendly:
			kept.append(pr)
		else:
			spawn_puff(pr.pos, Data.rgb(0xFF8A4A))
	projectiles = kept


func update_transition(dt: float) -> void:
	# Camera and visual blend only; player physics/input run normally elsewhere.
	transition_t = minf(1.0, transition_t + dt / maxf(0.01, transition_duration))
	var dest: Vector2 = room_camera_target(transition_to_room, player.pos, player.facing)
	camera = transition_start_camera.lerp(dest, transition_ease(transition_t))
	if transition_t >= 1.0:
		_complete_transition()


func _complete_transition() -> void:
	transition_active = false
	transition_t = 0.0
	transition_dir = Vector2i.ZERO
	transition_visual_start = 0.0
	current_room = transition_to_room
	current_area = Data.ROOM_AREA[current_room]
	bg_zone = Data.zone_for_player(player.pos.x, player.pos.y)


func surface_floor_under(x: float) -> bool:
	var c0: int = floori((x - player.w * 0.5 + 1.0) / 16.0)
	var c1: int = floori((x + player.w * 0.5 - 1.0) / 16.0)
	for c in range(c0, c1 + 1):
		if map.is_solid(c, 30):
			return true
	return false


func check_room_transition(prev_y: float) -> bool:
	if not auto_transitions:
		return false
	var p: PlayerData = player
	var on_surface: bool = p.pos.y <= 486.0
	if current_room == Data.Room.GATEHOUSE:
		if on_surface:
			if gate1_broken():
				if p.pos.x >= 578.0 and p.pos.x < 700.0:
					start_transition(Data.Room.RAMPARTS, Vector2i(1, 0))
					return true
			elif p.pos.x > 575.0:
				p.pos.x = 575.0
		# Open shaft down to the Catacombs.
		if prev_y <= 486.0 and p.pos.y > 486.0 and p.pos.x >= 340.0 and p.pos.x <= 430.0:
			start_transition(Data.Room.CATACOMBS, Vector2i(0, 1))
			return true
	elif current_room == Data.Room.CATACOMBS:
		# Only transition once the knight has actually cleared the shaft and is
		# above solid surface ground; jumping straight up simply falls back.
		if p.pos.y <= 480.5 and surface_floor_under(p.pos.x):
			start_transition(Data.Room.GATEHOUSE, Vector2i(0, -1))
			return true
	elif current_room == Data.Room.RAMPARTS:
		if on_surface:
			if gate1_broken():
				if p.pos.x <= 574.0 and p.pos.x > 500.0:
					start_transition(Data.Room.GATEHOUSE, Vector2i(-1, 0))
					return true
			elif p.pos.x < 609.0:
				p.pos.x = 609.0
			if gate3_broken():
				if p.pos.x >= 1042.0 and p.pos.x < 1120.0:
					start_transition(Data.Room.APPROACH, Vector2i(1, 0))
					return true
			elif p.pos.x > 1007.0:
				p.pos.x = 1007.0
		if gate2_broken() and prev_y <= 486.0 and p.pos.y > 486.0 and p.pos.x >= 880.0 and p.pos.x <= 945.0:
			start_transition(Data.Room.RELIQUARY, Vector2i(0, 1))
			return true
	elif current_room == Data.Room.RELIQUARY:
		if gate2_broken() and p.pos.y <= 480.5 and surface_floor_under(p.pos.x):
			start_transition(Data.Room.RAMPARTS, Vector2i(0, -1))
			return true
	elif current_room == Data.Room.APPROACH:
		if on_surface:
			if gate3_broken():
				if p.pos.x <= 1038.0 and p.pos.x > 950.0:
					start_transition(Data.Room.RAMPARTS, Vector2i(-1, 0))
					return true
			elif p.pos.x < 1041.0:
				p.pos.x = 1041.0
	return false


# MARK: Player update

func update_player(input: InputState, dt: float) -> void:
	player.anim_time += dt
	if player.attack_cooldown > 0.0: player.attack_cooldown = maxf(0.0, player.attack_cooldown - dt)
	if player.dodge_cooldown > 0.0: player.dodge_cooldown = maxf(0.0, player.dodge_cooldown - dt)
	if player.i_frames > 0.0: player.i_frames = maxf(0.0, player.i_frames - dt)
	if player.hurt_timer > 0.0: player.hurt_timer = maxf(0.0, player.hurt_timer - dt)
	if player.block_flash > 0.0: player.block_flash = maxf(0.0, player.block_flash - dt)
	if player.guard_flash > 0.0: player.guard_flash = maxf(0.0, player.guard_flash - dt)
	if player.drop_timer > 0.0: player.drop_timer = maxf(0.0, player.drop_timer - dt)
	if player.guard_broken > 0.0:
		player.guard_broken = maxf(0.0, player.guard_broken - dt)
		if player.guard_broken == 0.0:
			player.guard_meter = 40.0
			player.guard_regen_delay = 0.2
	if player.guard_regen_delay > 0.0:
		player.guard_regen_delay = maxf(0.0, player.guard_regen_delay - dt)
	elif not player.blocking and player.guard_broken <= 0.0:
		player.guard_meter = minf(100.0, player.guard_meter + 36.0 * dt)

	if input.heal_pressed:
		use_ember_mote()
	if input.jump_pressed: player.jump_buffer = 0.12
	if input.attack_pressed: player.attack_buffer = 0.14
	player.jump_buffer = maxf(0.0, player.jump_buffer - dt)
	player.attack_buffer = maxf(0.0, player.attack_buffer - dt)
	if player.on_ground:
		player.coyote = 0.10
		if player.air_dodge_used and player.dodge_timer <= 0.0:
			player.air_dodge_used = false
	else:
		player.coyote = maxf(0.0, player.coyote - dt)

	var move_input: int = (1 if input.right else 0) - (1 if input.left else 0)
	var can_control: bool = player.hurt_timer <= 0.0
	if input.dodge_pressed and can_control and player.dodge_cooldown <= 0.0 and player.dodge_timer <= 0.0 and (player.on_ground or not player.air_dodge_used):
		start_dodge(move_input if move_input != 0 else player.facing)
	if player.dodge_timer > 0.0 and player.dodge_timer - dt <= 0.0:
		player.dodge_timer = 0.0
		player.vel.x = float(player.dodge_dir) * 92.0
		player.vel.y = 0.0
		player.dodge_cooldown = maxf(player.dodge_cooldown, 0.12)
		spawn_dust(Vector2(player.pos.x, player.pos.y), 3, -player.dodge_dir)
	elif player.dodge_timer > 0.0:
		player.dodge_timer = maxf(0.0, player.dodge_timer - dt)

	var dodging: bool = player.dodge_timer > 0.0
	var want_block: bool = input.block_held and player.shield_equipped and player.on_ground and player.guard_broken <= 0.0 and not dodging and player.hurt_timer <= 0.0
	if dodging:
		player.blocking = false
		player.attack_buffer = 0.0
	elif want_block:
		if not player.blocking:
			player.blocking = true
			spawn_dust(Vector2(player.pos.x, player.pos.y), 2, 0)
		if move_input != 0:
			player.facing = move_input
		player.attack_buffer = 0.0
	else:
		player.blocking = false
	if not dodging and not player.blocking and player.guard_broken <= 0.0 and player.hurt_timer <= 0.0 and player.attack_buffer > 0.0 and player.attack_cooldown <= 0.0:
		start_attack()
	if not dodging and not player.blocking and player.attack_timer <= 0.0 and player.hurt_timer <= 0.0 and move_input != 0:
		player.facing = move_input

	# Pressing / holding Down drops through one-way platforms. The latch makes
	# sure holding Down does not chain through several platforms at once.
	if not input.down:
		player.down_drop_latched = false
	if input.down and not player.down_drop_latched and not dodging and not player.blocking and player.hurt_timer <= 0.0 and player.on_ground and is_standing_on_platform_only():
		start_platform_drop()
		player.down_drop_latched = true

	if player.jump_buffer > 0.0 and player.coyote > 0.0 and not dodging and not player.blocking and player.hurt_timer <= 0.0:
		if input.down and player.on_ground and is_standing_on_platform_only():
			start_platform_drop()
			player.down_drop_latched = true
		else:
			player.vel.y = -player_jump_speed()
			player.on_ground = false
			player.coyote = 0.0
			player.jump_buffer = 0.0
			player.jump_cut_available = true
			spawn_dust(Vector2(player.pos.x, player.pos.y), 4, 0)
			play(SoundEffect.JUMP)
	if player.jump_cut_available:
		if not input.jump_held and player.vel.y < -150.0:
			player.vel.y = -150.0
			player.jump_cut_available = false
		elif player.vel.y >= 0.0:
			player.jump_cut_available = false

	if dodging:
		player.vel.x = float(player.dodge_dir) * DODGE_SPEED
		player.vel.y = 0.0
	else:
		if player.hurt_timer > 0.0:
			player.vel.x *= exp(-3.2 * dt)
		else:
			var move_speed: float = player_move_speed()
			var attack_move_speed: float = move_speed * (46.0 / MOVE_SPEED)
			var max_speed: float = 0.0 if player.blocking else float(move_input) * (attack_move_speed if (player.attack_timer > 0.0 and player.on_ground) else move_speed)
			var accel: float
			if player.on_ground:
				accel = GROUND_FRICTION if max_speed == 0.0 else GROUND_ACCEL
			else:
				accel = AIR_FRICTION if max_speed == 0.0 else AIR_ACCEL
			if player.vel.x < max_speed:
				player.vel.x = minf(max_speed, player.vel.x + accel * dt)
			elif player.vel.x > max_speed:
				player.vel.x = maxf(max_speed, player.vel.x - accel * dt)
		player.vel.y += GRAVITY * dt
		if player.vel.y > MAX_FALL:
			player.vel.y = MAX_FALL

	var fall_speed_before: float = player.vel.y
	var res: World.BodyResult = World.move_body(player.pos, player.vel, player.w, player.h, dt, map, true, player.drop_timer > 0.0)
	player.pos = res.pos
	player.vel = res.vel
	if res.hit_wall and dodging:
		player.dodge_timer = 0.0
		player.vel.x = 0.0
		spawn_dust(Vector2(player.pos.x + float(player.dodge_dir) * 5.0, player.pos.y), 3, -player.dodge_dir)
	if dodging:
		if not res.on_ground:
			if not (player.on_ground and player.drop_timer <= 0.0):
				player.on_ground = res.on_ground
	else:
		player.on_ground = res.on_ground
	if res.landed:
		player.air_dodge_used = false
		player.jump_cut_available = false
		if fall_speed_before > 240.0:
			spawn_dust(Vector2(player.pos.x, player.pos.y), 6, 0)
	if res.hit_ceiling:
		player.jump_cut_available = false
	var max_x: float = float(Data.MAP_WIDTH * Data.TILE) - player.w * 0.5
	player.pos.x = clampf(player.pos.x, player.w * 0.5, max_x)
	if dodging and player.dodge_timer == 0.0 and player.on_ground:
		player.on_ground = true

	if player.on_ground and absf(player.vel.x) > 60.0 and not dodging:
		player.step_dust_timer -= dt
		if player.step_dust_timer <= 0.0:
			player.step_dust_timer = 0.18
			spawn_dust(Vector2(player.pos.x - float(player.facing) * 4.0, player.pos.y), 1, -player.facing)

	if player.attack_timer > 0.0:
		player.attack_timer = maxf(0.0, player.attack_timer - dt)
		var elapsed: float = player.attack_elapsed()
		var time_scale: float = player.attack_duration / Data.ATTACK_BASE_DURATION
		if elapsed >= Data.ATTACK_HIT_START * time_scale and elapsed <= Data.ATTACK_HIT_END * time_scale:
			process_sword_hits()
	check_player_spikes()


func start_platform_drop() -> void:
	player.drop_timer = 0.085
	player.pos.y += 1.5
	player.on_ground = false
	player.coyote = 0.0
	player.jump_buffer = 0.0
	player.vel.y = 50.0
	spawn_dust(Vector2(player.pos.x, player.pos.y), 4, 0)
	play(SoundEffect.DODGE)


func is_standing_on_platform_only() -> bool:
	var T := 16.0
	var row := floori((player.pos.y + 2.0) / T)
	var c0 := floori((player.pos.x - player.w * 0.5 + 1.0) / T)
	var c1 := floori((player.pos.x + player.w * 0.5 - 1.0) / T)
	var has_platform := false
	for c in range(c0, c1 + 1):
		if map.raw_tile(c, row) == Data.Tile.PLATFORM:
			has_platform = true
		if map.is_solid(c, row):
			return false
	return has_platform


func start_dodge(dir: int) -> void:
	player.dodge_dir = player.facing if dir == 0 else dir
	player.facing = player.dodge_dir
	player.dodge_timer = player.dodge_duration
	player.dodge_cooldown = 0.46
	player.blocking = false
	player.attack_timer = 0.0
	player.air_dodge_used = true
	player.vel.y = 0.0
	burst(Vector2(player.pos.x, player.pos.y - 8.0), 5, [Data.rgb(0x8E86B5), Data.rgb(0x4A456C)], 12.0, 42.0, 0.16, 0.3, 1, 2, 0.0, ParticleKind.DUST)
	play(SoundEffect.DODGE)


func equipped_weapon_kind() -> int:
	if player.fist_equipped:
		return Data.WeaponKind.FIST
	return Data.WeaponKind.EMBERBRAND if player.sword_upgraded else Data.WeaponKind.WORN_BLADE


func weapon_attack_speed() -> float:
	var speed: float = Data.weapon_attack_speed(equipped_weapon_kind())
	if not player.shield_equipped:
		speed += Data.NO_SHIELD_ATTACK_SPEED_BONUS
	if player.armor == Data.ArmorKind.NO_ARMOR:
		speed += Data.NO_ARMOR_ATTACK_SPEED_BONUS
	return speed


func player_move_speed() -> float:
	var speed: float = MOVE_SPEED
	if player.armor == Data.ArmorKind.NO_ARMOR:
		speed *= Data.NO_ARMOR_MOVE_SPEED_MULT
	return speed


func player_jump_speed() -> float:
	var speed: float = JUMP_SPEED
	if player.armor == Data.ArmorKind.NO_ARMOR:
		speed *= Data.NO_ARMOR_JUMP_SPEED_MULT
	return speed


func start_attack() -> void:
	var speed: float = maxf(0.01, weapon_attack_speed())
	player.attack_duration = Data.ATTACK_BASE_DURATION / speed
	player.attack_timer = player.attack_duration
	player.attack_cooldown = Data.ATTACK_BASE_COOLDOWN / speed
	player.attack_buffer = 0.0
	player.attack_hit_enemies.clear()
	player.attack_hit_boss = false
	player.attack_serial += 1
	play(SoundEffect.ATTACK)


func weapon_range_level() -> float:
	return float(Data.WEAPON_RANGE[equipped_weapon_kind()])


func weapon_range_px() -> float:
	return float(Data.WEAPON_RANGE_PX[equipped_weapon_kind()])


func sword_hitbox() -> World.RectD:
	var range_px: float = weapon_range_px()
	var kind: int = equipped_weapon_kind()
	var height: float = 30.0 if kind == Data.WeaponKind.EMBERBRAND else (24.0 if kind == Data.WeaponKind.FIST else 28.0)
	if player.facing > 0:
		return World.RectD.new(player.pos.x + player.w * 0.5 - 3.0, player.pos.y - height - 3.0, range_px, height)
	return World.RectD.new(player.pos.x - player.w * 0.5 + 3.0 - range_px, player.pos.y - height - 3.0, range_px, height)


func weapon_damage_split() -> Dictionary:
	var kind: int = equipped_weapon_kind()
	return {
		"physical": float(Data.WEAPON_PHYSICAL[kind]),
		"magical": float(Data.WEAPON_MAGICAL[kind]),
	}


func process_sword_hits() -> void:
	var hb: World.RectD = sword_hitbox()
	var split: Dictionary = weapon_damage_split()
	var phys: float = float(split["physical"])
	var mag: float = float(split["magical"])
	var hit_enemy_or_boss := false
	for i in range(enemies.size()):
		var e: EnemyData = enemies[i]
		if e.is_gone or e.state == EnemyState.DEAD or enemy_room(e) != current_room:
			continue
		if player.hit_enemy(e.id):
			continue
		if hb.intersects(enemy_body_box(e)):
			player.attack_hit_enemies.append(e.id)
			damage_enemy_split(i, phys, mag, player.pos.x)
			hit_enemy_or_boss = true
	if boss.can_be_hit() and not player.attack_hit_boss and hb.intersects(boss.box().inset(1.0, 1.0)):
		player.attack_hit_boss = true
		damage_boss_split(phys, mag, false)
		hit_enemy_or_boss = true
	var overlapped: Array = map.tiles_overlapping(hb)
	for t in overlapped:
		if t.tile == Data.Tile.CRACKED:
			if player.sword_upgraded:
				var removed: Array = map.shatter_cracked(t.col, t.row)
				if not removed.is_empty():
					on_cracked_broken(removed)
			elif wall_hint_cooldown <= 0.0:
				wall_hint_cooldown = 2.6
				spawn_clang(Vector2(float(t.col) * 16.0 + (0.0 if player.facing > 0 else 16.0), player.pos.y - 12.0), Data.rgb(0xFFD28A))
				add_shake(1.5)
				show_toast("CRACKED STONE. A SHARPER BLADE COULD SUNDER IT.", 2.6)
				play(SoundEffect.DENY_SOFT)
		elif t.tile == Data.Tile.WARD:
			if ward_hint_cooldown <= 0.0:
				ward_hint_cooldown = 2.4
				spawn_clang(Vector2(player.pos.x + float(player.facing) * 16.0, player.pos.y - 12.0), Data.rgb(0xFF6BDB))
				add_shake(1.5)
				if player.shield_upgraded:
					show_toast("STEEL CANNOT UNMAKE A HEX WARD. RAISE THE AEGIS [K]!", 2.8)
				else:
					show_toast("STEEL IS NOTHING TO A HEX WARD.", 2.4)
				play(SoundEffect.DENY)
	if hit_enemy_or_boss:
		hitstop = maxf(hitstop, 0.035)
		add_shake(1.4, 0.12)


func on_cracked_broken(removed: Array) -> void:
	for cr in removed:
		var center := Vector2(float(cr.x) * 16.0 + 8.0, float(cr.y) * 16.0 + 8.0)
		burst(center, 5, [Data.rgb(0x8A6A72), Data.rgb(0x5A4350), Data.rgb(0xFFB057)], 25.0, 80.0, 0.3, 0.6, 1, 2, 240.0, ParticleKind.DEBRIS)
	add_shake(4.5, 0.3)
	hitstop = maxf(hitstop, 0.06)
	play(SoundEffect.SHATTER)


func handle_ward_and_hints() -> void:
	var p: PlayerData = player
	var T := 16.0
	var has_near_ward := false
	var near_ward := Vector2i.ZERO
	var min_dist := 999.0
	var probe_cols := [floori((p.pos.x - 24.0) / T), floori(p.pos.x / T), floori((p.pos.x + 24.0) / T)]
	var probe_rows := [floori((p.pos.y - 30.0) / T), floori((p.pos.y - 14.0) / T), floori((p.pos.y - 2.0) / T)]
	for r in probe_rows:
		for c in probe_cols:
			if map.raw_tile(c, r) == Data.Tile.WARD:
				var cx := float(c) * T + 8.0
				var cy := float(r) * T + 8.0
				var d: float = absf(cx - p.pos.x) + absf(cy - (p.pos.y - 12.0))
				if d < min_dist:
					min_dist = d
					has_near_ward = true
					near_ward = Vector2i(c, r)
	if not has_near_ward:
		return
	var wc: int = near_ward.x
	var wr: int = near_ward.y
	if p.shield_equipped and p.shield_upgraded and p.blocking and p.guard_broken <= 0.0:
		var front_x: float = p.pos.x + float(p.facing) * 12.0
		var fcol := floori(front_x / T)
		var frow0 := floori((p.pos.y - 24.0) / T)
		var frow1 := floori((p.pos.y - 2.0) / T)
		var has_target := false
		var target := Vector2i.ZERO
		for r in range(frow0, frow1 + 1):
			if map.raw_tile(fcol, r) == Data.Tile.WARD:
				has_target = true
				target = Vector2i(fcol, r)
				break
		if not has_target and absf(float(wc) * T - front_x) < 14.0:
			has_target = true
			target = Vector2i(wc, wr)
		if has_target:
			var removed: Array = map.shatter_ward(target.x, target.y)
			if not removed.is_empty():
				ward_broken = true
				for cr in removed:
					var center := Vector2(float(cr.x) * 16.0 + 8.0, float(cr.y) * 16.0 + 8.0)
					burst(center, 10, [Data.rgb(0xFF6BDB), Data.rgb(0x9C62FF), Data.rgb(0x8DF4FF), Data.rgb(0xFFFFFF)], 30.0, 120.0, 0.35, 0.8, 1, 3, 40.0, ParticleKind.SPARK)
				add_shake(6.0, 0.4)
				hitstop = maxf(hitstop, 0.08)
				player.i_frames = maxf(player.i_frames, 0.3)
				big_banner_timer = 0.0
				if target.y >= 36:
					show_toast("THE HEX WARD SHATTERS. A HIDDEN VAULT OPENS.", 3.0)
				else:
					show_toast("THE HEX WARD SHATTERS. THE KING'S APPROACH IS OPEN.", 3.4)
				play(SoundEffect.SHATTER)
	elif p.shield_upgraded and ward_hint_cooldown <= 0.0:
		ward_hint_cooldown = 3.4
		show_toast("HOLD K AND FACE THE WARD TO SHATTER IT WITH THE AEGIS.", 3.0)
	elif not p.shield_equipped and ward_hint_cooldown <= 0.0:
		ward_hint_cooldown = 3.4
		show_toast("NO SHIELD. ONLY THE AEGIS CORE CAN UNMAKE THIS WARD.", 3.0)
	elif not p.shield_upgraded and ward_hint_cooldown <= 0.0 and p.blocking:
		ward_hint_cooldown = 3.4
		show_toast("YOUR SHIELD IS TOO PLAIN. THE AEGIS CORE COULD UNMAKE IT.", 3.0)


# MARK: Pickups & checkpoints

func handle_pickups() -> void:
	var c: Vector2 = player.center()
	for i in range(items.size()):
		if items[i].collected:
			continue
		var it: WorldItem = items[i]
		if item_room(it) != current_room:
			continue
		if it.kind == Data.ItemKind.MOTE and stats.motes >= MAX_MOTES:
			continue
		if c.distance_to(Vector2(it.x, it.y)) < 17.0:
			items[i].collected = true
			collect_item(it.kind, Vector2(it.x, it.y))
	for i in range(motes.size()):
		if motes[i].collected or stats.motes >= MAX_MOTES:
			continue
		var m: EmberMote = motes[i]
		if mote_room(m) != current_room:
			continue
		if c.distance_to(Vector2(m.x, m.y)) < 15.0:
			motes[i].collected = true
			stats.motes += 1
			burst(Vector2(m.x, m.y), 14, [Data.rgb(0xFFE08A), Data.rgb(0xFF9B4A), Data.rgb(0xFFFFFF)], 20.0, 75.0, 0.3, 0.7, 1, 2, -20.0, ParticleKind.EMBER)
			show_toast("EMBER MOTE CLAIMED  -  PRESS H TO HEAL", 1.2)
			play(SoundEffect.MOTE)


func pending_mote_count() -> int:
	var n := 0
	for m in motes:
		if not m.collected:
			n += 1
	return n


func maybe_drop_mote(point: Vector2) -> bool:
	if stats.motes + pending_mote_count() >= MAX_MOTES:
		return false
	if not rng.chance(MOTE_DROP_CHANCE):
		return false
	motes.append(EmberMote.new(point.x, point.y, false))
	return true


func use_ember_mote() -> void:
	if stats.motes <= 0:
		show_toast("NO EMBER MOTE TO SPEND", 1.4)
		play(SoundEffect.DENY_SOFT)
		return
	if player.hp >= player.max_hp:
		show_toast("ALREADY AT FULL HEALTH", 1.4)
		play(SoundEffect.DENY_SOFT)
		return
	stats.motes -= 1
	player.hp = minf(float(player.max_hp), player.hp + 1.0)
	burst(player.center(), 16, [Data.rgb(0xFFE08A), Data.rgb(0xFF9B4A), Data.rgb(0xFFFFFF), Data.rgb(0xFFC9A0)], 18.0, 65.0, 0.3, 0.7, 1, 2, -25.0, ParticleKind.EMBER)
	show_toast("EMBER MOTE SPENT  -  ONE HEART RESTORED", 1.8)
	play(SoundEffect.REST)


func collect_item(kind: int, point: Vector2) -> void:
	if kind == Data.ItemKind.SWORD:
		player.sword_upgraded = true
		player.fist_equipped = false
		player.emberbrand_owned = true
		player.hp = player.max_hp
		player.guard_meter = 100.0
		burst(point, 34, [Data.rgb(0xFFD36A), Data.rgb(0xFF8A2E), Data.rgb(0xFFFFFF), Data.rgb(0xFFE9A8)], 25.0, 135.0, 0.4, 1.0, 1, 3, 20.0, ParticleKind.EMBER)
		add_shake(5.0, 0.35)
		hitstop = maxf(hitstop, 0.07)
		show_big_banner("EMBERBRAND", ["YOUR SWORD TAKES AN EMBER EDGE.", "J SLASHES HARDER AND SHATTERS CRACKED STONE."], Data.rgb(0xFFC857), 2.6)
		play(SoundEffect.PICKUP)
	elif kind == Data.ItemKind.SHIELD:
		player.shield_upgraded = true
		player.shield_equipped = true
		player.aegis_owned = true
		player.hp = player.max_hp
		player.guard_meter = 100.0
		burst(point, 34, [Data.rgb(0x8DF4FF), Data.rgb(0xFFE08A), Data.rgb(0xFFFFFF), Data.rgb(0x6FE3D4)], 25.0, 135.0, 0.4, 1.0, 1, 3, 20.0, ParticleKind.EMBER)
		add_shake(5.0, 0.35)
		hitstop = maxf(hitstop, 0.07)
		show_big_banner("AEGIS CORE", ["YOUR SHIELD BECOMES A DAWNING WALL.", "HOLD K TO REFLECT BOLTS AND SHATTER HEX WARDS."], Data.rgb(0x8DF4FF), 2.6)
		play(SoundEffect.PICKUP)
	elif kind == Data.ItemKind.ARMOR_MAIL:
		player.mail_owned = true
		if player.armor == Data.ArmorKind.GARB:
			_equip_armor(Data.ArmorKind.MAIL)
		player.hp = player.max_hp
		burst(point, 28, [Data.rgb(0xB8C8E0), Data.rgb(0xFFFFFF), Data.rgb(0x6A7C99)], 25.0, 120.0, 0.4, 0.9, 1, 3, 20.0, ParticleKind.EMBER)
		add_shake(4.0, 0.3)
		show_big_banner("IRON MAIL", ["A HIDDEN ARMOR RELIC.", "PROTECTION: MEDIUM."], Data.rgb(0xA9BEDB), 2.2)
		play(SoundEffect.PICKUP)
	elif kind == Data.ItemKind.ARMOR_PLATE:
		player.plate_owned = true
		_equip_armor(Data.ArmorKind.PLATE)
		player.hp = player.max_hp
		burst(point, 28, [Data.rgb(0xFFB05A), Data.rgb(0xFFE08A), Data.rgb(0xFFFFFF)], 25.0, 120.0, 0.4, 0.9, 1, 3, 20.0, ParticleKind.EMBER)
		add_shake(4.0, 0.3)
		show_big_banner("EMBER PLATE", ["A HIDDEN ARMOR RELIC.", "PROTECTION: HIGH."], Data.rgb(0xFFB35C), 2.2)
		play(SoundEffect.PICKUP)
	elif kind == Data.ItemKind.MOTE:
		stats.motes = mini(MAX_MOTES, stats.motes + 1)
		burst(point, 14, [Data.rgb(0xFFE08A), Data.rgb(0xFF9B4A), Data.rgb(0xFFFFFF)], 20.0, 75.0, 0.3, 0.7, 1, 2, -20.0, ParticleKind.EMBER)
		show_toast("SECRET EMBER MOTE CLAIMED - PRESS H TO HEAL", 1.2)
		play(SoundEffect.MOTE)


func handle_checkpoint(input: InputState) -> void:
	has_checkpoint_prompt = false
	checkpoint_prompt = ""
	checkpoint_prompt_index = -1
	if not (player.on_ground and not player.dead and player.hurt_timer <= 0.0):
		return
	for i in range(checkpoints.size()):
		var cp: Checkpoint = checkpoints[i]
		if checkpoint_room(cp) != current_room:
			continue
		if absf(player.pos.x - cp.shrine_x) < 22.0 and absf(player.pos.y - cp.floor_y) < 3.0:
			has_checkpoint_prompt = true
			checkpoint_prompt = "E - REST AT THE EMBER SHRINE"
			checkpoint_prompt_index = i
			if input.interact_pressed:
				rest_at_checkpoint(i)
			break


func rest_at_checkpoint(index: int) -> void:
	respawn_index = index
	player.hp = player.max_hp
	player.guard_meter = 100.0
	player.guard_broken = 0.0
	player.attack_timer = 0.0
	player.dodge_timer = 0.0
	player.vel = Vector2.ZERO
	build_enemies()
	var kept: Array = []
	for pr in projectiles:
		if pr.friendly:
			kept.append(pr)
		else:
			spawn_puff(pr.pos, Data.rgb(0xFFB06A))
	projectiles = kept
	var cp: Checkpoint = checkpoints[index]
	var p := Vector2(cp.shrine_x, cp.floor_y - 10.0)
	burst(p, 18, [Data.rgb(0x8DF4FF), Data.rgb(0xFFE08A), Data.rgb(0xFFFFFF)], 15.0, 70.0, 0.3, 0.8, 1, 2, -30.0, ParticleKind.EMBER)
	add_shake(2.0, 0.2)
	show_toast("RESTED. THE EMBER REMEMBERS THIS PLACE.", 2.2)
	play(SoundEffect.REST)


# MARK: Damage to player

func block_cost(is_projectile: bool, heavy: bool) -> float:
	var cost: float
	if is_projectile:
		cost = 18.0
	elif heavy:
		cost = 34.0
	else:
		cost = 25.0
	if player.shield_upgraded:
		cost *= 0.55
	return maxf(8.0, round(cost))


func resolve_player_hit(damage_kind: int, source_x: float, source_y: float, blockable: bool, heavy: bool, is_projectile: bool = false, raw_hearts: float = -1.0) -> int:
	if player.dead:
		return HitOutcome.IGNORED
	if player.is_dodge_invulnerable():
		return HitOutcome.DODGED
	if player.i_frames > 0.0:
		return HitOutcome.IGNORED
	if blockable and player.blocking and player.shield_equipped and player.guard_broken <= 0.0:
		var dx: float = source_x - player.pos.x
		var facing: float = float(player.facing)
		if dx * facing >= -5.0:
			var cost: float = block_cost(is_projectile, heavy)
			player.guard_meter = maxf(0.0, player.guard_meter - cost)
			player.guard_regen_delay = 0.7
			player.block_flash = 0.2
			player.guard_flash = 0.25
			var bp := Vector2(player.pos.x + facing * 13.0, player.pos.y - 12.0 - rng.range(-5.0, 5.0))
			if player.shield_upgraded:
				burst(bp, 12 if heavy else 8, [Data.rgb(0x8DF4FF), Data.rgb(0xFFE08A), Data.rgb(0xFFFFFF)], 35.0, 130.0, 0.16, 0.36, 1, 2, 160.0, ParticleKind.SPARK)
			else:
				burst(bp, 12 if heavy else 8, [Data.rgb(0xC6D6E8), Data.rgb(0xFFF3D0), Data.rgb(0x8AA3C2)], 35.0, 130.0, 0.16, 0.36, 1, 2, 160.0, ParticleKind.SPARK)
			add_shake(4.0 if heavy else 2.4, 0.18)
			hitstop = maxf(hitstop, 0.055 if heavy else 0.03)
			play(SoundEffect.BLOCK)
			if player.guard_meter <= 0.0:
				player.guard_broken = 0.82
				player.blocking = false
				player.guard_flash = 0.5
				burst(Vector2(player.pos.x, player.pos.y - 12.0), 14, [Data.rgb(0xFFFFFF), Data.rgb(0x8DF4FF), Data.rgb(0xFF8A5A)], 30.0, 110.0, 0.25, 0.5, 1, 2, 80.0, ParticleKind.SPARK)
				show_toast("GUARD BROKEN!", 1.5)
				play(SoundEffect.GUARD_BREAK)
			return HitOutcome.BLOCKED
	var dmg_hearts: float = raw_hearts
	if dmg_hearts < 0.0:
		dmg_hearts = Data.damage_taken_hearts(damage_kind, player.armor)
	dmg_hearts = maxf(0.5, dmg_hearts)
	player.hp = maxf(0.0, player.hp - dmg_hearts)
	player.i_frames = 0.95
	player.hurt_timer = 0.24
	player.blocking = false
	player.attack_timer = 0.0
	player.attack_buffer = 0.0
	var dir: float = 1.0 if player.pos.x >= source_x else -1.0
	player.vel.x = dir * 155.0
	player.vel.y = -180.0
	player.on_ground = false
	burst(player.center(), 10, [Data.rgb(0xFF5A5A), Data.rgb(0xFFD0A0), Data.rgb(0xFF9B4A)], 30.0, 120.0, 0.2, 0.5, 1, 2, 220.0, ParticleKind.SPARK)
	add_shake(6.0 if heavy else 4.4, 0.28)
	hitstop = maxf(hitstop, 0.08 if heavy else 0.05)
	play(SoundEffect.HURT)
	if player.hp <= 0.0:
		start_player_death()
	return HitOutcome.DAMAGED


func start_player_death() -> void:
	if player.dead:
		return
	player.dead = true
	player.death_timer = 0.0
	player.hp = 0.0
	player.blocking = false
	stats.deaths += 1
	burst(player.center(), 32, [Data.rgb(0xFFE08A), Data.rgb(0xFF8A3C), Data.rgb(0xC4453C), Data.rgb(0xFFFFFF)], 20.0, 140.0, 0.4, 1.1, 1, 3, -25.0, ParticleKind.EMBER)
	add_shake(7.0, 0.45)
	play(SoundEffect.DEATH)


func debug_kill_player_for_test() -> void:
	player.i_frames = 0.0
	player.hp = 0.5
	resolve_player_hit(Data.DamageKind.MEDIUM, player.pos.x + 20.0, player.pos.y - 10.0, false, true)


func perform_respawn(manual: bool) -> void:
	var cp: Checkpoint = checkpoints[respawn_index]
	var keep_sword: bool = player.sword_upgraded
	var keep_fist: bool = player.fist_equipped
	var keep_shield: bool = player.shield_upgraded
	var keep_shield_equipped: bool = player.shield_equipped
	var keep_sword_owned: bool = player.emberbrand_owned or player.sword_upgraded
	var keep_shield_owned: bool = player.aegis_owned or player.shield_upgraded
	var keep_mail: bool = player.mail_owned or player.armor == Data.ArmorKind.MAIL
	var keep_plate: bool = player.plate_owned or player.armor == Data.ArmorKind.PLATE
	var keep_armor: int = player.armor
	var keep_max: int = player.max_hp
	var fresh := PlayerData.new()
	fresh.sword_upgraded = keep_sword
	fresh.fist_equipped = keep_fist
	fresh.shield_upgraded = keep_shield
	fresh.shield_equipped = keep_shield_equipped
	fresh.emberbrand_owned = keep_sword_owned
	fresh.aegis_owned = keep_shield_owned
	fresh.mail_owned = keep_mail
	fresh.plate_owned = keep_plate
	fresh.armor = keep_armor
	fresh.max_hp = keep_max
	fresh.hp = keep_max
	fresh.pos = Vector2(cp.respawn_x, cp.floor_y)
	fresh.facing = 1
	fresh.i_frames = 0.4 if manual else 1.0
	player = fresh
	current_room = checkpoint_room(cp)
	current_area = Data.ROOM_AREA[current_room]
	transition_active = false
	transition_t = 0.0
	transition_dir = Vector2i.ZERO
	transition_visual_start = 0.0
	build_enemies()
	projectiles.clear()
	if not boss_defeated:
		reset_boss()
		map.set_arena_gate(false)
	hitstop = 0.0
	shake_time = 0.0
	shake_offset = Vector2.ZERO
	fade_in = 0.35 if manual else 0.85
	has_checkpoint_prompt = false
	checkpoint_prompt = ""
	checkpoint_prompt_index = -1
	last_zone = Data.zone_for_player(player.pos.x, player.pos.y)
	bg_zone = last_zone
	camera = Vector2(clamp_camera_x(player.pos.x - 220.0), clamp_camera_y(player.pos.y - 166.0))
	update_camera(1.0 / 60.0, true)
	burst(Vector2(cp.shrine_x, cp.floor_y - 12.0), 16, [Data.rgb(0x8DF4FF), Data.rgb(0xFFE08A), Data.rgb(0xFFFFFF)], 15.0, 65.0, 0.35, 0.8, 1, 2, -25.0, ParticleKind.EMBER)
	toast_timer = 0.0
	zone_banner_timer = 0.0
	big_banner_timer = 0.0
	show_toast("THE EMBER REKINDLES", 2.0)


# MARK: Spikes

func check_player_spikes() -> void:
	if player.dead or player.i_frames > 0.0 or player.is_dodge_invulnerable():
		return
	var probe: World.RectD = player.box().inset(2.0, 0.0).offset(0.0, 2.0)
	var hits: Array = map.tiles_overlapping(probe)
	for t in hits:
		if t.tile == Data.Tile.SPIKE:
			var outcome: int = resolve_player_hit(Data.DamageKind.WEAK, player.pos.x, player.pos.y + 30.0, false, false, false, 1.0)
			if outcome == HitOutcome.DAMAGED:
				player.vel.y = -260.0
				player.vel.x = 0.0
				player.on_ground = false
			break


func update_spikes() -> void:
	if not player.dead and player.hurt_timer <= 0.0 and player.i_frames <= 0.0 and not player.is_dodge_invulnerable():
		var probe: World.RectD = player.box().inset(2.0, 0.0).offset(0.0, 2.0)
		for t in map.tiles_overlapping(probe):
			if t.tile == Data.Tile.SPIKE:
				var outcome: int = resolve_player_hit(Data.DamageKind.WEAK, player.pos.x, player.pos.y + 30.0, false, false, false, 1.0)
				if outcome == HitOutcome.DAMAGED:
					player.vel.y = -260.0
					player.vel.x = 0.0
					player.on_ground = false
				break


# MARK: Enemies

func enemy_body_box(e: EnemyData) -> World.RectD:
	if e.kind == EnemyKind.BAT:
		return World.RectD.new(e.pos.x - 5.0, e.pos.y - 4.0, 10.0, 8.0)
	if e.state == EnemyState.DEAD:
		return World.RectD.new(0.0, 0.0, 0.0, 0.0)
	return World.RectD.new(e.pos.x - e.w * 0.5, e.pos.y - e.h, e.w, e.h)


func update_enemies(dt: float) -> void:
	for i in range(enemies.size()):
		if enemies[i].is_gone or enemy_room(enemies[i]) != current_room:
			continue
		match enemies[i].kind:
			EnemyKind.HUSK: update_husk(i, dt)
			EnemyKind.BAT: update_bat(i, dt)
			EnemyKind.SENTINEL: update_sentinel(i, dt)
	for i in range(enemies.size()):
		if not enemies[i].is_gone and enemies[i].state != EnemyState.DEAD and enemy_room(enemies[i]) == current_room:
			resolve_enemy_contact(i)
	var alive: Array = []
	for e in enemies:
		if not e.is_gone:
			alive.append(e)
	enemies = alive


func enemy_common_timers(i: int, dt: float) -> void:
	var e: EnemyData = enemies[i]
	e.anim_time += dt
	e.state_time += dt
	if e.flash > 0.0: e.flash = maxf(0.0, e.flash - dt)
	if e.cooldown > 0.0: e.cooldown = maxf(0.0, e.cooldown - dt)
	if e.contact_cooldown > 0.0: e.contact_cooldown = maxf(0.0, e.contact_cooldown - dt)


func update_husk(i: int, dt: float) -> void:
	enemy_common_timers(i, dt)
	var e: EnemyData = enemies[i]
	var d: float = dt
	if e.state == EnemyState.DEAD:
		e.dead_timer -= dt
		if e.dead_timer <= 0.0:
			e.is_gone = true
		return
	if e.state == EnemyState.HURT:
		e.timer -= dt
		e.vel.y += GRAVITY * d
		e.vel.x *= exp(-4.0 * dt)
		var res: World.BodyResult = World.move_body(e.pos, e.vel, e.w, e.h, d, map)
		e.pos = res.pos
		e.vel = res.vel
		e.on_ground = res.on_ground
		if e.timer <= 0.0:
			e.state = EnemyState.PATROL
			e.state_time = 0.0
		return
	match e.state:
		EnemyState.WINDUP:
			e.timer -= dt
			e.vel.x = 0.0
			e.vel.y += GRAVITY * d
			var res: World.BodyResult = World.move_body(e.pos, e.vel, e.w, e.h, d, map)
			e.pos = res.pos
			e.vel = res.vel
			e.on_ground = res.on_ground
			if e.timer <= 0.0:
				e.state = EnemyState.LUNGE
				e.state_time = 0.0
				e.timer = 0.22
				e.vel.x = float(e.facing) * 148.0
				if e.facing > 0: e.pos.x += 2.0
				else: e.pos.x -= 2.0
				play(SoundEffect.DODGE)
				spawn_dust(Vector2(e.pos.x, e.pos.y), 3, -e.facing)
			return
		EnemyState.LUNGE:
			e.timer -= dt
			e.vel.y += GRAVITY * d
			var res: World.BodyResult = World.move_body(e.pos, e.vel, e.w, e.h, d, map)
			e.pos = res.pos
			e.vel = res.vel
			e.on_ground = res.on_ground
			e.contact_cooldown = 0.0
			if res.hit_wall or e.timer <= 0.0:
				e.state = EnemyState.RECOVER
				e.state_time = 0.0
				e.timer = 0.42
				e.vel.x = 0.0
			return
		EnemyState.RECOVER:
			e.timer -= dt
			e.vel.x *= exp(-9.0 * dt)
			e.vel.y += GRAVITY * d
			var res: World.BodyResult = World.move_body(e.pos, e.vel, e.w, e.h, d, map)
			e.pos = res.pos
			e.vel = res.vel
			e.on_ground = res.on_ground
			if e.timer <= 0.0:
				e.state = EnemyState.PATROL
				e.state_time = 0.0
			return
	var px: float = player.pos.x
	var py: float = player.pos.y
	var ex: float = e.pos.x
	var ey: float = e.pos.y
	var dx: float = px - ex
	var dy: float = py - ey
	var aggro: bool = not player.dead and absf(dx) < 125.0 and absf(dy) < 46.0
	if aggro:
		e.state = EnemyState.CHASE
		if absf(dx) > 4.0:
			e.facing = 1 if dx > 0.0 else -1
		if absf(dx) > 38.0:
			e.vel.x = float(e.facing) * 50.0
		else:
			e.vel.x = 0.0
			if e.cooldown <= 0.0 and absf(dy) < 32.0:
				e.state = EnemyState.WINDUP
				e.state_time = 0.0
				e.timer = 0.38
				e.cooldown = 0.95
				e.vel.x = 0.0
				return
	else:
		if e.state == EnemyState.CHASE:
			e.state_time = 0.0
		e.state = EnemyState.PATROL
		if ex <= e.patrol_min_x + 2.0:
			e.facing = 1
		elif ex >= e.patrol_max_x - 2.0:
			e.facing = -1
		e.vel.x = float(e.facing) * 25.0
	e.vel.y += GRAVITY * d
	var res2: World.BodyResult = World.move_body(e.pos, e.vel, e.w, e.h, d, map)
	if res2.hit_wall and e.state == EnemyState.PATROL:
		e.facing = -e.facing
		e.vel.x = 0.0
	var x: float = res2.pos.x
	if e.state == EnemyState.CHASE:
		x = clampf(x, e.patrol_min_x, e.patrol_max_x)
	else:
		if x < e.patrol_min_x:
			x = e.patrol_min_x
			e.facing = 1
		if x > e.patrol_max_x:
			x = e.patrol_max_x
			e.facing = -1
	e.pos = Vector2(x, res2.pos.y)
	e.vel = res2.vel
	e.on_ground = res2.on_ground


func update_sentinel(i: int, dt: float) -> void:
	enemy_common_timers(i, dt)
	var e: EnemyData = enemies[i]
	var d: float = dt
	if e.state == EnemyState.DEAD:
		e.dead_timer -= dt
		if e.dead_timer <= 0.0:
			e.is_gone = true
		return
	if e.state == EnemyState.HURT:
		e.timer -= dt
		e.vel.x = 0.0
		e.vel.y += GRAVITY * d
		var res: World.BodyResult = World.move_body(e.pos, e.vel, e.w, e.h, d, map)
		e.pos = res.pos
		e.vel = res.vel
		if e.timer <= 0.0:
			e.state = EnemyState.PATROL
			e.state_time = 0.0
		return
	e.vel.x = 0.0
	e.vel.y += GRAVITY * d
	var res2: World.BodyResult = World.move_body(e.pos, e.vel, e.w, e.h, d, map)
	e.pos = res2.pos
	e.vel = res2.vel
	e.on_ground = res2.on_ground
	if e.state == EnemyState.AIM:
		e.timer -= dt
		if e.timer > 0.14:
			if absf(player.pos.x - e.pos.x) > 3.0:
				e.facing = 1 if player.pos.x > e.pos.x else -1
		if e.timer <= 0.0:
			fire_sentinel_bolt(i)
			e.state = EnemyState.FIRE_RECOVER
			e.state_time = 0.0
			e.timer = 0.36
			e.cooldown = 1.95
		return
	if e.state == EnemyState.FIRE_RECOVER:
		e.timer -= dt
		if e.timer <= 0.0:
			e.state = EnemyState.PATROL
			e.state_time = 0.0
		return
	var dx: float = player.pos.x - e.pos.x
	var dy: float = player.pos.y - e.pos.y
	if not player.dead and absf(dx) < 195.0 and absf(dy) < 110.0:
		e.facing = 1 if dx > 0.0 else -1
		if e.cooldown <= 0.0 and sentinel_has_line_of_sight(e):
			e.state = EnemyState.AIM
			e.state_time = 0.0
			e.timer = 0.62


func sentinel_has_line_of_sight(e: EnemyData) -> bool:
	var muzzle := Vector2(e.pos.x + float(e.facing) * 5.0, e.pos.y - 14.0)
	var target: Vector2 = player.center()
	var dx: float = target.x - muzzle.x
	var dy: float = target.y - muzzle.y
	var dist: float = sqrt(dx * dx + dy * dy)
	if dist < 1.0:
		return true
	var steps: int = int(dist / 6.0)
	if steps > 1:
		for s in range(1, steps):
			var t: float = float(s) / float(steps)
			if map.is_solid_at_world(muzzle.x + dx * t, muzzle.y + dy * t):
				return false
	return true


func fire_sentinel_bolt(i: int) -> void:
	var e: EnemyData = enemies[i]
	var muzzle := Vector2(e.pos.x + float(e.facing) * 7.0, e.pos.y - 14.0)
	var target: Vector2 = player.center()
	var dx: float = target.x - muzzle.x
	var dy: float = target.y - muzzle.y
	var length: float = maxf(0.001, sqrt(dx * dx + dy * dy))
	var speed := 118.0
	var v := Vector2(dx / length * speed, dy / length * speed)
	var bolt = make_projectile(muzzle, v, 3.0, false, ProjectileKind.BOLT, 1, true, 3.2)
	bolt.damage_kind = Data.DamageKind.STRONG
	projectiles.append(bolt)
	burst(muzzle, 6, [Data.rgb(0xFF8A4A), Data.rgb(0xFFE08A), Data.rgb(0xFFFFFF)], 25.0, 80.0, 0.12, 0.28, 1, 2, 0.0, ParticleKind.SPARK)
	play(SoundEffect.BOSS_CAST)


func integrate_bat(i: int, dt: float) -> void:
	var e: EnemyData = enemies[i]
	var nx: float = e.pos.x + e.vel.x * dt
	var ny: float = e.pos.y + e.vel.y * dt
	var min_x: float = e.patrol_min_x - 12.0
	var max_x: float = e.patrol_max_x + 12.0
	var x: float = nx
	var y: float = ny
	if map.is_solid_at_world(nx + (5.0 if e.vel.x > 0.0 else -5.0), e.pos.y) or nx < min_x or nx > max_x:
		e.vel.x *= -0.7
		x = e.pos.x
	if map.is_solid_at_world(x, ny + (5.0 if e.vel.y > 0.0 else -5.0)):
		e.vel.y *= -0.7
		y = e.pos.y
	e.pos = Vector2(x, y)


func update_bat(i: int, dt: float) -> void:
	enemy_common_timers(i, dt)
	var e: EnemyData = enemies[i]
	var d: float = dt
	if e.state == EnemyState.DEAD:
		e.dead_timer -= dt
		e.vel.y += 340.0 * d
		e.pos.x += e.vel.x * d
		e.pos.y += e.vel.y * d
		if e.dead_timer <= 0.0:
			e.is_gone = true
		return
	if e.state == EnemyState.HURT:
		e.timer -= dt
		e.pos.x += e.vel.x * d
		e.pos.y += e.vel.y * d
		e.vel.x *= exp(-5.0 * dt)
		e.vel.y *= exp(-5.0 * dt)
		if e.timer <= 0.0:
			e.state = EnemyState.RETREAT
			e.state_time = 0.0
			e.cooldown = 0.8
		return
	var pc: Vector2 = player.center()
	var px: float = pc.x
	var py: float = pc.y
	var dx: float = px - e.pos.x
	var dy: float = py - e.pos.y
	var dist_to_player: float = sqrt(dx * dx + dy * dy)
	if e.state == EnemyState.HOVER:
		var t: float = e.anim_time + e.phase
		var cx: float = e.home.x + sin(t * 1.25 + e.phase) * 14.0
		var cy: float = e.home.y + sin(t * 2.15) * 7.0
		var k: float = minf(1.0, 4.5 * dt)
		e.pos.x += (cx - e.pos.x) * k
		e.pos.y += (cy - e.pos.y) * k
		e.vel = Vector2.ZERO
		e.facing = 1 if px >= e.pos.x else -1
		if not player.dead and dist_to_player < 138.0 and e.cooldown <= 0.0:
			e.state = EnemyState.SWOOP
			e.state_time = 0.0
			e.timer = 1.45
			var length: float = maxf(1.0, dist_to_player)
			e.vel = Vector2(dx / length * 72.0, dy / length * 72.0)
			play(SoundEffect.DODGE)
	elif e.state == EnemyState.SWOOP:
		e.timer -= dt
		var lead_x: float = px + player.vel.x * 0.10
		var lead_y: float = py - 4.0 + player.vel.y * 0.06
		var dir_x: float = lead_x - e.pos.x
		var dir_y: float = lead_y - e.pos.y
		var length: float = maxf(0.001, sqrt(dir_x * dir_x + dir_y * dir_y))
		dir_x /= length
		dir_y /= length
		e.vel.x += dir_x * 320.0 * d
		e.vel.y += dir_y * 320.0 * d
		var speed: float = sqrt(e.vel.x * e.vel.x + e.vel.y * e.vel.y)
		var cap := 94.0
		if speed > cap:
			e.vel.x *= cap / speed
			e.vel.y *= cap / speed
		e.facing = 1 if e.vel.x >= 0.0 else -1
		integrate_bat(i, dt)
		if e.timer <= 0.0:
			e.state = EnemyState.RETREAT
			e.state_time = 0.0
	elif e.state == EnemyState.RETREAT:
		var hx: float = e.home.x - e.pos.x
		var hy: float = e.home.y - e.pos.y
		var length: float = maxf(0.001, sqrt(hx * hx + hy * hy))
		var tvx: float = hx / length * 78.0
		var tvy: float = hy / length * 78.0
		e.vel.x += (tvx - e.vel.x) * minf(1.0, 6.0 * d)
		e.vel.y += (tvy - e.vel.y) * minf(1.0, 6.0 * d)
		e.facing = 1 if e.vel.x >= 0.0 else -1
		integrate_bat(i, dt)
		if Vector2(e.pos.x - e.home.x, e.pos.y - e.home.y).length() < 9.0 or e.state_time > 3.2:
			e.state = EnemyState.HOVER
			e.state_time = 0.0
			e.cooldown = 1.35


func resolve_enemy_contact(i: int) -> void:
	var e: EnemyData = enemies[i]
	if e.contact_cooldown > 0.0 or player.dead:
		return
	var eb: World.RectD = enemy_body_box(e).inset(1.0, 1.0)
	var pb: World.RectD = player.box().inset(2.0, 2.0)
	if not eb.intersects(pb):
		return
	var source_x: float = e.pos.x
	var source_y: float = e.pos.y - (0.0 if e.kind == EnemyKind.BAT else 8.0)
	# Bat swoops are weak, husk strikes are medium, sentinel contact is strong.
	var dmg_kind: int = Data.DamageKind.MEDIUM
	if e.kind == EnemyKind.BAT:
		dmg_kind = Data.DamageKind.WEAK
	elif e.kind == EnemyKind.SENTINEL:
		dmg_kind = Data.DamageKind.STRONG
	var outcome: int = resolve_player_hit(dmg_kind, source_x, source_y, true, false)
	if outcome == HitOutcome.BLOCKED:
		e.contact_cooldown = 0.65
		var dir: float = 1.0 if e.pos.x >= player.pos.x else -1.0
		if e.kind == EnemyKind.BAT:
			e.vel.x = dir * 120.0
			e.vel.y = -40.0
			e.state = EnemyState.RETREAT
			e.timer = 0.0
			e.state_time = 0.0
		elif e.kind == EnemyKind.HUSK:
			if e.state != EnemyState.HURT:
				e.state = EnemyState.RECOVER
				e.timer = 0.5
				e.state_time = 0.0
				e.vel.x = dir * 95.0
	elif outcome == HitOutcome.DAMAGED:
		e.contact_cooldown = 0.75
	else:
		e.contact_cooldown = 0.25


func damage_enemy(i: int, amount: int, from_x: float) -> void:
	damage_enemy_split(i, float(amount), 0.0, from_x)


func damage_enemy_split(i: int, physical: float, magical: float, from_x: float) -> void:
	if i < 0 or i >= enemies.size():
		return
	var e: EnemyData = enemies[i]
	if e.state == EnemyState.DEAD or e.is_gone:
		return
	e.last_physical_damage = physical
	e.last_magical_damage = magical
	var amount: int = int(round(physical + magical))
	if amount <= 0:
		return
	e.hp = maxi(0, e.hp - amount)
	e.flash = 0.13
	e.contact_cooldown = maxf(e.contact_cooldown, 0.25)
	var dir: float = 1.0 if e.pos.x >= from_x else -1.0
	var hit_point := Vector2(e.pos.x - dir * 2.0, e.pos.y - (0.0 if e.kind == EnemyKind.BAT else 11.0))
	var killed: bool = e.hp <= 0
	if killed:
		e.state = EnemyState.DEAD
		e.state_time = 0.0
		e.dead_timer = 0.42
		if e.kind == EnemyKind.BAT:
			e.vel = Vector2(dir * 90.0, -50.0)
		stats.kills += 1
		var drop_point := Vector2(e.pos.x, e.pos.y - (0.0 if e.kind == EnemyKind.BAT else 8.0))
		if maybe_drop_mote(drop_point):
			burst(drop_point, 8, [Data.rgb(0xFFE08A), Data.rgb(0xFF9B4A), Data.rgb(0xFFFFFF)], 12.0, 45.0, 0.25, 0.55, 1, 2, -15.0, ParticleKind.EMBER)
	if e.kind == EnemyKind.BAT:
		burst(hit_point, 9, [Data.rgb(0xFFD36A), Data.rgb(0xFF7A3C), Data.rgb(0xFFFFFF)], 35.0, 130.0, 0.16, 0.36, 1, 2, 140.0, ParticleKind.SPARK)
	else:
		burst(hit_point, 9, [Data.rgb(0xFFFFFF), Data.rgb(0xFFC56A), Data.rgb(0xFF7A5A)], 35.0, 130.0, 0.16, 0.36, 1, 2, 140.0, ParticleKind.SPARK)
	if killed:
		burst(Vector2(e.pos.x, e.pos.y - 8.0), 22, [Data.rgb(0xFFE08A), Data.rgb(0xFF8A3C), Data.rgb(0xB33A3A), Data.rgb(0xFFFFFF), Data.rgb(0x4A3552)], 25.0, 120.0, 0.35, 0.8, 1, 3, 110.0, ParticleKind.EMBER)
		add_shake(2.6, 0.18)
		play(SoundEffect.HIT)
		return
	if e.kind == EnemyKind.HUSK:
		e.state = EnemyState.HURT
		e.state_time = 0.0
		e.timer = 0.22
		e.vel.x = dir * 125.0
		e.vel.y = -65.0
		e.facing = -1 if dir > 0.0 else 1
	elif e.kind == EnemyKind.BAT:
		e.state = EnemyState.HURT
		e.state_time = 0.0
		e.timer = 0.22
		e.vel.x = dir * 150.0
		e.vel.y = -28.0
	else:
		e.state = EnemyState.HURT
		e.state_time = 0.0
		e.timer = 0.25
		e.vel.x = 0.0
	play(SoundEffect.HIT)


func nearest_reflect_target(point: Vector2):
	if boss.active and boss.alive:
		return boss.center()
	var best = null
	var best_d := 1e300
	for e in enemies:
		if e.state == EnemyState.DEAD or e.is_gone:
			continue
		var p: Vector2 = e.pos if e.kind == EnemyKind.BAT else Vector2(e.pos.x, e.pos.y - 10.0)
		var dist: float = p.distance_to(point)
		if dist < best_d:
			best_d = dist
			best = p
	return best


func make_projectile(pos: Vector2, vel: Vector2, radius: float, friendly: bool, kind: int, damage: int, reflectable: bool, life: float) -> Projectile:
	var p := Projectile.new()
	p.pos = pos
	p.vel = vel
	p.radius = radius
	p.friendly = friendly
	p.kind = kind
	p.damage = damage
	p.reflectable = reflectable
	p.life = life
	return p


func update_projectiles(dt: float) -> void:
	var d: float = dt
	var i := 0
	while i < projectiles.size():
		var pr: Projectile = projectiles[i]
		pr.age += dt
		pr.life -= dt
		pr.anim += dt
		var remove: bool = pr.life <= 0.0
		if pr.kind == ProjectileKind.SHOCKWAVE:
			pr.pos.x += pr.vel.x * d
			if pr.age > 0.04:
				var ahead: float = pr.pos.x + (9.0 if pr.vel.x > 0.0 else -9.0)
				if map.is_solid_at_world(ahead, pr.pos.y):
					remove = true
					burst(pr.pos, 7, [Data.rgb(0xFF9B4A), Data.rgb(0xFFE08A), Data.rgb(0x6A3A55)], 20.0, 80.0, 0.2, 0.45, 1, 2, 80.0, ParticleKind.SPARK)
		else:
			pr.pos.x += pr.vel.x * d
			pr.pos.y += pr.vel.y * d
			var c := floori(pr.pos.x / 16.0)
			var r := floori(pr.pos.y / 16.0)
			if map.is_solid(c, r):
				remove = true
				if pr.friendly:
					burst(pr.pos, 6, [Data.rgb(0x8DF4FF), Data.rgb(0xFFE08A), Data.rgb(0xFFFFFF)], 20.0, 75.0, 0.15, 0.35, 1, 2, 80.0, ParticleKind.SPARK)
				else:
					burst(pr.pos, 6, [Data.rgb(0xFF9B4A), Data.rgb(0xFFE08A), Data.rgb(0xFF6B4A)], 20.0, 75.0, 0.15, 0.35, 1, 2, 80.0, ParticleKind.SPARK)
		if not remove:
			var hit_rect: World.RectD
			if pr.kind == ProjectileKind.SHOCKWAVE:
				hit_rect = World.RectD.new(pr.pos.x - 8.0, ARENA_FLOOR_Y - 24.0, 16.0, 24.0)
			else:
				var r: float = pr.radius + 2.0
				hit_rect = World.RectD.new(pr.pos.x - r, pr.pos.y - r, r * 2.0, r * 2.0)
			if not pr.friendly:
				if hit_rect.intersects(player.box().inset(-1.0, -1.0)) and not player.dead:
					var source_x: float = pr.pos.x if pr.kind == ProjectileKind.SHOCKWAVE else pr.pos.x - pr.vel.x * 0.08
					var outcome: int = resolve_player_hit(pr.damage_kind, source_x, pr.pos.y, true, true, pr.kind != ProjectileKind.SHOCKWAVE)
					if outcome == HitOutcome.BLOCKED:
						if player.shield_upgraded and pr.reflectable:
							pr.friendly = true
							pr.damage = 2
							pr.life = 3.2
							pr.age = 0.0
							var speed := 196.0
							var target = nearest_reflect_target(pr.pos)
							if target != null:
								var dx: float = target.x - pr.pos.x
								var dy: float = target.y - pr.pos.y
								var length: float = maxf(0.001, sqrt(dx * dx + dy * dy))
								pr.vel = Vector2(dx / length * speed, dy / length * speed)
							else:
								pr.vel = Vector2(float(player.facing) * speed, -24.0)
							pr.radius += 1.0
							burst(pr.pos, 14, [Data.rgb(0x8DF4FF), Data.rgb(0xFFE9A8), Data.rgb(0xFFFFFF)], 30.0, 120.0, 0.2, 0.45, 1, 2, 0.0, ParticleKind.SPARK)
							add_shake(2.5, 0.18)
							play(SoundEffect.REFLECT)
							pr.pos.x += float(player.facing) * 8.0
						else:
							remove = true
							burst(pr.pos, 10, [Data.rgb(0xFFE9A8), Data.rgb(0xFFB06A), Data.rgb(0xFFFFFF)], 25.0, 90.0, 0.15, 0.35, 1, 2, 160.0, ParticleKind.SPARK)
					elif outcome == HitOutcome.DAMAGED:
						remove = true
			else:
				var did_hit := false
				for ei in range(enemies.size()):
					if enemies[ei].is_gone or enemies[ei].state == EnemyState.DEAD or enemy_room(enemies[ei]) != current_room:
						continue
					if hit_rect.intersects(enemy_body_box(enemies[ei])):
						# Reflected shield bolts carry magical damage.
						damage_enemy_split(ei, 0.0, float(pr.damage), pr.pos.x - pr.vel.x * 0.05)
						did_hit = true
						break
				if not did_hit and boss.can_be_hit() and hit_rect.intersects(boss.box().inset(1.0, 1.0)):
					damage_boss_split(0.0, float(pr.damage), true)
					did_hit = true
				if did_hit:
					remove = true
					burst(pr.pos, 12, [Data.rgb(0x8DF4FF), Data.rgb(0xFFE08A), Data.rgb(0xFFFFFF)], 30.0, 120.0, 0.2, 0.45, 1, 2, 60.0, ParticleKind.SPARK)
		if remove:
			projectiles.remove_at(i)
		else:
			projectiles[i] = pr
			i += 1


# MARK: Particles

func add_particle(p: Particle) -> void:
	if particles.size() > 650:
		particles = particles.slice(particles.size() - 650)
	particles.append(p)


func burst(point: Vector2, count: int, colors: Array, speed_lo: float, speed_hi: float, life_lo: float, life_hi: float, size_lo: int, size_hi: int, gravity: float, kind: int) -> void:
	spawn_burst(point, count, colors, speed_lo, speed_hi, life_lo, life_hi, size_lo, size_hi, gravity, kind)


func spawn_burst(point: Vector2, count: int, colors: Array, speed_lo: float, speed_hi: float, life_lo: float, life_hi: float, size_lo: int, size_hi: int, gravity: float, kind: int) -> void:
	if colors.is_empty():
		return
	for k in range(count):
		var ang: float = rng.range(0.0, PI * 2.0)
		var sp: float = rng.range(speed_lo, speed_hi)
		var lf: float = rng.range(life_lo, life_hi)
		var color: Color = colors[rng.int_range(0, colors.size() - 1)]
		var sz: float = float(rng.int_range(size_lo, size_hi))
		var p := Particle.new()
		p.x = point.x
		p.y = point.y
		p.vx = cos(ang) * sp
		p.vy = sin(ang) * sp
		p.life = lf
		p.max_life = lf
		p.color = color
		p.size = sz
		p.gravity = gravity
		p.drag = 1.4
		p.kind = kind
		add_particle(p)


func spawn_dust(point: Vector2, count: int, dir: int) -> void:
	for k in range(count):
		var life: float = rng.range(0.22, 0.42)
		var vx: float = float(dir) * rng.range(10.0, 32.0) + rng.range(-10.0, 10.0)
		var xoff: float = rng.range(-4.0, 4.0)
		var vy: float = rng.range(-26.0, -8.0)
		var sz: float = float(rng.int_range(1, 2))
		var p := Particle.new()
		p.x = point.x + xoff
		p.y = point.y - 1.0
		p.vx = vx
		p.vy = vy
		p.life = life
		p.max_life = life
		p.color = Data.rgb(0x9A90B5)
		p.size = sz
		p.gravity = -10.0
		p.drag = 3.0
		p.kind = ParticleKind.DUST
		add_particle(p)


func spawn_puff(point: Vector2, color: Color) -> void:
	burst(point, 6, [color, Data.rgb(0xFFFFFF)], 15.0, 55.0, 0.15, 0.32, 1, 2, 0.0, ParticleKind.SPARK)


func spawn_clang(point: Vector2, color: Color) -> void:
	burst(point, 12, [color, Data.rgb(0xFFFFFF), Data.rgb(0xFFD3A0)], 35.0, 125.0, 0.15, 0.34, 1, 2, 180.0, ParticleKind.SPARK)
	hitstop = maxf(hitstop, 0.025)


func update_particles(dt: float) -> void:
	var d: float = dt
	var i := 0
	while i < particles.size():
		var p: Particle = particles[i]
		p.life -= dt
		if p.life <= 0.0:
			particles.remove_at(i)
			continue
		p.vy += p.gravity * d
		var drag: float = exp(-p.drag * dt)
		p.vx *= drag
		var vy_drag: float = 1.0 if (p.kind == ParticleKind.SPARK or p.kind == ParticleKind.DEBRIS) else drag
		p.vy *= vy_drag
		p.x += p.vx * d
		p.y += p.vy * d
		i += 1


# MARK: Boss

func update_dying_boss(dt: float) -> void:
	boss.timer -= dt
	boss.anim_time += dt
	boss.state_time += dt
	if boss.flash > 0.0:
		boss.flash = maxf(0.0, boss.flash - dt)
	boss.death_fx_timer -= dt
	if boss.death_fx_timer <= 0.0:
		boss.death_fx_timer = 0.055
		var p := Vector2(boss.pos.x + rng.range(-13.0, 13.0), boss.pos.y - rng.range(8.0, 50.0))
		burst(p, 3, [Data.rgb(0xFFE08A), Data.rgb(0xFF7A2E), Data.rgb(0xFFF6D0), Data.rgb(0xC4453C)], 12.0, 75.0, 0.4, 1.0, 1, 3, -45.0, ParticleKind.EMBER)
		add_shake(rng.range(2.0, 5.0), 0.16)
	if boss.timer <= 0.0:
		finish_run()


func finish_run() -> void:
	if screen == Data.ScreenState.ENDING:
		return
	boss.state = BossState.DEAD
	boss.alive = false
	boss_defeated = true
	stats.time = run_time
	ending_timer = 0.0
	screen = Data.ScreenState.ENDING
	play(SoundEffect.BOSS_DEATH)


func boss_move_x(speed: float, dt: float) -> void:
	var dir: float = -1.0 if player.pos.x < boss.pos.x else 1.0
	boss.pos.x += dir * speed * dt
	boss.pos.x = clampf(boss.pos.x, ARENA_MIN_X, ARENA_MAX_X)


func choose_boss_move() -> void:
	var dist: float = absf(player.pos.x - boss.pos.x)
	var options: Array = []
	if dist < 98.0:
		options.append(BossMove.CLEAVE)
		if boss.phase == 2:
			options.append(BossMove.CLEAVE)
	if dist > 54.0:
		options.append(BossMove.DASH)
		options.append(BossMove.LEAP)
	options.append(BossMove.VOLLEY)
	if boss.phase == 2:
		options.append(BossMove.DASH)
	if options.size() > 2 and boss.last_move != -1:
		options.erase(boss.last_move)
	if options.is_empty():
		options.append(BossMove.VOLLEY)
	var move: int = options[rng.int_range(0, options.size() - 1)]
	boss.last_move = move
	boss.swing_hit_player = false
	boss.state_time = 0.0
	boss.sweep_sound_played = false
	boss.facing = -1 if player.pos.x < boss.pos.x else 1
	match move:
		BossMove.CLEAVE:
			boss.state = BossState.CLEAVE_WINDUP
			boss.timer = 0.40 if boss.phase == 2 else 0.52
			boss.combo_left = 1 if boss.phase == 2 else 0
			play(SoundEffect.BOSS_CAST)
		BossMove.DASH:
			boss.state = BossState.DASH_WINDUP
			boss.timer = 0.34 if boss.phase == 2 else 0.46
			play(SoundEffect.BOSS_CAST)
		BossMove.LEAP:
			boss.state = BossState.LEAP_CROUCH
			boss.timer = 0.28 if boss.phase == 2 else 0.36
			play(SoundEffect.BOSS_CAST)
		BossMove.VOLLEY:
			boss.state = BossState.VOLLEY_WINDUP
			boss.timer = 0.42 if boss.phase == 2 else 0.52
			play(SoundEffect.BOSS_CAST)


func after_boss_attack() -> void:
	boss.state = BossState.IDLE
	boss.state_time = 0.0
	boss.idle_cooldown = rng.range(0.24, 0.48) if boss.phase == 2 else rng.range(0.46, 0.80)
	boss.vel = Vector2.ZERO


func start_phase_shift() -> void:
	boss.pending_phase_shift = false
	boss.phase = 1
	boss.state = BossState.PHASE_SHIFT
	boss.timer = 1.05
	boss.state_time = 0.0
	boss.vel = Vector2.ZERO
	boss.swing_hit_player = true
	boss.contact_cooldown = 99.0
	var kept: Array = []
	for pr in projectiles:
		if pr.friendly:
			kept.append(pr)
		else:
			spawn_puff(pr.pos, Data.rgb(0xFF8A4A))
	projectiles = kept
	add_shake(8.0, 0.55)
	burst(Vector2(boss.pos.x, boss.pos.y - 26.0), 40, [Data.rgb(0xFF6B35), Data.rgb(0xFFE08A), Data.rgb(0xB33A6A), Data.rgb(0xFFFFFF)], 35.0, 160.0, 0.4, 1.0, 1, 3, 30.0, ParticleKind.EMBER)
	show_toast("THE CROWN BLAZES WITH OLD FIRE!", 2.6)
	play(SoundEffect.BOSS_ROAR)


func fire_boss_volley() -> void:
	var origin := Vector2(boss.pos.x + float(boss.facing) * 10.0, boss.pos.y - 34.0)
	var target: Vector2 = player.center()
	var base: float = atan2(target.y - origin.y, target.x - origin.x)
	var count: int = 5 if boss.phase == 2 else 3
	var spread: float = 0.44 if boss.phase == 2 else 0.24
	var speed: float = 142.0 if boss.phase == 2 else 124.0
	for j in range(count):
		var t: float = 0.0 if count == 1 else float(j) / float(count - 1) - 0.5
		var ang: float = base + t * 2.0 * spread
		var v := Vector2(cos(ang) * speed, sin(ang) * speed)
		var ember = make_projectile(origin, v, 4.0, false, ProjectileKind.EMBER, 1, true, 4.2)
		ember.damage_kind = Data.DamageKind.BOSS
		projectiles.append(ember)
	burst(origin, 12, [Data.rgb(0xFFD36A), Data.rgb(0xFF7A2E), Data.rgb(0xFFFFFF)], 30.0, 100.0, 0.15, 0.4, 1, 2, 0.0, ParticleKind.EMBER)
	add_shake(2.5, 0.2)


func on_boss_land() -> void:
	var bx: float = boss.pos.x
	add_shake(8.0, 0.38)
	burst(Vector2(bx, ARENA_FLOOR_Y - 4.0), 24, [Data.rgb(0xFFB06A), Data.rgb(0x8E6A7A), Data.rgb(0xFFE08A), Data.rgb(0x4A3552)], 35.0, 160.0, 0.25, 0.6, 1, 3, 260.0, ParticleKind.DUST)
	var speed: float = 198.0 if boss.phase == 2 else 158.0
	var wave_l = make_projectile(Vector2(bx - 16.0, ARENA_FLOOR_Y - 9.0), Vector2(-speed, 0.0), 7.0, false, ProjectileKind.SHOCKWAVE, 1, false, 2.4)
	wave_l.damage_kind = Data.DamageKind.BOSS
	projectiles.append(wave_l)
	var wave_r = make_projectile(Vector2(bx + 16.0, ARENA_FLOOR_Y - 9.0), Vector2(speed, 0.0), 7.0, false, ProjectileKind.SHOCKWAVE, 1, false, 2.4)
	wave_r.damage_kind = Data.DamageKind.BOSS
	projectiles.append(wave_r)
	hitstop = maxf(hitstop, 0.05)
	play(SoundEffect.BOSS_SLAM)


func update_boss(dt: float) -> void:
	if current_room != Data.Room.APPROACH:
		return
	var d: float = dt
	boss.anim_time += dt
	if boss.flash > 0.0:
		boss.flash = maxf(0.0, boss.flash - dt)
	if boss.invuln > 0.0:
		boss.invuln = maxf(0.0, boss.invuln - dt)
	if boss.contact_cooldown > 0.0 and boss.contact_cooldown < 90.0:
		boss.contact_cooldown = maxf(0.0, boss.contact_cooldown - dt)
	if boss.state == BossState.DORMANT or boss.state == BossState.DEAD or boss.state == BossState.DYING or not boss.active:
		return
	var px: float = player.pos.x
	boss.state_time += dt
	boss.timer -= dt

	match boss.state:
		BossState.INTRO:
			if boss.timer <= 0.0:
				boss.state = BossState.IDLE
				boss.state_time = 0.0
				boss.idle_cooldown = 0.45
				boss.contact_cooldown = 0.2
				boss.facing = -1 if px < boss.pos.x else 1
		BossState.PHASE_SHIFT:
			if boss.timer <= 0.0:
				boss.phase = 2
				boss.contact_cooldown = 0.3
				after_boss_attack()
				boss.idle_cooldown = 0.25
				burst(Vector2(boss.pos.x, boss.pos.y - 26.0), 30, [Data.rgb(0xFF6B35), Data.rgb(0xFFE08A), Data.rgb(0xFFFFFF)], 30.0, 140.0, 0.3, 0.8, 1, 3, 20.0, ParticleKind.EMBER)
				add_shake(5.0, 0.3)
		BossState.IDLE:
			if boss.timer <= 0.0 and boss.idle_cooldown > 0.0:
				boss.idle_cooldown = 0.0
			if boss.idle_cooldown > 0.0:
				boss.facing = -1 if px < boss.pos.x else 1
				boss.idle_cooldown -= dt
				var dist: float = absf(px - boss.pos.x)
				if dist > 78.0:
					boss_move_x(60.0 if boss.phase == 2 else 42.0, dt)
				if boss.idle_cooldown <= 0.0:
					boss.idle_cooldown = 0.0
					choose_boss_move()
			else:
				choose_boss_move()
		BossState.CLEAVE_WINDUP:
			if boss.timer <= 0.0:
				boss.state = BossState.CLEAVE_ACTIVE
				boss.state_time = 0.0
				boss.timer = 0.17 if boss.phase == 2 else 0.19
				boss.swing_hit_player = false
				boss.sweep_sound_played = false
				add_shake(2.2, 0.15)
		BossState.CLEAVE_ACTIVE:
			if not boss.sweep_sound_played:
				boss.sweep_sound_played = true
				play(SoundEffect.ATTACK)
			if not boss.swing_hit_player and boss_cleave_hitbox().intersects(player.box().inset(-1.0, -1.0)):
				boss.swing_hit_player = true
				resolve_player_hit(Data.DamageKind.BOSS, boss.pos.x + float(boss.facing) * 38.0, boss.pos.y - 22.0, true, true)
			if boss.timer <= 0.0:
				if boss.phase == 2 and boss.combo_left > 0:
					boss.combo_left -= 1
					boss.state = BossState.CLEAVE_WINDUP
					boss.state_time = 0.0
					boss.timer = 0.26
					boss.facing = -1 if px < boss.pos.x else 1
					boss.swing_hit_player = false
					boss.sweep_sound_played = false
				else:
					boss.state = BossState.CLEAVE_RECOVER
					boss.state_time = 0.0
					boss.timer = 0.46 if boss.phase == 2 else 0.64
		BossState.CLEAVE_RECOVER:
			if boss.timer <= 0.0:
				after_boss_attack()
		BossState.DASH_WINDUP:
			if boss.timer <= 0.0:
				boss.state = BossState.DASH_ACTIVE
				boss.state_time = 0.0
				boss.timer = 0.5
				boss.swing_hit_player = false
				boss.sweep_sound_played = false
		BossState.DASH_ACTIVE:
			var speed: float = 440.0 if boss.phase == 2 else 365.0
			if not boss.sweep_sound_played:
				boss.sweep_sound_played = true
				play(SoundEffect.DODGE)
			boss.pos.x += float(boss.facing) * speed * d
			if rng.chance(0.55):
				burst(Vector2(boss.pos.x - float(boss.facing) * 8.0, ARENA_FLOOR_Y - 2.0), 1, [Data.rgb(0x8A6A7A), Data.rgb(0x5A4355)], 8.0, 30.0, 0.18, 0.32, 1, 2, -20.0, ParticleKind.DUST)
			var hit_boundary := false
			if boss.pos.x <= ARENA_MIN_X + 12.0:
				boss.pos.x = ARENA_MIN_X + 12.0
				hit_boundary = true
			if boss.pos.x >= ARENA_MAX_X - 12.0:
				boss.pos.x = ARENA_MAX_X - 12.0
				hit_boundary = true
			var rebounded := false
			if not boss.swing_hit_player and boss_dash_hitbox().intersects(player.box().inset(-1.0, -1.0)):
				boss.swing_hit_player = true
				var result: int = resolve_player_hit(Data.DamageKind.BOSS, boss.pos.x + float(boss.facing) * 24.0, boss.pos.y - 22.0, true, true)
				if result == HitOutcome.BLOCKED:
					rebounded = true
					boss.vel = Vector2.ZERO
					boss.state = BossState.DASH_RECOVER
					boss.state_time = 0.0
					boss.timer = 0.98
					add_shake(6.0, 0.32)
					show_toast("REBOUND! THE KING STAGGERS", 1.8)
					play(SoundEffect.GUARD_BREAK)
					burst(Vector2(boss.pos.x + float(boss.facing) * 26.0, boss.pos.y - 24.0), 20, [Data.rgb(0xFFFFFF), Data.rgb(0x8DF4FF), Data.rgb(0xFFE08A), Data.rgb(0xFF8A5A)], 35.0, 140.0, 0.25, 0.55, 1, 3, 160.0, ParticleKind.SPARK)
			if not rebounded:
				if hit_boundary:
					boss.state = BossState.DASH_RECOVER
					boss.state_time = 0.0
					boss.timer = 0.56 if boss.phase == 2 else 0.7
					add_shake(4.0, 0.25)
					burst(Vector2(boss.pos.x + float(boss.facing) * 12.0, ARENA_FLOOR_Y - 14.0), 12, [Data.rgb(0x8A6A7A), Data.rgb(0xB99AA0), Data.rgb(0x4A3552)], 25.0, 95.0, 0.25, 0.5, 1, 3, 200.0, ParticleKind.DEBRIS)
				elif boss.timer <= 0.0:
					boss.state = BossState.DASH_RECOVER
					boss.state_time = 0.0
					boss.timer = 0.42 if boss.phase == 2 else 0.56
		BossState.DASH_RECOVER:
			if boss.timer <= 0.0:
				after_boss_attack()
		BossState.LEAP_CROUCH:
			if boss.timer <= 0.0:
				var target: float = clampf(px, ARENA_MIN_X + 18.0, ARENA_MAX_X - 18.0)
				boss.leap_target_x = target
				var T: float = 0.72 if boss.phase == 2 else 0.80
				var g := 1100.0
				var y0: float = boss.pos.y
				boss.vel.y = (ARENA_FLOOR_Y - y0 - 0.5 * g * T * T) / T
				boss.vel.x = (target - boss.pos.x) / T
				boss.state = BossState.LEAP_AIR
				boss.state_time = 0.0
				boss.timer = 1.4
				boss.swing_hit_player = false
				burst(Vector2(boss.pos.x, ARENA_FLOOR_Y - 2.0), 12, [Data.rgb(0x8A6A7A), Data.rgb(0x5A4355), Data.rgb(0xFFB06A)], 25.0, 90.0, 0.2, 0.45, 1, 3, 80.0, ParticleKind.DUST)
				play(SoundEffect.JUMP)
		BossState.LEAP_AIR:
			boss.vel.y += 1100.0 * d
			boss.pos.x += boss.vel.x * d
			boss.pos.y += boss.vel.y * d
			boss.pos.x = clampf(boss.pos.x, ARENA_MIN_X + 12.0, ARENA_MAX_X - 12.0)
			if not boss.swing_hit_player and boss.vel.y > -80.0 and boss.box().inset(1.0, 1.0).intersects(player.box().inset(1.0, 1.0)):
				boss.swing_hit_player = true
				resolve_player_hit(Data.DamageKind.BOSS, boss.pos.x, boss.pos.y - 20.0, true, true)
			if boss.pos.y >= ARENA_FLOOR_Y and boss.vel.y > 0.0:
				boss.pos.y = ARENA_FLOOR_Y
				boss.vel = Vector2.ZERO
				boss.state = BossState.LEAP_RECOVER
				boss.state_time = 0.0
				boss.timer = 0.58 if boss.phase == 2 else 0.82
				boss.swing_hit_player = false
				on_boss_land()
		BossState.LEAP_RECOVER:
			if boss.timer <= 0.0:
				after_boss_attack()
		BossState.VOLLEY_WINDUP:
			if boss.timer <= 0.0:
				fire_boss_volley()
				boss.state = BossState.VOLLEY_RECOVER
				boss.state_time = 0.0
				boss.timer = 0.48 if boss.phase == 2 else 0.62
				play(SoundEffect.BOSS_CAST)
		BossState.VOLLEY_RECOVER:
			if boss.timer <= 0.0:
				after_boss_attack()

	if boss.pending_phase_shift and boss.state != BossState.LEAP_AIR and boss.state != BossState.DYING and boss.state != BossState.DEAD:
		start_phase_shift()

	if boss_contact_damaging() and boss.contact_cooldown <= 0.0 and not player.dead:
		if boss.box().inset(2.0, 2.0).intersects(player.box().inset(2.0, 2.0)):
			var outcome: int = resolve_player_hit(Data.DamageKind.BOSS, boss.pos.x, boss.pos.y - 20.0, true, true)
			if outcome == HitOutcome.BLOCKED:
				boss.contact_cooldown = 0.65
			elif outcome == HitOutcome.DAMAGED:
				boss.contact_cooldown = 0.8
			else:
				boss.contact_cooldown = 0.2
	boss.hp_chip += (float(boss.hp) - boss.hp_chip) * minf(1.0, 4.0 * d)


func boss_contact_damaging() -> bool:
	if not (boss.alive and boss.active):
		return false
	match boss.state:
		BossState.IDLE, BossState.DASH_ACTIVE, BossState.LEAP_AIR, BossState.DASH_WINDUP:
			return true
		_:
			return false


func boss_cleave_hitbox() -> World.RectD:
	var near_x: float = boss.pos.x + float(boss.facing) * 14.0
	var far_x: float = boss.pos.x + float(boss.facing) * 84.0
	var min_x: float = minf(near_x, far_x) - 12.0
	var max_x: float = maxf(near_x, far_x) + 12.0
	return World.RectD.new(min_x, boss.pos.y - 66.0, max_x - min_x, 68.0)


func boss_dash_hitbox() -> World.RectD:
	var x0: float = boss.pos.x + float(boss.facing) * 6.0
	var x1: float = boss.pos.x + float(boss.facing) * 48.0
	return World.RectD.new(minf(x0, x1), boss.pos.y - 48.0, absf(x1 - x0), 48.0)


func damage_boss(amount: int, reflected: bool) -> void:
	damage_boss_split(float(amount), 0.0, reflected)


func damage_boss_split(physical: float, magical: float, reflected: bool) -> void:
	if not boss.can_be_hit():
		return
	boss.last_physical_damage = physical
	boss.last_magical_damage = magical
	var amount: int = int(round(physical + magical))
	if amount <= 0:
		return
	boss.hp = maxi(0, boss.hp - amount)
	boss.flash = 0.14
	boss.invuln = 0.16 if reflected else 0.08
	var px: float = boss.pos.x + rng.range(-8.0, 8.0)
	var py: float = boss.pos.y - rng.range(14.0, 40.0)
	var point := Vector2(px, py)
	if reflected:
		burst(point, 18, [Data.rgb(0x8DF4FF), Data.rgb(0xFFE08A), Data.rgb(0xFFFFFF), Data.rgb(0x9C62FF)], 35.0, 150.0, 0.2, 0.5, 1, 3, 120.0, ParticleKind.SPARK)
	else:
		burst(point, 12, [Data.rgb(0xFFFFFF), Data.rgb(0xFFD36A), Data.rgb(0xFF7A4A)], 35.0, 150.0, 0.2, 0.5, 1, 3, 120.0, ParticleKind.SPARK)
	add_shake(5.0 if reflected else 2.8, 0.2)
	hitstop = maxf(hitstop, 0.06 if reflected else 0.04)
	play(SoundEffect.REFLECT if reflected else SoundEffect.BOSS_HIT)
	if boss.hp <= 0:
		start_boss_death()
		return
	if boss.phase == 1 and boss.hp <= boss.max_hp / 2:
		if boss.state == BossState.LEAP_AIR:
			boss.pending_phase_shift = true
		else:
			start_phase_shift()


func start_boss_death() -> void:
	boss.hp = 0
	boss.alive = false
	boss.active = true
	boss.state = BossState.DYING
	boss.timer = 2.15
	boss.state_time = 0.0
	boss.death_fx_timer = 0.0
	boss.vel = Vector2.ZERO
	boss.pos.y = ARENA_FLOOR_Y
	add_shake(9.0, 0.6)
	hitstop = 0.14
	player.i_frames = maxf(player.i_frames, 4.0)
	var kept: Array = []
	for pr in projectiles:
		if pr.friendly:
			kept.append(pr)
		else:
			spawn_puff(pr.pos, Data.rgb(0xFF8A4A))
	projectiles = kept
	play(SoundEffect.BOSS_DEATH)


func debug_kill_boss() -> void:
	start_boss_death()


func debug_damage_boss(amount: int, reflected: bool = false) -> void:
	boss.invuln = 0.0
	damage_boss(amount, reflected)


# MARK: HUD helpers

func compute_rank() -> String:
	# Ember Motes are purely healing supplies; rank only considers deaths and
	# clear time, never how many motes are saved at the end of a run.
	var score: int = 0
	if stats.deaths == 0:
		score += 3
	elif stats.deaths <= 2:
		score += 1
	if stats.time < 480.0:
		score += 1
	if score >= 4:
		return "S"
	if score >= 3:
		return "A"
	if score >= 1:
		return "B"
	return "C"


static func format_time(t: float) -> String:
	var total: int = maxi(0, int(t))
	return "%02d:%02d" % [total / 60, total % 60]


func current_objective() -> String:
	if not (player.sword_upgraded or player.emberbrand_owned):
		return "FIND THE EMBERBRAND IN THE CATACOMBS"
	if not (player.shield_upgraded or player.aegis_owned):
		return "CLAIM THE AEGIS CORE FROM THE RELIQUARY"
	if not gate3_broken():
		return "RAISE THE AEGIS [K] TO SHATTER THE HEX WARD"
	if not boss_defeated:
		return "ENTER THE THRONE OF ASH AND DEFEAT THE HOLLOW KING"
	return "THE KEEP IS QUIET"

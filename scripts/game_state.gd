extends RefCounted

var editor_requested: bool = false
const AreaReplica = preload("res://areas/ashen_gate/area.gd")
var replica_rows: Array = []
var replica_definitions: Array = []
# Aegis of Ash - complete game rules and simulation (renderer-agnostic).

const Data = preload("res://scripts/data.gd")
const Progression = preload("res://scripts/progression.gd")
const World = preload("res://scripts/world.gd")
const Controls = preload("res://scripts/controls.gd")

signal sound_played(effect: int)

const Constants = preload("res://scripts/constants.gd")
const Entities = preload("res://scripts/entities.gd")
const UI = preload("res://scripts/systems/ui.gd")
const PlayerCombat = preload("res://scripts/systems/player_combat.gd")
const Player = preload("res://scripts/systems/player.gd")
const Rooms = preload("res://scripts/systems/rooms.gd")
const Boss = preload("res://scripts/systems/boss.gd")
const Enemies = preload("res://scripts/systems/enemies.gd")
const Projectiles = preload("res://scripts/systems/projectiles.gd")
const Particles = preload("res://scripts/systems/particles.gd")

# Re-export shared enums/constants and entity types on the state class so
# existing GS.* references across scripts and tests remain unchanged.
const HitOutcome = Constants.HitOutcome
const PlayerPose = Constants.PlayerPose
const EnemyKind = Constants.EnemyKind
const EnemyState = Constants.EnemyState
const BossState = Constants.BossState
const BossMove = Constants.BossMove
const ParticleKind = Constants.ParticleKind
const ProjectileKind = Constants.ProjectileKind
const SoundEffect = Constants.SoundEffect
const SURFACE_ROW = Constants.SURFACE_ROW
const ARENA_EDGE_MARGIN = Constants.ARENA_EDGE_MARGIN
const ARENA_TRIGGER_MARGIN = Constants.ARENA_TRIGGER_MARGIN
const ARENA_MIN_X = Constants.ARENA_MIN_X
const ARENA_MAX_X = Constants.ARENA_MAX_X
const ARENA_FLOOR_Y = Constants.ARENA_FLOOR_Y
const ARENA_TRIGGER_X = Constants.ARENA_TRIGGER_X
const ARENA_TRIGGER_RIGHT_MARGIN = Constants.ARENA_TRIGGER_RIGHT_MARGIN
const ARENA_TRIGGER_FLOOR_TOLERANCE = Constants.ARENA_TRIGGER_FLOOR_TOLERANCE
const ARENA_DASH_MARGIN = Constants.ARENA_DASH_MARGIN
const ARENA_LEAP_TARGET_MARGIN = Constants.ARENA_LEAP_TARGET_MARGIN
const GATE1_TILES = Constants.GATE1_TILES
const GATE2_TILES = Constants.GATE2_TILES
const GATE3_TILES = Constants.GATE3_TILES
const ROOM_UNDERGROUND_CLEAR_Y = Constants.ROOM_UNDERGROUND_CLEAR_Y
const GATE1_HUB_RIGHT_X = Constants.GATE1_HUB_RIGHT_X
const GATE1_ENTER_MIN_X = Constants.GATE1_ENTER_MIN_X
const GATE1_ENTER_MAX_X = Constants.GATE1_ENTER_MAX_X
const GATE1_RAMPARTS_LEFT_X = Constants.GATE1_RAMPARTS_LEFT_X
const GATE1_RETURN_MAX_X = Constants.GATE1_RETURN_MAX_X
const GATE1_RETURN_MIN_X = Constants.GATE1_RETURN_MIN_X
const GATE3_RAMPARTS_RIGHT_X = Constants.GATE3_RAMPARTS_RIGHT_X
const GATE3_ENTER_MIN_X = Constants.GATE3_ENTER_MIN_X
const GATE3_ENTER_MAX_X = Constants.GATE3_ENTER_MAX_X
const GATE3_APPROACH_LEFT_X = Constants.GATE3_APPROACH_LEFT_X
const GATE3_RETURN_MAX_X = Constants.GATE3_RETURN_MAX_X
const GATE3_RETURN_MIN_X = Constants.GATE3_RETURN_MIN_X
const SHAFT_MIN_X = Constants.SHAFT_MIN_X
const SHAFT_MAX_X = Constants.SHAFT_MAX_X
const FLOOR_GATE_MIN_X = Constants.FLOOR_GATE_MIN_X
const FLOOR_GATE_MAX_X = Constants.FLOOR_GATE_MAX_X
const PLAYER_WIDTH = Constants.PLAYER_WIDTH
const PLAYER_HEIGHT = Constants.PLAYER_HEIGHT
const PLAYER_MAX_HP = Constants.PLAYER_MAX_HP
const PLAYER_STAMINA_MAX = Constants.PLAYER_STAMINA_MAX
const PLAYER_STAMINA_ATTACK_COST = Constants.PLAYER_STAMINA_ATTACK_COST
const PLAYER_STAMINA_DODGE_COST = Constants.PLAYER_STAMINA_DODGE_COST
const PLAYER_STAMINA_BLOCK_TIER_COST = Constants.PLAYER_STAMINA_BLOCK_TIER_COST
const PLAYER_STAMINA_BREAK_REFILL = Constants.PLAYER_STAMINA_BREAK_REFILL
const PLAYER_STAMINA_REGEN_DELAY = Constants.PLAYER_STAMINA_REGEN_DELAY
const PLAYER_STAMINA_REGEN_RATE = Constants.PLAYER_STAMINA_REGEN_RATE
const PLAYER_GUARD_MAX = Constants.PLAYER_GUARD_MAX
const PLAYER_GUARD_BREAK_REFILL = Constants.PLAYER_GUARD_BREAK_REFILL
const PLAYER_GUARD_REGEN_DELAY = Constants.PLAYER_GUARD_REGEN_DELAY
const PLAYER_GUARD_REGEN_RATE = Constants.PLAYER_GUARD_REGEN_RATE
const PLAYER_DODGE_DURATION = Constants.PLAYER_DODGE_DURATION
const PLAYER_DODGE_COOLDOWN = Constants.PLAYER_DODGE_COOLDOWN
const PLAYER_DODGE_CANCEL_COOLDOWN = Constants.PLAYER_DODGE_CANCEL_COOLDOWN
const PLAYER_DODGE_END_SPEED = Constants.PLAYER_DODGE_END_SPEED
const PLAYER_DODGE_IFRAME_CUTOFF = Constants.PLAYER_DODGE_IFRAME_CUTOFF
const PLAYER_JUMP_CUT_SPEED = Constants.PLAYER_JUMP_CUT_SPEED
const PLAYER_ATTACK_MOVE_SPEED = Constants.PLAYER_ATTACK_MOVE_SPEED
const PLAYER_COYOTE_TIME = Constants.PLAYER_COYOTE_TIME
const PLAYER_JUMP_BUFFER_TIME = Constants.PLAYER_JUMP_BUFFER_TIME
const PLAYER_ATTACK_BUFFER_TIME = Constants.PLAYER_ATTACK_BUFFER_TIME
const PLAYER_DROP_TIME = Constants.PLAYER_DROP_TIME
const PLAYER_STEP_DUST_INTERVAL = Constants.PLAYER_STEP_DUST_INTERVAL
const PLAYER_STEP_DUST_SPEED = Constants.PLAYER_STEP_DUST_SPEED
const PLAYER_LAND_DUST_SPEED = Constants.PLAYER_LAND_DUST_SPEED
const PLAYER_HURT_TIME = Constants.PLAYER_HURT_TIME
const PLAYER_IFRAME_TIME = Constants.PLAYER_IFRAME_TIME
const PLAYER_HURT_KNOCKBACK_X = Constants.PLAYER_HURT_KNOCKBACK_X
const PLAYER_HURT_KNOCKBACK_Y = Constants.PLAYER_HURT_KNOCKBACK_Y
const MAX_MOTES = Constants.MAX_MOTES
const MOTE_DROP_CHANCE = Constants.MOTE_DROP_CHANCE
const BOSS_FLAMES_REWARD = Constants.BOSS_FLAMES_REWARD
const GRAVITY = Constants.GRAVITY
const MAX_FALL = Constants.MAX_FALL
const MOVE_SPEED = Constants.MOVE_SPEED
const GROUND_ACCEL = Constants.GROUND_ACCEL
const AIR_ACCEL = Constants.AIR_ACCEL
const GROUND_FRICTION = Constants.GROUND_FRICTION
const AIR_FRICTION = Constants.AIR_FRICTION
const JUMP_SPEED = Constants.JUMP_SPEED
const DODGE_SPEED = Constants.DODGE_SPEED
const HUSK_HP = Constants.HUSK_HP
const HUSK_WIDTH = Constants.HUSK_WIDTH
const HUSK_HEIGHT = Constants.HUSK_HEIGHT
const SENTINEL_HP = Constants.SENTINEL_HP
const SENTINEL_WIDTH = Constants.SENTINEL_WIDTH
const SENTINEL_HEIGHT = Constants.SENTINEL_HEIGHT
const BAT_HP = Constants.BAT_HP
const BAT_WIDTH = Constants.BAT_WIDTH
const BAT_HEIGHT = Constants.BAT_HEIGHT
const ENEMY_HURT_TIME = Constants.ENEMY_HURT_TIME
const BOSS_SPAWN_X = Constants.BOSS_SPAWN_X
const BOSS_SPAWN_RESET_MARGIN = Constants.BOSS_SPAWN_RESET_MARGIN
const BOSS_WIDTH = Constants.BOSS_WIDTH
const BOSS_HEIGHT = Constants.BOSS_HEIGHT
const BOSS_MAX_HP = Constants.BOSS_MAX_HP
const BOSS_HP_CHIP_RATE = Constants.BOSS_HP_CHIP_RATE
const BOSS_IDLE_SPEED_P1 = Constants.BOSS_IDLE_SPEED_P1
const BOSS_IDLE_SPEED_P2 = Constants.BOSS_IDLE_SPEED_P2
const BOSS_DASH_SPEED_P1 = Constants.BOSS_DASH_SPEED_P1
const BOSS_DASH_SPEED_P2 = Constants.BOSS_DASH_SPEED_P2
const BOSS_VOLLEY_SPEED_P1 = Constants.BOSS_VOLLEY_SPEED_P1
const BOSS_VOLLEY_SPEED_P2 = Constants.BOSS_VOLLEY_SPEED_P2
const BOSS_SHOCKWAVE_SPEED_P1 = Constants.BOSS_SHOCKWAVE_SPEED_P1
const BOSS_SHOCKWAVE_SPEED_P2 = Constants.BOSS_SHOCKWAVE_SPEED_P2
const BOSS_CONTACT_COOLDOWN_BLOCKED = Constants.BOSS_CONTACT_COOLDOWN_BLOCKED
const BOSS_CONTACT_COOLDOWN_HIT = Constants.BOSS_CONTACT_COOLDOWN_HIT
const BOSS_CONTACT_COOLDOWN_OTHER = Constants.BOSS_CONTACT_COOLDOWN_OTHER
const RNG = Entities.RNG
const InputState = Entities.InputState
const RunStats = Entities.RunStats
const Checkpoint = Entities.Checkpoint
const EmberMote = Entities.EmberMote
const WorldItem = Entities.WorldItem
const Particle = Entities.Particle
const Projectile = Entities.Projectile
const PlayerData = Entities.PlayerData
const EnemySpawn = Entities.EnemySpawn
const EnemyData = Entities.EnemyData
const BossData = Entities.BossData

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
var inventory_page: int = Data.InventoryPage.INVENTORY
var inventory_menu_selection: int = 0
var inventory_menu_hover: int = -1
var inventory_slot: int = Data.EquipSlot.WEAPON
var inventory_item: int = Data.WeaponKind.WORN_BLADE
var inventory_hover_tab: int = -1
var inventory_hover_item: int = -1
var inventory_hover_equip: bool = false
var inventory_hover_back: bool = false
var inventory_hover_close: bool = false
var inventory_stats_index: int = 0
var inventory_stats_hover: int = -1
var inventory_hover_stats_spend: bool = false
var inventory_hover_description: bool = false
var inventory_description_open: bool = false
var quit_confirmed: bool = false
var ui_time: float = 0.0
var run_time: float = 0.0
var title_knight_time: float = 0.0
var player: PlayerData = PlayerData.new()
var progression: Progression.CharacterProgression:
	get:
		return player.progression if player != null else null
var character_progression: Progression.CharacterProgression:
	get:
		return progression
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
# Merged corner gain animation; all fields clear when the timer finishes.
var flames_gain_anim_active: bool = false
var flames_gain_anim_timer: float = 0.0
var flames_gain_anim_duration: float = 0.9
var flames_gain_anim_start_total: int = 0
var flames_gain_anim_end_total: int = 0
var flames_gain_anim_amount: int = 0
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
	replica_definitions = AreaReplica.definitions()
	replica_rows = AreaReplica.map_rows()
	init_setup()


func play(s: int) -> void:
	sound_played.emit(s)


func _enemy_kind_from_def(kind_name: String) -> int:
	return Enemies._enemy_kind_from_def(self, kind_name)


func _item_kind_from_def(kind_name: String) -> int:
	match kind_name:
		"SWORD", "EMBERBRAND":
			# SWORD is the legacy name for the Emberbrand pickup.
			return Data.ItemKind.SWORD
		"SHIELD":
			return Data.ItemKind.SHIELD
		"ARMOR_MAIL":
			return Data.ItemKind.ARMOR_MAIL
		"ARMOR_PLATE":
			return Data.ItemKind.ARMOR_PLATE
		"ARMOR_STRAWLET", "STRAWLET":
			return Data.ItemKind.ARMOR_STRAWLET
		"MOTE":
			return Data.ItemKind.MOTE
		"SPARK":
			return Data.ItemKind.SPARK
	return Data.ItemKind.SWORD


func init_setup() -> void:
	# Validate level/zone/room identity and map geometry once, then load safe
	# shrines, enemy spawns and world items from each level folder's definition.
	Data.validate_levels()
	checkpoints = []
	enemy_spawns = []
	items = []
	var raw_items: Array = []
	var definitions: Array = replica_definitions if not replica_definitions.is_empty() else Data.level_defs()
	for def in definitions:
		if def.has("checkpoint"):
			var cp_def: Dictionary = def["checkpoint"]
			var cp := Checkpoint.new(
				float(cp_def["shrine_x"]),
				float(cp_def["floor_y"]),
				float(cp_def["respawn_x"]),
				str(cp_def["name"]))
			cp.room = Data.room_for_position(cp.shrine_x, cp.floor_y - 1.0)
			checkpoints.append(cp)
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
		var wi := WorldItem.new(
			_item_kind_from_def(str(it["kind"])),
			float(it["x"]),
			float(it["y"]),
			false)
		wi.room = Data.room_for_position(wi.x, wi.y)
		items.append(wi)
	_ensure_fallback_checkpoint()
	motes = []
	reset_new_run()
	screen = Data.ScreenState.TITLE
	reset_title_scene()


func _ensure_fallback_checkpoint() -> void:
	if checkpoints.is_empty():
		push_error("No checkpoints found in level definitions; using fallback checkpoint.")
		var fallback := Checkpoint.new(136.0, 480.0, 136.0, "FALLBACK")
		fallback.room = Data.room_for_position(fallback.shrine_x, fallback.floor_y - 1.0)
		checkpoints.append(fallback)


func _make_spawn(kind: int, x: float, y: float, mn: float, mx: float, face: int) -> EnemySpawn:
	return Enemies._make_spawn(self, kind, x, y, mn, mx, face)


func build_enemies() -> void:
	Enemies.build_enemies(self)


func reset_boss() -> void:
	Boss.reset_boss(self)


func reset_new_run() -> void:
	_ensure_fallback_checkpoint()
	map = World.LevelMap.new(replica_rows)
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
	_clear_flame_gain_animation()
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


func start_area_replica() -> void:
	replica_definitions = AreaReplica.definitions()
	replica_rows = AreaReplica.map_rows()
	init_setup()
	start_new_run()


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
	_update_flame_gain_animation(dt)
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
	UI._step_title_menu(self, input)


func _step_options_menu(input: InputState, from_pause: bool = false) -> void:
	UI._step_options_menu(self, input, from_pause)


func _activate_options_item(index: int, from_pause: bool = false) -> void:
	UI._activate_options_item(self, index, from_pause)


func _leave_options_menu(from_pause: bool) -> void:
	UI._leave_options_menu(self, from_pause)


func _back_to_main_menu() -> void:
	UI._back_to_main_menu(self)


func _open_menu_page(page: int) -> void:
	UI._open_menu_page(self, page)


func _activate_menu_button(index: int) -> void:
	UI._activate_menu_button(self, index)


func _step_areas_menu(input: InputState) -> void:
	UI._step_areas_menu(self, input)


func _activate_areas_menu_item(index: int) -> void:
	UI._activate_areas_menu_item(self, index)


func _step_paused(input: InputState) -> void:
	UI._step_paused(self, input)


func _activate_pause_selection() -> void:
	UI._activate_pause_selection(self)


func _activate_pause_selection_at(index: int) -> void:
	UI._activate_pause_selection_at(self, index)


func _clear_inventory_hover() -> void:
	UI._clear_inventory_hover(self)


func _open_inventory() -> void:
	UI._open_inventory(self)


func _close_inventory() -> void:
	UI._close_inventory(self)


func _back_to_inventory_menu() -> void:
	UI._back_to_inventory_menu(self)


func _choose_inventory_page(index: int) -> void:
	UI._choose_inventory_page(self, index)


func _step_inventory_choice(input: InputState) -> void:
	UI._step_inventory_choice(self, input)


func _step_inventory_stats(input: InputState) -> void:
	UI._step_inventory_stats(self, input)


func _select_inventory_tab(slot: int) -> void:
	UI._select_inventory_tab(self, slot)


func _equip_inventory_selection() -> bool:
	return UI._equip_inventory_selection(self)


func _cycle_inventory_selection(dir: int) -> void:
	UI._cycle_inventory_selection(self, dir)


func _step_inventory(input: InputState) -> void:
	UI._step_inventory(self, input)


func equipment_current(slot: int) -> int:
	return UI.equipment_current(self, slot)


func equipped_shield_kind() -> int:
	return UI.equipped_shield_kind(self)


func equipment_options(slot: int) -> Array:
	return UI.equipment_options(self, slot)


func _equip_item(slot: int, item: int) -> void:
	UI._equip_item(self, slot, item)


func _equip_armor(index: int) -> void:
	UI._equip_armor(self, index)


func stat_value(stat) -> float:
	return player.stat_value(stat)


func stat_level(stat) -> int:
	return player.stat_level(stat)


func upgrade_stat(stat, levels: int = 1) -> bool:
	return player.upgrade_stat(stat, levels)


func spark_count() -> int:
	return player.progression.spark_count()


func add_sparks(amount: int = 1) -> void:
	player.progression.add_sparks(amount)


func flame_count() -> int:
	return player.progression.flame_count()


func flame_reward_for_enemy(kind: int) -> int:
	return Enemies.flame_reward_for_enemy(kind)


func add_flames(amount: int) -> void:
	if amount <= 0 or player == null or player.progression == null:
		return
	var old_total: int = player.progression.flames
	player.progression.add_flames(amount)
	var new_total: int = player.progression.flames
	if not flames_gain_anim_active:
		flames_gain_anim_active = true
		flames_gain_anim_start_total = old_total
		flames_gain_anim_amount = amount
	else:
		flames_gain_anim_amount += amount
	flames_gain_anim_end_total = new_total
	flames_gain_anim_timer = flames_gain_anim_duration


func _update_flame_gain_animation(dt: float) -> void:
	if not flames_gain_anim_active:
		return
	flames_gain_anim_timer = maxf(0.0, flames_gain_anim_timer - dt)
	if flames_gain_anim_timer <= 0.0:
		_clear_flame_gain_animation()


func _clear_flame_gain_animation() -> void:
	flames_gain_anim_active = false
	flames_gain_anim_timer = 0.0
	flames_gain_anim_start_total = 0
	flames_gain_anim_end_total = 0
	flames_gain_anim_amount = 0


func flame_gain_progress() -> float:
	if not flames_gain_anim_active or flames_gain_anim_duration <= 0.0:
		return 1.0
	return clampf(1.0 - flames_gain_anim_timer / flames_gain_anim_duration, 0.0, 1.0)


func flame_gain_display_total() -> int:
	var t: float = flame_gain_progress()
	return roundi(lerpf(float(flames_gain_anim_start_total), float(flames_gain_anim_end_total), t))


func spend_spark(stat) -> bool:
	return player.progression.spend_spark(stat)


func reset_progression() -> void:
	if player != null and player.progression != null:
		player.progression.reset()


func _wants_quit(input: InputState) -> bool:
	return UI._wants_quit(self, input)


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
	return Rooms.clamp_camera_x(self, x)


func clamp_camera_y(y: float) -> float:
	return Rooms.clamp_camera_y(self, y)


func room_camera_target(room_id: int, pos: Vector2, facing: int) -> Vector2:
	return Rooms.room_camera_target(self, room_id, pos, facing)


func update_camera(dt: float, snap: bool = false) -> void:
	Rooms.update_camera(self, dt, snap)


static func transition_ease(t: float) -> float:
	return Rooms.transition_ease(t)


func add_shake(magnitude: float, duration: float = 0.22) -> void:
	Rooms.add_shake(self, magnitude, duration)


func update_shake(dt: float) -> void:
	Rooms.update_shake(self, dt)


func camera_shake_x() -> int:
	return Rooms.camera_shake_x(self)


func camera_shake_y() -> int:
	return Rooms.camera_shake_y(self)


# MARK: Zone & boss trigger

func check_boss_trigger() -> void:
	if boss_defeated or boss.active or boss.state != BossState.DORMANT:
		return
	if player.pos.x >= ARENA_TRIGGER_X and player.pos.x < ARENA_MAX_X + ARENA_TRIGGER_RIGHT_MARGIN and player.pos.y <= ARENA_FLOOR_Y + ARENA_TRIGGER_FLOOR_TOLERANCE:
		start_boss_fight()


func start_boss_fight() -> void:
	Boss.start_boss_fight(self)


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

func _gate_tiles_broken(tiles: Array) -> bool:
	return Rooms._gate_tiles_broken(self, tiles)


func gate1_broken() -> bool:
	return Rooms.gate1_broken(self)


func gate2_broken() -> bool:
	return Rooms.gate2_broken(self)


func gate3_broken() -> bool:
	return Rooms.gate3_broken(self)


func enemy_room(e: EnemyData) -> int:
	return Rooms.enemy_room(self, e)


func checkpoint_room(cp: Checkpoint) -> int:
	return Rooms.checkpoint_room(self, cp)


func item_room(it: WorldItem) -> int:
	return Rooms.item_room(self, it)


func mote_room(m: EmberMote) -> int:
	return Rooms.mote_room(self, m)


func transition_visual_mix() -> float:
	return Rooms.transition_visual_mix(self)


func start_transition(to_room: int, dir: Vector2i) -> void:
	Rooms.start_transition(self, to_room, dir)


func update_transition(dt: float) -> void:
	Rooms.update_transition(self, dt)


func _complete_transition() -> void:
	Rooms._complete_transition(self)


func surface_floor_under(x: float) -> bool:
	return Rooms.surface_floor_under(self, x)


func check_room_transition(prev_y: float) -> bool:
	return Rooms.check_room_transition(self, prev_y)


# MARK: Player update

func update_player(input: InputState, dt: float) -> void:
	Player.update_player(self, input, dt)


func start_platform_drop() -> void:
	Player.start_platform_drop(self)


func is_standing_on_platform_only() -> bool:
	return Player.is_standing_on_platform_only(self)


func start_dodge(dir: int) -> void:
	Player.start_dodge(self, dir)


func equipped_weapon_kind() -> int:
	return Player.equipped_weapon_kind(self)


func weapon_attack_speed() -> float:
	return Player.weapon_attack_speed(self)


func player_move_speed() -> float:
	return Player.player_move_speed(self)


func player_jump_speed() -> float:
	return Player.player_jump_speed(self)


func player_dodge_cooldown() -> float:
	return Player.player_dodge_cooldown(self)


func max_motes() -> int:
	return Progression.effective_max_motes(player.progression if player != null else null)


func start_attack() -> void:
	Player.start_attack(self)


func weapon_range_level() -> float:
	return Player.weapon_range_level(self)


func weapon_range_px() -> float:
	return Player.weapon_range_px(self)


func sword_hitbox() -> Rect2:
	return Player.sword_hitbox(self)


func weapon_damage_split() -> Dictionary:
	return Player.weapon_damage_split(self)


func process_sword_hits() -> void:
	Player.process_sword_hits(self)


func on_cracked_broken(removed: Array) -> void:
	Player.on_cracked_broken(self, removed)


func handle_ward_and_hints() -> void:
	Player.handle_ward_and_hints(self)


# MARK: Pickups & checkpoints

func handle_pickups() -> void:
	Player.handle_pickups(self)


func pending_mote_count() -> int:
	return Player.pending_mote_count(self)


func maybe_drop_mote(point: Vector2) -> bool:
	return Player.maybe_drop_mote(self, point)


func use_ember_mote() -> void:
	Player.use_ember_mote(self)


func collect_item(kind: int, point: Vector2) -> void:
	Player.collect_item(self, kind, point)


func handle_checkpoint(input: InputState) -> void:
	Player.handle_checkpoint(self, input)


func rest_at_checkpoint(index: int) -> void:
	Player.rest_at_checkpoint(self, index)


# MARK: Damage to player

func block_stamina_cost(damage_kind: int) -> float:
	var shield_kind: int = player.equipped_shield if player != null else Data.ShieldKind.NO_SHIELD
	return PlayerCombat.block_stamina_cost_for_shield(shield_kind, damage_kind)


func block_cost(is_projectile: bool, heavy: bool) -> float:
	return PlayerCombat.block_cost(self, is_projectile, heavy)


func resolve_player_hit(damage_kind: int, source_x: float, source_y: float, blockable: bool, heavy: bool, is_projectile: bool = false, raw_hearts: float = -1.0, damage_type: int = 0) -> int:
	return PlayerCombat.resolve_player_hit(self, damage_kind, source_x, source_y, blockable, heavy, is_projectile, raw_hearts, damage_type)


func start_player_death() -> void:
	PlayerCombat.start_player_death(self)


func debug_kill_player_for_test() -> void:
	PlayerCombat.debug_kill_player_for_test(self)


func perform_respawn(manual: bool) -> void:
	PlayerCombat.perform_respawn(self, manual)


# MARK: Spikes

func check_player_spikes() -> void:
	PlayerCombat.check_player_spikes(self)


# MARK: Enemies

func enemy_body_box(e: EnemyData) -> Rect2:
	return Enemies.enemy_body_box(self, e)


func update_enemies(dt: float) -> void:
	Enemies.update_enemies(self, dt)


func enemy_common_timers(i: int, dt: float) -> void:
	Enemies.enemy_common_timers(self, i, dt)


func update_husk(i: int, dt: float) -> void:
	Enemies.update_husk(self, i, dt)


func update_sentinel(i: int, dt: float) -> void:
	Enemies.update_sentinel(self, i, dt)


func sentinel_has_line_of_sight(e: EnemyData) -> bool:
	return Enemies.sentinel_has_line_of_sight(self, e)


func fire_sentinel_bolt(i: int) -> void:
	Enemies.fire_sentinel_bolt(self, i)


func integrate_bat(i: int, dt: float) -> void:
	Enemies.integrate_bat(self, i, dt)


func update_bat(i: int, dt: float) -> void:
	Enemies.update_bat(self, i, dt)


func resolve_enemy_contact(i: int) -> void:
	Enemies.resolve_enemy_contact(self, i)


func damage_enemy(i: int, amount: int, from_x: float) -> void:
	Enemies.damage_enemy(self, i, amount, from_x)


func damage_enemy_split(i: int, physical: float, magical: float, from_x: float) -> void:
	Enemies.damage_enemy_split(self, i, physical, magical, from_x)


func nearest_reflect_target(point: Vector2):
	return Projectiles.nearest_reflect_target(self, point)


func make_projectile(pos: Vector2, vel: Vector2, radius: float, friendly: bool, kind: int, damage: int, reflectable: bool, life: float) -> Projectile:
	return Projectiles.make_projectile(self, pos, vel, radius, friendly, kind, damage, reflectable, life)


func update_projectiles(dt: float) -> void:
	Projectiles.update_projectiles(self, dt)


# MARK: Particles

func add_particle(p: Particle) -> void:
	Particles.add_particle(self, p)


func spawn_burst(point: Vector2, count: int, colors: Array, speed_lo: float, speed_hi: float, life_lo: float, life_hi: float, size_lo: int, size_hi: int, gravity: float, kind: int) -> void:
	Particles.spawn_burst(self, point, count, colors, speed_lo, speed_hi, life_lo, life_hi, size_lo, size_hi, gravity, kind)


func spawn_dust(point: Vector2, count: int, dir: int) -> void:
	Particles.spawn_dust(self, point, count, dir)


func spawn_puff(point: Vector2, color: Color) -> void:
	Particles.spawn_puff(self, point, color)


func spawn_clang(point: Vector2, color: Color) -> void:
	Particles.spawn_clang(self, point, color)


func update_particles(dt: float) -> void:
	Particles.update_particles(self, dt)


# MARK: Boss

func update_dying_boss(dt: float) -> void:
	Boss.update_dying_boss(self, dt)


func finish_run() -> void:
	Boss.finish_run(self)


func boss_move_x(speed: float, dt: float) -> void:
	Boss.boss_move_x(self, speed, dt)


func choose_boss_move() -> void:
	Boss.choose_boss_move(self)


func after_boss_attack() -> void:
	Boss.after_boss_attack(self)


func start_phase_shift() -> void:
	Boss.start_phase_shift(self)


func fire_boss_volley() -> void:
	Boss.fire_boss_volley(self)


func on_boss_land() -> void:
	Boss.on_boss_land(self)


func update_boss(dt: float) -> void:
	Boss.update_boss(self, dt)


func boss_contact_damaging() -> bool:
	return Boss.boss_contact_damaging(self)


func boss_cleave_hitbox() -> Rect2:
	return Boss.boss_cleave_hitbox(self)


func boss_dash_hitbox() -> Rect2:
	return Boss.boss_dash_hitbox(self)


func damage_boss_split(physical: float, magical: float, reflected: bool) -> void:
	Boss.damage_boss_split(self, physical, magical, reflected)


func start_boss_death() -> void:
	Boss.start_boss_death(self)


func debug_kill_boss() -> void:
	Boss.debug_kill_boss(self)


func debug_damage_boss(amount: int, reflected: bool = false) -> void:
	Boss.debug_damage_boss(self, amount, reflected)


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


# Retained gameplay objective text helper; not currently drawn by the HUD.
func current_objective() -> String:
	if not player.owns_weapon(Data.WeaponKind.EMBERBRAND):
		return "FIND THE %s IN THE CATACOMBS" % Data.equipment_name(Data.EquipSlot.WEAPON, Data.WeaponKind.EMBERBRAND)
	if not player.owns_shield(Data.ShieldKind.AEGIS_CORE):
		return "CLAIM THE %s FROM THE RELIQUARY" % Data.equipment_name(Data.EquipSlot.SHIELD, Data.ShieldKind.AEGIS_CORE)
	if not gate3_broken():
		return "RAISE THE AEGIS [K] TO SHATTER THE HEX WARD"
	if not boss_defeated:
		return "ENTER THE THRONE OF ASH AND DEFEAT THE HOLLOW KING"
	return "THE KEEP IS QUIET"

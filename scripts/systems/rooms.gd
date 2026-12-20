extends RefCounted
# Camera bounds, shake effects, room queries, gates and room transitions.

const Data = preload("res://scripts/data.gd")
const Constants = preload("res://scripts/constants.gd")
const Entities = preload("res://scripts/entities.gd")

const BossState = Constants.BossState
const SURFACE_ROW = Constants.SURFACE_ROW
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
const Checkpoint = Entities.Checkpoint
const EmberMote = Entities.EmberMote
const WorldItem = Entities.WorldItem
const PlayerData = Entities.PlayerData
const EnemyData = Entities.EnemyData
static func clamp_camera_x(g, x: float) -> float:
	var a: Dictionary = Data.room_camera(g.current_room)
	return clampf(x, a.min_x, a.max_x)

static func clamp_camera_y(g, y: float) -> float:
	var a: Dictionary = Data.room_camera(g.current_room)
	return clampf(y, a.min_y, a.max_y)

static func room_camera_target(g, room_id: int, pos: Vector2, facing: int) -> Vector2:
	var a: Dictionary = Data.room_camera(room_id)
	if room_id == Data.Room.APPROACH and ((g.boss.active and (g.boss.alive or g.boss.state == BossState.DYING)) or g.screen == Data.ScreenState.ENDING):
		return Vector2(a.max_x, 284.0)
	var tx: float = clampf(pos.x + float(facing) * 22.0 - float(Data.WIDTH) * 0.5, a.min_x, a.max_x)
	var ty: float = clampf(pos.y - 166.0, a.min_y, a.max_y)
	return Vector2(tx, ty)

static func update_camera(g, dt: float, snap: bool = false) -> void:
	var target: Vector2 = g.room_camera_target(g.current_room, g.player.pos, g.player.facing)
	if snap:
		g.camera = target
		return
	var k: float = 1.0 - exp(-(6.5 if g.boss.active else 8.0) * dt)
	g.camera.x += (target.x - g.camera.x) * k
	g.camera.y += (target.y - g.camera.y) * k

static func transition_ease(t: float) -> float:
	# Smootherstep: zero velocity and acceleration at both ends.
	var x: float = clampf(t, 0.0, 1.0)
	return x * x * x * (x * (x * 6.0 - 15.0) + 10.0)

static func add_shake(g, magnitude: float, duration: float = 0.22) -> void:
	if magnitude >= g.shake_mag or g.shake_time <= 0.0:
		g.shake_mag = magnitude
		g.shake_time = duration
		g.shake_duration = duration

static func update_shake(g, dt: float) -> void:
	if g.shake_time > 0.0:
		g.shake_time = maxf(0.0, g.shake_time - dt)
		var strength: float = g.shake_mag * (g.shake_time / maxf(0.001, g.shake_duration))
		g.shake_offset = Vector2(float(g.rng.int_range(-100, 100)) / 100.0 * strength, float(g.rng.int_range(-100, 100)) / 100.0 * strength)
	else:
		g.shake_offset = Vector2.ZERO
		g.shake_mag = 0.0

static func camera_shake_x(g) -> int:
	return roundi(g.camera.x + g.shake_offset.x)

static func camera_shake_y(g) -> int:
	return roundi(g.camera.y + g.shake_offset.y)

static func enemy_room(g, e: EnemyData) -> int:
	if e.room < 0:
		e.room = Data.room_for_position(e.home.x, e.home.y)
	return e.room

static func checkpoint_room(g, cp: Checkpoint) -> int:
	if cp.room < 0:
		cp.room = Data.room_for_position(cp.shrine_x, cp.floor_y - 1.0)
	return cp.room

static func item_room(g, it: WorldItem) -> int:
	if it.room < 0:
		it.room = Data.room_for_position(it.x, it.y)
	return it.room

static func mote_room(g, m: EmberMote) -> int:
	if m.room < 0:
		m.room = Data.room_for_position(m.x, m.y)
	return m.room

static func transition_visual_mix(g) -> float:
	return clampf(lerpf(g.transition_visual_start, 1.0, g.transition_ease(g.transition_t)), 0.0, 1.0)

static func start_transition(g, to_room: int, dir: Vector2i) -> void:
	# Seamless handoff: the destination room becomes active immediately and the
	# knight keeps full control. No scripted walk, no input lock, no teleport.
	# A single gentle camera/background blend absorbs the room change.
	# If the player doubles back mid-blend, continue from the current visual
	# mix so the background/covers never pop.
	if g.transition_active:
		g.transition_visual_start = clampf(1.0 - g.transition_visual_mix(), 0.0, 1.0)
	else:
		g.transition_visual_start = 0.0
	var from_room: int = g.current_room
	g.transition_active = true
	g.transition_t = 0.0
	g.transition_from_room = from_room
	g.transition_to_room = to_room
	g.transition_dir = dir
	g.transition_start_camera = g.camera
	g.current_room = to_room
	g.current_area = Data.ROOM_AREA[g.current_room]
	g.shake_time = 0.0
	g.shake_mag = 0.0
	g.shake_offset = Vector2.ZERO
	# Enemy projectiles from the old room are dismissed softly.
	var kept: Array = []
	for pr in g.projectiles:
		if pr.friendly:
			kept.append(pr)
		else:
			g.spawn_puff(pr.pos, Data.rgb(0xFF8A4A))
	g.projectiles = kept

static func update_transition(g, dt: float) -> void:
	# Camera and visual blend only; player physics/input run normally elsewhere.
	g.transition_t = minf(1.0, g.transition_t + dt / maxf(0.01, g.transition_duration))
	var dest: Vector2 = g.room_camera_target(g.transition_to_room, g.player.pos, g.player.facing)
	g.camera = g.transition_start_camera.lerp(dest, g.transition_ease(g.transition_t))
	if g.transition_t >= 1.0:
		g._complete_transition()

static func _complete_transition(g) -> void:
	g.transition_active = false
	g.transition_t = 0.0
	g.transition_dir = Vector2i.ZERO
	g.transition_visual_start = 0.0
	g.current_room = g.transition_to_room
	g.current_area = Data.ROOM_AREA[g.current_room]
	g.bg_zone = Data.zone_for_player(g.player.pos.x, g.player.pos.y)

static func surface_floor_under(g, x: float) -> bool:
	var c0: int = floori((x - g.player.w * 0.5 + 1.0) / float(Data.TILE))
	var c1: int = floori((x + g.player.w * 0.5 - 1.0) / float(Data.TILE))
	for c in range(c0, c1 + 1):
		if g.map.is_solid(c, SURFACE_ROW):
			return true
	return false

static func check_room_transition(g, prev_y: float) -> bool:
	if not g.auto_transitions:
		return false
	var p: PlayerData = g.player
	var on_surface: bool = p.pos.y <= Data.ZONE_UNDERGROUND_PLAYER_Y
	if g.current_room == Data.Room.GATEHOUSE:
		if on_surface:
			if g.gate1_broken():
				if p.pos.x >= GATE1_ENTER_MIN_X and p.pos.x < GATE1_ENTER_MAX_X:
					g.start_transition(Data.Room.RAMPARTS, Vector2i(1, 0))
					return true
			elif p.pos.x > GATE1_HUB_RIGHT_X:
				p.pos.x = GATE1_HUB_RIGHT_X
		# Open shaft down to the Catacombs.
		if prev_y <= Data.ZONE_UNDERGROUND_PLAYER_Y and p.pos.y > Data.ZONE_UNDERGROUND_PLAYER_Y and p.pos.x >= SHAFT_MIN_X and p.pos.x <= SHAFT_MAX_X:
			g.start_transition(Data.Room.CATACOMBS, Vector2i(0, 1))
			return true
	elif g.current_room == Data.Room.CATACOMBS:
		# Only transition once the knight has actually cleared the shaft and is
		# above solid surface ground; jumping straight up simply falls back.
		if p.pos.y <= ROOM_UNDERGROUND_CLEAR_Y and g.surface_floor_under(p.pos.x):
			g.start_transition(Data.Room.GATEHOUSE, Vector2i(0, -1))
			return true
	elif g.current_room == Data.Room.RAMPARTS:
		if on_surface:
			if g.gate1_broken():
				if p.pos.x <= GATE1_RETURN_MAX_X and p.pos.x > GATE1_RETURN_MIN_X:
					g.start_transition(Data.Room.GATEHOUSE, Vector2i(-1, 0))
					return true
			elif p.pos.x < GATE1_RAMPARTS_LEFT_X:
				p.pos.x = GATE1_RAMPARTS_LEFT_X
			if g.gate3_broken():
				if p.pos.x >= GATE3_ENTER_MIN_X and p.pos.x < GATE3_ENTER_MAX_X:
					g.start_transition(Data.Room.APPROACH, Vector2i(1, 0))
					return true
			elif p.pos.x > GATE3_RAMPARTS_RIGHT_X:
				p.pos.x = GATE3_RAMPARTS_RIGHT_X
		if g.gate2_broken() and prev_y <= Data.ZONE_UNDERGROUND_PLAYER_Y and p.pos.y > Data.ZONE_UNDERGROUND_PLAYER_Y and p.pos.x >= FLOOR_GATE_MIN_X and p.pos.x <= FLOOR_GATE_MAX_X:
			g.start_transition(Data.Room.RELIQUARY, Vector2i(0, 1))
			return true
	elif g.current_room == Data.Room.RELIQUARY:
		if g.gate2_broken() and p.pos.y <= ROOM_UNDERGROUND_CLEAR_Y and g.surface_floor_under(p.pos.x):
			g.start_transition(Data.Room.RAMPARTS, Vector2i(0, -1))
			return true
	elif g.current_room == Data.Room.APPROACH:
		if on_surface:
			if g.gate3_broken():
				if p.pos.x <= GATE3_RETURN_MAX_X and p.pos.x > GATE3_RETURN_MIN_X:
					g.start_transition(Data.Room.RAMPARTS, Vector2i(-1, 0))
					return true
			elif p.pos.x < GATE3_APPROACH_LEFT_X:
				p.pos.x = GATE3_APPROACH_LEFT_X
	return false

static func _gate_tiles_broken(g, tiles: Array) -> bool:
	for tile in tiles:
		if g.map.raw_tile(tile.x, tile.y) != Data.Tile.EMPTY:
			return false
	return true

static func gate1_broken(g) -> bool:
	return g._gate_tiles_broken(GATE1_TILES)

static func gate2_broken(g) -> bool:
	return g._gate_tiles_broken(GATE2_TILES)

static func gate3_broken(g) -> bool:
	return g._gate_tiles_broken(GATE3_TILES)

extends RefCounted
# World rendering, backgrounds, room edges, covers, decor, tiles and culling.

const Data = preload("res://scripts/data.gd")
const D = preload("res://scripts/draw.gd")
const GS = preload("res://scripts/game_state.gd")
const Tiles = preload("res://scripts/tiles.gd")
const Sprites = preload("res://scripts/sprites.gd")
const BossSprite = preload("res://scripts/boss_sprite.gd")
const Effects = preload("res://scripts/effects.gd")
const Assets = preload("res://scripts/render/renderer_assets.gd")

static var _decor_ready: bool = false
static var _decor_surface_torches: Array = []
static var _decor_wall_torches: Array = []
static var _decor_source: Array = []


static func _ensure_decor_cache(definitions: Array) -> void:
	if _decor_ready and is_same(_decor_source, definitions):
		return
	_decor_ready = true
	_decor_source = definitions
	_decor_surface_torches.clear()
	_decor_wall_torches.clear()
	for def in definitions:
		var zone: int = int(def["zone"])
		for t in def.get("surface_torches", []):
			_decor_surface_torches.append([float(t[0]), float(t[1]), zone])
		for wt in def.get("wall_torches", []):
			_decor_wall_torches.append([float(wt[0]), float(wt[1]), zone])


static func room_picture(g, room_id: int) -> String:
	match room_id:
		Data.Room.GATEHOUSE: return Data.background_path(Data.Zone.GATEHOUSE)
		Data.Room.CATACOMBS: return Data.background_path(Data.Zone.CATACOMBS)
		Data.Room.RAMPARTS: return Data.background_path(Data.Zone.RAMPARTS)
		Data.Room.RELIQUARY: return Data.background_path(Data.Zone.RELIQUARY)
		Data.Room.APPROACH:
			if g.player.pos.x >= Data.ZONE_APPROACH_PLAYER_MAX_X:
				var hot: bool = g.boss.active and g.boss.phase == 2
				return Data.background_path(Data.Zone.THRONE, "hot" if hot else "default")
			return Data.background_path(Data.Zone.APPROACH)
	return Data.background_path(Data.Zone.GATEHOUSE)

static func tile_visible_in_room(col: int, row: int, room: int) -> bool:
	var bounds: Dictionary = Data.room_tile_bounds(room)
	return col >= int(bounds["min_col"]) and col <= int(bounds["max_col"]) \
		and row >= int(bounds["min_row"]) and row <= int(bounds["max_row"])

static func tile_visible_in_rooms(col: int, row: int, rooms: Array) -> bool:
	for rm in rooms:
		if tile_visible_in_room(col, row, rm):
			return true
	return false

static func room_x_span(room: int) -> Vector2:
	match room:
		Data.Room.GATEHOUSE: return Vector2(0.0, 608.0)
		Data.Room.CATACOMBS: return Vector2(0.0, 832.0)
		Data.Room.RAMPARTS: return Vector2(576.0, 1040.0)
		Data.Room.RELIQUARY: return Vector2(832.0, 1696.0)
		Data.Room.APPROACH: return Vector2(1008.0, 1696.0)
	return Vector2(0.0, 1696.0)

static func current_player_pose(g) -> int:
	var p = g.player
	if p.dodge_timer > 0.0:
		return GS.PlayerPose.DODGE
	if p.hurt_timer > 0.0:
		return GS.PlayerPose.HURT
	if p.blocking:
		return GS.PlayerPose.BLOCK
	if p.attack_timer > 0.0:
		return GS.PlayerPose.ATTACK
	if not p.on_ground:
		return GS.PlayerPose.JUMP if p.vel.y < 0.0 else GS.PlayerPose.FALL
	if absf(p.vel.x) > 18.0:
		return GS.PlayerPose.RUN
	return GS.PlayerPose.IDLE

static func render_world(ci: CanvasItem, g) -> void:
	var cam := Vector2(float(g.camera_shake_x()), float(g.camera_shake_y()))
	var rooms: Array = []
	var ease_t := 0.0
	if g.transition_active:
		rooms = [g.transition_from_room, g.transition_to_room]
		ease_t = g.transition_visual_mix()
	else:
		rooms = [g.current_room]

	# Room background pictures are pinned to the back of the screen. During a
	# transition the old picture crossfades smoothly into the new room's picture.
	if g.transition_active:
		var from_pic: String = room_picture(g, g.transition_from_room)
		var to_pic: String = room_picture(g, g.transition_to_room)
		Assets.draw_background_picture(ci, from_pic, 1.0)
		if to_pic != from_pic:
			Assets.draw_background_picture(ci, to_pic, ease_t)
	else:
		Assets.draw_background_picture(ci, room_picture(g, g.current_room), 1.0)

	draw_world_decor(ci, g, cam, rooms)

	# Earth covers fade between surface and underground rooms.
	var surface_alpha := 0.0
	var under_alpha := 0.0
	if g.transition_active:
		var from_surface: bool = Data.room_is_surface(g.transition_from_room)
		var to_surface: bool = Data.room_is_surface(g.transition_to_room)
		if from_surface and to_surface:
			surface_alpha = 1.0
		elif not from_surface and not to_surface:
			under_alpha = 1.0
		elif from_surface:
			surface_alpha = 1.0 - ease_t
			under_alpha = ease_t
		else:
			under_alpha = 1.0 - ease_t
			surface_alpha = ease_t
	else:
		if Data.room_is_surface(g.current_room):
			surface_alpha = 1.0
		else:
			under_alpha = 1.0
	# Room tiles are drawn first; the earth covers then wipe surface/underground
	# tiles in and out smoothly during vertical transitions.
	draw_visible_tiles(ci, g, cam, rooms)
	if surface_alpha > 0.001:
		draw_surface_earth_cover(ci, g, cam, surface_alpha)
	if under_alpha > 0.001:
		draw_underground_top_cover(ci, g, cam, under_alpha)

	# Solid door-frame borders mask any screen strip outside the visible rooms.
	draw_room_edge_fillers(ci, g, cam, rooms)

	for i in range(g.checkpoints.size()):
		var cp = g.checkpoints[i]
		if not rooms.has(g.checkpoint_room(cp)):
			continue
		var sx: int = roundi(cp.shrine_x - cam.x)
		var sy: int = roundi(cp.floor_y - cam.y)
		if sx < -40 or sx > Data.WIDTH + 40 or sy < -60 or sy > Data.HEIGHT + 60:
			continue
		var th: Dictionary = Data.zone_theme(Data.zone_for_player(cp.shrine_x, cp.floor_y - 1.0))
		D.draw_shrine(ci, sx, sy, g.ui_time, i == g.respawn_index, th)
	for item in g.items:
		if item.collected or not rooms.has(g.item_room(item)):
			continue
		var sx2: int = roundi(item.x - cam.x)
		var sy2: int = roundi(item.y - cam.y)
		if sx2 > -50 and sx2 < Data.WIDTH + 50 and sy2 > -60 and sy2 < Data.HEIGHT + 60:
			D.draw_world_item(ci, item.kind, sx2, sy2, g.ui_time)
	for i in range(g.motes.size()):
		var m = g.motes[i]
		if m.collected or not rooms.has(g.mote_room(m)):
			continue
		var sx3: int = roundi(m.x - cam.x)
		var sy3: int = roundi(m.y - cam.y)
		if sx3 > -30 and sx3 < Data.WIDTH + 30 and sy3 > -40 and sy3 < Data.HEIGHT + 40:
			D.draw_mote(ci, sx3, sy3, g.ui_time, float(i) * 2.3 + 0.7)

	var player_sx: int = roundi(g.player.pos.x - cam.x)
	var player_sy: int = roundi(g.player.pos.y - cam.y)
	for e in g.enemies:
		if e.is_gone or e.state == GS.EnemyState.DEAD or not rooms.has(g.enemy_room(e)):
			continue
		var sx4: int = roundi(e.pos.x - cam.x)
		var sy4: int = roundi(e.pos.y - cam.y)
		if sx4 < -44 or sx4 > Data.WIDTH + 44 or sy4 < -60 or sy4 > Data.HEIGHT + 60:
			continue
		Sprites.draw_enemy_sprite(ci, e, sx4, sy4, g.ui_time, player_sx, player_sy)
	if rooms.has(Data.Room.APPROACH) and g.boss.state != GS.BossState.DEAD:
		var bsx: int = roundi(g.boss.pos.x - cam.x)
		var bsy: int = roundi(g.boss.pos.y - cam.y)
		if bsx > -90 and bsx < Data.WIDTH + 90 and bsy > -110 and bsy < Data.HEIGHT + 110:
			BossSprite.draw_boss_sprite(ci, g.boss, bsx, bsy, g.ui_time, cam, player_sx, player_sy)
	if not g.player.dead:
		if player_sx > -60 and player_sx < Data.WIDTH + 60:
			var pose: int = current_player_pose(g)
			var dodge_progress: float = 1.0 - clampf(g.player.dodge_timer / g.player.dodge_duration, 0.0, 1.0)
			var weapon_kind: int = g.equipped_weapon_kind()
			var shield_kind: int = g.equipped_shield_kind()
			Sprites.draw_player_sprite(ci, player_sx, player_sy, g.player.facing, pose, g.player.anim_time, g.player.attack_elapsed(), weapon_kind == Data.WeaponKind.EMBERBRAND, shield_kind == Data.ShieldKind.AEGIS_CORE, g.player.vel.y, g.player.i_frames, dodge_progress, g.player.on_ground and pose != GS.PlayerPose.DODGE, 1, g.player.attack_duration, shield_kind != Data.ShieldKind.NO_SHIELD, weapon_kind == Data.WeaponKind.FIST, g.weapon_range_px())
	for pr in g.projectiles:
		Effects.draw_projectile(ci, pr, cam, g.ui_time)
	Effects.draw_particles(ci, g.particles, cam)

static func _draw_wall_strip(ci: CanvasItem, x0: int, w: int, inner_on_right: bool) -> void:
	if w <= 0:
		return
	var base: Color = Data.rgb(0x1D1830)
	var mortar: Color = Data.rgb(0x120E22)
	var brick_hi: Color = Data.rgb(0x2E274A)
	D.rect(ci, x0, 0, w, Data.HEIGHT, base)
	var row_i := 0
	var y := 0
	while y < Data.HEIGHT:
		D.h_line(ci, x0, y, w, mortar)
		D.h_line(ci, x0, mini(Data.HEIGHT - 1, y + 1), w, brick_hi)
		var off: int = 0 if row_i % 2 == 0 else 5
		var jx: int = x0 + off
		while jx < x0 + w:
			D.v_line(ci, jx, y + 2, 6, mortar)
			jx += 10
		y += 9
		row_i += 1
	# Edge trim facing into the room reads as a thick door-frame jamb.
	var edge_x: int = x0 + w - 1 if inner_on_right else x0
	D.v_line(ci, edge_x, 0, Data.HEIGHT, Data.rgb(0x4A3F6A))
	D.v_line(ci, edge_x - 1 if inner_on_right else edge_x + 1, 0, Data.HEIGHT, Data.rgb(0x2A2342))

static func draw_room_edge_fillers(ci: CanvasItem, g, cam: Vector2, rooms: Array) -> void:
	var min_x := 1e9
	var max_x := -1e9
	for rm in rooms:
		var span: Vector2 = room_x_span(rm)
		min_x = minf(min_x, span.x)
		max_x = maxf(max_x, span.y)
	var cam_x: int = roundi(cam.x)
	var lw: int = clampi(int(round(min_x)) - cam_x, 0, Data.WIDTH)
	if lw > 0:
		_draw_wall_strip(ci, 0, lw, true)
	var rx: int = clampi(int(round(max_x)) - cam_x, 0, Data.WIDTH)
	if rx < Data.WIDTH:
		_draw_wall_strip(ci, rx, Data.WIDTH - rx, false)

static func _ca(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, c.a * a)

static func _ai(a: int, f: float) -> int:
	return int(float(a) * f)

static func draw_surface_earth_cover(ci: CanvasItem, g, cam: Vector2, alpha: float = 1.0) -> void:
	if alpha <= 0.001:
		return
	var ground_screen_y: int = roundi(GS.ARENA_FLOOR_Y - cam.y)
	var cover_top: int = ground_screen_y + Data.TILE
	if cover_top < Data.HEIGHT:
		D.gradient_rect(ci, 0, cover_top, Data.WIDTH, Data.HEIGHT - cover_top, _ca(Data.rgb(0x141021), alpha), _ca(Data.rgb(0x0D0A19), alpha))
		var y: int = cover_top + 9
		while y < Data.HEIGHT:
			D.blend_h_line(ci, 0, y, Data.WIDTH, Data.rgb(0x2E284B), _ai(120, alpha))
			var off: int = 0 if int(y / 13.0) % 2 == 0 else 23
			var x: int = -off
			while x < Data.WIDTH:
				D.blend_rect(ci, x + 12, y, 1, 2, Data.rgb(0x4A4169), _ai(110, alpha))
				D.blend_rect(ci, x + 31, y + 4, 2, 1, Data.rgb(0x070611), _ai(170, alpha))
				x += 46
			y += 13
		for i in range(52):
			var h: int = Data.hash2(i, 311)
			var px: int = h % Data.WIDTH
			var py: int = cover_top + 4 + int((h >> 9) % maxi(1, Data.HEIGHT - cover_top - 6))
			var c: Color = Data.rgb(0x3C3459) if int((h >> 20) % 3) == 0 else Data.rgb(0x080712)
			D.blend_rect(ci, px, py, 2 if i % 4 == 0 else 1, 1, c, _ai(170, alpha))
		D.blend_h_line(ci, 0, cover_top, Data.WIDTH, Data.rgb(0x04030A), _ai(150, alpha))
	var shafts: Array = [[22, 25], [56, 57]]
	for sh in shafts:
		var c0: int = sh[0]
		var c1: int = sh[1]
		var x0: int = c0 * Data.TILE - roundi(cam.x)
		var w: int = (c1 - c0 + 1) * Data.TILE
		if x0 + w < 0 or x0 > Data.WIDTH:
			continue
		var t: int = g.map.raw_tile(c0, GS.SURFACE_ROW)
		if t == Data.Tile.SOLID or t == Data.Tile.GATE:
			continue
		D.gradient_rect(ci, x0, ground_screen_y, w, Data.HEIGHT - ground_screen_y, _ca(Data.rgb(0x030208), alpha), _ca(Data.rgb(0x090712), alpha))
		D.rect(ci, x0, ground_screen_y, 2, 5, _ca(Data.rgb(0x2A2440), alpha))
		D.rect(ci, x0 + w - 2, ground_screen_y, 2, 4, _ca(Data.rgb(0x2A2440), alpha))
		D.blend_rect(ci, x0 + 2, ground_screen_y + 2, 2, Data.HEIGHT - ground_screen_y - 2, Data.rgb(0x000000), _ai(110, alpha))
		D.blend_rect(ci, x0 + w - 4, ground_screen_y + 2, 2, Data.HEIGHT - ground_screen_y - 2, Data.rgb(0x000000), _ai(90, alpha))
		for k in range(5):
			var h2: int = Data.hash2(c0 + k, 71)
			var gx: int = x0 + 4 + int(h2 % maxi(1, w - 8))
			var gy: int = ground_screen_y + 14 + int((h2 >> 8) % maxi(1, Data.HEIGHT - ground_screen_y - 18))
			D.blend_px(ci, gx, gy, Data.rgb(0xFF8A3C) if k % 2 == 0 else Data.rgb(0x5FE3DA), _ai(70 + (k % 3) * 25, alpha))

static func draw_underground_top_cover(ci: CanvasItem, g, cam: Vector2, alpha: float = 1.0) -> void:
	if alpha <= 0.001:
		return
	var ceiling_top: int = roundi(GS.ARENA_FLOOR_Y - cam.y)
	if ceiling_top <= 0:
		return
	var h: int = mini(Data.HEIGHT, ceiling_top)
	D.gradient_rect(ci, 0, 0, Data.WIDTH, h, _ca(Data.rgb(0x080712), alpha), _ca(Data.rgb(0x141021), alpha))
	var y := 10
	while y < h:
		D.blend_h_line(ci, 0, y, Data.WIDTH, Data.rgb(0x2B2547), _ai(100, alpha))
		var off: int = 0 if int(y / 14.0) % 2 == 0 else 19
		var x: int = -off
		while x < Data.WIDTH:
			D.blend_rect(ci, x + 10, y, 1, 2, Data.rgb(0x453D63), _ai(100, alpha))
			D.blend_rect(ci, x + 27, y + 4, 2, 1, Data.rgb(0x04030A), _ai(160, alpha))
			x += 42
		y += 14
	for i in range(40):
		var hh: int = Data.hash2(i, 613)
		var px: int = hh % Data.WIDTH
		var py: int = 4 + int((hh >> 9) % maxi(1, h - 6))
		D.blend_rect(ci, px, py, 2 if i % 4 == 0 else 1, 1, Data.rgb(0x393152) if int((hh >> 20) % 3) == 0 else Data.rgb(0x070611), _ai(150, alpha))
	if h > 3:
		D.blend_rect(ci, 0, h - 3, Data.WIDTH, 3, Data.rgb(0x030208), _ai(170, alpha))
		D.blend_h_line(ci, 0, h - 1, Data.WIDTH, Data.rgb(0x1A1630), _ai(95, alpha))

static func draw_surface_torch(ci: CanvasItem, sx: int, base_y: int, time: float, theme: Dictionary, seed_value: float) -> void:
	D.rect(ci, sx - 1, base_y - 25, 3, 25, Data.rgb(0x120D1B))
	D.rect(ci, sx, base_y - 25, 1, 25, Data.rgb(0x4B3A44))
	D.rect(ci, sx - 4, base_y - 2, 9, 2, Data.rgb(0x120D1B))
	D.rect(ci, sx - 3, base_y - 2, 7, 1, Data.rgb(0x3B2D3A))
	D.rect(ci, sx - 4, base_y - 29, 9, 4, Data.rgb(0x17121F))
	D.rect(ci, sx - 5, base_y - 30, 11, 2, Data.rgb(0x4A3D58))
	D.h_line(ci, sx - 4, base_y - 30, 9, Data.rgb(0x7C6A8C))
	D.rect(ci, sx - 3, base_y - 29, 7, 1, theme.flame_outer)
	D.draw_flame(ci, sx, base_y - 30, time, seed_value, theme.flame_outer, theme.flame_core, true, theme.glow, 1)

static func draw_world_decor(ci: CanvasItem, g, cam: Vector2, rooms: Array) -> void:
	var definitions: Array = g.replica_definitions if not g.replica_definitions.is_empty() else Data.level_defs()
	_ensure_decor_cache(definitions)
	var surface_torches: Array = _decor_surface_torches
	var wall_torches: Array = _decor_wall_torches
	for i in range(surface_torches.size()):
		var t: Array = surface_torches[i]
		if not rooms.has(Data.room_for_zone(t[2])):
			continue
		var sx: int = roundi(t[0] - cam.x)
		var base_y: int = roundi(t[1] - cam.y)
		if sx < -30 or sx > Data.WIDTH + 30:
			continue
		var theme: Dictionary = Data.zone_theme(t[2])
		draw_surface_torch(ci, sx, base_y, g.ui_time, theme, float(i) * 1.37 + 0.4)
	for i in range(wall_torches.size()):
		var t2: Array = wall_torches[i]
		if not rooms.has(Data.room_for_zone(t2[2])):
			continue
		var sx2: int = roundi(t2[0] - cam.x)
		var sy: int = roundi(t2[1] - cam.y)
		if sx2 < -30 or sx2 > Data.WIDTH + 30 or sy < -40 or sy > Data.HEIGHT + 40:
			continue
		var theme2: Dictionary = Data.zone_theme(t2[2])
		D.draw_torch(ci, t2[0], t2[1], cam, theme2, g.ui_time, float(i) * 2.1 + 0.5)

static func draw_visible_tiles(ci: CanvasItem, g, cam: Vector2, rooms: Array) -> void:
	var T: int = Data.TILE
	var c0: int = maxi(0, floori(cam.x / float(T)) - 1)
	var c1: int = mini(Data.MAP_WIDTH - 1, floori((cam.x + float(Data.WIDTH)) / float(T)) + 1)
	var r0: int = maxi(0, floori(cam.y / float(T)) - 1)
	var r1: int = mini(Data.MAP_HEIGHT - 1, floori((cam.y + float(Data.HEIGHT)) / float(T)) + 1)
	if c1 < c0 or r1 < r0:
		return
	var cam_x: int = roundi(cam.x)
	var cam_y: int = roundi(cam.y)
	for r in range(r0, r1 + 1):
		for c in range(c0, c1 + 1):
			var tile: int = g.map.raw_tile(c, r)
			if tile == Data.Tile.EMPTY:
				continue
			if not tile_visible_in_rooms(c, r, rooms):
				continue
			var sx: int = c * T - cam_x
			var sy: int = r * T - cam_y
			Tiles.draw_tile(ci, g.map, tile, c, r, sx, sy, g.ui_time)

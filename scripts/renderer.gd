extends RefCounted
# Frame composition: world, covers, HUD, banners, overlays and title screen.

const Data = preload("res://scripts/data.gd")
const D = preload("res://scripts/draw.gd")
const PixelFont = preload("res://scripts/pixel_font.gd")
const Backgrounds = preload("res://scripts/backgrounds.gd")
const Tiles = preload("res://scripts/tiles.gd")
const Sprites = preload("res://scripts/sprites.gd")
const BossSprite = preload("res://scripts/boss_sprite.gd")
const Effects = preload("res://scripts/effects.gd")
const GS = preload("res://scripts/game_state.gd")

# Native 1280x720 output is produced by scaling the 480x270 logical canvas by 8/3.
const SCALE := 8.0 / 3.0

static var _bg_textures: Dictionary = {}
static var _worn_blade_tex: Texture2D = null
static var _plain_shield_tex: Texture2D = null
static var _leather_set_tex: Texture2D = null
static var _ember_plate_tex: Texture2D = null
static var _iron_mail_tex: Texture2D = null
static var _aegis_core_tex: Texture2D = null
static var _emberbrand_tex: Texture2D = null
static var _fist_tex: Texture2D = null


static func worn_blade_texture() -> Texture2D:
	if _worn_blade_tex == null:
		_worn_blade_tex = load("res://assets/icons/worn_blade.png")
	return _worn_blade_tex


static func plain_shield_texture() -> Texture2D:
	if _plain_shield_tex == null:
		_plain_shield_tex = load("res://assets/icons/plain_shield.png")
	return _plain_shield_tex


static func leather_set_texture() -> Texture2D:
	if _leather_set_tex == null:
		_leather_set_tex = load("res://assets/icons/leather_set.png")
	return _leather_set_tex


static func ember_plate_texture() -> Texture2D:
	if _ember_plate_tex == null:
		_ember_plate_tex = load("res://assets/icons/ember_plate.png")
	return _ember_plate_tex


static func iron_mail_texture() -> Texture2D:
	if _iron_mail_tex == null:
		_iron_mail_tex = load("res://assets/icons/iron_mail.png")
	return _iron_mail_tex


static func aegis_core_texture() -> Texture2D:
	if _aegis_core_tex == null:
		_aegis_core_tex = load("res://assets/icons/aegis_core.png")
	return _aegis_core_tex


static func draw_aegis_core_icon(ci: CanvasItem, x: int, y: int) -> void:
	var tex: Texture2D = aegis_core_texture()
	if tex != null:
		# The supplied 100x100 art has its 13x12 Aegis Core icon at (50, 46);
		# draw it unchanged so the shield starts at (x, y).
		ci.draw_texture_rect(tex, Rect2(x - 50, y - 46, 100, 100), false, Color(1, 1, 1, 1))
	else:
		D.draw_shield_icon(ci, x + 2, y + 1, true)


static func emberbrand_texture() -> Texture2D:
	if _emberbrand_tex == null:
		_emberbrand_tex = load("res://assets/icons/emberbrand.png")
	return _emberbrand_tex


static func draw_emberbrand_icon(ci: CanvasItem, x: int, y: int) -> void:
	var tex: Texture2D = emberbrand_texture()
	if tex != null:
		# The supplied 100x100 art has its 16x20 Emberbrand icon at (39, 34);
		# draw it unchanged so the blade starts at (x, y) with its spark pixels.
		ci.draw_texture_rect(tex, Rect2(x - 39, y - 34, 100, 100), false, Color(1, 1, 1, 1))
	else:
		D.draw_sword_icon(ci, x + 4, y + 5, true)


static func draw_worn_blade_icon(ci: CanvasItem, x: int, y: int) -> void:
	var tex: Texture2D = worn_blade_texture()
	if tex != null:
		# The supplied 100x100 art has its 11x11 blade at (52, 18); drawing it
		# unchanged keeps the pixel art crisp and places the blade at (x, y).
		ci.draw_texture_rect(tex, Rect2(x - 52, y - 18, 100, 100), false, Color(1, 1, 1, 1))
	else:
		D.draw_sword_icon(ci, x, y, false)


static func draw_plain_shield_icon(ci: CanvasItem, x: int, y: int) -> void:
	var tex: Texture2D = plain_shield_texture()
	if tex != null:
		# The supplied 100x100 art has its 11x13 shield at (65, 28).
		ci.draw_texture_rect(tex, Rect2(x - 65, y - 28, 100, 100), false, Color(1, 1, 1, 1))
	else:
		D.draw_shield_icon(ci, x, y, false)


static func fist_texture() -> Texture2D:
	if _fist_tex == null:
		_fist_tex = load("res://assets/icons/fist.png")
	return _fist_tex


static func draw_fist_icon(ci: CanvasItem, x: int, y: int) -> void:
	var tex: Texture2D = fist_texture()
	if tex != null:
		# The supplied 100x100 art has its mirrored 10x15 fist icon at (52, 32).
		ci.draw_texture_rect(tex, Rect2(x - 52, y - 32, 100, 100), false, Color(1, 1, 1, 1))
	else:
		D.draw_sword_icon(ci, x, y, false)


static func draw_no_shield_icon(ci: CanvasItem, x: int, y: int) -> void:
	# Small crossed-out shield slot used when no shield is equipped.
	var dim: Color = Data.rgb(0x5A4E6E)
	var dark: Color = Data.rgb(0x1B132A)
	D.rect(ci, x + 2, y, 7, 8, dark)
	D.rect(ci, x + 3, y + 8, 5, 1, dark)
	D.rect(ci, x + 4, y + 9, 3, 1, dark)
	D.px(ci, x + 5, y + 10, dark)
	D.v_line(ci, x + 2, y, 8, dim)
	D.v_line(ci, x + 8, y, 8, dim)
	D.h_line(ci, x + 2, y, 7, dim)
	D.h_line(ci, x + 3, y + 8, 5, dim)
	D.line(ci, x, y + 10, x + 10, y - 1, Data.rgb(0xB0606A))
	D.line(ci, x + 1, y + 10, x + 11, y - 1, Data.rgb(0x6E3A4A))


static func background_texture(name: String) -> Texture2D:
	# Level backgrounds live in res://levels/<level>/; the title picture stays
	# in res://backgrounds/ and is addressed by its short name.
	var path: String = name if name.begins_with("res://") else "res://backgrounds/%s.png" % name
	if not _bg_textures.has(path):
		_bg_textures[path] = load(path)
	return _bg_textures[path]


static func draw_background_picture(ci: CanvasItem, name: String, alpha: float = 1.0) -> void:
	if alpha <= 0.002:
		return
	var tex: Texture2D = background_texture(name)
	if tex != null:
		# The picture is anchored to the back of the screen at (0, 0).
		ci.draw_texture_rect(tex, Rect2(0, 0, Data.WIDTH, Data.HEIGHT), false, Color(1, 1, 1, clampf(alpha, 0.0, 1.0)))


static func room_picture(g, room_id: int) -> String:
	match room_id:
		Data.Room.GATEHOUSE: return Data.background_path(Data.Zone.GATEHOUSE)
		Data.Room.CATACOMBS: return Data.background_path(Data.Zone.CATACOMBS)
		Data.Room.RAMPARTS: return Data.background_path(Data.Zone.RAMPARTS)
		Data.Room.RELIQUARY: return Data.background_path(Data.Zone.RELIQUARY)
		Data.Room.APPROACH:
			if g.player.pos.x >= 80.0 * 16.0:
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


static func draw_frame(ci: CanvasItem, g) -> void:
	# All game drawing happens in the 480x270 logical space, scaled to 1280x720.
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2(SCALE, SCALE))
	ci.draw_rect(Rect2(0, 0, Data.WIDTH, Data.HEIGHT), Color.BLACK)
	if g.screen == Data.ScreenState.TITLE:
		render_title_screen(ci, g)
		return
	render_world(ci, g)
	render_hud(ci, g)
	if g.screen == Data.ScreenState.PLAYING and g.show_touch_controls:
		render_touch_controls(ci, g)
	if g.screen == Data.ScreenState.PAUSED:
		if g.pause_options_open:
			render_more_menu(ci, g)
		else:
			render_pause_overlay(ci, g)
	if g.screen == Data.ScreenState.INVENTORY:
		render_inventory_overlay(ci, g)
	if g.screen == Data.ScreenState.ENDING:
		render_ending_overlay(ci, g)
	if g.screen == Data.ScreenState.PLAYING:
		if g.player.dead:
			var a: int = clampi(int(g.player.death_timer / 1.2 * 190.0), 0, 190)
			D.blend_rect(ci, 0, 0, Data.WIDTH, Data.HEIGHT, Data.rgb(0x05030A), a)
		elif g.fade_in > 0.0:
			var a2: int = clampi(int(g.fade_in / 0.85 * 255.0), 0, 255)
			D.blend_rect(ci, 0, 0, Data.WIDTH, Data.HEIGHT, Data.rgb(0x05030A), a2)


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
		draw_background_picture(ci, from_pic, 1.0)
		if to_pic != from_pic:
			draw_background_picture(ci, to_pic, ease_t)
	else:
		draw_background_picture(ci, room_picture(g, g.current_room), 1.0)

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
			Sprites.draw_player_sprite(ci, player_sx, player_sy, g.player.facing, pose, g.player.anim_time, g.player.attack_elapsed(), g.player.sword_upgraded, g.player.shield_upgraded, g.player.vel.y, g.player.i_frames, dodge_progress, g.player.on_ground and pose != GS.PlayerPose.DODGE, 1, g.player.attack_duration, g.player.shield_equipped, g.player.fist_equipped)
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
	var ground_screen_y: int = roundi(30.0 * 16.0 - cam.y)
	var cover_top: int = ground_screen_y + 16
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
		var x0: int = c0 * 16 - roundi(cam.x)
		var w: int = (c1 - c0 + 1) * 16
		if x0 + w < 0 or x0 > Data.WIDTH:
			continue
		var t: int = g.map.raw_tile(c0, 30)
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
	var ceiling_top: int = roundi(30.0 * 16.0 - cam.y)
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


static func draw_world_decor(ci: CanvasItem, g, cam: Vector2, rooms: Array) -> void:
	var surface_torches: Array = []
	var wall_torches: Array = []
	for def in Data.level_defs():
		var zone: int = int(def["zone"])
		for t in def.get("surface_torches", []):
			surface_torches.append([float(t[0]), float(t[1]), zone])
		for wt in def.get("wall_torches", []):
			wall_torches.append([float(wt[0]), float(wt[1]), zone])
	for i in range(surface_torches.size()):
		var t: Array = surface_torches[i]
		if not rooms.has(Data.room_for_zone(t[2])):
			continue
		var sx: int = roundi(t[0] - cam.x)
		var base_y: int = roundi(t[1] - cam.y)
		if sx < -30 or sx > Data.WIDTH + 30:
			continue
		var theme: Dictionary = Data.zone_theme(t[2])
		D.rect(ci, sx - 1, base_y - 25, 3, 25, Data.rgb(0x120D1B))
		D.rect(ci, sx, base_y - 25, 1, 25, Data.rgb(0x4B3A44))
		D.rect(ci, sx - 4, base_y - 2, 9, 2, Data.rgb(0x120D1B))
		D.rect(ci, sx - 3, base_y - 2, 7, 1, Data.rgb(0x3B2D3A))
		D.rect(ci, sx - 4, base_y - 29, 9, 4, Data.rgb(0x17121F))
		D.rect(ci, sx - 5, base_y - 30, 11, 2, Data.rgb(0x4A3D58))
		D.h_line(ci, sx - 4, base_y - 30, 9, Data.rgb(0x7C6A8C))
		D.rect(ci, sx - 3, base_y - 29, 7, 1, theme.flame_outer)
		D.draw_flame(ci, sx, base_y - 30, g.ui_time, float(i) * 1.37 + 0.4, theme.flame_outer, theme.flame_core, true, theme.glow, 1)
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
	var T := 16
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


static func render_hud(ci: CanvasItem, g) -> void:
	var p = g.player
	D.blend_rect(ci, 5, 5, 86, 43, Data.rgb(0x08060F), 110)
	D.blend_h_line(ci, 5, 5, 86, Data.rgb(0xE4B45A), 70)
	for i in range(p.max_hp):
		var fill: float = clampf(p.hp - float(i), 0.0, 1.0)
		var pulse: bool = fill > 0.0 and p.hp <= 1.0 and int(g.ui_time * 6.0) % 2 == 0
		D.draw_heart(ci, 9 + i * 11, 8, fill, pulse)
	var gx := 9
	var gy := 20
	var gw := 64
	var gh := 5
	if p.shield_equipped:
		D.rect(ci, gx - 1, gy - 1, gw + 2, gh + 2, Data.rgb(0x08060F))
		D.rect(ci, gx, gy, gw, gh, Data.rgb(0x261D33))
		var gf: float = clampf(p.guard_meter / 100.0, 0.0, 1.0)
		var g_w: int = roundi(float(gw) * gf)
		if g_w > 0:
			var blink: bool = p.guard_broken > 0.0 and int(g.ui_time * 20.0) % 2 == 0
			var c1: Color
			var c2: Color
			if p.guard_broken > 0.0:
				c1 = Data.rgb(0xFF5A4A); c2 = Data.rgb(0xFFB06A)
			elif p.shield_upgraded:
				c1 = Data.rgb(0x3FB6C4); c2 = Data.rgb(0xB8FFFA)
			else:
				c1 = Data.rgb(0x5E7FB0); c2 = Data.rgb(0xC6DDF5)
			if blink:
				D.rect(ci, gx, gy, g_w, gh, Data.rgb(0x8A3A3A))
			elif g_w <= 2:
				D.rect(ci, gx, gy, g_w, gh, c1)
			else:
				D.gradient_rect(ci, gx, gy, g_w, gh, c1, c2)
				D.h_line(ci, gx, gy, g_w, Data.with_alpha(Data.rgb(0xFFFFFF), 230 if p.guard_flash > 0.0 else 80))
			if p.guard_flash > 0.0 and g_w > 2:
				D.blend_rect(ci, gx, gy, g_w, gh, Data.rgb(0xFFFFFF), int(minf(220.0, p.guard_flash * 800.0)))
		if p.guard_broken > 0.0:
			PixelFont.draw(ci, "BROKEN", gx + gw + 5, gy - 1, Data.rgb(0xFF8A72), 1, PixelFont.ALIGN_LEFT, Data.rgb(0x08060F))
	else:
		PixelFont.draw(ci, "NO SHIELD", gx, gy - 1, Data.rgb(0x8C82A6), 1, PixelFont.ALIGN_LEFT, Data.rgb(0x08060F))
	var hud_weapon: int = g.equipped_weapon_kind()
	if hud_weapon == Data.WeaponKind.EMBERBRAND:
		draw_emberbrand_icon(ci, 5, 26)
	elif hud_weapon == Data.WeaponKind.FIST:
		draw_fist_icon(ci, 6, 25)
	else:
		draw_worn_blade_icon(ci, 8, 28)
	if not p.shield_equipped:
		draw_no_shield_icon(ci, 21, 27)
	elif p.shield_upgraded:
		draw_aegis_core_icon(ci, 22, 27)
	else:
		draw_plain_shield_icon(ci, 21, 28)
	if p.sword_upgraded:
		var t: int = int(g.ui_time * 4.0) % 2
		D.px(ci, 4 + t, 25, Data.rgb(0xFFE9A8))
		D.px(ci, 20, 44 + t, Data.rgb(0xFFE9A8))
	if p.shield_equipped and p.shield_upgraded:
		var t2: int = int(g.ui_time * 4.0 + 1.0) % 2
		D.px(ci, 36, 26 + t2, Data.rgb(0x8DF4FF))
		D.px(ci, 22 + t2, 40, Data.rgb(0xFFE08A))
	var motes_text: String = "H: %d/%d" % [g.stats.motes, GS.MAX_MOTES]
	var tw: int = PixelFont.width(motes_text)
	var rx: int = Data.WIDTH - 8
	D.blend_rect(ci, rx - tw - 26, 7, tw + 30, 17, Data.rgb(0x08060F), 110)
	D.draw_mote_icon(ci, rx - tw - 18, 12, Data.rgb(0xFFB04A))
	PixelFont.draw(ci, motes_text, rx, 12, Data.rgb(0xFFE6B0) if g.stats.motes > 0 else Data.rgb(0xA79FB8), 1, PixelFont.ALIGN_RIGHT, Data.rgb(0x08060F))

	var b = g.boss
	if b.active and (b.alive or b.state == GS.BossState.DYING) and g.screen != Data.ScreenState.ENDING:
		var bx := 146
		var by := 16
		var bw := 188
		var bh := 7
		var title_color: Color = Data.rgb(0xFF9B72) if b.phase == 2 else Data.rgb(0xFFE0A8)
		PixelFont.draw(ci, "THE HOLLOW KING", bx + int(bw / 2.0), 6, title_color, 1, PixelFont.ALIGN_CENTER, Data.rgb(0x07050D))
		D.rect(ci, bx - 2, by - 2, bw + 4, bh + 4, Data.rgb(0x07050D))
		D.rect(ci, bx - 1, by - 1, bw + 2, bh + 2, Data.rgb(0x8A6A4A))
		D.rect(ci, bx, by, bw, bh, Data.rgb(0x211628))
		var chip_w: int = roundi(float(bw) * clampf(b.hp_chip / float(b.max_hp), 0.0, 1.0))
		if chip_w > 0:
			D.rect(ci, bx, by, chip_w, bh, Data.rgb(0xFFE0A8))
		var hp_frac: float = clampf(float(b.hp) / float(b.max_hp), 0.0, 1.0)
		var hp_w: int = roundi(float(bw) * hp_frac)
		if hp_w > 0:
			if b.phase == 2:
				var pulse2: float = 0.5 + 0.5 * sin(g.ui_time * 8.0)
				D.gradient_rect(ci, bx, by, hp_w, bh, Data.rgb(0xFF9B3D), Data.mix_color(Data.rgb(0xC41E3A), Data.rgb(0xFF5A2E), pulse2))
				D.h_line(ci, bx, by, hp_w, Data.rgb(0xFFE08A))
			else:
				D.gradient_rect(ci, bx, by, hp_w, bh, Data.rgb(0xD84A5A), Data.rgb(0x8A2448))
				D.h_line(ci, bx, by, hp_w, Data.rgb(0xFFB09A))
		var mid: int = bx + int(bw / 2.0)
		D.v_line(ci, mid, by - 2, bh + 4, Data.rgb(0x07050D))
		D.v_line(ci, mid + 1, by - 1, bh + 2, Data.rgb(0xC9A66A))
		if b.phase == 2:
			var t3: int = int(g.ui_time * 6.0) % 2
			D.px(ci, mid - 3, by - 5 - t3, Data.rgb(0xFF7A35))
			D.px(ci, mid + 3, by - 5 - t3, Data.rgb(0xFF7A35))
			D.px(ci, mid, by - 6 - t3, Data.rgb(0xFFE08A))
	if g.has_checkpoint_prompt and g.screen == Data.ScreenState.PLAYING and not p.dead:
		var prompt: String = g.checkpoint_prompt
		var w: int = PixelFont.width(prompt) + 18
		var x: int = int((Data.WIDTH - w) / 2.0)
		var y := 236
		D.blend_rect(ci, x, y, w, 15, Data.rgb(0x07050E), 195)
		D.blend_h_line(ci, x, y, w, Data.rgb(0xFFD36A), 140)
		D.blend_h_line(ci, x, y + 14, w, Data.rgb(0xFFD36A), 100)
		PixelFont.draw(ci, prompt, int(Data.WIDTH / 2.0), y + 4, Data.rgb(0xFFE9BA), 1, PixelFont.ALIGN_CENTER)
	if g.toast_timer > 0.0 and g.toast_text != "" and g.screen == Data.ScreenState.PLAYING:
		var w2: int = mini(Data.WIDTH - 16, PixelFont.width(g.toast_text) + 16)
		var x2: int = int((Data.WIDTH - w2) / 2.0)
		var y2: int = 252 if g.has_checkpoint_prompt else 248
		D.blend_rect(ci, x2, y2, w2, 14, Data.rgb(0x07050E), 190)
		D.blend_h_line(ci, x2, y2, w2, Data.rgb(0xF0C87A), 90)
		PixelFont.draw(ci, g.toast_text, int(Data.WIDTH / 2.0), y2 + 4, Data.rgb(0xF6EAD6), 1, PixelFont.ALIGN_CENTER, Data.rgb(0x09060F))
	if g.big_banner_timer > 0.0 and g.big_banner_title != "":
		draw_big_banner(ci, g)
	elif g.zone_banner_timer > 0.0 and g.zone_banner_title != "" and g.screen == Data.ScreenState.PLAYING and not g.boss.active:
		draw_zone_banner(ci, g)


static func render_touch_controls(ci: CanvasItem, g) -> void:
	var active: Dictionary = g.touch_active_actions
	for button in Data.TOUCH_BUTTONS:
		var action: String = str(button["action"])
		var bx: int = int(button["x"])
		var by: int = int(button["y"])
		var br: int = int(button["r"])
		var held: bool = active.has(action)
		# Translucent dark disc with a warm rim so it reads over any room.
		D.blend_circle(ci, bx, by, br, Data.rgb(0x0B0714), 125 if held else 80)
		D.blend_circle(ci, bx, by, br - 2, Data.rgb(0xFFD98A) if held else Data.rgb(0xE8D8F0), 70 if held else 26)
		D.ring(ci, bx, by, br, Data.with_alpha(Data.rgb(0xFFE08A) if held else Data.rgb(0xE8C890), 220 if held else 125))
		D.ring(ci, bx, by, br - 1, Data.with_alpha(Data.rgb(0xFFE08A) if held else Data.rgb(0xE8C890), 150 if held else 70))
		var label: String = str(button["label"])
		var scale: int = 2 if label.length() <= 1 else 1
		var lw: int = PixelFont.width(label, scale)
		var lh: int = PixelFont.height(scale)
		var color: Color = Data.rgb(0xFFF8E0) if held else Data.with_alpha(Data.rgb(0xFFF4E0), 210)
		PixelFont.draw(ci, label, bx - int(lw / 2.0), by - int(lh / 2.0), color, scale, PixelFont.ALIGN_LEFT, Data.rgb(0x0B0714))


static func draw_zone_banner(ci: CanvasItem, g) -> void:
	var cy := 58
	D.blend_rect(ci, 0, cy - 8, Data.WIDTH, 48, Data.rgb(0x07050E), 110)
	D.blend_h_line(ci, 70, cy - 8, 100, Data.rgb(0xE8C180), 110)
	D.blend_h_line(ci, Data.WIDTH - 170, cy - 8, 100, Data.rgb(0xE8C180), 110)
	D.blend_h_line(ci, 70, cy + 40, 100, Data.rgb(0xE8C180), 80)
	D.blend_h_line(ci, Data.WIDTH - 170, cy + 40, 100, Data.rgb(0xE8C180), 80)
	PixelFont.draw_outlined(ci, g.zone_banner_title, int(Data.WIDTH / 2.0), cy, Data.rgb(0xFFE6B8), Data.rgb(0x1A1024), Data.rgb(0x09060F), 2, PixelFont.ALIGN_CENTER, Data.rgb(0xFFF6DC))
	PixelFont.draw(ci, g.zone_banner_subtitle, int(Data.WIDTH / 2.0), cy + 23, Data.rgb(0xD9C7E2), 1, PixelFont.ALIGN_CENTER, Data.rgb(0x09060F))
	D.rect(ci, 64, cy + 4, 3, 3, Data.rgb(0xE8C180))
	D.rect(ci, Data.WIDTH - 67, cy + 4, 3, 3, Data.rgb(0xE8C180))


static func draw_big_banner(ci: CanvasItem, g) -> void:
	var title_scale: int = 2 if maxi(PixelFont.width(g.big_banner_title, 3), 1) > 390 else 3
	var block_h: int = 14 + 7 * title_scale + 8 + g.big_banner_lines.size() * 11 + 8
	var top := 62
	D.blend_rect(ci, 34, top, Data.WIDTH - 68, block_h, Data.rgb(0x07050E), 176)
	D.blend_rect(ci, 34, top, Data.WIDTH - 68, 2, g.big_banner_color, 200)
	D.blend_rect(ci, 34, top + block_h - 2, Data.WIDTH - 68, 2, g.big_banner_color, 160)
	for px in [38, Data.WIDTH - 42]:
		D.rect(ci, px, top + 5, 3, 3, g.big_banner_color)
		D.rect(ci, px, top + block_h - 8, 3, 3, g.big_banner_color)
	var ty: int = top + 12
	PixelFont.draw_outlined(ci, g.big_banner_title, int(Data.WIDTH / 2.0), ty, g.big_banner_color, Data.rgb(0x140C1D), Data.rgb(0x08050D), title_scale, PixelFont.ALIGN_CENTER, Data.rgb(0xFFF8E0))
	var ly: int = ty + 7 * title_scale + 9
	for line in g.big_banner_lines:
		PixelFont.draw(ci, str(line), int(Data.WIDTH / 2.0), ly, Data.rgb(0xEDE2D4), 1, PixelFont.ALIGN_CENTER, Data.rgb(0x09060F))
		ly += 11


static func draw_pause_button(ci: CanvasItem, index: int, label: String, selected: bool, hovered: bool) -> void:
	var r: Rect2 = Data.pause_button_rect(index)
	var bx: int = int(r.position.x)
	var by: int = int(r.position.y)
	var bw: int = int(r.size.x)
	var bh: int = int(r.size.y)
	if selected:
		D.rect(ci, bx - 1, by - 1, bw + 2, bh + 2, Data.rgb(0xE5B45A))
	elif hovered:
		D.rect(ci, bx - 1, by - 1, bw + 2, bh + 2, Data.rgb(0x8D6B45))
	D.rect(ci, bx, by, bw, bh, Data.rgb(0x2E2046) if selected else Data.rgb(0x1B132A))
	D.h_line(ci, bx + 2, by + 2, bw - 4, Data.rgb(0x5A4378) if selected else Data.rgb(0x32264A))
	var ty: int = by + int((bh - PixelFont.height(1)) / 2.0)
	if selected:
		D.rect(ci, bx + 7, by + int((bh - 3) / 2.0), 3, 3, Data.rgb(0xFFE08A))
		D.rect(ci, bx + 8, by + int((bh - 3) / 2.0) + 1, 1, 1, Data.rgb(0xFFF8E4))
		PixelFont.draw(ci, label, bx + int(bw / 2.0) + 2, ty, Data.rgb(0xFFF4D0), 1, PixelFont.ALIGN_CENTER, Data.rgb(0x0B0714))
	elif hovered:
		PixelFont.draw(ci, label, bx + int(bw / 2.0), ty, Data.rgb(0xFFE4B0), 1, PixelFont.ALIGN_CENTER, Data.rgb(0x0B0714))
	else:
		PixelFont.draw(ci, label, bx + int(bw / 2.0), ty, Data.rgb(0xCFC0E0), 1, PixelFont.ALIGN_CENTER, Data.rgb(0x0B0714))


static func render_pause_overlay(ci: CanvasItem, g) -> void:
	D.blend_rect(ci, 0, 0, Data.WIDTH, Data.HEIGHT, Data.rgb(0x05030A), 172)
	var px := 100
	var py := 24
	var pw := 280
	var ph := 222
	D.rect(ci, px - 2, py - 2, pw + 4, ph + 4, Data.rgb(0x0D0917))
	D.rect(ci, px, py, pw, ph, Data.rgb(0x181126))
	D.rect(ci, px, py, pw, ph, Data.rgb(0x221832))
	D.rect(ci, px + 2, py + 2, pw - 4, ph - 4, Data.rgb(0x171024))
	D.h_line(ci, px, py, pw, Data.rgb(0xE5B45A))
	D.h_line(ci, px, py + ph - 1, pw, Data.rgb(0xE5B45A))
	D.v_line(ci, px, py, ph, Data.rgb(0xE5B45A))
	D.v_line(ci, px + pw - 1, py, ph, Data.rgb(0xE5B45A))
	D.h_line(ci, px + 6, py + 5, pw - 12, Data.rgb(0x6E4E35))
	D.h_line(ci, px + 6, py + ph - 6, pw - 12, Data.rgb(0x6E4E35))
	for dx in [px + 8, px + pw - 11]:
		D.rect(ci, dx, py + 8, 3, 3, Data.rgb(0xFFE08A))
		D.rect(ci, dx, py + ph - 11, 3, 3, Data.rgb(0xFFE08A))
	PixelFont.draw_outlined(ci, "PAUSED", int(Data.WIDTH / 2.0), py + 20, Data.rgb(0xFFE2A8), Data.rgb(0x1A0F26), Data.rgb(0x08050D), 3, PixelFont.ALIGN_CENTER, Data.rgb(0xFFF8E4))
	D.h_line(ci, px + 18, py + 56, pw - 36, Data.rgb(0x3D2E57))
	draw_pause_button(ci, Data.PauseButton.RESUME, "RESUME", g.pause_selection == Data.PauseButton.RESUME, g.pause_hover == Data.PauseButton.RESUME)
	draw_pause_button(ci, Data.PauseButton.RESTART, "RESTART", g.pause_selection == Data.PauseButton.RESTART, g.pause_hover == Data.PauseButton.RESTART)
	draw_pause_button(ci, Data.PauseButton.MAIN_MENU, "MAIN MENU", g.pause_selection == Data.PauseButton.MAIN_MENU, g.pause_hover == Data.PauseButton.MAIN_MENU)
	draw_pause_button(ci, Data.PauseButton.OPTIONS, "OPTIONS", g.pause_selection == Data.PauseButton.OPTIONS, g.pause_hover == Data.PauseButton.OPTIONS)
	draw_pause_button(ci, Data.PauseButton.QUIT, "QUIT", g.pause_selection == Data.PauseButton.QUIT, g.pause_hover == Data.PauseButton.QUIT)


const ARMOR_ICON := [
	".XXXXXXX.",
	"XXXXXXXXX",
	"XX.....XX",
	"XX.....XX",
	"XXXXXXXXX",
	".XXXXXXX.",
	".XX...XX.",
	".XX...XX.",
	".XX...XX.",
	"..X...X..",
]


static func draw_armor_icon(ci: CanvasItem, x: int, y: int, tier: int) -> void:
	if tier == Data.ArmorKind.NO_ARMOR:
		var dim: Color = Data.rgb(0x5A4E6E)
		var dark: Color = Data.rgb(0x1B132A)
		for ry in range(10):
			var row: String = ARMOR_ICON[ry]
			for rx in range(9):
				if row[rx] == ".":
					continue
				D.px(ci, x + rx, y + ry, dim if (ry <= 1 or rx == 4) else dark)
		D.line(ci, x - 1, y + 9, x + 9, y - 1, Data.rgb(0xB0606A))
		D.line(ci, x, y + 10, x + 10, y, Data.rgb(0x6E3A4A))
		return
	if tier == Data.ArmorKind.GARB:
		var tex: Texture2D = leather_set_texture()
		if tex != null:
			# The supplied 100x100 art has its 13x12 Leather Set icon at (25, 37);
			# center it over the old 9x10 icon footprint at (x, y).
			ci.draw_texture_rect(tex, Rect2(x - 2 - 25, y - 1 - 37, 100, 100), false, Color(1, 1, 1, 1))
			return
	elif tier == Data.ArmorKind.MAIL:
		var mail_tex: Texture2D = iron_mail_texture()
		if mail_tex != null:
			# The supplied 100x100 art has its 15x15 Iron Mail icon at (47, 35);
			# center it over the old 9x10 icon footprint at (x, y).
			ci.draw_texture_rect(mail_tex, Rect2(x - 3 - 47, y - 3 - 35, 100, 100), false, Color(1, 1, 1, 1))
			return
	elif tier == Data.ArmorKind.PLATE:
		var plate_tex: Texture2D = ember_plate_texture()
		if plate_tex != null:
			# The supplied 100x100 art has its 15x18 Ember Plate icon at (36, 35);
			# center it over the old 9x10 icon footprint at (x, y).
			ci.draw_texture_rect(plate_tex, Rect2(x - 3 - 36, y - 4 - 35, 100, 100), false, Color(1, 1, 1, 1))
			return
	var main: Color
	var hi: Color
	var dark: Color
	var trim: Color
	match tier:
		Data.ArmorKind.MAIL:
			main = Data.rgb(0x8FA0B8); hi = Data.rgb(0xD8E4F0); dark = Data.rgb(0x566680); trim = Data.rgb(0xC9A45C)
		Data.ArmorKind.PLATE:
			main = Data.rgb(0xD9824A); hi = Data.rgb(0xFFE0A0); dark = Data.rgb(0x8A3F34); trim = Data.rgb(0xFFC56A)
		_:
			main = Data.rgb(0xA87F5E); hi = Data.rgb(0xE2C29C); dark = Data.rgb(0x6B5140); trim = Data.rgb(0xD9A45C)
	for ry in range(10):
		var row: String = ARMOR_ICON[ry]
		for rx in range(9):
			var ch: String = row[rx]
			if ch == ".":
				continue
			var c: Color = main
			if ry <= 1 or rx == 4:
				c = hi
			if ry >= 6:
				c = dark
			if ry == 4 and (rx <= 1 or rx >= 7 or rx == 4):
				c = trim
			D.px(ci, x + rx, y + ry, c)


static func draw_equipment_icon(ci: CanvasItem, slot: int, item: int, center_x: int, center_y: int) -> void:
	if slot == Data.EquipSlot.WEAPON:
		if item == Data.WeaponKind.WORN_BLADE:
			draw_worn_blade_icon(ci, center_x - 5, center_y - 5)
		elif item == Data.WeaponKind.FIST:
			draw_fist_icon(ci, center_x - 5, center_y - 7)
		else:
			draw_emberbrand_icon(ci, center_x - 8, center_y - 10)
	elif slot == Data.EquipSlot.SHIELD:
		if item == Data.ShieldKind.NO_SHIELD:
			draw_no_shield_icon(ci, center_x - 5, center_y - 6)
		elif item == Data.ShieldKind.PLAIN_SHIELD:
			draw_plain_shield_icon(ci, center_x - 5, center_y - 6)
		else:
			draw_aegis_core_icon(ci, center_x - 6, center_y - 6)
	else:
		draw_armor_icon(ci, center_x - 4, center_y - 5, item)


static func item_art_bounds(slot: int, item: int) -> Vector2i:
	match slot:
		Data.EquipSlot.WEAPON:
			match item:
				Data.WeaponKind.WORN_BLADE:
					return Vector2i(11, 11)
				Data.WeaponKind.EMBERBRAND:
					return Vector2i(16, 20)
				Data.WeaponKind.FIST:
					return Vector2i(10, 15)
		Data.EquipSlot.SHIELD:
			match item:
				Data.ShieldKind.PLAIN_SHIELD:
					return Vector2i(11, 13)
				Data.ShieldKind.AEGIS_CORE:
					return Vector2i(13, 12)
				_:
					return Vector2i(12, 12)
		Data.EquipSlot.ARMOR:
			match item:
				Data.ArmorKind.GARB:
					return Vector2i(13, 12)
				Data.ArmorKind.MAIL:
					return Vector2i(15, 15)
				Data.ArmorKind.PLATE:
					return Vector2i(15, 18)
				_:
					return Vector2i(12, 12)
	return Vector2i(12, 12)


static func item_preview_scale(slot: int, item: int) -> int:
	var bounds: Vector2i = item_art_bounds(slot, item)
	# Integer upscaling keeps every source pixel crisp inside the preview case.
	return maxi(1, mini(92 / bounds.x, 82 / bounds.y))


static func item_grid_scale(slot: int, item: int) -> int:
	var bounds: Vector2i = item_art_bounds(slot, item)
	return 2 if maxi(bounds.x, bounds.y) * 2 <= 36 else 1


static func item_texture_rect(slot: int, item: int) -> Rect2:
	match slot:
		Data.EquipSlot.WEAPON:
			match item:
				Data.WeaponKind.WORN_BLADE:
					return Rect2(52, 18, 11, 11)
				Data.WeaponKind.EMBERBRAND:
					return Rect2(39, 34, 16, 20)
				Data.WeaponKind.FIST:
					return Rect2(52, 32, 10, 15)
		Data.EquipSlot.SHIELD:
			if item == Data.ShieldKind.PLAIN_SHIELD:
				return Rect2(65, 28, 11, 13)
			return Rect2(50, 46, 13, 12)
		Data.EquipSlot.ARMOR:
			match item:
				Data.ArmorKind.GARB:
					return Rect2(25, 37, 13, 12)
				Data.ArmorKind.MAIL:
					return Rect2(47, 35, 15, 15)
				Data.ArmorKind.PLATE:
					return Rect2(36, 35, 15, 18)
	return Rect2()


static func item_texture(slot: int, item: int) -> Texture2D:
	if slot == Data.EquipSlot.WEAPON:
		match item:
			Data.WeaponKind.WORN_BLADE:
				return worn_blade_texture()
			Data.WeaponKind.EMBERBRAND:
				return emberbrand_texture()
			Data.WeaponKind.FIST:
				return fist_texture()
		return null
	if slot == Data.EquipSlot.SHIELD:
		match item:
			Data.ShieldKind.PLAIN_SHIELD:
				return plain_shield_texture()
			Data.ShieldKind.AEGIS_CORE:
				return aegis_core_texture()
		return null
	match item:
		Data.ArmorKind.GARB:
			return leather_set_texture()
		Data.ArmorKind.MAIL:
			return iron_mail_texture()
		Data.ArmorKind.PLATE:
			return ember_plate_texture()
	return null


static func _scaled_px(ci: CanvasItem, ax: int, ay: int, x: int, y: int, s: int, c: Color) -> void:
	D.rect(ci, ax + x * s, ay + y * s, s, s, c)


static func _scaled_rect(ci: CanvasItem, ax: int, ay: int, x: int, y: int, w: int, h: int, s: int, c: Color) -> void:
	D.rect(ci, ax + x * s, ay + y * s, w * s, h * s, c)


static func draw_no_shield_art(ci: CanvasItem, ax: int, ay: int, s: int) -> void:
	var dim: Color = Data.rgb(0x5A4E6E)
	var dark: Color = Data.rgb(0x1B132A)
	_scaled_rect(ci, ax, ay, 2, 0, 7, 8, s, dark)
	_scaled_rect(ci, ax, ay, 3, 8, 5, 1, s, dark)
	_scaled_rect(ci, ax, ay, 4, 9, 3, 1, s, dark)
	_scaled_px(ci, ax, ay, 5, 10, s, dark)
	_scaled_rect(ci, ax, ay, 2, 0, 1, 8, s, dim)
	_scaled_rect(ci, ax, ay, 8, 0, 1, 8, s, dim)
	_scaled_rect(ci, ax, ay, 2, 0, 7, 1, s, dim)
	_scaled_rect(ci, ax, ay, 3, 8, 5, 1, s, dim)
	for i in range(11):
		_scaled_px(ci, ax, ay, i, 10 - i, s, Data.rgb(0xB0606A))
	for i in range(11):
		_scaled_px(ci, ax, ay, 1 + i, 10 - i, s, Data.rgb(0x6E3A4A))


static func draw_no_armor_art(ci: CanvasItem, ax: int, ay: int, s: int) -> void:
	var main: Color = Data.rgb(0x5A4E6E)
	var dark: Color = Data.rgb(0x1B132A)
	for ry in range(10):
		var row: String = ARMOR_ICON[ry]
		for rx in range(9):
			if row[rx] == ".":
				continue
			_scaled_px(ci, ax, ay, 1 + rx, 1 + ry, s, main if (ry <= 1 or rx == 4) else dark)
	for i in range(11):
		_scaled_px(ci, ax, ay, i, 10 - i, s, Data.rgb(0xB0606A))
	for i in range(11):
		_scaled_px(ci, ax, ay, 1 + i, 11 - i, s, Data.rgb(0x6E3A4A))


# Draws an item's pixel art at an exact integer scale, centred on (cx, cy).
static func draw_item_art_centered(ci: CanvasItem, slot: int, item: int, cx: int, cy: int, scale: int) -> void:
	var bounds: Vector2i = item_art_bounds(slot, item)
	var w: int = bounds.x * scale
	var h: int = bounds.y * scale
	var ax: int = cx - int(w / 2.0)
	var ay: int = cy - int(h / 2.0)
	if slot == Data.EquipSlot.SHIELD and item == Data.ShieldKind.NO_SHIELD:
		draw_no_shield_art(ci, ax, ay, scale)
		return
	if slot == Data.EquipSlot.ARMOR and item == Data.ArmorKind.NO_ARMOR:
		draw_no_armor_art(ci, ax, ay, scale)
		return
	var tex: Texture2D = item_texture(slot, item)
	if tex != null:
		ci.draw_texture_rect_region(tex, Rect2(ax, ay, w, h), item_texture_rect(slot, item))
		return
	# Fallback to the procedural icons if an image asset is missing.
	if slot == Data.EquipSlot.WEAPON:
		if item == Data.WeaponKind.WORN_BLADE:
			D.draw_sword_icon(ci, ax, ay, false)
		else:
			D.draw_sword_icon(ci, ax, ay, true)
	elif slot == Data.EquipSlot.SHIELD:
		D.draw_shield_icon(ci, ax, ay, item == Data.ShieldKind.AEGIS_CORE)
	else:
		draw_armor_icon(ci, ax + int(w / 2.0) - 4, ay + int(h / 2.0) - 5, item)


static func draw_inventory_tab(ci: CanvasItem, slot: int, selected: bool, hovered: bool) -> void:
	var r: Rect2 = Data.inventory_tab_draw_rect(slot, selected)
	var x: int = int(r.position.x)
	var y: int = int(r.position.y)
	var w: int = int(r.size.x)
	var h: int = int(r.size.y)
	var label: String = str(Data.INVENTORY_TAB_LABELS[slot])
	var label_y: int = y + int((h - PixelFont.height(2)) / 2.0)
	var cx: int = x + int(w / 2.0)
	D.rect(ci, x - 1, y - 1, w + 2, h + 2, Data.rgb(0x0D0917))
	if selected:
		# Enlarged, gold-lit tab for the active category.
		D.rect(ci, x, y, w, h, Data.rgb(0xE5B45A))
		D.rect(ci, x + 1, y + 1, w - 2, h - 2, Data.rgb(0xFFE08A))
		D.rect(ci, x + 2, y + 2, w - 4, h - 4, Data.rgb(0x3A2848))
		D.gradient_rect(ci, x + 3, y + 3, w - 6, h - 6, Data.rgb(0x4C3560), Data.rgb(0x2A1D3C))
		D.h_line(ci, x + 5, y + 5, w - 10, Data.rgb(0xFFF4CC))
		D.h_line(ci, x + 5, y + h - 6, w - 10, Data.rgb(0xB07A3C))
		PixelFont.draw(ci, label, cx, label_y, Data.rgb(0xFFF4D0), 2, PixelFont.ALIGN_CENTER, Data.rgb(0x0B0714))
		# A small notch underlines the active tab and points toward its grid.
		D.rect(ci, cx - 5, y + h - 1, 11, 1, Data.rgb(0xFFE08A))
		D.rect(ci, cx - 3, y + h, 7, 1, Data.rgb(0xFFE08A))
		D.rect(ci, cx - 1, y + h + 1, 3, 1, Data.rgb(0xFFE08A))
	else:
		D.rect(ci, x, y, w, h, Data.rgb(0xC99A56) if hovered else Data.rgb(0x4E3E6C))
		D.rect(ci, x + 1, y + 1, w - 2, h - 2, Data.rgb(0x2A2040) if hovered else Data.rgb(0x1B132A))
		D.h_line(ci, x + 4, y + 3, w - 8, Data.rgb(0x4A3866) if hovered else Data.rgb(0x30244A))
		PixelFont.draw(ci, label, cx, label_y, Data.rgb(0xFFF0C8) if hovered else Data.rgb(0xC0B0DA), 2, PixelFont.ALIGN_CENTER, Data.rgb(0x0B0714))


static func draw_inventory_preview(ci: CanvasItem, g, slot: int, item: int) -> void:
	var r: Rect2 = Data.inventory_preview_rect()
	var rx: int = int(r.position.x)
	var ry: int = int(r.position.y)
	var rw: int = int(r.size.x)
	var rh: int = int(r.size.y)
	var accent: Color = Data.equipment_accent(slot, item)
	# Display case frame.
	D.rect(ci, rx - 2, ry - 2, rw + 4, rh + 4, Data.rgb(0x0D0917))
	D.rect(ci, rx, ry, rw, rh, Data.rgb(0x1A1226))
	D.gradient_rect(ci, rx + 2, ry + 2, rw - 4, rh - 4, Data.rgb(0x2C2142), Data.rgb(0x100B1B))
	D.h_line(ci, rx, ry, rw, Data.rgb(0xE5B45A))
	D.h_line(ci, rx, ry + rh - 1, rw, Data.rgb(0xB07A3C))
	D.v_line(ci, rx, ry, rh, Data.rgb(0xE5B45A))
	D.v_line(ci, rx + rw - 1, ry, rh, Data.rgb(0xE5B45A))
	D.h_line(ci, rx + 3, ry + 3, rw - 6, Data.rgb(0x6E4E35))
	D.h_line(ci, rx + 3, ry + rh - 4, rw - 6, Data.rgb(0x6E4E35))
	for corner in [[rx + 5, ry + 5], [rx + rw - 8, ry + 5], [rx + 5, ry + rh - 8], [rx + rw - 8, ry + rh - 8]]:
		D.rect(ci, int(corner[0]), int(corner[1]), 3, 3, Data.rgb(0xFFE08A))
		D.px(ci, int(corner[0]) + 1, int(corner[1]) + 1, Data.rgb(0xFFF8E4))
	var cx: int = rx + int(rw / 2.0)
	var cy: int = ry + int(rh / 2.0) - 1
	# Accent backlight and a small stone plinth for the enlarged item.
	D.glow(ci, cx, cy, 36, accent, 32)
	var plinth_y: int = ry + rh - 9
	D.blend_rect(ci, cx - 38, plinth_y + 5, 76, 3, Data.rgb(0x05030A), 150)
	D.rect(ci, cx - 42, plinth_y, 84, 5, Data.rgb(0x241A38))
	D.h_line(ci, cx - 42, plinth_y, 84, Data.rgb(0x9A7650))
	D.h_line(ci, cx - 40, plinth_y + 1, 80, Data.rgb(0x4A3866))
	D.h_line(ci, cx - 42, plinth_y + 4, 84, Data.rgb(0x0D0917))
	draw_item_art_centered(ci, slot, item, cx, cy, item_preview_scale(slot, item))
	# Animated glints keep the large preview lively while pixels stay on-grid.
	var glint_offsets: Array = [[-48, -30], [50, -34], [44, 22], [-50, 18]]
	var phase: int = int(g.ui_time * 4.0) % 4
	for i in range(glint_offsets.size()):
		var step: int = (phase + i) % 4
		if step > 1:
			continue
		var gx: int = cx + int(glint_offsets[i][0])
		var gy: int = cy + int(glint_offsets[i][1])
		var a: Color = Data.with_alpha(Data.rgb(0xFFFFFF), 235 if step == 0 else 120)
		var a2: Color = Data.with_alpha(accent, 190 if step == 0 else 90)
		D.px(ci, gx, gy, a)
		D.px(ci, gx - 1, gy, a2)
		D.px(ci, gx + 1, gy, a2)
		D.px(ci, gx, gy - 1, a2)
		D.px(ci, gx, gy + 1, a2)


static func wrap_inventory_text(text: String, max_chars: int) -> Array:
	var lines: Array = []
	var current: String = ""
	for word in text.split(" ", false):
		var w: String = str(word)
		if current == "":
			current = w
		elif current.length() + 1 + w.length() <= max_chars:
			current += " " + w
		else:
			lines.append(current)
			current = w
	if current != "":
		lines.append(current)
	return lines


static func draw_inventory_detail(ci: CanvasItem, slot: int, item: int, current_item: int) -> void:
	var r: Rect2 = Data.inventory_detail_rect()
	var rx: int = int(r.position.x)
	var ry: int = int(r.position.y)
	var rw: int = int(r.size.x)
	var rh: int = int(r.size.y)
	D.rect(ci, rx - 2, ry - 2, rw + 4, rh + 4, Data.rgb(0x0D0917))
	D.rect(ci, rx, ry, rw, rh, Data.rgb(0x1A1226))
	D.rect(ci, rx + 2, ry + 2, rw - 4, rh - 4, Data.rgb(0x151022))
	D.h_line(ci, rx, ry, rw, Data.rgb(0xE5B45A))
	D.h_line(ci, rx, ry + rh - 1, rw, Data.rgb(0xB07A3C))
	D.v_line(ci, rx, ry, rh, Data.rgb(0xE5B45A))
	D.v_line(ci, rx + rw - 1, ry, rh, Data.rgb(0xE5B45A))
	for corner in [[rx + 4, ry + 4], [rx + rw - 7, ry + 4]]:
		D.rect(ci, int(corner[0]), int(corner[1]), 3, 3, Data.rgb(0xE5B45A))
	var left: int = rx + 8
	var right: int = rx + rw - 8
	var text_w: int = right - left
	var equipped: bool = item == current_item
	PixelFont.draw(ci, Data.equipment_name(slot, item), left, ry + 7, Data.rgb(0xFFE2A8), 1, PixelFont.ALIGN_LEFT, Data.rgb(0x0B0714))
	PixelFont.draw(ci, "EQUIPPED" if equipped else "OWNED", right, ry + 7, Data.rgb(0x9BE8B0) if equipped else Data.rgb(0x9A8CB8), 1, PixelFont.ALIGN_RIGHT, Data.rgb(0x0B0714))
	D.h_line(ci, left, ry + 16, text_w, Data.rgb(0x3D2E57))
	# Stats block. Weapons show four rows (physical, magical, range, speed).
	PixelFont.draw(ci, "STATS", left, ry + 20, Data.rgb(0xE5B45A), 1, PixelFont.ALIGN_LEFT, Data.rgb(0x0B0714))
	var stats: Array = Data.equipment_stats(slot, item)
	for i in range(mini(stats.size(), 4)):
		var row: Array = stats[i]
		var label_text: String = str(row[0])
		var value_text: String = str(row[1])
		var row_y: int = ry + 29 + i * 9
		PixelFont.draw(ci, label_text, left, row_y, Data.rgb(0xB8ABD0), 1, PixelFont.ALIGN_LEFT, Data.rgb(0x0B0714))
		PixelFont.draw(ci, value_text, right, row_y, Data.rgb(0xFFF4D0), 1, PixelFont.ALIGN_RIGHT, Data.rgb(0x0B0714))
		var dot_x: int = left + PixelFont.width(label_text) + 5
		var dot_end: int = right - PixelFont.width(value_text) - 5
		while dot_x <= dot_end:
			D.px(ci, dot_x, row_y + 6, Data.rgb(0x3D2E57))
			dot_x += 3
	var ability_name: String = Data.equipment_ability_name(slot, item)
	var ability_text: String = Data.equipment_ability(slot, item)
	if ability_name != "" or ability_text != "":
		D.h_line(ci, left, ry + 65, text_w, Data.rgb(0x3D2E57))
		# Special ability block.
		PixelFont.draw(ci, "SPECIAL ABILITY", left, ry + 68, Data.rgb(0xE5B45A), 1, PixelFont.ALIGN_LEFT, Data.rgb(0x0B0714))
		PixelFont.draw(ci, ability_name, left, ry + 77, Data.rgb(0xFFF0C8), 1, PixelFont.ALIGN_LEFT, Data.rgb(0x0B0714))
		var ability_lines: Array = wrap_inventory_text(ability_text, 25)
		for i in range(mini(ability_lines.size(), 3)):
			PixelFont.draw(ci, str(ability_lines[i]), left, ry + 87 + i * 9, Data.rgb(0xC8E8E4), 1, PixelFont.ALIGN_LEFT, Data.rgb(0x0B0714))


static func draw_inventory_primary_button(ci: CanvasItem, rect: Rect2, label: String, hovered: bool) -> void:
	var bx: int = int(rect.position.x)
	var by: int = int(rect.position.y)
	var bw: int = int(rect.size.x)
	var bh: int = int(rect.size.y)
	D.rect(ci, bx - 2, by - 2, bw + 4, bh + 4, Data.rgb(0x0D0917))
	D.rect(ci, bx - 1, by - 1, bw + 2, bh + 2, Data.rgb(0xFFF0C0) if hovered else Data.rgb(0xE5B45A))
	D.rect(ci, bx, by, bw, bh, Data.rgb(0xE5B45A) if hovered else Data.rgb(0xB98543))
	D.rect(ci, bx + 1, by + 1, bw - 2, bh - 2, Data.rgb(0x4C3560) if hovered else Data.rgb(0x33234C))
	D.h_line(ci, bx + 3, by + 2, bw - 6, Data.rgb(0x6B4F7A))
	D.rect(ci, bx + 5, by + int((bh - 3) / 2.0), 3, 3, Data.rgb(0xFFE08A))
	PixelFont.draw(ci, label, bx + int(bw / 2.0), by + int((bh - PixelFont.height(1)) / 2.0), Data.rgb(0xFFF8E4) if hovered else Data.rgb(0xFFF0D0), 1, PixelFont.ALIGN_CENTER, Data.rgb(0x0B0714))


static func draw_inventory_equipped_button(ci: CanvasItem, rect: Rect2, label: String) -> void:
	var bx: int = int(rect.position.x)
	var by: int = int(rect.position.y)
	var bw: int = int(rect.size.x)
	var bh: int = int(rect.size.y)
	D.rect(ci, bx - 2, by - 2, bw + 4, bh + 4, Data.rgb(0x0D0917))
	D.rect(ci, bx - 1, by - 1, bw + 2, bh + 2, Data.rgb(0x3F6350))
	D.rect(ci, bx, by, bw, bh, Data.rgb(0x5E9A78))
	D.rect(ci, bx + 1, by + 1, bw - 2, bh - 2, Data.rgb(0x1D2F28))
	D.rect(ci, bx + 5, by + int((bh - 3) / 2.0), 3, 3, Data.rgb(0xBFE8CC))
	PixelFont.draw(ci, label, bx + int(bw / 2.0), by + int((bh - PixelFont.height(1)) / 2.0), Data.rgb(0xC8F2D6), 1, PixelFont.ALIGN_CENTER, Data.rgb(0x0B0714))


static func choice_item_scale(slot: int, item: int) -> int:
	var bounds: Vector2i = item_art_bounds(slot, item)
	return maxi(1, mini(3, mini(48 / bounds.x, 46 / bounds.y)))


static func render_inventory_choice_overlay(ci: CanvasItem, g) -> void:
	D.blend_rect(ci, 0, 0, Data.WIDTH, Data.HEIGHT, Data.rgb(0x05030A), 176)
	var pr: Rect2 = Data.INVENTORY_MENU_PANEL
	draw_menu_panel(ci, int(pr.position.x), int(pr.position.y), int(pr.size.x), int(pr.size.y))
	var cx: int = int(Data.WIDTH / 2.0)
	PixelFont.draw_outlined(ci, "MENU", cx, 32, Data.rgb(0xFFE2A8), Data.rgb(0x1A0F26), Data.rgb(0x08050D), 3, PixelFont.ALIGN_CENTER, Data.rgb(0xFFF8E4))
	D.h_line(ci, 100, 64, 280, Data.rgb(0x3D2E57))
	var slot_labels: Array = ["WEAPON", "SHIELD", "ARMOR"]
	for i in range(Data.EQUIP_SLOT_COUNT):
		var r: Rect2 = Data.inventory_slot_rect(i)
		var rx: int = int(r.position.x)
		var ry: int = int(r.position.y)
		var rw: int = int(r.size.x)
		var rh: int = int(r.size.y)
		var current: int = int(g.equipment_current(i))
		var accent: Color = Data.equipment_accent(i, current)
		D.rect(ci, rx - 1, ry - 1, rw + 2, rh + 2, Data.rgb(0x0D0917))
		D.rect(ci, rx, ry, rw, rh, Data.rgb(0x2E2046))
		D.rect(ci, rx + 1, ry + 1, rw - 2, rh - 2, Data.rgb(0x1B132A))
		D.h_line(ci, rx + 3, ry + 3, rw - 6, Data.rgb(0x5A4378))
		PixelFont.draw(ci, str(slot_labels[i]), rx + int(rw / 2.0), ry + 6, Data.rgb(0xFFD98A), 1, PixelFont.ALIGN_CENTER, Data.rgb(0x0B0714))
		var icon_cx: int = rx + int(rw / 2.0)
		var icon_cy: int = ry + 35
		D.glow(ci, icon_cx, icon_cy, 18, accent, 20)
		draw_item_art_centered(ci, i, current, icon_cx, icon_cy, choice_item_scale(i, current))
		PixelFont.draw(ci, Data.equipment_name(i, current), rx + int(rw / 2.0), ry + 64, Data.rgb(0xFFF4D0), 1, PixelFont.ALIGN_CENTER, Data.rgb(0x0B0714))
	for i in range(Data.INVENTORY_MENU_OPTIONS.size()):
		var selected: bool = int(g.inventory_menu_selection) == i
		var hovered: bool = int(g.inventory_menu_hover) == i
		draw_menu_button(ci, Data.inventory_menu_rect(i), str(Data.INVENTORY_MENU_OPTIONS[i]), selected, hovered)


static func render_stats_overlay(ci: CanvasItem, g) -> void:
	D.blend_rect(ci, 0, 0, Data.WIDTH, Data.HEIGHT, Data.rgb(0x05030A), 196)
	var panel: Rect2 = Data.inventory_panel_rect()
	draw_menu_panel(ci, int(panel.position.x), int(panel.position.y), int(panel.size.x), int(panel.size.y))
	var cx: int = int(Data.WIDTH / 2.0)
	PixelFont.draw_outlined(ci, "STATS", cx, 20, Data.rgb(0xFFE2A8), Data.rgb(0x1A0F26), Data.rgb(0x08050D), 3, PixelFont.ALIGN_CENTER, Data.rgb(0xFFF8E4))
	# Stats content is intentionally blank for now.
	draw_menu_button(ci, Data.inventory_close_rect(), "CLOSE", false, bool(g.inventory_hover_close))


static func render_inventory_overlay(ci: CanvasItem, g) -> void:
	if g.inventory_page == Data.InventoryPage.CHOICE:
		render_inventory_choice_overlay(ci, g)
		return
	if g.inventory_page == Data.InventoryPage.STATS:
		render_stats_overlay(ci, g)
		return
	D.blend_rect(ci, 0, 0, Data.WIDTH, Data.HEIGHT, Data.rgb(0x05030A), 196)
	var panel: Rect2 = Data.inventory_panel_rect()
	draw_menu_panel(ci, int(panel.position.x), int(panel.position.y), int(panel.size.x), int(panel.size.y))
	var slot: int = clampi(int(g.inventory_slot), 0, Data.EQUIP_SLOT_COUNT - 1)
	var options: Array = g.equipment_options(slot)
	var current_item: int = int(g.equipment_current(slot))
	var selected_item: int = int(g.inventory_item)
	if not options.has(selected_item):
		selected_item = current_item
	if not options.has(selected_item) and not options.is_empty():
		selected_item = int(options[0])
	var hovered_item: int = int(g.inventory_hover_item)

	# Divider between the item grid and the detail column.
	D.v_line(ci, 287, 14, 238, Data.rgb(0x3D2E57))
	D.v_line(ci, 288, 16, 234, Data.rgb(0x241A38))

	# Category tabs across the top of the left panel.
	for i in range(Data.EQUIP_SLOT_COUNT):
		draw_inventory_tab(ci, i, i == slot, int(g.inventory_hover_tab) == i)

	# 6 columns x 5 rows of square item slots. Owned items fill the squares
	# from the top-left; the remaining squares stay empty.
	for i in range(Data.INVENTORY_GRID_COUNT):
		var gr: Rect2 = Data.inventory_grid_rect(i)
		var gx: int = int(gr.position.x)
		var gy: int = int(gr.position.y)
		var gs: int = int(gr.size.x)
		var owned: bool = i < options.size()
		var item_id: int = int(options[i]) if owned else -1
		var is_selected: bool = owned and item_id == selected_item
		var is_hovered: bool = owned and item_id == hovered_item
		var is_equipped: bool = owned and item_id == current_item
		D.rect(ci, gx - 1, gy - 1, gs + 2, gs + 2, Data.rgb(0x0D0917))
		if not owned:
			# Empty slot: dark square with a faint bevelled rim.
			D.rect(ci, gx, gy, gs, gs, Data.rgb(0x3A2E52))
			D.rect(ci, gx + 1, gy + 1, gs - 2, gs - 2, Data.rgb(0x161024))
			D.h_line(ci, gx + 2, gy + 2, gs - 4, Data.rgb(0x241B39))
			D.v_line(ci, gx + 2, gy + 2, gs - 4, Data.rgb(0x241B39))
			D.h_line(ci, gx + 2, gy + gs - 3, gs - 4, Data.rgb(0x0E0A18))
			D.v_line(ci, gx + gs - 3, gy + 2, gs - 4, Data.rgb(0x0E0A18))
			continue
		if is_selected:
			# Gold frame marks the selected square.
			D.rect(ci, gx - 2, gy - 2, gs + 4, gs + 4, Data.rgb(0xFFD36A))
			D.rect(ci, gx, gy, gs, gs, Data.rgb(0x6B5232))
			D.rect(ci, gx + 1, gy + 1, gs - 2, gs - 2, Data.rgb(0x1E1730))
			D.h_line(ci, gx + 3, gy + 3, gs - 6, Data.rgb(0x5A4378))
			D.v_line(ci, gx + 3, gy + 3, gs - 6, Data.rgb(0x4A3866))
		elif is_hovered:
			D.rect(ci, gx, gy, gs, gs, Data.rgb(0xC99A56))
			D.rect(ci, gx + 1, gy + 1, gs - 2, gs - 2, Data.rgb(0x2A2040))
			D.h_line(ci, gx + 3, gy + 3, gs - 6, Data.rgb(0x4A3866))
		else:
			D.rect(ci, gx, gy, gs, gs, Data.rgb(0x66528A))
			D.rect(ci, gx + 1, gy + 1, gs - 2, gs - 2, Data.rgb(0x1E1730))
			D.h_line(ci, gx + 3, gy + 3, gs - 6, Data.rgb(0x3A2C54))
		# Inner bevel.
		D.h_line(ci, gx + 2, gy + gs - 3, gs - 4, Data.rgb(0x0E0A18))
		D.v_line(ci, gx + gs - 3, gy + 2, gs - 4, Data.rgb(0x0E0A18))
		var icon_cx: int = gx + int(gs / 2.0)
		var icon_cy: int = gy + int(gs / 2.0)
		if is_selected:
			D.glow(ci, icon_cx, icon_cy, 14, Data.equipment_accent(slot, item_id), 20)
		draw_item_art_centered(ci, slot, item_id, icon_cx, icon_cy, item_grid_scale(slot, item_id))
		if is_equipped:
			# A small gold pip in the corner marks the equipped item.
			D.rect(ci, gx + gs - 9, gy + 4, 5, 5, Data.rgb(0x0D0917))
			D.rect(ci, gx + gs - 8, gy + 5, 3, 3, Data.rgb(0xFFE08A))
			D.px(ci, gx + gs - 7, gy + 6, Data.rgb(0xFFFBE8))

	# Right column: enlarged preview, stats + special ability, actions.
	draw_inventory_preview(ci, g, slot, selected_item)
	draw_inventory_detail(ci, slot, selected_item, current_item)
	var equip_rect: Rect2 = Data.inventory_equip_rect()
	if selected_item == current_item:
		draw_inventory_equipped_button(ci, equip_rect, "EQUIPPED")
	else:
		draw_inventory_primary_button(ci, equip_rect, "EQUIP", bool(g.inventory_hover_equip))
	draw_menu_button(ci, Data.inventory_back_rect(), "BACK", false, bool(g.inventory_hover_back))
	draw_menu_button(ci, Data.inventory_close_rect(), "CLOSE", false, bool(g.inventory_hover_close))



static func render_ending_overlay(ci: CanvasItem, g) -> void:
	D.blend_rect(ci, 0, 0, Data.WIDTH, Data.HEIGHT, Data.rgb(0x05030A), 190)
	var px := 52
	var py := 18
	var pw := 376
	var ph := 236
	D.rect(ci, px - 2, py - 2, pw + 4, ph + 4, Data.rgb(0x0B0712))
	D.rect(ci, px, py, pw, ph, Data.rgb(0x1A1226))
	D.rect(ci, px + 2, py + 2, pw - 4, ph - 4, Data.rgb(0x140E1F))
	D.h_line(ci, px, py, pw, Data.rgb(0xE5B45A))
	D.h_line(ci, px, py + ph - 1, pw, Data.rgb(0xE5B45A))
	D.v_line(ci, px, py, ph, Data.rgb(0xE5B45A))
	D.v_line(ci, px + pw - 1, py, ph, Data.rgb(0xE5B45A))
	D.h_line(ci, px + 7, py + 6, pw - 14, Data.rgb(0x6E4E35))
	D.h_line(ci, px + 7, py + ph - 7, pw - 14, Data.rgb(0x6E4E35))
	for dx in [px + 10, px + pw - 13]:
		D.rect(ci, dx, py + 9, 3, 3, Data.rgb(0xFFE08A))
		D.rect(ci, dx, py + ph - 12, 3, 3, Data.rgb(0xFFE08A))
	D.blend_circle(ci, int(Data.WIDTH / 2.0), py + 34, 90, Data.rgb(0xFF8A4A), 12)
	PixelFont.draw_outlined(ci, "THE KEEP IS QUIET", int(Data.WIDTH / 2.0), py + 17, Data.rgb(0xFFE2A8), Data.rgb(0x1A0F26), Data.rgb(0x08050D), 2, PixelFont.ALIGN_CENTER, Data.rgb(0xFFF8E4))
	var sub: String = "THE HOLLOW KING FALLS. THE EMBER CROWN IS BROKEN." if g.boss_defeated else "THE EMBER FADES..."
	PixelFont.draw(ci, sub, int(Data.WIDTH / 2.0), py + 38, Data.rgb(0xD5C7E4), 1, PixelFont.ALIGN_CENTER, Data.rgb(0x09060F))
	var div_y: int = py + 54
	D.h_line(ci, px + 28, div_y, pw - 96, Data.rgb(0x4A3A64))
	D.h_line(ci, px + 68 + 32, div_y, pw - 96, Data.rgb(0x4A3A64))
	D.rect(ci, int(Data.WIDTH / 2.0) - 2, div_y - 2, 4, 4, Data.rgb(0xE5B45A))
	D.rect(ci, int(Data.WIDTH / 2.0) - 1, div_y - 1, 2, 2, Data.rgb(0xFFF0C8))
	var rank: String = g.compute_rank()
	var rows: Array = [
		["TIME", GS.format_time(g.stats.time)], ["FOES FELLED", str(g.stats.kills)], ["FALLEN", str(g.stats.deaths)],
		["EMBER MOTES", "%d / %d" % [g.stats.motes, GS.MAX_MOTES]], ["RANK", rank],
	]
	var sy: int = py + 66
	var left_label: int = px + 38
	var left_value: int = int(Data.WIDTH / 2.0) - 18
	var right_label: int = int(Data.WIDTH / 2.0) + 20
	var right_value: int = px + pw - 38
	for i in range(5):
		var col: int = i % 2
		var row: int = int(i / 2.0)
		var label_x: int = left_label if col == 0 else right_label
		var value_x: int = left_value if col == 0 else right_value
		var y: int = sy + row * 15
		PixelFont.draw(ci, rows[i][0], label_x, y, Data.rgb(0xA99BC2))
		var val_color: Color = Data.rgb(0xFFE08A) if rows[i][0] == "RANK" else Data.rgb(0xF6EAD6)
		PixelFont.draw(ci, rows[i][1], value_x, y, val_color, 1, PixelFont.ALIGN_RIGHT, Data.rgb(0x08050F))
		D.h_line(ci, label_x, y + 10, value_x - label_x, Data.rgb(0x2E2444))
	var medal_y: int = py + 124
	var rank_color: Color
	if rank == "S":
		rank_color = Data.rgb(0xFFE08A)
	elif rank == "A":
		rank_color = Data.rgb(0xFFB45A)
	elif rank == "B":
		rank_color = Data.rgb(0x8DF4FF)
	else:
		rank_color = Data.rgb(0xB8B0D0)
	D.glow(ci, int(Data.WIDTH / 2.0), medal_y + 7, 28, rank_color, 30)
	D.ring(ci, int(Data.WIDTH / 2.0), medal_y + 7, 17, Data.with_alpha(rank_color, 180))
	D.ring(ci, int(Data.WIDTH / 2.0), medal_y + 7, 15, Data.with_alpha(rank_color, 110))
	PixelFont.draw_outlined(ci, rank, int(Data.WIDTH / 2.0), medal_y - 6, rank_color, Data.rgb(0x170E22), Data.rgb(0x09060F), 3, PixelFont.ALIGN_CENTER, Data.rgb(0xFFF8E4))
	PixelFont.draw(ci, "RANK", int(Data.WIDTH / 2.0), medal_y + 28, Data.rgb(0xA99BC2), 1, PixelFont.ALIGN_CENTER)
	var l1 := "THE LAST EMBER WAKES TO A QUIETER DAWN."
	var l2: String
	if g.stats.deaths == 0:
		l2 = "NOT ONCE DID THE EMBER FALTER."
	else:
		l2 = "THE KEEP REMEMBERS THOSE WHO ROSE AGAIN."
	PixelFont.draw(ci, l1, int(Data.WIDTH / 2.0), py + 162, Data.rgb(0xE5D7C6), 1, PixelFont.ALIGN_CENTER)
	PixelFont.draw(ci, l2, int(Data.WIDTH / 2.0), py + 174, Data.rgb(0xC4B6D8), 1, PixelFont.ALIGN_CENTER)
	var prompt := "ENTER / TAP - RISE AGAIN      ESC - QUIT"
	if int(g.ui_time * 2.2) % 2 == 0:
		PixelFont.draw(ci, prompt, int(Data.WIDTH / 2.0), py + ph - 25, Data.rgb(0xFFF0CC), 1, PixelFont.ALIGN_CENTER, Data.rgb(0x07050D))
	else:
		PixelFont.draw(ci, prompt, int(Data.WIDTH / 2.0), py + ph - 25, Data.rgb(0xC7B389), 1, PixelFont.ALIGN_CENTER, Data.rgb(0x07050D))


static func draw_menu_panel(ci: CanvasItem, px: int, py: int, pw: int, ph: int) -> void:
	D.rect(ci, px - 2, py - 2, pw + 4, ph + 4, Data.rgb(0x0D0917))
	D.rect(ci, px, py, pw, ph, Data.rgb(0x181126))
	D.rect(ci, px, py, pw, ph, Data.rgb(0x221832))
	D.rect(ci, px + 2, py + 2, pw - 4, ph - 4, Data.rgb(0x171024))
	D.h_line(ci, px, py, pw, Data.rgb(0xE5B45A))
	D.h_line(ci, px, py + ph - 1, pw, Data.rgb(0xE5B45A))
	D.v_line(ci, px, py, ph, Data.rgb(0xE5B45A))
	D.v_line(ci, px + pw - 1, py, ph, Data.rgb(0xE5B45A))
	D.h_line(ci, px + 6, py + 5, pw - 12, Data.rgb(0x6E4E35))
	D.h_line(ci, px + 6, py + ph - 6, pw - 12, Data.rgb(0x6E4E35))
	for dx in [px + 8, px + pw - 11]:
		D.rect(ci, dx, py + 8, 3, 3, Data.rgb(0xFFE08A))
		D.rect(ci, dx, py + ph - 11, 3, 3, Data.rgb(0xFFE08A))


static func draw_menu_button(ci: CanvasItem, rect: Rect2, label: String, selected: bool, hovered: bool, scale: int = 1) -> void:
	var bx: int = int(rect.position.x)
	var by: int = int(rect.position.y)
	var bw: int = int(rect.size.x)
	var bh: int = int(rect.size.y)
	if selected:
		D.rect(ci, bx - 1, by - 1, bw + 2, bh + 2, Data.rgb(0xE5B45A))
	elif hovered:
		D.rect(ci, bx - 1, by - 1, bw + 2, bh + 2, Data.rgb(0x8D6B45))
	D.rect(ci, bx, by, bw, bh, Data.rgb(0x2E2046) if selected else Data.rgb(0x1B132A))
	D.h_line(ci, bx + 2, by + 2, bw - 4, Data.rgb(0x5A4378) if selected else Data.rgb(0x32264A))
	var ty: int = by + int((bh - PixelFont.height(scale)) / 2.0)
	if selected:
		D.rect(ci, bx + 5, by + int((bh - 3) / 2.0), 3, 3, Data.rgb(0xFFE08A))
		D.rect(ci, bx + 6, by + int((bh - 3) / 2.0) + 1, 1, 1, Data.rgb(0xFFF8E4))
		PixelFont.draw(ci, label, bx + int(bw / 2.0), ty, Data.rgb(0xFFF4D0), scale, PixelFont.ALIGN_CENTER, Data.rgb(0x0B0714))
	elif hovered:
		PixelFont.draw(ci, label, bx + int(bw / 2.0), ty, Data.rgb(0xFFE4B0), scale, PixelFont.ALIGN_CENTER, Data.rgb(0x0B0714))
	else:
		PixelFont.draw(ci, label, bx + int(bw / 2.0), ty, Data.rgb(0xCFC0E0), scale, PixelFont.ALIGN_CENTER, Data.rgb(0x0B0714))


static func render_title_backdrop(ci: CanvasItem, g) -> void:
	draw_background_picture(ci, "title")
	for x in range(38, 147):
		var edge: float = maxf(0.0, absf(float(x - 92)) - 24.0) / 26.0
		var y: int = 201 + roundi(pow(edge, 1.75) * 34.0 + 1.5 * sin(float(x) * 0.33))
		D.v_line(ci, x, y, 270 - y, Data.rgb(0x0B0714))
		D.px(ci, x, y, Data.rgb(0x2C1C40))
		if x % 6 == 0:
			D.px(ci, x, y - 1, Data.rgb(0x3E2A57))
			D.v_line(ci, x, y - 2, 2, Data.rgb(0x1A1129))
	D.glow(ci, 58, 196, 24, Data.rgb(0xFF9B4A), 34)
	D.draw_flame(ci, 58, 204, g.ui_time, 2.3, Data.rgb(0xFF9B3D), Data.rgb(0xFFE9A8), false, null, 1)
	D.rect(ci, 54, 203, 9, 2, Data.rgb(0x140D1E))
	D.rect(ci, 55, 204, 7, 2, Data.rgb(0x5A4050))
	var sx := 92
	var sy := 203
	D.world_shadow(ci, sx, sy + 1, 30, 110)
	Sprites.draw_player_sprite(ci, sx, sy, 1, GS.PlayerPose.IDLE, g.ui_time, 0.0, false, false, 0.0, 0.0, 0.0, false, 2)
	D.blend_circle(ci, sx + 18, sy - 24, 24, Data.rgb(0xFF9B4A), 12)


static func render_title_screen(ci: CanvasItem, g) -> void:
	render_title_backdrop(ci, g)
	match g.menu_page:
		Data.MenuPage.MAIN:
			render_main_menu(ci, g)
		Data.MenuPage.PLAY:
			render_play_menu(ci, g)
		Data.MenuPage.MORE:
			render_more_menu(ci, g)
		Data.MenuPage.AREAS:
			render_areas_menu(ci, g)


static func render_main_menu(ci: CanvasItem, g) -> void:
	var title_x: int = int(Data.WIDTH / 2.0)
	PixelFont.draw_outlined(ci, "AEGIS", title_x, 18, Data.rgb(0xF2C15A), Data.rgb(0x170D22), Data.rgb(0x511A2C), 7, PixelFont.ALIGN_CENTER, Data.rgb(0xFFF4CC))
	PixelFont.draw_outlined(ci, "OF ASH", title_x, 72, Data.rgb(0xF7E1B2), Data.rgb(0x170D22), Data.rgb(0x511A2C), 5, PixelFont.ALIGN_CENTER, Data.rgb(0xFFFBF0))
	var labels: Array = ["PLAY", "OPTIONS", "QUIT"]
	for i in range(labels.size()):
		var r: Rect2 = Data.menu_button_rect(Data.MenuPage.MAIN, i)
		draw_menu_button(ci, r, labels[i], int(g.menu_selection) == i, int(g.menu_hover) == i, 2)


static func render_play_menu(ci: CanvasItem, g) -> void:
	D.blend_rect(ci, 0, 0, Data.WIDTH, Data.HEIGHT, Data.rgb(0x05030A), 150)
	draw_menu_panel(ci, 130, 54, 220, 172)
	var cx: int = int(Data.WIDTH / 2.0)
	PixelFont.draw_outlined(ci, "PLAY", cx, 66, Data.rgb(0xFFE2A8), Data.rgb(0x1A0F26), Data.rgb(0x08050D), 3, PixelFont.ALIGN_CENTER, Data.rgb(0xFFF8E4))
	PixelFont.draw(ci, "CHOOSE YOUR PATH", cx, 98, Data.rgb(0xA99BC2), 1, PixelFont.ALIGN_CENTER)
	D.h_line(ci, 152, 110, 176, Data.rgb(0x3D2E57))
	var labels: Array = ["NEW GAME", "AREAS", "BACK"]
	for i in range(labels.size()):
		var r: Rect2 = Data.menu_button_rect(Data.MenuPage.PLAY, i)
		draw_menu_button(ci, r, labels[i], int(g.menu_selection) == i, int(g.menu_hover) == i)


static func render_more_menu(ci: CanvasItem, g) -> void:
	D.blend_rect(ci, 0, 0, Data.WIDTH, Data.HEIGHT, Data.rgb(0x05030A), 150)
	var panel: Rect2 = Data.OPTIONS_PANEL
	var px: int = int(panel.position.x)
	var py: int = int(panel.position.y)
	var pw: int = int(panel.size.x)
	var ph: int = int(panel.size.y)
	draw_menu_panel(ci, px, py, pw, ph)
	var cx: int = int(Data.WIDTH / 2.0)
	PixelFont.draw_outlined(ci, "OPTIONS", cx, py + 7, Data.rgb(0xFFE2A8), Data.rgb(0x1A0F26), Data.rgb(0x08050D), 2, PixelFont.ALIGN_CENTER, Data.rgb(0xFFF8E4))
	PixelFont.draw(ci, "REMAP KEYBOARD AND CONTROLLER CONTROLS", cx, py + 24, Data.rgb(0xA99BC2), 1, PixelFont.ALIGN_CENTER)
	PixelFont.draw(ci, "ACTION", px + 24, py + 37, Data.rgb(0x8C82A6))
	PixelFont.draw(ci, "KEYBOARD", 246, py + 37, Data.rgb(0x8C82A6))
	PixelFont.draw(ci, "CONTROLLER", 384, py + 37, Data.rgb(0x8C82A6))
	D.h_line(ci, px + 14, 55, pw - 28, Data.rgb(0x3D2E57))
	var controls = g.controls
	var capturing: int = int(controls.capturing_action)
	var action_count: int = Data.options_action_count()
	for i in range(action_count):
		var row: Rect2 = Data.options_row_rect(i)
		var rx: int = int(row.position.x)
		var ry: int = int(row.position.y)
		var rw: int = int(row.size.x)
		var rh: int = int(row.size.y)
		var selected: bool = int(g.menu_selection) == i and capturing < 0
		var hovered: bool = int(g.menu_hover) == i and capturing < 0
		var is_capturing: bool = capturing == i
		if selected or is_capturing:
			D.rect(ci, rx, ry, rw, rh - 1, Data.rgb(0x2E2046))
			D.h_line(ci, rx + 2, ry, rw - 4, Data.rgb(0x5A4378))
		elif hovered:
			D.rect(ci, rx, ry, rw, rh - 1, Data.rgb(0x241A38))
		var action_id: String = str(Data.CONTROL_ACTIONS[i]["id"])
		var label: String = str(Data.CONTROL_ACTIONS[i]["label"])
		var ty: int = ry + 2
		var label_color: Color = Data.rgb(0xFFF4D0) if (selected or is_capturing) else Data.rgb(0xFFD98A)
		PixelFont.draw(ci, label, rx + 12, ty, label_color, 1, PixelFont.ALIGN_LEFT, Data.rgb(0x0B0714))
		if is_capturing:
			var dots: String = "." if int(g.ui_time * 4.0) % 2 == 0 else ""
			PixelFont.draw(ci, "PRESS KEY OR BUTTON" + dots, 246, ty, Data.rgb(0xFFE08A), 1, PixelFont.ALIGN_LEFT, Data.rgb(0x0B0714))
		else:
			var key_color: Color = Data.rgb(0xFFE4B0) if selected else Data.rgb(0xE8E0F2)
			var pad_color: Color = Data.rgb(0xFFE4B0) if selected else Data.rgb(0xC8E8E4)
			PixelFont.draw(ci, controls.keys_text(action_id), 246, ty, key_color, 1, PixelFont.ALIGN_LEFT, Data.rgb(0x0B0714))
			PixelFont.draw(ci, controls.buttons_text(action_id), 384, ty, pad_color, 1, PixelFont.ALIGN_LEFT, Data.rgb(0x0B0714))
	D.h_line(ci, px + 14, 205, pw - 28, Data.rgb(0x3D2E57))
	if capturing >= 0:
		PixelFont.draw(ci, "PRESS A KEY OR BUTTON  -  ESC CANCELS", cx, 210, Data.rgb(0xFFE08A), 1, PixelFont.ALIGN_CENTER, Data.rgb(0x0B0714))
	else:
		PixelFont.draw(ci, "SELECT A CONTROL, THEN PRESS CONFIRM TO REBIND", cx, 210, Data.rgb(0x8C82A6), 1, PixelFont.ALIGN_CENTER)
	var reset_idx: int = Data.options_reset_index()
	var back_idx: int = Data.options_back_index()
	draw_menu_button(ci, Data.OPTIONS_RESET_RECT, "RESET DEFAULTS", int(g.menu_selection) == reset_idx, int(g.menu_hover) == reset_idx)
	draw_menu_button(ci, Data.OPTIONS_BACK_RECT, "BACK", int(g.menu_selection) == back_idx, int(g.menu_hover) == back_idx)


static func render_areas_menu(ci: CanvasItem, g) -> void:
	D.blend_rect(ci, 0, 0, Data.WIDTH, Data.HEIGHT, Data.rgb(0x05030A), 150)
	draw_menu_panel(ci, 90, 26, 300, 224)
	var cx: int = int(Data.WIDTH / 2.0)
	PixelFont.draw_outlined(ci, "AREAS", cx, 38, Data.rgb(0xFFE2A8), Data.rgb(0x1A0F26), Data.rgb(0x08050D), 3, PixelFont.ALIGN_CENTER, Data.rgb(0xFFF8E4))
	PixelFont.draw(ci, "SELECT AN AREA, THEN A LEVEL", cx, 67, Data.rgb(0xA99BC2), 1, PixelFont.ALIGN_CENTER)
	D.h_line(ci, 112, 78, 256, Data.rgb(0x3D2E57))

	var items: Array = Data.areas_menu_items(g.menu_area_expanded)
	for i in range(items.size()):
		var item: Dictionary = items[i]
		var item_type: String = str(item["type"])
		var selected: bool = int(g.menu_selection) == i
		var hovered: bool = int(g.menu_hover) == i
		var r: Rect2 = Data.areas_menu_rect(i, g.menu_area_expanded)

		if item_type == "level":
			# Indented level row (smaller, nested under an area).
			var label: String = "  " + str(item["label"])
			draw_menu_button(ci, r, label, selected, hovered)
		elif item_type == "area":
			var area_index: int = int(item["area"])
			var expanded: bool = int(g.menu_area_expanded) == area_index
			var prefix: String = "- " if expanded else "+ "
			draw_menu_button(ci, r, prefix + str(item["label"]), selected, hovered)
		else:
			draw_menu_button(ci, r, str(item["label"]), selected, hovered)

	PixelFont.draw(ci, "ESC - BACK", cx, 232, Data.rgb(0x8C82A6), 1, PixelFont.ALIGN_CENTER)

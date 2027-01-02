extends RefCounted
# Pixel art sprites for the knight, Ash Husk, Cinder Bat and Rune Sentinel.

const Data = preload("res://scripts/data.gd")
const D = preload("res://scripts/draw.gd")
const PixelCanvas = preload("res://scripts/pixel_canvas.gd")
const GS = preload("res://scripts/game_state.gd")
const Assets = preload("res://scripts/assets.gd")
const WornBladeTexture = Assets.WornBladeTexture
const EmberbrandTexture = Assets.EmberbrandTexture
const FistTexture = Assets.FistTexture
const PlainShieldTexture = Assets.PlainShieldTexture
const AegisCoreTexture = Assets.AegisCoreTexture


# MARK: Equipped weapon sprites

static func _weapon_sprite_def(weapon_kind: int) -> Dictionary:
	if weapon_kind == Data.WeaponKind.EMBERBRAND:
		# Emberbrand art: 16x20 sword inside the 100x100 icon, grip at (43, 49).
		return {
			"tex": EmberbrandTexture,
			"src": Rect2(39.0, 34.0, 16.0, 20.0),
			"pivot": Vector2(4.0, 15.0),
			"base_angle": atan2(-12.0, 9.0),
		}
	if weapon_kind == Data.WeaponKind.FIST:
		return {}
	# Worn Blade art: 11x11 sword inside the 100x100 icon, grip at (54, 26).
	return {
		"tex": WornBladeTexture,
		"src": Rect2(52.0, 18.0, 11.0, 11.0),
		"pivot": Vector2(2.0, 8.0),
		"base_angle": atan2(-8.0, 8.0),
	}


static func _draw_textured_quad(cv: PixelCanvas, tex: Texture2D, pts: PackedVector2Array, uvs: PackedVector2Array) -> void:
	var area: float = 0.0
	for i in range(pts.size()):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % pts.size()]
		area += a.x * b.y - b.x * a.y
	if area < 0.0:
		var rp := PackedVector2Array()
		var ru := PackedVector2Array()
		for i in range(pts.size() - 1, -1, -1):
			rp.append(pts[i])
			ru.append(uvs[i])
		pts = rp
		uvs = ru
	var col: Color = cv.flash_color if cv.flash else Color(1, 1, 1, 1)
	cv.ci.draw_polygon(pts, PackedColorArray([col, col, col, col]), uvs, tex)


static func _draw_weapon_back(cv: PixelCanvas, weapon_kind: int, grip_local: Vector2) -> void:
	var def: Dictionary = _weapon_sprite_def(weapon_kind)
	var tex: Texture2D = def["tex"]
	if tex == null:
		return
	var src: Rect2 = def["src"]
	var pivot: Vector2 = def["pivot"]
	var corners: Array = [
		Vector2(0.0, 0.0),
		Vector2(src.size.x, 0.0),
		Vector2(src.size.x, src.size.y),
		Vector2(0.0, src.size.y),
	]
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var sc: float = float(cv.scale)
	var fc: float = float(cv.facing)
	var tw: float = float(tex.get_width())
	var th: float = float(tex.get_height())
	for corner in corners:
		var rel: Vector2 = corner - pivot
		var lx: float = grip_local.x - rel.x
		var ly: float = grip_local.y + rel.y
		pts.append(Vector2(float(cv.ox) + fc * lx * sc, float(cv.oy) + ly * sc))
		uvs.append(Vector2((src.position.x + corner.x) / tw, (src.position.y + corner.y) / th))
	_draw_textured_quad(cv, tex, pts, uvs)


static func _draw_weapon_rotated(cv: PixelCanvas, weapon_kind: int, grip_local: Vector2, target_angle: float) -> void:
	var def: Dictionary = _weapon_sprite_def(weapon_kind)
	var tex: Texture2D = def["tex"]
	if tex == null:
		return
	var src: Rect2 = def["src"]
	var pivot: Vector2 = def["pivot"]
	var delta: float = target_angle - float(def["base_angle"])
	var cs: float = cos(delta)
	var sn: float = sin(delta)
	var corners: Array = [
		Vector2(0.0, 0.0),
		Vector2(src.size.x, 0.0),
		Vector2(src.size.x, src.size.y),
		Vector2(0.0, src.size.y),
	]
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var sc: float = float(cv.scale)
	var fc: float = float(cv.facing)
	var tw: float = float(tex.get_width())
	var th: float = float(tex.get_height())
	for corner in corners:
		var rel: Vector2 = corner - pivot
		var rx: float = rel.x * cs - rel.y * sn
		var ry: float = rel.x * sn + rel.y * cs
		var lx: float = grip_local.x + rx
		var ly: float = grip_local.y + ry
		pts.append(Vector2(float(cv.ox) + fc * lx * sc, float(cv.oy) + ly * sc))
		uvs.append(Vector2((src.position.x + corner.x) / tw, (src.position.y + corner.y) / th))
	_draw_textured_quad(cv, tex, pts, uvs)


static func _draw_fist_rotated(cv: PixelCanvas, grip_local: Vector2, target_angle: float) -> void:
	var tex: Texture2D = FistTexture
	if tex == null:
		return
	var src: Rect2 = Rect2(52.0, 32.0, 10.0, 15.0)
	var pivot: Vector2 = Vector2(5.0, 14.0)
	var cs: float = cos(target_angle)
	var sn: float = sin(target_angle)
	var corners: Array = [
		Vector2(0.0, 0.0),
		Vector2(src.size.x, 0.0),
		Vector2(src.size.x, src.size.y),
		Vector2(0.0, src.size.y),
	]
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var sc: float = float(cv.scale)
	var fc: float = float(cv.facing)
	var tw: float = float(tex.get_width())
	var th: float = float(tex.get_height())
	for corner in corners:
		var rel: Vector2 = corner - pivot
		var rx: float = rel.x * cs - rel.y * sn
		var ry: float = rel.x * sn + rel.y * cs
		var lx: float = grip_local.x + rx
		var ly: float = grip_local.y + ry
		pts.append(Vector2(float(cv.ox) + fc * lx * sc, float(cv.oy) + ly * sc))
		uvs.append(Vector2((src.position.x + corner.x) / tw, (src.position.y + corner.y) / th))
	_draw_textured_quad(cv, tex, pts, uvs)


# MARK: Shield & knight

static func _shield_sprite_def(upgraded: bool) -> Dictionary:
	if upgraded:
		# Aegis Core art: 13x12 shield inside the 100x100 icon.
		return {
			"tex": AegisCoreTexture,
			"src": Rect2(50.0, 46.0, 13.0, 12.0),
			"offset": Vector2(-3.0, -1.0),
		}
	# Plain Shield art: 11x13 shield inside the 100x100 icon.
	return {
		"tex": PlainShieldTexture,
		"src": Rect2(65.0, 28.0, 11.0, 13.0),
		"offset": Vector2(-2.0, -1.0),
	}


static func draw_shield_sprite(cv: PixelCanvas, x: int, y: int, upgraded: bool, bright: bool) -> void:
	var def: Dictionary = _shield_sprite_def(upgraded)
	var tex: Texture2D = def["tex"]
	if tex == null:
		return
	var src: Rect2 = def["src"]
	var offset: Vector2 = def["offset"]
	var left: float = float(x) + offset.x
	var top: float = float(y) + offset.y
	var right: float = left + src.size.x
	var bottom: float = top + src.size.y
	var corners: Array = [
		Vector2(left, top),
		Vector2(right, top),
		Vector2(right, bottom),
		Vector2(left, bottom),
	]
	var uv_corners: Array = [
		Vector2(0.0, 0.0),
		Vector2(1.0, 0.0),
		Vector2(1.0, 1.0),
		Vector2(0.0, 1.0),
	]
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var sc: float = float(cv.scale)
	var fc: float = float(cv.facing)
	var tw: float = float(tex.get_width())
	var th: float = float(tex.get_height())
	for i in range(4):
		var local: Vector2 = corners[i]
		var uv: Vector2 = uv_corners[i]
		pts.append(Vector2(float(cv.ox) + fc * local.x * sc, float(cv.oy) + local.y * sc))
		uvs.append(Vector2((src.position.x + uv.x * src.size.x) / tw, (src.position.y + uv.y * src.size.y) / th))
	_draw_textured_quad(cv, tex, pts, uvs)


static func draw_knight_cape(cv: PixelCanvas, pose: int, anim_time: float, dy: int) -> void:
	var crimson_dark: Color = Data.rgb(0x6B2337)
	var crimson: Color = Data.rgb(0xB53A3C)
	var crimson_light: Color = Data.rgb(0xE0604A)
	var w: float = sin(anim_time * 7.0)
	var w1: int = roundi(w)
	var w2: int = roundi(sin(anim_time * 9.0 + 1.2))
	if pose == GS.PlayerPose.RUN:
		cv.rect(-6, -18 + dy, 4, 9, crimson_dark)
		cv.rect(-8, -17 + dy, 3, 8, crimson)
		cv.rect(-11 - w1, -15 + dy, 4, 5, crimson_dark)
		cv.rect(-10 - w1, -10 + dy, 4, 3, crimson)
		cv.rect(-9 - w1, -7 + dy, 3, 2, crimson_dark)
		cv.rect(-7, -18 + dy, 1, 6, crimson_light)
		cv.px(-12 - w1, -14 + dy, crimson_light)
	elif pose == GS.PlayerPose.JUMP or pose == GS.PlayerPose.FALL:
		cv.rect(-6, -19 + dy, 4, 9, crimson_dark)
		cv.rect(-9, -21 + dy, 4, 7, crimson)
		cv.rect(-12 + w1, -20 + dy, 3, 5, crimson_dark)
		cv.rect(-10, -15 + dy, 4, 4, crimson)
		cv.rect(-8, -22 + dy, 2, 2, crimson_light)
		cv.px(-11 + w1, -18 + dy, crimson_light)
	elif pose == GS.PlayerPose.ATTACK:
		cv.rect(-6, -18 + dy, 4, 9, crimson_dark)
		cv.rect(-9, -17 + dy, 3, 7, crimson)
		cv.rect(-11 - w1, -15 + dy, 3, 4, crimson_dark)
		cv.rect(-7, -19 + dy, 2, 5, crimson_light)
		cv.px(-10 - w1, -11 + dy, crimson)
	else:
		cv.rect(-6, -18 + dy, 4, 10, crimson_dark)
		cv.rect(-8, -16 + dy, 3, 8, crimson)
		cv.rect(-9 - (0 if w2 > 0 else 1), -10 + dy, 3, 3, crimson_dark)
		cv.rect(-8, -7 + dy, 2, 2, crimson)
		cv.rect(-6, -19 + dy, 2, 5, crimson_light)
		cv.px(-8 + w1, -8 + dy, crimson_light)


static func draw_knight_torso_head(cv: PixelCanvas, dx: int, dy: int, pose: int, anim_time: float) -> void:
	var outline: Color = Data.rgb(0x0D0A16)
	var steel_dark: Color = Data.rgb(0x4E5A73)
	var steel: Color = Data.rgb(0x93A4BC)
	var steel_light: Color = Data.rgb(0xE4EEF3)
	var gold: Color = Data.rgb(0xE5A93C)
	var gold_light: Color = Data.rgb(0xFFE08A)
	var crimson: Color = Data.rgb(0xB53A3C)
	var crimson_dark: Color = Data.rgb(0x6B2337)
	var crimson_light: Color = Data.rgb(0xE0604A)
	var leather: Color = Data.rgb(0x3B2B36)
	var visor: Color = Data.rgb(0xFFD26A)
	var visor_hot: Color = Data.rgb(0xFFF3C4)
	cv.rect(-5 + dx, -16 + dy, 10, 10, outline)
	cv.rect(-4 + dx, -15 + dy, 8, 8, steel_dark)
	cv.rect(-4 + dx, -15 + dy, 8, 4, steel)
	cv.rect(-3 + dx, -15 + dy, 4, 2, steel_light)
	cv.rect(2 + dx, -13 + dy, 2, 2, steel_dark)
	cv.rect(-1 + dx, -11 + dy, 4, 5, crimson_dark)
	cv.rect(0 + dx, -11 + dy, 2, 4, crimson)
	cv.px(1 + dx, -8 + dy, gold)
	cv.rect(-5 + dx, -8 + dy, 10, 2, leather)
	cv.rect(0 + dx, -8 + dy, 2, 2, gold)
	cv.px(0 + dx, -8 + dy, gold_light)
	cv.rect(-4 + dx, -6 + dy, 3, 2, steel_dark)
	cv.rect(1 + dx, -6 + dy, 3, 2, steel_dark)
	cv.rect(3 + dx, -17 + dy, 5, 5, outline)
	cv.rect(3 + dx, -16 + dy, 4, 3, steel)
	cv.rect(3 + dx, -16 + dy, 3, 1, steel_light)
	cv.px(6 + dx, -13 + dy, gold)
	cv.rect(-4 + dx, -24 + dy, 9, 8, outline)
	cv.rect(-3 + dx, -23 + dy, 7, 6, steel)
	cv.rect(-2 + dx, -23 + dy, 4, 1, steel_light)
	cv.rect(-3 + dx, -22 + dy, 1, 3, steel_light)
	cv.rect(-3 + dx, -19 + dy, 3, 2, steel_dark)
	cv.rect(4 + dx, -20 + dy, 1, 3, steel)
	cv.rect(0 + dx, -21 + dy, 5, 2, outline)
	cv.rect(1 + dx, -21 + dy, 3, 1, visor)
	if pose == GS.PlayerPose.ATTACK or pose == GS.PlayerPose.BLOCK:
		cv.px(1 + dx, -21 + dy, visor_hot)
	var wave: int = roundi(sin(anim_time * 7.0) * 1.0)
	cv.rect(-1 + dx, -26 + dy, 5, 2, crimson)
	cv.rect(0 + dx, -26 + dy, 3, 1, crimson_light)
	cv.rect(-3 + dx, -25 + dy, 3, 2, crimson_dark)
	cv.px(-3 + dx - (1 if wave > 0 else 0), -24 + dy, crimson)


static func draw_knight_shield_arm(cv: PixelCanvas, x: int, y: int, dx: int, dy: int, upgraded: bool, has_shield: bool = true) -> void:
	var steel: Color = Data.rgb(0x93A4BC)
	var steel_dark: Color = Data.rgb(0x4E5A73)
	cv.rect(3 + dx, -14 + dy, 3, 3, steel)
	cv.px(5 + dx, -12 + dy, steel_dark)
	if not has_shield:
		# Bare gauntlet when no shield is equipped.
		cv.rect(5 + dx, -11 + dy, 2, 3, Data.rgb(0x3B2B36))
		cv.px(5 + dx, -11 + dy, Data.rgb(0x6B4A46))
		return
	draw_shield_sprite(cv, x + dx, y + dy, upgraded, false)


static func draw_knight_attack_pose(cv: PixelCanvas, dx: int, dy: int, elapsed: float, weapon_kind: int, shield_upgraded: bool, duration: float = Data.ATTACK_BASE_DURATION, has_shield: bool = true, weapon_range_px: float = -1.0) -> void:
	var outline: Color = Data.rgb(0x0D0A16)
	var steel: Color = Data.rgb(0x93A4BC)
	var steel_light: Color = Data.rgb(0xE4EEF3)
	if has_shield:
		draw_shield_sprite(cv, -1 + dx, -9 + dy, shield_upgraded, false)
	var time_scale: float = duration / Data.ATTACK_BASE_DURATION
	if weapon_kind == Data.WeaponKind.FIST:
		# Forward poke: extend the arm and fist straight ahead, then pull back.
		var d: float = clampf(elapsed / maxf(0.001, duration), 0.0, 1.0)
		var extend: float
		if d < 0.25:
			extend = d / 0.25
		elif d < 0.62:
			extend = 1.0
		else:
			extend = 1.0 - (d - 0.62) / 0.38
		extend = clampf(extend, 0.0, 1.0)
		var arm_y: int = -14 + dy
		var base_range: float = Data.weapon_range_px(Data.WeaponKind.FIST)
		var extended: bool = weapon_range_px > base_range + 0.5
		if extended:
			# Strawlmet's Gum stretches the arm so the fist reaches the full
			# effective hitbox distance (rotated fist extends 14px past the wrist).
			var far_front: int = roundi(weapon_range_px) + 2
			var wrist_target: int = maxi(4 + dx + 7, far_front - 14)
			var wrist_x_ext: int = 4 + dx + roundi(extend * float(wrist_target - (4 + dx)))
			cv.thick_line(4 + dx, arm_y, wrist_x_ext, arm_y, 4, outline)
			cv.thick_line(4 + dx, arm_y, wrist_x_ext, arm_y, 2, steel)
			cv.h_line(4 + dx, arm_y - 1, maxi(0, wrist_x_ext - (4 + dx)), steel_light)
			var band_x: int = 12 + dx
			while band_x < wrist_x_ext:
				cv.rect(band_x, arm_y - 1, 1, 2, steel_light)
				band_x += 14
			_draw_fist_rotated(cv, Vector2(float(wrist_x_ext), float(arm_y)), PI * 0.5)
		else:
			var wrist_x: int = 4 + dx + roundi(extend * 7.0)
			_draw_fist_rotated(cv, Vector2(float(wrist_x), float(arm_y)), PI * 0.5)
		return
	var reach_phase: float = clampf(elapsed / maxf(0.001, 0.20 * time_scale), 0.0, 1.0)
	var arm_y: int = -14 + dy + roundi((1.0 - reach_phase) * 2.0)
	cv.thick_line(4 + dx, arm_y, 8 + dx, arm_y - 1, 3, outline)
	cv.thick_line(4 + dx, arm_y, 8 + dx, arm_y - 1, 1, steel_light)
	cv.rect(7 + dx, arm_y - 3, 2, 2, steel)
	var swing_angle: float = deg_to_rad(lerpf(-65.0, 30.0, reach_phase))
	_draw_weapon_rotated(cv, weapon_kind, Vector2(8.0 + float(dx), float(arm_y - 1)), swing_angle)


static func draw_player_roll(ci: CanvasItem, sx: int, sy: int, facing: int, progress: float) -> void:
	var O: Color = Data.rgb(0x0D0A16)
	var steel_dark: Color = Data.rgb(0x4E5A73)
	var steel: Color = Data.rgb(0x93A4BC)
	var steel_light: Color = Data.rgb(0xE4EEF3)
	var steel_white: Color = Data.rgb(0xFFFFFF)
	var gold: Color = Data.rgb(0xE5A93C)
	var crimson: Color = Data.rgb(0xB53A3C)
	var crimson_dark: Color = Data.rgb(0x6B2337)
	var visor: Color = Data.rgb(0xFFD26A)
	var back: float = -float(facing)
	D.blend_circle(ci, sx + int(back * 9.0), sy - 8, 7, crimson_dark, 55)
	D.blend_circle(ci, sx + int(back * 16.0), sy - 8, 5, steel_dark, 40)
	var cx: int = sx + facing * 1
	var cy: int = sy - 8 - roundi(sin(progress * PI) * 1.2)
	D.circle(ci, cx, cy, 8, O)
	var spin: float = progress * float(PI) * 2.0 * 1.6 * (1.0 if facing > 0 else -1.0)
	for dy in range(-7, 8):
		for dx in range(-7, 8):
			var rr: int = dx * dx + dy * dy
			if rr > 48:
				continue
			var ang: float = atan2(float(dy), float(dx)) - spin
			var sector: float = fmod(ang / (2.0 * PI), 1.0)
			if sector < 0.0:
				sector += 1.0
			var c: Color
			if rr > 36:
				c = steel_dark
			elif sector < 0.28:
				c = steel
			elif sector < 0.38:
				c = gold
			elif sector < 0.68:
				c = crimson
			elif sector < 0.82:
				c = crimson_dark
			else:
				c = steel_light
			if sector > 0.84 or sector < 0.06:
				if absi(dy) <= 1 and rr < 40:
					c = visor
			if dx <= -3 and dy <= -3 and rr > 20 and rr < 46:
				c = steel
			if dx == -4 and dy == -4:
				c = steel_white
			ci.draw_rect(Rect2(cx + dx, cy + dy, 1, 1), c)
	var t: float = progress * 6.0
	for k in range(3):
		var gx: int = sx - facing * (12 + int(t * 2.0) % 20) - k * 4
		var gy: int = cy - 5 + k * 5 + roundi(sin(t + float(k)) * 2.0)
		D.blend_px(ci, gx, gy, Data.rgb(0x8E86B5) if k % 2 == 0 else Data.rgb(0xE0604A), 150)


static func draw_shield_ward(ci: CanvasItem, sx: int, sy: int, facing: int, time: float, upgraded: bool) -> void:
	var cx: int = sx + facing * 3
	var cy: int = sy - 11
	var f: float = float(facing)
	var pulse: int = roundi(sin(time * 9.0) * 0.9)
	var radii: Array = [17 + pulse, 20 + pulse, 23] if upgraded else [16 + pulse, 19]
	if upgraded:
		D.glow(ci, cx + facing * 8, cy, 22, Data.rgb(0x7CFFF0), 22)
	for ri in range(radii.size()):
		var r: int = radii[ri]
		var is_outer: bool = ri == radii.size() - 1
		var color: Color
		if upgraded:
			color = Data.rgb(0xFFD36A) if is_outer else (Data.rgb(0x8DF4FF) if ri == 1 else Data.rgb(0xE9FFFC))
		else:
			color = Data.rgb(0x7F9DC4) if is_outer else Data.rgb(0xDDEAFA)
		var base_alpha: float = (0.72 if is_outer else 0.92) if upgraded else (0.6 if is_outer else 0.85)
		var deg := -80.0
		while deg <= 80.0:
			var rad: float = deg * PI / 180.0
			var px: int = cx + roundi(cos(rad) * float(r) * f)
			var py: int = cy + roundi(sin(rad) * float(r) * 0.92)
			var skip: bool = is_outer and (int(absf(deg) + 10.0) % 26) < 3
			if not skip:
				D.blend_px(ci, px, py, color, clampi(int(base_alpha * 255.0), 0, 255))
			deg += 2.2
	var seeds: Array = [[-38.0, 0.0], [8.0, 2.1], [46.0, 4.2]]
	for sd in seeds:
		var deg2: float = sd[0] + sin(time * 2.6 + sd[1]) * 7.0
		var rad2: float = deg2 * PI / 180.0
		var r2: float = float(20 if upgraded else 17) + sin(time * 5.0 + sd[1]) * 1.5
		var px2: int = cx + roundi(cos(rad2) * r2 * f)
		var py2: int = cy + roundi(sin(rad2) * r2 * 0.92)
		D.px(ci, px2, py2, Data.rgb(0xFFFFFF) if upgraded else Data.rgb(0xEAF6FF))
		if upgraded:
			D.blend_px(ci, px2 + 1, py2, Data.rgb(0xFFE08A), 200)
			D.blend_px(ci, px2 - 1, py2, Data.rgb(0x8DF4FF), 180)


static func draw_player_slash(ci: CanvasItem, sx: int, sy: int, facing: int, elapsed: float, duration: float, upgraded: bool) -> void:
	var time_scale: float = duration / Data.ATTACK_BASE_DURATION
	var active_end: float = 0.19 * time_scale
	var sweep_start: float = 0.02 * time_scale
	var sweep_span: float = 0.17 * time_scale
	if not (elapsed >= sweep_start and elapsed <= duration):
		return
	var p: float = clampf((elapsed - sweep_start) / sweep_span, 0.0, 1.0)
	var fade: float = 1.0 if elapsed <= active_end else maxf(0.0, 1.0 - (elapsed - active_end) / (duration - active_end))
	if fade <= 0.02:
		return
	var pivot_x: float = float(sx + facing * 2)
	var pivot_y: float = float(sy - 12)
	var f: float = float(facing)
	var a0 := -112.0
	var total := 172.0
	var a_now: float = a0 + total * p
	var r_outer: float = 29.0 if upgraded else 25.0
	var edge: Color = Data.rgb(0xFF7A2A) if upgraded else Data.rgb(0x63B4EA)
	var main_c: Color = Data.rgb(0xFFC24D) if upgraded else Data.rgb(0xDFF5FF)
	var core: Color = Data.rgb(0xFFF8DC) if upgraded else Data.rgb(0xFFFFFF)
	if upgraded:
		var deg := a0
		while deg <= a_now:
			var rad: float = deg * PI / 180.0
			var rr := r_outer + 1.0
			while rr <= r_outer + 4.0:
				var px: int = roundi(pivot_x + cos(rad) * rr * f)
				var py: int = roundi(pivot_y + sin(rad) * rr)
				D.blend_px(ci, px, py, Data.rgb(0xFF7A2A), int(60.0 * fade))
				rr += 1.0
			deg += 4.0
	var deg2 := a0
	while deg2 <= a_now + 0.01:
		var rad2: float = deg2 * PI / 180.0
		var u: float = (deg2 - a0) / total
		var envelope: float = sin(clampf(u, 0.02, 0.98) * PI)
		var thickness: float = 1.5 + 3.2 * envelope
		var tail_fade: float = minf(1.0, 0.45 + u * 2.2)
		var alpha: float = fade * tail_fade
		var r0: float = r_outer - thickness - 1.0
		var r1: float = r_outer + 1.0
		var rr2: float = r0
		while rr2 <= r1:
			var px2: int = roundi(pivot_x + cos(rad2) * rr2 * f)
			var py2: int = roundi(pivot_y + sin(rad2) * rr2)
			var c: Color
			if rr2 >= r_outer - 1.0:
				c = edge
			elif rr2 >= r_outer - thickness + 1.3:
				c = main_c
			else:
				c = core
			var a: float = alpha * 0.75 if rr2 >= r_outer - 1.0 else alpha
			D.blend_px(ci, px2, py2, c, clampi(int(a * 255.0), 0, 255))
			rr2 += 0.8
		deg2 += 2.2
	if elapsed <= active_end:
		var rad3: float = a_now * PI / 180.0
		var px3: int = roundi(pivot_x + cos(rad3) * r_outer * f)
		var py3: int = roundi(pivot_y + sin(rad3) * r_outer)
		D.px(ci, px3, py3, Data.rgb(0xFFFFFF))


static func draw_player_poke(ci: CanvasItem, sx: int, sy: int, facing: int, elapsed: float, duration: float, weapon_range_px: float = -1.0) -> void:
	var time_scale: float = duration / Data.ATTACK_BASE_DURATION
	var active_end: float = 0.19 * time_scale
	if elapsed > duration:
		return
	var d: float = clampf(elapsed / maxf(0.001, duration), 0.0, 1.0)
	if d < 0.12 or d > 0.78:
		return
	var fade: float = 1.0 - clampf((d - 0.55) / 0.23, 0.0, 1.0)
	var base_range: float = Data.weapon_range_px(Data.WeaponKind.FIST)
	var extended: bool = weapon_range_px > base_range + 0.5
	var y: int = sy - 14
	var tip_x: int
	var line1_x: int
	var line2_x: int
	if extended:
		# Long stretch trail follows the full Gum hitbox reach.
		tip_x = sx + facing * (roundi(weapon_range_px) + 2)
		var start_x: int = sx + facing * 8
		var trail_x: int = mini(start_x, tip_x)
		var trail_w: int = maxi(1, absi(tip_x - start_x))
		D.blend_h_line(ci, trail_x, y - 5, trail_w, Data.rgb(0xE4EEF3), int(105.0 * fade))
		D.blend_h_line(ci, trail_x, y + 5, trail_w, Data.rgb(0x93A4BC), int(85.0 * fade))
		line1_x = tip_x - 12 if facing > 0 else tip_x - 8
		line2_x = tip_x - 18 if facing > 0 else tip_x - 8
		D.blend_h_line(ci, line1_x, y - 7, 12, Data.rgb(0xFFF3D0), int(180.0 * fade))
		D.blend_h_line(ci, line2_x, y + 7, 10, Data.rgb(0xE2C29C), int(150.0 * fade))
	else:
		tip_x = sx + facing * 25
		line1_x = tip_x - 30 if facing > 0 else tip_x + 30 - 9
		line2_x = tip_x - 24 if facing > 0 else tip_x + 24 - 7
		D.blend_h_line(ci, line1_x, y - 5, 9, Data.rgb(0xE4EEF3), int(160.0 * fade))
		D.blend_h_line(ci, line2_x, y + 5, 7, Data.rgb(0x93A4BC), int(130.0 * fade))
	if elapsed >= Data.ATTACK_HIT_START * time_scale and elapsed <= active_end:
		D.px(ci, tip_x, y, Data.rgb(0xFFFFFF))
		D.px(ci, tip_x + facing, y - 5, Data.rgb(0xFFF3D0))
		D.px(ci, tip_x + facing, y + 5, Data.rgb(0xFFF3D0))
		if extended:
			D.px(ci, tip_x + facing * 2, y, Data.rgb(0xFFF3D0))
			D.px(ci, tip_x, y - 5, Data.rgb(0xFFF3D0))
			D.px(ci, tip_x, y + 5, Data.rgb(0xFFF3D0))
			D.px(ci, tip_x + facing, y - 1, Data.rgb(0xFFC20E))
			D.px(ci, tip_x + facing, y + 1, Data.rgb(0xFFC20E))


static func draw_player_sprite(ci: CanvasItem, sx: int, sy: int, facing: int, pose: int, anim_time: float, attack_elapsed: float, sword_upgraded: bool, shield_upgraded: bool, vy: float, i_frames: float, dodge_progress: float = 0.0, draw_shadow: bool = true, scale: int = 1, attack_duration: float = Data.ATTACK_BASE_DURATION, has_shield: bool = true, fist_equipped: bool = false, weapon_range_px: float = -1.0) -> void:
	if i_frames > 0.12 and pose != GS.PlayerPose.BLOCK and pose != GS.PlayerPose.DODGE and int(i_frames * 18.0) % 2 == 0:
		return
	if draw_shadow and pose != GS.PlayerPose.JUMP and pose != GS.PlayerPose.FALL:
		D.world_shadow(ci, sx, sy, 16, 92)
	var cv := PixelCanvas.new(ci, sx, sy, facing, false, scale)
	if pose == GS.PlayerPose.DODGE:
		draw_player_roll(ci, sx, sy, facing, dodge_progress)
		return
	var steel_dark: Color = Data.rgb(0x4E5A73)
	var steel: Color = Data.rgb(0x93A4BC)
	var steel_light: Color = Data.rgb(0xE4EEF3)
	var leather: Color = Data.rgb(0x3B2B36)
	var leather_light: Color = Data.rgb(0x6B4A46)
	var outline: Color = Data.rgb(0x0D0A16)
	var phase: float = anim_time * 13.0
	var body_dy := 0
	var body_dx := 0
	if pose == GS.PlayerPose.RUN:
		body_dy = -roundi(absf(sin(phase)) * 1.1)
	elif pose == GS.PlayerPose.ATTACK:
		body_dx = 1
	elif pose == GS.PlayerPose.BLOCK:
		body_dy = 1
	elif pose == GS.PlayerPose.HURT:
		body_dx = -1
		body_dy = 1

	draw_knight_cape(cv, pose, anim_time, body_dy)
	var weapon_kind: int = Data.WeaponKind.FIST if fist_equipped else (Data.WeaponKind.EMBERBRAND if sword_upgraded else Data.WeaponKind.WORN_BLADE)

	if pose != GS.PlayerPose.ATTACK and weapon_kind != Data.WeaponKind.FIST:
		_draw_weapon_back(cv, weapon_kind, Vector2(-5.0, -14.0 + float(body_dy)))

	if pose == GS.PlayerPose.RUN:
		var shift: int = roundi(sin(phase) * 3.0)
		var back_x: int = -4 - shift
		var front_x: int = 1 + shift
		var back_lift: int = maxi(0, -shift)
		var front_lift: int = maxi(0, shift)
		cv.rect(back_x, -8, 4, 4, steel_dark)
		cv.rect(back_x - 1, -4 - back_lift, 5, 3, leather)
		cv.rect(back_x - 1, -4 - back_lift, 5, 1, leather_light)
		cv.rect(front_x, -8, 4, 4, steel)
		cv.rect(front_x, -7, 1, 2, steel_light)
		cv.rect(front_x, -4 - front_lift, 5, 3, leather_light)
		cv.rect(front_x, -4 - front_lift, 5, 1, Data.rgb(0x9A7164))
	elif pose == GS.PlayerPose.JUMP:
		cv.rect(-5, -9, 4, 4, steel_dark)
		cv.rect(-6, -6, 5, 3, leather)
		cv.rect(1, -10, 4, 4, steel)
		cv.rect(1, -7, 5, 3, leather_light)
		cv.rect(1, -7, 5, 1, Data.rgb(0x9A7164))
	elif pose == GS.PlayerPose.FALL:
		cv.rect(-4, -8, 4, 5, steel_dark)
		cv.rect(-5, -4, 5, 3, leather)
		cv.rect(2, -8, 4, 5, steel)
		cv.rect(2, -4, 5, 3, leather_light)
	elif pose == GS.PlayerPose.ATTACK:
		cv.rect(-6, -8, 4, 4, steel_dark)
		cv.rect(-7, -4, 5, 3, leather)
		cv.rect(-7, -4, 5, 1, leather_light)
		cv.rect(2, -8, 4, 4, steel)
		cv.rect(2, -7, 1, 2, steel_light)
		cv.rect(2, -4, 6, 3, leather_light)
		cv.rect(2, -4, 6, 1, Data.rgb(0x9A7164))
	elif pose == GS.PlayerPose.BLOCK:
		cv.rect(-6, -8, 4, 4, steel_dark)
		cv.rect(-7, -4, 5, 3, leather)
		cv.rect(2, -8, 4, 4, steel)
		cv.rect(2, -4, 6, 3, leather_light)
		cv.rect(2, -4, 6, 1, Data.rgb(0x9A7164))
	elif pose == GS.PlayerPose.HURT:
		cv.rect(-5, -8, 4, 4, steel_dark)
		cv.rect(-6, -4, 5, 3, leather)
		cv.rect(0, -8, 4, 4, steel)
		cv.rect(0, -4, 5, 3, leather_light)
	else:
		cv.rect(-4, -8, 4, 4, steel_dark)
		cv.rect(-5, -4, 5, 3, leather)
		cv.rect(-5, -4, 5, 1, leather_light)
		cv.rect(1, -8, 4, 4, steel)
		cv.rect(1, -7, 1, 2, steel_light)
		cv.rect(1, -4, 5, 3, leather_light)
		cv.rect(1, -4, 5, 1, Data.rgb(0x9A7164))

	draw_knight_torso_head(cv, body_dx, body_dy, pose, anim_time)

	if pose == GS.PlayerPose.ATTACK:
		draw_knight_attack_pose(cv, body_dx, body_dy, attack_elapsed, weapon_kind, shield_upgraded, attack_duration, has_shield, weapon_range_px)
		if weapon_kind == Data.WeaponKind.FIST:
			draw_player_poke(ci, sx, sy, facing, attack_elapsed, attack_duration, weapon_range_px)
		else:
			draw_player_slash(ci, sx, sy, facing, attack_elapsed, attack_duration, weapon_kind == Data.WeaponKind.EMBERBRAND)
	elif pose == GS.PlayerPose.BLOCK and has_shield:
		cv.rect(3, -14, 4, 3, steel)
		cv.px(5, -12, steel_light)
		cv.rect(6, -10, 2, 2, leather)
		draw_shield_sprite(cv, 7, -16, shield_upgraded, true)
		if shield_upgraded:
			# The glowing ward effect belongs to the Aegis Core only.
			draw_shield_ward(ci, sx, sy, facing, float(sx) * 0.01 + anim_time, true)
	elif pose == GS.PlayerPose.HURT:
		if has_shield:
			draw_shield_sprite(cv, 1, -11, shield_upgraded, false)
	else:
		var shield_y := -15
		if pose == GS.PlayerPose.JUMP:
			shield_y = -17
		elif pose == GS.PlayerPose.FALL:
			shield_y = -15
		draw_knight_shield_arm(cv, 5, shield_y + body_dy, body_dx, body_dy, shield_upgraded, has_shield)


# MARK: Enemies

static func draw_husk(ci: CanvasItem, e, sx: int, sy: int, time: float) -> void:
	if e.state == GS.EnemyState.DEAD:
		return
	var outline: Color = Data.rgb(0x120D1A)
	var cloak_dark: Color = Data.rgb(0x2A2338)
	var cloak: Color = Data.rgb(0x463A57)
	var cloak_light: Color = Data.rgb(0x655374)
	var bone: Color = Data.rgb(0xD9CCB3)
	var bone_light: Color = Data.rgb(0xF1E7D0)
	var bone_shade: Color = Data.rgb(0x9B8C79)
	var eye: Color = Data.rgb(0xFF8A3C)
	var eye_hot: Color = Data.rgb(0xFFE08A)
	var claw: Color = Data.rgb(0xCFC0A7)
	var claw_light: Color = Data.rgb(0xF2E8D2)
	var brass: Color = Data.rgb(0x9C7A45)
	var t: float = e.anim_time
	var winding: bool = e.state == GS.EnemyState.WINDUP
	var lunging: bool = e.state == GS.EnemyState.LUNGE
	var recoiling: bool = e.state == GS.EnemyState.RECOVER
	var hurting: bool = e.state == GS.EnemyState.HURT
	var walking: bool = e.state == GS.EnemyState.PATROL or e.state == GS.EnemyState.CHASE or e.state == GS.EnemyState.RECOVER
	D.world_shadow(ci, sx, sy, 16, 92)
	var cv := PixelCanvas.new(ci, sx, sy, e.facing, e.flash > 0.0)
	var jitter: int = roundi(sin(t * 58.0)) if winding else 0
	var bob: int = -roundi(absf(sin(t * 8.5)) * 1.0) if walking else 0
	var body_dx: int = 2 if lunging else (-2 if hurting else (-2 if winding else (-1 if recoiling else 0)))
	var body_dy: int = (2 if winding else 0) + (1 if recoiling else 0) + bob
	cv.rect(-7 + body_dx, -13 + body_dy, 4, 8, cloak_dark)
	cv.rect(-9 + body_dx - (2 if lunging else 0), -10 + body_dy, 3, 4, cloak_dark)
	cv.px(-8 + body_dx - (2 if lunging else 0), -11 + body_dy, cloak)
	if winding:
		cv.thick_line(-4 + body_dx, -15 + body_dy, -8 + body_dx, -21 + body_dy, 3, outline)
		cv.thick_line(-4 + body_dx, -15 + body_dy, -8 + body_dx, -21 + body_dy, 1, cloak)
		cv.px(-9 + body_dx, -23 + body_dy, claw)
		cv.px(-8 + body_dx, -24 + body_dy, claw_light)
		cv.px(-10 + body_dx, -21 + body_dy, claw)
	elif lunging:
		cv.thick_line(-4 + body_dx, -14 + body_dy, -10 + body_dx, -12 + body_dy, 3, outline)
		cv.thick_line(-4 + body_dx, -14 + body_dy, -10 + body_dx, -12 + body_dy, 1, cloak)
		cv.px(-11 + body_dx, -13 + body_dy, claw)
		cv.px(-11 + body_dx, -11 + body_dy, claw)
	else:
		cv.thick_line(-4 + body_dx, -15 + body_dy, -8 + body_dx, -9 + body_dy, 3, outline)
		cv.thick_line(-4 + body_dx, -15 + body_dy, -8 + body_dx, -9 + body_dy, 1, cloak_dark)
		cv.px(-9 + body_dx, -8 + body_dy, claw)
		cv.px(-9 + body_dx, -6 + body_dy, claw)
		cv.px(-7 + body_dx, -7 + body_dy, claw_light)
	var stride: int = roundi(sin(t * 8.5) * 1.4) if (walking and not recoiling) else 0
	cv.rect(-6 - stride + body_dx, -7, 4, 4, cloak_dark)
	cv.rect(-7 - stride + body_dx, -4, 5, 3, outline)
	cv.rect(-7 - stride + body_dx, -4, 4, 1, cloak)
	cv.rect(1 + stride + body_dx, -7, 4, 4, cloak)
	cv.rect(1 + stride + body_dx, -4, 6, 3, outline)
	cv.rect(2 + stride + body_dx, -4, 4, 1, cloak_light)
	cv.rect(-7 + body_dx, -18 + body_dy, 13, 12, outline)
	cv.rect(-6 + body_dx, -17 + body_dy, 11, 9, cloak)
	cv.rect(-5 + body_dx, -17 + body_dy, 6, 2, cloak_light)
	cv.rect(-6 + body_dx, -12 + body_dy, 3, 5, cloak_dark)
	cv.rect(-2 + body_dx, -12 + body_dy, 3, 6, cloak_dark)
	cv.rect(2 + body_dx, -12 + body_dy, 3, 4, cloak_dark)
	cv.rect(-7 + body_dx, -7 + body_dy, 2, 3, cloak_dark)
	cv.rect(-1 + body_dx, -6 + body_dy, 2, 3, cloak)
	cv.rect(3 + body_dx, -7 + body_dy, 2, 2, cloak_dark)
	cv.px(-4 + body_dx, -13 + body_dy, brass)
	cv.px(-2 + body_dx, -11 + body_dy, brass)
	cv.px(1 + body_dx, -14 + body_dy, cloak_light)
	cv.px(3 + body_dx, -10 + body_dy, cloak_light)
	cv.rect(-4 + body_dx + jitter, -24 + body_dy, 9, 8, outline)
	cv.rect(-5 + body_dx + jitter, -23 + body_dy, 2, 5, cloak_dark)
	cv.rect(-3 + body_dx + jitter, -23 + body_dy, 7, 6, bone)
	cv.rect(-2 + body_dx + jitter, -23 + body_dy, 4, 1, bone_light)
	cv.rect(-3 + body_dx + jitter, -19 + body_dy, 3, 2, bone_shade)
	cv.rect(-2 + body_dx + jitter, -21 + body_dy, 3, 2, outline)
	cv.rect(1 + body_dx + jitter, -21 + body_dy, 3, 2, outline)
	if winding:
		cv.rect(-1 + body_dx + jitter, -21 + body_dy, 2, 2, eye)
		cv.rect(2 + body_dx + jitter, -21 + body_dy, 2, 2, eye)
		cv.px(-1 + body_dx + jitter, -21 + body_dy, eye_hot)
		cv.px(2 + body_dx + jitter, -21 + body_dy, eye_hot)
		cv.rect(-1 + body_dx + jitter, -18 + body_dy, 4, 1, outline)
	else:
		cv.rect(-1 + body_dx + jitter, -20 + body_dy, 1, 1, eye)
		cv.rect(2 + body_dx + jitter, -20 + body_dy, 1, 1, eye)
		if lunging or hurting:
			cv.px(-1 + body_dx + jitter, -21 + body_dy, eye_hot)
			cv.px(2 + body_dx + jitter, -21 + body_dy, eye_hot)
		cv.h_line(-2 + body_dx + jitter, -18 + body_dy, 5, bone_shade)
	cv.px(-2 + body_dx + jitter, -17 + body_dy, bone_light)
	cv.px(0 + body_dx + jitter, -17 + body_dy, bone_light)
	cv.px(2 + body_dx + jitter, -17 + body_dy, bone_light)
	cv.rect(-3 + body_dx, -25 + body_dy, 2, 1, cloak)
	cv.rect(0 + body_dx, -26 + body_dy, 2, 2, cloak_dark)
	cv.rect(2 + body_dx, -25 + body_dy, 2, 1, cloak)
	if winding:
		var hx: int = 6 + body_dx
		var hy: int = -21 + body_dy
		cv.thick_line(3 + body_dx, -15 + body_dy, hx, hy, 3, outline)
		cv.thick_line(3 + body_dx, -15 + body_dy, hx, hy, 1, cloak_light)
		cv.rect(hx, hy - 3, 1, 3, claw_light)
		cv.px(hx + 2, hy - 2, claw)
		cv.px(hx + 3, hy - 1, claw)
		cv.px(hx + 1, hy, claw)
		cv.px(hx + 2, hy + 1, claw_light)
	elif lunging:
		cv.thick_line(3 + body_dx, -14 + body_dy, 11 + body_dx, -13 + body_dy, 3, outline)
		cv.thick_line(3 + body_dx, -14 + body_dy, 11 + body_dx, -13 + body_dy, 1, cloak_light)
		cv.rect(12 + body_dx, -14 + body_dy, 3, 1, claw_light)
		cv.px(14 + body_dx, -12 + body_dy, claw)
		cv.px(13 + body_dx, -10 + body_dy, claw)
		cv.px(12 + body_dx, -11 + body_dy, claw_light)
	elif recoiling or hurting:
		cv.thick_line(3 + body_dx, -14 + body_dy, 6 + body_dx, -9 + body_dy, 3, outline)
		cv.thick_line(3 + body_dx, -14 + body_dy, 6 + body_dx, -9 + body_dy, 1, cloak)
		cv.px(7 + body_dx, -7 + body_dy, claw)
		cv.px(6 + body_dx, -6 + body_dy, claw)
	else:
		var swing: int = roundi(sin(t * 8.5) * 1.2)
		var hx2: int = 7 + body_dx
		var hy2: int = -10 + body_dy + (-1 if swing > 0 else 0)
		cv.thick_line(3 + body_dx, -15 + body_dy, hx2, hy2, 3, outline)
		cv.thick_line(3 + body_dx, -15 + body_dy, hx2, hy2, 1, cloak_light)
		cv.px(hx2 + 1, hy2, claw)
		cv.px(hx2 + 1, hy2 + 2, claw_light)
		cv.px(hx2, hy2 + 3, claw)
		cv.px(hx2 + 2, hy2 + 1, claw)
	if winding:
		var pulse: int = roundi((sin(t * 24.0) + 1.0) * 0.5 * 10.0) + 8
		D.blend_circle(ci, sx + e.facing * 2, sy - 16, 15, Data.rgb(0xFF5A3C), 12 + pulse)


static func draw_bat(ci: CanvasItem, e, sx: int, sy: int, time: float) -> void:
	if e.state == GS.EnemyState.DEAD:
		return
	var white: bool = e.flash > 0.0
	var outline: Color = Data.rgb(0xFFFFFF) if white else Data.rgb(0x150812)
	var wing_dark: Color = Data.rgb(0xFFFFFF) if white else Data.rgb(0x4D1B35)
	var wing: Color = Data.rgb(0xFFFFFF) if white else Data.rgb(0x7C304B)
	var wing_hot: Color = Data.rgb(0xFFFFFF) if white else Data.rgb(0xB64A49)
	var body_dark: Color = Data.rgb(0xFFFFFF) if white else Data.rgb(0x5C2339)
	var body: Color = Data.rgb(0xFFFFFF) if white else Data.rgb(0xA64044)
	var body_light: Color = Data.rgb(0xFFFFFF) if white else Data.rgb(0xE06A4D)
	var eye: Color = Data.rgb(0xFFFFFF) if white else Data.rgb(0xFFE08A)
	var eye_hot: Color = Data.rgb(0xFFFFFF)
	var swooping: bool = e.state == GS.EnemyState.SWOOP
	var flutter_speed: float = 25.0 if swooping else 15.0
	var flap: float = sin((e.anim_time + e.phase) * flutter_speed)
	var flap_shift: int = roundi(flap * 3.0)
	var cx: int = sx
	var cy: int = sy
	if swooping or e.state == GS.EnemyState.HOVER:
		D.blend_circle(ci, cx, cy, 10, Data.rgb(0xFF7A3C), 22)
	for side in [-1, 1]:
		var elbow_x: int = side * 7
		var elbow_y: int = -2 - flap_shift
		var tip_x: int = side * 13
		var tip_y: int = -2 - flap_shift * 2 - (1 if flap > 0.3 else 0)
		for ax in range(2, 13):
			var t: float = float(ax - 2) / 10.0
			var up_y: float
			if ax <= 7:
				up_y = -1.0 + float(elbow_y + 1) * float(ax - 2) / 5.0
			else:
				up_y = float(elbow_y) + float(tip_y - elbow_y) * float(ax - 7) / 5.0
			var sag: float = sin(t * PI) * 3.4 + (float(ax - 9) * 0.8 if ax > 9 else 0.0)
			var low_y: float = 1.2 + sag
			var x: int = cx + side * ax
			var int_low: int = roundi(low_y)
			var int_up: int = roundi(up_y)
			if int_low >= int_up:
				for yy in range(int_up, int_low + 1):
					var c: Color
					if yy == int_up:
						c = wing_dark
					elif yy == int_low:
						c = outline
					elif ax % 3 == 0:
						c = wing_dark
					else:
						c = wing_hot if yy < int_up + 2 else wing
					ci.draw_rect(Rect2(x, cy + yy, 1, 1), c)
		D.line(ci, cx + side * 2, cy - 1, cx + elbow_x, cy + elbow_y, wing_dark)
		D.line(ci, cx + elbow_x, cy + elbow_y, cx + tip_x, cy + tip_y, wing_dark)
		D.px(ci, cx + tip_x, cy + tip_y, outline)
		D.px(ci, cx + tip_x, cy + tip_y + 1, outline)
	D.rect(ci, cx - 3, cy - 3, 7, 6, outline)
	D.rect(ci, cx - 2, cy - 3, 5, 5, body_dark)
	D.rect(ci, cx - 2, cy - 2, 4, 3, body)
	D.rect(ci, cx - 1, cy - 3, 2, 1, body_light)
	D.px(ci, cx - 3, cy - 5, outline)
	D.px(ci, cx - 2, cy - 5, body_dark)
	D.px(ci, cx + 3, cy - 5, outline)
	D.px(ci, cx + 2, cy - 5, body_dark)
	D.px(ci, cx - 2, cy - 4, outline)
	D.px(ci, cx + 2, cy - 4, outline)
	D.rect(ci, cx - 2, cy - 3, 2, 2, eye)
	D.rect(ci, cx + 1, cy - 3, 2, 2, eye)
	D.px(ci, cx - 2, cy - 3, eye_hot)
	D.px(ci, cx + 1, cy - 3, eye_hot)
	D.px(ci, cx - 1, cy + 2, outline)
	D.px(ci, cx + 1, cy + 2, outline)
	D.px(ci, cx - 1, cy + 3, eye_hot)
	D.px(ci, cx + 1, cy + 3, eye_hot)
	var w: int = roundi(sin((e.anim_time + e.phase) * 9.0) * 1.5)
	D.px(ci, cx - 1, cy + 4, body_dark)
	D.px(ci, cx + w, cy + 5, body)
	D.px(ci, cx + w, cy + 6, wing_hot)


static func draw_sentinel(ci: CanvasItem, e, sx: int, sy: int, time: float, screen_player_x: int, screen_player_y: int) -> void:
	if e.state == GS.EnemyState.DEAD:
		return
	var outline: Color = Data.rgb(0x0D0B1A)
	var robe_dark: Color = Data.rgb(0x22243F)
	var robe: Color = Data.rgb(0x353B64)
	var robe_light: Color = Data.rgb(0x58629A)
	var trim: Color = Data.rgb(0xB88A4A)
	var trim_light: Color = Data.rgb(0xE8B868)
	var helm: Color = Data.rgb(0x7B8AA6)
	var eye: Color = Data.rgb(0xFF6B4A)
	var eye_hot: Color = Data.rgb(0xFFF0C8)
	var wood: Color = Data.rgb(0x8A6244)
	var wood_dark: Color = Data.rgb(0x4A3327)
	var string_c: Color = Data.rgb(0xD9C8B8)
	var glow_c: Color = Data.rgb(0xFFB347)
	var aiming: bool = e.state == GS.EnemyState.AIM
	var firing: bool = e.state == GS.EnemyState.FIRE_RECOVER
	var p: float = clampf(1.0 - e.timer / 0.62, 0.0, 1.0) if aiming else 0.0
	var muzzle_sx: int = sx + e.facing * 16
	var muzzle_sy: int = sy - 14
	if aiming:
		var x0: float = float(sx + e.facing * 8)
		var y0: float = float(sy - 14)
		var x1: float = float(screen_player_x)
		var y1: float = float(screen_player_y)
		var dx: float = x1 - x0
		var dy: float = y1 - y0
		var dist: float = sqrt(dx * dx + dy * dy)
		var max_dist: float = minf(dist, 270.0)
		var d := 18.0
		while d < max_dist:
			var t: float = d / maxf(1.0, dist)
			var px: int = roundi(x0 + dx * t)
			var py: int = roundi(y0 + dy * t)
			var a: int = int(50.0 + 120.0 * minf(1.0, d / 120.0))
			D.blend_px(ci, px, py, eye, a)
			if d < 60.0:
				D.blend_px(ci, px, py + 1, eye, int(float(a) * 0.6))
			d += 11.0
		var rr: int = 2 + int(p * 4.0)
		D.glow(ci, muzzle_sx, muzzle_sy, 7 + rr * 2, glow_c, int(40.0 + p * 40.0))
		D.circle(ci, muzzle_sx, muzzle_sy, rr, glow_c)
		D.circle(ci, muzzle_sx, muzzle_sy, maxi(1, rr - 2), Data.rgb(0xFFF3C4))
		if rr >= 3:
			D.px(ci, muzzle_sx, muzzle_sy, Data.rgb(0xFFFFFF))
	D.world_shadow(ci, sx, sy, 15, 88)
	var jitter: int = roundi(sin(time * 70.0)) if (aiming and p > 0.75) else 0
	var cv := PixelCanvas.new(ci, sx + jitter, sy, e.facing, e.flash > 0.0)
	D.glow(ci, sx + e.facing * 3, sy - 21, 5, eye, 46 if aiming else 30)
	cv.rect(-7, -7, 14, 7, outline)
	cv.rect(-6, -7, 12, 6, robe_dark)
	cv.rect(-6, -3, 12, 1, trim)
	cv.rect(-6, -2, 12, 1, outline)
	cv.rect(-5, -7, 2, 5, robe)
	cv.rect(2, -7, 3, 5, robe)
	cv.rect(-1, -7, 2, 5, robe_light)
	cv.rect(5, -2, 3, 2, outline)
	cv.px(6, -2, robe_dark)
	cv.rect(-5, -18, 10, 12, outline)
	cv.rect(-4, -17, 8, 10, robe)
	cv.rect(-4, -17, 3, 7, robe_light)
	cv.rect(2, -16, 2, 6, robe_dark)
	cv.rect(-1, -17, 2, 9, robe_dark)
	cv.px(0, -15, trim)
	cv.px(0, -13, trim_light)
	cv.px(0, -11, trim)
	cv.rect(-5, -9, 10, 2, outline)
	cv.rect(-4, -9, 8, 1, trim)
	cv.px(0, -9, trim_light)
	cv.rect(-7, -19, 5, 4, outline)
	cv.rect(-6, -18, 4, 2, robe_light)
	cv.rect(2, -19, 5, 4, outline)
	cv.rect(2, -18, 4, 2, robe)
	cv.rect(-4, -26, 9, 9, outline)
	cv.rect(-3, -25, 7, 7, robe)
	cv.rect(-3, -25, 2, 5, robe_light)
	cv.rect(-2, -27, 3, 2, robe)
	cv.px(2, -28, robe_dark)
	cv.px(3, -28, robe)
	cv.rect(1, -25, 3, 1, helm)
	cv.rect(-3, -18, 7, 1, trim)
	cv.rect(0, -24, 4, 5, outline)
	cv.rect(2, -22, 2, 1, eye)
	if aiming:
		cv.rect(2, -23, 2, 2, eye)
		cv.px(2, -23, eye_hot)
	elif firing:
		cv.px(3, -22, eye_hot)
	if aiming:
		cv.thick_line(2, -15, 8, -14, 3, outline)
		cv.thick_line(2, -15, 8, -14, 1, robe_light)
		cv.rect(8, -17, 2, 2, trim)
		cv.rect(4, -16, 12, 4, outline)
		cv.rect(5, -15, 10, 2, wood)
		cv.rect(5, -15, 8, 1, Data.rgb(0xA87A56))
		cv.rect(14, -15, 2, 2, trim_light)
		cv.rect(13, -22, 2, 3, outline)
		cv.rect(13, -20, 1, 2, wood_dark)
		cv.rect(13, -18, 2, 4, wood_dark)
		cv.rect(13, -14, 2, 3, wood_dark)
		cv.rect(13, -12, 1, 2, outline)
		cv.rect(13, -23, 1, 2, outline)
		D.line(ci, sx + e.facing * 13, sy - 21, sx + e.facing * 7, sy - 14, string_c)
		D.line(ci, sx + e.facing * 13, sy - 11, sx + e.facing * 7, sy - 14, string_c)
	elif firing:
		var recoil := -2
		cv.thick_line(2, -15, 8, -14, 3, outline)
		cv.thick_line(2, -15, 8, -14, 1, robe_light)
		cv.rect(8, -17, 2, 2, trim)
		cv.rect(4 + recoil, -16, 12, 4, outline)
		cv.rect(5 + recoil, -15, 10, 2, wood)
		cv.rect(13 + recoil, -22, 2, 11, outline)
		cv.rect(13 + recoil, -20, 1, 7, wood_dark)
		cv.px(16, -15, Data.rgb(0xFFD36A))
		cv.px(17, -16, Data.rgb(0xFF9B4A))
		cv.px(18, -14, Data.rgb(0x9A8AA0))
	else:
		cv.thick_line(2, -15, 6, -12, 3, outline)
		cv.thick_line(2, -15, 6, -12, 1, robe_light)
		cv.rect(5, -13, 3, 2, trim)
		cv.thick_line(6, -11, 12, -7, 4, outline)
		cv.thick_line(6, -11, 12, -7, 2, wood)
		cv.thick_line(10, -13, 13, -5, 2, wood_dark)
		cv.px(11, -10, trim_light)
		cv.px(12, -8, trim_light)


static func draw_enemy_sprite(ci: CanvasItem, e, sx: int, sy: int, time: float, screen_player_x: int, screen_player_y: int) -> void:
	match e.kind:
		GS.EnemyKind.HUSK: draw_husk(ci, e, sx, sy, time)
		GS.EnemyKind.BAT: draw_bat(ci, e, sx, sy, time)
		GS.EnemyKind.SENTINEL: draw_sentinel(ci, e, sx, sy, time, screen_player_x, screen_player_y)


# Legacy HUD badge helper; unused by current rendering, retained as a public
# sprite utility for external callers.
static func draw_upgrade_badge(ci: CanvasItem, x: int, y: int, text: String, color: Color, time: float) -> void:
	var w: int = _font_width(text) + 12
	D.blend_rect(ci, x, y, w, 13, Data.rgb(0x0B0812), 170)
	D.h_line(ci, x, y, w, Data.with_alpha(color, 150))
	D.h_line(ci, x, y + 12, w, Data.with_alpha(color, 110))


static func _font_width(text: String) -> int:
	return text.length() * 6 - 1

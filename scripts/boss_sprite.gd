extends RefCounted
# Rendering for The Hollow King.

const Data = preload("res://scripts/data.gd")
const D = preload("res://scripts/draw.gd")
const PixelCanvas = preload("res://scripts/pixel_canvas.gd")
const GS = preload("res://scripts/game_state.gd")

const OUTLINE := Color(0x09 / 255.0, 0x06 / 255.0, 0x0F / 255.0)

static func _c(hex: int) -> Color:
	return Data.rgb(hex)


static func draw_boss_cape(cv: PixelCanvas, st: int, dy: int, time: float, flared: bool, phase: int) -> void:
	var outline: Color = _c(0x09060F)
	var armor_dark: Color = _c(0x1B1528)
	var armor: Color = _c(0x2E2742)
	var armor_light: Color = _c(0x50446A)
	var trim: Color = _c(0xB8863E)
	var trim_light: Color = _c(0xFFD06A)
	var cape_dark: Color = _c(0x3C0F24)
	var cape: Color = _c(0x6E1830)
	var cape_light: Color = _c(0xA8263C)
	var ember: Color = _c(0xFF7A2E)
	var ember_hot: Color = _c(0xFFE08A)
	var w1: int = roundi(sin(time * 3.1) * 1.5)
	var w2: int = roundi(sin(time * 4.3 + 1.0) * 1.2)
	var top: int = -38 + dy
	var hot: bool = phase == 2
	if st == GS.BossState.DASH_ACTIVE:
		cv.rect(-12, top + 3, 10, 22, cape_dark)
		cv.rect(-22 - w1, top + 7, 14, 14, cape)
		cv.rect(-32 - w1 * 2, top + 9, 12, 8, cape_dark)
		cv.rect(-26, top + 11, 8, 2, cape_light)
		cv.rect(-38 - w1 * 2, top + 10, 6, 2, cape)
		cv.rect(-28, top + 16, 8, 2, cape_dark)
		cv.rect(-40 - w1 * 2, top + 22, 6, 2, cape_dark)
		if hot:
			cv.px(-32, top + 9, ember)
			cv.px(-38, top + 11, ember_hot)
			cv.px(-27, top + 20, ember)
		return
	cv.rect(-11, top + 2, 7, 27, cape_dark)
	cv.rect(-14 - w1, top + 8, 5, 19, cape)
	cv.rect(-18 - w1 - w2, top + 14, 4, 13, cape_dark)
	cv.rect(-15 - w1, top + 25, 3, 6, cape)
	cv.rect(-20 - w1 - w2, top + 24, 3, 6, cape_dark)
	cv.rect(-11, top + 27, 3, 5, cape_dark)
	cv.rect(-12, top, 7, 7, cape)
	cv.rect(-11, top, 4, 2, cape_light)
	cv.rect(-14 - w1, top + 10, 1, 11, cape_light)
	cv.rect(-17 - w1 - w2, top + 18, 1, 6, cape)
	if hot:
		cv.px(-18 - w1 - w2, top + 24, ember)
		cv.px(-20 - w1 - w2, top + 26, ember_hot)
		cv.px(-15 - w1, top + 28, ember)
		cv.px(-14 - w1, top + 14, ember)
	if flared:
		cv.rect(-20 - w1 * 2, top + 2, 4, 13, cape_dark)
		cv.rect(-22 - w1 * 2, top + 7, 4, 12, cape)
		cv.rect(-24, top + 12, 3, 9, cape_dark)
		cv.rect(-17, top + 0, 5, 6, cape_dark)
		cv.rect(-19 - w1, top + 5, 2, 9, cape_light)
		cv.rect(-23 - w1 * 2, top + 16, 3, 7, cape)
		if hot:
			cv.px(-24, top + 14, ember_hot)
			cv.px(-21, top + 9, ember)
			cv.px(-23, top + 22, ember)


static func draw_boss_legs(cv: PixelCanvas, tucked: bool, dy: int, st: int) -> void:
	var outline: Color = _c(0x09060F)
	var armor_dark: Color = _c(0x1B1528)
	var armor: Color = _c(0x2E2742)
	var armor_light: Color = _c(0x50446A)
	var armor_hi: Color = _c(0x76658F)
	var trim: Color = _c(0xB8863E)
	var trim_light: Color = _c(0xFFD06A)
	if tucked:
		cv.rect(-9, -18, 9, 9, outline)
		cv.rect(-8, -17, 7, 6, armor_dark)
		cv.rect(-8, -17, 4, 2, armor)
		cv.rect(-11, -10, 9, 5, outline)
		cv.rect(-10, -10, 7, 3, armor)
		cv.rect(-10, -8, 7, 1, trim)
		cv.rect(1, -20, 9, 9, outline)
		cv.rect(2, -19, 7, 6, armor)
		cv.rect(2, -19, 4, 2, armor_light)
		cv.rect(2, -12, 10, 5, outline)
		cv.rect(3, -12, 8, 3, armor)
		cv.rect(3, -10, 8, 1, trim)
		return
	cv.rect(-9, -21, 8, 18, outline)
	cv.rect(-8, -20, 6, 15, armor_dark)
	cv.rect(-8, -15, 6, 3, armor)
	cv.rect(-8, -15, 4, 1, armor_light)
	cv.rect(-10, -5, 9, 5, outline)
	cv.rect(-9, -5, 8, 3, armor_dark)
	cv.rect(-9, -3, 8, 1, trim)
	cv.px(-9, -17, armor)
	cv.rect(1, -21, 9, 18, outline)
	cv.rect(2, -20, 7, 15, armor)
	cv.rect(2, -16, 7, 3, armor_light)
	cv.rect(2, -16, 4, 1, armor_hi)
	cv.rect(1, -5, 11, 5, outline)
	cv.rect(2, -5, 9, 3, armor)
	cv.rect(2, -3, 9, 1, trim)
	cv.rect(9, -5, 2, 2, trim_light)
	cv.px(3, -18, armor_hi)
	cv.px(9, -15, trim)
	cv.px(10, -16, trim_light)


static func draw_boss_head(cv: PixelCanvas, dy: int, phase2: bool, state: int) -> void:
	var outline: Color = _c(0x09060F)
	var armor_dark: Color = _c(0x1B1528)
	var armor: Color = _c(0x2E2742)
	var trim: Color = _c(0xB8863E)
	var trim_light: Color = _c(0xFFD06A)
	var ember: Color = _c(0xFF7A2E)
	var ember_hot: Color = _c(0xFFE08A)
	var white: Color = _c(0xFFFFFF)
	var bone: Color = _c(0xD9CDB8)
	var bone_shade: Color = _c(0x9C8F81)
	var spectral: Color = _c(0xA35BE8)
	var spectral_light: Color = _c(0xE2B5FF)
	var head_bow: int = 1 if (state == GS.BossState.DORMANT or state == GS.BossState.DYING) else 0
	var y: int = dy + head_bow
	cv.rect(-6, -40 + y, 12, 4, outline)
	cv.rect(-5, -40 + y, 10, 3, armor_dark)
	cv.rect(-5, -40 + y, 8, 1, trim)
	cv.rect(-7, -48 + y, 15, 11, outline)
	cv.rect(-5, -47 + y, 11, 9, armor_dark)
	cv.rect(-5, -47 + y, 7, 2, armor)
	cv.rect(-7, -45 + y, 2, 7, armor)
	cv.rect(6, -45 + y, 2, 7, armor)
	cv.rect(-4, -44 + y, 9, 5, bone)
	cv.rect(-4, -44 + y, 5, 1, _c(0xF0E8D6))
	cv.rect(-4, -40 + y, 9, 1, bone_shade)
	cv.rect(-4, -43 + y, 4, 3, outline)
	cv.rect(2, -43 + y, 4, 3, outline)
	if phase2:
		cv.rect(-3, -43 + y, 2, 2, ember)
		cv.rect(3, -43 + y, 2, 2, ember)
		cv.px(-3, -43 + y, ember_hot)
		cv.px(3, -43 + y, white)
		cv.px(-2, -42 + y, ember_hot)
		cv.px(4, -42 + y, ember_hot)
	else:
		cv.rect(-2, -43 + y, 1, 2, ember)
		cv.rect(3, -43 + y, 1, 2, ember)
		cv.px(-2, -43 + y, ember_hot)
		cv.px(3, -43 + y, ember_hot)
	cv.rect(0, -41 + y, 1, 1, outline)
	cv.px(-2, -39 + y, outline)
	cv.px(0, -39 + y, outline)
	cv.px(2, -39 + y, outline)
	cv.rect(-8, -51 + y, 17, 4, outline)
	cv.rect(-7, -50 + y, 15, 2, trim)
	cv.rect(-6, -50 + y, 8, 1, trim_light)
	var spikes: Array = [[-7, 4], [-4, 6], [0, 8], [3, 6], [6, 4]]
	for sp in spikes:
		var sx: int = sp[0]
		var h: int = sp[1]
		var w := 2
		cv.rect(sx, -51 - h + y, w, h + 1, outline)
		cv.rect(sx, -50 - h + y, 1, h, trim)
		cv.px(sx, -51 - h + y, ember_hot if phase2 else trim_light)
		if phase2:
			cv.px(sx + 1, -51 - h + y, ember)
			cv.px(sx, -52 - h + y, ember)
	cv.rect(-1, -50 + y, 3, 2, outline)
	cv.px(0, -50 + y, ember_hot if phase2 else spectral)
	cv.px(0, -49 + y, white if phase2 else spectral_light)


static func draw_greatsword(cv: PixelCanvas, bx: int, by: int, tx: int, ty: int, enraged: bool) -> void:
	var outline: Color = _c(0x09060F)
	var trim: Color = _c(0xB8863E)
	var trim_light: Color = _c(0xFFD06A)
	var ember: Color = _c(0xFF7A2E)
	var ember_hot: Color = _c(0xFFE08A)
	var white: Color = _c(0xFFFFFF)
	var blade: Color = _c(0x777C99)
	var blade_hot: Color = _c(0x8A5B78)
	var blade_light: Color = _c(0xD9DCEA)
	var dx: float = float(tx - bx)
	var dy: float = float(ty - by)
	var length: float = maxf(1.0, sqrt(dx * dx + dy * dy))
	var ux: float = dx / length
	var uy: float = dy / length
	var px: float = -uy
	var py: float = ux
	cv.thick_line(bx, by, tx, ty, 6, outline)
	cv.thick_line(bx + roundi(ux), by + roundi(uy), tx, ty, 4, blade_hot if enraged else blade)
	var hx0: int = roundi(float(bx) - px * 1.2 + ux * 2.0)
	var hy0: int = roundi(float(by) - py * 1.2 + uy * 2.0)
	var hx1: int = roundi(float(tx) - px * 1.2 - ux * 2.0)
	var hy1: int = roundi(float(ty) - py * 1.2 - uy * 2.0)
	cv.thick_line(hx0, hy0, hx1, hy1, 1, ember_hot if enraged else blade_light)
	if enraged:
		var ex0: int = roundi(float(bx) + px * 1.4 + ux * 2.0)
		var ey0: int = roundi(float(by) + py * 1.4 + uy * 2.0)
		var ex1: int = roundi(float(tx) + px * 1.4 - ux * 2.0)
		var ey1: int = roundi(float(ty) + py * 1.4 - uy * 2.0)
		cv.thick_line(ex0, ey0, ex1, ey1, 1, ember)
	cv.px(tx, ty, white)
	var gx: float = float(bx) + ux * 2.5
	var gy: float = float(by) + uy * 2.5
	var gx0: int = roundi(gx - px * 6.0)
	var gy0: int = roundi(gy - py * 6.0)
	var gx1: int = roundi(gx + px * 6.0)
	var gy1: int = roundi(gy + py * 6.0)
	cv.thick_line(gx0, gy0, gx1, gy1, 5, outline)
	cv.thick_line(gx0, gy0, gx1, gy1, 3, trim)
	cv.thick_line(roundi(gx - px * 4.0), roundi(gy - py * 4.0), roundi(gx + px * 4.0), roundi(gy + py * 4.0), 1, trim_light)
	var mx: int = roundi(float(bx) - ux * 4.0)
	var my: int = roundi(float(by) - uy * 4.0)
	cv.rect(mx - 2, my - 2, 4, 4, outline)
	cv.rect(mx - 1, my - 1, 2, 2, ember_hot if enraged else trim)


static func draw_boss_cleave_arc(ci: CanvasItem, pivot_x: int, pivot_y: int, facing: int, progress: float, phase: int, radius: float) -> void:
	var a0 := -122.0
	var total := 172.0
	var a_now: float = a0 + total * clampf(progress, 0.0, 1.0)
	var f: float = float(facing)
	var edge: Color = _c(0xFF5A2A) if phase == 2 else _c(0x7D2F77)
	var main_c: Color = _c(0xFF9B3D) if phase == 2 else _c(0xC44A79)
	var core: Color = _c(0xFFF3C4) if phase == 2 else _c(0xFFD392)
	var deg := a0
	while deg <= a_now + 0.01:
		var rad: float = deg * PI / 180.0
		var u: float = (deg - a0) / total
		var envelope: float = sin(clampf(u, 0.02, 0.98) * PI)
		var thickness: float = 3.0 + 8.0 * envelope
		var tail: float = minf(1.0, 0.4 + u * 2.0)
		var rr: float = radius - thickness
		while rr <= radius + 1.0:
			var px: int = roundi(float(pivot_x) + cos(rad) * rr * f)
			var py: int = roundi(float(pivot_y) + sin(rad) * rr * 0.95)
			var c: Color
			var alpha: float
			if rr >= radius - 1.5:
				c = edge
				alpha = 0.72 * tail
			elif rr >= radius - thickness + 2.0:
				c = main_c
				alpha = 0.95 * tail
			else:
				c = core
				alpha = 1.0 * tail
			D.blend_px(ci, px, py, c, clampi(int(alpha * 255.0), 0, 255))
			rr += 0.9
		deg += 2.0
	if progress > 0.05:
		var rad2: float = a_now * PI / 180.0
		for rr2 in [radius - 1.0, radius - 4.0, radius - 7.0]:
			var px2: int = roundi(float(pivot_x) + cos(rad2) * rr2 * f)
			var py2: int = roundi(float(pivot_y) + sin(rad2) * rr2 * 0.95)
			D.blend_px(ci, px2, py2, _c(0xFFFFFF), 230)


static func draw_boss_sprite(ci: CanvasItem, b, sx: int, sy: int, time: float, cam: Vector2, player_sx: int, player_sy: int) -> void:
	if b.state == GS.BossState.DEAD:
		return
	var outline: Color = _c(0x09060F)
	var armor_dark: Color = _c(0x1B1528)
	var armor: Color = _c(0x2E2742)
	var armor_light: Color = _c(0x50446A)
	var armor_hi: Color = _c(0x76658F)
	var trim: Color = _c(0xB8863E)
	var trim_light: Color = _c(0xFFD06A)
	var cape_dark: Color = _c(0x3C0F24)
	var cape: Color = _c(0x6E1830)
	var cape_light: Color = _c(0xA8263C)
	var ember: Color = _c(0xFF7A2E)
	var ember_hot: Color = _c(0xFFE08A)
	var white: Color = _c(0xFFFFFF)
	var spectral: Color = _c(0xA35BE8)
	var spectral_light: Color = _c(0xE2B5FF)
	var st: int = b.state
	var phase2: bool = b.phase == 2
	var floor_screen_y: int = roundi(480.0 - cam.y)
	if st == GS.BossState.LEAP_AIR:
		var height: int = maxi(0, floor_screen_y - sy)
		var w: int = maxi(14, 32 - int(height / 5.0))
		D.blend_rect(ci, sx - int(w / 2.0), floor_screen_y - 2, w, 3, _c(0x05030A), 70)
	else:
		D.world_shadow(ci, sx, sy, 26 if st == GS.BossState.DORMANT else 32, 105)
	var flash: bool = b.flash > 0.0
	if st == GS.BossState.PHASE_SHIFT and int(b.state_time * 18.0) % 2 == 0 and b.state_time < 0.75:
		flash = true
	if st == GS.BossState.INTRO and int(b.state_time * 14.0) % 2 == 0 and b.state_time < 0.45:
		flash = true

	var upper_dy := 0
	var head_dy := 0
	var lean := 0
	var flared := false
	var tucked := false
	var draw_slash := false
	var sbx := 10
	var sby := -24
	var stx := 14
	var sty := -1
	var slash_progress := 0.0
	var orb_x = null
	var orb_y = null
	var orb_r = null
	var fhx := -14
	var fhy := -20

	match st:
		GS.BossState.DORMANT:
			upper_dy = 2; head_dy = 2; fhx = -13; fhy = -21
		GS.BossState.INTRO:
			var k: float = clampf(b.state_time / 1.05, 0.0, 1.0)
			upper_dy = roundi((1.0 - k) * 8.0); head_dy = roundi((1.0 - k) * 2.0); flared = true
			fhx = -18; fhy = -38 + upper_dy
		GS.BossState.IDLE:
			var walk: bool = st == GS.BossState.IDLE and b.idle_cooldown > 0.0
			upper_dy = -roundi(absf(sin(b.anim_time * 6.0))) if walk else 0
			fhx = -14; fhy = -21 + upper_dy
		GS.BossState.PHASE_SHIFT:
			upper_dy = 2 + roundi(sin(b.state_time * 45.0)); head_dy = -1; flared = true; fhx = -18; fhy = -39 + upper_dy
		GS.BossState.CLEAVE_WINDUP:
			var p: float = 1.0 - clampf(b.timer / (0.40 if phase2 else 0.52), 0.0, 1.0)
			upper_dy = -1; lean = -1; flared = p > 0.5
			sbx = 8; sby = -29
			stx = roundi(14.0 + (-8.0 - 14.0) * p)
			sty = roundi(-1.0 + (-53.0 + 1.0) * p)
			fhx = -17; fhy = -34 + upper_dy
		GS.BossState.CLEAVE_ACTIVE:
			var active_dur: float = 0.17 if phase2 else 0.19
			var p2: float = clampf(b.state_time / active_dur, 0.0, 1.0)
			slash_progress = p2; draw_slash = true; upper_dy = 1; lean = 2
			var ang: float = (-112.0 + 158.0 * p2) * PI / 180.0
			sbx = 9; sby = -29
			stx = sbx + roundi(cos(ang) * 34.0)
			sty = sby + roundi(sin(ang) * 34.0)
			fhx = -15; fhy = -23 + upper_dy
		GS.BossState.CLEAVE_RECOVER:
			upper_dy = 3; lean = 1; head_dy = 1; sbx = 10; sby = -21; stx = 31; sty = -2; fhx = -14; fhy = -18 + upper_dy
		GS.BossState.DASH_WINDUP:
			upper_dy = 4; lean = -2; flared = true; sbx = 5; sby = -22; stx = 25; sty = -5; fhx = -15; fhy = -24 + upper_dy
		GS.BossState.DASH_ACTIVE:
			upper_dy = 1; lean = 3; flared = true; sbx = 9; sby = -27; stx = 41; sty = -21; fhx = -17; fhy = -28 + upper_dy
		GS.BossState.DASH_RECOVER:
			upper_dy = 4; lean = -1; head_dy = 1; sbx = 10; sby = -21; stx = 29; sty = -2; fhx = -14; fhy = -19 + upper_dy
		GS.BossState.LEAP_CROUCH:
			upper_dy = 5; lean = -1; head_dy = 1; sbx = 5; sby = -23; stx = -3; sty = -43; fhx = -14; fhy = -20 + upper_dy
		GS.BossState.LEAP_AIR:
			upper_dy = -2; lean = 1; tucked = true; flared = true; head_dy = -1; sbx = 8; sby = -31; stx = 23; sty = -53; fhx = -17; fhy = -34 + upper_dy
		GS.BossState.LEAP_RECOVER:
			upper_dy = 5; lean = 1; head_dy = 1; sbx = 12; sby = -21; stx = 23; sty = -1; fhx = -14; fhy = -18 + upper_dy
		GS.BossState.VOLLEY_WINDUP:
			var raw: float = 0.42 if phase2 else 0.52
			var p3: float = clampf(1.0 - b.timer / raw, 0.0, 1.0)
			upper_dy = -1; lean = -1; flared = p3 > 0.5; sbx = 8; sby = -31; stx = 14; sty = -57
			orb_x = 14; orb_y = -58; orb_r = 2 + int(p3 * 5.0)
			fhx = -18; fhy = -35 + upper_dy
		GS.BossState.VOLLEY_RECOVER:
			upper_dy = 0; sbx = 9; sby = -26; stx = 16; sty = -48; fhx = -16; fhy = -28 + upper_dy
		GS.BossState.DYING:
			var k2: float = clampf(b.state_time / 1.6, 0.0, 1.0)
			upper_dy = 6 + roundi(k2 * 7.0); head_dy = 2 + roundi(k2 * 2.0); lean = -1
			sbx = 10; sby = -22; stx = 18; sty = -1; fhx = -12; fhy = -16 + upper_dy
	var enraged: bool = phase2 or st == GS.BossState.PHASE_SHIFT
	var ux: int = sx + b.facing * lean
	var uy: int = sy
	var facing: int = b.facing
	var to_screen := func(lx: int, ly: int) -> Vector2:
		var sx_local: int = ux + lx if facing > 0 else ux - 1 - lx
		return Vector2(sx_local, uy + ly)
	var lower := PixelCanvas.new(ci, sx, sy, facing, flash)
	var upper := PixelCanvas.new(ci, ux, uy, facing, flash)

	if st == GS.BossState.DASH_ACTIVE:
		var back: float = -float(facing)
		for k in range(7):
			var ly: int = -44 + k * 6 + roundi(sin(time * 30.0 + float(k)) * 2.0)
			var length: int = 22 + (k % 3) * 12
			var start_x: int = sx + int(back * float(12 + int(length / 2.0)))
			D.blend_rect(ci, start_x - int(length / 2.0), sy + ly, length, 2, spectral if k % 2 == 0 else cape, 120)
	draw_boss_cape(upper, st, upper_dy, b.anim_time, flared, b.phase)

	upper.thick_line(-10, -32 + upper_dy, fhx, fhy, 5, outline)
	upper.thick_line(-10, -32 + upper_dy, fhx, fhy, 3, armor_dark)
	upper.rect(fhx - 2, fhy - 2, 4, 4, outline)
	upper.rect(fhx - 1, fhy - 1, 2, 2, armor)
	if enraged:
		upper.px(fhx, fhy, ember_hot)

	draw_boss_legs(lower, tucked, upper_dy, st)

	if not tucked:
		upper.rect(-10, -21 + upper_dy, 7, 10, outline)
		upper.rect(-9, -20 + upper_dy, 5, 7, armor_dark)
		upper.rect(-9, -14 + upper_dy, 5, 1, trim)
		upper.rect(2, -21 + upper_dy, 8, 12, outline)
		upper.rect(3, -20 + upper_dy, 6, 9, armor)
		upper.rect(3, -14 + upper_dy, 6, 1, trim)
		upper.px(8, -18 + upper_dy, trim_light)
		upper.px(8, -16 + upper_dy, trim_light)
	upper.rect(-11, -38 + upper_dy, 22, 19, outline)
	upper.rect(-9, -37 + upper_dy, 18, 15, armor_dark)
	upper.rect(-7, -36 + upper_dy, 14, 8, armor)
	upper.rect(-6, -36 + upper_dy, 7, 2, armor_light)
	upper.rect(-6, -35 + upper_dy, 3, 1, armor_hi)
	upper.rect(-8, -29 + upper_dy, 16, 1, outline)
	upper.rect(3, -32 + upper_dy, 4, 4, armor_dark)
	upper.rect(-8, -27 + upper_dy, 16, 1, outline)
	if phase2:
		upper.px(1, -35 + upper_dy, ember_hot)
		upper.px(2, -34 + upper_dy, ember)
		upper.px(1, -33 + upper_dy, ember_hot)
		upper.px(3, -32 + upper_dy, ember)
		upper.px(2, -31 + upper_dy, ember_hot)
		upper.px(4, -30 + upper_dy, ember)
		upper.px(-4, -33 + upper_dy, ember)
		upper.px(-5, -32 + upper_dy, ember_hot)
	else:
		upper.px(1, -34 + upper_dy, armor_dark)
		upper.px(2, -33 + upper_dy, armor_dark)
		upper.px(3, -31 + upper_dy, armor_dark)
	upper.rect(-10, -24 + upper_dy, 20, 4, outline)
	upper.rect(-10, -23 + upper_dy, 20, 2, trim)
	upper.rect(-10, -23 + upper_dy, 20, 1, armor_dark)
	upper.rect(-3, -25 + upper_dy, 6, 5, outline)
	upper.rect(-2, -24 + upper_dy, 4, 3, trim)
	upper.rect(-1, -24 + upper_dy, 2, 2, trim_light)
	if phase2:
		upper.px(0, -23 + upper_dy, white)
		upper.px(-1, -23 + upper_dy, ember_hot)
	upper.rect(-15, -39 + upper_dy, 8, 9, outline)
	upper.rect(-14, -38 + upper_dy, 6, 6, armor_dark)
	upper.rect(-14, -38 + upper_dy, 4, 2, armor)
	upper.rect(-15, -31 + upper_dy, 6, 1, trim)
	upper.rect(6, -41 + upper_dy, 10, 10, outline)
	upper.rect(7, -40 + upper_dy, 8, 7, armor)
	upper.rect(7, -40 + upper_dy, 5, 2, armor_light)
	upper.rect(7, -34 + upper_dy, 8, 2, trim)
	upper.rect(12, -38 + upper_dy, 2, 3, armor_dark)
	upper.px(14, -36 + upper_dy, trim_light)
	upper.px(8, -39 + upper_dy, armor_hi)

	draw_boss_head(upper, upper_dy + head_dy, phase2, st)

	upper.thick_line(8, -32 + upper_dy, sbx, sby, 6, outline)
	upper.thick_line(8, -32 + upper_dy, sbx, sby, 4, armor)
	upper.thick_line(8, -33 + upper_dy, sbx, sby, 1, armor_light)
	upper.rect(sbx - 2, sby - 2, 5, 5, outline)
	upper.rect(sbx - 1, sby - 1, 3, 3, trim)
	if phase2:
		upper.px(sbx, sby, ember_hot)
	draw_greatsword(upper, sbx, sby, stx, sty, enraged)

	if orb_r != null:
		var os: Vector2 = to_screen.call(orb_x, orb_y)
		var oxs: int = int(os.x)
		var oys: int = int(os.y)
		var o_r: int = orb_r
		var pulse: int = roundi(sin(time * 16.0) * 1.0)
		D.glow(ci, oxs, oys, o_r * 2 + 8, ember if phase2 else spectral, 62)
		D.circle(ci, oxs, oys, o_r + pulse, ember if phase2 else spectral)
		D.circle(ci, oxs, oys, maxi(1, o_r - 2), ember_hot)
		if o_r >= 3:
			D.circle(ci, oxs, oys, maxi(1, o_r - 4), white)
		for k in range(4):
			var a: float = time * 5.0 + float(k) * 1.57
			D.px(ci, oxs + roundi(cos(a) * float(o_r + 5)), oys + roundi(sin(a) * float(o_r + 5)), ember_hot if phase2 else spectral_light)
	upper.rect(sbx - 1, sby - 1, 3, 3, trim)
	upper.px(sbx, sby, armor_dark)

	if draw_slash:
		var pv: Vector2 = to_screen.call(5, -28 + upper_dy)
		draw_boss_cleave_arc(ci, int(pv.x), int(pv.y), facing, slash_progress, b.phase, 72.0 if phase2 else 68.0)
	if st == GS.BossState.INTRO or st == GS.BossState.PHASE_SHIFT:
		var dur: float = 1.3 if st == GS.BossState.INTRO else 1.0
		var p4: float = clampf(b.state_time / dur, 0.0, 1.0)
		var cx: int = sx
		var cy: int = sy - 26
		for k in range(2):
			var pp: float = clampf(p4 * 1.4 - float(k) * 0.3, 0.0, 1.0)
			var r: int = 20 + int(pp * (46.0 if phase2 else 38.0))
			var a2: int = int(maxf(0.0, (1.0 - pp) * 150.0))
			D.blend_ring(ci, cx, cy, r, cape_light if st == GS.BossState.INTRO else ember, a2)
			D.blend_ring(ci, cx, cy, r - 2, spectral if st == GS.BossState.INTRO else ember_hot, int(float(a2) * 0.5))
	if st == GS.BossState.DASH_WINDUP or st == GS.BossState.LEAP_CROUCH:
		var p5: float
		if st == GS.BossState.DASH_WINDUP:
			p5 = 1.0 - clampf(b.timer / (0.34 if phase2 else 0.46), 0.0, 1.0)
		else:
			p5 = 1.0 - clampf(b.timer / (0.28 if phase2 else 0.36), 0.0, 1.0)
		var base_y: int = sy + roundi(480.0 - b.pos.y)
		if st == GS.BossState.DASH_WINDUP:
			var length2: int = int(30.0 + p5 * 76.0)
			var x0: int = sx + facing * 14
			var rx: int = x0 if facing > 0 else x0 - length2
			for xx in range(0, length2, 8):
				D.blend_rect(ci, rx + xx, base_y - 5, 4, 2, ember, int(80.0 + 100.0 * p5))
		else:
			var target_sx: int = roundi(b.leap_target_x - cam.x)
			D.blend_rect(ci, target_sx - 16, base_y - 4, 32, 2, ember, int(90.0 + 110.0 * p5))
			D.blend_rect(ci, target_sx - 2, base_y - 6, 4, 2, ember_hot, int(140.0 + 90.0 * p5))

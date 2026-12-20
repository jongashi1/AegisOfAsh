extends RefCounted
# HUD, touch controls, toasts and banners.

const Data = preload("res://scripts/data.gd")
const D = preload("res://scripts/draw.gd")
const PixelFont = preload("res://scripts/pixel_font.gd")
const GS = preload("res://scripts/game_state.gd")
const Assets = preload("res://scripts/render/renderer_assets.gd")
const Style = preload("res://scripts/render/renderer_style.gd")

const COLOR_GOLD_LIGHT = Style.COLOR_GOLD_LIGHT
const COLOR_TEXT_SHADOW = Style.COLOR_TEXT_SHADOW

static var _motes_count_cached: int = -1
static var _motes_text_cached: String = ""
static var _motes_width_cached: int = 0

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
	if p.equipped_shield != Data.ShieldKind.NO_SHIELD:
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
			elif p.equipped_shield == Data.ShieldKind.AEGIS_CORE:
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
		PixelFont.draw(ci, Data.equipment_name(Data.EquipSlot.SHIELD, Data.ShieldKind.NO_SHIELD), gx, gy - 1, Data.rgb(0x8C82A6), 1, PixelFont.ALIGN_LEFT, Data.rgb(0x08060F))
	var hud_weapon: int = g.equipped_weapon_kind()
	if hud_weapon == Data.WeaponKind.EMBERBRAND:
		Assets.draw_emberbrand_icon(ci, 5, 26)
	elif hud_weapon == Data.WeaponKind.FIST:
		Assets.draw_fist_icon(ci, 6, 25)
	else:
		Assets.draw_worn_blade_icon(ci, 8, 28)
	if p.equipped_shield == Data.ShieldKind.NO_SHIELD:
		Assets.draw_no_shield_icon(ci, 21, 27)
	elif p.equipped_shield == Data.ShieldKind.AEGIS_CORE:
		Assets.draw_aegis_core_icon(ci, 22, 27)
	else:
		Assets.draw_plain_shield_icon(ci, 21, 28)
	if p.equipped_weapon == Data.WeaponKind.EMBERBRAND:
		var t: int = int(g.ui_time * 4.0) % 2
		D.px(ci, 4 + t, 25, Data.rgb(0xFFE9A8))
		D.px(ci, 20, 44 + t, Data.rgb(0xFFE9A8))
	if p.equipped_shield == Data.ShieldKind.AEGIS_CORE:
		var t2: int = int(g.ui_time * 4.0 + 1.0) % 2
		D.px(ci, 36, 26 + t2, Data.rgb(0x8DF4FF))
		D.px(ci, 22 + t2, 40, Data.rgb(COLOR_GOLD_LIGHT))
	if g.stats.motes != _motes_count_cached:
		_motes_count_cached = g.stats.motes
		_motes_text_cached = "H: %d/%d" % [g.stats.motes, GS.MAX_MOTES]
		_motes_width_cached = PixelFont.width(_motes_text_cached)
	var motes_text: String = _motes_text_cached
	var tw: int = _motes_width_cached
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
				D.h_line(ci, bx, by, hp_w, Data.rgb(COLOR_GOLD_LIGHT))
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
			D.px(ci, mid, by - 6 - t3, Data.rgb(COLOR_GOLD_LIGHT))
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
		D.blend_circle(ci, bx, by, br, Data.rgb(COLOR_TEXT_SHADOW), 125 if held else 80)
		D.blend_circle(ci, bx, by, br - 2, Data.rgb(0xFFD98A) if held else Data.rgb(0xE8D8F0), 70 if held else 26)
		D.ring(ci, bx, by, br, Data.with_alpha(Data.rgb(COLOR_GOLD_LIGHT) if held else Data.rgb(0xE8C890), 220 if held else 125))
		D.ring(ci, bx, by, br - 1, Data.with_alpha(Data.rgb(COLOR_GOLD_LIGHT) if held else Data.rgb(0xE8C890), 150 if held else 70))
		var label: String = str(button["label"])
		var scale: int = 2 if label.length() <= 1 else 1
		var lw: int = PixelFont.width(label, scale)
		var lh: int = PixelFont.height(scale)
		var color: Color = Data.rgb(0xFFF8E0) if held else Data.with_alpha(Data.rgb(0xFFF4E0), 210)
		PixelFont.draw(ci, label, bx - int(lw / 2.0), by - int(lh / 2.0), color, scale, PixelFont.ALIGN_LEFT, Data.rgb(COLOR_TEXT_SHADOW))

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

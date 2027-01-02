extends RefCounted
# Texture caches, item icon drawing, and background picture assets.

const Data = preload("res://scripts/data.gd")
const D = preload("res://scripts/draw.gd")
const SharedAssets = preload("res://scripts/assets.gd")

static func worn_blade_texture() -> Texture2D:
	return SharedAssets.worn_blade_texture()

static func no_shield_texture() -> Texture2D:
	return SharedAssets.no_shield_texture()

static func no_armor_texture() -> Texture2D:
	return SharedAssets.no_armor_texture()

static func plain_shield_texture() -> Texture2D:
	return SharedAssets.plain_shield_texture()

static func leather_set_texture() -> Texture2D:
	return SharedAssets.leather_set_texture()

static func ember_plate_texture() -> Texture2D:
	return SharedAssets.ember_plate_texture()

static func iron_mail_texture() -> Texture2D:
	return SharedAssets.iron_mail_texture()

static func aegis_core_texture() -> Texture2D:
	return SharedAssets.aegis_core_texture()


static func spark_texture() -> Texture2D:
	return SharedAssets.spark_texture()


static func draw_spark_icon(ci: CanvasItem, x: int, y: int) -> void:
	var tex: Texture2D = spark_texture()
	if tex != null:
		# The supplied 100x100 art has its 7x7 spark at (54, 33).
		ci.draw_texture_rect(tex, Rect2(x - 54, y - 33, 100, 100), false, Color(1, 1, 1, 1))
	else:
		D.draw_spark_icon(ci, x, y)


static func flames_texture() -> Texture2D:
	return SharedAssets.flames_texture()


static func strawlmet_texture() -> Texture2D:
	return SharedAssets.strawlmet_texture()


static func draw_flames_icon(ci: CanvasItem, x: int, y: int, alpha: float = 1.0) -> void:
	var tex: Texture2D = flames_texture()
	if tex != null:
		# The supplied 100x100 art has its 10x13 flame at (49, 35).
		ci.draw_texture_rect(tex, Rect2(x - 49, y - 35, 100, 100), false, Color(1, 1, 1, alpha))
	else:
		D.draw_flames_icon(ci, x, y, alpha)

static func draw_aegis_core_icon(ci: CanvasItem, x: int, y: int) -> void:
	var tex: Texture2D = aegis_core_texture()
	if tex != null:
		# The supplied 100x100 art has its 13x12 Aegis Core icon at (50, 46);
		# draw it unchanged so the shield starts at (x, y).
		ci.draw_texture_rect(tex, Rect2(x - 50, y - 46, 100, 100), false, Color(1, 1, 1, 1))
	else:
		D.draw_shield_icon(ci, x + 2, y + 1, true)

static func emberbrand_texture() -> Texture2D:
	return SharedAssets.emberbrand_texture()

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
	return SharedAssets.fist_texture()

static func draw_fist_icon(ci: CanvasItem, x: int, y: int) -> void:
	var tex: Texture2D = fist_texture()
	if tex != null:
		# The supplied 100x100 art has its mirrored 10x15 fist icon at (52, 32).
		ci.draw_texture_rect(tex, Rect2(x - 52, y - 32, 100, 100), false, Color(1, 1, 1, 1))
	else:
		D.draw_sword_icon(ci, x, y, false)

static func draw_no_shield_icon(ci: CanvasItem, x: int, y: int) -> void:
	var tex: Texture2D = no_shield_texture()
	if tex != null:
		# The supplied 100x100 art has its 11x11 crossed-out shield at (35, 17).
		ci.draw_texture_rect(tex, Rect2(x - 35, y - 17, 100, 100), false, Color(1, 1, 1, 1))
		return
	# Fallback crossed-out shield slot used when the image asset is missing.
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
	return SharedAssets.background_texture(name)

static func draw_background_picture(ci: CanvasItem, name: String, alpha: float = 1.0) -> void:
	if alpha <= 0.002:
		return
	var tex: Texture2D = SharedAssets.background_texture(name)
	if tex != null:
		# The picture is anchored to the back of the screen at (0, 0).
		ci.draw_texture_rect(tex, Rect2(0, 0, Data.WIDTH, Data.HEIGHT), false, Color(1, 1, 1, clampf(alpha, 0.0, 1.0)))

extends RefCounted
# Single source of truth for texture loading and caching across rendering code.
# Icon textures needed by preloaded sprite constants are preloaded here once;
# other item and background textures are lazily loaded into one shared cache.

const WornBladeTexture: Texture2D = preload("res://assets/icons/worn_blade.png")
const EmberbrandTexture: Texture2D = preload("res://assets/icons/emberbrand.png")
const FistTexture: Texture2D = preload("res://assets/icons/fist.png")
const NoShieldTexture: Texture2D = preload("res://assets/icons/no_shield.png")
const NoArmorTexture: Texture2D = preload("res://assets/icons/no_armor.png")
const PlainShieldTexture: Texture2D = preload("res://assets/icons/plain_shield.png")
const AegisCoreTexture: Texture2D = preload("res://assets/icons/aegis_core.png")
const SparkTexture: Texture2D = preload("res://assets/icons/spark.png")
const FlamesTexture: Texture2D = preload("res://assets/icons/flames.png")
const StrawlmetTexture: Texture2D = preload("res://assets/icons/strawlmet.png")

static var _texture_cache: Dictionary = {}


static func texture(path: String) -> Texture2D:
	if not _texture_cache.has(path):
		_texture_cache[path] = load(path)
	return _texture_cache[path]


static func worn_blade_texture() -> Texture2D:
	return WornBladeTexture


static func emberbrand_texture() -> Texture2D:
	return EmberbrandTexture


static func fist_texture() -> Texture2D:
	return FistTexture


static func no_shield_texture() -> Texture2D:
	return NoShieldTexture


static func no_armor_texture() -> Texture2D:
	return NoArmorTexture


static func plain_shield_texture() -> Texture2D:
	return PlainShieldTexture


static func aegis_core_texture() -> Texture2D:
	return AegisCoreTexture


static func spark_texture() -> Texture2D:
	return SparkTexture


static func flames_texture() -> Texture2D:
	return FlamesTexture


static func strawlmet_texture() -> Texture2D:
	return StrawlmetTexture


static func leather_set_texture() -> Texture2D:
	return texture("res://assets/icons/leather_set.png")


static func ember_plate_texture() -> Texture2D:
	return texture("res://assets/icons/ember_plate.png")


static func iron_mail_texture() -> Texture2D:
	return texture("res://assets/icons/iron_mail.png")


static func background_texture(name: String) -> Texture2D:
	# Level backgrounds live in res://levels/<level>/; the title picture stays
	# in res://backgrounds/ and is addressed by its short name.
	var path: String = name if name.begins_with("res://") else "res://backgrounds/%s.png" % name
	return texture(path)

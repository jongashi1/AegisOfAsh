extends RefCounted
# Centralized character progression definitions and state.
# Both gameplay (health/guard capacity) and the Stats UI read from this catalog.

enum Stat { HEALTH, VIGOR, PHYSICAL_STRENGTH, MAGICAL_ATTUNEMENT, ASHEN_KINSHIP, AGILITY }

const STAT_COUNT := 6
const HEALTH_BASE := 3.0
const HEALTH_MAX := 8.0
const HEALTH_INCREMENT := 0.5
const VIGOR_BASE := 50.0
const VIGOR_MAX := 100.0
const VIGOR_INCREMENT := 5.0
const PHYSICAL_STRENGTH_BASE := 0.0
const PHYSICAL_STRENGTH_MAX := 10.0
const PHYSICAL_STRENGTH_INCREMENT := 1.0
const MAGICAL_ATTUNEMENT_BASE := 0.0
const MAGICAL_ATTUNEMENT_MAX := 10.0
const MAGICAL_ATTUNEMENT_INCREMENT := 1.0
const ASHEN_KINSHIP_BASE := 3.0
const ASHEN_KINSHIP_MAX := 13.0
const ASHEN_KINSHIP_INCREMENT := 1.0
# Agility was confirmed as 0 -> 10 in +1 steps (10 upgrades).
const AGILITY_BASE := 0.0
const AGILITY_MAX := 10.0
const AGILITY_INCREMENT := 1.0

# Approved gameplay effect rules, centralized for UI and simulation.
const PHYSICAL_DAMAGE_PER_POINT := 0.05
const MAGICAL_DAMAGE_PER_POINT := 0.05
const AGILITY_MOVE_SPEED_PER_POINT := 0.02
const AGILITY_DODGE_COOLDOWN_PER_POINT := 0.02
const ASHEN_KINSHIP_HEAL_DOUBLE_UPGRADE_LEVEL := 5
const EMBER_MOTE_BASE_HEAL := 1.0
const EMBER_MOTE_DOUBLE_HEAL := 2.0

const STAT_DEFS := {
	Stat.HEALTH: {
		"id": "health",
		"label": "HEALTH",
		"effect": "MAX HEALTH +0.5 HEART PER LEVEL. MAXIMUM 3 TO 8 HEARTS.",
		"base": HEALTH_BASE,
		"max": HEALTH_MAX,
		"increment": HEALTH_INCREMENT,
		"max_upgrade_level": 10,
	},
	Stat.VIGOR: {
		"id": "vigor",
		"label": "VIGOR",
		"effect": "MAX STAMINA +5 PER LEVEL (50 TO 100). USED BY ATTACKS, DODGES AND BLOCKING.",
		"base": VIGOR_BASE,
		"max": VIGOR_MAX,
		"increment": VIGOR_INCREMENT,
		"max_upgrade_level": 10,
	},
	Stat.PHYSICAL_STRENGTH: {
		"id": "physical_strength",
		"label": "PHYSICAL STRENGTH",
		"effect": "PHYSICAL WEAPON DAMAGE +5% PER POINT (MAX +50%).",
		"base": PHYSICAL_STRENGTH_BASE,
		"max": PHYSICAL_STRENGTH_MAX,
		"increment": PHYSICAL_STRENGTH_INCREMENT,
		"max_upgrade_level": 10,
	},
	Stat.MAGICAL_ATTUNEMENT: {
		"id": "magical_attunement",
		"label": "MAGICAL ATTUNEMENT",
		"effect": "MAGICAL WEAPON DAMAGE +5% PER POINT (MAX +50%). REFLECTED BOLTS UNCHANGED.",
		"base": MAGICAL_ATTUNEMENT_BASE,
		"max": MAGICAL_ATTUNEMENT_MAX,
		"increment": MAGICAL_ATTUNEMENT_INCREMENT,
		"max_upgrade_level": 10,
	},
	Stat.ASHEN_KINSHIP: {
		"id": "ashen_kinship",
		"label": "ASHEN KINSHIP",
		"effect": "EMBER MOTE CAPACITY 3 TO 13. MOTE HEALING DOUBLES AT UPGRADE LEVEL 5.",
		"base": ASHEN_KINSHIP_BASE,
		"max": ASHEN_KINSHIP_MAX,
		"increment": ASHEN_KINSHIP_INCREMENT,
		"max_upgrade_level": 10,
	},
	Stat.AGILITY: {
		"id": "agility",
		"label": "AGILITY",
		"effect": "MOVEMENT SPEED +2% AND DODGE COOLDOWN -2% PER POINT.",
		"base": AGILITY_BASE,
		"max": AGILITY_MAX,
		"increment": AGILITY_INCREMENT,
		"max_upgrade_level": 10,
	},
}


static func stat_def(stat: int) -> Dictionary:
	return STAT_DEFS.get(stat, {})


static func stat_label(stat: int) -> String:
	return str(stat_def(stat).get("label", ""))


static func stat_effect(stat: int) -> String:
	return str(stat_def(stat).get("effect", ""))


static func stat_base_value(stat: int) -> float:
	return float(stat_def(stat).get("base", 0.0))


static func stat_max_value(stat: int) -> float:
	return float(stat_def(stat).get("max", 0.0))


static func stat_increment(stat: int) -> float:
	return float(stat_def(stat).get("increment", 0.0))


static func stat_max_upgrade_level(stat: int) -> int:
	return int(stat_def(stat).get("max_upgrade_level", 0))


static func format_stat_value(value: float) -> String:
	if is_equal_approx(value, roundf(value)):
		return str(int(roundf(value)))
	return "%.1f" % value


static func effective_physical_damage(progression, base_physical: float) -> float:
	var strength: float = 0.0
	if progression != null:
		strength = progression.stat_value(Stat.PHYSICAL_STRENGTH)
	return maxf(0.0, base_physical * (1.0 + PHYSICAL_DAMAGE_PER_POINT * strength))


static func effective_magical_damage(progression, base_magical: float) -> float:
	var attunement: float = 0.0
	if progression != null:
		attunement = progression.stat_value(Stat.MAGICAL_ATTUNEMENT)
	return maxf(0.0, base_magical * (1.0 + MAGICAL_DAMAGE_PER_POINT * attunement))


static func effective_weapon_damage_split(progression, base_physical: float, base_magical: float) -> Dictionary:
	return {
		"physical": effective_physical_damage(progression, base_physical),
		"magical": effective_magical_damage(progression, base_magical),
	}


static func effective_move_speed(progression, base_speed: float) -> float:
	var agility: float = 0.0
	if progression != null:
		agility = progression.stat_value(Stat.AGILITY)
	return maxf(0.0, base_speed * (1.0 + AGILITY_MOVE_SPEED_PER_POINT * agility))


static func effective_dodge_cooldown(progression, base_cooldown: float) -> float:
	var agility: float = 0.0
	if progression != null:
		agility = progression.stat_value(Stat.AGILITY)
	return maxf(0.0, base_cooldown * maxf(0.0, 1.0 - AGILITY_DODGE_COOLDOWN_PER_POINT * agility))


static func effective_max_motes(progression) -> int:
	if progression == null:
		return int(ASHEN_KINSHIP_BASE)
	var value: int = int(roundf(progression.stat_value(Stat.ASHEN_KINSHIP)))
	return clampi(value, 0, int(ASHEN_KINSHIP_MAX))


static func is_kinship_healing_doubled(progression) -> bool:
	if progression == null:
		return false
	return progression.stat_level(Stat.ASHEN_KINSHIP) >= ASHEN_KINSHIP_HEAL_DOUBLE_UPGRADE_LEVEL


static func effective_mote_heal_amount(progression) -> float:
	return EMBER_MOTE_DOUBLE_HEAL if is_kinship_healing_doubled(progression) else EMBER_MOTE_BASE_HEAL


class StatProgress extends RefCounted:
	# A single stat tracks its base value, current upgrade level and max level.
	var stat: int = 0
	var id: String = ""
	var label: String = ""
	var base_value: float = 0.0
	var upgrade_level: int = 0
	var max_upgrade_level: int = 0
	var increment: float = 0.0
	var max_value: float = 0.0

	func _init(stat_id: int = -1, level: int = 0) -> void:
		if stat_id < 0 or not STAT_DEFS.has(stat_id):
			return
		var def: Dictionary = STAT_DEFS[stat_id]
		stat = stat_id
		id = str(def.get("id", ""))
		label = str(def.get("label", ""))
		base_value = float(def.get("base", 0.0))
		max_value = float(def.get("max", base_value))
		increment = float(def.get("increment", 0.0))
		max_upgrade_level = int(def.get("max_upgrade_level", 0))
		set_level(level)

	var base: float:
		get:
			return base_value

	var level: int:
		get:
			return upgrade_level
		set(value):
			set_level(value)

	var current_level: int:
		get:
			return upgrade_level
		set(value):
			set_level(value)

	var max_level: int:
		get:
			return max_upgrade_level

	func current_value() -> float:
		var value: float = base_value + float(upgrade_level) * increment
		return clampf(value, minf(base_value, max_value), max_value)

	var value: float:
		get:
			return current_value()

	func set_level(new_level: int) -> void:
		upgrade_level = clampi(new_level, 0, max_upgrade_level)

	func upgrade(levels: int = 1) -> bool:
		if levels <= 0:
			return false
		return set_level_if_changed(upgrade_level + levels)

	func set_level_if_changed(new_level: int) -> bool:
		var clamped: int = clampi(new_level, 0, max_upgrade_level)
		if clamped == upgrade_level:
			return false
		upgrade_level = clamped
		return true

	func is_maxed() -> bool:
		return upgrade_level >= max_upgrade_level

	func levels_remaining() -> int:
		return max_upgrade_level - upgrade_level

	func to_dict() -> Dictionary:
		return {
			"id": id,
			"base": base_value,
			"upgrade_level": upgrade_level,
			"max_upgrade_level": max_upgrade_level,
			"increment": increment,
			"value": current_value(),
		}


class CharacterProgression extends RefCounted:
	signal changed

	var stats: Array = []
	# SPARK is a progression currency item: one Spark buys one stat upgrade.
	var sparks: int = 0
	# FLAMES is a currency reward collected from enemies; spending comes later.
	var flames: int = 0

	func _init() -> void:
		reset()

	func reset() -> void:
		stats.clear()
		for stat_id in range(STAT_COUNT):
			stats.append(StatProgress.new(stat_id, 0))
		sparks = 0
		flames = 0
		changed.emit()

	func spark_count() -> int:
		return sparks

	func add_sparks(amount: int = 1) -> void:
		sparks = maxi(0, sparks + amount)
		changed.emit()

	func flame_count() -> int:
		return flames

	func add_flames(amount: int = 1) -> void:
		flames = maxi(0, flames + amount)
		changed.emit()

	func can_spend_spark(stat) -> bool:
		var entry: StatProgress = get_stat(stat)
		return sparks > 0 and entry != null and not entry.is_maxed()

	func spend_spark(stat) -> bool:
		var entry: StatProgress = get_stat(stat)
		if sparks <= 0 or entry == null or entry.is_maxed():
			return false
		sparks -= 1
		entry.upgrade(1)
		changed.emit()
		return true

	func get_stat(stat) -> StatProgress:
		if stat is String or stat is StringName:
			var wanted: String = str(stat).to_lower()
			for entry in stats:
				if entry.id == wanted:
					return entry
			return null
		var index: int = int(stat)
		if index < 0 or index >= stats.size():
			return null
		return stats[index]

	func stat_value(stat) -> float:
		var entry: StatProgress = get_stat(stat)
		return entry.current_value() if entry != null else 0.0

	func value(stat) -> float:
		return stat_value(stat)

	func stat_level(stat) -> int:
		var entry: StatProgress = get_stat(stat)
		return entry.upgrade_level if entry != null else 0

	func level(stat) -> int:
		return stat_level(stat)

	func stat_max_level(stat) -> int:
		var entry: StatProgress = get_stat(stat)
		return entry.max_upgrade_level if entry != null else 0

	func can_upgrade(stat) -> bool:
		var entry: StatProgress = get_stat(stat)
		return entry != null and not entry.is_maxed()

	func upgrade(stat, levels: int = 1) -> bool:
		var entry: StatProgress = get_stat(stat)
		if entry == null:
			return false
		var did_change: bool = entry.upgrade(levels)
		if did_change:
			changed.emit()
		return did_change

	func upgrade_stat(stat, levels: int = 1) -> bool:
		return upgrade(stat, levels)

	func level_up(stat, levels: int = 1) -> bool:
		return upgrade(stat, levels)

	func set_level(stat, new_level: int) -> bool:
		var entry: StatProgress = get_stat(stat)
		if entry == null:
			return false
		var did_change: bool = entry.set_level_if_changed(new_level)
		if did_change:
			changed.emit()
		return did_change

	func copy() -> CharacterProgression:
		var result := CharacterProgression.new()
		result.sparks = sparks
		result.flames = flames
		for i in range(mini(stats.size(), result.stats.size())):
			result.stats[i].upgrade_level = stats[i].upgrade_level
		return result

	func to_dict() -> Dictionary:
		var out: Dictionary = {"sparks": sparks, "flames": flames}
		for entry in stats:
			out[entry.id] = entry.to_dict()
		return out

	func from_dict(data: Dictionary) -> void:
		sparks = maxi(0, int(data.get("sparks", 0)))
		flames = maxi(0, int(data.get("flames", 0)))
		for entry in stats:
			if not data.has(entry.id):
				continue
			var saved = data[entry.id]
			if saved is Dictionary:
				entry.set_level(int(saved.get("upgrade_level", 0)))
			else:
				entry.set_level(int(saved))
		changed.emit()

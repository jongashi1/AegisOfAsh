@tool
extends RefCounted
# Entity/data classes shared by the game simulation.

const Data = preload("res://scripts/data.gd")
const Constants = preload("res://scripts/constants.gd")
const Progression = preload("res://scripts/progression.gd")

const EnemyKind = Constants.EnemyKind
const EnemyState = Constants.EnemyState
const BossState = Constants.BossState

class RNG extends RefCounted:
	var state: int

	func _init(seed_value: int = 0xC0FFEE1234) -> void:
		state = seed_value

	func next() -> int:
		# 64-bit wrap-around LCG, matching the original C++ RNG.
		state = state * 6364136223846793005 + 1442695040888963407
		return ((state >> 32) & 0xFFFFFFFF)

	func dbl() -> float:
		return float(next()) / float(0xFFFFFFFF)

	func range(a: float, b: float) -> float:
		return a + (b - a) * dbl()

	func int_range(a: int, b: int) -> int:
		if b <= a:
			return a
		return a + int(next() % (b - a + 1))

	func chance(p: float) -> bool:
		return dbl() < p


class InputState extends RefCounted:
	var left: bool = false
	var right: bool = false
	var down: bool = false
	var up: bool = false
	var jump_pressed: bool = false
	var jump_held: bool = false
	var attack_pressed: bool = false
	var attack_held: bool = false
	var block_pressed: bool = false
	var block_held: bool = false
	var dodge_pressed: bool = false
	var dodge_held: bool = false
	var interact_pressed: bool = false
	var pause_pressed: bool = false
	var confirm_pressed: bool = false
	var restart_pressed: bool = false
	var heal_pressed: bool = false
	var inventory_pressed: bool = false
	var quit_pressed: bool = false
	var menu_left_pressed: bool = false
	var menu_right_pressed: bool = false
	var menu_up_pressed: bool = false
	var menu_down_pressed: bool = false
	var menu_page_prev_pressed: bool = false
	var menu_page_next_pressed: bool = false
	var pointer_pressed: bool = false
	var pointer_pos: Vector2 = Vector2(-1, -1)
	var captured_key: int = -1
	var captured_joy_button: int = -1
	var cancel_pressed: bool = false


class RunStats extends RefCounted:
	var kills: int = 0
	var deaths: int = 0
	var motes: int = 0
	var time: float = 0.0


class Checkpoint extends RefCounted:
	var shrine_x: float = 0.0
	var floor_y: float = 0.0
	var respawn_x: float = 0.0
	var name: String = ""
	var room: int = -1

	func _init(sx: float = 0.0, fy: float = 0.0, rx: float = 0.0, n: String = "") -> void:
		shrine_x = sx
		floor_y = fy
		respawn_x = rx
		name = n


class EmberMote extends RefCounted:
	var x: float = 0.0
	var y: float = 0.0
	var collected: bool = false
	var room: int = -1

	func _init(px: float = 0.0, py: float = 0.0, c: bool = false) -> void:
		x = px
		y = py
		collected = c


class WorldItem extends RefCounted:
	var kind: int = Data.ItemKind.SWORD
	var x: float = 0.0
	var y: float = 0.0
	var collected: bool = false
	var room: int = -1

	func _init(k: int = Data.ItemKind.SWORD, px: float = 0.0, py: float = 0.0, c: bool = false) -> void:
		kind = k
		x = px
		y = py
		collected = c


class Particle extends RefCounted:
	var x: float = 0.0
	var y: float = 0.0
	var vx: float = 0.0
	var vy: float = 0.0
	var life: float = 0.0
	var max_life: float = 0.0
	var color: Color = Color.WHITE
	var size: float = 1.0
	var gravity: float = 0.0
	var drag: float = 0.0
	var kind: int = 0


class Projectile extends RefCounted:
	var pos: Vector2 = Vector2.ZERO
	var vel: Vector2 = Vector2.ZERO
	var radius: float = 3.0
	var friendly: bool = false
	var kind: int = 0
	var damage: int = 1
	var damage_kind: int = Data.DamageKind.MEDIUM
	var reflectable: bool = true
	var life: float = 2.5
	var age: float = 0.0
	var anim: float = 0.0


class PlayerData extends RefCounted:
	var pos: Vector2 = Vector2.ZERO
	var vel: Vector2 = Vector2.ZERO
	var w: float = Constants.PLAYER_WIDTH
	var h: float = Constants.PLAYER_HEIGHT
	var facing: int = 1
	var on_ground: bool = false
	var coyote: float = 0.0
	var jump_buffer: float = 0.0
	var drop_timer: float = 0.0
	var jump_cut_available: bool = false
	# Character progression is separate from run statistics and owns the
	# central stat levels that derive health and stamina capacities.
	var progression: Progression.CharacterProgression = Progression.CharacterProgression.new()
	var hp: float = float(Constants.PLAYER_MAX_HP)
	var max_hp: float = float(Constants.PLAYER_MAX_HP)
	var stamina: float = float(Constants.PLAYER_STAMINA_MAX)
	var stamina_max: float = float(Constants.PLAYER_STAMINA_MAX)
	var stamina_regen_delay: float = 0.0
	var stamina_broken: float = 0.0
	var blocking: bool = false
	var block_flash: float = 0.0
	var attack_buffer: float = 0.0
	var attack_timer: float = 0.0
	var attack_duration: float = Data.ATTACK_BASE_DURATION
	var attack_cooldown: float = 0.0
	var attack_serial: int = 0
	var attack_hit_enemies: Array = []
	var attack_hit_boss: bool = false
	var dodge_timer: float = 0.0
	var dodge_duration: float = Constants.PLAYER_DODGE_DURATION
	var dodge_cooldown: float = 0.0
	var dodge_dir: int = 1
	var air_dodge_used: bool = false
	var i_frames: float = 0.0
	var hurt_timer: float = 0.0
	var dead: bool = false
	var death_timer: float = 0.0
	var anim_time: float = 0.0
	# Canonical equipment state. Ownership arrays are indexed by the matching
	# kind enum; equipped fields hold the selected kind directly.
	var owned_weapons: Array[bool] = [true, false, true]
	var owned_shields: Array[bool] = [true, false, true]
	var owned_armors: Array[bool] = [true, false, false, true, false]
	var equipped_weapon: int = Data.WeaponKind.WORN_BLADE
	var equipped_shield: int = Data.ShieldKind.PLAIN_SHIELD
	var equipped_armor: int = Data.ArmorKind.GARB
	# Legacy computed aliases for existing tools/tests. They read and write the
	# canonical fields above without storing duplicate state.
	var sword_upgraded: bool:
		get:
			return equipped_weapon == Data.WeaponKind.EMBERBRAND
		set(value):
			if value:
				owned_weapons[Data.WeaponKind.EMBERBRAND] = true
				equipped_weapon = Data.WeaponKind.EMBERBRAND
			elif equipped_weapon == Data.WeaponKind.EMBERBRAND:
				equipped_weapon = Data.WeaponKind.WORN_BLADE
	var fist_equipped: bool:
		get:
			return equipped_weapon == Data.WeaponKind.FIST
		set(value):
			if value:
				equipped_weapon = Data.WeaponKind.FIST
			elif equipped_weapon == Data.WeaponKind.FIST:
				equipped_weapon = Data.WeaponKind.WORN_BLADE
	var emberbrand_owned: bool:
		get:
			return owned_weapons[Data.WeaponKind.EMBERBRAND]
		set(value):
			owned_weapons[Data.WeaponKind.EMBERBRAND] = value
	var shield_upgraded: bool:
		get:
			return equipped_shield == Data.ShieldKind.AEGIS_CORE
		set(value):
			if value:
				owned_shields[Data.ShieldKind.AEGIS_CORE] = true
				equipped_shield = Data.ShieldKind.AEGIS_CORE
			elif equipped_shield == Data.ShieldKind.AEGIS_CORE:
				equipped_shield = Data.ShieldKind.PLAIN_SHIELD
	var shield_equipped: bool:
		get:
			return equipped_shield != Data.ShieldKind.NO_SHIELD
		set(value):
			if value:
				if equipped_shield == Data.ShieldKind.NO_SHIELD:
					equipped_shield = Data.ShieldKind.AEGIS_CORE if owned_shields[Data.ShieldKind.AEGIS_CORE] else Data.ShieldKind.PLAIN_SHIELD
			else:
				equipped_shield = Data.ShieldKind.NO_SHIELD
	var aegis_owned: bool:
		get:
			return owned_shields[Data.ShieldKind.AEGIS_CORE]
		set(value):
			owned_shields[Data.ShieldKind.AEGIS_CORE] = value
	var mail_owned: bool:
		get:
			return owned_armors[Data.ArmorKind.MAIL]
		set(value):
			owned_armors[Data.ArmorKind.MAIL] = value
	var plate_owned: bool:
		get:
			return owned_armors[Data.ArmorKind.PLATE]
		set(value):
			owned_armors[Data.ArmorKind.PLATE] = value
	var strawlmet_owned: bool:
		get:
			return owned_armors[Data.ArmorKind.STRAWLET]
		set(value):
			owned_armors[Data.ArmorKind.STRAWLET] = value
	var armor: int:
		get:
			return equipped_armor
		set(value):
			var index: int = value
			if not Data.EQUIPMENT_CATALOG[Data.EquipSlot.ARMOR].has(index):
				index = clampi(index, 0, Data.ARMOR_COUNT - 1)
			owned_armors[index] = true
			equipped_armor = index
	var step_dust_timer: float = 0.0
	var stamina_flash: float = 0.0
	var down_drop_latched: bool = false

	func _init() -> void:
		progression.changed.connect(_on_progression_changed)
		_sync_from_progression(false)
		hp = max_hp
		stamina = stamina_max

	# Canonical stamina fields plus read/write legacy guard aliases.
	var max_stamina: float:
		get:
			return stamina_max
		set(value):
			stamina_max = maxf(1.0, value)

	var stamina_meter: float:
		get:
			return stamina
		set(value):
			stamina = value

	var guard_meter: float:
		get:
			return stamina
		set(value):
			stamina = value

	var guard_max: float:
		get:
			return stamina_max
		set(value):
			stamina_max = maxf(1.0, value)

	var max_guard: float:
		get:
			return stamina_max
		set(value):
			stamina_max = maxf(1.0, value)

	var guard_regen_delay: float:
		get:
			return stamina_regen_delay
		set(value):
			stamina_regen_delay = value

	var guard_broken: float:
		get:
			return stamina_broken
		set(value):
			stamina_broken = value

	var guard_flash: float:
		get:
			return stamina_flash
		set(value):
			stamina_flash = value

	func _on_progression_changed() -> void:
		_sync_from_progression(true)

	func _sync_from_progression(heal_gain: bool = true) -> void:
		var old_max_hp: float = max_hp
		var old_stamina_max: float = stamina_max
		max_hp = maxf(0.5, progression.stat_value(Progression.Stat.HEALTH))
		stamina_max = maxf(1.0, progression.stat_value(Progression.Stat.VIGOR))
		if heal_gain:
			if max_hp > old_max_hp:
				hp = minf(max_hp, hp + (max_hp - old_max_hp))
			if stamina_max > old_stamina_max:
				stamina = minf(stamina_max, stamina + (stamina_max - old_stamina_max))
		hp = clampf(hp, 0.0, max_hp)
		stamina = clampf(stamina, 0.0, stamina_max)

	func set_progression(other: Progression.CharacterProgression) -> void:
		if progression != null and progression.changed.is_connected(_on_progression_changed):
			progression.changed.disconnect(_on_progression_changed)
		progression = other.copy() if other != null else Progression.CharacterProgression.new()
		progression.changed.connect(_on_progression_changed)
		_sync_from_progression(false)

	func stat_value(stat) -> float:
		return progression.stat_value(stat)

	func stat_level(stat) -> int:
		return progression.stat_level(stat)

	func upgrade_stat(stat, levels: int = 1) -> bool:
		return progression.upgrade(stat, levels)

	func stamina_fraction() -> float:
		return clampf(stamina / maxf(1.0, stamina_max), 0.0, 1.0)

	func guard_fraction() -> float:
		return stamina_fraction()

	func owns_weapon(kind: int) -> bool:
		return kind >= 0 and kind < owned_weapons.size() and owned_weapons[kind]

	func owns_shield(kind: int) -> bool:
		return kind >= 0 and kind < owned_shields.size() and owned_shields[kind]

	func owns_armor(kind: int) -> bool:
		return kind >= 0 and kind < owned_armors.size() and owned_armors[kind]

	func center() -> Vector2:
		return Vector2(pos.x, pos.y - h * 0.5)

	func box() -> Rect2:
		return Rect2(pos.x - w * 0.5, pos.y - h, w, h)

	func attack_elapsed() -> float:
		return attack_duration - attack_timer

	func is_dodge_invulnerable() -> bool:
		return dodge_timer > Constants.PLAYER_DODGE_IFRAME_CUTOFF

	func hit_enemy(id: int) -> bool:
		return attack_hit_enemies.has(id)


class EnemySpawn extends RefCounted:
	var kind: int = EnemyKind.HUSK
	var x: float = 0.0
	var y: float = 0.0
	var min_x: float = 0.0
	var max_x: float = 0.0
	var facing: int = -1


class EnemyData extends RefCounted:
	var id: int = 0
	var kind: int = EnemyKind.HUSK
	var home: Vector2 = Vector2.ZERO
	var room: int = -1
	var patrol_min_x: float = 0.0
	var patrol_max_x: float = 0.0
	var phase: float = 0.0
	var pos: Vector2 = Vector2.ZERO
	var vel: Vector2 = Vector2.ZERO
	var w: float = 12.0
	var h: float = 18.0
	var facing: int = -1
	var hp: int = 1
	var max_hp: int = 1
	var state: int = EnemyState.PATROL
	var timer: float = 0.0
	var cooldown: float = 0.0
	var contact_cooldown: float = 0.0
	var on_ground: bool = false
	var anim_time: float = 0.0
	var flash: float = 0.0
	var dead_timer: float = 0.0
	var is_gone: bool = false
	var state_time: float = 0.0
	var last_physical_damage: float = 0.0
	var last_magical_damage: float = 0.0


class BossData extends RefCounted:
	var pos: Vector2 = Vector2(Constants.BOSS_SPAWN_X, Constants.ARENA_FLOOR_Y)
	var vel: Vector2 = Vector2.ZERO
	var w: float = Constants.BOSS_WIDTH
	var h: float = Constants.BOSS_HEIGHT
	var facing: int = -1
	var hp: int = Constants.BOSS_MAX_HP
	var max_hp: int = Constants.BOSS_MAX_HP
	var phase: int = 1
	var state: int = BossState.DORMANT
	var timer: float = 0.0
	var state_time: float = 0.0
	var idle_cooldown: float = 0.8
	var last_move: int = -1
	var swing_hit_player: bool = false
	var flash: float = 0.0
	var invuln: float = 0.0
	var contact_cooldown: float = 0.0
	var active: bool = false
	var alive: bool = true
	var pending_phase_shift: bool = false
	var combo_left: int = 0
	var leap_target_x: float = 0.0
	var anim_time: float = 0.0
	var hp_chip: float = float(Constants.BOSS_MAX_HP)
	var death_fx_timer: float = 0.0
	var sweep_sound_played: bool = false
	var last_physical_damage: float = 0.0
	var last_magical_damage: float = 0.0

	func box() -> Rect2:
		return Rect2(pos.x - Constants.BOSS_WIDTH * 0.5, pos.y - h, Constants.BOSS_WIDTH, h)

	func center() -> Vector2:
		return Vector2(pos.x, pos.y - 26.0)

	func can_be_hit() -> bool:
		if not (active and alive and invuln <= 0.0):
			return false
		match state:
			BossState.INTRO, BossState.PHASE_SHIFT, BossState.DYING, BossState.DEAD, BossState.DORMANT:
				return false
			_:
				return true


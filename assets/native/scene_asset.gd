@tool
extends Node2D
# Shared drawing code for the reusable Godot scenes in assets/native/scenes.
const Data = preload("res://scripts/data.gd")
const Tiles = preload("res://scripts/tiles.gd")
const Draw = preload("res://scripts/draw.gd")
const Sprites = preload("res://scripts/sprites.gd")
const Entities = preload("res://scripts/entities.gd")
const Constants = preload("res://scripts/constants.gd")
const World = preload("res://scripts/world.gd")
const Area = preload("res://areas/ashen_gate/area.gd")
const WorldRender = preload("res://scripts/render/renderer_world.gd")

@export var category := "":
	set(value):
		category = value
		queue_redraw()
@export var asset_value := 0:
	set(value):
		asset_value = value
		queue_redraw()
@export var zone := -1:
	set(value):
		zone = value
		queue_redraw()
@export var record: Dictionary = {}
@export var record_index := -1
@export var original_position := Vector2.ZERO

static var preview_map
var elapsed := 0.0
var enemy = Entities.EnemyData.new()

func _ready() -> void:
	set_process(category in ["enemy", "pickup", "checkpoint", "decor", "start"] or (category == "tile" and asset_value in [4, 5]))

func _process(delta: float) -> void:
	elapsed += delta
	queue_redraw()

func _draw() -> void:
	var theme_zone := clampi(zone, 0, 5) if zone >= 0 else Data.Zone.GATEHOUSE
	match category:
		"tile":
			if asset_value == Data.Tile.EMPTY:
				return
			if preview_map == null:
				preview_map = World.LevelMap.new(Area.map_rows())
			var cell := Vector2i(roundi(position.x / 16), roundi(position.y / 16))
			Tiles.draw_tile(self, preview_map, asset_value, cell.x, cell.y, 0, 0, elapsed, zone)
		"start":
			Sprites.draw_player_sprite(self, 0, 0, 1, Constants.PlayerPose.IDLE, elapsed, 0.0, false, false, 0.0, 0.0)
		"checkpoint":
			Draw.draw_shrine(self, 0, 0, elapsed, true, Data.zone_theme(theme_zone))
		"enemy":
			enemy.kind = asset_value
			enemy.state = Constants.EnemyState.HOVER if asset_value == 1 else Constants.EnemyState.PATROL
			enemy.anim_time = elapsed
			enemy.phase = float(record_index) * 0.7
			Sprites.draw_enemy_sprite(self, enemy, 0, 0, elapsed, 0, 0)
		"pickup":
			Draw.draw_world_item(self, asset_value, 0, 0, elapsed)
		"decor":
			var theme := Data.zone_theme(theme_zone)
			if asset_value == 0:
				WorldRender.draw_surface_torch(self, 0, 0, elapsed, theme, float(record_index))
			else:
				Draw.draw_torch(self, 0, 0, Vector2.ZERO, theme, elapsed, float(record_index))
		"exit":
			draw_rect(Rect2(-5, -16, 10, 16), Color("#77ddb4"), false, 2)

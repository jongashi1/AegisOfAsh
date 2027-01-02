@tool
extends Sprite2D

func _process(_delta: float) -> void:
	if Engine.is_editor_hint() and get_tree().edited_scene_root != null:
		visible = not get_tree().edited_scene_root.has_meta("area_overview")

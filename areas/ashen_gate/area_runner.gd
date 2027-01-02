extends Node2D
# F6 on the area scene starts the normal game with the native area data.
func _ready() -> void:
	for child in get_children():
		if child is CanvasItem:
			child.hide()
	var game = load("res://main.tscn").instantiate()
	game.start_native_area = true
	add_child(game)

extends SceneTree
# Developer tool: pre-renders the static background pictures into each level
# folder (res://levels/<level>/) and the title screen into res://backgrounds/.
# Run with a display:
#   godot --path godot --script res://tests/gen_backgrounds.gd

const Data = preload("res://scripts/data.gd")
const Backgrounds = preload("res://scripts/backgrounds.gd")


class Painter extends Node2D:
	var bg_name: String = ""
	var time: float = 1.2

	func _draw() -> void:
		match bg_name:
			"title":
				Backgrounds.draw_title_backdrop(self, time)
			"gatehouse":
				Backgrounds.draw_gatehouse_background(self, 0, 322, time)
			"catacombs":
				Backgrounds.draw_catacombs_background(self, 352, 402, time)
			"ramparts":
				Backgrounds.draw_ramparts_background(self, 700, 322, time)
			"reliquary":
				Backgrounds.draw_reliquary_background(self, 880, 402, time)
			"approach":
				Backgrounds.draw_approach_background(self, 960, 322, time)
			"throne":
				Backgrounds.draw_throne_background(self, 1216, 284, time, false, 1)
			"throne_hot":
				Backgrounds.draw_throne_background(self, 1216, 284, time, true, 2)


func _initialize() -> void:
	var names: Array = [
		["title", "res://backgrounds/title.png"],
		["gatehouse", "res://levels/gatehouse/gatehouse.png"],
		["catacombs", "res://levels/catacombs/catacombs.png"],
		["ramparts", "res://levels/ramparts/ramparts.png"],
		["reliquary", "res://levels/reliquary/reliquary.png"],
		["approach", "res://levels/approach/approach.png"],
		["throne", "res://levels/throne/throne.png"],
		["throne_hot", "res://levels/throne/throne_hot.png"],
	]
	for entry in names:
		var bg_name: String = entry[0]
		var path: String = ProjectSettings.globalize_path(entry[1])
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		var vp := SubViewport.new()
		vp.size = Vector2i(480, 270)
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		vp.transparent_bg = false
		root.add_child(vp)
		var painter := Painter.new()
		painter.bg_name = bg_name
		painter.time = 1.2
		vp.add_child(painter)
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		var img: Image = vp.get_texture().get_image()
		var err: int = img.save_png(path)
		print("saved ", path, " err=", err)
		vp.queue_free()
		await process_frame
	quit(0)

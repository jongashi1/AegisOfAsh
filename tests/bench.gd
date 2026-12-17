extends Node2D
# Rough render-cost benchmark (run with a display):
#   godot --path godot res://tests/bench.tscn

const Data = preload("res://scripts/data.gd")
const GS = preload("res://scripts/game_state.gd")
const Renderer = preload("res://scripts/renderer.gd")

var state
var frames := 0
var start_ms := 0
var scenario := 0
var names := ["catacombs", "ramparts", "reliquary", "boss"]

func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	_load_scenario(0)
	start_ms = Time.get_ticks_msec()

func _load_scenario(idx: int) -> void:
	var g = GS.new()
	g.auto_transitions = false
	g.start_new_run()
	g.zone_banner_timer = 0.0
	g.big_banner_timer = 0.0
	g.current_room = [Data.Room.CATACOMBS, Data.Room.RAMPARTS, Data.Room.RELIQUARY, Data.Room.APPROACH][idx]
	g.current_area = Data.ROOM_AREA[g.current_room]
	g.current_room = g.current_room
	match idx:
		0:
			g.player.pos = Vector2(31.0 * 16.0, 640.0)
			g.bg_zone = Data.Zone.CATACOMBS
			g.last_zone = g.bg_zone
			g.camera = Vector2(352, 402)
		1:
			g.player.sword_upgraded = true
			g.player.shield_upgraded = true
			g.player.pos = Vector2(70.0 * 16.0, 480.0)
			g.bg_zone = Data.Zone.RAMPARTS
			g.last_zone = g.bg_zone
			g.camera = Vector2(860, 300)
		2:
			g.player.sword_upgraded = true
			g.player.pos = Vector2(70.0 * 16.0, 640.0)
			g.bg_zone = Data.Zone.RELIQUARY
			g.last_zone = g.bg_zone
			g.camera = Vector2(880, 402)
		3:
			g.player.sword_upgraded = true
			g.player.shield_upgraded = true
			g.player.pos = Vector2(1390, 480)
			g.bg_zone = Data.Zone.THRONE
			g.last_zone = g.bg_zone
			g.boss.active = true
			g.boss.state = GS.BossState.IDLE
			g.boss.pos = Vector2(1500, 480)
			g.boss.phase = 2
			g.map.set_arena_gate(true)
			g.camera = Vector2(1216, 284)
	g.update_camera(1.0 / 60.0, true)
	state = g

func _process(_delta: float) -> void:
	state.step(GS.InputState.new(), 1.0 / 60.0)
	queue_redraw()

func _draw() -> void:
	Renderer.draw_frame(self, state)
	frames += 1
	if frames >= 240:
		var elapsed := float(Time.get_ticks_msec() - start_ms) / 1000.0
		print("%s: %.2f ms/frame (%.1f fps) over %d frames" % [names[scenario], elapsed * 1000.0 / 240.0, 240.0 / elapsed, frames])
		scenario += 1
		frames = 0
		start_ms = Time.get_ticks_msec()
		if scenario >= names.size():
			get_tree().quit()
		else:
			_load_scenario(scenario)

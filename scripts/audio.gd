extends Node
# Music and SFX playback using the synthesized WAV assets in res://audio/.

const SFX_PATHS := [
	"res://audio/sfx_00_jump.wav",
	"res://audio/sfx_01_attack.wav",
	"res://audio/sfx_02_hit.wav",
	"res://audio/sfx_03_hurt.wav",
	"res://audio/sfx_04_block.wav",
	"res://audio/sfx_05_guard_break.wav",
	"res://audio/sfx_06_dodge.wav",
	"res://audio/sfx_07_pickup.wav",
	"res://audio/sfx_08_shatter.wav",
	"res://audio/sfx_09_reflect.wav",
	"res://audio/sfx_10_boss_roar.wav",
	"res://audio/sfx_11_boss_slam.wav",
	"res://audio/sfx_12_boss_cast.wav",
	"res://audio/sfx_13_boss_hit.wav",
	"res://audio/sfx_14_boss_death.wav",
	"res://audio/sfx_15_death.wav",
	"res://audio/sfx_16_rest.wav",
	"res://audio/sfx_17_ward.wav",
	"res://audio/sfx_18_deny.wav",
	"res://audio/sfx_19_deny_soft.wav",
	"res://audio/sfx_20_select.wav",
	"res://audio/sfx_21_step.wav",
	"res://audio/sfx_22_mote.wav",
]

const VOICES := 16

var streams: Array = []
var voices: Array = []
var music_player: AudioStreamPlayer
var next_steal: int = 0
var muted: bool = false


func _ready() -> void:
	music_player = AudioStreamPlayer.new()
	music_player.name = "Music"
	music_player.volume_db = linear_to_db(0.52)
	add_child(music_player)
	var music: AudioStream = load("res://audio/music.wav")
	if music != null:
		if music is AudioStreamWAV:
			var wav: AudioStreamWAV = music
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			wav.loop_end = int(round(wav.get_length() * float(wav.mix_rate)))
		music_player.stream = music
		music_player.play()
	for path in SFX_PATHS:
		streams.append(load(path))
	for i in range(VOICES):
		var p := AudioStreamPlayer.new()
		p.name = "Voice%d" % i
		p.volume_db = linear_to_db(0.62)
		add_child(p)
		voices.append(p)


func play_sfx(effect: int) -> void:
	if effect < 0 or effect >= streams.size() or streams[effect] == null:
		return
	var slot := -1
	for i in range(voices.size()):
		if not voices[i].playing:
			slot = i
			break
	if slot < 0:
		slot = next_steal % voices.size()
		next_steal += 1
	voices[slot].stream = streams[effect]
	voices[slot].play()


func toggle_mute() -> void:
	muted = not muted
	var master_idx: int = AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		AudioServer.set_bus_mute(master_idx, muted)


func shutdown() -> void:
	# Release active playbacks before the tree is torn down so Godot exits cleanly.
	if music_player != null:
		music_player.stop()
		music_player.stream = null
	for v in voices:
		v.stop()
		v.stream = null
	streams.clear()


func _exit_tree() -> void:
	shutdown()

extends Node
## Keep all three parts playing on the same audio clock, including silent parts.
## Chrono only changes the BGM filter. Playback pitch and SFX stay at real speed.

const LAYERS := ["ambient", "combat", "boss"]
const LAYER_DB := [-10.0, -11.0, -13.0]
const SFX := [
	"launch", "recall_zip", "perfect_catch", "backstab_crit", "bell_sanctuary",
	"dash", "shield_clang", "chrono_enter", "chrono_exit", "enemy_hit",
	"enemy_shatter", "player_hurt", "boss_phase", "ui_hover", "ui_click",
	"relic_pick", "victory", "defeat",
]
const LEVEL_DB := {
	"ui_hover": -19.0, "ui_click": -14.0, "chrono_enter": -12.0, "chrono_exit": -14.0,
	"enemy_hit": -12.0, "enemy_shatter": -11.0, "dash": -10.0, "shield_clang": -10.0,
	"bell_sanctuary": -10.0, "perfect_catch": -6.0,
}
const VOICES := 24

var _music := AudioStreamPlayer.new()
var _score := AudioStreamSynchronized.new()
var _voices: Array[AudioStreamPlayer] = []
var _sounds: Dictionary[String, AudioStream] = {}
var _low_pass: AudioEffectLowPassFilter
var _target_mix := Vector3(1.0, 0.0, 0.0)
var _mix := Vector3.ZERO
var _chrono_target := 0.0
var _chrono := 0.0
var _next_voice := 0
var _awaiting_gesture := OS.has_feature("web")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process_input(_awaiting_gesture)
	_low_pass = AudioServer.get_bus_effect(AudioServer.get_bus_index(&"BGM"), 0) as AudioEffectLowPassFilter
	_score.stream_count = LAYERS.size()
	for i in LAYERS.size():
		var stem := load("res://assets/audio/bgm_layer_%s.wav" % LAYERS[i]) as AudioStreamWAV
		# Explicit sample points keep the generator independent of editor import settings.
		stem.loop_begin = 0
		stem.loop_end = roundi(stem.get_length() * stem.mix_rate)
		stem.loop_mode = AudioStreamWAV.LOOP_FORWARD
		_score.set_sync_stream(i, stem)
		_score.set_sync_stream_volume(i, -60.0)
	_music.stream = _score
	# Mix through Godot on every platform. Web's sample path bypasses the
	# synchronized score, Chrono filter and SFX bus limiter.
	_music.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	_music.bus = &"BGM"
	add_child(_music)
	for id in SFX:
		_sounds[id] = load("res://assets/audio/sfx_%s.wav" % id)
	for i in 8:
		_sounds["chime_%d" % i] = load("res://assets/audio/sfx_chime_%d.wav" % i)
	for i in VOICES:
		var voice := AudioStreamPlayer.new()
		voice.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		voice.bus = &"SFX"
		add_child(voice)
		_voices.append(voice)


func _input(event: InputEvent) -> void:
	# Godot resumes the browser's AudioContext on input. Start all three
	# layers together on that same gesture and let it reach the menu too.
	if not _awaiting_gesture or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventMouseButton and event.button_index not in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
		return
	if event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventKey:
		_awaiting_gesture = false
		set_process_input(false)
		start_music()


func start_music() -> void:
	if not _awaiting_gesture and not _music.playing:
		_music.play()


func stop_all() -> void:
	_music.stop()
	for voice in _voices:
		voice.stop()


func _exit_tree() -> void:
	stop_all()
	if OS.has_feature("web"):
		return
	# The mixer consumes stop commands on its own thread. Give it two buffers
	# before the engine tears down AudioServer, including with the dummy driver.
	OS.delay_msec(clampi(ceili(2000.0 * AudioServer.get_output_latency()), 75, 180))


func set_music_mix(combat: float, boss: float) -> void:
	_target_mix = Vector3(1.0, clampf(combat, 0.0, 1.0), clampf(boss, 0.0, 1.0))


func set_chrono(amount: float) -> void:
	_chrono_target = clampf(amount, 0.0, 1.0)


func play_sfx(id: String, gain_db: float = 0.0) -> void:
	if _awaiting_gesture:
		return
	if not _sounds.has(id):
		push_error("Unknown SFX id '%s'" % id)
		return
	# Round robin only steals a voice if absolutely all slots are in use.
	for offset in VOICES:
		var index := (_next_voice + offset) % VOICES
		if not _voices[index].playing:
			_next_voice = index
			break
	var voice := _voices[_next_voice]
	_next_voice = (_next_voice + 1) % VOICES
	voice.stream = _sounds[id]
	voice.volume_db = float(LEVEL_DB.get(id, -8.0)) + gain_db
	voice.play()


func _process(delta: float) -> void:
	var real_delta := minf(0.1, delta / maxf(Engine.time_scale, 0.001))
	if _music.playing and _mix != _target_mix:
		for i in LAYERS.size():
			_mix[i] = move_toward(_mix[i], _target_mix[i], real_delta * 1.9)
			var db := float(LAYER_DB[i]) + linear_to_db(maxf(_mix[i], 0.0001))
			_score.set_sync_stream_volume(i, maxf(-60.0, db))
	if _chrono != _chrono_target:
		_chrono = move_toward(_chrono, _chrono_target, real_delta * 9.0)
		_low_pass.cutoff_hz = 20000.0 * pow(950.0 / 20000.0, _chrono)

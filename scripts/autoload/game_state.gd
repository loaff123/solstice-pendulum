extends Node

const Run := preload("res://scripts/game/pendulum_run.gd")
const Store := preload("res://scripts/autoload/profile_store.gd")
const Veil := preload("res://scripts/ui/veil.gd")
const TITLE := "res://scenes/ui/title_screen.tscn"
const ARENA := "res://scenes/game/arena.tscn"
const FADE := 0.14
signal changed
var run: Run
var profile := Store.DEFAULT.duplicate()
var save_path := ""
var shake_enabled: bool:
	get: return profile.screen_shake
var busy := false
var start_endless := false
var _veil := Veil.new()
var last_save_error := OK

func _ready() -> void:
	# GLES3 has no 2D MSAA. Enable it only on the desktop rendering device.
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		get_viewport().msaa_2d = Viewport.MSAA_2X
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	layer.add_child(_veil)
	_veil.hide()
	# A custom SceneTree (--script) must opt into a test file explicitly.
	use_profile("user://save.json" if get_tree().get_script() == null else "")

func use_profile(path: String) -> void:
	save_path = path
	profile = Store.read(path)
	Localization.set_language(profile.language)
	for key in Store.BUSES:
		_apply_bus(key)
	changed.emit()

func _apply_bus(key: String) -> void:
	var bus := AudioServer.get_bus_index(Store.BUSES[key])
	var gain: float = profile[key]
	AudioServer.set_bus_volume_db(bus,linear_to_db(maxf(0.0001,gain)))
	AudioServer.set_bus_mute(bus,gain == 0)

func persist() -> void:
	last_save_error = Store.write(save_path, profile)
	if last_save_error != OK:
		push_warning("Profile could not be saved (%s)." % error_string(last_save_error))
	changed.emit()

func set_volume(key: String, fraction: float) -> void:
	if key not in Store.BUSES or not is_finite(fraction):
		return
	var value := snappedf(clampf(fraction,0,1),0.01)
	if is_equal_approx(value,profile[key]):
		return
	profile[key] = value
	_apply_bus(key)
	persist()

func toggle_language() -> void:
	Localization.toggle()
	profile.language = Localization.language
	persist()

func toggle_shake() -> void:
	profile.screen_shake = not profile.screen_shake
	persist()

func record(score: int, wave: int, victory: bool) -> bool:
	var improved: bool = score > profile.best_score or wave > profile.best_wave
	if improved or victory:
		profile.best_score = maxi(profile.best_score,score)
		profile.best_wave = maxi(profile.best_wave,wave)
		profile.victories += int(victory)
		persist()
	return improved

func begin_run() -> Run:
	run = Run.new(get_tree())
	return run

func go_arena(endless: bool) -> void:
	if not busy:
		start_endless = endless
		_transition(ARENA)

func go_title() -> void:
	if not busy:
		start_endless = false
		_transition(TITLE)

func quit_game() -> void:
	if not busy:
		_transition("")

func _fade(alpha: float) -> void:
	var tween := create_tween().set_ignore_time_scale(true)
	tween.tween_property(_veil,"modulate:a",alpha,FADE).set_trans(Tween.TRANS_SINE)
	await tween.finished

func _transition(path: String) -> void:
	busy = true
	Engine.time_scale = 1.0
	_veil.modulate.a = 0
	_veil.show()
	await _fade(1)
	if path.is_empty():
		get_tree().quit()
		return
	var err := get_tree().change_scene_to_file(path)
	if err == OK:
		await get_tree().scene_changed
	else:
		push_error("Could not open %s (%s)" % [path,error_string(err)])
	await _fade(0)
	_veil.hide()
	busy = false

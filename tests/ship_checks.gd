extends RefCounted
## Integration checks use real scene changes and the same UI hit targets the
## player sees. Scripted trees opt into an isolated, disposable profile.
const Store := preload("res://scripts/autoload/profile_store.gd")
const Pilot := preload("res://tests/live_campaign.gd")
const STEP := 1.0/120.0
var suite
var state
var audio
var lang
var path: String

func _key(code: Key) -> void:
	var key := InputEventKey.new()
	key.keycode = code
	key.physical_keycode = code
	key.pressed = true
	suite.current_scene._unhandled_input(key)

func _mouse(at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.pressed = down
	event.position = at
	event.button_index = MOUSE_BUTTON_LEFT
	suite.current_scene._unhandled_input(event)

func _click(at: Vector2) -> void:
	_mouse(at,true)
	_mouse(at,false)

func _point(at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	suite.current_scene._unhandled_input(motion)

func _transition(destination: String) -> void:
	var prior = suite.current_scene
	suite._ok(state.busy and state._veil.visible, "fade locks input")
	if destination == state.ARENA:
		# A real scene change constructs a normal interactive arena. Take over
		# its simulation clock before the first post-veil physics frame.
		suite.scene_changed.connect(_freeze_clock, CONNECT_ONE_SHOT)
	for i in 500:
		if not state.busy:
			break
		await suite.process_frame
	suite._ok(not is_instance_valid(prior), "outgoing scene freed")
	suite._ok(not state.busy and not state._veil.visible and suite.current_scene.scene_file_path == destination,
		"fade reached " + destination)

func _freeze_clock() -> void:
	suite.current_scene.set_physics_process(false)
	suite.current_scene.campaign._rng.seed = 7781

func _cue(id: String) -> bool:
	return audio._voices[audio._next_voice - 1].stream == audio._sounds[id]

func _refuse_rename(source: String, destination: String) -> Error:
	suite._ok(source == path + ".tmp" and destination == path and
		Store.read(source).best_score == 9012 and Store.read(destination).best_score == 9000,
		"Replacement starts with a complete staged profile and intact prior save")
	return ERR_UNAVAILABLE

func _profile_checks() -> void:
	var base := ProjectSettings.globalize_path("res://qa_screenshots/")
	DirAccess.make_dir_recursive_absolute(base)
	path = base.path_join("profile_%s_%s.json" % [OS.get_process_id(),Time.get_ticks_usec()])
	state.use_profile(path)
	suite._ok(state.profile == Store.DEFAULT and not FileAccess.file_exists(path), "first launch defaults, no file yet")
	for bad in ["", "{bad json", "null", "[42]", '{"language": 4,"screen_shake":"true","best_wave":-1}']:
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_string(bad)
		file.close()
		state.use_profile(path)
		suite._ok(state.profile == Store.DEFAULT, "invalid JSON or schema recovers defaults")
	state.set_volume("master_volume",0.4)
	state.set_volume("bgm_volume",0.65)
	state.set_volume("sfx_volume",0.75)
	state.toggle_language()
	state.toggle_shake()
	suite._ok(state.record(8901,5,true) and not state.record(320,2,false), "best score and wave don't regress")
	suite._ok(state.record(90,6,false) and state.record(9000,1,false), "either best can improve independently")
	var expected: Dictionary = state.profile.duplicate()
	state.use_profile("")
	state.use_profile(path)
	suite._ok(state.last_save_error == OK and state.profile.size() == 8 and not FileAccess.file_exists(path+".tmp"),
		"completed profile replacement")
	for id in Store.DEFAULT:
		suite._ok(is_same(state.profile[id],expected[id]) or state.profile[id] == expected[id],"profile round trip "+id)
	suite._ok(lang.language == "en" and not state.shake_enabled and state.profile.victories == 1 and
		state.profile.best_score == 9000 and state.profile.best_wave == 6,"loaded profile applied at runtime")
	expected.best_score = 9012
	suite._ok(Store.write(path,expected,false,_refuse_rename) == ERR_UNAVAILABLE and
		Store.read(path).best_score == 9000,"Desktop keeps prior save when rename fails")
	suite._ok(Store.write(path,expected,true,_refuse_rename) == OK and
		Store.read(path) == expected and not FileAccess.file_exists(path+".tmp"),
		"Web falls back to a real direct write and removes staging file")
	state.use_profile("")
	suite._ok(DirAccess.remove_absolute(path)==OK, "remove isolated round trip file")
	state.use_profile(path)
	print("Profile · missing, malformed, wrong types, eight fields, independent records, Web rename fallback")

func _web_title(title) -> void:
	suite._ok(title.face.labels == ["start_run","endless","language_button","settings"],
		"Web menu omits Quit")
	for i in 4:
		suite._ok(title.face.hit(title.button_center(i)) == i, "Web menu hit region %d" % i)
	suite._ok(title.face.hit(title.button_center(3)+Vector2(0,68)) == -1,"No hidden fifth hit target")
	_key(KEY_UP)
	suite._ok(title.selected == 3,"Web wraps upward to Settings")
	_key(KEY_ENTER)
	suite._ok(title.panel.visible and title.panel.mode == "settings","Last Web item opens settings")
	_key(KEY_ESCAPE)
	_key(KEY_DOWN)
	suite._ok(title.selected == 0,"Web wraps downward to Start Run")

func _settings(title) -> void:
	var panel = title.panel
	_key(KEY_DOWN)
	suite._ok(title.selected==1 and _cue("ui_hover"),"keyboard highlight and hover cue")
	_key(KEY_UP)
	_point(title.button_center(3))
	suite._ok(title.selected==3, "mouse highlight")
	_click(title.button_center(3))
	suite._ok(panel.visible and panel.mode=="settings" and _cue("ui_click"),"title settings opens")
	_key(KEY_LEFT)
	suite._ok(is_equal_approx(state.profile.master_volume,0.95),"slider keyboard adjustment")
	var values := [0.84,0.63,0.77]
	for i in 3:
		var id: String = panel.VOLUMES[i]
		_mouse(panel.slider_position(id,0.0),true)
		suite._ok(AudioServer.is_bus_mute(i),"0 percent mute "+id)
		_point(panel.slider_position(id,1.0))
		suite._ok(not AudioServer.is_bus_mute(i) and is_zero_approx(AudioServer.get_bus_volume_db(i)),"100 percent "+id)
		_mouse(panel.slider_position(id,values[i]),false)
		suite._ok(is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(i)),values[i]), "live slider "+id)
	_click(panel.button_center("language"))
	_click(panel.button_center("shake"))
	suite._ok(lang.language=="en" and not state.shake_enabled and panel.visible,"live title settings")
	_key(KEY_ESCAPE)
	suite._ok(not panel.visible,"return from settings")
	var saved := Store.read(path)
	suite._ok(saved.language=="en" and not saved.screen_shake and is_equal_approx(saved.bgm_volume,0.63),
		"persist UI changes")
	_click(title.button_center(2))
	suite._ok(lang.language=="zh" and Store.read(path).language=="zh","title language saved")
	print("Settings · mouse, keyboard, slider drag, mute, live language, persistence")

func _pause(arena) -> void:
	arena.effects.kick_camera(Vector2.LEFT,1.0)
	suite._ok(arena.effects.camera_offset(1.0)==Vector2.ZERO and arena.effects.trauma==0,"disabled shake rejects trauma")
	var hp: int = arena.run.hp
	var t: float = arena.run.clock
	var p = arena.panel
	_click(Vector2(arena.hud.size.x-53,51))
	for i in 60:
		arena.advance(STEP,Vector2.LEFT)
		audio._process(STEP)
	suite._ok(arena.suspended and p.visible and p.mode=="pause" and Engine.time_scale==1.0 and arena.run.hp==hp
		and arena.run.clock==t,"HUD pause freezes world")
	suite._ok(absf(audio._low_pass.cutoff_hz-950.0)<1,"pause filter")
	_click(p.button_center("shake"))
	_click(p.button_center("language"))
	suite._ok(lang.language=="en" and state.shake_enabled and Store.read(path).screen_shake,"live pause changes")
	_click(p.button_center("resume"))
	arena.effects.kick_camera(Vector2.LEFT,1.0)
	suite._ok(not arena.suspended and not p.visible and arena.effects.camera_offset(1.0).length()>0,"resume and shake")
	for i in 45:
		audio._process(STEP)
	suite._ok(is_equal_approx(audio._low_pass.cutoff_hz,20000),"resumed audio")

func _timing(arena) -> void:
	var mote = arena.spawn_enemy("mote",Vector2(235,0))
	mote.take_pulse(50,0,Vector2.ZERO)
	suite._ok(is_equal_approx(arena._hitstop,0.035) and _cue("enemy_shatter"),"35 ms kill cue")
	suite._ok(arena.effects.effects.any(func(f): return f.kind==&"chip"),"glass shards emitted")
	var guard = arena.spawn_enemy("golem",Vector2(-200,0))
	guard.take_pendulum_hit(40,true,Vector2.DOWN)
	suite._ok(is_equal_approx(arena._hitstop,0.055) and arena.words.words.back().emphasis=="crit","55 ms critical inscription")
	var boss = arena.spawn_boss()
	boss.take_pulse(320,0,Vector2.ZERO)
	suite._ok(is_equal_approx(arena._hitstop,0.075) and _cue("boss_phase"),"75 ms fracture cue")
	print("Feedback · warm pause, shake gate, glass, inscriptions, 35 / 55 / 75 ms hitstop")

func check(harness) -> bool:
	suite = harness
	state = suite.root.get_node("GameState")
	audio = suite.root.get_node("AudioManager")
	lang = suite.root.get_node("Localization")
	_profile_checks()
	var title = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	title.web_mode = true
	suite.root.add_child(title)
	suite.current_scene = title
	suite._ok(title.scene_file_path==state.TITLE and audio._target_mix==Vector3.RIGHT,"ambient title main scene")
	_web_title(title)
	_settings(title)
	_click(title.button_center(0))
	await _transition(state.ARENA)
	var arena = suite.current_scene
	suite._ok(arena.campaign.wave==1 and audio._target_mix==Vector3(1,1,0),"campaign starts on wave one")
	_pause(arena)
	arena.automated = true
	print("Live campaign · title → combat via player actions → four drafts → boss")
	var won := await Pilot.new().play(suite,arena)
	suite._ok(won,"campaign completed through live play")
	if not won:
		return false
	var summary: Dictionary = arena.panel.stats
	suite._ok(arena.panel.visible and arena.panel.mode=="victory" and summary.new_best and summary.waves_cleared==5
		and summary.relics.size()==4 and summary.backstabs>0 and summary.elapsed>0
		and summary.perfects==arena.run.perfects and summary.peak_chain==arena.run.peak_chain and
		summary.score==arena.run.score,"victory stats")
	suite._ok(Store.read(path).victories==1 and Store.read(path).best_wave==5 and audio._target_mix==Vector3.RIGHT,
		"victory saved with ambient music")
	arena.automated = false
	_key(KEY_ENTER)
	suite._ok(arena.campaign.track and arena.campaign.wave==6 and arena.run.relics.size()==4 and
		not arena.panel.visible, "victory continues to Endless")
	_key(KEY_P)
	_click(arena.panel.button_center("title"))
	await _transition(state.TITLE)
	title = suite.current_scene
	suite._ok(audio._target_mix==Vector3.RIGHT and lang.language=="en" and Store.read(path).best_wave==6,
		"title restored with updated record")
	if not OS.has_feature("web"):
		_key(KEY_UP)
		suite._ok(title.face.labels.size()==5 and title.selected==4 and title.face.labels[4]=="quit_game"
			and title.face.hit(title.button_center(4))==4, "Desktop retains Quit and five-button navigation")
		_key(KEY_DOWN)
	_key(KEY_DOWN)
	_key(KEY_ENTER)
	await _transition(state.ARENA)
	arena = suite.current_scene
	suite._ok(arena.campaign.wave==6 and arena.campaign.track and arena.run.relics.is_empty(),"direct Endless starts clean")
	_key(KEY_ESCAPE)
	_click(arena.panel.button_center("restart"))
	await _transition(state.ARENA)
	arena = suite.current_scene
	suite._ok(arena.campaign.wave==6 and not arena.suspended and arena.run.hp==5,"restart retains Endless mode")
	arena.run.invulnerable = 0
	arena.run.hp = 1
	arena.run.hurt()
	for i in 14:
		arena.advance(STEP,Vector2.ZERO)
	suite._ok(arena.panel.mode=="defeat" and _cue("defeat") and not arena.panel.stats.new_best and
		arena.panel.stats.waves_cleared==0 and audio._target_mix==Vector3.RIGHT,"defeat cue, stats and ambient mix")
	_click(arena.panel.button_center("retry"))
	await _transition(state.ARENA)
	arena = suite.current_scene
	suite._ok(arena.run.hp==5 and state.profile.victories==1,"retry resets health, victory counted once")
	_timing(arena)
	_key(KEY_ESCAPE)
	_click(arena.panel.button_center("title"))
	await _transition(state.TITLE)
	suite.unload_current_scene()
	await suite.process_frame
	await suite.process_frame
	suite._ok(suite.current_scene==null and suite.get_nodes_in_group(&"foes").is_empty(),"teardown")
	state.use_profile("")
	suite._ok(DirAccess.remove_absolute(path)==OK, "isolated navigation file removed")
	print("Navigation · victory → Endless → pause → title → direct Endless → restart → defeat → retry → title")
	return true

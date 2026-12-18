extends SceneTree
## No editor plugins, input devices, fixtures on disk or external test framework.
const Run := preload("res://scripts/game/pendulum_run.gd")
const Optics := preload("res://scripts/game/ricochet.gd")
const STEP := 1.0 / 120.0
var checks := 0
var failures := 0

# Passive instruments exercise the same collision groups used by live combat.
class Probe extends Node2D:
	var hit_radius := 7.0
	var hits := 0
	var pulses := 0
	var power := 0.0
	var crit := false
	var stun := 0.0
	var knockback := Vector2.ZERO
	var shattered := false
	var attracted := false

	func take_pendulum_hit(damage: float, returning: bool, _direction: Vector2) -> void:
		hits += 1
		power = damage
		crit = returning

	func take_pulse(damage: float, duration: float, force: Vector2) -> void:
		pulses += 1
		power = damage
		stun = duration
		knockback = force

	func shatter() -> void:
		shattered = true

	func attract(_point: Vector2) -> void:
		attracted = true

func _probe(group: StringName, point: Vector2) -> Probe:
	var actor := Probe.new()
	root.add_child(actor)
	actor.position = point
	actor.add_to_group(group)
	return actor

func _initialize() -> void:
	_run.call_deferred()

func _ok(value: bool, description: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL ", description)

func _steps(run: Run, count: int, move := Vector2.ZERO) -> void:
	for i in count:
		run.tick(STEP, move)

func _throw(run: Run, direction: Vector2) -> void:
	run.aim_at(run.player + direction * 250)
	run.begin_aim()
	run.launch()

func _physics() -> void:
	var wall := Optics.cast(Vector2.ZERO, Vector2.RIGHT, [])
	_ok(wall.point == Vector2(446,0) and wall.direction == Vector2.LEFT, "rim minus ball radius")
	var bell := Optics.cast(Vector2.ZERO, Vector2.RIGHT, [Vector2(176,0)])
	_ok(bell.point == Vector2(133,0) and bell.direction == Vector2.LEFT, "front bell contact")
	var grazing := Optics.cast(Vector2(0,43), Vector2.RIGHT, [Vector2(160,0)])
	_ok(grazing.bell == -1, "tangent does not double-hit")
	var near := Optics.cast(Vector2(444,0), Vector2.RIGHT, [])
	_ok(is_equal_approx(near.distance, 2.0), "muzzle against rim")
	var flush := Run.new()
	flush.player = Vector2(264.11865,186.82951)
	flush.aim = Vector2(0.50521064,-0.86299604).normalized()
	flush.begin_aim()
	flush.launch()
	_steps(flush,1)
	_ok(flush.bell_wait[1] > 0 and flush.chain == 3, "close glancing launch on bell surface")
	var worst := 0.0
	for sample in 72:
		var run := Run.new()
		var contacts: Array[Vector2] = []
		var notes: Array[int] = []
		run.event.connect(func(kind, at, amount):
			if kind == &"bounce":
				contacts.append(at)
			if kind == &"note":
				notes.append(amount))
		run.player = Vector2.from_angle(0.38 * sample) * (330.0 if sample % 2 == 0 else 80.0)
		run.aim = Vector2.from_angle(sample * TAU / 72.0)
		run.begin_aim()
		var path := run.preview()
		var hit := Optics.cast(run.player, run.aim, run.bells)
		_ok(is_equal_approx(hit.direction.length(),1.0) and
			absf(run.aim.dot(hit.normal) + hit.direction.dot(hit.normal)) < 0.0001, "elastic oblique reflection %d" % sample)
		run.launch()
		for i in 265:
			run.tick(STEP, Vector2.ZERO)
			if contacts.size() >= 2:
				break
		_ok(contacts.size() >= 2 and notes.slice(0,2) == [0,1], "actual contact and chime count %d" % sample)
		for i in mini(2, contacts.size()):
			worst = maxf(worst, contacts[i].distance_to(path[i+1]))
	_ok(worst < 0.05, "preview and live trajectory differ by %f px" % worst)
	print("Ricochet · 72 two-bounce throws, max preview error %.6f px" % worst)

func _chain_and_time() -> void:
	var run := Run.new()
	var ladder := [1,2,3,4,5,6,8,10,12,12]
	for i in ladder.size():
		_ok(run.chain == ladder[i], "chain rung %d" % i)
		var expected := 24.0 * (1.0 + 0.24 * mini(8, ladder[i] - 1))
		_ok(is_equal_approx(run.damage(), expected), "damage on rung %d" % i)
		run.advance_chain(1)
	_ok(run.peak_chain == 12 and run.score > 0, "chain cap and score")
	run.begin_aim()
	_steps(run, 120)
	_ok(is_equal_approx(run.focus,0.8) and is_equal_approx(run.scale_factor,0.22), "real-time focus and slow motion")
	_steps(run, 112)
	_ok(is_zero_approx(run.focus) and is_equal_approx(run.scale_factor,1.0), "exhausted focus restores speed")
	run.launch()
	_steps(run, 120)
	_ok(is_equal_approx(run.focus,0.75), "real-time recharge")
	_steps(run, 144)
	_ok(run.state == Run.State.ANCHORED, "2.2 second flight cap")
	_steps(run, 383)
	_ok(run.state == Run.State.ANCHORED, "anchor remains before 3.2 seconds")
	_steps(run, 1)
	_ok(run.state == Run.State.RECALLING, "timed auto recall")
	_steps(run, 130)
	_ok(run.state == Run.State.ORBITING and run.perfects == 0 and not run.try_catch(), "missed catch")
	_ok(absf(run.player.distance_to(run.ball)-34.0) < 0.001, "orbit radius")
	run.player = Vector2(440,0)
	_throw(run, Vector2.RIGHT)
	run.bounces = 1
	_steps(run,1)
	_ok(run.state == Run.State.ANCHORED and run.ball == Vector2(446,0), "last bounce anchors on contact")
	run.recall()
	_ok(run.catch_left > 0.0, "near-field anchor recall")
	print("Harmonic ladder · focus · anchor and auto recall")

func _movement() -> void:
	var run := Run.new()
	var diagonal := Vector2(1,1)
	_steps(run, 20, diagonal)
	_ok(is_equal_approx(run.velocity.length(), 310), "diagonal speed clamped")
	_steps(run, 20)
	_ok(run.velocity == Vector2.ZERO, "friction stops movement")
	var start := run.player
	run.dash(Vector2.RIGHT)
	_steps(run, 20)
	_ok(absf(run.player.distance_to(start) - 175.0) < 0.01, "dash travel")
	_ok(run.ghosts == 4 and run.dash_charges == 1 and not run.hurt(), "four afterimages and i-frames")
	_steps(run, 8)
	_ok(run.hurt() and not run.hurt() and run.hp == 4, "post-dash vulnerability and damage grace")
	run.dash(Vector2.LEFT)
	_steps(run, 21)
	run.dash(Vector2.UP)
	_ok(run.dash_charges == 0 and run.dash_left == 0, "third dash suppressed")
	_steps(run, 83)
	_ok(run.dash_charges == 1, "first 1.10 second refill")
	_steps(run, 132)
	_ok(run.dash_charges == 2, "second 1.10 second refill")
	_steps(run, 300, Vector2.DOWN)
	_ok(run.player.length() <= 444.001, "cannot leave the arena")
	print("Movement · two dash charges · silhouettes · invulnerability")

func _bells() -> void:
	var run := Run.new(self)
	var at := run.bells[0]
	var target := _probe(&"foes", at + Vector2(130,0))
	var far := _probe(&"foes", at + Vector2(150,0))
	_throw(run, Vector2.UP)
	for i in 60:
		_steps(run,1)
		if run.bell_wait[0] > 0.0:
			break
	_ok(run.bounces == 6 and run.chain == 3 and run.heading == Vector2.DOWN, "bell reflects, +2 bounces, +2 chain")
	_ok(target.power == 22.0 and target.pulses == 1 and target.stun == 0.95 and far.pulses == 0, "135 px bell stun")
	_ok(not run._bell(0) and target.pulses == 1, "no double bell")
	_steps(run, 179)
	_ok(not run._bell(0), "bell still cooling down")
	_steps(run, 2)
	_ok(run._bell(0) and target.pulses == 2, "bell resets after 1.5 seconds")
	var back := Run.new(self)
	back.ball = at + Vector2(0,-110)
	back.state = Run.State.ANCHORED
	back.recall()
	_steps(back, 15)
	_ok(back.chain == 3 and back.bounces == 6 and target.pulses == 3, "recall strikes a bell once while piercing")
	var muted := Run.new(self)
	muted.bell_wait[0] = 1.0
	_throw(muted, Vector2.UP)
	_steps(muted, 35)
	_ok(muted.heading == Vector2.DOWN and muted.chain == 1 and muted.bounces == 3 and target.pulses == 3, "muted bell still reflects without rewards")
	target.free()
	far.free()
	print("Sanctuary Bell · cooldown · area stun · return strikes")

func _sweep_and_catch() -> void:
	var run := Run.new(self)
	_throw(run, Vector2.RIGHT)
	_steps(run, 34)
	var origin := run.ball
	var first := _probe(&"foes", origin - Vector2(70,0))
	var second := _probe(&"foes", origin - Vector2(142,0))
	var orb := _probe(&"hostile_orbs", origin - Vector2(121,0))
	var mote := _probe(&"essence", origin + Vector2(-78,57))
	run.recall()
	_ok(not run.try_catch(), "cannot catch early")
	_steps(run, 1)
	_ok(absf(origin.distance_to(run.ball) - 1320 * STEP) < 0.005, "1320 px/s recall")
	_steps(run, 15)
	_ok(first.hits == 1 and second.hits == 1 and first.crit and second.crit, "continuous multi-target pierce")
	_ok(is_equal_approx(first.power,39.6) and second.power > first.power, "1.65x crit and chain gain")
	_ok(orb.shattered and mote.attracted, "crescent erased and mote drawn in")
	var pos := run.ball
	_steps(run, 1, Vector2.UP)
	_ok(run.ball.is_equal_approx(pos.move_toward(run.player, 1320 * STEP)), "homing uses live player position")
	for i in 100:
		_steps(run, 1, Vector2.UP)
		if run.catch_left > 0:
			break
	_ok(run.ball.distance_to(run.player) <= 64 and run.catch_left == Run.CATCH_TIME, "catch threshold")
	_steps(run, 28)
	var close := _probe(&"foes", run.player + Vector2(90,0))
	var close_orb := _probe(&"hostile_orbs", run.player + Vector2(0,-153))
	var far_orb := _probe(&"hostile_orbs", run.player + Vector2(0,-165))
	run.focus = 0.5
	run.dash_charges = 0
	_ok(run.try_catch() and not run.try_catch(), "perfect on last tick, only once")
	_ok(close.power == 20 and close.knockback.length() > 0 and close_orb.shattered and not far_orb.shattered, "solar 155 px pulse")
	_ok(run.perfects == 1 and run.dash_charges == 1 and is_equal_approx(run.focus,0.95), "refund and stat")
	_throw(run, Vector2.UP)
	_ok(run.charged and run.bounces == 5 and is_equal_approx(run.speed,1323) and
		is_equal_approx(run.damage(),31.2), "charged throw speed, bounces and power")
	run.recall()
	_steps(run, 55)
	_throw(run, Vector2.UP)
	_ok(not run.charged and run.bounces == 4 and run.speed == 980, "charge consumed once")
	for node in [first, second, orb, mote, close, close_orb, far_orb]:
		node.free()
	var quick := Run.new(self)
	_throw(quick,Vector2.RIGHT)
	quick.recall()
	var final_target := _probe(&"foes",quick.player + Vector2(20,0))
	_ok(quick.try_catch() and final_target.hits == 1 and final_target.crit and final_target.pulses == 1, "early catch finishes the cleave before pulsing")
	final_target.free()
	var timeout := Run.new()
	_throw(timeout, Vector2.RIGHT)
	timeout.recall()
	_steps(timeout,29)
	_ok(not timeout.try_catch() and timeout.state == Run.State.ORBITING, "catch closes after 240 ms")
	_throw(timeout, Vector2.RIGHT)
	timeout.recall()
	_ok(timeout.try_catch(), "fresh window after a miss")
	_ok(timeout.score == 0, "an immediate unchained catch cannot farm score")
	_steps(timeout,313)
	_throw(timeout, Vector2.RIGHT)
	_ok(not timeout.charged, "unused solar charge expires")
	print("Recall · live homing · multi-hit pierce · Solar Chime · timing boundaries")

func _localization() -> void:
	var lang := root.get_node("Localization")
	_ok(lang.language == "zh", "default language")
	var zh: Dictionary = lang.STRINGS.zh
	var en: Dictionary = lang.STRINGS.en
	_ok(zh.size() == en.size() and zh.has_all(en.keys()) and en.has_all(zh.keys()), "language parity")
	var required := "×·—→《》…！：，。、%ⅠⅡⅢⅣⅤⅥⅦⅧⅨⅩⅪⅫ"
	for cp in range(32,127):
		required += String.chr(cp)
	for code in ["en", "zh"]:
		lang.set_language(code)
		for key in zh:
			var value: String = lang.get_text(key)
			_ok(value != key and not value.strip_edges().is_empty(), code+" translates "+key)
			required += value
	var unique := {}
	for i in required.length():
		unique[required.unicode_at(i)] = true
	for style in ["serif","sans"]:
		var font: Font = lang.get(style)
		var path := "res://assets/fonts/noto_%s_sc.ttf" % style
		_ok(font is FontFile and font.resource_path == path and font.fallbacks.is_empty()
			and not font.allow_system_fallback, style + " bundled with no OS fallback")
		for cp in unique:
			_ok(font.has_char(cp), "%s missing U+%04X" % [style,cp])
	print("Embedded fonts · ", unique.size(), " distinct glyphs per face")
	print("Localization · ", zh.size(), " keys per language, ", lang.serif.get_font_name(), " / ", lang.sans.get_font_name())

func _input_and_scene() -> void:
	var arena = load("res://scenes/game/arena.tscn").instantiate()
	arena.practice = true
	root.add_child(arena)
	var run: Run = arena.run
	var audio := root.get_node("AudioManager")
	_ok(AudioServer.get_bus_name(0) == "Master" and AudioServer.get_bus_name(1) == "BGM" and
		AudioServer.get_bus_name(2) == "SFX", "audio bus order")
	var filter := AudioServer.get_bus_effect(1,0) as AudioEffectLowPassFilter
	_ok(filter != null and AudioServer.get_bus_effect(2,0) is AudioEffectLimiter, "BGM sweep and SFX limiter")
	_ok(audio._music.playing and audio._music.bus == &"BGM" and audio._score.stream_count == 3, "synchronized score starts")
	for i in 3:
		var track: AudioStreamWAV = audio._score.get_sync_stream(i)
		_ok(track.loop_mode == AudioStreamWAV.LOOP_FORWARD and track.loop_end == 1568000
			and track.format == AudioStreamWAV.FORMAT_QOA, "exact QOA loop on stem %d" % i)
	for pair in [["move_left",KEY_LEFT],["move_right",KEY_RIGHT],["move_up",KEY_UP],["move_down",KEY_DOWN],["dash",KEY_SHIFT]]:
		var key := InputEventKey.new()
		key.keycode = pair[1]
		key.pressed = true
		_ok(key.is_action_pressed(pair[0]), "mapped "+key.as_text())
	_ok(arena.bells.size() == 3 and arena.gears.size() == 2 and root.use_hdr_2d, "arena composition and HDR")
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.pressed = true
	arena._unhandled_input(mouse)
	for i in 40:
		arena.advance(STEP, Vector2.ZERO)
		audio._process(STEP * Engine.time_scale)
	_ok(run.aiming and is_equal_approx(Engine.time_scale,0.22) and arena.chrono.visible and
		absf(filter.cutoff_hz - 950) < 1, "LMB time, screen and audio")
	mouse.pressed = false
	arena._unhandled_input(mouse)
	for i in 18:
		arena.advance(STEP,Vector2.ZERO)
		audio._process(STEP * Engine.time_scale)
	_ok(run.state == Run.State.FLYING and Engine.time_scale == 1.0 and
		is_equal_approx(filter.cutoff_hz,20000), "launch restores motion and filter")
	mouse.button_index = MOUSE_BUTTON_RIGHT
	mouse.pressed = true
	arena._unhandled_input(mouse)
	_ok(run.state == Run.State.RECALLING, "RMB recalls")
	for i in 60:
		arena.advance(STEP, Vector2.ZERO)
		if run.catch_left > 0:
			break
	var catch_key := InputEventKey.new()
	catch_key.physical_keycode = KEY_SPACE
	catch_key.pressed = true
	arena._unhandled_input(catch_key)
	_ok(run.perfects == 1 and run.dash_charges == 2, "Space catch has priority over dash")
	for code in [KEY_E, KEY_L, KEY_P, KEY_ESCAPE, KEY_W, KEY_A, KEY_S, KEY_D]:
		var input_key := InputEventKey.new()
		input_key.physical_keycode = code
		input_key.keycode = code
		input_key.pressed = true
		var map := {KEY_E:"recall", KEY_L:"language", KEY_P:"pause", KEY_ESCAPE:"pause",
				KEY_W:"move_up", KEY_A:"move_left", KEY_S:"move_down", KEY_D:"move_right"}
		_ok(input_key.is_action_pressed(map[code]), "mapped physical "+input_key.as_text())
		if code == KEY_P or code == KEY_ESCAPE:
			arena._unhandled_input(input_key)
			_ok(arena.suspended == (code == KEY_P), "pause/resume toggle")
	arena.free()
	print("Scene · mapped inputs · synchronized loops · filter sweep · time-scale reset")

func _mixer() -> void:
	# Measure only the game's own post-effect buses. Dummy output also mixes.
	var audio := root.get_node("AudioManager")
	audio.stop_all()
	await create_timer(0.10).timeout
	var captures: Array[AudioEffectCapture] = []
	for bus in [1, 2, 0]:
		var tap := AudioEffectCapture.new()
		tap.buffer_length = 1.2
		AudioServer.add_bus_effect(bus, tap)
		captures.append(tap)
	audio.start_music()
	audio.set_music_mix(1.0,1.0)
	await create_timer(0.34).timeout
	for i in 8:
		audio.play_sfx("chime_%d" % i)
	audio.play_sfx("bell_sanctuary")
	audio.play_sfx("perfect_catch")
	await create_timer(0.34).timeout
	var buses := [1, 2, 0]
	for i in buses.size():
		var tap := captures[i]
		var frames := tap.get_frames_available()
		var peak := 0.0
		var energy := 0.0
		for sample in tap.get_buffer(frames):
			peak = maxf(peak, maxf(absf(sample.x),absf(sample.y)))
			energy += sample.length_squared()
		var rms := sqrt(energy / maxf(1.0, 2.0 * frames))
		var bus: int = buses[i]
		var label := AudioServer.get_bus_name(bus)
		_ok(frames > 1024 and rms > 0.0005 and is_finite(peak), "audible mix "+label)
		if bus == 0:
			_ok(peak < 1.0, "master holds simultaneous chimes below clipping")
		print("Mixer · %s  RMS %.2f dBFS  peak %.4f" % [label, linear_to_db(rms), peak])
		AudioServer.remove_bus_effect(bus, AudioServer.get_bus_effect_count(bus)-1)
	audio.stop_all()

func _obstacles(arena) -> void:
	var run: Run = arena.run
	var audio := root.get_node("AudioManager")
	_throw(run,Vector2.RIGHT)
	for i in 9:
		run._note(run.suns[0])
		_ok(audio._voices[audio._next_voice - 1].stream == audio._sounds["chime_%d" % mini(7,i)],
			"Ricochet notes ascend and hold at A5")
	run.advance_chain(3)
	arena.advance(STEP,Vector2.ZERO)
	_ok(run.chain == 4 and audio._target_mix == Vector3(1,1,0), "chain x4 keeps two stems")
	run.advance_chain(1)
	arena.advance(STEP,Vector2.ZERO)
	_ok(run.chain == 5 and audio._target_mix == Vector3.ONE, "chain x5 surges to boss intensity")
	run.reset_weapons()
	run.player = Vector2.ZERO
	run.pillars = PackedVector2Array([Vector2(160,0)])
	_steps(run,105,Vector2.RIGHT)
	_ok(run.player.is_equal_approx(Vector2(111,0)), "pillar radius 33 plus player 16")
	run.dash(Vector2.RIGHT)
	_steps(run,21)
	_ok(run.player.is_equal_approx(Vector2(111,0)), "dash cannot tunnel through pillar")
	run.velocity = Vector2.ZERO
	for degrees in [-16,-8,0,8,16]:
		run.reset_weapons()
		run.player = Vector2.ZERO
		var dir := Vector2.from_angle(deg_to_rad(degrees))
		run.aim_at(dir*300)
		run.begin_aim()
		var path := run.preview()
		_ok(absf(path[1].distance_to(run.pillars[0])-47.0)<0.001, "pillar preview radius")
		var banks := PackedVector2Array()
		var record := func(kind: StringName, at: Vector2, _amount: int) -> void:
			if kind == &"bounce":
				banks.append(at)
		run.event.connect(record)
		run.launch()
		_steps(run,120)
		run.event.disconnect(record)
		_ok(banks.size() >= 2 and banks[0].distance_to(path[1]) < 0.002 and banks[1].distance_to(path[2]) < 0.002,
			"both pillar-path reflections agree at %d degrees" % degrees)
	run.pillars.clear()
	run.reset_weapons()
	run.player = Vector2.ZERO
	var mote = arena.spawn_enemy("mote",Vector2(178,0))
	_throw(run,Vector2.RIGHT)
	_steps(run,24)
	var essence = get_first_node_in_group(&"essence")
	_ok(mote.dead and essence != null and not essence.attracted, "shatter leaves a score fragment")
	var initial_score := run.score
	run.recall()
	_steps(run,12)
	_ok(essence.attracted, "Snap Recall magnetizes the score fragment")
	for i in 55:
		arena.advance(STEP,Vector2.ZERO)
	_ok(run.score == initial_score + 10 and essence.is_queued_for_deletion(), "one fragment collected exactly once")
	for actor in ["golem", "boss"]:
		run.reset_weapons()
		run.player = Vector2(39 if actor == "golem" else 70,0)
		var mirror = arena.spawn_enemy("golem", Vector2.ZERO) if actor == "golem" else arena.spawn_boss()
		mirror.facing = Vector2.RIGHT
		var hp: float = mirror.hp
		run.aim_at(Vector2.ZERO)
		run.begin_aim()
		var path := run.preview()
		run.launch()
		_steps(run,11)
		_ok(path[1] == run.player and path[2].is_equal_approx(Vector2(446,0)) and run.heading.x > 0.99,
			"inside %s shield the preview and launch agree" % actor)
		_ok(run.chain == 2 and run.bounces == 4 and hp == mirror.hp, "point-blank %s shield, no body damage" % actor)
		mirror.free()
	print("Obsidian Pillars · movement and casts · point-blank mirrors")

func _practice():
	var arena = load("res://scenes/game/arena.tscn").instantiate()
	arena.automated = true
	arena.practice = true
	root.add_child(arena)
	return arena

func _run() -> void:
	var state := root.get_node("GameState")
	_ok(state.save_path.is_empty(), "script entry ignores player data")
	state.use_profile("")
	var orphans := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	_physics()
	_chain_and_time()
	_movement()
	_bells()
	_sweep_and_catch()
	_localization()
	_input_and_scene()
	var test_scene = _practice()
	_obstacles(test_scene)
	test_scene.free()
	for module in ["enemy_checks","boss_checks","relic_checks","campaign_checks"]:
		var arena = _practice()
		var before := checks
		var path := "res://tests/%s.gd" % module
		if ResourceLoader.exists(path):
			var script = load(path)
			if script != null and script.can_instantiate():
				script.new().check(self,arena)
		_ok(checks > before, module + " executed")
		arena.free()
	var ship = await load("res://tests/ship_checks.gd").new().check(self)
	_ok(ship == true, "ship checks completed through live play")
	state.use_profile("")
	load("res://tests/audio_web_checks.gd").new().check(self)
	await _mixer()
	await process_frame
	await process_frame
	_ok(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) == orphans, "no leaked orphan nodes")
	print("PASS" if failures == 0 else "FAIL", " · ", checks, " assertions, ", failures, " failures")
	quit(0 if failures == 0 else 1)

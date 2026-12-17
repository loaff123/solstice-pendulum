extends SceneTree
## Run with a real rendering device. Only input and simulation time are scripted.
const Run := preload("res://scripts/game/pendulum_run.gd")
const DIR := "res://qa_screenshots/"
const STEP := 1.0 / 120.0
var arena
var run: Run
var failed := false
var saved: Array[String] = []

func _initialize() -> void:
	_capture.call_deferred()

func _step(frames: int, movement := Vector2.ZERO) -> void:
	for i in frames:
		arena.advance(STEP, movement)

func _require(ok: bool, context: String) -> void:
	if not ok:
		push_error("QA capture: " + context)
		failed = true

func _save(id: String) -> void:
	# Material changes, canvas draws and the viewport copy must all complete.
	for i in 3:
		await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	_require(frame != null and frame.get_size() == Vector2i(1280,720), "invalid render dimensions")
	if frame == null:
		return
	if frame.get_format() in [Image.FORMAT_RGBH, Image.FORMAT_RGBAH, Image.FORMAT_RGBF, Image.FORMAT_RGBAF]:
		# The swap chain encodes the HDR viewport for display. PNGs need
		# the same linear-light to sRGB transfer before 8-bit quantization.
		var output := Image.create(frame.get_width(), frame.get_height(), false, Image.FORMAT_RGB8)
		for y in frame.get_height():
			for x in frame.get_width():
				output.set_pixel(x, y, frame.get_pixel(x, y).linear_to_srgb())
		frame = output
	var path := DIR + id + ".png"
	_require(frame.save_png(path) == OK, "cannot write " + path)
	saved.append(id)
	print("CAPTURE ", id, "  ", frame.get_size(), "  time=", snappedf(run.age,0.001),
		"  chain=", run.chain, "  score=", run.score)

func _capture() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Capture requires a rendered viewport. Omit --headless.")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	root.size = Vector2i(1280,720)
	arena = load("res://scenes/game/arena.tscn").instantiate()
	arena.automated = true
	arena.practice = true
	root.add_child(arena)
	run = arena.run
	var lang := root.get_node("Localization")
	var extended := "--extended" in OS.get_cmdline_user_args()
	_step(329)
	await _save("m1_arena_idle")
	if extended:
		lang.set_language("en")
		arena.hud.queue_redraw()
		await _save("m1_arena_en")
		lang.set_language("zh")
	run.aim_at(run.bells[0] + Vector2(28,0))
	run.begin_aim()
	_step(96)
	var path := run.preview()
	_require(absf(path[1].distance_to(run.bells[0])-43.0) < 0.01 and
		absf(path[2].length()-446.0) < 0.01, "expected a bell then a rim reflection")
	_require(is_equal_approx(Engine.time_scale, 0.22), "chrono did not engage")
	await _save("m1_chrono_aim")
	run.launch()
	for i in 180:
		_step(1)
		if run.chain >= 3:
			break
	_require(run.bell_wait[0] > 0, "first bounce did not ring the bell")
	_step(18)
	if extended:
		await _save("m1_bell")
	for i in 120:
		_step(1)
		if run.chain >= 4:
			break
	_require(run.state == Run.State.FLYING and run.chain == 4, "second bounce missed")
	run.recall()
	for i in 120:
		_step(1)
		if run.catch_left > 0.0:
			break
	if extended:
		await _save("m1_catch")
	_require(run.try_catch(), "missed the catch window")
	_step(19)
	_require(run.perfects == 1 and run.solar_left > 0, "no solar charge")
	await _save("m1_recall_chime")
	if extended:
		run.dash(Vector2.LEFT)
		_step(18)
		await _save("m1_dash")
	arena.queue_free()
	await process_frame
	await process_frame
	await _m2(extended, lang)
	if extended:
		await _flank()
	for id in ["m1_arena_idle","m1_chrono_aim","m1_recall_chime","m2_combat_golem_shield",
			"m2_relic_draft","m2_boss_phase1","m2_boss_phase2"]:
		_require(id in saved, "missing frame " + id)
	arena.queue_free()
	await process_frame
	await process_frame
	print("FAIL capture" if failed else "PASS rendered M1 + M2 sequences")
	quit(1 if failed else 0)

func _m2(extended: bool, lang: Node) -> void:
	arena = load("res://scenes/game/arena.tscn").instantiate()
	arena.automated = true
	arena.practice = true
	root.add_child(arena)
	run = arena.run
	var campaign = arena.campaign
	run.acquire("stained_aegis")
	campaign.start_wave(2)
	# Use a fixed pack arrangement for a reproducible crossing of a Mote
	# and the guard's shield, while a Lancer is still lining up its dash.
	campaign.incoming.clear()
	run.player = Vector2(44,93)
	var guard = arena.spawn_enemy("golem",Vector2(-280,-24))
	arena.spawn_enemy("lancer",Vector2(276,-117))
	arena.spawn_enemy("mote",Vector2(-162,19))
	arena.spawn_enemy("mote",Vector2(-73,-277))
	arena.spawn_enemy("mote",Vector2(49,-198))
	_step(55)
	run.aim_at(guard.position)
	run.begin_aim()
	run.launch()
	_step(42)
	_require(guard.hp == 115 and run.chain >= 3 and run.heading.x > 0, "Mote pierce and free shield bank")
	await _save("m2_combat_golem_shield")
	run.recall()
	_step(27)
	run.try_catch()
	_step(111)
	run.aim_at(guard.position)
	run.begin_aim()
	_step(18)
	if extended:
		await _save("m2_guard_aim")
	campaign.packs.clear()
	for foe in get_nodes_in_group(&"foes"):
		if not foe.is_queued_for_deletion():
			foe.take_pulse(999,0,Vector2.ZERO)
	_step(230)
	arena.pointer = arena.hud.draft_center(1)+Vector2(52,-38)
	_step(24)
	_require(campaign.mode == "draft" and campaign.choices.size() == 3, "postcombat draft")
	await _save("m2_relic_draft")
	if extended:
		lang.set_language("en")
		arena.hud.queue_redraw()
		await _save("m2_draft_en")
		lang.set_language("zh")
	arena.pointer = Vector2(-200,-200)
	await process_frame
	run.acquire("prism_splitter")
	run.acquire("vesper_mines")
	run.acquire("quicksilver_tether")
	campaign.start_wave(5)
	run.player = Vector2(-202,182)
	_step(96)
	var boss = campaign.boss
	_require(is_instance_valid(boss), "boss materialization")
	boss.take_pendulum_hit(89.0,true,Vector2.RIGHT)
	run._bell(0)
	_step(74,Vector2.UP)
	run.aim_at(Vector2(89,-259))
	run.begin_aim()
	run.launch()
	_step(29)
	_require(boss.phase == 1 and boss.state == &"sweep", "minute hand")
	await _save("m2_boss_phase1")
	if extended:
		lang.set_language("en")
		arena.hud.queue_redraw()
		await _save("m2_boss_en")
		lang.set_language("zh")
	run.recall()
	_step(74)
	boss.take_pendulum_hit(272.0,false,Vector2.ZERO)
	_step(112)
	boss._adds_left = 0.47
	_step(102,Vector2.DOWN)
	run.aim_at(run.bells[2])
	run.begin_aim()
	run.launch()
	_step(48)
	_require(boss.phase == 2 and boss.state == &"sweep" and campaign._living(false) == 3, "fractured twin sweep and reinforcements")
	await _save("m2_boss_phase2")
	if extended:
		for id in Run.RELICS:
			run.acquire(id)
		run.aim_at(run.bells[1])
		run.begin_aim()
		run.launch()
		_step(39)
		await _save("m2_all_relics")
		run.recall()
		_step(11)
		await _save("m2_cross_cleave")
		for i in 460:
			if boss.state == &"pulse" and boss.pulse_radius >= 261:
				break
			_step(1)
		_require(boss.state == &"pulse","orbital pulse in motion")
		await _save("m2_pulse")
		boss.take_pulse(999,0,Vector2.ZERO)
		_step(309)
		await _save("m2_victory")
		campaign.start_wave(4)
		_step(201)
		await _save("m2_hand")

func _flank() -> void:
	arena.queue_free()
	await process_frame
	await process_frame
	arena = load("res://scenes/game/arena.tscn").instantiate()
	arena.automated = true
	arena.practice = true
	root.add_child(arena)
	run = arena.run
	arena.campaign.start_wave(3)
	arena.campaign.incoming.clear()
	run.player = Vector2(90,-40)
	var guard = arena.spawn_enemy("golem",Vector2(-25,176))
	arena.spawn_enemy("cantor",Vector2(268,-224))
	_step(60)
	run.aim_at(run.player+Vector2.DOWN*250)
	run.begin_aim()
	run.launch()
	_step(17)
	run.dash(Vector2.LEFT)
	_step(20)
	_require(guard.hp == 115 and run.ball.y > 300,"flanking shot cleared the mirror")
	run.recall()
	_step(37)
	_require(guard.stun > 0 and guard.hp < 80, "Snap Recall broke the Golem stance")
	await _save("m2_backstab")

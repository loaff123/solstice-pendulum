extends SceneTree
## Run with a real rendering device. Only input and simulation time are scripted.
const Run := preload("res://scripts/game/pendulum_run.gd")
const DIR := "res://qa_screenshots/"
const STEP := 1.0 / 120.0
var arena
var run: Run
var failed := false
var saved: Array[String] = []
var state
var web_preview := false
const WEB_SHOTS := {
	"m3_title_zh":"title", "m3_title_en":"title_en", "m3_combat_hud":"combat",
	"m3_chrono_aim":"chrono", "m3_boss_battle":"boss", "m3_recall_chime":"recall",
	"m3_relic_draft":"draft", "m3_pause_menu":"pause", "m3_victory_screen":"victory"
}

func _initialize() -> void:
	_capture.call_deferred()

func _step(frames: int, movement := Vector2.ZERO) -> void:
	for i in frames:
		arena.advance(STEP, movement)

func _require(ok: bool, context: String) -> void:
	if not ok:
		push_error("QA capture: " + context)
		failed = true

func _ok(ok: bool, context: String) -> void:
	_require(ok,context)

func _save(id: String) -> void:
	if web_preview and not WEB_SHOTS.has(id):
		return
	# Material changes, canvas draws and the viewport copy must all complete.
	for i in 3:
		await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	_require(frame != null and frame.get_size() == Vector2i(1280,720), "invalid render dimensions")
	if frame == null:
		return
	if web_preview:
		# GLES3 returns display-encoded values even in a floating-point image.
		frame.convert(Image.FORMAT_RGB8)
	elif frame.get_format() in [Image.FORMAT_RGBH, Image.FORMAT_RGBAH, Image.FORMAT_RGBF, Image.FORMAT_RGBAF]:
		# The swap chain encodes the HDR viewport for display. PNGs need
		# the same linear-light to sRGB transfer before 8-bit quantization.
		var output := Image.create(frame.get_width(), frame.get_height(), false, Image.FORMAT_RGB8)
		for y in frame.get_height():
			for x in frame.get_width():
				output.set_pixel(x, y, frame.get_pixel(x, y).linear_to_srgb())
		frame = output
	var filename: String = "m4_gl_" + WEB_SHOTS[id] if web_preview else id
	var path := DIR + filename + ".png"
	_require(frame.save_png(path) == OK, "cannot write " + path)
	saved.append(id)
	if run == null:
		print("CAPTURE ",filename,"  ",frame.get_size())
		return
	print("CAPTURE ", filename, "  ", frame.get_size(), "  time=", snappedf(run.age,0.001),
		"  chain=", run.chain, "  score=", run.score)

func _capture() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Capture requires a rendered viewport. Omit --headless.")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	root.size = Vector2i(1280,720)
	state = root.get_node("GameState")
	state.use_profile("")
	web_preview = RenderingServer.get_current_rendering_method() == "gl_compatibility"
	preload("res://scripts/ui/reliquary.gd")._web = web_preview
	print("Renderer · ",RenderingServer.get_current_rendering_method()," · HDR 2D ",root.use_hdr_2d)
	var extended := not web_preview and "--extended" in OS.get_cmdline_user_args()
	await _titles(extended)
	arena = load("res://scenes/game/arena.tscn").instantiate()
	arena.automated = true
	arena.practice = true
	root.add_child(arena)
	arena.hud._web = web_preview
	run = arena.run
	var lang := root.get_node("Localization")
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
	await _flank(extended)
	await _play_to_victory(extended)
	for id in ["m1_arena_idle","m1_chrono_aim","m1_recall_chime","m2_combat_golem_shield",
			"m2_relic_draft","m2_boss_phase1","m2_boss_phase2","m3_title_zh","m3_title_en",
			"m3_combat_hud","m3_chrono_aim","m3_recall_chime","m3_relic_draft","m3_boss_battle",
			"m3_pause_menu","m3_victory_screen"]:
		if not web_preview or WEB_SHOTS.has(id):
			_require(id in saved, "missing frame " + id)
	arena.queue_free()
	await process_frame
	await process_frame
	var label := "M4 Web preview" if web_preview else "M1 + M2 + M3 sequences"
	print("FAIL capture" if failed else "PASS rendered %s, %d frames" % [label, saved.size()])
	quit(1 if failed else 0)

func _titles(extended: bool) -> void:
	# A separate, in-memory record demonstrates the loaded plaque.
	state.record(74100, 6, true)
	var title = load("res://scenes/ui/title_screen.tscn").instantiate()
	title.web_mode = web_preview
	title.automated = true
	root.add_child(title)
	title.face._web = web_preview
	title.set_process_unhandled_input(false)
	title.advance(1.6)
	await _save("m3_title_zh")
	state.toggle_language()
	title.advance(0.65)
	await _save("m3_title_en")
	if extended:
		title.open_settings()
		await _save("m3_settings_en")
	title.queue_free()
	await process_frame
	await process_frame
	state.use_profile("")

func _m2(extended: bool, lang: Node) -> void:
	arena = load("res://scenes/game/arena.tscn").instantiate()
	arena.automated = true
	arena.practice = true
	root.add_child(arena)
	arena.hud._web = web_preview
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
	await _save("m3_combat_hud")
	arena._pause()
	state.set_volume("master_volume",0.85)
	state.set_volume("bgm_volume",0.65)
	state.set_volume("sfx_volume",0.90)
	await _save("m3_pause_menu")
	if extended:
		state.toggle_language()
		await _save("m3_pause_en")
		state.toggle_language()
	arena._pause()
	run.recall()
	_step(27)
	run.try_catch()
	_step(111)
	run.aim_at(guard.position)
	run.begin_aim()
	_step(18)
	var banks := run.preview()
	_require(is_equal_approx(Engine.time_scale,0.22) and absf(banks[1].distance_to(guard.position)-57)<0.01
		and absf(banks[2].distance_to(run.bells[1])-43)<0.01,"live mirror to Sanctuary Bell")
	await _save("m3_chrono_aim")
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
	await _save("m3_relic_draft")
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
	for id in Run.RELICS:
		run.acquire(id)
	run.aim_at(run.bells[1])
	run.begin_aim()
	run.launch()
	_step(39)
	if extended:
		await _save("m2_all_relics")
	run.recall()
	_step(11)
	if extended:
		await _save("m2_cross_cleave")
	_step(8)
	_require(boss.exposed > 0 and run.relics.size() == 9,"nine relics and exposed eye")
	await _save("m3_boss_battle")
	if extended:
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

func _flank(extended: bool) -> void:
	arena.queue_free()
	await process_frame
	await process_frame
	arena = load("res://scenes/game/arena.tscn").instantiate()
	arena.automated = true
	arena.practice = true
	root.add_child(arena)
	arena.hud._web = web_preview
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
	if extended:
		await _save("m2_backstab")
	for i in 24:
		if run.catch_left > 0:
			break
		_step(1)
	_require(run.try_catch(),"catch after Golem backstab")
	_step(19)
	await _save("m3_recall_chime")

func _play_to_victory(extended: bool) -> void:
	arena.queue_free()
	await process_frame
	await process_frame
	state.use_profile("")
	arena = load("res://scenes/game/arena.tscn").instantiate()
	arena.automated = true
	root.add_child(arena)
	arena.hud._web = web_preview
	run = arena.run
	var won = await load("res://tests/live_campaign.gd").new().play(self,arena)
	_require(won and arena.panel.visible and arena.panel.stats.new_best, "full campaign victory")
	await _save("m3_victory_screen")
	if extended:
		state.toggle_language()
		await _save("m3_victory_en")
		arena._panel_action("continue")
		_step(166)
		run.hp = 1
		run.aegis = false
		run.invulnerable = 0
		run.hurt()
		_step(14)
		await _save("m3_defeat_en")
		state.toggle_language()
		await _save("m3_defeat_zh")

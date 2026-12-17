extends SceneTree
## Run with a real rendering device. Only input and simulation time are scripted.
const Run := preload("res://scripts/game/pendulum_run.gd")
const DIR := "res://qa_screenshots/"
const STEP := 1.0 / 120.0
var arena
var run: Run
var failed := false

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
	print("FAIL capture" if failed else "PASS rendered M1 sequence")
	quit(1 if failed else 0)

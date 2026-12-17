extends Node2D

const Run := preload("res://scripts/game/pendulum_run.gd")
const Effects := preload("res://scripts/game/effects.gd")
const BASE_ZOOM := 0.63
const SOUNDS := {
	&"launch": "launch", &"recall": "recall_zip", &"bell": "bell_sanctuary",
	&"dash": "dash", &"hurt": "player_hurt", &"solar": "perfect_catch",
	&"slow": "chrono_enter", &"resume": "chrono_exit", &"crit": "backstab_crit", &"hit": "enemy_hit"
}

@onready var camera: Camera2D = $Camera
@onready var effects: Effects = $Effects
@onready var chrono: ColorRect = $Post/Chrono
@onready var hud = $Interface/HUD
var run: Run
var automated := false
var suspended := false
var gears: Array[Sprite2D] = []
var bells: Array[Sprite2D] = []
var sun: Sprite2D
var mantle: Sprite2D
var light: Sprite2D
var shade: Sprite2D
var tether: Line2D
var ribbon: Line2D
var trim: Line2D
var recall_origin := Vector2.ZERO
var _hitstop := 0.0
var _camera_lead := Vector2.ZERO

func _ready() -> void:
	run = GameState.begin_run()
	run.event.connect(_on_event)
	$Guides.run = run
	hud.run = run
	gears.append(VfxManager.sprite($Escapement, "gear_ring_outer", Vector2.ZERO, 1475, -6))
	gears.append(VfxManager.sprite($Escapement, "gear_ring_inner", Vector2.ZERO, 1275, -5))
	gears[0].modulate = Color(0.53, 0.54, 0.66)
	gears[1].modulate = Color(0.72, 0.71, 0.78)
	VfxManager.sprite($Escapement, "arena_floor_dial", Vector2.ZERO, 1024, -4)
	for at in run.bells:
		VfxManager.glow(self, at, 180, Color(0.14, 0.87, 0.86, 0.38), -2)
		var bell := VfxManager.sprite(self, "sanctuary_bell", at, 89, 1)
		bell.material = VfxManager.make_material(VfxManager.FLASH)
		bells.append(bell)
	tether = VfxManager.tether(self)
	shade = VfxManager.sprite(self, "particle_soft_glow", run.player, 147, -1)
	shade.modulate = Color(0, 0, 0, 0.92)
	ribbon = _silk(Color("b5253b"), 16.0)
	trim = _silk(Color("ff7058"), 2.5)
	mantle = VfxManager.sprite(self, "player_bellbearer", run.player, 85, 6)
	mantle.material = VfxManager.make_material(VfxManager.FLASH)
	light = VfxManager.glow(self, run.ball, 126, Color(1.29, 0.84, 0.20, 0.55), 3)
	sun = VfxManager.sprite(self, "sun_pendulum", run.ball, 42, 7)
	AudioManager.start_music()
	AudioManager.set_music_mix(1.0, 0.0)
	_sync(0.0)

func _silk(tint: Color, width: float) -> Line2D:
	var line := Line2D.new()
	line.width = width
	line.default_color = tint
	line.z_index = 5
	line.width_curve = Curve.new()
	line.width_curve.add_point(Vector2(0, 1))
	line.width_curve.add_point(Vector2(0.62, 0.77))
	line.width_curve.add_point(Vector2(1, 0.08))
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	for i in 15:
		line.add_point(run.player + Vector2(-5.5 * i, 2.0 * i))
	add_child(line)
	return line

func _flow(dt: float) -> void:
	var drift := -run.facing if run.velocity.length() > 10 or run.dash_left > 0 else Vector2(-1, 0.24)
	var p := run.player + Vector2(-7.0, 3.0)
	for i in ribbon.get_point_count():
		if i > 0:
			var wave := sin(run.clock * 6.5 - i * 0.48)
			var bend := drift.normalized().rotated(wave * (0.4 + 0.017 * i))
			var target := ribbon.get_point_position(i).lerp(p + bend * 5.4, 1.0 - exp(-dt * 21.0))
			p += (target - p).limit_length(5.7)
		ribbon.set_point_position(i, p)
		trim.set_point_position(i, p + Vector2(0, -3.0 * (1.0 - i / 15.0)))

func _sync(dt: float) -> void:
	var t := run.clock
	var returning := run.state == Run.State.RECALLING
	var energized := run.charged or run.solar_left > 0.0
	gears[0].rotation = t * 0.018
	gears[1].rotation = -t * 0.028
	for i in bells.size():
		var elapsed := 1.5 - run.bell_wait[i]
		bells[i].rotation = sin(elapsed * 37.0) * 0.33 * exp(-elapsed * 6.0)
		bells[i].material.set_shader_parameter("flash_amount", maxf(0.0, 1.0 - elapsed * 5.5))
		bells[i].material.set_shader_parameter("tint_amount", run.bell_wait[i] * 0.36)
	mantle.position = run.player + Vector2(0.0, sin(t * 4.0) * 2.0)
	mantle.rotation = 0.11 * (run.dash_dir.x if run.dash_left > 0 else run.velocity.x / 310.0)
	mantle.material.set_shader_parameter("flash_amount", 0.5 if run.invulnerable > 0.22 and sin(t * 53.0) > 0 else 0.0)
	shade.position = run.player + Vector2(0, 23)
	_flow(dt)
	sun.position = run.ball
	sun.rotation = t * 1.75
	var orbit := run.state == Run.State.ORBITING
	sun.z_index = 5 if orbit and not run.aiming and run.ball.y < run.player.y else 7
	var power := 1.13 + 0.12 * sin(9 * t) + (0.35 if energized or returning else 0.0)
	sun.modulate = Color(power, power, 1.0)
	light.position = run.ball
	light.scale = Vector2.ONE * power * (0.74 if orbit else 1.04)
	var span := run.ball.distance_to(run.player)
	tether.visible = span > 0.1
	tether.width = 12.0 if orbit else 21.0
	tether.points = PackedVector2Array([run.player, run.ball])
	tether.material.set_shader_parameter("clock", -t if returning else t)
	tether.material.set_shader_parameter("span", span)
	tether.material.set_shader_parameter("energy_boost", 1.0 if returning or energized else 0.1)
	if returning or run.state == Run.State.FLYING:
		effects.trail(run.ball, run.heading, dt, energized or returning)
	var lead := run.player * 0.027 + (run.ball - run.player).limit_length(400.0) * 0.009
	if run.aiming:
		lead += run.aim * 6.0
	_camera_lead = _camera_lead.lerp(lead, 1.0 - exp(-dt * 4.0))
	camera.position = _camera_lead + effects.camera_offset(t)
	camera.zoom = Vector2.ONE * BASE_ZOOM * minf(1.0, get_viewport_rect().size.y / 720.0)
	camera.force_update_scroll()
	chrono.visible = run.chrono > 0.0
	chrono.material.set_shader_parameter("intensity", run.chrono)
	chrono.material.set_shader_parameter("clock", run.age)
	AudioManager.set_chrono(run.chrono)
	AudioManager.set_music_mix(1.0, 1.0 if run.chain >= 5 else 0.0)
	$Guides.queue_redraw()
	hud.queue_redraw()

func _on_event(kind: StringName, at: Vector2, amount: int) -> void:
	if SOUNDS.has(kind):
		AudioManager.play_sfx(SOUNDS[kind])
	match kind:
		&"launch":
			effects.burst(at, 15, VfxManager.GOLD, 62)
			effects.kick_camera(-run.heading, 0.33)
		&"note":
			AudioManager.play_sfx("chime_%d" % amount)
		&"bounce", &"anchor":
			effects.burst(at, 20, VfxManager.GOLD, 82)
		&"bell":
			effects.pulse(at, 135, Color("7bf2e3"), 0.66)
			effects.burst(at, 35, VfxManager.TEAL, 135)
		&"recall":
			recall_origin = at
			effects.burst(at, 16, VfxManager.GOLD, 84)
		&"solar":
			# Brief negative image of the actual line swept by the returning sun.
			var echo := VfxManager.tether(effects)
			echo.points = PackedVector2Array([at, recall_origin])
			echo.material.set_shader_parameter("span", at.distance_to(recall_origin))
			echo.material.set_shader_parameter("energy_boost", 1.0)
			echo.material.set_shader_parameter("clock", -run.clock)
			effects.add_effect(echo, &"filament", 0.42)
			effects.pulse(at, 155, Color("ffbf46"), 0.62)
			effects.burst(at, 75, VfxManager.GOLD, 199)
			effects.kick_camera(-run.heading, 0.64)
			hud.chime_time = run.age
		&"chain":
			hud.chain_time = run.age
		&"ghost":
			effects.ghost(at)
		&"dash":
			effects.burst(at, 11, Color("f25c66"), 48)
		&"hurt", &"hit", &"crit":
			effects.burst(at, 24, VfxManager.GOLD, 85)
			if kind == &"hurt":
				_hitstop = 0.045
				effects.kick_camera(-run.facing, 0.67)
			elif kind == &"crit":
				_hitstop = 0.055

func advance(dt: float, move: Vector2) -> void:
	if suspended:
		return
	if _hitstop > 0.0:
		_hitstop -= dt
		return
	run.tick(dt, move)
	Engine.time_scale = run.scale_factor
	var world_dt := dt * run.scale_factor
	effects.advance(world_dt)
	_sync(world_dt)

func _movement() -> Vector2:
	return Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")

func _physics_process(delta: float) -> void:
	if automated or suspended:
		return
	run.aim_at(get_global_mouse_position())
	advance(delta / Engine.time_scale, _movement())

func _pause() -> void:
	suspended = not suspended
	if suspended:
		run.aiming = false
	Engine.time_scale = 1.0
	AudioManager.set_chrono(1.0 if suspended else run.chrono)
	hud.suspended = suspended
	hud.queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if automated or event.is_echo():
		return
	if event.is_action_pressed("language"):
		Localization.toggle()
		hud.queue_redraw()
		return
	if event.is_action_pressed("pause") or (event.is_action_pressed("aim") and hud.pause_hit(get_viewport().get_mouse_position())):
		_pause()
		return
	if suspended:
		return
	run.aim_at(get_global_mouse_position())
	if event.is_action_pressed("aim") or event.is_action_pressed("dash") or event.is_action_pressed("recall"):
		if run.try_catch():
			return
		if event.is_action_pressed("aim"):
			run.begin_aim()
		elif event.is_action_pressed("dash"):
			run.dash(_movement())
		else:
			run.recall()
	elif event.is_action_released("aim"):
		run.launch()

func _exit_tree() -> void:
	Engine.time_scale = 1.0
	AudioManager.set_chrono(0.0)

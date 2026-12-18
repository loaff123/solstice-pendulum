extends Node2D

const Run := preload("res://scripts/game/pendulum_run.gd")
const Effects := preload("res://scripts/game/effects.gd")
const Enemy := preload("res://scripts/game/enemy.gd")
const Crescent := preload("res://scripts/game/crescent.gd")
const Horologist := preload("res://scripts/game/horologist.gd")
const Campaign := preload("res://scripts/game/campaign.gd")
const Armillary := preload("res://scripts/game/armillary.gd")
const Inscriptions := preload("res://scripts/game/inscriptions.gd")
const Essence := preload("res://scripts/game/essence.gd")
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
var practice := false
var campaign := Campaign.new()
var panel := preload("res://scripts/ui/cathedral_panel.gd").new()
var play_seconds := 0.0
var weapons := Armillary.new()
var words := Inscriptions.new()
var props := Node2D.new()
var dial: Sprite2D
var fracture := 0.0
var pointer := Vector2(-200,-200)
var mantle: Sprite2D
var shade: Sprite2D
var ribbon: Line2D
var trim: Line2D
var _hitstop := 0.0
var _camera_lead := Vector2.ZERO

func _ready() -> void:
	run = GameState.begin_run()
	run.event.connect(_on_event)
	$Guides.run = run
	hud.run = run
	$Interface.add_child(panel)
	panel.action.connect(_panel_action)
	Localization.language_changed.connect(hud.queue_redraw)
	GameState.changed.connect(_settings_changed)
	gears.append(VfxManager.sprite($Escapement, "gear_ring_outer", Vector2.ZERO, 1475, -6))
	gears.append(VfxManager.sprite($Escapement, "gear_ring_inner", Vector2.ZERO, 1275, -5))
	gears[0].modulate = Color(0.53, 0.54, 0.66)
	gears[1].modulate = Color(0.72, 0.71, 0.78)
	dial = VfxManager.sprite($Escapement, "arena_floor_dial", Vector2.ZERO, 1024, -4)
	add_child(props)
	add_child(campaign)
	add_child(words)
	add_child(weapons)
	weapons.run = run
	hud.campaign = campaign
	shade = VfxManager.sprite(self, "particle_soft_glow", run.player, 147, -1)
	shade.modulate = Color(0, 0, 0, 0.92)
	ribbon = _silk(Color("b5253b"), 16.0)
	trim = _silk(Color("ff7058"), 2.5)
	mantle = VfxManager.sprite(self, "player_bellbearer", run.player, 85, 6)
	mantle.material = VfxManager.make_material(VfxManager.FLASH)
	campaign.setup(self,practice)
	if practice:
		rebuild_props()
	AudioManager.start_music()
	_sync(0.0)

func reset_camera() -> void:
	fracture = 0.0
	_camera_lead = Vector2.ZERO
	for i in ribbon.get_point_count():
		ribbon.set_point_position(i,run.player+Vector2(-5.5*i,2.0*i))
	_sync(0.0)

func rebuild_props() -> void:
	for child in props.get_children():
		child.hide()
		child.queue_free()
	bells.clear()
	for at in run.bells:
		VfxManager.glow(props, at, 180, Color(0.14, 0.87, 0.86, 0.38), -2)
		var bell := VfxManager.sprite(props, "sanctuary_bell", at, 89, 1)
		bell.material = VfxManager.make_material(VfxManager.FLASH)
		bells.append(bell)
	for at in run.pillars:
		var shadow := VfxManager.sprite(props, "particle_soft_glow", at+Vector2(0,12), 161, -1)
		shadow.modulate = Color(0,0,0,0.95)
		VfxManager.sprite(props,"pillar_obsidian",at,82,1)

func spawn_enemy(kind: String, at: Vector2, level := 1.0) -> Node2D:
	var foe := Enemy.new()
	add_child(foe)
	foe.position = at
	foe.setup(self,kind,level)
	return foe

func shoot(at: Vector2, direction: Vector2) -> Node2D:
	var orb := Crescent.new()
	add_child(orb)
	orb.position = at
	orb.setup(self,direction)
	return orb

func spawn_boss(level := 1.0) -> Node2D:
	var boss := Horologist.new()
	add_child(boss)
	boss.setup(self,level)
	campaign.boss = boss
	run.core_blocked = true
	return boss

func damage_text(at: Vector2, damage: float, crit: bool) -> void:
	words.add(at,roundi(damage),"crit" if crit else "")
	if crit:
		_hitstop = maxf(0.055, _hitstop)

func slain(foe: Node2D) -> void:
	var final_blow: bool = foe.kind == "boss"
	run.score += (2000 if final_blow else 75) * run.chain
	AudioManager.play_sfx("enemy_shatter")
	effects.burst(foe.position, 58 if final_blow else 21, Color("ff7355"), 173 if final_blow else 79)
	_hitstop = maxf(_hitstop, 0.035)
	if final_blow:
		campaign.finish_boss()
		run.core_blocked = false
	else:
		var jewel := Essence.new()
		jewel.position = foe.position
		add_child(jewel)

func boss_event(id: String) -> void:
	match id:
		"exposed":
			words.add(Vector2.ZERO,0,"armor_break")
			_hitstop = maxf(_hitstop,0.055)
			AudioManager.play_sfx("shield_clang")
			effects.pulse(Vector2.ZERO,161,Color("ffe07d"),0.65)
		"fracture":
			_hitstop = 0.075
			fracture = 0.8
			AudioManager.play_sfx("boss_phase")
			effects.kick_camera(Vector2.DOWN,1.0)
			effects.pulse(Vector2.ZERO,433,Color("ff6951"),0.74)
			for tint in [Color("ff4455"), VfxManager.GOLD, VfxManager.TEAL]:
				effects.burst(Vector2.ZERO,42,tint,304)
		"adds":
			campaign.reinforcements()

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
	var fractured: bool = is_instance_valid(campaign.boss) and campaign.boss.phase == 2
	$Guides.fractured = fractured
	dial.modulate = Color(1.27,0.68,0.75) if fractured else Color.WHITE
	gears[1].modulate = Color(1.16,0.52,0.43) if fractured else Color(0.72,0.71,0.78)
	if campaign.mode == "combat":
		props.scale = Vector2.ONE * lerpf(0.94,1.0,smoothstep(0.0,0.48,campaign.elapsed))
		props.modulate.a = smoothstep(0.0,0.38,campaign.elapsed)
	elif campaign.mode == "clear":
		props.modulate.a = 1.0 - smoothstep(0.15,1.0,campaign.elapsed)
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
	weapons.sync()
	for sun in run.suns:
		if dt > 0 and sun.state in [Run.State.FLYING, Run.State.RECALLING]:
			effects.trail(sun.ball, sun.heading, dt, sun.charged or sun.state == Run.State.RECALLING)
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
	var active := campaign.mode in ["combat","practice"]
	var boss_gain := 1.0 if run.chain >= 5 else 0.0
	if campaign.boss_wave:
		boss_gain = 1.0 if fractured else 0.67
	AudioManager.set_music_mix(1.0 if active else 0.0, boss_gain if active else 0.0)
	hud.update_hover(pointer)
	$Guides.queue_redraw()
	if not OS.has_feature("web"):
		hud.queue_redraw()

func _on_event(kind: StringName, at: Vector2, amount: int) -> void:
	if campaign.wave == 1 and campaign.mode == "combat":
		match kind:
			&"launch": hud.learn("launch")
			&"dash": hud.learn("evade")
			&"recall": hud.learn("recall")
	if SOUNDS.has(kind):
		AudioManager.play_sfx(SOUNDS[kind])
	match kind:
		&"launch":
			effects.burst(at, 15, VfxManager.GOLD, 62)
			effects.kick_camera(-run.aim, 0.33)
		&"note":
			AudioManager.play_sfx("chime_%d" % amount)
		&"bounce", &"anchor":
			effects.burst(at, 20, VfxManager.GOLD, 82)
		&"clang":
			AudioManager.play_sfx("shield_clang")
			effects.kick_camera(run.player.direction_to(at),0.36)
			effects.burst(at,12,VfxManager.TEAL,96)
		&"split":
			effects.burst(at,12,VfxManager.TEAL,73)
		&"mine":
			effects.burst(at,17,VfxManager.GOLD,108)
			effects.pulse(at,102,Color("ffaf3b"),0.34)
			AudioManager.play_sfx("backstab_crit",-8)
		&"bell":
			if is_instance_valid(campaign.boss):
				campaign.boss.ring_bell(amount)
			effects.pulse(at, 135, Color("7bf2e3"), 0.66)
			effects.burst(at, 35, VfxManager.TEAL, 135)
		&"recall":
			effects.burst(at, 16, VfxManager.GOLD, 84)
		&"filament":
			# Brief negative image of the actual line swept by the returning sun.
			var echo := VfxManager.tether(effects)
			echo.points = PackedVector2Array([run.player, at])
			echo.material.set_shader_parameter("span", at.distance_to(run.player))
			echo.material.set_shader_parameter("energy_boost", 1.0)
			echo.material.set_shader_parameter("clock", -run.clock)
			effects.add_effect(echo, &"filament", 0.42)
		&"solar":
			effects.pulse(at, run.solar_radius, Color("ffbf46"), 0.62)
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
				_hitstop = maxf(_hitstop,0.045)
				effects.kick_camera(-run.facing, 0.67)
			elif kind == &"crit":
				_hitstop = maxf(0.055,_hitstop)

func advance(dt: float, move: Vector2) -> void:
	if suspended or campaign.mode in ["victory","defeat"]:
		return
	if campaign.mode == "combat":
		play_seconds += dt
	if _hitstop > 0.0:
		_hitstop -= dt
		return
	var playing := campaign.mode in ["practice","combat"]
	var dilation := 0.25 if fracture > 0.0 else 1.0
	fracture = maxf(0.0,fracture-dt)
	if playing:
		if campaign.wave == 1 and campaign.mode == "combat" and not move.is_zero_approx():
			hud.learn("move")
		run.tick(dt,move,dilation)
	else:
		dilation = 0.3 if campaign.mode == "clear" and campaign.boss_wave else 1.0
		run.clock += dt * dilation
		run.age += dt
	Engine.time_scale = run.scale_factor * dilation if playing else 1.0
	var world_dt := dt * run.scale_factor * dilation
	if playing:
		for group in [&"foes",&"hostile_orbs",&"essence"]:
			for actor in get_tree().get_nodes_in_group(group):
				if actor.get_parent() == self and not actor.is_queued_for_deletion():
					actor.advance(world_dt)
	campaign.advance(dt,world_dt)
	effects.advance(world_dt)
	words.advance(world_dt)
	_sync(world_dt)

func _movement() -> Vector2:
	return Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")

func _physics_process(delta: float) -> void:
	if automated or suspended or GameState.busy or campaign.mode in ["victory","defeat"]:
		return
	pointer = get_viewport().get_mouse_position()
	run.aim_at(get_global_mouse_position())
	advance(delta / Engine.time_scale, _movement())

func _settings_changed() -> void:
	if not GameState.shake_enabled:
		effects.trauma = 0
		effects.kick = Vector2.ZERO
		camera.position = _camera_lead
		camera.force_update_scroll()
	hud.queue_redraw()

func finish_run(won: bool) -> void:
	var improved := GameState.record(run.score,campaign.wave,won)
	run.aiming = false
	run.chrono = 0
	Engine.time_scale = 1.0
	AudioManager.set_chrono(0)
	AudioManager.set_music_mix(0,0)
	panel.open("victory" if won else "defeat", {
		"waves_cleared": campaign.cleared, "score": run.score, "peak_chain": run.peak_chain,
		"perfects": run.perfects, "backstabs": run.backstabs, "elapsed": play_seconds,
		"relics": run.relics.duplicate(), "new_best": improved
	})

func _panel_action(id: String) -> void:
	match id:
		"resume":
			_pause()
		"continue":
			if campaign.mode == "victory":
				campaign.start_wave(6)
		"restart", "retry", "title":
			if suspended:
				GameState.record(run.score,campaign.wave,false)
			if id == "title":
				GameState.go_title()
			else:
				GameState.go_arena(campaign.track)

func _pause() -> void:
	suspended = not suspended
	if suspended:
		run.aiming = false
		AudioManager.play_sfx("ui_click")
		panel.open("pause")
	else:
		panel.close()
	Engine.time_scale = 1.0
	AudioManager.set_chrono(1.0 if suspended else run.chrono)
	hud.suspended = suspended
	hud.queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if automated or GameState.busy:
		return
	if panel.visible:
		panel.handle(event)
		return
	if event.is_echo():
		return
	if event.is_action_pressed("language"):
		GameState.toggle_language()
		hud.queue_redraw()
		return
	if event.is_action_pressed("pause"):
		_pause()
		return
	if campaign.mode == "draft":
		if event.is_action_pressed("aim"):
			campaign.choose(hud.draft_hit(event.position))
		elif event is InputEventKey and event.pressed and event.keycode in [KEY_1,KEY_2,KEY_3]:
			campaign.choose(event.keycode - KEY_1)
		return
	if event.is_action_pressed("aim") and hud.pause_hit(event.position):
		_pause()
		return
	if campaign.mode == "clear":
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

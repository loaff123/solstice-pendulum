extends Node2D
## The Grand Horologist. Only the arena advances this clock. A tell locks its
## direction at the start, and its damaging successor inherits that heading.

const Optics := preload("res://scripts/game/ricochet.gd")
const BREAK_TIME := 4.0
const HAND_ROOT := 54.0
const HAZARD_HALF_WIDTH := 7.0
const PLAYER_RADIUS := 16.0
const VOLLEY_COUNT := 8
const ADD_INTERVAL := 12.0
const EMBER := Color(1.55, 0.27, 0.17)
const SUN := Color(1.85, 1.28, 0.48)
const PORCELAIN := Color(2.0, 1.74, 1.14)

var kind := "boss"
var hp := 680.0
var max_hp := 680.0
var hit_radius := HAND_ROOT
var dead := false
var phase := 1
var exposed := 0.0
var facing := Vector2.UP.rotated(0.42)
var shield_radius := 99.0
var state := &"windup"
var state_time := 0.0
var beam_angle := 0.0
var pulse_radius := 0.0

var arena
var _duration := 0.95
var _adds_left := ADD_INTERVAL
var _bells := {}
var _backstabs := 0
var _elapsed := 0.0
var _flash := 0.0
var _clang := 0.0
var _heat := 0.0
var _heat_age := 0.0
var _heart: Sprite2D
var _gear: Sprite2D
var _halo: Sprite2D
var _shields: Array[Sprite2D] = []
var _crescent: Texture2D

func setup(host, level: float) -> void:
	arena = host
	add_to_group(&"foes")
	max_hp = 680.0 * level
	hp = max_hp
	z_index = 2
	var shade := VfxManager.sprite(self, "particle_soft_glow", Vector2(0, 8), 370, -2)
	shade.modulate = Color(0.015, 0.02, 0.05)
	_halo = VfxManager.glow(self, Vector2.ZERO, 391, SUN, -1)
	_gear = VfxManager.sprite(self, "boss_horologist_ring", Vector2.ZERO, 179, 0)
	_heart = VfxManager.sprite(self, "boss_horologist_core", Vector2.ZERO, 125, 0)
	_heart.material = VfxManager.make_material(VfxManager.FLASH)
	# These two 75-degree mirror sprites have their arc centre at 51/128
	# of the texture width. The same centreline and direction drive Optics.
	for i in 2:
		var mirror := VfxManager.sprite(self, "boss_mirror_shield", Vector2.ZERO,
			shield_radius * 128.0 / 51.0, 1)
		mirror.material = VfxManager.make_material(VfxManager.FLASH)
		_shields.append(mirror)
	_crescent = VfxManager.texture("projectile_crescent")
	_start(&"windup", 0.95)
	_present()

func shield_active() -> bool:
	return not dead and exposed <= 0.0

func shield_clang() -> void:
	_clang = 1.0
	for mirror in _shields:
		mirror.material.set_shader_parameter("flash_amount", 0.8)

func crack_count() -> int:
	# Two independent solutions. One recall and two bells must never suffice.
	return 3 if exposed > 0.0 else maxi(_backstabs, _bells.size())

func ring_bell(index: int) -> void:
	if shield_active() and index >= 0 and index < 3:
		_bells[index] = true
		_check_break()

func _check_break() -> void:
	if crack_count() < 3:
		return
	exposed = BREAK_TIME
	_bells.clear()
	_backstabs = 0
	arena.boss_event("exposed")
	for sign_dir in [-1.0, 1.0]:
		arena.effects.burst(position + facing * (shield_radius * sign_dir), 12, SUN, 78.0)
	_present()

func take_pendulum_hit(damage: float, returning: bool, _direction: Vector2) -> void:
	_take_damage(damage, returning)
	if returning and shield_active():
		_backstabs += 1
		_check_break()

func take_pulse(damage: float, _stun: float, _knockback: Vector2) -> void:
	# The boss is fixed to the axle. Bell armor progress comes from ring_bell().
	_take_damage(damage, false)

func scorch(damage: float) -> void:
	_take_damage(damage, false, true)

func _take_damage(damage: float, critical: bool, continuous := false) -> void:
	if dead or damage <= 0.0:
		return
	var amount := damage * (1.5 if exposed > 0.0 else 1.0)
	hp = maxf(0.0, hp - amount)
	if continuous:
		# Apply every timestep but coalesce tether damage into legible labels.
		_heat += amount
	else:
		_flash = 1.0
		_heart.material.set_shader_parameter("flash_amount", 0.68)
		arena.damage_text(position + Vector2(0, -54), amount, critical)
	if hp <= 0.0:
		dead = true
		hide()
		arena.slain(self)
		queue_free()
	elif phase == 1 and hp <= max_hp * 0.55:
		phase = 2
		# Arena supplies the 0.8 second slowdown at 25% world speed.
		_start(&"fracture", 0.20)
		arena.boss_event("fracture")

func _start(pattern: StringName, seconds: float) -> void:
	state = pattern
	state_time = 0.0
	_duration = seconds
	if state == &"windup" or state == &"volley":
		beam_angle = position.angle_to_point(arena.run.player)
	if state == &"pulse":
		pulse_radius = HAND_ROOT

func _next() -> void:
	match state:
		&"fracture", &"recover":
			_start(&"windup", 0.95 if phase == 1 else 0.72)
		&"windup":
			_start(&"sweep", 2.2 if phase == 1 else 1.75)
		&"sweep":
			_start(&"rest", 0.73 if phase == 1 else 0.41)
		&"rest":
			if phase == 1:
				_start(&"volley", 0.77)
			else:
				_start(&"charge", 0.78)
		&"volley":
			for i in VOLLEY_COUNT:
				var ray := Vector2.from_angle(beam_angle + i * TAU / VOLLEY_COUNT)
				arena.shoot(position + ray * 116.0, ray)
			_start(&"recover", 1.25)
		&"charge":
			_start(&"pulse", 1.22)
		&"pulse":
			_start(&"recover", 0.58)

func _advance_attack(step: float) -> void:
	var offset: Vector2 = arena.run.player - position
	var reach := HAZARD_HALF_WIDTH + PLAYER_RADIUS
	if state == &"sweep":
		var turn := step * (1.75 if phase == 1 else 2.10)
		# Test the whole angle swept this step, including the tip at the rim.
		for i in phase:
			var initial := Vector2.from_angle(beam_angle + PI*i)
			var delta_angle := fposmod(initial.angle_to(offset), TAU)
			if delta_angle > turn:
				delta_angle = turn if delta_angle - turn < TAU - delta_angle else 0.0
			var dir := initial.rotated(delta_angle)
			var closest := dir * clampf(dir.dot(offset), HAND_ROOT, Optics.RIM)
			if offset.distance_squared_to(closest) <= reach * reach:
				arena.run.hurt()
				break
		beam_angle += turn
	elif state == &"pulse":
		var prior := pulse_radius
		pulse_radius = lerpf(HAND_ROOT, Optics.RIM + reach, state_time / _duration)
		var distance := offset.length()
		if distance >= prior - reach and distance <= pulse_radius + reach:
			arena.run.hurt()

func advance(dt: float) -> void:
	if dead:
		return
	_elapsed += dt
	_flash = maxf(0.0, _flash - dt * 7.0)
	_clang = maxf(0.0, _clang - dt * 5.5)
	exposed = maxf(0.0, exposed - dt)
	if exposed < 0.000001:
		exposed = 0.0
	facing = facing.rotated(dt * (0.47 if phase == 1 else 0.77)).normalized()
	_gear.rotation -= dt * (0.44 if phase == 1 else 0.78)
	if _heat > 0.0:
		_heat_age += dt
		if _heat_age >= 0.25:
			if _heat >= 0.5:
				arena.damage_text(position + Vector2(0, -48), _heat, false)
			_heat = 0.0
			_heat_age = 0.0
	if phase == 2:
		_adds_left -= dt
		if _adds_left <= 0.000001:
			_adds_left += ADD_INTERVAL
			arena.boss_event("adds")
	# Split across transitions so a late frame never shortens a warning.
	var remaining := dt
	while remaining > 0.0000001:
		var step := minf(remaining, _duration - state_time)
		state_time += step
		remaining -= step
		_advance_attack(step)
		if state_time >= _duration - 0.0000001:
			_next()
	_present()

func _present() -> void:
	var open := exposed > 0.0
	var break_glow := 0.5 + 0.5 * sin(_elapsed * 14.0)
	var tint := SUN if open else EMBER
	var pulse := 0.5 + 0.5 * sin(_elapsed * 4.0)
	_gear.modulate = Color(1.24, 0.58, 0.41) if phase == 2 else Color.WHITE
	_heart.scale = Vector2.ONE * (125.0 + 3.5 * pulse) / 256.0
	_heart.material.set_shader_parameter("flash_amount", _flash * 0.68)
	_heart.material.set_shader_parameter("tint_color", tint)
	_heart.material.set_shader_parameter("tint_amount", 0.17 if open else (0.28 if phase == 2 else 0.0))
	_halo.modulate = Color(SUN if open or phase == 1 else EMBER,
		0.32 + 0.21 * break_glow if open else 0.18 + 0.10 * pulse)
	# Draw the shields back into the axle on break, leaving the lanes clear.
	var deployed := maxf(0.0, 1.0 - (BREAK_TIME - exposed) * 7.0) if open else 1.0
	for i in 2:
		var mirror := _shields[i]
		mirror.visible = deployed > 0.0
		mirror.modulate.a = deployed
		mirror.scale = Vector2.ONE * (shield_radius / 102.0) * (0.6 + 0.4 * deployed)
		mirror.rotation = facing.angle() + PI / 2.0 + PI * i
		mirror.material.set_shader_parameter("flash_amount", maxf(_clang * 0.8, 1.0 - deployed))
	queue_redraw()

func _draw() -> void:
	if dead or not _heart:
		return
	var progress := state_time / _duration
	if exposed > 0.0:
		# Depleting aureole for the open-core timer. The mirrors re-engage at XII.
		var angle := -PI / 2.0 + TAU * (1.0 - exposed / BREAK_TIME)
		draw_arc(Vector2.ZERO, shield_radius, angle, 1.5 * PI, 96, Color(SUN, 0.22), 12, true)
		draw_arc(Vector2.ZERO, shield_radius, angle, 1.5 * PI, 96, SUN, 2.8, true)
		for i in 18:
			var ray := Vector2.from_angle(TAU * i / 18 + _elapsed * 0.65)
			draw_line(ray * 82.0, ray * (103.0 + 11.0 * sin(_elapsed * 8.0 + i)), SUN, 1.8, true)
	match state:
		&"sweep", &"windup":
			for i in phase:
				_draw_hand(Vector2.from_angle(beam_angle + PI * i), progress)
		&"volley":
			for i in VOLLEY_COUNT:
				var angle := beam_angle + TAU * i / VOLLEY_COUNT
				draw_set_transform(Vector2.ZERO, angle + PI / 2)
				draw_line(Vector2(0, -98), Vector2(0, -233), Color(EMBER, 0.44), 2.0, true)
				var center := Vector2(0, -149 + 33 * progress)
				draw_texture_rect(_crescent, Rect2(center - Vector2(16, 16), Vector2(32, 32)),
					false, Color(1.5, 1.06, 0.88, 0.42 + 0.58 * progress))
			draw_set_transform(Vector2.ZERO)
		&"charge", &"pulse":
			_draw_ripple(progress)
		&"fracture":
			for i in 18:
				var ray := Vector2.from_angle(TAU * i / 18.0)
				var end := 108.0 + (129 + 89 * sin(i * 27)) * progress
				draw_line(ray * 60.0, ray * end, Color(EMBER, 1.0 - progress), 6, true)
				draw_line(ray * 75.0, ray * end, Color(SUN, 1.0 - progress), 2, true)

func _draw_hand(ray: Vector2, progress: float) -> void:
	var base := ray * HAND_ROOT
	var tip := ray * Optics.RIM
	var side := ray.rotated(PI / 2)
	if state == &"windup":
		# Slender tracer and clockwise barbs before the full-width solar beam.
		var opacity := 0.5 + 0.41 * progress
		draw_line(base, tip, Color(EMBER, opacity * 0.22), 15.0, true)
		draw_line(base, tip, Color(EMBER, opacity), 3.0, true)
		draw_line(tip, tip.lerp(base, progress), Color(SUN, 0.85), 1.5, true)
		for i in 5:
			var pivot := ray * (153.0 + 64.0 * i) + side * (13.0 + fmod(_elapsed * 44, 10.0))
			draw_line(pivot, pivot - side * 8.0 + ray * 8.0, Color(SUN, opacity), 2, true)
			draw_line(pivot, pivot - side * 8.0 - ray * 8.0, Color(SUN, opacity), 2, true)
		return
	# Each edge is an engraved brass rail. The central molten core is the hit strip.
	draw_line(base, tip, Color(EMBER, 0.15), 39, true)
	draw_line(base, tip, Color(EMBER, 0.36), 26, true)
	draw_line(base, tip, EMBER, 2.0 * HAZARD_HALF_WIDTH, true)
	draw_line(base, tip, SUN, 8, true)
	draw_line(base, tip, PORCELAIN, 3.5, true)
	for i in 2:
		var normal := side * (-1.0 if i == 0 else 1.0)
		draw_line(base + normal * 12.0, tip + normal * 12.0, Color(SUN, 0.56), 1.5, true)
		for j in 7:
			var at := ray * (129.0 + fmod(_elapsed * 234 + j * 44.0, 308.0))
			draw_line(at + normal * 7.0, at + normal * 16.0 - ray * 11, PORCELAIN, 2, true)
	draw_circle(tip, 17.0, Color(EMBER, 0.26), true, -1, true)
	draw_circle(tip, 8.0, SUN, true, -1, true)

func _draw_ripple(progress: float) -> void:
	var live := state == &"pulse"
	var radius := pulse_radius if live else lerpf(245.0, 104.0, progress)
	if live:
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 176, Color(EMBER, 0.24), 34.0, true)
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 176, EMBER, 2.0 * HAZARD_HALF_WIDTH, true)
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 176, SUN, 4.0, true)
	for i in 24:
		var angle := i * TAU / 24 + _elapsed * 0.8
		var axis := Vector2.from_angle(angle)
		draw_arc(Vector2.ZERO, radius + 13, angle - 0.10, angle + 0.10, 10,
			SUN if live else Color(EMBER, 0.65), 2.0 if live else 4.0, true)
		draw_line(axis * radius, axis * (radius + (22 if i % 3 == 0 else 9)),
			PORCELAIN if live else Color(SUN, 0.67), 2.5, true)

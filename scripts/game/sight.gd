extends Node2D

const Run := preload("res://scripts/game/pendulum_run.gd")
const SUN := Color(2.0, 1.27, 0.32)
const LIGHT := Color(1.63, 1.37, 0.81)
var run: Run
var fractured := false
var dust := PackedVector3Array()

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 941
	for i in 175:
		dust.append(Vector3(rng.randf_range(-1150, 1150), rng.randf_range(-620, 620), rng.randf_range(0.55, 2.3)))

func _halo(at: Vector2, radius: float, tint: Color, width: float) -> void:
	draw_arc(at, radius, 0, TAU, 96, Color(tint, 0.2), width + 6.0, true)
	draw_arc(at, radius, 0, TAU, 96, tint, width, true)

func _marker(at: Vector2, radius: float, tint: Color) -> void:
	_halo(at, radius, tint, 2.1)
	for j in 4:
		var n := Vector2.from_angle(j * TAU / 4)
		draw_line(at + n * (radius - 4), at + n * (radius + 6), tint, 2, true)

func _draw() -> void:
	if run == null:
		return
	var t := run.clock
	if fractured:
		var heat := Color(1.58,0.26,0.15,0.65 + sin(t*7.0)*0.18)
		_halo(Vector2.ZERO,460,heat,4)
		for i in 12:
			var angle := i*PI/6
			draw_arc(Vector2.ZERO,472,angle+0.04,angle+0.48,22,heat,4,true)
			draw_arc(Vector2.ZERO,453,angle+0.06,angle+0.46,20,Color(1.5,0.7,0.2,0.65),2,true)
	for q in dust:
		var y := wrapf(q.y - t * (5.0 + q.z * 4.0), -620, 620)
		var p := Vector2(q.x + 12 * sin(t + q.y), y)
		var alpha := (0.36 + 0.23 * sin(t * 2.0 + q.x)) * (0.46 if p.length() < 450.0 else 1.0)
		draw_circle(p, q.z, Color(1.26, 0.98, 0.56, alpha), true, -1, true)
		if q.z > 1.75:
			draw_circle(p, q.z * 2.7, Color(1.0, 0.84, 0.41, alpha * 0.13), true, -1, true)
	if run.aiming:
		var path := run.preview()
		var phase := fmod(run.age * 36.0, 16.0)
		for j in 3:
			var a := path[j]
			var b := path[j+1]
			var normal := a.direction_to(b)
			var length := a.distance_to(b)
			var f := a.distance_to(run.suns[run.aim_index].ball) + phase if j == 0 else phase
			while f < length:
				var point := a + normal * f
				var strength := (1.0 - f / length) if j == 2 else 1.0
				draw_circle(point, 6.4, Color(SUN, 0.12 * strength), true, -1, true)
				draw_circle(point, 2.65, Color(SUN, strength), true, -1, true)
				draw_circle(point, 1.4, Color(LIGHT, strength), true, -1, true)
				f += 16.0
			if j < 2:
				_marker(b, 14.0 + sin(run.age * 8) * 1.5, SUN)
		_halo(run.player, Run.AIM_RADIUS, Color(0.39, 1.44, 1.25, 0.65), 1.65)
	elif run.catch_left > 0.0:
		_marker(run.player, lerpf(34.0, 80.0, run.catch_left / Run.CATCH_TIME), SUN)
		_halo(run.player, 64.0, Color(LIGHT, 0.7), 1.4)
	elif run.state == Run.State.ORBITING:
		draw_arc(run.player, 34.0, t * 2.5 - 4.1, t * 2.5, 48,
			Color(SUN, 0.86 if run.solar_left > 0.0 else 0.46), 1.6, true)
	for sun in run.suns:
		if sun.state == Run.State.ANCHORED:
			_marker(sun.ball, 31 + sin(t * 7) * 3, SUN)
			draw_arc(sun.ball, 39.0, -PI/2, -PI/2 + TAU * sun.anchor_time / 3.2, 60, LIGHT, 3.0, true)

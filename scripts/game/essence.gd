extends Node2D
## A cut glass fragment left by a shattered automaton. Crossing the recall
## corridor locks it onto the player even after the Sun has been caught.
var hit_radius := 5.0
var attracted := false
var age := 0.0
var speed := 0.0

func _ready() -> void:
	add_to_group(&"essence")
	z_index = 2
	VfxManager.glow(self, Vector2.ZERO, 42, Color(0.27,1.33,1.18,0.52),-1)

func attract(_point: Vector2) -> void:
	attracted = true

func advance(dt: float) -> void:
	age += dt
	var run = get_parent().run
	if attracted or position.distance_to(run.player) < 58:
		attracted = true
		speed = minf(1030, speed + dt * 4700)
		position = position.move_toward(run.player, speed*dt)
		if position.distance_to(run.player) <= 15.0:
			run.score += 10
			hide()
			queue_free()
			return
	else:
		modulate.a = 1.0 - smoothstep(4.2, 5.0, age)
		if age > 5.0:
			queue_free()
	rotation = 0.38*sin(age * 5.5)
	scale = Vector2.ONE * (1.0 + 0.14*sin(age*8.0))

func _draw() -> void:
	var shape := PackedVector2Array([Vector2(0,-8),Vector2(5,0),Vector2(0,8),Vector2(-5,0),Vector2(0,-8)])
	draw_colored_polygon(shape.slice(0,4), Color(0.20,1.24,1.0))
	draw_polyline(shape,Color(1.4,1.15,0.53),1.3,true)
	draw_line(Vector2(0,-5),Vector2(-2,1),Color.WHITE,1.6,true)

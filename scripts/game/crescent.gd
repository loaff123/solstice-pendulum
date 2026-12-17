extends Node2D
## World-space velocity stays constant even as the sprite banks in flight.
const Optics := preload("res://scripts/game/ricochet.gd")
const VERMILION := Color(1.6, 0.17, 0.21)
var arena
var direction := Vector2.UP
var speed := 225.0
var hit_radius := 9.0
var dead := false
var _age := 0.0
var _blade: Sprite2D

func setup(host, bearing: Vector2) -> void:
	arena = host
	direction = bearing.normalized() if not bearing.is_zero_approx() else Vector2.UP
	add_to_group(&"hostile_orbs")
	rotation = direction.angle() + PI / 2
	_blade = VfxManager.sprite(self, "projectile_crescent", Vector2.ZERO, 34, 7)
	VfxManager.glow(self, Vector2.ZERO, 67, Color(VERMILION, 0.78), 6)
	z_index = 1

func shatter() -> void:
	if dead or is_queued_for_deletion():
		return
	dead = true
	arena.effects.burst(position, 9, VERMILION, 43.0)
	hide()
	queue_free()

func advance(dt: float) -> void:
	if dead or is_queued_for_deletion() or dt <= 0.0:
		return
	_age += dt
	var before := position
	position += direction * speed * dt
	var near := Geometry2D.get_closest_point_to_segment(arena.run.player, before, position)
	if near.distance_squared_to(arena.run.player) <= (16.0 + hit_radius) ** 2:
		arena.run.hurt()
		shatter()
		return
	if position.length_squared() > (Optics.RIM - hit_radius) ** 2:
		shatter()
		return
	for center in arena.run.pillars:
		var projection := Geometry2D.get_closest_point_to_segment(center, before, position)
		if projection.distance_squared_to(center) <= (Optics.PILLAR + hit_radius) ** 2:
			shatter()
			return
	_blade.rotation = 0.23 * sin(10.0 * _age)
	_blade.modulate = Color(1.33 + 0.22 * sin(_age * 13.0), 1.0, 1.0)

func _draw() -> void:
	for i in [-1, 1]:
		draw_line(Vector2(10*i, 1), Vector2(4*i, 24), Color(VERMILION, 0.46), 2.2, true)
	draw_line(Vector2.ZERO, Vector2(0, 34), Color(VERMILION, 0.25), 7.0, true)


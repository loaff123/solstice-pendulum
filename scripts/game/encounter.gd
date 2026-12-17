extends RefCounted
## Continuous hit tests shared by launches, snap sweeps and bell/solar pulses.
## Actors register in the scene groups below, expose hit_radius and implement the
## corresponding hit, shatter or attraction method. Coordinates are world space.

const HIT_INTERVAL := 0.12
var tree: SceneTree
var next_hit := {}
var now := 0.0

func _init(scene_tree: SceneTree) -> void:
	tree = scene_tree

func tick(dt: float) -> void:
	now += dt
	for id in next_hit.keys():
		if next_hit[id] <= now:
			next_hit.erase(id)

func _crossings(group: StringName, start: Vector2, end: Vector2, radius: float) -> Array[Node2D]:
	var result: Array[Node2D] = []
	if tree == null:
		return result
	for actor in tree.get_nodes_in_group(group):
		if actor.is_queued_for_deletion():
			continue
		var pos: Vector2 = actor.global_position
		var closest := start if start == end else Geometry2D.get_closest_point_to_segment(pos, start, end)
		if closest.distance_squared_to(pos) <= (radius + float(actor.hit_radius)) ** 2:
			result.append(actor)
	return result

func sweep(start: Vector2, end: Vector2, radius: float, power: float, returning: bool) -> Array[Vector2]:
	var hits: Array[Vector2] = []
	for foe in _crossings(&"foes", start, end, radius):
		var id := foe.get_instance_id()
		if next_hit.has(id):
			continue
		next_hit[id] = now + HIT_INTERVAL
		hits.append(foe.global_position)
		foe.take_pendulum_hit(power, returning, start.direction_to(end))
	if returning:
		for orb in _crossings(&"hostile_orbs", start, end, radius):
			orb.shatter()
		for mote in _crossings(&"essence", start, end, 92.0):
			mote.attract(end)
	return hits

func pulse(at: Vector2, radius: float, power: float, stun: float, solar: bool) -> void:
	for foe in _crossings(&"foes", at, at, radius):
		foe.take_pulse(power, stun, at.direction_to(foe.global_position) * (350.0 if solar else 0.0))
	if solar:
		for orb in _crossings(&"hostile_orbs", at, at, radius):
			orb.shatter()

extends RefCounted
## Swept circular weapon against the rim, fixed props and live mirror arcs.
## All radii, distances and contacts refer to the weapon's center in world px.
const RIM := 460.0
const BALL := 14.0
const BELL := 29.0
const PILLAR := 33.0
const EPS := 0.0001

static func _entry(relative: Vector2, heading: Vector2, radius: float) -> float:
	var projection := relative.dot(heading)
	var h2 := radius * radius - relative.cross(heading) ** 2
	if projection <= 0.0 or h2 <= EPS:
		return INF
	return projection - sqrt(h2)

static func _contact(at: Vector2, normal: Vector2, heading: Vector2, distance: float,
		bell := -1, pillar := -1, shield: Node2D = null) -> Dictionary:
	return {"point": at, "normal": normal, "distance": distance, "bell": bell,
			"pillar": pillar, "shield": shield, "direction": heading.bounce(normal).normalized()}

static func cast(origin: Vector2, heading: Vector2, bells: PackedVector2Array,
		pillars := PackedVector2Array(), mirrors: Array = []) -> Dictionary:
	var along := -origin.dot(heading)
	var distance := along + sqrt(maxf(0.0, along * along + (RIM - BALL) ** 2 - origin.length_squared()))
	var bell := -1
	var pillar := -1
	for i in bells.size():
		var first := _entry(bells[i] - origin, heading, BELL + BALL)
		if first >= -EPS and first < distance:
			distance = maxf(0.0, first)
			bell = i
	for i in pillars.size():
		var first := _entry(pillars[i] - origin, heading, PILLAR + BALL)
		if first >= -EPS and first < distance:
			distance = maxf(0.0, first)
			bell = -1
			pillar = i
	var shield := mirror_hit(origin, heading, mirrors, distance)
	if not shield.is_empty():
		return shield
	var point := origin + heading * distance
	var normal := -point.normalized()
	if bell >= 0:
		normal = (point - bells[bell]).normalized()
	elif pillar >= 0:
		normal = (point - pillars[pillar]).normalized()
	return _contact(point, normal, heading, distance, bell, pillar)

static func mirror_hit(origin: Vector2, heading: Vector2, mirrors: Array, limit: float) -> Dictionary:
	# Only the outer face is reflective. A throw can enter a gap and exit
	# through the back of an arc without being trapped inside a shield.
	var result := {}
	for foe in mirrors:
		if not is_instance_valid(foe) or foe.is_queued_for_deletion() or not foe.shield_active():
			continue
		var center: Vector2 = foe.global_position
		var radius: float = foe.shield_radius + BALL
		var first := _entry(center - origin, heading, radius)
		if first > limit or not is_finite(first):
			continue
		var d := maxf(first, 0.0)
		var point := origin + heading * d
		var normal := center.direction_to(point)
		var alignment := normal.dot(foe.facing)
		if foe.kind == "boss":
			alignment = absf(alignment)
		if alignment < cos(deg_to_rad(37.5 if foe.kind == "boss" else 67.5)):
			continue
		limit = d
		result = _contact(point, normal, heading, d, -1, -1, foe)
	return result

static func preview(origin: Vector2, heading: Vector2, bells: PackedVector2Array,
		pillars := PackedVector2Array(), mirrors: Array = []) -> PackedVector2Array:
	var points := PackedVector2Array([origin])
	for i in 3:
		var hit := cast(origin, heading, bells, pillars, mirrors)
		if i == 2:
			points.append(origin + heading * minf(hit.distance, 205.0))
			break
		origin = hit.point
		heading = hit.direction
		points.append(origin)
	return points

extends RefCounted
## Continuous collision against the inward rim and outward circular obstacles.
## Every caller uses unit headings and distances in world pixels.

const RIM := 460.0
const BALL := 14.0
const BELL := 29.0
const EPS := 0.0001

static func cast(origin: Vector2, heading: Vector2, bells: PackedVector2Array) -> Dictionary:
	var along := -origin.dot(heading)
	var distance := along + sqrt(maxf(0.0, along * along + (RIM - BALL) ** 2 - origin.length_squared()))
	var bell := -1
	for i in bells.size():
		var relative := bells[i] - origin
		var projection := relative.dot(heading)
		if projection <= 0.0:
			continue
		var h2 := (BELL + BALL) ** 2 - relative.cross(heading) ** 2
		if h2 <= EPS:
			continue
		var first := projection - sqrt(h2)
		if first >= -EPS and first < distance:
			distance = maxf(0.0, first)
			bell = i
	var point := origin + heading * distance
	var normal := -point.normalized() if bell < 0 else (point - bells[bell]).normalized()
	return {"point": point, "normal": normal, "distance": distance, "bell": bell,
			"direction": heading.bounce(normal).normalized()}

static func preview(origin: Vector2, heading: Vector2, bells: PackedVector2Array) -> PackedVector2Array:
	var points := PackedVector2Array([origin])
	for i in 3:
		var hit := cast(origin, heading, bells)
		if i == 2:
			points.append(origin + heading * minf(hit.distance, 205.0))
			break
		origin = hit.point
		heading = hit.direction
		points.append(origin)
	return points

extends Node2D
## Seeded particles, trails and shockwaves. Manual integration allows identical
## capture frames on fast, slow, and uncapped rendering devices.
var rng := RandomNumberGenerator.new()
var effects: Array[Dictionary] = []
var trauma := 0.0
var kick := Vector2.ZERO
var _trail_clock := 0.0

func _ready() -> void:
	rng.seed = 14155

func add_effect(node: Node2D, kind: StringName, duration: float, motion := Vector2.ZERO) -> void:
	effects.append({"node": node, "kind": kind, "age": 0.0, "duration": duration,
		"start": node.position, "motion": motion, "scale": node.scale, "alpha": node.modulate.a})

func pulse(at: Vector2, radius: float, tint: Color, seconds: float) -> void:
	# Keep broad energy on the dial. The eye and moving weapons occlude it.
	var ring := VfxManager.wave(self, at, radius, tint)
	ring.z_index = 1
	add_effect(ring, &"ring", seconds)
	add_effect(VfxManager.glow(self, at, radius * 2.5, Color(tint, 0.24), 0), &"glow", seconds * 0.55)

func ghost(at: Vector2) -> void:
	var sprite := VfxManager.sprite(self, "player_bellbearer", at, 85, 3)
	sprite.modulate = Color(1.24, 0.68, 0.40, 0.42)
	add_effect(sprite, &"ghost", 0.32)
	add_effect(VfxManager.glow(self, at, 96, Color(1.28, 0.48, 0.13, 0.40), 2), &"glow", 0.23)

func burst(at: Vector2, count: int, tint: Color, extent: float) -> void:
	for i in count:
		var dir := Vector2.from_angle(rng.randf() * TAU)
		var shard := i % 4 == 0
		var item := VfxManager.sprite(self, "particle_shard" if shard else "particle_spark",
			at + dir * 14.0, rng.randf_range(6.0, 15.0) if shard else rng.randf_range(12.0, 38.0), 1)
		item.rotation = dir.angle()
		item.material = VfxManager.additive
		item.modulate = tint if i % 3 else Color(1.75, 1.55, 0.89)
		item.modulate.a = minf(0.84, sqrt(13.0 / count))
		add_effect(item, &"chip" if shard else &"spark", rng.randf_range(0.28, 0.70),
			dir * extent * rng.randf_range(0.45, 1.3))

func trail(at: Vector2, direction: Vector2, dt: float, intense: bool) -> void:
	_trail_clock -= dt
	if _trail_clock > 0.0:
		return
	_trail_clock += 0.008 if intense else 0.016
	var item := VfxManager.glow(self, at, 57.0 if intense else 38.0, Color(1.47, 0.75, 0.16, 0.34), 0)
	add_effect(item, &"glow", 0.21 if intense else 0.14)
	var star := VfxManager.sprite(self, "particle_spark", at, rng.randf_range(10, 40), 1)
	star.rotation = direction.angle() + rng.randf_range(-0.21, 0.21)
	star.modulate = Color(VfxManager.GOLD, 0.64)
	star.material = VfxManager.additive
	add_effect(star, &"spark", rng.randf_range(0.16, 0.32),
		-direction * 40 + direction.orthogonal() * rng.randf_range(-25, 25))

func kick_camera(direction: Vector2, power: float) -> void:
	if not GameState.shake_enabled:
		return
	trauma = maxf(trauma, power)
	kick = direction * 6.0 * power

func camera_offset(t: float) -> Vector2:
	if not GameState.shake_enabled:
		return Vector2.ZERO
	return kick + Vector2(sin(87 * t), cos(102 * t)) * 7.0 * trauma * trauma

func advance(dt: float) -> void:
	trauma = maxf(0.0, trauma - 3.9 * dt)
	kick *= exp(-16 * dt)
	for i in range(effects.size() - 1, -1, -1):
		var f := effects[i]
		f.age += dt
		var item: Node2D = f.node
		var t: float = f.age / f.duration
		if t >= 1.0:
			item.queue_free()
			effects.remove_at(i)
			continue
		match f.kind:
			&"ring":
				item.material.set_shader_parameter("progress", t)
			&"filament":
				item.modulate.a = pow(1.0 - t, 1.8)
			_:
				item.modulate.a = f.alpha * (1.0 - t)
				item.position = f.start + f.motion * (1.0 - pow(1.0 - t, 3.0))
				if f.kind == &"chip":
					item.rotation += 7.0 * dt
				if f.kind != &"ghost":
					item.scale = f.scale * (1.0 - t * 0.8)

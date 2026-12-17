extends Node2D
## One shared fixed-step clock for locomotion, combat and visible attack timings.
## All attacks lock their world bearing at windup. No tracking after the tell.

const Optics := preload("res://scripts/game/ricochet.gd")
const ARCHETYPES := {
	"mote":   {"hp": 24,  "speed": 138, "radius": 15, "size": 48, "art": "enemy_cinder_mote"},
	"lancer": {"hp": 56,  "speed": 95,  "radius": 18, "size": 66, "art": "enemy_prism_lancer"},
	"golem":  {"hp": 115, "speed": 68,  "radius": 26, "size": 76, "art": "enemy_belfry_golem"},
	"cantor": {"hp": 68,  "speed": 88,  "radius": 20, "size": 65, "art": "enemy_eclipse_cantor"}
}
const SPREAD := 0.26
const RUBY := Color(1.65, 0.22, 0.32)
const HONEY := Color(1.7, 1.1, 0.48)
const PALE := Color(1.4, 1.31, 1.01)

var arena
var kind: String
var hp: float
var max_hp: float
var speed: float
var hit_radius: float
var dead := false
var stun := 0.0
var slow := 0.0
var facing := Vector2.UP
var shield_radius := 43.0
var mode: StringName = &"hunt"
var cooldown := 0.0
var remaining := 0.0
var _windup := 0.0
var _age := 0.0
var _impulse := Vector2.ZERO
var _flash := 0.0
var _clang := 0.0
var _lane := 1.0
var _cornered := 0.0
var _body: Sprite2D
var _plate: Sprite2D
var _aura: Sprite2D
var _ember: Sprite2D
var _breath := 0.0

func setup(host, archetype: String, level: float = 1.0) -> void:
	arena = host
	kind = archetype
	var spec: Dictionary = ARCHETYPES[kind]
	max_hp = spec.hp * level
	hp = max_hp
	hit_radius = spec.radius
	speed = spec.speed
	if position != arena.run.player:
		facing = position.direction_to(arena.run.player)
	# Alternate lanes in a pack without depending on wall clock or random IDs.
	_lane = 1.0 if get_tree().get_node_count_in_group(&"foes") % 2 == 0 else -1.0
	_breath = position.angle() * 3.0
	add_to_group(&"foes")
	var shade := VfxManager.sprite(self, "particle_soft_glow", Vector2(0, 9), spec.size * 1.7, -1)
	shade.modulate = Color(0.0, 0.0, 0.0, 0.92)
	_aura = VfxManager.glow(self, Vector2.ZERO, spec.size * 1.9, RUBY, 0)
	_body = VfxManager.sprite(self, spec.art, Vector2.ZERO, spec.size, 2)
	_body.material = VfxManager.make_material(VfxManager.FLASH)
	if kind == "golem":
		# The polished face is 51/128 of the texture diameter from its pivot.
		_plate = VfxManager.sprite(self, "enemy_belfry_shield", Vector2.ZERO,
			shield_radius * 128.0 / 51.0, 3)
		_plate.material = VfxManager.make_material(VfxManager.FLASH)
		_ember = VfxManager.glow(self, Vector2.ZERO, 43, HONEY, 3)
	_pose()

func shield_active() -> bool:
	return kind == "golem" and not dead and stun <= 0.0

func shield_clang() -> void:
	_clang = 0.16

func _interrupt(seconds: float) -> void:
	stun = maxf(stun, seconds)
	remaining = 0.0
	cooldown = maxf(cooldown, seconds + 0.2)
	mode = &"hunt"
	if _plate != null:
		_plate.hide()

func _damage(power: float, critical: bool, continuous := false) -> void:
	if dead or power <= 0.0:
		return
	var amount := power * (1.35 if kind == "lancer" and stun > 0.0 else 1.0)
	hp = maxf(0.0, hp - amount)
	if not continuous:
		_flash = 0.115
		_body.material.set_shader_parameter("flash_amount", 0.87)
		arena.damage_text(position, amount, critical)
	if hp <= 0.00001:
		dead = true
		hide()
		arena.slain(self)
		queue_free()

func take_pendulum_hit(power: float, returning: bool, direction: Vector2) -> void:
	if dead:
		return
	# The outer reflective arc is resolved by the same cast used for preview.
	# Reaching the body means the throw came through a gap, or was recalled.
	if returning and shield_active():
		arena.effects.burst(position + facing * shield_radius, 24, VfxManager.TEAL, 80)
		_interrupt(1.2)
	if mode == &"hunt" and kind != "golem":
		_impulse += direction * (126.0 if returning else 61.0)
	_damage(power, returning)

func take_pulse(power: float, seconds: float, knockback: Vector2) -> void:
	if dead:
		return
	_damage(power, false)
	if not dead:
		_impulse += knockback
		if seconds > 0.0:
			_interrupt(seconds)

func scorch(power: float) -> void:
	slow = 0.12
	_damage(power, false, true)

func pull(displacement: Vector2) -> void:
	if not dead:
		position += displacement
		_constrain()

func _constrain() -> void:
	position = position.limit_length(Optics.RIM - hit_radius)
	for center in arena.run.bells:
		_separate(center, Optics.BELL + hit_radius)
	for center in arena.run.pillars:
		_separate(center, Optics.PILLAR + hit_radius)

func _separate(center: Vector2, radius: float) -> void:
	var offset := position - center
	if offset.length_squared() < radius * radius:
		position = center + (offset.normalized() if not offset.is_zero_approx() else -facing) * radius

func _skirt(desired: Vector2, center: Vector2, clearance: float) -> Vector2:
	var offset := center - position
	var ahead := offset.dot(desired)
	if ahead <= 0.0 or ahead > clearance + 42.0:
		return desired
	var cross := offset.cross(desired)
	if absf(cross) >= clearance + 2.0:
		return desired
	var side := signf(cross) if absf(cross) > 0.5 else _lane
	var deflect := asin(minf(1.0, (clearance + 3.0) / maxf(offset.length(), 0.1)))
	return offset.normalized().rotated(side * deflect)

func _steer(desired: Vector2) -> Vector2:
	# Tangent steering keeps a pursuer directly behind a bell from getting stuck.
	for center in arena.run.bells:
		desired = _skirt(desired, center, Optics.BELL + hit_radius)
	for center in arena.run.pillars:
		desired = _skirt(desired, center, Optics.PILLAR + hit_radius)
	var push := Vector2.ZERO
	for other in get_tree().get_nodes_in_group(&"foes"):
		if other == self or other.is_queued_for_deletion():
			continue
		var offset: Vector2 = position - other.global_position
		var limit: float = hit_radius + other.hit_radius + 12.0
		if offset.length_squared() < limit * limit:
			var away := offset.normalized() if not offset.is_zero_approx() else facing.orthogonal() * _lane
			push += away * (1.0 - offset.length()/limit) * 1.7
	return (desired + push).limit_length()

func _prepare(seconds: float) -> void:
	mode = &"windup"
	_windup = seconds
	remaining = seconds

func _hunt(dt: float, rate: float) -> void:
	var offset: Vector2 = arena.run.player - position
	var distance := offset.length()
	var desired := offset.normalized() if distance > 0.001 else facing
	if kind == "golem":
		facing = facing.rotated(clampf(facing.angle_to(desired), -2.15*dt, 2.15*dt))
	else:
		facing = desired
	if kind == "mote":
		if distance <= 110.0 and cooldown <= 0.0:
			_prepare(0.22)
		elif distance > 110.0:
			desired = desired.rotated(_lane * 0.19)
	elif kind == "lancer":
		if distance <= 320.0 and cooldown <= 0.0:
			_prepare(0.85)
	elif kind == "cantor":
		# Retreat before chanting, but let a cornered Cantor retaliate.
		_cornered = _cornered + dt if distance < 230.0 else 0.0
		if cooldown <= 0.0 and ((distance >= 230.0 and distance <= 310.0) or _cornered >= 1.0):
			_prepare(0.75)
			_cornered = 0.0
		elif distance < 230.0:
			desired = -desired
			if position.length() > 420.0 and desired.dot(position) > 0.0:
				desired = desired.orthogonal() * _lane
		elif distance < 310.0:
			desired = desired.orthogonal() * _lane
	if mode == &"hunt":
		# Keep the heavy guard at melee range. Walking through the player's
		# centre would put the muzzle behind the shield during contact.
		var travel := speed * rate * dt
		if kind == "golem":
			travel = minf(travel, maxf(0.0, distance - hit_radius - 15.5))
		position += _steer(desired) * travel
		_constrain()

func _release() -> void:
	if kind == "cantor":
		for i in [-1, 0, 1]:
			var dir := facing.rotated(i * SPREAD)
			arena.shoot(position + dir * 25.0, dir)
		arena.effects.burst(position, 14, RUBY, 66)
		AudioManager.play_sfx("launch", -5)
		cooldown = 2.2
		mode = &"hunt"
	else:
		mode = &"lunge"
		remaining = 1.55 if kind == "lancer" else 0.25
		if kind == "lancer":
			arena.effects.burst(position, 14, RUBY, 67)
			AudioManager.play_sfx("dash", -5)

func _flight_limit() -> float:
	# The crimson line and the lunge share this exact swept-disc collision.
	var projection := -position.dot(facing)
	var d := projection + sqrt(maxf(0.0, projection * projection +
		(Optics.RIM - hit_radius) ** 2 - position.length_squared()))
	for center in arena.run.pillars:
		var v: Vector2 = center - position
		var h2 := (Optics.PILLAR + hit_radius) ** 2 - v.cross(facing) ** 2
		if v.dot(facing) > 0.0 and h2 > 0.0:
			d = minf(d, v.dot(facing) - sqrt(h2))
	return maxf(d, 0.0)

func _lunge(dt: float, rate: float) -> void:
	var lancer := kind == "lancer"
	var distance := minf(dt, remaining) * (620.0 if lancer else 480.0) * rate
	var limit := _flight_limit()
	position += facing * minf(distance, limit)
	remaining -= dt
	if lancer and distance >= limit:
		_interrupt(1.2)
		arena.effects.burst(position, 23, VfxManager.TEAL, 86)
		AudioManager.play_sfx("shield_clang", -6)
	elif distance >= limit or remaining <= 0.000001:
		mode = &"recover"
		remaining = 0.28
		cooldown = 0.95

func advance(dt: float) -> void:
	if dead or is_queued_for_deletion():
		return
	_age += dt
	var start := position
	var rate := 0.75 if slow > 0.0 else 1.0
	_flash = maxf(0.0, _flash - dt)
	_clang = maxf(0.0, _clang - dt)
	cooldown = maxf(0.0, cooldown - dt)
	slow = maxf(0.0, slow - dt)
	if _impulse.length_squared() > 0.5:
		position += _impulse * dt
		_impulse *= exp(-7.0 * dt)
		_constrain()
	if stun > 0.0:
		stun = maxf(0.0, stun - dt)
		if stun < 0.000001:
			stun = 0.0
	else:
		if mode == &"hunt":
			_hunt(dt, rate)
		if mode == &"windup":
			remaining -= dt
			if remaining <= 0.000001:
				_release()
		elif mode == &"lunge":
			_lunge(dt, rate)
		elif mode == &"recover":
			remaining -= dt
			if remaining <= 0.000001:
				mode = &"hunt"
		var target: Vector2 = arena.run.player
		var closest := start if start == position else Geometry2D.get_closest_point_to_segment(target, start, position)
		if closest.distance_to(target) <= 16.0 + hit_radius:
			arena.run.hurt()
	_pose()

func _pose() -> void:
	var bob := sin(_age * 4.7 + _breath)
	var charge := clampf(1.0 - remaining / _windup, 0.0, 1.0) if mode == &"windup" else 0.0
	var glow := VfxManager.TEAL if stun > 0.0 else (HONEY if slow > 0.0 else RUBY)
	glow.a = (0.88 if stun > 0.0 else 0.26 + 0.54 * charge) + 0.06 * bob
	_aura.modulate = glow
	_body.material.set_shader_parameter("flash_amount", 0.87 * _flash / 0.115)
	_body.material.set_shader_parameter("tint_amount", 0.6 if stun > 0.0 else 0.0)
	_body.rotation = facing.angle() + PI * 0.5
	if kind == "cantor":
		_body.rotation = 0.12 * facing.x + bob * 0.06
		_body.position.y = bob * 4.8
	elif kind == "mote":
		_body.rotation += sin(_age * 23.0) * 0.075
		_body.position.y = -14.0 * sin(PI * remaining/0.25) if mode == &"lunge" else 0.0
	elif kind == "golem":
		_plate.visible = shield_active()
		_plate.rotation = _body.rotation
		_plate.material.set_shader_parameter("flash_amount", 0.52 * pow(_clang / 0.16, 2.0))
		_ember.position = -facing * 17.0
		_ember.modulate.a = 0.46 + 0.24 * sin(_age * 8.0)
	queue_redraw()

func _star(p: Vector2, r: float, color: Color) -> void:
	draw_line(p - Vector2.RIGHT*r, p + Vector2.RIGHT*r, color, 1.85, true)
	draw_line(p - Vector2.DOWN*r, p + Vector2.DOWN*r, color, 1.85, true)

func _sight(progress: float) -> void:
	var d := _flight_limit()
	var end := facing * d
	var hot := RUBY.lerp(HONEY, progress * progress)
	draw_line(Vector2.ZERO, end, Color(RUBY, 0.14 + 0.10*progress), 18.0, true)
	draw_line(Vector2.ZERO, end, Color(RUBY, 0.8), 5.0, true)
	draw_line(Vector2.ZERO, end, hot, 1.5 + progress, true)
	for s in [-1, 1]:
		var edge = facing.orthogonal() * 17.5 * s
		draw_line(edge, end + edge, Color(RUBY, 0.62), 1.4, true)
	var along := 42.0 + fmod(_age * 135.0, 85.0)
	while along < d:
		var tip := facing * along
		for s in [-1, 1]:
			draw_line(tip, tip - facing * 12 + facing.orthogonal() * 9 * s, hot, 2.3, true)
		along += 85.0
	draw_arc(end, 12.0, 0, TAU, 24, hot, 1.8, true)
	_star(end, 7.0, PALE)

func _sigil(progress: float) -> void:
	var r := 36.0 + 14.0 * (1.0 - progress)
	var ink := RUBY.lerp(HONEY, progress)
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 64, Color(RUBY, 0.36), 8.0, true)
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 64, RUBY, 2.6, true)
	for i in 6:
		var a := _age * 1.8 + i * TAU / 6.0
		draw_arc(Vector2.ZERO, r+7, a, a+0.78, 16, ink, 1.7, true)
		_star(Vector2.from_angle(a) * (r+7), 4.5, PALE)
	for i in [-1, 0, 1]:
		var dir := facing.rotated(i * SPREAD)
		draw_line(dir * r, dir * (r + 34), Color(RUBY, 0.6), 4.0, true)
		_star(dir * (r + 34), 5.2, HONEY)

func _draw() -> void:
	if dead:
		return
	if mode == &"windup":
		var progress := 1.0 - remaining / _windup
		if kind == "lancer":
			_sight(progress)
		elif kind == "cantor":
			_sigil(progress)
		else:
			draw_arc(Vector2.ZERO, 23.0 + 8.0 * (1.0 - progress), 0, TAU, 40, RUBY, 2.4, true)
			draw_line(facing * 23.0, facing * 50.0, HONEY, 2.5, true)
	elif mode == &"lunge":
		for side in [-1, 0, 1]:
			var tail = facing.orthogonal() * side * 8.0
			draw_line(tail, tail - facing * (87 - absi(side)*40), Color(RUBY, 0.6), 4, true)
	if stun > 0.0:
		for i in 3:
			var a := _age * 6.0 + i * TAU / 3.0
			_star(Vector2(cos(a) * 21.0, -hit_radius - 19.0 + sin(a) * 6.0), 4.2, HONEY)
		draw_arc(Vector2.ZERO, hit_radius + 15.0, 0.0, TAU, 48, VfxManager.TEAL, 1.7, true)
	if hp < max_hp:
		var root := Vector2(-20, 59.0 if shield_active() else hit_radius + 19.0)
		draw_line(root, root + Vector2(40, 0), Color("0b0f1a"), 6.0, true)
		draw_line(root, root + Vector2(40*hp/max_hp, 0), Color("f25c66"), 3, true)
		_star(root, 2.6, HONEY)


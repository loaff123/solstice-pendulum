extends RefCounted
## Shared player and chain state, independent swept contacts for every weapon.
const Optics := preload("res://scripts/game/ricochet.gd")
const Encounter := preload("res://scripts/game/encounter.gd")
enum State { ORBITING, FLYING, ANCHORED, RECALLING }
signal event(kind: StringName, at: Vector2, amount: int)
const RELICS := ["prism_splitter", "quicksilver_tether", "resonant_chime",
	"gravity_recall", "chrono_shard", "twin_pendulum", "vesper_mines",
	"stained_aegis", "overclocked_spring"]
const LADDER := [1, 2, 3, 4, 5, 6, 8, 10, 12]
const MAX_FOCUS := 1.8
const CATCH_TIME := 0.24
const CATCH_RADIUS := 64.0
const RECALL_SPEED := 1320.0
const DASH_TIME := 0.16
const DASH_COOLDOWN := 1.10
const ORBIT_RADIUS := 34.0
const AIM_RADIUS := 56.0

var encounter: Encounter
var bells := PackedVector2Array([Vector2(0, -279), Vector2(242, 139.5), Vector2(-242, 139.5)])
var bell_wait := PackedFloat32Array([0, 0, 0])
var player := Vector2(0, 62)
var velocity := Vector2.ZERO
var facing := Vector2.RIGHT
var hp := 5
var invulnerable := 0.0
var dash_charges := 2
var dash_left := 0.0
var dash_dir := Vector2.ZERO
var recharge := 0.0
var ghosts := 0
var clock := 0.0
var age := 0.0

class Sun:
	var state := State.ORBITING
	var ball := Vector2.ZERO
	var heading := Vector2.RIGHT
	var speed := 980.0
	var bounces := 4
	var charged := false
	var flight_time := 0.0
	var anchor_time := 0.0
	var catch_left := 0.0
	var catch_offset := Vector2.ZERO
	var recall_origin := Vector2.ZERO
	var next_hit := {}
	var split := false
	var echo := false
	var contact := {}
	var to_contact := 0.0

var suns: Array[Sun] = [Sun.new()]
var echoes: Array[Sun] = []
var mines := PackedVector2Array()
var relics: Array[String] = []
var pillars := PackedVector2Array()
var core_blocked := false
var next_sun := 0
var aim_index := 0
var max_hp := 5
var max_focus := MAX_FOCUS
var dash_cooldown := DASH_COOLDOWN
var aegis := false
var aegis_wait := 0.0
var bonus_power := 1.0
var solar_radius: float:
	get: return 155.0 * (1.45 if "resonant_chime" in relics else 1.0)
var solar_left := 0.0
var aim := Vector2.UP
var aiming := false
var focus := MAX_FOCUS
var chrono := 0.0
var catch_left: float:
	get:
		var left := 0.0
		for sun in suns:
			left = maxf(left, sun.catch_left)
		return left

# The primary sun remains accessible to the single-weapon HUD and M1 harness.
var state: int:
	get: return suns[0].state
	set(value): suns[0].state = value
var ball: Vector2:
	get: return suns[0].ball
	set(value): suns[0].ball = value
var heading: Vector2:
	get: return suns[0].heading
	set(value): suns[0].heading = value
var bounces: int:
	get: return suns[0].bounces
	set(value): suns[0].bounces = value
var charged: bool:
	get: return suns[0].charged
	set(value): suns[0].charged = value
var speed: float:
	get: return suns[0].speed
	set(value): suns[0].speed = value
var anchor_time: float:
	get: return suns[0].anchor_time
	set(value): suns[0].anchor_time = value
var chain_step := 0
var chain: int:
	get: return LADDER[chain_step]
var peak_chain := 1
var chain_linger := 0.0
var score := 0
var perfects := 0
var backstabs := 0
var chime_index := 0
var scale_factor: float:
	get: return lerpf(1.0, 0.22, chrono)

func _init(tree: SceneTree = null) -> void:
	encounter = Encounter.new(tree)

	suns[0].ball = player + Vector2.RIGHT * ORBIT_RADIUS

func acquire(id: String) -> bool:
	match id:
		"heart":
			max_hp += 1
			hp += 1
			return true
		"repair":
			hp = mini(max_hp, hp + 2)
			return true
		"tempo":
			bonus_power += 0.1
			return true
	if id not in RELICS or id in relics:
		return false
	relics.append(id)
	match id:
		"chrono_shard":
			max_focus = MAX_FOCUS * 1.5
			focus = max_focus
		"overclocked_spring":
			dash_cooldown = DASH_COOLDOWN * 0.75
		"stained_aegis":
			aegis = true
		"twin_pendulum":
			suns.append(Sun.new())
			suns[1].ball = player - Vector2.from_angle(clock * 2.5) * ORBIT_RADIUS
	return true

func reset_weapons() -> void:
	aiming = false
	chrono = 0.0
	solar_left = 0.0
	chain_step = 0
	chain_linger = 0
	next_sun = 0
	aim_index = 0
	mines.clear()
	echoes.clear()
	for i in suns.size():
		suns[i] = Sun.new()
		suns[i].ball = player + Vector2.from_angle(clock * 2.5 + i * PI) * ORBIT_RADIUS
	dash_left = 0.0
	recharge = 0.0
	velocity = Vector2.ZERO

func advance_chain(steps: int) -> void:
	chain_step = clampi(chain_step + steps, 0, LADDER.size() - 1)
	peak_chain = maxi(peak_chain, chain)
	score += 10 * steps * chain
	event.emit(&"chain", ball, chain)

func damage(sun: Sun = null) -> float:
	var power := 24.0 * (1.0 + 0.24 * mini(chain - 1, 8)) * bonus_power
	if sun == null:
		sun = suns[0]
	if sun.charged:
		power *= 1.30
	if suns.size() == 2:
		power *= 0.72
	if chain >= 3 and "chrono_shard" in relics:
		power *= 1.35
	return power * (0.55 if sun.echo else 1.0)

func aim_at(world_position: Vector2) -> void:
	if player.distance_squared_to(world_position) > 0.01:
		aim = player.direction_to(world_position)

func preview() -> PackedVector2Array:
	return Optics.preview(player, aim, bells, pillars, encounter.mirrors())

func begin_aim() -> void:
	for offset in suns.size():
		aim_index = (next_sun + offset) % suns.size()
		if suns[aim_index].state == State.ORBITING:
			aiming = true
			_align(suns[aim_index])
			return

func _align(sun: Sun) -> Dictionary:
	sun.contact = Optics.cast(player, aim, bells, pillars)
	var limit := minf(AIM_RADIUS, sun.contact.distance)
	var mirror := Optics.mirror_hit(player, aim, encounter.mirrors(), limit)
	if not mirror.is_empty():
		limit = mirror.distance
	sun.ball = player + aim * limit
	sun.to_contact = sun.contact.distance - limit
	return mirror

func launch() -> void:
	if not aiming:
		return
	var sun := suns[aim_index]
	var muzzle := _align(sun)
	aiming = false
	next_sun = (aim_index + 1) % suns.size()
	if _idle():
		chain_step = 0
		chime_index = 0
	sun.state = State.FLYING
	sun.charged = solar_left > 0.0
	solar_left = 0.0
	var fast := "overclocked_spring" in relics
	sun.speed = 980.0 * (1.35 if sun.charged else 1.0) * (1.35 if fast else 1.0)
	sun.bounces = 4 + int(sun.charged) + (2 if fast else 0)
	sun.split = false
	sun.flight_time = 0.0
	sun.next_hit.clear()
	chain_linger = 0.0
	sun.heading = aim
	event.emit(&"launch", sun.ball, aim_index)
	if muzzle.is_empty():
		_sweep(sun, player, sun.ball)
	else:
		# A point-blank throw can start inside the reflective radius. Resolve
		# that contact before checking for body damage or advancing the AI.
		_sweep(sun, player, sun.ball, muzzle.shield)
		_bounce(sun, muzzle)

func _idle() -> bool:
	for sun in suns:
		if sun.state != State.ORBITING:
			return false
	return true

func recall() -> void:
	for sun in suns:
		if sun.state in [State.FLYING, State.ANCHORED]:
			_recall(sun)

func _recall(sun: Sun) -> void:
	sun.state = State.RECALLING
	sun.catch_left = 0.0
	sun.next_hit.clear()
	sun.recall_origin = sun.ball
	event.emit(&"recall", sun.ball, 0)
	_detonate()
	if sun.ball.distance_to(player) <= CATCH_RADIUS:
		_converge(sun)

func _converge(sun: Sun) -> void:
	sun.catch_left = CATCH_TIME
	sun.catch_offset = sun.ball - player
	event.emit(&"window", player, 0)

func try_catch() -> bool:
	if catch_left <= 0:
		return false
	for sun in suns:
		if sun.catch_left > 0.0:
			_sweep(sun, sun.ball, player)
			event.emit(&"filament", sun.recall_origin, 0)
			_finish_recall(sun)
	perfects += 1
	solar_left = 2.6
	if chain > 1:
		score += 250 * chain
	focus = minf(max_focus, focus + 0.45)
	_refund_dash()
	if "resonant_chime" in relics and perfects % 2 == 0:
		hp = mini(max_hp, hp + 1)
	_solar()
	return true

func _solar() -> void:
	_detonate()
	encounter.pulse(player, solar_radius, 38.0 if "resonant_chime" in relics else 20.0, 0.0, true)
	event.emit(&"solar", player, chain)

func _detonate() -> void:
	for at in mines:
		encounter.pulse(at, 102, 28, 0, false)
		event.emit(&"mine", at, 0)
	mines.clear()

func _finish_recall(sun: Sun) -> void:
	sun.state = State.ORBITING
	sun.charged = false
	sun.catch_left = 0.0
	chain_linger = 1.55
	sun.ball = player + Vector2.from_angle(clock * 2.5 + PI * suns.find(sun)) * ORBIT_RADIUS

func dash(movement: Vector2) -> void:
	if dash_left > 0.0 or dash_charges <= 0:
		return
	dash_dir = movement.normalized() if not movement.is_zero_approx() else aim
	dash_left = DASH_TIME
	invulnerable = maxf(invulnerable, 0.22)
	if dash_charges == 2:
		recharge = dash_cooldown
	dash_charges -= 1
	ghosts = 0
	event.emit(&"dash", player, 0)

func _refund_dash() -> void:
	dash_charges = mini(2, dash_charges + 1)
	if dash_charges == 2:
		recharge = 0.0

func hurt() -> bool:
	if invulnerable > 0.0 or hp == 0:
		return false
	invulnerable = 0.85
	if aegis:
		aegis = false
		aegis_wait = 14.0
		_solar()
		return false
	hp -= 1
	event.emit(&"hurt", player, hp)
	return true

func _move(dt: float, movement: Vector2) -> void:
	invulnerable = maxf(0.0, invulnerable - dt)
	if dash_charges < 2:
		recharge -= dt
		if recharge <= 0.00001:
			recharge = dash_cooldown
			_refund_dash()
	if dash_left > 0.0:
		if ghosts < 4 and dash_left <= DASH_TIME * (1.0 - ghosts * 0.25):
			event.emit(&"ghost", player, ghosts)
			ghosts += 1
		player += dash_dir * (175.0 / DASH_TIME) * minf(dt, dash_left)
		dash_left = maxf(0.0, dash_left - dt)
		velocity = Vector2.ZERO
		facing = dash_dir
	else:
		var accel := 2600.0 if movement.is_zero_approx() else 2400.0
		velocity = velocity.move_toward(movement.limit_length() * 310.0, accel * dt)
		if velocity.length() > 1.0:
			facing = velocity.normalized()
		player += velocity * dt
	for at in bells:
		_separate(at, Optics.BELL)
	for at in pillars:
		_separate(at, Optics.PILLAR)
	if core_blocked:
		_separate(Vector2.ZERO,54)
	player = player.limit_length(Optics.RIM - 16.0)

func _separate(at: Vector2, radius: float) -> void:
	var diff := player - at
	if diff.length_squared() < (radius + 16.0) ** 2:
		player = at + (diff.normalized() if not diff.is_zero_approx() else Vector2.UP) * (radius + 16.0)

func _note(sun: Sun) -> void:
	event.emit(&"note", sun.ball, chime_index)
	chime_index = mini(chime_index + 1, 7)

func _bell(index: int, sun: Sun = null) -> bool:
	if bell_wait[index] > 0.00001:
		return false
	bell_wait[index] = 1.5
	if sun == null:
		sun = suns[0]
	if not sun.echo:
		sun.bounces += 2
	advance_chain(2)
	encounter.pulse(bells[index], 135.0, 22.0, 0.95, false)
	event.emit(&"bell", bells[index], index)
	return true

func _sweep(sun: Sun, start: Vector2, end: Vector2, blocked: Node2D = null) -> void:
	var returning := sun.state == State.RECALLING
	if returning:
		for i in bells.size():
			var point := start if start == end else Geometry2D.get_closest_point_to_segment(bells[i], start, end)
			if point.distance_to(bells[i]) <= Optics.BELL + Optics.BALL and _bell(i, sun):
				_note(sun)
	var power := damage(sun) * (1.65 if returning else 1.0)
	for pos in encounter.sweep(start, end, Optics.BALL, power, returning, sun.next_hit, blocked):
		if returning:
			backstabs += 1
		advance_chain(1)
		_note(sun)
		event.emit(&"crit" if returning else &"hit", pos, roundi(power))

func _plot(sun: Sun) -> void:
	sun.contact = Optics.cast(sun.ball, sun.heading, bells, pillars)
	sun.to_contact = sun.contact.distance

func _relic_bounce(sun: Sun) -> void:
	if sun.echo:
		return
	if "vesper_mines" in relics:
		if mines.size() == 6:
			mines.remove_at(0)
		mines.append(sun.ball)
	if "prism_splitter" in relics and not sun.split:
		sun.split = true
		var echo := Sun.new()
		echo.echo = true
		echo.state = State.FLYING
		echo.ball = sun.ball
		echo.speed = sun.speed
		echo.charged = sun.charged
		echo.heading = sun.heading.rotated(deg_to_rad(22))
		echo.bounces = 2
		_plot(echo)
		echoes.append(echo)
		event.emit(&"split", sun.ball, 0)

func _bounce(sun: Sun, hit: Dictionary) -> void:
	sun.heading = hit.direction
	if hit.shield != null:
		sun.next_hit[hit.shield.get_instance_id()] = encounter.now + Encounter.HIT_INTERVAL
		hit.shield.shield_clang()
		event.emit(&"clang", sun.ball, 0)
		advance_chain(1)
	elif hit.bell >= 0:
		if not _bell(hit.bell, sun) or sun.echo:
			sun.bounces -= 1
	else:
		sun.bounces -= 1
		advance_chain(1)
	if hit.pillar < 0 and hit.shield == null:
		_relic_bounce(sun)
	_plot(sun)
	_note(sun)
	event.emit(&"bounce", sun.ball, sun.bounces)

func _fly(sun: Sun, dt: float) -> void:
	var remaining := minf(dt, 2.2 - sun.flight_time) * sun.speed
	sun.flight_time += dt
	# Static contacts stay exact. Moving mirrors are rechecked every tick
	# and on each reflection. Bound the work for coincident shield edges.
	var mirrors := encounter.mirrors()
	for iteration in 6:
		if remaining <= 0.00001 or sun.bounces <= 0:
			break
		var start := sun.ball
		var mirror := Optics.mirror_hit(start, sun.heading, mirrors, minf(remaining, sun.to_contact))
		if not mirror.is_empty():
			sun.ball = mirror.point
			_sweep(sun, start, sun.ball, mirror.shield)
			remaining -= mirror.distance
			_bounce(sun, mirror)
		elif remaining < sun.to_contact:
			sun.to_contact -= remaining
			sun.ball += sun.heading * remaining
			_sweep(sun, start, sun.ball)
			break
		else:
			sun.ball = sun.contact.point
			_sweep(sun, start, sun.ball)
			remaining -= sun.to_contact
			_bounce(sun, sun.contact)
	if sun.bounces <= 0 or sun.flight_time >= 2.2 - 0.000001:
		sun.state = State.ANCHORED
		sun.anchor_time = 3.2
		event.emit(&"anchor", sun.ball, 0)

func _home(sun: Sun, dt: float) -> void:
	var start := sun.ball
	if "gravity_recall" in relics:
		encounter.pull(start, player, dt)
	if sun.catch_left > 0.0:
		sun.catch_left = maxf(0.0, sun.catch_left - dt)
		sun.ball = player + sun.catch_offset * pow(sun.catch_left / CATCH_TIME, 0.65)
		_sweep(sun, start, sun.ball)
		if sun.catch_left <= 0.000001:
			_finish_recall(sun)
		return
	sun.heading = sun.ball.direction_to(player)
	sun.ball = sun.ball.move_toward(player, RECALL_SPEED * dt)
	_sweep(sun, start, sun.ball)
	if sun.ball.distance_to(player) <= CATCH_RADIUS:
		_converge(sun)

func tick(real_dt: float, movement: Vector2, dilation := 1.0) -> void:
	age += real_dt
	if aiming:
		focus = maxf(0.0, focus - real_dt)
	else:
		focus = minf(max_focus, focus + (1.2 if "chrono_shard" in relics else 0.75) * real_dt)
	var slow := aiming and focus > 0.000001
	var was_slow := chrono > 0.0
	chrono = move_toward(chrono, 1.0 if slow else 0.0, real_dt * (9.0 if slow else 12.0))
	if not was_slow and slow:
		event.emit(&"slow", player, 0)
	elif was_slow and chrono == 0.0:
		event.emit(&"resume", player, 0)
	var dt := real_dt * scale_factor * dilation
	clock += dt
	encounter.tick(dt)
	_move(dt, movement)
	solar_left = maxf(0.0, solar_left - dt)
	for i in bell_wait.size():
		bell_wait[i] = maxf(0.0, bell_wait[i] - dt)
	if aegis_wait > 0:
		aegis_wait = maxf(0, aegis_wait - dt)
		if aegis_wait <= 0.00001:
			aegis = true
			aegis_wait = 0.0
	if _idle():
		chain_linger = maxf(0, chain_linger - dt)
		if chain_linger == 0.0:
			chain_step = 0
	for i in range(echoes.size()-1, -1, -1):
		_fly(echoes[i], dt)
		if echoes[i].state != State.FLYING:
			echoes.remove_at(i)
	for i in suns.size():
		var sun := suns[i]
		match sun.state:
			State.ORBITING:
				if aiming and i == aim_index:
					_align(sun)
				else:
					sun.ball = player + Vector2.from_angle(clock * 2.5 + PI * i) * ORBIT_RADIUS
			State.FLYING:
				_fly(sun, dt)
			State.ANCHORED:
				sun.anchor_time -= dt
				if sun.anchor_time <= 0.000001:
					_recall(sun)
			State.RECALLING:
				_home(sun, dt)
		if sun.state in [State.FLYING, State.ANCHORED] and "quicksilver_tether" in relics:
			encounter.scorch(player, sun.ball, dt)

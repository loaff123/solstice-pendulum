extends RefCounted
## Fixed-step game rules. Presentation observes events and never decides hits.
const Optics := preload("res://scripts/game/ricochet.gd")
const Encounter := preload("res://scripts/game/encounter.gd")
enum State { ORBITING, FLYING, ANCHORED, RECALLING }
signal event(kind: StringName, at: Vector2, amount: int)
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
var state := State.ORBITING
var aim := Vector2.UP
var aiming := false
var focus := MAX_FOCUS
var chrono := 0.0
var ball := player + Vector2.RIGHT * ORBIT_RADIUS
var heading := Vector2.RIGHT
var speed := 980.0
var bounces := 4
var flight_time := 0.0
var _contact: Dictionary
var _to_contact := 0.0
var anchor_time := 0.0
var catch_left := 0.0
var _catch_offset := Vector2.ZERO
var solar_left := 0.0
var charged := false
var chain_step := 0
var chain: int:
	get: return LADDER[chain_step]
var peak_chain := 1
var chain_linger := 0.0
var score := 0
var perfects := 0
var chime_index := 0
var scale_factor: float:
	get: return lerpf(1.0, 0.22, chrono)

func _init(tree: SceneTree = null) -> void:
	encounter = Encounter.new(tree)

func advance_chain(steps: int) -> void:
	chain_step = clampi(chain_step + steps, 0, LADDER.size() - 1)
	peak_chain = maxi(peak_chain, chain)
	score += 10 * steps * chain
	event.emit(&"chain", ball, chain)

func damage() -> float:
	return 24.0 * (1.0 + 0.24 * mini(chain - 1, 8)) * (1.30 if charged else 1.0)

func aim_at(world_position: Vector2) -> void:
	if player.distance_squared_to(world_position) > 0.01:
		aim = player.direction_to(world_position)

func preview() -> PackedVector2Array:
	return Optics.preview(player, aim, bells)

func begin_aim() -> void:
	if state == State.ORBITING:
		aiming = true
		_align()

func _align() -> void:
	_contact = Optics.cast(player, aim, bells)
	# Draw the sun out to the sight ring while winding up. Never put it
	# beyond a contact, even when aiming from immediately beside a bell.
	var reach := minf(AIM_RADIUS, _contact.distance)
	ball = player + aim * reach
	_to_contact = _contact.distance - reach

func launch() -> void:
	if state != State.ORBITING or not aiming:
		return
	_align()
	aiming = false
	state = State.FLYING
	charged = solar_left > 0.0
	solar_left = 0.0
	speed = 980.0 * (1.35 if charged else 1.0)
	bounces = 5 if charged else 4
	flight_time = 0.0
	chain_linger = 0.0
	chain_step = 0
	chime_index = 0
	heading = aim
	event.emit(&"launch", ball, int(charged))
	_sweep(player, ball)

func recall() -> void:
	if state != State.FLYING and state != State.ANCHORED:
		return
	state = State.RECALLING
	catch_left = 0.0
	encounter.next_hit.clear()
	event.emit(&"recall", ball, 0)
	if ball.distance_to(player) <= CATCH_RADIUS:
		_converge()

func _converge() -> void:
	catch_left = CATCH_TIME
	_catch_offset = ball - player
	event.emit(&"window", player, 0)

func try_catch() -> bool:
	if state != State.RECALLING or catch_left <= 0.0:
		return false
	# Resolve the last part of the cleave before pulsing, even on an
	# immediate catch at the outside of the convergence ring.
	_sweep(ball, player)
	perfects += 1
	solar_left = 2.6
	if chain > 1:
		score += 250 * chain
	focus = minf(MAX_FOCUS, focus + 0.45)
	_refund_dash()
	encounter.pulse(player, 155.0, 20.0, 0.0, true)
	event.emit(&"solar", player, chain)
	_finish_recall()
	return true

func _finish_recall() -> void:
	state = State.ORBITING
	charged = false
	catch_left = 0.0
	chain_linger = 1.55
	ball = player + Vector2.from_angle(clock * 2.5) * ORBIT_RADIUS

func dash(movement: Vector2) -> void:
	if dash_left > 0.0 or dash_charges <= 0:
		return
	dash_dir = movement.normalized() if not movement.is_zero_approx() else aim
	dash_left = DASH_TIME
	invulnerable = maxf(invulnerable, 0.22)
	if dash_charges == 2:
		recharge = DASH_COOLDOWN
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
	hp -= 1
	event.emit(&"hurt", player, hp)
	return true

func _move(dt: float, movement: Vector2) -> void:
	invulnerable = maxf(0.0, invulnerable - dt)
	if dash_charges < 2:
		recharge -= dt
		if recharge <= 0.00001:
			recharge = DASH_COOLDOWN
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
	for center in bells:
		if player.distance_squared_to(center) < (Optics.BELL + 16.0) ** 2:
			player = center + center.direction_to(player) * (Optics.BELL + 16.0)
	player = player.limit_length(Optics.RIM - 16.0)

func _note() -> void:
	event.emit(&"note", ball, chime_index)
	chime_index = mini(chime_index + 1, 7)

func _bell(index: int) -> bool:
	if bell_wait[index] > 0.0:
		return false
	bell_wait[index] = 1.5
	bounces += 2
	advance_chain(2)
	encounter.pulse(bells[index], 135.0, 22.0, 0.95, false)
	event.emit(&"bell", bells[index], index)
	return true

func _sweep(start: Vector2, end: Vector2) -> void:
	var returning := state == State.RECALLING
	if returning:
		for i in bells.size():
			var point := start if start == end else Geometry2D.get_closest_point_to_segment(bells[i], start, end)
			if point.distance_to(bells[i]) <= Optics.BELL + Optics.BALL and _bell(i):
				_note()
	var power := damage() * (1.65 if returning else 1.0)
	for pos in encounter.sweep(start, end, Optics.BALL, power, returning):
		advance_chain(1)
		_note()
		event.emit(&"crit" if returning else &"hit", pos, roundi(power))

func _fly(dt: float) -> void:
	var remaining := minf(dt, 2.2 - flight_time) * speed
	flight_time += dt
	while remaining > 0.00001 and bounces > 0:
		# Static geometry only needs one cast per segment. Keeping its
		# contact avoids precision loss when launching flush with a bell.
		var before := ball
		if remaining < _to_contact:
			_to_contact -= remaining
			ball += heading * remaining
			_sweep(before, ball)
			break
		var hit := _contact
		ball = hit.point
		_sweep(before, ball)
		remaining -= _to_contact
		heading = hit.direction
		_contact = Optics.cast(ball, heading, bells)
		_to_contact = _contact.distance
		if hit.bell == -1:
			bounces -= 1
			advance_chain(1)
		elif not _bell(hit.bell):
			# A muted bell remains solid, but awards no chain or refill.
			bounces -= 1
		_note()
		event.emit(&"bounce", ball, bounces)
	if bounces <= 0 or flight_time >= 2.2 - 0.000001:
		state = State.ANCHORED
		anchor_time = 3.2
		event.emit(&"anchor", ball, 0)

func _home(dt: float) -> void:
	var start := ball
	if catch_left > 0.0:
		# Magnetic deceleration inside the last 64 px gives a full 240 ms
		# input window even though the approach travels at 1320 px/s.
		catch_left = maxf(0.0, catch_left - dt)
		ball = player + _catch_offset * pow(catch_left / CATCH_TIME, 0.65)
		_sweep(start, ball)
		if catch_left <= 0.000001:
			_finish_recall()
		return
	heading = ball.direction_to(player)
	ball = ball.move_toward(player, RECALL_SPEED * dt)
	_sweep(start, ball)
	if ball.distance_to(player) <= CATCH_RADIUS:
		_converge()

func tick(real_dt: float, movement: Vector2) -> void:
	age += real_dt
	if aiming:
		focus = maxf(0.0, focus - real_dt)
	else:
		focus = minf(MAX_FOCUS, focus + 0.75 * real_dt)
	var slow := aiming and focus > 0.000001
	var was_slow := chrono > 0.0
	chrono = move_toward(chrono, 1.0 if slow else 0.0, real_dt * (9.0 if slow else 12.0))
	if not was_slow and slow:
		event.emit(&"slow", player, 0)
	elif was_slow and chrono == 0.0:
		event.emit(&"resume", player, 0)
	var dt := real_dt * scale_factor
	clock += dt
	encounter.tick(dt)
	_move(dt, movement)
	solar_left = maxf(0.0, solar_left - dt)
	for i in bell_wait.size():
		bell_wait[i] = maxf(0.0, bell_wait[i] - dt)
	match state:
		State.ORBITING:
			if aiming:
				_align()
			else:
				ball = player + Vector2.from_angle(clock * 2.5) * ORBIT_RADIUS
			chain_linger = maxf(0.0, chain_linger - dt)
			if chain_linger == 0.0:
				chain_step = 0
		State.FLYING:
			_fly(dt)
		State.ANCHORED:
			anchor_time -= dt
			if anchor_time <= 0.000001:
				recall()
		State.RECALLING:
			_home(dt)

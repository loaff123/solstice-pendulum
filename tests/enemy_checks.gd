extends RefCounted
## Integration checks for the four regular enemies. The caller supplies a fresh
## practice scene with no campaign spawns. Actor clocks are advanced explicitly.
const Run := preload("res://scripts/game/pendulum_run.gd")
const Optics := preload("res://scripts/game/ricochet.gd")
const STEP := 1.0 / 120.0

func _actor(node, frames: int) -> void:
	for i in frames:
		node.advance(STEP)

func _step(run: Run, frames: int) -> void:
	for i in frames:
		run.tick(STEP, Vector2.ZERO)

func _cast(run: Run, heading: Vector2) -> void:
	run.aim_at(run.player + heading * 250.0)
	run.begin_aim()
	run.launch()

func _orbs(arena) -> Array:
	var active := []
	for orb in arena.get_tree().get_nodes_in_group(&"hostile_orbs"):
		if not orb.is_queued_for_deletion():
			active.append(orb)
	return active

func _motes(suite, arena) -> void:
	var run: Run = arena.run
	run.player = Vector2.ZERO
	var pack := []
	for y in [-8, 0, 8]:
		pack.append(arena.spawn_enemy("mote", Vector2(-234, y)))
	for i in 36:
		for insect in pack:
			insect.advance(STEP)
	suite._ok(pack[1].hp == 24 and pack[1].hit_radius == 15 and pack[1].speed == 138, "scarab tuning")
	suite._ok(pack[1].position.x > -220 and pack[0].position.distance_to(pack[2].position) > 25,
		"motes converge on separate lanes")
	for insect in pack:
		insect.free()
	var mote = arena.spawn_enemy("mote", Vector2(-104, 0))
	_actor(mote, 26)
	suite._ok(mote.mode == &"windup" and mote.position.x == -104, "mote telegraphs before leaping")
	_actor(mote, 11)
	suite._ok(mote.mode == &"lunge" and absf(mote.position.x + 64) < 0.1, "short fast hop")
	_actor(mote, 15)
	suite._ok(run.hp == 4, "mote leap hurts only once during damage grace")
	mote.take_pendulum_hit(24.0, false, Vector2.RIGHT)
	suite._ok(mote.dead and mote.is_queued_for_deletion(), "lethal contact removes scarab")
	run.hp = 5
	run.invulnerable = 0.0

func _lancers(suite, arena) -> void:
	var run: Run = arena.run
	for pillar in [false, true]:
		run.player = Vector2(115, 0)
		if pillar:
			run.pillars = PackedVector2Array([Vector2(225, 0)])
		var knight = arena.spawn_enemy("lancer", Vector2(-85, 0))
		suite._ok(knight.hp == 56 and knight.hit_radius == 18 and knight.speed == 95, "lancer tuning")
		_actor(knight, 40)
		run.player = Vector2(115, 170)
		_actor(knight, 61)
		suite._ok(knight.mode == &"windup" and knight.facing == Vector2.RIGHT and
			knight.position.x == -85, "lancer locks direction and stands through 101 ticks")
		_actor(knight, 1)
		suite._ok(knight.mode == &"lunge", "0.85s lance windup")
		_actor(knight, 12)
		suite._ok(absf(knight.position.x + 23.0) < 0.01 and knight.position.y == 0, "620px/s lance")
		for i in 120:
			knight.advance(STEP)
			if knight.stun > 0.0:
				break
		var wall := 174.0 if pillar else 442.0
		suite._ok(absf(knight.position.x - wall) < 0.01 and is_equal_approx(knight.stun, 1.2),
			"lance 1.2s stun on " + ("pillar" if pillar else "rim"))
		knight.take_pendulum_hit(20.0, false, Vector2.RIGHT)
		suite._ok(is_equal_approx(knight.hp, 29.0), "crashed lancer takes +35% damage")
		_actor(knight, 143)
		suite._ok(knight.stun > 0.0, "crash vulnerability lasts full duration")
		_actor(knight, 1)
		suite._ok(knight.stun == 0.0, "crash vulnerability ends on time")
		knight.free()
	run.pillars = PackedVector2Array()

func _mirror(suite, arena) -> void:
	var run: Run = arena.run
	run.player = Vector2.ZERO
	var guard = arena.spawn_enemy("golem", Vector2(180, 0))
	suite._ok(guard.hp == 115 and guard.speed == 68 and guard.hit_radius == 26 and
		guard.shield_active() and guard.facing == Vector2.LEFT, "Golem initially faces the Bellbearer")
	for degrees in [-68, -67, 67, 68]:
		var radial := Vector2.LEFT.rotated(deg_to_rad(degrees))
		var at: Vector2 = guard.position + radial * 120
		var hit := Optics.mirror_hit(at, -radial, [guard], INF)
		suite._ok(hit.is_empty() == (absi(degrees) > 67), "135 degree shield arc at %d" % degrees)
	run.aim_at(guard.position)
	run.begin_aim()
	var preview := run.preview()
	suite._ok(preview[1].is_equal_approx(Vector2(123,0)) and preview[2].is_equal_approx(Vector2(-446,0)),
		"Chrono path predicts mirror and next wall")
	run.launch()
	_step(run, 10)
	suite._ok(guard.hp == 115 and run.heading == Vector2.LEFT and run.bounces == 4 and run.chain == 2,
		"frontal throw grants a free ricochet +1 chain, no body damage")
	run.recall()
	_step(run, 54)
	# Flank with the outgoing throw, dash across the original bearing and
	# pull the return straight through the rear core. Never teleport the sun.
	run.player = Vector2(0, -90)
	_cast(run, Vector2.RIGHT)
	_step(run, 17)
	run.dash(Vector2.DOWN)
	_step(run, 20)
	suite._ok(guard.hp == 115 and run.ball.x > 350 and run.player.y > 80, "flank clears shield")
	run.recall()
	_step(run, 24)
	suite._ok(is_equal_approx(guard.hp, 115.0 - 24.0*1.65) and guard.stun > 0 and not guard.shield_active(),
		"rear return crit pierces body and breaks stance")
	_step(run, 60)
	guard.free()
	run.player = Vector2.ZERO
	guard = arena.spawn_enemy("golem", run.bells[0] + Vector2(96,0))
	_cast(run, run.player.direction_to(run.bells[0]))
	_step(run, 24)
	suite._ok(guard.hp == 93 and is_equal_approx(guard.stun, 0.95) and not guard.shield_active(),
		"actual Sanctuary Bell pulse opens the Golem shield")
	_actor(guard, 114)
	suite._ok(guard.shield_active(), "Golem shield returns after bell stun")
	var old: Vector2 = guard.facing
	run.player = guard.position + old.orthogonal() * 120.0
	guard.advance(STEP)
	var delta_angle := absf(old.angle_to(guard.facing))
	suite._ok(delta_angle > 0 and delta_angle < 0.04, "Golem turns smoothly")
	guard.free()
	run.recall()
	_step(run, 90)

func _cantor(suite, arena) -> void:
	var run: Run = arena.run
	run.player = Vector2.ZERO
	var singer = arena.spawn_enemy("cantor", Vector2(270, 0))
	suite._ok(singer.hp == 68 and singer.speed == 88 and singer.hit_radius == 20, "Cantor tuning")
	_actor(singer, 89)
	suite._ok(singer.mode == &"windup" and _orbs(arena).is_empty(), "no early Crescent")
	_actor(singer, 1)
	var spread := _orbs(arena)
	suite._ok(spread.size() == 3, "Cantor emits three Crescents after 0.75s")
	if spread.size() == 3:
		var middle = spread[1]
		suite._ok(middle.direction == Vector2.LEFT and spread[0].direction.y * spread[2].direction.y < 0,
			"one aimed shot flanked by two distinct directions")
		var before: Vector2 = middle.position
		_actor(middle, 12)
		suite._ok(absf(before.distance_to(middle.position) - 22.5) < 0.01, "Crescent speed 225 px/s")
	for orb in spread:
		orb.free()
	run.player = Vector2(120, 0)
	_actor(singer, 12)
	suite._ok(singer.position.x > 278.0, "Cantor retreats from point blank range")
	run.player = Vector2(-130, 0)
	_actor(singer, 24)
	suite._ok(singer.position.x < 262.0, "Cantor closes when beyond preferred range")
	singer.free()
	run.player = Vector2.ZERO
	_cast(run, Vector2.RIGHT)
	_step(run, 30)
	var blade = arena.shoot(Vector2(185, 0), Vector2.UP)
	run.recall()
	_step(run, 19)
	suite._ok(blade.dead and blade.is_queued_for_deletion(), "Snap Recall erases real Crescent")
	_step(run, 6)
	var inner = arena.shoot(Vector2(0, 130), Vector2.LEFT)
	var outer = arena.shoot(Vector2(0, 190), Vector2.LEFT)
	suite._ok(run.try_catch() and inner.dead and not outer.dead, "Solar Chime clears only nearby Crescents")
	outer.advance(0.01)
	outer.free()
	var hp := run.hp
	var threat = arena.shoot(Vector2(50,0), Vector2.LEFT)
	_actor(threat, 15)
	suite._ok(threat.dead and run.hp == hp - 1, "Crescent contact hurts once and shatters")

func check(suite, arena) -> void:
	_motes(suite, arena)
	_lancers(suite, arena)
	_mirror(suite, arena)
	_cantor(suite, arena)
	print("Enemy AI · pack / hop · lance lock / crashes · Aegis / flank · Cantor / Crescents")


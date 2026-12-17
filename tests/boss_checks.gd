extends RefCounted
## Drive the actual boss and its spawned projectiles in an isolated arena.
const Optics := preload("res://scripts/game/ricochet.gd")

func check(suite, arena) -> void:
	arena.run.player = Vector2(245, 0)
	var boss = arena.spawn_boss()
	suite._ok(boss.hp == 680.0 and boss.hit_radius == 54.0 and boss.position == Vector2.ZERO,
		"Horologist starts on the central axle")
	_mirrors(suite, arena, boss)
	_first_phase(suite, arena, boss)
	_armor(suite, boss)
	_fracture(suite, arena, boss)
	print("Horologist · twin optics · sweeping hands · volley · independent breaks · fracture · pulse")

func _mirrors(suite, arena, boss) -> void:
	var mirrors: Array = arena.run.encounter.mirrors()
	suite._ok(mirrors.has(boss), "Horologist registered for live mirror casts")
	for degrees in [0, 37, 38, 90, 142, 143, 180, 217, 218, 270, 322, 323]:
		var ray: Vector2 = boss.facing.rotated(deg_to_rad(degrees))
		var hit := Optics.cast(ray * 225, -ray, [], [], mirrors)
		var preview := Optics.preview(ray * 225, -ray, [], [], mirrors)
		var blocks: bool = degrees in [0, 37, 143, 180, 217, 323]
		var expected: Vector2 = ray * (boss.shield_radius + Optics.BALL) if blocks else -ray * (Optics.RIM - Optics.BALL)
		suite._ok((hit.shield == boss) == blocks and preview[1].distance_to(expected) < 0.01,
			"Two distinct 75-degree arcs and open corridors at %d degrees" % degrees)
	# Reproduce both central reflections, then launch through the opening.
	var run = arena.run
	for i in 3:
		var direction: Vector2 = boss.facing.rotated(i * PI / 2.0)
		run.player = direction * 209.0
		run.reset_weapons()
		run.aim_at(Vector2.ZERO)
		run.begin_aim()
		var path: PackedVector2Array = run.preview()
		var before: float = boss.hp
		run.launch()
		for frame in 16:
			run.tick(1.0 / 120.0, Vector2.ZERO)
		if i == 1:
			suite._ok(is_equal_approx(boss.hp, before - 24.0) and run.heading.dot(direction) < -0.999,
				"Open corridor admits the outbound sun to the core")
		else:
			suite._ok(is_equal_approx(boss.hp, before) and run.heading.dot(direction) > 0.999
				and run.chain == 2 and run.bounces == 4 and absf(path[1].length() - 113) < 0.01,
				"Live mirror grants the predicted free bounce without damage")
	run.player = Vector2(245, 0)
	run.reset_weapons()

func _first_phase(suite, arena, boss) -> void:
	var run = arena.run
	var facing: Vector2 = boss.facing
	var hp: int = run.hp
	boss.advance(0.949)
	suite._ok(run.hp == hp and boss.state == &"windup" and boss.facing != facing,
		"Rotating shields and safe 950 ms warning")
	boss.advance(0.001)
	suite._ok(boss.state == &"sweep" and is_zero_approx(boss.state_time), "Sweep begins on time")
	run.dash(Vector2.DOWN)
	boss.advance(0.01)
	suite._ok(run.hp == hp, "Dash i-frames cross the active minute hand")
	run.dash_left = 0.0
	run.invulnerable = 0.0
	boss.advance(0.01)
	suite._ok(run.hp == hp - 1 and boss.beam_angle > 0, "Rotating hand hits an unprotected player")
	boss.advance(2.179)
	suite._ok(boss.state == &"sweep", "Phase one hand active through 2.199 s")
	boss.advance(0.001)
	suite._ok(boss.state == &"rest", "Phase one hand retracts at 2.2 s")
	boss.advance(0.73)
	suite._ok(boss.state == &"volley", "Radial attack has a separate tell")
	boss.advance(0.77)
	var lanes := {}
	var count := 0
	for orb in arena.get_tree().get_nodes_in_group(&"hostile_orbs"):
		if not arena.is_ancestor_of(orb) or orb.is_queued_for_deletion():
			continue
		count += 1
		var bearing: float = orb.direction.angle() - boss.beam_angle
		lanes[posmod(roundi(bearing * 8.0 / TAU), 8)] = true
		suite._ok(orb.speed == 225.0 and orb.direction.dot(orb.position.normalized()) > 0.999,
			"Live crescent travels radially at 225 px/s")
	suite._ok(count == 8 and lanes.size() == 8, "Exactly one crescent per 45-degree sector")

func _armor(suite, boss) -> void:
	boss.ring_bell(0)
	boss.ring_bell(0)
	boss.ring_bell(0)
	suite._ok(boss.shield_active() and boss.crack_count() == 1, "Repeat bell does not advance armor break")
	boss.ring_bell(1)
	boss.take_pendulum_hit(6.0, true, Vector2.RIGHT)
	suite._ok(boss.shield_active() and boss.crack_count() == 2, "Bell and recall progress do not stack")
	boss.ring_bell(2)
	suite._ok(not boss.shield_active() and boss.crack_count() == 3 and boss.exposed == 4.0,
		"Three distinct bells retract both shields")
	var axis: Vector2 = boss.facing
	var cast := Optics.cast(axis * 200, -axis, [], [], [boss])
	suite._ok(cast.shield == null, "Exposed mirror absent even from a cached mirror list")
	var initial: float = boss.hp
	boss.take_pendulum_hit(24.0, false, Vector2.UP)
	boss.take_pulse(20, 0.95, Vector2(0, 350))
	boss.scorch(6.0)
	suite._ok(is_equal_approx(initial - boss.hp, 75) and boss.position == Vector2.ZERO,
		"Exposed core takes 150% from launch, area pulse and tether, remains anchored")
	boss.advance(3.999)
	suite._ok(not boss.shield_active(), "4 second damage bonus stays available to the last millisecond")
	boss.advance(0.001)
	suite._ok(boss.shield_active() and boss.crack_count() == 0, "Both crack counters reset on recovery")
	initial = boss.hp
	for i in 3:
		boss.take_pendulum_hit(8.0, true, Vector2.LEFT)
		suite._ok(boss.shield_active() == (i < 2) and boss.crack_count() == i + 1,
			"Recall-only armor break, strike %d" % (i + 1))
	boss.take_pendulum_hit(8.0, true, Vector2.LEFT)
	suite._ok(is_equal_approx(initial - boss.hp, 36.0), "Damage bonus applies after the third backstab")
	boss.advance(4.0)
	suite._ok(boss.shield_active() and boss.crack_count() == 0, "Exposed hits cannot pre-charge next break")

func _fracture(suite, arena, boss) -> void:
	var run = arena.run
	boss.take_pendulum_hit(boss.hp - 375.0, false, Vector2.UP)
	suite._ok(boss.phase == 1, "One hit point above 55% retains phase one")
	boss.take_pendulum_hit(1.0, false, Vector2.UP)
	suite._ok(boss.phase == 2 and boss.state == &"fracture", "55% interrupts the current pattern")
	boss.advance(0.2)
	boss.advance(0.72)
	suite._ok(boss.state == &"sweep", "Twin hand windup is faster after the fracture")
	var hp: int = run.hp
	var from_center := Vector2.from_angle(boss.beam_angle) * 285
	for location in [from_center, -from_center]:
		run.player = location
		run.invulnerable = 0.0
		boss.advance(0.01)
	suite._ok(run.hp == hp - 2, "Both halves of cross-dial sweep deal damage")
	boss.advance(1.73 + 0.41)
	suite._ok(boss.state == &"charge", "Orbital pulse follows twin sweep")
	run.invulnerable = 0.0
	hp = run.hp
	boss.advance(0.78 + 0.33)
	suite._ok(run.hp == hp and boss.state == &"pulse", "Pulse leaves untouched outer lanes safe")
	boss.advance(0.33)
	suite._ok(run.hp == hp - 1, "Outgoing pulse hits once when its front reaches the player")
	boss.advance(7.47)
	suite._ok(is_equal_approx(boss._adds_left, 0.01), "Reinforcement clock spans attacks")
	boss.advance(0.01)
	suite._ok(is_equal_approx(boss._adds_left, 12.0), "Reinforcements recur every 12 seconds")

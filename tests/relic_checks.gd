extends RefCounted
## All cases use real swept contacts and the live enemy/orb groups. During
## isolated measurements the actor clocks stay still unless explicitly stepped.
const Run := preload("res://scripts/game/pendulum_run.gd")
const STEP := 1.0 / 120.0

var suite
var arena

func _fresh(id: String) -> Run:
	var run := Run.new(arena.get_tree())
	arena.run = run
	run.player = Vector2.ZERO
	run.reset_weapons()
	suite._ok(run.acquire(id) and not run.acquire(id), id + " can be acquired exactly once")
	return run

func _tick(run: Run, count: int) -> void:
	for i in count:
		run.tick(STEP, Vector2.ZERO)

func _throw(run: Run, bearing := Vector2.RIGHT) -> void:
	run.aim_at(run.player + bearing * 400.0)
	run.begin_aim()
	run.launch()

func _catch(run: Run) -> bool:
	run.recall()
	for i in 96:
		if run.catch_left > 0.0:
			return run.try_catch()
		run.tick(STEP, Vector2.ZERO)
	return false

func _target(point: Vector2, level := 1.0):
	return arena.spawn_enemy("cantor", point, level)

func _prism() -> void:
	var run := _fresh("prism_splitter")
	_throw(run)
	_tick(run, 47)
	suite._ok(run.echoes.is_empty(), "Prism waits for first contact")
	_tick(run, 1)
	suite._ok(run.echoes.size() == 1, "first wall bounce splits")
	if run.echoes.is_empty():
		return
	var echo := run.echoes[0]
	suite._ok(echo.echo and echo.bounces == 2 and echo.ball.is_equal_approx(Vector2(446,0)) and
		is_equal_approx(rad_to_deg(run.heading.angle_to(echo.heading)), 22.0), "echo launch point, 22 degrees and two bounces")
	var target = _target(echo.ball + echo.heading * 180.0)
	_tick(run, 22)
	suite._ok(is_equal_approx(target.hp, 68.0 - 24.0*1.24*0.55), "isolated echo inflicts 55% at chain two")
	target.free()
	_tick(run, 88)
	suite._ok(run.bounces == 2 and run.echoes.size() == 1 and run.echoes[0] == echo and
		echo.bounces == 1, "second wall hit does not re-split either weapon")
	_tick(run, 110)
	suite._ok(run.echoes.is_empty() and echo.bounces == 0, "echo expires at its own second bounce")
	run.reset_weapons()
	_throw(run, Vector2.UP)
	_tick(run, 23)
	suite._ok(run.chain == 3 and run.echoes.size() == 1, "bell can trigger first split on new throw")

func _tether() -> void:
	var run := _fresh("quicksilver_tether")
	_throw(run)
	_tick(run, 28)
	var foe = _target(Vector2(110,12))
	_tick(run, 12)
	suite._ok(is_equal_approx(foe.hp, 66.2) and foe.slow > 0, "flying tether deals 18 DPS")
	foe.cooldown = 1.0
	var p: Vector2 = foe.position
	for i in 12:
		foe.advance(STEP)
	suite._ok(absf(p.distance_to(foe.position) - 8.8*0.75) < 0.01, "tether slows actual movement by 25%")
	for i in 3:
		foe.advance(STEP)
	p = foe.position
	for i in 12:
		foe.advance(STEP)
	suite._ok(absf(p.distance_to(foe.position) - 8.8) < 0.01, "speed recovers after leaving tether")
	foe.free()
	_tick(run, 224)
	suite._ok(run.state == Run.State.ANCHORED, "tether reaches natural anchor")
	var near = _target(Vector2(130,15))
	var far = _target(Vector2(130,30))
	_tick(run, 120)
	suite._ok(is_equal_approx(near.hp, 50.0) and far.hp == 68, "anchored tether burns only crossing enemies")
	run.recall()
	_tick(run, 1)
	suite._ok(is_equal_approx(near.hp, 50.0), "tether stops burning on recall")
	near.free()
	far.free()

func _chime() -> void:
	var run := _fresh("resonant_chime")
	run.hp = 2
	var near = _target(Vector2(0,-215))
	var far = _target(Vector2(0,-250))
	var orb = arena.shoot(Vector2(0,227), Vector2.UP)
	_throw(run)
	_tick(run, 12)
	suite._ok(_catch(run) and run.hp == 2 and run.perfects == 1, "no healing on first resonant catch")
	suite._ok(is_equal_approx(run.solar_radius,224.75) and near.hp == 30 and far.hp == 68 and
		orb.dead, "45% wider pulse, +18 damage and projectile erasure")
	near.free()
	far.free()
	_throw(run)
	_tick(run, 12)
	suite._ok(_catch(run) and run.hp == 3 and run.perfects == 2, "second resonant catch heals one heart")

func _gravity() -> void:
	var run := _fresh("gravity_recall")
	var near = _target(Vector2(137,80))
	var far = _target(Vector2(100,166))
	_throw(run)
	_tick(run, 42)
	suite._ok(near.position == Vector2(137,80), "outbound motion has no gravity well")
	run.recall()
	_tick(run, 1)
	suite._ok(near.position.y < 80 and near.position.x == 137 and far.position.y == 166,
		"gravity pulls perpendicularly within 165 px")
	_tick(run, 24)
	suite._ok(is_equal_approx(near.hp, 68.0 - 24.0*1.65) and far.hp == 68 and far.position.y == 166,
		"vortex draws off-axis target into actual return crit")
	near.free()
	far.free()

func _shard() -> void:
	var run := _fresh("chrono_shard")
	suite._ok(is_equal_approx(run.max_focus, 2.7) and run.focus == run.max_focus, "shard adds 50% focus")
	run.begin_aim()
	_tick(run, 323)
	suite._ok(run.focus > 0.0 and is_equal_approx(run.scale_factor,0.22), "extended focus still active at tick 323")
	_tick(run, 12)
	suite._ok(run.focus == 0 and run.scale_factor == 1.0, "extended focus eventually exhausts")
	run.launch()
	_tick(run, 60)
	suite._ok(is_equal_approx(run.focus, 0.6), "shard recharges at 1.20 per second")
	run.reset_weapons()
	var a = _target(Vector2(100,0))
	var b = _target(Vector2(215,0))
	var c = _target(Vector2(330,0))
	_throw(run)
	_tick(run, 36)
	suite._ok(a.hp == 44 and is_equal_approx(b.hp, 68 - 24*1.24), "shard does not buff chains one or two")
	suite._ok(is_equal_approx(c.hp, 68 - 24*1.48*1.35) and run.chain == 4, "third real hit gains +35%")
	for foe in [a,b,c]:
		foe.free()

func _twins() -> void:
	var run := _fresh("twin_pendulum")
	_tick(run, 1)
	suite._ok(run.suns.size() == 2 and is_equal_approx(run.ball.distance_to(run.suns[1].ball),68),
		"second sun orbits in opposition")
	var a = _target(Vector2(200,0), 2.0)
	var b = _target(Vector2(-200,0), 2.0)
	_throw(run)
	suite._ok(run.state == Run.State.FLYING and run.suns[1].state == Run.State.ORBITING and run.next_sun == 1,
		"first throw leaves second ready")
	_throw(run, Vector2.LEFT)
	_tick(run, 24)
	run.begin_aim()
	suite._ok(not run.aiming and run.ball.x > 250 and run.suns[1].ball.x < -250, "independent throws, no third sun")
	suite._ok(is_equal_approx(a.hp,136-24*0.72) and is_equal_approx(b.hp,136-24*1.24*0.72),
		"each twin deals 72% with a shared chain")
	run.recall()
	suite._ok(run.state == Run.State.RECALLING and run.suns[1].state == Run.State.RECALLING,
		"one recall calls both suns")
	_tick(run, 18)
	suite._ok(a.hp < 80 and b.hp < 80 and run.chain == 5, "both return paths independently pierce")
	suite._ok(run.try_catch() and run.perfects == 1 and run.state == Run.State.ORBITING and
		run.suns[1].state == Run.State.ORBITING, "one synchronized catch collects both")
	a.free()
	b.free()

func _mines() -> void:
	var run := _fresh("vesper_mines")
	_throw(run)
	_tick(run, 48)
	suite._ok(run.mines.size() == 1 and run.mines[0].is_equal_approx(Vector2(446,0)), "mine planted on wall")
	var near = _target(Vector2(395,54))
	var far = _target(Vector2(280,0))
	run.recall()
	suite._ok(run.mines.is_empty() and near.hp == 40 and far.hp == 68, "recall detonates 28-damage mine once")
	near.free()
	far.free()
	run.reset_weapons()
	_throw(run, Vector2.UP)
	_tick(run, 23)
	suite._ok(run.mines.size() == 1 and run.mines[0].is_equal_approx(Vector2(0,-236)), "mine planted on bell")
	run.reset_weapons()
	run.pillars = PackedVector2Array([Vector2(215,0)])
	_throw(run)
	_tick(run, 15)
	suite._ok(run.bounces == 3 and run.mines.is_empty(), "pillar reflection does not plant a mine")
	run.pillars.clear()
	# Two high-speed grazing throws produce twelve rim contacts in one volley.
	run.player = Vector2(440,0)
	run.reset_weapons()
	run.acquire("twin_pendulum")
	run.acquire("overclocked_spring")
	_throw(run, Vector2.DOWN)
	_throw(run, Vector2.UP)
	_tick(run, 80)
	suite._ok(run.mines.size() == 6 and run.bounces == 0 and run.suns[1].bounces == 0,
		"Vesper capacity capped at six across both weapons")
	run.recall()
	suite._ok(run.mines.is_empty(), "joint recall drains mine inventory")

func _aegis() -> void:
	var run := _fresh("stained_aegis")
	var target = _target(Vector2(0,130))
	var shot = arena.shoot(Vector2(50,0), Vector2.LEFT)
	for i in 15:
		shot.advance(STEP)
	suite._ok(shot.dead and not run.aegis and run.aegis_wait == 14.0 and run.hp == 5,
		"stained barrier absorbs a real Crescent")
	suite._ok(target.hp == 48 and run.perfects == 0, "absorption grants free solar pulse without perfect-credit")
	target.free()
	_tick(run, 120)
	suite._ok(run.hurt() and run.hp == 4, "unshielded damage during recharge")
	_tick(run, 1559)
	suite._ok(not run.aegis, "no premature recharge")
	_tick(run, 1)
	suite._ok(run.aegis and run.aegis_wait == 0.0 and not run.hurt() and run.hp == 4, "barrier usable at 14s")

func _spring() -> void:
	var run := _fresh("overclocked_spring")
	run.dash(Vector2.DOWN)
	_tick(run, 98)
	suite._ok(run.dash_charges == 1 and is_equal_approx(run.dash_cooldown, 0.825), "spring dash cooldown −25%")
	_tick(run, 1)
	suite._ok(run.dash_charges == 2, "dash recharges at 0.825s")
	run.player = Vector2.ZERO
	_throw(run)
	_tick(run, 12)
	suite._ok(is_equal_approx(run.speed,1323) and run.bounces == 6 and absf(run.ball.x-188.3)<0.01,
		"spring +35% speed and two extra bounces")
	suite._ok(_catch(run), "charged spring setup")
	_throw(run)
	suite._ok(run.charged and is_equal_approx(run.speed,980*1.35*1.35) and run.bounces == 7,
		"spring stacks with Solar Charge")

func _ensemble(run: Run) -> void:
	# Use the scene's original run with all event, campaign and art bindings.
	arena.run = run
	run.player = Vector2.ZERO
	for id in Run.RELICS:
		suite._ok(run.acquire(id), "ensemble acquires " + id)
	suite._ok(run.relics.size() == 9 and not run.acquire("unknown"), "complete unique relic inventory")
	_throw(run)
	_throw(run, Vector2.LEFT)
	for i in 72:
		arena.advance(STEP, Vector2.ZERO)
		if run.echoes.size() == 2:
			break
	var art = arena.weapons
	suite._ok(run.echoes.size() == 2 and run.mines.size() == 2 and art.orbs.size() == 2 and
		art.lines.size() == 2 and art.echo_sprites.size() == 2 and art.sigils.size() == 2,
		"simultaneous twin, echo, mine and tether rendering")
	if not run.echoes.is_empty():
		suite._ok(is_equal_approx(run.damage(run.echoes[0]),24*1.48*1.35*0.72*0.55),
			"chain three, shard, twins and echo multipliers compose")
	var mined = _target(Vector2(395,54))
	var resonant = _target(Vector2(0,-205))
	run.hurt()
	suite._ok(mined.hp == 40 and resonant.hp == 30 and run.mines.is_empty() and not run.aegis,
		"free resonant pulse also detonates distant mines")
	arena.campaign._clear()
	art.sync()
	suite._ok(run.aegis and run.aegis_wait == 0 and run.relics.size() == 9 and run.suns.size() == 2 and
		run.echoes.is_empty() and art.echo_sprites.size() == 2 and art.sigils.size() == 2 and
		not art.echo_sprites[0].visible and not art.sigils[0].visible,
		"wave clear restores Aegis and retires transient weapons")
	arena.campaign.advance(1.25,1.25)
	suite._ok(arena.campaign.mode == "draft" and arena.campaign.choices.size() == 3 and
		not arena.campaign.choices.any(func(id): return id in run.relics), "exhausted draft has no duplicate relic")

func check(harness, scene) -> void:
	suite = harness
	arena = scene
	var original: Run = arena.run
	_prism()
	_tether()
	_chime()
	_gravity()
	_shard()
	_twins()
	_mines()
	_aegis()
	_spring()
	_ensemble(original)
	print("Relics · 9 individual powers · shared chains · joint recall · all-nine scene and wave clear")


extends RefCounted
## A fixed-step player that only steers, aims, launches, recalls, catches,
## dashes and drafts. All damage and progression come from the live scene.
const Run := preload("res://scripts/game/pendulum_run.gd")
const STEP := 1.0 / 120.0
const PRIORITIES := ["resonant_chime","stained_aegis","quicksilver_tether",
	"chrono_shard","gravity_recall","prism_splitter","overclocked_spring",
	"vesper_mines","twin_pendulum"]
var shots := 0
var dashes := 0
var last_wave := 0

func _nearest(arena):
	var best = null
	var nearest := INF
	for foe in arena.get_tree().get_nodes_in_group(&"foes"):
		if foe.is_queued_for_deletion() or foe.dead:
			continue
		var d: float = arena.run.player.distance_squared_to(foe.position)
		if d < nearest:
			nearest = d
			best = foe
	return best

func _inputs(arena) -> Vector2:
	var run: Run = arena.run
	var foe = _nearest(arena)
	if foe == null or arena._hitstop > 0:
		return Vector2.ZERO
	var distance := run.player.distance_to(foe.position)
	var target: Vector2 = foe.position
	var direction := run.player.direction_to(target)
	var steering := direction.orthogonal()
	if distance > 170:
		steering += direction * 1.6
	if distance < 88:
		steering -= direction * 1.35
	if run.player.length() > 310:
		steering -= run.player.normalized() * 1.3
	if run.catch_left > 0:
		run.try_catch()
	elif run.state == Run.State.ORBITING:
		# Skim just outside an active mirror and move across its bearing.
		if foe.kind == "golem" and foe.shield_active() and distance > 74:
			target += steering.normalized() * -84.0
		run.aim_at(target)
		run.begin_aim()
		run.launch()
		shots += 1
	elif run.state == Run.State.FLYING and run.suns[0].flight_time > 0.32:
		run.recall()
	var opening_dodge := dashes == 0 and shots >= 2
	if (opening_dodge or distance < 79) and run.invulnerable <= 0.0 and run.dash_charges > 0:
		run.dash(steering)
		dashes += 1
	return steering.normalized()

func play(suite, host = null) -> bool:
	var arena = host
	if host == null:
		arena = load("res://scenes/game/arena.tscn").instantiate()
		arena.automated = true
		suite.root.add_child(arena)
	var campaign = arena.campaign
	var run: Run = arena.run
	var won := false
	for frame in 180 * 120:
		if frame % 120 == 0:
			await suite.process_frame
		if campaign.wave != last_wave:
			last_wave = campaign.wave
			print("  Wave %d at %.2fs · %d HP · %d points · %s" % [last_wave,run.age,run.hp,run.score,run.relics])
		if campaign.mode == "draft":
			for id in PRIORITIES:
				if id in campaign.choices:
					var key := InputEventKey.new()
					key.keycode = KEY_1 + campaign.choices.find(id)
					key.pressed = true
					arena.automated = false
					arena._unhandled_input(key)
					arena.automated = true
					break
		if campaign.mode in ["victory","defeat"]:
			won = campaign.mode == "victory"
			break
		var move := Vector2.ZERO
		if campaign.mode == "combat":
			move = _inputs(arena)
		arena.advance(STEP, move)
	print("  %s at %.2fs · %d throws · %d catches · %d dashes · %d points" %
		[campaign.mode,run.age,shots,run.perfects,dashes,run.score])
	suite._ok(arena.hud.learned.size() == 4, "Wave 1 tutorials completed in play")
	suite._ok(shots > 10 and run.perfects > 3 and run.peak_chain >= 3, "live combat chains and catches")
	if host == null:
		arena.free()
	return won

extends Node2D
## Wave director. The warning, materialization and next pack share one queue.
const Run := preload("res://scripts/game/pendulum_run.gd")
const WARN := 0.65
const PACKS := [
	[["mote","mote","mote","lancer"], ["mote","mote","mote","mote","lancer"]],
	[["golem","mote","mote","mote","lancer"], ["golem","lancer","mote","mote","mote"]],
	[["cantor","golem","mote","mote","mote"], ["lancer","cantor","mote","mote","mote","golem"]],
	[["lancer","golem","cantor","mote","mote","mote","mote"], ["cantor","golem","lancer","lancer","mote","mote","mote"]]
]
var arena
var run: Run
var wave := 1
var cleared := 0
var mode := "practice"
var track := false
var boss
var boss_wave := false
var elapsed := 0.0
var combat_time := 0.0
var packs := []
var incoming: Array[Dictionary] = []
var choices: Array[String] = []
var hand_angle := 0.0
var sweeping := false
var level := 1.0
var _pack_index := 0
var _rng := RandomNumberGenerator.new()
var _boss_fallen := false
var _cascade := 0

func setup(host, practice: bool) -> void:
	arena = host
	run = host.run
	_rng.seed = 7781
	if not host.automated:
		_rng.randomize()
	if not practice:
		start_wave(6 if GameState.start_endless else 1)

func _mode(id: String) -> void:
	mode = id
	elapsed = 0.0
	if id in ["victory","defeat"]:
		arena.finish_run(id == "victory")
	elif id == "combat":
		arena.panel.close()
	queue_redraw()
	arena.hud.queue_redraw()

func _layout(pattern: int) -> void:
	run.pillars.clear()
	run.bells.clear()
	var count := 4 if pattern in [3,4] else 3
	for i in count:
		var angle := -PI/2 + i * TAU/count
		run.bells.append(Vector2.from_angle(angle) * (321.0 if boss_wave else 279.0))
	run.bell_wait.resize(count)
	run.bell_wait.fill(0.0)
	match pattern:
		2: run.pillars = PackedVector2Array([Vector2(-169,-98),Vector2(169,-98)])
		3: run.pillars = PackedVector2Array([Vector2(-153,78),Vector2(153,78),Vector2(0,-134)])
		4: run.pillars = PackedVector2Array([Vector2(-156,-95),Vector2(156,95)])
	arena.rebuild_props()

func clear_actors() -> void:
	for group in [&"foes", &"hostile_orbs", &"essence"]:
		for actor in get_tree().get_nodes_in_group(group):
			if actor.get_parent() == arena:
				actor.hide()
				actor.queue_free()
	incoming.clear()
	packs.clear()
	boss = null
	run.core_blocked = false

func start_wave(number: int) -> void:
	clear_actors()
	_mode("combat")
	choices.clear()
	wave = number
	track = wave > 5
	boss_wave = wave % 5 == 0
	_boss_fallen = false
	_pack_index = 0
	_cascade = 0
	level = 1.0 + maxf(0, wave - 5) * 0.095
	var pattern := (2 + (wave - 6) % 3) if track and not boss_wave else wave
	sweeping = pattern == 4
	hand_angle = -PI * 0.22
	combat_time = 0.0
	_layout(pattern)
	run.player = Vector2(0, 191 if boss_wave else 62)
	run.invulnerable = 0.85
	run.reset_weapons()
	run.dash_charges = 2
	run.focus = run.max_focus
	arena.reset_camera()
	arena.effects.pulse(run.player, 112.0, Color("ffe07d"), 0.52)
	if boss_wave:
		_warn("boss", Vector2.ZERO)
	else:
		packs = _endless_packs() if track else PACKS[pattern-1].duplicate(true)
		_next_pack()

func _endless_packs() -> Array:
	# Continue the roster count from Wave 4's fourteen. Add packs instead
	# of stacking more telegraphs in the same sector of the arena.
	var budget := wave + 9
	var groups := ceili(budget / 7.0)
	var result := []
	for index in groups:
		var count := floori(float(budget) / groups) + int(index < budget % groups)
		var pack := ["mote", "mote", "mote"]
		for j in count - 3:
			pack.append(["lancer","golem","cantor","mote"][(index + j + wave) % 4])
		result.append(pack)
	return result

func _warn(kind: String, at: Vector2) -> void:
	incoming.append({"kind":kind, "at":at, "time":WARN})

func _next_pack() -> void:
	var types: Array = packs.pop_front()
	var start_angle := _pack_index * 2.33 + 0.41 * wave
	var pack_size := types.count("mote")
	var unit := 0
	var ranged := 0
	for kind in types:
		var angle := start_angle
		if kind == "mote":
			angle += (unit - (pack_size-1)*0.5) * 0.245
			unit += 1
		else:
			angle += PI + (ranged - (types.size()-pack_size-1)*0.5) * 0.89
			ranged += 1
		_warn(kind, Vector2.from_angle(angle) * 391.0)
	_pack_index += 1

func reinforcements() -> void:
	var slots := 4 - _living(false) - incoming.size()
	for i in mini(3, maxi(0, slots)):
		var angle := combat_time + TAU * i / 3
		_warn("lancer" if i == 2 else "mote", Vector2.from_angle(angle) * 393)

func _spawn(dt: float) -> void:
	for i in range(incoming.size()-1,-1,-1):
		var mark := incoming[i]
		mark.time -= dt
		if mark.time > 0.000001:
			continue
		var at: Vector2 = mark.at
		if run.player.distance_to(at) < (104.0 if mark.kind == "boss" else 75.0):
			# Give the player a new full warning if they stand on a sigil.
			mark.time = WARN
			if mark.kind != "boss":
				mark.at = at.rotated(1.29)
			continue
		incoming.remove_at(i)
		if mark.kind == "boss":
			boss = arena.spawn_boss(level)
		else:
			arena.spawn_enemy(mark.kind, at, level * (1.12 if wave == 4 else 1.0))
		arena.effects.burst(at, 10, Color("f25c66"), 61)

func _living(include_boss := true) -> int:
	var n := 0
	for foe in get_tree().get_nodes_in_group(&"foes"):
		if foe.get_parent() == arena and not foe.is_queued_for_deletion() and not foe.dead:
			if include_boss or foe.kind != "boss":
				n += 1
	return n

func remaining() -> int:
	var total := _living() + incoming.size()
	for pack in packs:
		total += pack.size()
	return total

func _advance_hand(dt: float) -> void:
	hand_angle += dt * 0.64
	if combat_time < 1.5:
		return
	var dir := Vector2.from_angle(hand_angle)
	var nearest := Geometry2D.get_closest_point_to_segment(run.player,dir*38,dir*460)
	if run.player.distance_to(nearest) < 21.0:
		run.hurt()

func _offer() -> void:
	choices.clear()
	var pool := Run.RELICS.duplicate()
	for id in run.relics:
		pool.erase(id)
	while choices.size() < 3 and not pool.is_empty():
		choices.append(pool.pop_at(_rng.randi_range(0,pool.size()-1)))
	for id in ["heart", "tempo", "repair"]:
		if choices.size() < 3:
			choices.append(id)
	_mode("draft")

func choose(index: int) -> bool:
	if mode != "draft" or index < 0 or index >= choices.size():
		return false
	if not run.acquire(choices[index]):
		return false
	AudioManager.play_sfx("relic_pick")
	start_wave(wave + 1)
	return true

func finish_boss() -> void:
	_boss_fallen = true

func _clear() -> void:
	cleared += 1
	clear_actors()
	_mode("clear")
	run.reset_weapons()
	run.score += wave * 300
	if "stained_aegis" in run.relics:
		run.aegis = true
		run.aegis_wait = 0
	arena.effects.pulse(Vector2.ZERO, 485, Color("ffe07d"), 1.1)
	if boss_wave:
		arena.fracture = 0.0
		AudioManager.play_sfx("victory")
	else:
		AudioManager.play_sfx("chime_5")

func advance(real_dt: float, dt: float) -> void:
	elapsed += real_dt
	if mode == "clear":
		if boss_wave and _cascade < 10 and elapsed >= _cascade * 0.12:
			var p := Vector2.from_angle(_cascade * 2.4) * (_cascade * 13.0)
			arena.effects.burst(p, 26, VfxManager.GOLD if _cascade%2 == 0 else VfxManager.TEAL, 191)
			AudioManager.play_sfx("chime_%d" % mini(7, _cascade), -7)
			_cascade += 1
		if elapsed >= (2.35 if boss_wave else 1.2):
			if wave == 5:
				_mode("victory")
			else:
				_offer()
		return
	if mode != "combat":
		return
	combat_time += dt
	_spawn(dt)
	if sweeping:
		_advance_hand(dt)
	if _boss_fallen:
		_clear()
	elif run.hp <= 0:
		_mode("defeat")
		AudioManager.play_sfx("defeat")
	elif incoming.is_empty() and _living() == 0:
		if packs.is_empty():
			_clear()
		else:
			_next_pack()
	queue_redraw()

func _draw() -> void:
	if mode != "combat":
		return
	var gold := Color(1.52,1.04,0.43)
	var ruby := Color(1.34,0.33,0.28)
	for mark in incoming:
		var r := 86.0 if mark.kind == "boss" else 37.0
		var f: float = mark.time / WARN
		var p: Vector2 = mark.at
		draw_circle(p, r, Color("351b31ac"))
		draw_arc(p,r,0,TAU,60,ruby,2,true)
		draw_arc(p,r*(1+f*0.46),0,TAU,72,Color(gold,0.75),1.8,true)
		for i in 6:
			var a := f * PI * 0.5 + i * PI/3
			var tip := p + Vector2.from_angle(a) * r
			draw_line(tip, p + Vector2.from_angle(a + TAU/3)*r, Color(gold,0.74),1.45,true)
			draw_circle(tip,2.5,gold)
		draw_circle(p,5+f*6,ruby,false,2,true)
	if sweeping:
		var dir := Vector2.from_angle(hand_angle)
		var start := dir * 38
		var end := dir * 460
		var warning := combat_time < 1.5
		draw_line(start,end,Color(ruby,0.2),21.0,true)
		draw_line(start,end,ruby,2.0 if warning else 10.0,true)
		if warning:
			draw_dashed_line(start,end,gold,3,11)
		else:
			draw_line(start,end,gold,3.7,true)
		for i in 8:
			var p := dir * (57 + 51 * i)
			draw_line(p-dir.orthogonal()*8,p+dir*13,gold,2,true)
			draw_line(p+dir.orthogonal()*8,p+dir*13,gold,2,true)
		draw_arc(Vector2.ZERO,38,0,TAU,64,gold,2,true)

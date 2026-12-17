extends RefCounted
## One uninterrupted run. Real actor damage shortens each fight. The arena owns
## spawn timing, intermissions, offers, phase changes and transitions throughout.
const Run := preload("res://scripts/game/pendulum_run.gd")
const STEP := 1.0 / 120.0
const ROSTERS := [
	{"mote": 7, "lancer": 2},
	{"mote": 6, "lancer": 2, "golem": 2},
	{"mote": 6, "lancer": 1, "golem": 2, "cantor": 2},
	{"mote": 7, "lancer": 3, "golem": 2, "cantor": 2},
]

var _audio

func _tick(arena, frames := 1) -> void:
	for i in frames:
		arena.advance(STEP, Vector2.ZERO)
		_audio._process(STEP * Engine.time_scale)

func _input(arena, event: InputEvent) -> void:
	arena.automated = false
	arena._unhandled_input(event)
	arena.automated = true

func _press(arena, code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	_input(arena, event)

func _click(arena, at: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = at
	event.pressed = true
	_input(arena, event)

func _actors(arena, group := &"foes") -> Array:
	var living := []
	for actor in arena.get_tree().get_nodes_in_group(group):
		if actor.get_parent() == arena and not actor.is_queued_for_deletion():
			living.append(actor)
	return living

func _kinds(actors: Array) -> Dictionary:
	var counts := {}
	for actor in actors:
		counts[actor.kind] = counts.get(actor.kind, 0) + 1
	return counts

func _materialize(suite, arena, check_occupied := false) -> Array:
	var c = arena.campaign
	# Allow the previous pack's hitstop to finish. The next pack must be warned.
	for i in 15:
		if not c.incoming.is_empty():
			break
		_tick(arena)
	var expected := _kinds(c.incoming)
	suite._ok(not expected.is_empty() and _actors(arena).is_empty(), "Fresh sigils before the next pack")
	if expected.is_empty():
		return []
	_tick(arena, 77)
	suite._ok(_actors(arena).is_empty() and not c.incoming.is_empty(), "Nothing materializes before 650 ms")
	if c.incoming.is_empty():
		return []
	var first: Vector2 = c.incoming[0].at
	if check_occupied:
		arena.run.player = first
	_tick(arena)
	if check_occupied:
		suite._ok(c.incoming.size() == 1 and c.incoming[0].at != first and
			is_equal_approx(c.incoming[0].time, 0.65), "Standing on a warning moves it and restarts the full tell")
		arena.run.player = Vector2(0, 62)
		_tick(arena, 78)
	var pack := _actors(arena)
	suite._ok(c.incoming.is_empty() and _kinds(pack) == expected, "Every sigil spawns its announced actor")
	return pack

func _sweep_hand(suite, arena) -> void:
	var c = arena.campaign
	var run = arena.run
	var hp: int = run.hp
	var shield: bool = run.aegis
	var bearing: float = c.hand_angle
	# Stay on the harmless warning, then dash across the first active frames.
	for frame in 32:
		if c.combat_time >= 1.47:
			break
		run.player = Vector2.from_angle(c.hand_angle) * 105
		_tick(arena)
	suite._ok(c.hand_angle > bearing and c.combat_time < 1.5 and run.hp == hp and run.aegis == shield,
		"Wave 4 hand turns without dealing early damage")
	var ray := Vector2.from_angle(c.hand_angle)
	run.player = ray * 105 + ray.orthogonal() * 34
	run.dash(-ray.orthogonal())
	_tick(arena, 5)
	var side_distance := absf(Vector2.from_angle(c.hand_angle).cross(run.player))
	suite._ok(c.combat_time >= 1.5 and side_distance < 21 and run.invulnerable > 0
		and run.hp == hp and run.aegis == shield, "Dash crosses the live sweep safely")
	_tick(arena, 23)
	run.player = Vector2.from_angle(c.hand_angle) * 105
	_tick(arena)
	suite._ok(run.hp == hp - int(not shield) and not run.aegis and run.invulnerable > 0,
		"The live hand hits after dash immunity expires")

func _ordinary(suite, arena, wave: int) -> void:
	var c = arena.campaign
	var pattern := wave if wave <= 4 else 2 + (wave - 6) % 3
	var pillars: int = [0, 2, 3, 2][pattern - 1]
	suite._ok(arena.run.bells.size() == (4 if pattern >= 3 else 3) and
		arena.run.pillars.size() == pillars and c.sweeping == (pattern == 4),
		"Wave %d has its intended bell, pillar and sweep layout" % wave)
	var expected := 0
	for n in ROSTERS[pattern - 1].values():
		expected += n
	if wave > 5:
		expected = wave + 9
	suite._ok(c.remaining() == expected, "Wave %d counts all warnings and later packs" % wave)
	var seen := []
	for index in ceili(expected/7.0):
		var pack := _materialize(suite, arena, wave == 1 and index == 0)
		if pack.is_empty():
			return
		suite._ok(_audio._mix == Vector3(1, 1, 0), "Ordinary combat mixes the ambient and combat stems")
		if wave == 4 and index == 1:
			_sweep_hand(suite, arena)
		seen.append_array(pack)
		for foe in pack:
			foe.take_pulse(foe.hp + 1, 0.0, Vector2.ZERO)
	suite._ok(seen.size() == expected and c.remaining() == 0, "All live actors cleared on wave %d" % wave)
	if wave <= 4:
		suite._ok(_kinds(seen) == ROSTERS[wave-1], "Campaign roster %d matches intended composition" % wave)

func _boss(suite, arena, wave: int) -> void:
	var c = arena.campaign
	var pack := _materialize(suite, arena)
	suite._ok(pack.size() == 1 and c.boss == pack[0] and arena.run.core_blocked
		and not c.sweeping and arena.run.bells.size() == 3 and arena.run.pillars.is_empty(),
		"Wave %d brings one central boss and three bells" % wave)
	if pack.is_empty():
		return
	var boss = pack[0]
	suite._ok(boss.phase == 1 and is_equal_approx(boss.hp, 680.0 * c.level)
		and (wave == 5 or boss.hp > 680), "Boss reprises scale and start in phase one")
	var opening_db: float = _audio._score.get_sync_stream_volume(2)
	suite._ok(_audio._mix.is_equal_approx(Vector3(1, 1, 0.67)) and opening_db > -20,
		"Boss opens with a 67 percent third stem")
	if wave == 5:
		# Keep the stationary test character alive through two 12-second cycles.
		arena.run.invulnerable = 32.0
		boss.take_pulse(307, 0.0, Vector2.ZERO)
		var last_voice = _audio._voices[_audio._next_voice - 1]
		suite._ok(last_voice.stream == _audio._sounds["boss_phase"], "55% break triggers the phase gong")
		_tick(arena, 20)
		suite._ok(boss.phase == 2 and arena.fracture > 0 and is_equal_approx(Engine.time_scale, 0.25)
			and arena.dial.modulate.g < 0.8, "Phase transition slows the world and turns the dial crimson")
		_press(arena, KEY_ESCAPE)
		var frozen: float = arena.fracture
		_tick(arena, 12)
		suite._ok(arena.suspended and arena.fracture == frozen and Engine.time_scale == 1.0,
			"Pause holds the fracture clock")
		_press(arena, KEY_P)
		_tick(arena)
		suite._ok(not arena.suspended and arena.fracture < frozen and Engine.time_scale == 0.25,
			"Resume restores the remaining slowdown")
		_tick(arena, 100)
		suite._ok(is_zero_approx(arena.fracture) and is_equal_approx(Engine.time_scale, 1.0),
			"Fracture slowdown releases cleanly")
		suite._ok(_audio._mix == Vector3.ONE and _audio._score.get_sync_stream_volume(2) > opening_db + 3,
			"Phase two brings the third stem to full gain")
		for cycle in [1, 2]:
			for frame in 1500:
				if not c.incoming.is_empty():
					break
				_tick(arena)
			suite._ok(absf(c.combat_time - 0.65 - cycle * 12.0) < 0.01,
				"Reinforcement clock follows world time, cycle %d" % cycle)
			if cycle == 1:
				suite._ok(_kinds(c.incoming) == {"mote": 2, "lancer": 1}, "Two motes and one lancer announced")
			else:
				c.reinforcements()
				suite._ok(c.incoming.size() == 1, "Pending reinforcements reserve their cap slots")
			_tick(arena, 78)
			suite._ok(_actors(arena).size() == (4 if cycle == 1 else 5), "Four-add cap excludes the boss")
		c.reinforcements()
		suite._ok(c.incoming.is_empty(), "No warnings when four adds already live")
	boss.take_pulse(boss.hp + 1, 0.0, Vector2.ZERO)

func _clear(suite, arena, wave: int, before: int) -> void:
	var c = arena.campaign
	for i in 20:
		if c.mode == "clear":
			break
		_tick(arena)
	suite._ok(c.mode == "clear" and arena.run.score >= before + 300 * wave and
		not arena.run.core_blocked and _actors(arena).is_empty() and _actors(arena, &"hostile_orbs").is_empty(),
		"Wave %d clear awards score and removes all hazards" % wave)
	if wave % 5 == 0:
		suite._ok(_audio._voices[_audio._next_voice - 1].stream == _audio._sounds["victory"],
			"Boss shatter starts the victory cue before the cascade")
	if "stained_aegis" in arena.run.relics:
		suite._ok(arena.run.aegis, "Wave clear replenishes the Aegis")
	_tick(arena, 134)
	suite._ok(c.mode == "clear" and _audio._mix == Vector3.RIGHT, "Clear interlude plays ambient only")
	if wave % 5 == 0:
		suite._ok(c._cascade == 10, "Boss collapse completes ten staggered bursts")
		_tick(arena, 148)
	_tick(arena, 12)
	suite._ok(c.mode == ("victory" if wave == 5 else "draft"), "Post-clear transition for wave %d" % wave)

func _draft(suite, arena, wave: int) -> void:
	var c = arena.campaign
	var run = arena.run
	var options: Array = c.choices.duplicate()
	suite._ok(options.size() == 3, "Three draft cards")
	if options.size() != 3:
		return
	for id in options:
		suite._ok(options.count(id) == 1 and id not in run.relics, "No owned or repeated draft card")
	if wave == 1:
		_click(arena, Vector2(2, 2))
		_press(arena, KEY_4)
		suite._ok(c.mode == "draft" and run.relics.is_empty(), "Outside click and stray key cannot draft")
	var index := wave - 1 if wave <= 3 else 0
	if wave == 11:
		suite._ok(run.relics.size() == 9 and options == ["heart", "tempo", "repair"],
			"Exhausting the nine distinct relics unlocks repeatable upgrades")
		index = 1
	var pick: String = options[index]
	var strength: float = run.bonus_power
	if wave <= 3:
		_press(arena, [KEY_1, KEY_2, KEY_3][index])
	else:
		arena.pointer = arena.hud.draft_center(index) + Vector2(48, 0)
		_tick(arena, 24)
		suite._ok(arena.hud.draft_hit(arena.pointer) == index and arena.hud._card_light[index] > 0.9
			and absf(arena.hud._tilt[index]) > 0.01, "Lifted, tilted card remains selectable")
		_click(arena, arena.pointer)
	suite._ok(_audio._voices[_audio._next_voice - 1].stream == _audio._sounds["relic_pick"],
		"Relic selection starts its confirmation cue")
	if pick == "tempo":
		suite._ok(is_equal_approx(run.bonus_power, strength + 0.1), "Endless tempo increases damage")
	else:
		suite._ok(pick in Run.RELICS and pick in run.relics, "Selected relic carries into new wave")
	suite._ok(c.mode == "combat" and c.wave == wave + 1 and c.choices.is_empty()
		and run.focus == run.max_focus and run.dash_charges == 2, "Exactly one pick starts the next wave")

func check(suite, arena) -> void:
	_audio = arena.get_node("/root/AudioManager")
	var c = arena.campaign
	var run = arena.run
	c.start_wave(1)
	for wave in range(1, 12):
		suite._ok(c.wave == wave and c.mode == "combat" and c.track == (wave > 5),
			"Uninterrupted run reaches wave %d" % wave)
		if c.mode != "combat" or c.wave != wave:
			return
		var before: int = run.score
		if wave % 5 == 0:
			_boss(suite, arena, wave)
		else:
			_ordinary(suite, arena, wave)
		_clear(suite, arena, wave, before)
		if wave == 5 and c.mode == "victory":
			_press(arena, KEY_ENTER)
			suite._ok(c.wave == 6 and c.track and run.relics.size() == 4, "Victory continues into Endless")
		elif c.mode == "draft":
			_draft(suite, arena, wave)
		else:
			return
	# Defeat by a live hostile crescent, including runs with a charged Aegis.
	run.hp = 1
	run.invulnerable = 0
	if run.aegis:
		run.hurt()
		run.invulnerable = 0
	arena.shoot(run.player + Vector2(26, 0), Vector2.LEFT)
	_tick(arena, 12)
	suite._ok(run.hp == 0 and c.mode == "defeat", "Final heart transitions to defeat")
	for wave in [14,15,19,20,32,51,101]:
		c.start_wave(wave)
		if wave % 5 == 0:
			suite._ok(c.boss_wave and c.incoming[0].kind == "boss", "Recurring fifth-wave boss %d" % wave)
		else:
			suite._ok(c.remaining() == wave+9 and c.incoming.size() <= 7 and
				c.packs.all(func(p): return p.size() <= 7 and p.count("mote") in [3,4,5]),
				"Wave %d scales without overcrowding packs" % wave)
	print("Campaign · 1–5 · victory · Endless 6–12 · reprise · late pool · defeat")

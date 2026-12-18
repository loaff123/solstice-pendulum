extends Control
## Screen-space engraving. Text and 1 px strokes stay native as the camera moves.
const Run := preload("res://scripts/game/pendulum_run.gd")
const HEART := preload("res://assets/ui/ui_heart_full.png")
const EMPTY := preload("res://assets/ui/ui_heart_empty.png")
const PIP := preload("res://assets/ui/ui_dash_pip.png")
const AEGIS := preload("res://assets/ui/ui_aegis_icon.png")

const RELIQUARY := preload("res://scripts/ui/reliquary.gd")
const PAPER := Color("f4ede0")
const BRASS := Color("c99a49")
const GOLD := Color("ffe09a")
const TEAL := Color("7bf2e3")
const INK := Color("0b101eef")
const HAIRLINE := Color("c99a4996")
var run: Run
var chain_time := -10.0
var chime_time := -10.0
var learned := {}
var suspended := false
var campaign
var _card_hover := -1
var _relic_hover := -1
var _card_light := Vector3.ZERO
var _tilt := Vector3.ZERO
var _hover_clock := -1.0
var _arch := RELIQUARY.arch()
var _web := OS.has_feature("web")
var _last_view := []
var _draft_back: ColorRect

func _word(key: String) -> String:
	return Localization.get_text(key)

func _fit(text: String, limit: float, font_size: int, display := false) -> int:
	var font: Font = Localization.serif if display else Localization.sans
	while font_size > 12 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > limit:
		font_size -= 1
	return font_size

func _wave_name() -> String:
	if campaign == null or campaign.mode == "practice":
		return _word("wave1")
	if campaign.track or campaign.wave > 5:
		return "%s  ·  %02d" % [_word("endless"), campaign.wave]
	return _word("wave%d" % campaign.wave)

func _text(pos: Vector2, text: String, font_size: int, color: Color, display := false,
		align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var font: Font = Localization.serif if display else Localization.sans
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	if align == HORIZONTAL_ALIGNMENT_CENTER:
		pos.x -= width * 0.5
	elif align == HORIZONTAL_ALIGNMENT_RIGHT:
		pos.x -= width
	pos.y += (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
	pos = pos.round()
	draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 4, Color(Color("070c18"),0.85*color.a))
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

func _diamond(p: Vector2, r: float, ink: Color, fill: Color) -> void:
	var corners := PackedVector2Array([p + Vector2.UP*r, p + Vector2.RIGHT*r*0.77,
		p + Vector2.DOWN*r, p + Vector2.LEFT*r*0.77, p + Vector2.UP*r])
	if _web:
		RELIQUARY.facet(self,corners.slice(0,4),fill)
	else:
		draw_colored_polygon(corners,fill)
	draw_polyline(corners, ink, 1.15, true)

func _rule(a: Vector2, b: Vector2) -> void:
	draw_line(a, b, HAIRLINE, 1.0, true)
	_diamond(b, 3.0, BRASS, GOLD)

func _plate(p: Vector2, half_width: float, half_height: float) -> void:
	var edge := PackedVector2Array()
	for v in [Vector2(-1,0), Vector2(-0.89,-1), Vector2(0.89,-1),
			Vector2(1,0), Vector2(0.89,1), Vector2(-0.89,1), Vector2(-1,0)]:
		edge.append(p + v * Vector2(half_width, half_height))
	draw_colored_polygon(edge, INK)
	draw_polyline(edge, BRASS, 1.3, true)
	for s in [-1, 1]:
		draw_line(p + Vector2(-half_width * 0.83, s * (half_height - 4)),
			p + Vector2(half_width * 0.83, s * (half_height - 4)), HAIRLINE, 1, true)
		_diamond(p + Vector2(s * (half_width-10), 0), 5, GOLD, Color("2ebfa8"))

func _header() -> void:
	if campaign != null and campaign.mode != "practice":
		if is_instance_valid(campaign.boss):
			_boss_bar(campaign.boss)
		else:
			var nameplate := Vector2(size.x * 0.5, 29)
			var title := _wave_name()
			var foes := _word("remaining") + "  %02d" % campaign.remaining()
			_plate(nameplate, 195, 22)
			_text(nameplate - Vector2(57,0), title, _fit(title, 210, 19, true), PAPER, true)
			_diamond(nameplate + Vector2(58, 0), 4, BRASS, GOLD)
			_text(nameplate + Vector2(113, 0), foes, 15, TEAL)
		return
	var center := Vector2(size.x * 0.5, 29)
	for side in [-1, 1]:
		var tip := center + Vector2(side * 192, 0)
		_rule(center, tip)
		for i in 3:
			var start := center + Vector2(side * (121 + i * 7), 0)
			draw_line(start + Vector2(-side * 16, -11+i*2), start + Vector2(side * (28-i*6), 0), BRASS, 1.3, true)
			draw_line(start + Vector2(-side * 16, 11-i*2), start + Vector2(side * (28-i*6), 0), BRASS, 1.3, true)
		_diamond(center + Vector2(side * 161, 0), 6.0, BRASS, GOLD)
	_plate(center, 124, 22)
	_text(center, _word("wave1"), 20 if Localization.language == "zh" else 18, PAPER, true)

func _boss_bar(boss) -> void:
	var origin := Vector2(size.x * 0.5, 31)
	var fraction := clampf(float(boss.hp) / boss.max_hp, 0, 1)
	var exposed: bool = boss.exposed > 0.0
	var broken: bool = boss.phase == 2
	var tint := TEAL if exposed else (Color("ff6961") if broken else GOLD)
	var title := _word("wave5")
	var prefix := "II" if broken else "I"
	_plate(origin, 266, 26)
	_text(origin + Vector2(-211,-8), prefix, 17, tint, true)
	var cracks: int = boss.crack_count()
	for i in 3:
		RELIQUARY.jewel(self,origin+Vector2(-187+i*17,-8),7.5,TEAL if i<cracks else Color("30354c"))
	_text(origin + Vector2(195,-8), "%d / %d" % [ceili(boss.hp), roundi(boss.max_hp)], 14, PAPER)
	_text(origin + Vector2(0,-9), title, _fit(title, 260, 18, true), PAPER, true)
	var start := origin + Vector2(-220, 7)
	draw_rect(Rect2(start - Vector2(2,2), Vector2(444,12)), BRASS)
	draw_rect(Rect2(start - Vector2(1,1), Vector2(442,10)), Color("361e26"))
	draw_rect(Rect2(start, Vector2(440 * fraction,8)), tint.darkened(0.32))
	draw_rect(Rect2(start, Vector2(440 * fraction,4)), tint)
	for i in range(1, 10):
		draw_line(start + Vector2(44*i,0), start + Vector2(44*i,8), Color("160e23aa"), 1)
	var notch := start + Vector2(440 * 0.55,4)
	draw_line(notch - Vector2(0,8), notch + Vector2(0,8), INK, 5)
	draw_line(notch - Vector2(0,8), notch + Vector2(0,8), PAPER, 1.5)
	_diamond(notch - Vector2(0,8), 3.8, INK, PAPER)
	_diamond(notch + Vector2(0,8), 3.8, INK, PAPER)
	# Keep armor feedback and instructions off the dial, beside the play area.
	var corner := size - Vector2(166, 84)
	_plate(corner, 128, 23)
	if exposed:
		_text(corner, "%s    %.1f s" % [_word("exposed"), boss.exposed], 17, TEAL, true)
	else:
		_text(corner - Vector2(40, 0), _word("cracks"), 16, GOLD)
		for i in 3:
			RELIQUARY.jewel(self, corner + Vector2(34 + i * 25, 0), 10.5,
				TEAL if i < cracks else Color("30354c"))
	var hint := _word("damage_bonus" if exposed else "boss_hint")
	_text(corner + Vector2(0, 41), hint, _fit(hint, 264, 15), PAPER)
	if broken:
		_text(corner - Vector2(0, 43), _word("fractured"), 17, Color("ff8473"), true)

func _vitals() -> void:
	if run.max_hp <= 6:
		var step := minf(36, 180.0 / run.max_hp)
		for i in run.max_hp:
			draw_texture_rect(HEART if i < run.hp else EMPTY,
				Rect2(33 + i * step, 42 - step * 0.47, step * 0.94, step * 0.94), false)
	else:
		draw_texture_rect(HEART, Rect2(33, 25, 34, 34), false)
		_text(Vector2(123, 42), "%d / %d" % [run.hp, run.max_hp], 19, PAPER, true)
	if "stained_aegis" in run.relics:
		draw_texture_rect(AEGIS, Rect2(213,25,34,34), false,
			Color.WHITE if run.aegis else Color("666882"))
		if not run.aegis:
			_text(Vector2(230, 42), "%d" % ceili(run.aegis_wait), 15, TEAL)
	_rule(Vector2(36, 65), Vector2(225, 65))
	_text(Vector2(37, 83), _word("dash"), 15, PAPER, false, HORIZONTAL_ALIGNMENT_LEFT)
	for i in 2:
		var shade := Color.WHITE if i < run.dash_charges else Color(0.48,0.51,0.58,0.6)
		var point := Vector2(169 + i * 34, 83)
		draw_texture_rect(PIP, Rect2(point - Vector2(15,15), Vector2(30,30)), false, shade)
		if i == run.dash_charges:
			draw_arc(point, 14, -PI/2, -PI/2 + TAU * (1-run.recharge/run.dash_cooldown), 32, GOLD, 1.7, true)
	var key := "slow" if run.chrono > 0.0 else "focus"
	_text(Vector2(37, 112), _word(key), 15, TEAL if run.aiming else PAPER, false, HORIZONTAL_ALIGNMENT_LEFT)
	_text(Vector2(218, 112), "%.1f s" % run.focus, 15, TEAL, false, HORIZONTAL_ALIGNMENT_RIGHT)
	draw_rect(Rect2(37, 130, 183, 9), Color("131c2b"))
	draw_rect(Rect2(37, 130, 183, 9), Color("b18e57"), false, 1.0)
	var length := 179 * run.focus / run.max_focus
	draw_rect(Rect2(39, 132, length, 5), Color("2ebfa8"))
	draw_rect(Rect2(39, 132, length, 2), TEAL)
	for i in 2:
		_diamond(Vector2(37 + i * 183, 134.5), 5, GOLD, TEAL)

func pause_hit(point: Vector2) -> bool:
	return point.distance_to(Vector2(size.x-53, 51)) < 24.0

func _score() -> void:
	var x := size.x - 106
	_text(Vector2(x, 33), _word("score"), 15, GOLD, false, HORIZONTAL_ALIGNMENT_RIGHT)
	_text(Vector2(x, 60), "%06d" % run.score, 27, PAPER, true, HORIZONTAL_ALIGNMENT_RIGHT)
	var center := Vector2(size.x - 53, 51)
	draw_circle(center, 21, INK)
	draw_arc(center, 21, 0, TAU, 72, BRASS, 1.3, true)
	draw_arc(center, 17.5, 0, TAU, 72, HAIRLINE, 1, true)
	for side in [-1,1]:
		var p := center + Vector2(3.5 * side, 0)
		draw_line(p + Vector2(0,-6), p + Vector2(0,6), GOLD, 3.0, true)
		_diamond(center + Vector2(0, side * 21), 3.0, GOLD, BRASS)
	_rule(Vector2(size.x-32, 86), Vector2(size.x-229, 86))
	if run.chain > 1:
		var t := run.age - chain_time
		var pop := 1.0 + pow(maxf(0.0, 1.0 - t / 0.40), 2) * sin(t * 22.0) * 0.15
		draw_set_transform(Vector2(size.x-132, 127), 0, Vector2.ONE * pop)
		_plate(Vector2.ZERO, 109, 27)
		draw_set_transform(Vector2.ZERO)
		_text(Vector2(size.x-157, 127), _word("chain"), 14, PAPER)
		_text(Vector2(size.x-72, 127), "×%d" % run.chain, roundi(26*pop), GOLD, true)
	if run.solar_left > 0.0:
		var y := 176.0 if run.chain > 1 else 114.0
		_text(Vector2(size.x-132, y), _word("charged"), 16, GOLD, true)
		draw_line(Vector2(size.x-189,y+16), Vector2(size.x-189 + run.solar_left*44.0,y+16), GOLD, 2.0)

func learn(action: String) -> void:
	if not learned.has(action):
		learned[action] = run.age

func _key_label(p: Vector2, key: String, action: String) -> void:
	var done := learned.has(action)
	var alpha := 1.0 - smoothstep(0.65,1.45,run.age-float(learned.get(action,run.age)))
	if alpha <= 0.0:
		return
	draw_rect(Rect2(p.x, p.y-12, 66, 24), Color(INK, INK.a*alpha))
	draw_rect(Rect2(p.x, p.y-12, 66, 24), Color(TEAL if done else HAIRLINE, alpha), false, 1.0)
	if done:
		draw_polyline([p+Vector2(24,0),p+Vector2(30,6),p+Vector2(42,-6)],Color(TEAL,alpha),2,true)
	else:
		_text(p + Vector2(33, 0), key, 14, GOLD)
	_text(p + Vector2(78, 0), _word(action), 15, Color(TEAL if done else PAPER,alpha), false, HORIZONTAL_ALIGNMENT_LEFT)

func _guidance() -> void:
	if (campaign == null or campaign.mode == "practice" or campaign.wave == 1) and run.relics.is_empty():
		var y := size.y - 86
		var x := size.x - 293
		_key_label(Vector2(37, y), "WASD", "move")
		_key_label(Vector2(37, y+37), _word("space"), "evade")
		_key_label(Vector2(x, y), _word("left"), "launch")
		_key_label(Vector2(x, y+37), _word("right")+" / E", "recall")
	var player := get_viewport().get_canvas_transform() * run.player
	var time := run.age - chime_time
	var side := 1.0 if player.y < 191.0 else -1.0
	if run.catch_left > 0.0:
		_text(player + Vector2(0, side * 73), _word("catch"), 18, GOLD, true)
	elif time < 0.9:
		var pos := player + Vector2(0, side * (75 + 48 * (1.0 - exp(-time * 5.0))))
		_text(pos, _word("chime"), 26, Color(GOLD, minf(1, 3 * (0.9-time))), true)
	else:
		for orb in run.suns:
			if orb.state == Run.State.ANCHORED:
				var sun := get_viewport().get_canvas_transform() * orb.ball
				_text(sun + Vector2(0, 41 if sun.y < size.y-60 else -41), "E  " + _word("anchor"), 15, GOLD)

func draft_center(index: int) -> Vector2:
	return size * 0.5 + Vector2((index - 1) * 330, 20)

func _card_pose(index: int) -> Transform2D:
	var point := draft_center(index)
	var enter := 1.0 - smoothstep(0.04 * index, 0.33 + 0.04 * index, campaign.elapsed)
	point.y += 27.0 * enter - 11.0 * _card_light[index]
	return Transform2D(_tilt[index], point.round())

func draft_hit(point: Vector2) -> int:
	if campaign == null or campaign.mode != "draft" or suspended:
		return -1
	for i in mini(3, campaign.choices.size()):
		var local := _card_pose(i).affine_inverse() * point
		if Geometry2D.is_point_in_polygon(local, _arch):
			return i
		# Keep the original footprint while the hovered card lifts away from
		# the pointer, so its bottom edge cannot oscillate in and out of hover.
		if i == _card_hover and Geometry2D.is_point_in_polygon(point - draft_center(i), _arch):
			return i
	return -1

func relic_center(index: int) -> Vector2:
	return Vector2(55 + (index % 5) * 48, size.y - 52 - floori(index / 5.0) * 49)

func update_hover(point: Vector2) -> void:
	# The caller supplies both pointer and clock. Captures never read the OS cursor.
	if campaign == null or run == null or suspended:
		return
	var previous := _card_hover
	_relic_hover = -1
	if campaign.mode == "draft":
		var dt := maxf(0, campaign.elapsed - _hover_clock)
		_hover_clock = campaign.elapsed
		var new_hover := draft_hit(point)
		if new_hover != _card_hover and new_hover >= 0:
			AudioManager.play_sfx("ui_hover")
		_card_hover = new_hover
		for i in 3:
			var weight := 1.0 if i == _card_hover else 0.0
			var angle := clampf((point.x - draft_center(i).x) * 0.00037, -0.038, 0.038)
			_card_light[i] = move_toward(_card_light[i], weight, dt * 7.5)
			_tilt[i] = lerpf(_tilt[i], angle * weight, 1.0 - exp(-dt * 17.0))
	else:
		_hover_clock = -1.0
		_card_hover = -1
		_card_light = Vector3.ZERO
		_tilt = Vector3.ZERO
		for i in run.relics.size():
			if point.distance_to(relic_center(i)) <= 22.0:
				_relic_hover = i
				break
	if _web:
		_refresh_web(previous)
	else:
		queue_redraw()

func _paint_frame(index: int) -> void:
	if _draft_back and index < campaign.choices.size():
		RELIQUARY.draw_card(_draft_back.get_child(index),campaign.choices[index],float(index == _card_hover))

func _web_frames(previous: int) -> void:
	# Retain each arch separately. Tilt and lift move the whole drawing, while
	# the HUD above it keeps the captions horizontal and pixel aligned.
	if not _draft_back:
		_draft_back = ColorRect.new()
		_draft_back.color = Color("060a17de")
		_draft_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_draft_back.z_index = -1
		add_child(_draft_back)
		_draft_back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		for i in campaign.choices.size():
			var frame := Node2D.new()
			frame.draw.connect(_paint_frame.bind(i))
			_draft_back.add_child(frame)
	for i in _draft_back.get_child_count():
		var card := _draft_back.get_child(i) as Node2D
		card.transform = _card_pose(i)
		if previous != _card_hover and (i == previous or i == _card_hover):
			card.queue_redraw()

func _refresh_web(previous: int) -> void:
	# Retain WebGL canvas commands until a displayed value changes. Animated
	# labels need a final redraw when they disappear, hence the idle sentinel.
	var view := [campaign.mode,campaign.wave,size,Localization.language]
	if campaign.mode == "draft":
		_web_frames(previous)
		view.append_array([_card_light,_tilt.snapped(Vector3.ONE*0.001),minf(0.42,campaign.elapsed)])
	else:
		if _draft_back:
			_draft_back.hide()
			_draft_back.queue_free()
			_draft_back = null
		view.append_array([run.hp,run.max_hp,run.score,run.chain,run.dash_charges,run.aiming,
			run.chrono > 0,run.aegis,ceili(run.aegis_wait),run.relics.size(),_relic_hover,learned.size()])
		var boss = campaign.boss
		if is_instance_valid(boss):
			view.append_array([ceili(boss.hp),boss.phase,boss.crack_count(),boss.exposed > 0,roundi(boss.exposed*10)])
		else:
			view.append(campaign.remaining())
		var moving := run.catch_left > 0 or run.age-chime_time < 0.9 or run.age-chain_time < 0.4
		for sun in run.suns:
			moving = moving or sun.state == Run.State.ANCHORED
		for key in learned:
			moving = moving or run.age-float(learned[key]) < 1.45
		if campaign.mode == "clear" and campaign.elapsed < 1.13:
			moving = true
		# Refresh meters at 30 Hz while active. Catch and Chime follow the player.
		if run.focus < run.max_focus or run.dash_charges < 2 or run.solar_left > 0:
			view.append(floori(run.age*30))
		view.append(run.age if moving else -1.0)
	if view != _last_view:
		_last_view = view
		queue_redraw()

func _description(id: String, center: Vector2, width: float, font_size: int, leading: int) -> void:
	var lines := _word(id + "_effect").split("|")
	for line in lines:
		font_size = _fit(line, width, font_size)
	for i in lines.size():
		var pos := center + Vector2(0, (i - (lines.size() - 1) * 0.5) * leading)
		_text(pos, lines[i], font_size, PAPER)

func _relics() -> void:
	if run.relics.is_empty():
		return
	var top := relic_center(run.relics.size() - 1).y - 38
	_text(Vector2(35, top), _word("owned"), 15, GOLD, false, HORIZONTAL_ALIGNMENT_LEFT)
	_rule(Vector2(111, top), Vector2(253, top))
	for i in run.relics.size():
		var pos := relic_center(i)
		var focused := _relic_hover == i
		var r := 23.5 if focused else 21.5
		if focused:
			RELIQUARY.glow(self, pos, Vector2(82,82), Color(GOLD,0.6))
			draw_circle(pos, r, GOLD, false, 1.0, true)
		draw_texture_rect(RELIQUARY.ICONS[run.relics[i]], Rect2(pos - Vector2.ONE*r, Vector2.ONE*r*2), false)
	if _relic_hover >= 0 and _relic_hover < run.relics.size():
		var id := run.relics[_relic_hover]
		var at := Vector2(183, top - 90)
		var accent: Color = RELIQUARY.GLASS[id]
		var rect := Rect2(at - Vector2(151, 70), Vector2(302, 140))
		draw_rect(rect, Color("0b1121fc"))
		draw_rect(rect, BRASS, false, 1.5)
		draw_rect(rect.grow(-4), HAIRLINE, false, 1)
		for side in [-1,1]:
			_diamond(at + Vector2(151 * side,0), 8, GOLD, accent)
		_text(at - Vector2(0,42), _word(id), _fit(_word(id), 274, 19, true), accent, true)
		_description(id, at + Vector2(0,15), 268, 16, 24)

func _title_ornament(point: Vector2, half_width: float, tint: Color) -> void:
	for side in [-1,1]:
		var inner := point + Vector2(half_width * side, 0)
		_rule(inner, inner + Vector2(112 * side, 0))
		_diamond(inner, 7.5, GOLD, tint)
		for edge in [-1, 1]:
			draw_line(inner + Vector2(side * 12, edge * 6), inner + Vector2(side * 42, 0), BRASS, 1, true)
			draw_line(inner + Vector2(side * 22, edge * 6), inner + Vector2(side * 76, 0), HAIRLINE, 1, true)

func _draft() -> void:
	var origin := size * 0.5
	var title := origin - Vector2(0, 298)
	RELIQUARY.glow(self, title, Vector2(582,167), Color("c792473b"))
	_text(title, _word("draft"), 37, GOLD, true)
	_title_ornament(title, 191 if Localization.language == "en" else 118, TEAL)
	_text(title + Vector2(0,43), _wave_name() + "   ·   " + _word("cleared"), 16, PAPER)
	for i in mini(3, campaign.choices.size()):
		var id: String = campaign.choices[i]
		var light := _card_light[i]
		var pose := _card_pose(i)
		if not _draft_back:
			draw_set_transform_matrix(pose)
			RELIQUARY.draw_card(self,id,light)
			draw_set_transform(Vector2.ZERO)
		# Keep glyphs pixel-aligned while the copper frame tilts under them.
		_text(pose * Vector2(0, 34), _word(id), _fit(_word(id), 238, 26, true), GOLD, true)
		_description(id, pose * Vector2(0, 114), 229, 16, 25)
		_text(pose * Vector2(0, 183), str(i + 1), 21, GOLD.lerp(PAPER, light), true)
	var foot := origin + Vector2(0, 302)
	_text(foot, _word("draft_hint"), 17, PAPER)
	_title_ornament(foot, 220, BRASS)

func _clear() -> void:
	var p := size * 0.5
	var elapsed: float = campaign.elapsed
	# Keep the boss's initial shatter burst visible through the first few beats.
	var delay := 0.8 if campaign.wave % 5 == 0 else 0.0
	if elapsed < delay:
		return
	p.y += (1.0 - smoothstep(0, 0.32, elapsed - delay)) * 24
	RELIQUARY.glow(self, p, Vector2(614,342), Color("ffbd4349"))
	_plate(p, 206, 49)
	_title_ornament(p, 213, TEAL)
	_text(p - Vector2(0, 13), _word("cleared"), 25, GOLD, true)
	_text(p + Vector2(0, 19), _wave_name(), 16, PAPER)

func _draw() -> void:
	if run == null:
		return
	var mode: String = campaign.mode if campaign != null else "practice"
	var overlay := mode == "draft"
	if overlay and not _draft_back:
		draw_rect(Rect2(Vector2.ZERO, size), Color("060a17de"))
	for i in 4:
		var delta := Vector2(1 if i%2 == 0 else -1, 1 if i<2 else -1)
		var origin := Vector2(14 if i%2 == 0 else size.x-14, 14 if i<2 else size.y-14)
		_rule(origin, origin + Vector2(232,0)*delta)
		_rule(origin, origin + Vector2(0,144)*delta)
		_diamond(origin, 5.0, BRASS, GOLD)
		draw_line(origin + Vector2(0,16)*delta, origin + Vector2(16,0)*delta, BRASS, 1, true)
	match mode:
		"draft":
			_draft()
		"victory", "defeat":
			return
		_:
			_header()
			_vitals()
			_score()
			_guidance()
			_relics()
			if mode == "clear":
				_clear()

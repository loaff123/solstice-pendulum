extends Control
## Screen-space engraving. Text and 1 px strokes stay native as the camera moves.
const Run := preload("res://scripts/game/pendulum_run.gd")
const HEART := preload("res://assets/ui/ui_heart_full.png")
const EMPTY := preload("res://assets/ui/ui_heart_empty.png")
const PIP := preload("res://assets/ui/ui_dash_pip.png")
const PAPER := Color("f4ede0")
const BRASS := Color("c99a49")
const GOLD := Color("ffe09a")
const TEAL := Color("7bf2e3")
const INK := Color("0b101eef")
const HAIRLINE := Color("c99a4996")
var run: Run
var chain_time := -10.0
var chime_time := -10.0
var suspended := false

func _word(key: String) -> String:
	return Localization.get_text(key)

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
	draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 4, Color("070c18d9"))
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

func _diamond(p: Vector2, r: float, ink: Color, fill: Color) -> void:
	var corners := PackedVector2Array([p + Vector2.UP*r, p + Vector2.RIGHT*r*0.77,
		p + Vector2.DOWN*r, p + Vector2.LEFT*r*0.77, p + Vector2.UP*r])
	draw_colored_polygon(corners, fill)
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

func _vitals() -> void:
	for i in 5:
		draw_texture_rect(HEART if i < run.hp else EMPTY, Rect2(33 + i * 36, 25, 34, 34), false)
	_rule(Vector2(36, 65), Vector2(225, 65))
	_text(Vector2(37, 83), _word("dash"), 15, PAPER, false, HORIZONTAL_ALIGNMENT_LEFT)
	for i in 2:
		var shade := Color.WHITE if i < run.dash_charges else Color(0.48,0.51,0.58,0.6)
		var point := Vector2(169 + i * 34, 83)
		draw_texture_rect(PIP, Rect2(point - Vector2(15,15), Vector2(30,30)), false, shade)
		if i == run.dash_charges:
			draw_arc(point, 14, -PI/2, -PI/2 + TAU * (1-run.recharge/Run.DASH_COOLDOWN), 32, GOLD, 1.7, true)
	var key := "slow" if run.chrono > 0.0 else "focus"
	_text(Vector2(37, 112), _word(key), 15, TEAL if run.aiming else PAPER, false, HORIZONTAL_ALIGNMENT_LEFT)
	_text(Vector2(218, 112), "%.1f s" % run.focus, 15, TEAL, false, HORIZONTAL_ALIGNMENT_RIGHT)
	draw_rect(Rect2(37, 130, 183, 9), Color("131c2b"))
	draw_rect(Rect2(37, 130, 183, 9), Color("b18e57"), false, 1.0)
	var length := 179 * run.focus / Run.MAX_FOCUS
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
		var pop := 1.0 + pow(maxf(0.0, 1.0 - t / 0.40), 2) * sin(t * 22.0) * 0.30
		draw_set_transform(Vector2(size.x-132, 127), 0, Vector2.ONE * pop)
		_plate(Vector2.ZERO, 109, 27)
		_text(Vector2(-25, 0), _word("chain"), 14, PAPER)
		_text(Vector2(60, 0), "×%d" % run.chain, 26, GOLD, true)
		draw_set_transform(Vector2.ZERO)
	if run.solar_left > 0.0:
		var y := 176.0 if run.chain > 1 else 114.0
		_text(Vector2(size.x-132, y), _word("charged"), 16, GOLD, true)
		draw_line(Vector2(size.x-189,y+16), Vector2(size.x-189 + run.solar_left*44.0,y+16), GOLD, 2.0)

func _key_label(p: Vector2, key: String, action: String) -> void:
	draw_rect(Rect2(p.x, p.y-12, 66, 24), INK)
	draw_rect(Rect2(p.x, p.y-12, 66, 24), HAIRLINE, false, 1.0)
	_text(p + Vector2(33, 0), key, 14, GOLD)
	_text(p + Vector2(78, 0), _word(action), 15, PAPER, false, HORIZONTAL_ALIGNMENT_LEFT)

func _guidance() -> void:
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
	elif run.state == Run.State.ANCHORED:
		var sun := get_viewport().get_canvas_transform() * run.ball
		_text(sun + Vector2(0, 41 if sun.y < size.y-60 else -41), "E  " + _word("anchor"), 15, GOLD)

func _draw() -> void:
	if run == null:
		return
	for i in 4:
		var delta := Vector2(1 if i%2 == 0 else -1, 1 if i<2 else -1)
		var origin := Vector2(14 if i%2 == 0 else size.x-14, 14 if i<2 else size.y-14)
		_rule(origin, origin + Vector2(232,0)*delta)
		_rule(origin, origin + Vector2(0,144)*delta)
		_diamond(origin, 5.0, BRASS, GOLD)
		draw_line(origin + Vector2(0,16)*delta, origin + Vector2(16,0)*delta, BRASS, 1, true)
	_header()
	_vitals()
	_score()
	_guidance()
	if suspended:
		draw_rect(Rect2(Vector2.ZERO, size), Color("060914bd"))
		_plate(size * 0.5, 200, 91)
		_text(size * 0.5 - Vector2(0,39), _word("paused"), 28, PAPER, true)
		_text(size * 0.5 + Vector2(0,10), _word("continue"), 18, GOLD)
		_text(size * 0.5 + Vector2(0,49), _word("language"), 16, TEAL)

extends RefCounted
## The brasswork is drawn at native canvas resolution, in card-local coordinates.
## The same arch outline is used for the painting and for mouse selection.

const GLOW := preload("res://assets/sprites/particle_soft_glow.png")
const BRONZE := Color("805023")
const BRASS := Color("c7954b")
const LIGHT := Color("ffdf91")
const INK := Color("0b1121")
const HUB := Vector2(0, -90)
const GLASS := {
	"prism_splitter": Color("60e8cf"), "quicksilver_tether": Color("87daff"),
	"resonant_chime": Color("ffa478"), "gravity_recall": Color("a496ef"),
	"chrono_shard": Color("5adbe4"), "twin_pendulum": Color("d095df"),
	"vesper_mines": Color("ffc35d"), "stained_aegis": Color("43d6b2"),
	"overclocked_spring": Color("ff7160"), "repair": Color("ffe4b1"),
	"tempo": Color("ff9771"), "heart": Color("ee8e99"),
}
const ICONS := {
	"prism_splitter": preload("res://assets/ui/relic_prism_splitter.png"),
	"quicksilver_tether": preload("res://assets/ui/relic_quicksilver_tether.png"),
	"resonant_chime": preload("res://assets/ui/relic_resonant_chime.png"),
	"gravity_recall": preload("res://assets/ui/relic_gravity_recall.png"),
	"chrono_shard": preload("res://assets/ui/relic_chrono_shard.png"),
	"twin_pendulum": preload("res://assets/ui/relic_twin_pendulum.png"),
	"vesper_mines": preload("res://assets/ui/relic_vesper_mines.png"),
	"stained_aegis": preload("res://assets/ui/relic_stained_aegis.png"),
	"overclocked_spring": preload("res://assets/ui/relic_overclocked_spring.png"),
	"repair": preload("res://assets/ui/ui_heart_full.png"),
	"tempo": preload("res://assets/ui/ui_dash_pip.png"),
	"heart": preload("res://assets/ui/ui_heart_full.png"),
}

static func arch(inset := 0.0) -> PackedVector2Array:
	var crown := Vector2(0, -230 + inset)
	var edge := Vector2(142 - inset, -66)
	var path := PackedVector2Array([crown])
	for i in range(1, 22):
		path.append(crown.bezier_interpolate(crown + Vector2(59, 27),
			edge + Vector2(0, -110), edge, i / 21.0))
	path.append(Vector2(edge.x, 181 - inset))
	path.append(Vector2(116 - inset, 207 - inset))
	path.append(Vector2(50, 207 - inset))
	path.append(Vector2(31, 216 - inset))
	path.append(Vector2(0, 227 - inset))
	for i in range(path.size() - 2, -1, -1):
		path.append(path[i] * Vector2(-1, 1))
	return path

static var _web := OS.has_feature("web")

static func facet(c: CanvasItem, points: PackedVector2Array, tint: Color) -> void:
	# Three- and four-vertex panes can share the WebGL primitive batch.
	if _web:
		var colors := PackedColorArray()
		colors.resize(points.size())
		colors.fill(tint)
		c.draw_primitive(points, colors, PackedVector2Array())
	else:
		c.draw_colored_polygon(points, tint)

static func jewel(c: CanvasItem, p: Vector2, h: float, tint: Color, aspect := 0.62) -> void:
	var a := p + Vector2.UP * h
	var b := p + Vector2.RIGHT * h * aspect
	var d := p + Vector2.DOWN * h
	var e := p + Vector2.LEFT * h * aspect
	facet(c, [a,b,d,e], tint.darkened(0.58))
	facet(c, [a,p,e], tint.lightened(0.47))
	facet(c, [a,b,p], tint)
	facet(c, [d,e,p], tint.darkened(0.17))
	c.draw_polyline(PackedVector2Array([a,b,d,e,a]), LIGHT, 1.0, true)

static func glow(c: CanvasItem, p: Vector2, extent: Vector2, tint: Color) -> void:
	c.draw_texture_rect(GLOW, Rect2(p - extent * 0.5, extent), false, tint)

static func _rose(c: CanvasItem, accent: Color, light: float) -> void:
	# Twenty-four paired lancets. Each pair shares a thin metal leading.
	for i in 24:
		var axis := Vector2.from_angle(TAU * i / 24)
		var next := axis.rotated(PI / 24)
		var prev := axis.rotated(-PI / 24)
		var tip := HUB + axis * (119 if i % 6 == 0 and i != 6 else (98 if i % 2 == 0 else 86))
		var root := HUB + axis * 50
		var left := HUB + prev * 73
		var right := HUB + next * 73
		var glass := INK.lerp(accent, (0.54 if i % 2 == 0 else 0.29) + light * 0.17)
		facet(c, [tip, left, root], glass)
		facet(c, [tip, root, right], glass.darkened(0.34))
		c.draw_polyline(PackedVector2Array([left, tip, right]), Color(BRASS, 0.8), 1.0, true)
		c.draw_line(left, right, BRONZE, 1.0, true)
		if i % 2 == 0:
			c.draw_circle(HUB + axis * 82, 1.55, LIGHT)
	for r in [68, 72, 88, 106]:
		c.draw_arc(HUB, r, 0, TAU, 108, Color(BRASS, 0.49 if r >= 88 else 0.91), 1, true)
	var marks := PackedVector2Array()
	var colors := PackedColorArray()
	for i in 48:
		var axis := Vector2.from_angle(i * TAU / 48)
		var p := HUB + axis * 91
		var end := HUB + axis * (102 if i % 4 == 0 else 95)
		var ink := Color(LIGHT, 0.63 if i % 4 == 0 else 0.36)
		if _web:
			marks.append(p)
			marks.append(end)
			colors.append(ink)
		else:
			c.draw_line(p,end,ink,1.0,true)
	if _web:
		c.draw_multiline_colors(marks,colors,1.0,true)

static func _pillar(c: CanvasItem, side: int, accent: Color, lit: Color) -> void:
	var x := 137.0 * side
	# Buttresses and slender columns supporting the vaulted top.
	var peak := Vector2(x, -127)
	var inside := Vector2(x - side * 16, -117)
	var rim := Vector2(x + side * 6, -30)
	facet(c, [inside, peak, rim, Vector2(x - 16 * side, -30)], INK)
	c.draw_polyline(PackedVector2Array([inside, peak, rim]), BRASS, 1.6, true)
	c.draw_line(peak, Vector2(x, 181), BRONZE, 7, true)
	c.draw_line(peak, Vector2(x, 181), lit, 2, true)
	c.draw_line(inside, Vector2(x - side * 16, -6), BRONZE, 1, true)
	c.draw_line(Vector2(x - side * 8, -59), Vector2(x - side * 8, 175), Color(BRASS, 0.6), 1, true)
	for y in [-49, 162]:
		for offset in [-4, 0, 4]:
			var w := 8.0 if offset == 0 else 5.5
			c.draw_line(Vector2(x - w, y + offset), Vector2(x + w, y + offset), lit, 1.6, true)
	jewel(c, peak, 15.0, accent, 0.45)
	jewel(c, Vector2(x, 55), 14, accent, 0.44)
	jewel(c, Vector2(x - side * 19, 183), 6, LIGHT)

static func _insignia(c: CanvasItem, id: String, accent: Color) -> void:
	# Endless choices get a radial dial of their own. The small HUD emblems
	# stay at native resolution inside it instead of being enlarged.
	c.draw_circle(HUB, 61.0, BRASS, false, 3.0, true)
	c.draw_circle(HUB, 58.0, LIGHT, false, 1.0, true)
	for i in 24:
		var ray := Vector2.from_angle(i * TAU / 24)
		var p := HUB + ray * 56
		var inner := HUB + ray.rotated(PI / 24) * 31
		var pane := PackedVector2Array([HUB,p,inner,HUB+ray.rotated(PI/12)*56])
		c.draw_colored_polygon(pane, accent.darkened(0.59 if i % 2 == 0 else 0.71))
		c.draw_line(p, inner, BRASS, 1.0, true)
		if i % 6 == 0:
			jewel(c, HUB + ray * 59, 6.0, accent, 0.78)
	glow(c, HUB, Vector2(138,138), Color(accent,0.45))
	var icon: Texture2D = ICONS[id]
	match id:
		"heart":
			c.draw_texture_rect(icon, Rect2(HUB - Vector2(32,29), Vector2(64,64)), false)
			for y in [-34,34]:
				jewel(c, HUB + Vector2(0,y), 10, accent)
		"repair":
			for side in [-1,1]:
				var pos := HUB + Vector2(20 * side, side * 9)
				c.draw_texture_rect(icon, Rect2(pos - Vector2(26,26), Vector2(52,52)), false)
		"tempo":
			for offset in [18, 0, -18]:
				var pos := HUB + Vector2(0,offset)
				c.draw_texture_rect(icon, Rect2(pos - Vector2(24,24), Vector2(48,48)), false)

static func draw_card(c: CanvasItem, id: String, light: float) -> void:
	var accent: Color = GLASS[id]
	var lit := BRASS.lerp(LIGHT, light)
	var outline := arch()
	if light > 0.0:
		glow(c, Vector2.ZERO, Vector2(520, 740), Color(accent, 0.35 * light))
		for i in 4:
			c.draw_polyline(outline, Color(LIGHT, light * 0.10), 9.0 + i * 5.0, true)
	c.draw_colored_polygon(outline, INK)
	c.draw_polyline(outline, Color("4a2c1c"), 8, true)
	c.draw_polyline(outline, lit, 4, true)
	c.draw_polyline(outline, Color("ffe8af"), 1.2, true)
	c.draw_polyline(arch(6), BRASS, 1.4, true)
	c.draw_polyline(arch(10), Color(lit, 0.48), 1.0, true)
	c.draw_colored_polygon(arch(11), Color("121b30").lerp(accent, 0.033 + 0.04 * light))
	glow(c, HUB, Vector2(348, 316), Color(accent, 0.32 + 0.09 * light))
	_rose(c, accent, light)
	for s in [-1, 1]:
		_pillar(c, s, accent, lit)
		for i in 3:
			var a := Vector2(27, 174 + 7 * i)
			var b := Vector2(78 - 8 * i, 192)
			var d := Vector2(126, 159 + 5 * i)
			c.draw_polyline(PackedVector2Array([a * Vector2(s, 1), b * Vector2(s, 1),
				d * Vector2(s, 1)]), Color(lit, 0.58), 1.0, true)
		c.draw_line(Vector2(19 * s, 62), Vector2(106 * s, 62), lit, 1.0, true)
		c.draw_line(Vector2(7 * s, 66), Vector2(69 * s, 66), Color(BRASS, 0.59), 1.0, true)
		jewel(c, Vector2(108 * s, 62), 3, accent)
		jewel(c, Vector2(12 * s, 62), 3, LIGHT)
	jewel(c, Vector2(0, 62), 7, accent)
	jewel(c, Vector2(0, -220), 20, accent)
	glow(c, Vector2(0, -220), Vector2(106, 102), Color(accent, 0.46 + light * 0.3))
	jewel(c, Vector2(0, 225), 8, accent)
	c.draw_circle(HUB, 66, INK)
	if id in ["repair","tempo","heart"]:
		_insignia(c, id, accent)
	else:
		c.draw_texture_rect(ICONS[id], Rect2(HUB - Vector2(64,64), Vector2(128,128)), false)
	var key := Vector2(0, 183)
	glow(c, key, Vector2(151, 90), Color(accent, 0.18 + light * 0.31))
	c.draw_circle(key, 22, INK)
	c.draw_circle(key, 22, lit, false, 1.5, true)
	c.draw_circle(key, 18, Color(lit, 0.50), false, 1, true)
	for i in [-1, 1]:
		jewel(c, key + Vector2(23 * i, 0), 4, accent)

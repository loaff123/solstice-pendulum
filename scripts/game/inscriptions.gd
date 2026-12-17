extends Node2D
## Floating inscriptions use world positions so impacts follow camera motion.
var words: Array[Dictionary] = []

func _ready() -> void:
	z_index = 31

func add(at: Vector2, number: int, emphasis := "") -> void:
	var pin := at + Vector2(0,-49 if at.y > -325 else 49)
	if emphasis == "armor_break":
		pin = Vector2(0, -145)
	# Compare against the position on screen now, not the impact position.
	# All entries rise at the same rate, so spacing survives the animation.
	var pitch := 51.0
	var base := pin
	for slot in 8:
		var clear := true
		for word in words:
			var wide: bool = emphasis != "" or word.emphasis != ""
			var rise: float = word.age * 55.0 / 0.82
			if word.age < 0.64 and absf(word.pos.x-pin.x) < (137 if wide else 72) and absf(word.pos.y-rise-pin.y) < pitch:
				clear = false
				break
		if clear:
			break
		var shift := 140.0 if base.x < 240 else -140.0
		pin = base + Vector2(shift if slot%2 == 0 else 0.0,
			floorf((slot+1)/2.0) * pitch * (1 if base.y < -192 else -1))
	words.append({"pos":pin,"number":number,"emphasis":emphasis,"age":0.0})
	queue_redraw()

func advance(dt: float) -> void:
	for i in range(words.size()-1,-1,-1):
		words[i].age += dt
		if words[i].age >= 0.82:
			words.remove_at(i)
	if not words.is_empty() or dt > 0.0:
		queue_redraw()

func _draw() -> void:
	for word in words:
		var u: float = word.age / 0.82
		var bold: bool = word.emphasis != ""
		var label := str(word.number) if word.number > 0 else ""
		if bold:
			label = Localization.get_text(word.emphasis) + (" " + label if not label.is_empty() else "")
		var font := Localization.serif if bold else Localization.sans
		var height := roundi((34 if bold else 25) * (1.0 + 0.18 * sin(minf(u*10,PI))))
		var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, height).x
		var pos: Vector2 = word.pos - Vector2(width * 0.5, u * 55.0)
		pos.y = clampf(pos.y, -339, 419)
		var tint := Color("ffb45e") if bold else Color("fff7d6")
		var alpha := 1.0 - smoothstep(0.49,1.0,u)
		draw_string_outline(font, pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, height, 8, Color(Color("190e22"), alpha))
		draw_string(font, pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, height, Color(tint,alpha))

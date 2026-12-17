extends Node2D
## Keep visual nodes separate from the run's per-weapon hit and recall state.
const Run := preload("res://scripts/game/pendulum_run.gd")
var run: Run
var orbs: Array[Sprite2D] = []
var lights: Array[Sprite2D] = []
var lines: Array[Line2D] = []
var echo_sprites: Array[Sprite2D] = []
var sigils: Array[Sprite2D] = []

func _sync_sun(i: int, sun: Run.Sun, t: float) -> void:
	if orbs.size() <= i:
		lines.append(VfxManager.tether(self))
		lights.append(VfxManager.glow(self,sun.ball,126,Color(1.29,0.84,0.20,0.38),0))
		orbs.append(VfxManager.sprite(self,"sun_pendulum",sun.ball,42,7))
	var returning := sun.state == Run.State.RECALLING
	var energized := sun.charged or run.solar_left > 0.0
	var orbit := sun.state == Run.State.ORBITING
	var hot := sun.state in [Run.State.ANCHORED,Run.State.FLYING] and "quicksilver_tether" in run.relics
	var power := 1.13 + 0.12 * sin(9 * t) + (0.35 if energized or returning else 0.0)
	var disk := orbs[i]
	disk.position = sun.ball
	disk.rotation = t * 1.75
	disk.z_index = 5 if orbit and not run.aiming and sun.ball.y < run.player.y else 7
	disk.modulate = Color(minf(1.18,power), minf(1.13,power), 1.0)
	lights[i].position = sun.ball
	lights[i].scale = Vector2.ONE * power * (0.74 if orbit else 1.04)
	var span := sun.ball.distance_to(run.player)
	var tether := lines[i]
	tether.visible = span > 0.1
	tether.width = 12.0 if orbit else (27.0 if hot else 21.0)
	tether.points = PackedVector2Array([run.player, sun.ball])
	tether.material.set_shader_parameter("clock", -t if returning else t)
	tether.material.set_shader_parameter("span", span)
	tether.material.set_shader_parameter("energy_boost", 1.0 if returning or energized or hot else 0.1)

func sync() -> void:
	var t := run.clock
	for i in run.suns.size():
		_sync_sun(i,run.suns[i],t)
	for i in maxi(echo_sprites.size(),run.echoes.size()):
		if i >= echo_sprites.size():
			var disk := VfxManager.sprite(self,"echo_pendulum",Vector2.ZERO,39,7)
			VfxManager.glow(disk,Vector2.ZERO,207,Color(0.3,1.36,1.19,0.34),-7)
			echo_sprites.append(disk)
		echo_sprites[i].visible = i < run.echoes.size()
		if echo_sprites[i].visible:
			echo_sprites[i].position = run.echoes[i].ball
			echo_sprites[i].rotation = -t * 2.2
	for i in maxi(sigils.size(),run.mines.size()):
		if i >= sigils.size():
			var mine := VfxManager.sprite(self,"vesper_mine",Vector2.ZERO,37,1)
			VfxManager.glow(mine, Vector2.ZERO, 136, Color(1.4,0.68,0.15,0.27),-1)
			sigils.append(mine)
		sigils[i].visible = i < run.mines.size()
		if sigils[i].visible:
			sigils[i].position = run.mines[i]
			sigils[i].rotation = t * 0.84
	queue_redraw()

func _draw() -> void:
	var t := run.clock
	if run.aegis:
		var p := run.player
		for i in 12:
			var angle := i * TAU/12 + t * 0.57
			var tip := p + Vector2.from_angle(angle) * 49
			var left := p + Vector2.from_angle(angle + PI/12) * 39
			var right := p + Vector2.from_angle(angle - PI/12) * 39
			draw_colored_polygon([left,tip,right],Color("45cabc7b") if i%2 else Color("b5fff68a"))
			draw_polyline([left,tip,right],Color("ffdf91c9"),1.6,true)
		draw_arc(p,49,0,TAU,72,Color(0.55,1.62,1.45,0.73),1.8,true)
	for sun in run.suns:
		if sun.state == Run.State.RECALLING and "gravity_recall" in run.relics:
			for i in 3:
				var path := PackedVector2Array()
				for j in 36:
					var a := j/35.0
					path.append(sun.ball + Vector2.from_angle(a*2.3 + i*TAU/3 - t*16) * (22+143*a))
				draw_polyline(path, Color(0.47,1.4,1.19,0.55), 2.5,true)
		elif sun.state in [Run.State.FLYING, Run.State.ANCHORED] and "quicksilver_tether" in run.relics:
			var path := PackedVector2Array()
			for i in 32:
				var p := run.player.lerp(sun.ball, i/31.0)
				path.append(p + sun.ball.direction_to(run.player).orthogonal() * sin(i*2.6+t*46)*7.0)
			draw_polyline(path,Color(1.4,1.22,0.68,0.65),1.6,true)

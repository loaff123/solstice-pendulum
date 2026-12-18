extends Node2D
## Orrery built in layers. The clock numerals stand still while the escapement,
## rose, eccentric planetary tracks and tether all advance at different rates.
const ECLIPSE := preload("res://shaders/title_eclipse.gdshader")
const ENAMEL := preload("res://scripts/ui/reliquary.gd")
const BRASS := Color("c99a49")
const GOLD := Color("ffe09d")
const PALE := Color("fff7d6")
const MINT := Color("7bf2e3")
const AUBURN := Color("c93847")
const ROSE_COLORS := [Color("d49143"), Color("268b8b"), Color("25687c"), Color("ad4351")]
const RADIUS := 193.0
var _outer: Sprite2D
var _inner: Sprite2D
var _umbra: Sprite2D
var _sun: Sprite2D
var _aura: Sprite2D
var _tether: Line2D
var _hub: Node2D
var _starfield: Node2D
var _tracery := Node2D.new()
var _ticks := Node2D.new()
var _motes := PackedVector3Array()
var _clock := 0.0
var _bearing := 0.0
var _size := Vector2.ZERO

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 474012
	for i in 235:
		_motes.append(Vector3(rng.randf(),rng.randf(),rng.randf_range(0.22,1.0)))
	_outer = VfxManager.sprite(self,"gear_ring_outer",Vector2.ZERO,930,-7)
	_inner = VfxManager.sprite(self,"gear_ring_inner",Vector2.ZERO,756,-6)
	_outer.modulate = Color("837c87")
	_inner.modulate = Color("c7b9aa")
	VfxManager.sprite(self,"arena_floor_dial",Vector2.ZERO,616,-5)
	VfxManager.glow(self,Vector2.ZERO,689,Color(0.07,0.64,0.74,0.22),-4)
	_umbra = VfxManager.sprite(self,"particle_soft_glow",Vector2.ZERO,236,3)
	_umbra.material = VfxManager.make_material(ECLIPSE)
	_tether = VfxManager.tether(self)
	_tether.z_index = 2
	_tether.width = 25
	_tether.material.set_shader_parameter("span",RADIUS)
	_tether.material.set_shader_parameter("energy_boost",0.26)
	_sun = VfxManager.sprite(self,"sun_pendulum",Vector2.ZERO,96,6)
	_aura = VfxManager.glow(self,Vector2.ZERO,238,Color(1.42,0.69,0.16,0.55),5)
	_hub = Node2D.new()
	_hub.z_index = 4
	add_child(_hub)
	_hub.draw.connect(_axle)
	_starfield = Node2D.new()
	_starfield.z_index = 7
	add_child(_starfield)
	_starfield.draw.connect(_dust)
	# Keep the 24 lancets and chapter scale on retained canvases. Only the
	# rotation changes, so WebGL can reuse their vertex buffers.
	_tracery.z_index = -2
	add_child(_tracery)
	_tracery.draw.connect(_rose)
	_ticks.z_index = -1
	add_child(_ticks)
	_ticks.draw.connect(_scale_marks)

func advance(t: float, extent: Vector2) -> void:
	_size = extent
	position = Vector2(extent.x*0.717,extent.y*0.5).round()
	_clock = t
	_outer.rotation = -0.019 * t
	_inner.rotation = 0.032 * t
	_tracery.rotation = 0.023 * t
	_bearing = 0.32 + 0.29 * t + 0.12 * sin(t * 0.61)
	_sun.position = Vector2.from_angle(_bearing) * RADIUS
	_sun.rotation = -0.62*t
	_sun.modulate = Color(1.21,1.08,1.0)
	_aura.position = _sun.position
	_aura.modulate.a = 0.62 + 0.1*sin(t*3.0)
	_umbra.material.set_shader_parameter("clock",t)
	_tether.points = PackedVector2Array([Vector2.ZERO,_sun.position])
	_tether.material.set_shader_parameter("clock",t*0.73)
	_hub.queue_redraw()
	_starfield.queue_redraw()
	queue_redraw()

func _dust() -> void:
	for mote in _motes:
		var f := mote.z
		var p := Vector2(mote.x*_size.x+sin(2.0*mote.y+_clock*0.25)*20,
			wrapf(mote.y*_size.y-(5.0+f*11.0)*_clock,0,_size.y))-position
		var opacity := (0.66+0.31*sin(mote.x*450.0+_clock*2.3)) * f
		if p.length() < 296:
			opacity *= 0.54
		var light := Color(1.51,1.12,0.5,opacity)
		VfxManager.dot(_starfield,p,1.65*f,light)
		if f > 0.71:
			ENAMEL.glow(_starfield,p,Vector2(25,25),Color(1.24,0.61,0.11,opacity*0.41))

func _axle() -> void:
	# Gold gnomon and the astral pin float in the dark center of the umbra.
	var hub := Vector2(-5,5)
	for i in 8:
		var dir := Vector2.from_angle(i*PI/4)
		var normal := dir.orthogonal()
		var tip := hub + dir * (27 if i%2 == 0 else 14)
		_hub.draw_colored_polygon([hub,tip,hub+dir*5+normal*3],GOLD)
		_hub.draw_colored_polygon([hub,tip,hub+dir*5-normal*3],BRASS)
	_hub.draw_circle(hub,9,Color("131725"))
	_hub.draw_circle(hub,9,GOLD,false,1.2,true)
	ENAMEL.jewel(_hub,hub,6,MINT)
	for r in [36.0,39.0]:
		_hub.draw_arc(hub,r,0,TAU,88,Color(BRASS,0.56),1,true)
	for i in 12:
		var axis := Vector2.from_angle(i*TAU/12 + _clock*0.058)
		_hub.draw_line(hub+axis*34,hub+axis*41,BRASS,1.55,true)

func _rose() -> void:
	# Radial casements repeat at half-hour intervals. Unequal pane lengths
	# leave space for the planets and keep the orbital scale legible.
	for i in 24:
		var dir := Vector2.from_angle(i*TAU/24)
		var major := i % 2 == 0
		var reach := 169.0 if major else 139.0
		var apex := dir*reach
		var foot := dir*66.0
		var knee := dir*105.0
		var left := dir.rotated(-PI/24)*119.0
		var right := dir.rotated(PI/24)*119.0
		var tint: Color = ROSE_COLORS[i%4]
		var lit := 0.06 * cos(i*PI/6)
		_tracery.draw_colored_polygon([foot,left,knee], tint.darkened(0.39))
		_tracery.draw_colored_polygon([foot,knee,right], tint.darkened(0.64))
		_tracery.draw_colored_polygon([knee,left,apex], tint.lightened(0.15+lit))
		_tracery.draw_colored_polygon([knee,apex,right], tint.darkened(0.14+lit))
		_tracery.draw_polyline([foot,left,apex,right,foot],Color("100e19"),4.0,true)
		_tracery.draw_polyline([foot,left,apex,right,foot],BRASS,1.1,true)
		_tracery.draw_polyline([left,knee,right],Color(GOLD,0.75),1.0,true)
		_tracery.draw_line(knee+dir*9,apex-dir*9,Color(GOLD,0.71),1.0,true)
		if major:
			_tracery.draw_circle(apex,4.1,BRASS)
			_tracery.draw_circle(apex,2.5,PALE)
			_tracery.draw_line(apex,apex+dir*11,BRASS,1.2,true)
		else:
			_tracery.draw_circle(apex+dir*10,2.1,BRASS)
	for r in [73,79,154,158]:
		_tracery.draw_arc(Vector2.ZERO,r,0,TAU,128,Color(GOLD,0.36),1.1,true)

func _planet(angle: float, tint: Color, radius: float) -> void:
	var point := Vector2.from_angle(angle)*RADIUS
	draw_circle(point,radius+4,Color("0b0f1a"))
	draw_circle(point,radius+4,BRASS,false,1.35,true)
	draw_circle(point,radius,tint.darkened(0.39))
	draw_circle(point,radius,GOLD,false,1.4,true)
	ENAMEL.glow(self,point-Vector2.ONE*radius*0.27,Vector2.ONE*radius*3,Color(tint,0.66))
	draw_arc(point,radius*0.71,PI,PI*1.46,12,PALE,1.4,true)

func _scale_marks() -> void:
	for i in 96:
		var d := Vector2.from_angle(TAU*i/96)
		_ticks.draw_line(d*182,d*(174 if i%4 == 0 else 179),Color(GOLD,0.67),1,true)
	for r in [184,193,202]:
		_ticks.draw_arc(Vector2.ZERO,r,0,TAU,196,Color(BRASS,0.67),1.1,true)

func _draw() -> void:
	_planet(3.48-_clock*0.105,MINT,11)
	_planet(5.08+_clock*0.084,AUBURN,7)
	# Swept amber arc behind the moving pendulum.
	for i in 64:
		var u := i/64.0
		var p := Vector2.from_angle(_bearing - u*1.6)*RADIUS
		VfxManager.dot(self,p,2.3*(1.0-u),Color(1.5,0.94,0.27,1.0-u))
	for i in 42:
		var phase := fposmod(0.061*i+_clock*0.37,1.0)
		var offset := sin(i*72.4)*phase*35.0
		var p := Vector2.from_angle(_bearing-phase*0.93)*(RADIUS+offset)
		VfxManager.dot(self,p,2.1*(1.0-phase),Color(1.68,1.26,0.42,1.0-phase))
	draw_arc(_sun.position,43,0,TAU,88,Color(GOLD,0.58),1.1,true)
	for i in 12:
		var ray := Vector2.from_angle(i*TAU/12+0.19*_clock)
		draw_line(_sun.position+ray*43,_sun.position+ray*(56 if i%3 == 0 else 49),GOLD,1.45,true)

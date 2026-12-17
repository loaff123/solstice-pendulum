extends Control
## Brass and glass drawn at viewport resolution. All measurements are relative
## to the centre of the panel so it keeps its proportions on wider displays.
const Glass := preload("res://scripts/ui/reliquary.gd")
const SUN := preload("res://assets/sprites/sun_pendulum.png")
const INK := Color("0b0f1a")
const SLATE := Color("19263e")
const BASE := Color("11192b")
const BRONZE := Color("8b6224")
const BRASS := Color("c99a49")
const PALE := Color("e8c67b")
const GOLD := Color("ffe08b")
const IVORY := Color("f4ede0")
const TEAL := Color("7bf2e3")
const RUBY := Color("f25c66")

func _letter(at: Vector2, value: String, point_size: int, limit: float, tint: Color,
		display := false, left := false) -> void:
	var font: Font = Localization.serif if display else Localization.sans
	var width := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, point_size).x
	while width > limit and point_size > 12:
		point_size -= 1
		width = font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, point_size).x
	if not left:
		at.x -= width * 0.5
	at.y += (font.get_ascent(point_size) - font.get_descent(point_size)) * 0.5
	at = at.round()
	draw_string_outline(font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, point_size, 4, Color("070b16cf"))
	draw_string(font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, point_size, tint)

func _inlay(p: Vector2, radius: float, accent: Color) -> void:
	Glass.jewel(self,p,radius,accent)

func _glow(p: Vector2, w: float, h: float, accent: Color, alpha: float) -> void:
	Glass.glow(self,p,Vector2(w,h),Color(accent,alpha))

func _panel_shape(w: float, crown: float, foot: float, inset: float) -> PackedVector2Array:
	var path := PackedVector2Array()
	var apex := Vector2(0,crown-16+inset)
	var corner := Vector2(w-29-inset,crown+39+inset)
	for i in 25:
		path.append(apex.bezier_interpolate(apex+Vector2(w*0.32,19),
			corner-Vector2(w*0.44,1),corner,i/24.0))
	path.append(Vector2(w-inset,crown+69+inset))
	path.append(Vector2(w-inset,foot-32-inset))
	path.append(Vector2(w-32-inset,foot-inset))
	path.append(Vector2(67,foot-inset))
	path.append(Vector2(0,foot+12-inset))
	for i in range(path.size()-2,-1,-1):
		path.append(path[i]*Vector2(-1,1))
	return path

func _column(x: float, top: float, foot: float, hue: Color, narrow_base: bool) -> void:
	var side := signf(x)
	var cap := Vector2(x,top+50)
	var base := Vector2(x,foot-27)
	# Fluted columns with bright edges, dark brass grooves and paired collars.
	draw_line(cap,base,INK,13,true)
	draw_line(cap,base,BRONZE,8,true)
	draw_line(cap,base,Color("56361c"),4,true)
	for i in [-1,1]:
		var dx := Vector2(i*3*side,0)
		draw_line(cap+dx,base+dx,PALE if i==1 else BRASS,1.5,true)
	for level in [top+94,foot-57]:
		for d in [-5,0,5]:
			var r := 11.0 if d==0 else 8.0
			draw_line(Vector2(x-r,level+d), Vector2(x+r,level+d),PALE if d==0 else BRASS,2,true)
	_inlay(cap,19,hue)
	_inlay(base,14,hue)
	var jewel := Vector2(x,roundf((cap.y+base.y)*0.5))
	_glow(jewel,75,105,hue,0.19)
	_inlay(jewel,23,BRONZE)
	_inlay(jewel,13,hue)
	for y in [-1,1]:
		_inlay(jewel+Vector2(0,30*y),4,GOLD)
	# Triangular glass panes at the column capitals and stepped bases.
	for sign_y in [-1,1]:
		var start := cap if sign_y==-1 else base
		var normal := Vector2(-side,-sign_y)
		if narrow_base and sign_y==1:
			# Leave the full width free for the three victory actions.
			start += normal*Vector2(9,0)
			normal *= Vector2(0.39,0.88)
		for i in 3:
			var a := start+normal*Vector2(17,17)
			var b := start+normal*Vector2(21+i*15,64-i*12)
			var c := start+normal*Vector2(36+i*15,52-i*12)
			draw_colored_polygon([a,b,c],SLATE.lerp(hue,0.30 if i%2==0 else 0.13))
			draw_polyline([a,b,c,a],Color(BRASS,0.84),1,true)

func _crest(kind: String, center: Vector2, accent: Color) -> void:
	_glow(center,270,185,accent,0.23)
	# Gold-beaded astrolabe with twelve faceted rays and a lacquer inner dial.
	for i in 12:
		var ray := Vector2.from_angle(TAU*i/12)
		var tip := center+ray*(53 if i%3==0 else 46)
		var a := center+ray.rotated(PI/12)*32
		var b := center+ray.rotated(-PI/12)*32
		var p := center+ray*34
		draw_colored_polygon([tip,a,p],accent.darkened(0.21))
		draw_colored_polygon([tip,b,p],accent.darkened(0.56))
		draw_polyline([a,tip,b],PALE,1,true)
	draw_circle(center,38,INK,true,-1,true)
	draw_circle(center,37,BRASS,false,3,true)
	draw_circle(center,36,GOLD,false,1,true)
	draw_circle(center,30,BRONZE,false,1,true)
	for i in 36:
		var ray := Vector2.from_angle(TAU*i/36)
		draw_circle(center+ray*33,1.6 if i%3==0 else 0.75,PALE,true,-1,true)
	_glow(center,83,83,accent,0.40)
	match kind:
		"victory":
			draw_texture_rect(SUN,Rect2(center-Vector2(31,31),Vector2(62,62)),false)
		"defeat":
			# An eclipsed, rim-lit disc.
			draw_circle(center,20,RUBY,true,-1,true)
			draw_circle(center,20,PALE,false,1.4,true)
			draw_circle(center+Vector2(6,-4),18,INK,true,-1,true)
			draw_arc(center+Vector2(6,-4),18,-1.4,0.65,24,BRASS,1.3,true)
			_inlay(center+Vector2(8,-6),8,GOLD)
			_inlay(center+Vector2(-2,1),3,RUBY)
		"pause":
			for x in [-7,7]:
				var p := center+Vector2(x,0)
				draw_line(p+Vector2.UP*15,p+Vector2.DOWN*15,BRONZE,8,true)
				draw_line(p+Vector2.UP*14,p+Vector2.DOWN*14,PALE,6,true)
				draw_line(p+Vector2(-1,-14),p+Vector2(-1,14),IVORY,2,true)
		"settings":
			for i in range(-1,2):
				var p := center+Vector2(i*11,0)
				draw_line(p-Vector2(0,13),p+Vector2(0,13),PALE,2,true)
				_inlay(p+Vector2(0,[-4,6,0][i+1]),5,TEAL)

func _frame(kind: String, w: float, crown: float, foot: float, hue: Color) -> void:
	var outer := _panel_shape(w,crown,foot,0)
	draw_colored_polygon(outer,INK)
	draw_polyline(outer,Color("07081289"),18,true)
	draw_polyline(outer,Color("53361f"),9,true)
	draw_polyline(outer,BRASS,5,true)
	draw_polyline(outer,Color("ffe6ac"),1.4,true)
	draw_polyline(_panel_shape(w,crown,foot,6),PALE,1.4,true)
	draw_polyline(_panel_shape(w,crown,foot,10),Color(BRASS,0.48),1,true)
	draw_colored_polygon(_panel_shape(w,crown,foot,11),BASE)
	_glow(Vector2(0,crown+47),2*w,202,hue,0.115)
	_glow(Vector2(0,foot-29),2*w,155,BRASS,0.07)
	var vault := _panel_shape(w,crown,foot,15)
	for side in [-1,1]:
		_column((w-4)*side,crown,foot,hue,kind=="victory")
		# Cut each lancet to follow the curved leading on the upper vault.
		for i in range(3,15,2):
			var a := vault[i]*Vector2(side,1)
			var b := vault[i+2]*Vector2(side,1)
			var mid := vault[i+1]*Vector2(side,1)
			var tip := Vector2(a.x*0.93+5*side,crown+46)
			draw_colored_polygon([a,mid,tip],SLATE.lerp(hue,0.34))
			draw_colored_polygon([b,mid,tip],SLATE.lerp(hue,0.14))
			draw_polyline([a,mid,b,tip,a],Color(BRASS,0.78),1,true)
		for i in 3:
			var y := foot-9-i*4
			var x := w-66-i*32
			draw_line(Vector2(43*side,y),Vector2(x*side,y),Color(BRASS,0.64),1,true)
		_inlay(Vector2((w-60)*side,foot-11),5,PALE)
		_inlay(Vector2(26*side,foot+2),4,GOLD)
	_inlay(Vector2(0,foot+7),11,hue)
	_crest(kind,Vector2(0,crown),hue)

func _divider(y: float, span: float, gap: float, accent: Color) -> void:
	for side in [-1,1]:
		var a := Vector2(gap*side,y)
		var b := Vector2(span*side,y)
		draw_line(a,b,Color(BRASS,0.76),1,true)
		for rise in [-5,5]:
			draw_line(a+Vector2(10*side,rise),b,Color(BRASS,0.48),1,true)
		_inlay(a,4,PALE)
		_inlay(b,3,accent)
	if gap < 24:
		_inlay(Vector2(0,y),8,accent)

func _cut(rect: Rect2, inset: float) -> PackedVector2Array:
	var r := rect.grow(-inset)
	var a := r.position
	var b := r.end
	var cut := r.size.y*0.31
	return PackedVector2Array([Vector2(a.x+cut,a.y), Vector2(b.x-cut,a.y),Vector2(b.x,r.get_center().y),
		Vector2(b.x-cut,b.y),Vector2(a.x+cut,b.y),Vector2(a.x,r.get_center().y),Vector2(a.x+cut,a.y)])

func _button(box: Rect2, label: String, focused: bool, primary: bool, toggle: bool) -> void:
	var point := box.get_center()
	var tint := GOLD if primary else TEAL
	var edge := PALE if primary else BRASS
	var face := Color("482b1e") if primary else SLATE
	if focused:
		edge = tint
		face = face.lerp(tint,0.15)
		_glow(point,box.size.x*1.55,134,tint,0.21)
	var outline := _cut(box,0)
	draw_colored_polygon(outline,face)
	draw_polyline(outline,BRONZE if primary else Color("6b4a27"),4,true)
	draw_polyline(outline,edge,1.6 if focused else 1.1,true)
	draw_polyline(_cut(box,4),Color(edge,0.65 if focused else 0.25),1,true)
	if focused or primary:
		_glow(point,box.size.x,box.size.y*1.22,tint,0.15)
	for side in [-1,1]:
		var p := point+Vector2((box.size.x/2-13)*side,0)
		if toggle:
			draw_polyline([p+Vector2(-5*side,-5),p,p+Vector2(-5*side,5)],edge,1.5,true)
		else:
			_inlay(p,6 if focused else 4, tint if focused else BRONZE)
	_letter(point,label,19 if primary else 17,box.size.x-47,GOLD if primary else IVORY,primary)

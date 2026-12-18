extends Control
## Menu typography and goldwork live above the HDR canvas. Glyph origins
## always land on whole pixels, even while the surrounding ornaments move.
const ENAMEL := preload("res://scripts/ui/reliquary.gd")
const BRASS := Color("c99a49")
const LIGHT := Color("ffe09b")
const PAPER := Color("fff6dd")
const INK := Color("0b101e")
const PATINA := Color("7bf2e3")
const COPPER := Color("805323")
const HALF := 182.0
var labels: Array = []:
	set(value):
		labels = value
		_weights.resize(value.size())
		if not value.is_empty():
			_weights[0] = 1.0
		queue_redraw()
var _weights := PackedFloat32Array()
var _time := 0.0
var _web := OS.has_feature("web")

func _axis() -> Vector2:
	return Vector2(size.x*0.244,size.y*0.5).round()

func button_center(index: int) -> Vector2:
	var row := 68.0 if labels.size() == 4 else 59.0
	return _axis()+Vector2(0,20+(index-(labels.size()-1)*0.5)*row)

func hit(point: Vector2) -> int:
	for i in labels.size():
		var p := (point-button_center(i)).abs()
		if p.y <= 24 and p.x + p.y * 0.68 <= HALF + 13:
			return i
	return -1

func advance(dt: float, choice: int, t: float) -> void:
	# Keep the orrery moving independently of the settled Web menu.
	var dirty := not _web
	for i in _weights.size():
		var before := _weights[i]
		_weights[i] = move_toward(_weights[i],1.0 if i == choice else 0.0,dt*7.8)
		dirty = dirty or _weights[i] != before
	if dirty:
		_time = _time + dt if _web else t
		queue_redraw()

func _text(p: Vector2, label: String, font: Font, height: int, ink: Color, limit: float,
		tracking := 0.0, embossed := false) -> void:
	var width := font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,height).x
	var total := width+tracking*(label.length()-1)
	while total > limit and height > 11:
		height -= 1
		width = font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,height).x
		total = width+tracking*(label.length()-1)
	p += Vector2(-total*0.5,(font.get_ascent(height)-font.get_descent(height))*0.5)
	var glyphs := label.length() if tracking > 0 else 1
	for i in glyphs:
		var piece := label[i] if glyphs > 1 else label
		var pos := p.round()
		if embossed:
			draw_string_outline(font,pos+Vector2(0,4),piece,HORIZONTAL_ALIGNMENT_LEFT,-1,height,5,INK)
			draw_string_outline(font,pos+Vector2(0,3),piece,HORIZONTAL_ALIGNMENT_LEFT,-1,height,2,COPPER)
			draw_string(font,pos-Vector2(0,1),piece,HORIZONTAL_ALIGNMENT_LEFT,-1,height,PAPER)
		else:
			draw_string_outline(font,pos,piece,HORIZONTAL_ALIGNMENT_LEFT,-1,height,3,INK)
		draw_string(font,pos,piece,HORIZONTAL_ALIGNMENT_LEFT,-1,height,ink)
		p.x += font.get_string_size(piece,HORIZONTAL_ALIGNMENT_LEFT,-1,height).x+tracking

func _ornament(p: Vector2, span: float, main := false) -> void:
	for side in [-1.0,1.0]:
		var axis := Vector2(side,0)
		var end := p+axis*span
		draw_line(p+axis*11,end,BRASS,1.2,true)
		ENAMEL.facet(self,[p+axis*17,p+axis*49-Vector2(0,2.8),end-axis*22],LIGHT)
		draw_polyline([p+axis*7+Vector2(0,7),p+axis*46+Vector2(0,4),end-axis*10],COPPER,1.0,true)
		for offset in [0,10,17]:
			var n := 7.0 if offset == 0 else 4.4
			draw_polyline([end-axis*(offset+11)+Vector2(0,n), end-axis*offset,
				end-axis*(offset+11)-Vector2(0,n)],BRASS,1.25,true)
		ENAMEL.jewel(self,end,4.3,LIGHT)
	if main:
		for i in 8:
			var ray := Vector2.from_angle(TAU*i/8)
			ENAMEL.facet(self,[p+ray*8+ray.orthogonal()*3,p+ray*(25 if i%2 == 0 else 18),
				p+ray*8-ray.orthogonal()*3],BRASS)
		draw_circle(p,14,INK)
		draw_circle(p,14,LIGHT,false,1.3,true)
		for r in [10.0,18.0]:
			draw_circle(p,r,BRASS,false,1.0,true)
	ENAMEL.glow(self,p,Vector2(89,80),Color(PATINA,0.22+0.05*sin(2*_time)))
	ENAMEL.jewel(self,p,9.0 if main else 7.5,PATINA)

func _masthead() -> void:
	var center := _axis()-Vector2(0,241)
	var zh := Localization.language == "zh"
	var name_zh := "日蚀钟摆"
	var name_en := "SOLSTICE PENDULUM"
	_ornament(center-Vector2(0,68),121,true)
	ENAMEL.glow(self,center,Vector2(601,208),Color("e69c3a43"))
	if zh:
		_text(center,name_zh,Localization.serif,74,LIGHT,398,11.0,true)
		for side in [-1.0,1.0]:
			for notch in [0,11]:
				var tip := center+Vector2(side*(218-notch),0)
				var arm := Vector2(-18*side,0)
				draw_polyline([tip+arm+Vector2.UP*34,tip,tip+arm+Vector2.DOWN*34],BRASS,3.5,true)
				draw_polyline([tip+arm+Vector2.UP*34,tip,tip+arm+Vector2.DOWN*34],LIGHT,1.4,true)
	else:
		_text(center,name_en,Localization.serif,49,LIGHT,501,1.5,true)
	_text(center+Vector2(0,62),name_en if zh else name_zh,Localization.serif,
		18 if zh else 24,PAPER,437,5.0 if zh else 12.0)
	_ornament(center+Vector2(0,92),199)

func _icon(index: int, p: Vector2, tint: Color, wick: float) -> void:
	match index:
		0:
			for i in 8:
				var n := Vector2.from_angle(TAU*i/8+0.27*_time)
				draw_line(p+n*9,p+n*(14 if i%2 == 0 else 12),tint,1.7,true)
			draw_circle(p,6,tint,false,1.8,true)
			ENAMEL.jewel(self,p,4,PAPER)
		1:
			draw_circle(p,10,tint,true,-1,true)
			draw_circle(p+Vector2(4,-3),9,Color("101627"),true,-1,true)
			ENAMEL.jewel(self,p+Vector2(6,-4),4.2,PATINA)
		2:
			draw_circle(p,10,tint,false,1.5,true)
			var course := PackedVector2Array()
			for i in 29:
				course.append(p+Vector2.from_angle(i*TAU/28)*Vector2(5.0,10.0))
			draw_polyline(course,tint,1.25,true)
			draw_line(p-Vector2.RIGHT*10,p+Vector2.RIGHT*10,tint,1.25,true)
		3:
			for i in 3:
				var s := p+Vector2((i-1)*8,0)
				draw_line(s+Vector2.UP*9,s+Vector2.DOWN*9,tint,1.55,true)
				ENAMEL.jewel(self,s+Vector2(0,4 if i%2 else -3),4,tint)
		4:
			draw_polyline([p+Vector2(3,-7),p+Vector2(3,-10),p+Vector2(-9,-10),
				p+Vector2(-9,10),p+Vector2(3,10),p+Vector2(3,7)],tint,1.65,true)
			draw_line(p+Vector2.LEFT*3,p+Vector2.RIGHT*10,tint,1.8,true)
			draw_polyline([p+Vector2(6,-5),p+Vector2(11,0),p+Vector2(6,5)],tint,1.8,true)
	ENAMEL.glow(self,p,Vector2(61,53),Color(tint,0.18*wick))

func _bezel(p: Vector2, w: float, h: float) -> PackedVector2Array:
	return PackedVector2Array([p+Vector2(-w,0),p+Vector2(-w+19,-h),p+Vector2(w-19,-h),
		p+Vector2(w,0),p+Vector2(w-19,h),p+Vector2(-w+19,h),p+Vector2(-w,0)])

func _button(index: int) -> void:
	var p := button_center(index)
	var u := _weights[index]
	var w := HALF + 12*u
	var frame := _bezel(p,w,22)
	var tint := BRASS.lerp(PAPER,u)
	if u > 0.0:
		ENAMEL.glow(self,p,Vector2(648,137),Color(BRASS,0.51*u))
		draw_polyline(frame,Color(BRASS,u*0.22),10.0,true)
	draw_colored_polygon(frame.slice(0,6),Color("101627").lerp(Color("433124"),u))
	ENAMEL.glow(self,p,Vector2(w*1.97,44),Color(LIGHT,0.15*u))
	draw_polyline(frame,COPPER,2.5,true)
	draw_polyline(frame,Color(tint,0.65+0.35*u),1.35,true)
	draw_polyline(_bezel(p,w-6,18),Color(BRASS,0.14+0.59*u),1.0,true)
	for side in [-1.0,1.0]:
		var edge := p+Vector2(w*side,0)
		ENAMEL.jewel(self,edge,5.2+u*3.0,BRASS.lerp(PATINA,u))
		if u > 0.0:
			var tip := edge+Vector2(side*(15.0+sin(_time*3.5)*2.8),0)
			for i in 2:
				draw_polyline([tip+Vector2(side*11,9-i*3),tip,
					tip+Vector2(side*11,-9+i*3)],Color(LIGHT,u),1.5,true)
				tip.x += side*10.0
	_icon(index,p+Vector2(-136,0),BRASS.lerp(LIGHT,u),u)
	for side in [-1,1]:
		draw_line(p+Vector2(side*112,-8),p+Vector2(side*112,8),Color(tint,0.57),1.0,true)
	ENAMEL.jewel(self,p+Vector2(136,0),4.6,BRASS.lerp(LIGHT,u))
	_text(p,Localization.get_text(labels[index]),Localization.serif,21,
		Color("e0d7c5").lerp(PAPER,u),208,2.7 if Localization.language == "zh" else 0.0)

func _records() -> void:
	var p := _axis()+Vector2(0,261)
	var frame := _bezel(p,242,45)
	draw_colored_polygon(frame.slice(0,6),Color("0b101df7"))
	draw_polyline(frame,Color("865f34"),1.5,true)
	draw_polyline(_bezel(p,237,41),Color("b782406d"),1.0,true)
	for side in [-1,1]:
		ENAMEL.jewel(self,p+Vector2(side*241,0),8,PATINA)
		draw_line(p+Vector2(side*71,-16),p+Vector2(side*71,26),COPPER,1.1,true)
		ENAMEL.jewel(self,p+Vector2(side*71,5),4.0,BRASS)
	var caption := p-Vector2(0,45)
	var plaque := _bezel(caption,89,15)
	draw_colored_polygon(plaque.slice(0,6),INK)
	draw_polyline(plaque,BRASS,1.1,true)
	_text(caption,Localization.get_text("records"),Localization.serif,16,LIGHT,139,2 if Localization.language == "zh" else 0)
	for i in 3:
		var key: String = ["best_score","best_wave","victories"][i]
		var value := int(GameState.profile[key])
		var q := p+Vector2((i-1)*141,-8)
		_text(q,Localization.get_text(key),Localization.sans,15,Color("d5c7ae"),123)
		_text(q+Vector2(0,26),str(value) if value > 0 else "—",
			Localization.serif,23,PATINA if value > 0 else PAPER,123)

func _corners() -> void:
	for i in 4:
		var scale_dir := Vector2(1 if i%2 == 0 else -1,1 if i < 2 else -1)
		var p := Vector2(17 if i%2 == 0 else size.x-17,17 if i < 2 else size.y-17)
		for v in [Vector2(172,0),Vector2(0,149)]:
			var end: Vector2 = p+v*scale_dir
			draw_line(p,end,BRASS,1,true)
			ENAMEL.jewel(self,end,3.7,LIGHT)
		for inset in [0,6]:
			var a := p+Vector2(7+inset,63)*scale_dir
			var b := p+Vector2(63,7+inset)*scale_dir
			draw_polyline([a,p+Vector2(7+inset,27+inset)*scale_dir,
				p+Vector2(27+inset,7+inset)*scale_dir,b],BRASS,1,true)
		ENAMEL.jewel(self,p,7,LIGHT,0.81)
		ENAMEL.jewel(self,p+Vector2(16,16)*scale_dir,5,PATINA)

func _draw() -> void:
	var start := _axis().x + 43
	var fade := start + 271
	var soft := Color(INK,0.73)
	draw_polygon([Vector2.ZERO,Vector2(start,0),Vector2(start,size.y),Vector2(0,size.y)],
		[Color(INK,0.29),soft,soft,Color(INK,0.29)])
	draw_polygon([Vector2(start,0),Vector2(fade,0),Vector2(fade,size.y),Vector2(start,size.y)],
		[soft,Color(INK,0),Color(INK,0),soft])
	_masthead()
	for i in labels.size():
		_button(i)
	_records()
	_corners()

extends "res://scripts/ui/panel_brasswork.gd"
## Modal overlay shared by title and arena. The host retains scene ownership
## and forwards events only while open, including when the simulation is paused.
signal action(id: String)

const VOLUMES := ["master_volume","bgm_volume","sfx_volume"]
const TOGGLES := ["shake","language"]
const LABELS := {"language":"language_button","continue":"beyond"}
const TRACK_LEFT := -98.0
const TRACK_WIDTH := 256.0

var mode := ""
var selected := ""
var stats := {}
var _drag := ""
var _items: Dictionary[String,Rect2] = {}

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	GameState.changed.connect(queue_redraw)
	Localization.language_changed.connect(queue_redraw)
	get_window().focus_exited.connect(_release)

func _release() -> void:
	_drag = ""

func open(id: String, report: Dictionary = {}) -> void:
	mode = id
	stats = report.duplicate(true)
	_items.clear()
	_release()
	if mode in ["pause","settings"]:
		var pause_menu := mode == "pause"
		var y := -43.0 if pause_menu else -80.0
		if pause_menu:
			_row(["resume","restart"],-111,242)
		for i in VOLUMES.size():
			_items[VOLUMES[i]] = Rect2(-252,y+i*52-21,504,42)
		_row(TOGGLES,y+191,242)
		_row(["title" if pause_menu else "close"],y+261,288)
	else:
		_row(["continue","retry","title"] if mode == "victory" else ["retry","title"],222,216)
	selected = _items.keys()[0]
	show()
	queue_redraw()

func close() -> void:
	hide()
	_release()
	mode = ""
	selected = ""
	_items.clear()
	stats.clear()

func _center() -> Vector2:
	return (size*0.5).round()

func _row(ids: Array, y: float, width: float) -> void:
	for i in ids.size():
		var x := (i-(ids.size()-1)*0.5)*(width+18.0)
		_items[ids[i]] = Rect2(x-width*0.5,y-23,width,46)

func button_center(id: String) -> Vector2:
	return _center()+_items[id].get_center()

func slider_position(id: String, fraction: float) -> Vector2:
	return _center()+Vector2(TRACK_LEFT+clampf(fraction,0,1)*TRACK_WIDTH,_items[id].get_center().y)

func _hit(point: Vector2) -> String:
	var local := point-_center()
	for id in _items:
		if _items[id].has_point(local):
			return id
	return ""

func _focus(id: String) -> void:
	if not id.is_empty() and selected != id:
		selected = id
		AudioManager.play_sfx("ui_hover")
		queue_redraw()

func _activate(id: String) -> void:
	AudioManager.play_sfx("ui_click")
	match id:
		"shake": GameState.toggle_shake()
		"language": GameState.toggle_language()
		_: action.emit(id)

func _level(id: String, value: float) -> void:
	var fraction := snappedf(clampf(value,0.0,1.0),0.01)
	if not is_equal_approx(fraction,GameState.profile[id]):
		GameState.set_volume(id,fraction)
		queue_redraw()

func _slide(x: float) -> void:
	_level(_drag,(x-_center().x-TRACK_LEFT)/TRACK_WIDTH)

func _step_focus(amount: int) -> void:
	var ids := _items.keys()
	_focus(ids[posmod(ids.find(selected)+amount,ids.size())])

func _nudge(direction: int, fine := false) -> void:
	if selected in VOLUMES:
		_level(selected,float(GameState.profile[selected])+direction*(0.01 if fine else 0.05))
		AudioManager.play_sfx("ui_hover")
	else:
		_step_focus(direction)

func _press(event: InputEventMouseButton) -> void:
	if not event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT and not _drag.is_empty():
			_slide(event.position.x)
			_release()
		return
	var id := _hit(event.position)
	if id.is_empty():
		return
	if event.button_index == MOUSE_BUTTON_LEFT:
		selected = id
		queue_redraw()
		if id in VOLUMES:
			if absf(event.position.x - _center().x - TRACK_LEFT - TRACK_WIDTH/2) <= TRACK_WIDTH/2+14:
				_drag = id
				_slide(event.position.x)
				AudioManager.play_sfx("ui_click")
		else:
			_activate(id)
	elif id in VOLUMES and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		selected = id
		_nudge(1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1)

func handle(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseMotion:
		if _drag.is_empty():
			_focus(_hit(event.position))
		else:
			_slide(event.position.x)
	elif event is InputEventMouseButton:
		_press(event)
	elif event is InputEventKey and event.pressed:
		var key: Key = event.keycode if event.keycode != KEY_NONE else event.physical_keycode
		match key:
			KEY_DOWN,KEY_S: _step_focus(1)
			KEY_UP,KEY_W: _step_focus(-1)
			KEY_TAB: _step_focus(-1 if event.shift_pressed else 1)
			KEY_LEFT,KEY_A: _nudge(-1,event.shift_pressed)
			KEY_RIGHT,KEY_D: _nudge(1,event.shift_pressed)
			KEY_HOME,KEY_END:
				if selected in VOLUMES:
					_level(selected,0.0 if key == KEY_HOME else 1.0)
			KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:
				if not event.echo and selected not in VOLUMES:
					_activate(selected)
			KEY_ESCAPE,KEY_P:
				if not event.echo:
					if mode == "pause":
						_activate("resume")
					elif mode == "settings" and key == KEY_ESCAPE:
						_activate("close")
			KEY_L:
				if not event.echo:
					_activate("language")

func _slider(id: String) -> void:
	var value: float = GameState.profile[id]
	var active := id == selected
	var y := _items[id].get_center().y
	var tint := GOLD if active else TEAL
	var knob := slider_position(id,value)-_center()
	var a := Vector2(TRACK_LEFT,y)
	var b := a+Vector2(TRACK_WIDTH,0)
	var label := Vector2(-220,y)
	if active:
		_glow(Vector2(0,y),602,85,PALE,0.12)
	_inlay(Vector2(-239,y),8 if active else 5,tint)
	_letter(label,Localization.get_text(id),17,106,IVORY,false,true)
	draw_line(a,b,BRONZE,10,true)
	draw_line(a,b,INK,8,true)
	for i in 21:
		var p := a.lerp(b,i/20.0)
		draw_line(p+Vector2(0,6),p+Vector2(0,12 if i%5==0 else 9),PALE if i%5==0 else BRONZE,1,true)
	if value > 0.0:
		draw_line(a,knob,tint.darkened(0.40),6,true)
		draw_line(a-Vector2(0,1),knob-Vector2(0,1),tint,2,true)
	_glow(knob,55,55,tint,0.65 if active else 0.32)
	_inlay(knob,13,BRONZE)
	_inlay(knob,9,tint)
	_letter(Vector2(216,y),"%d%%" % roundi(value*100),18,67,tint,true)

func _settings() -> void:
	var paused := mode == "pause"
	var crown := -269.0 if paused else -228.0
	_frame(mode,312,crown,269 if paused else 232,TEAL)
	_letter(Vector2(0,crown+73),Localization.get_text("paused" if paused else "settings"),34,434,GOLD,true)
	_divider(crown+107,216,16,TEAL)
	_divider(_items["sfx_volume"].get_center().y+42,247,16,TEAL)
	for id in VOLUMES:
		_slider(id)

func _record_badge(accent: Color) -> void:
	var center := Vector2(0,-124)
	_divider(center.y,301,112,accent)
	_glow(center,316,104,GOLD,0.24)
	var box := Rect2(center-Vector2(99,17),Vector2(198,34))
	var outline := _cut(box,0)
	draw_colored_polygon(outline,Color("683919"))
	draw_polyline(outline,PALE,2,true)
	draw_polyline(_cut(box,3),Color(BRASS,0.67),1,true)
	_inlay(center+Vector2(-77,0),7,GOLD)
	_inlay(center+Vector2(77,0),7,GOLD)
	_letter(center,Localization.get_text("new_best"),18,132,GOLD,true)

func _time_label() -> String:
	var seconds := maxi(0,floori(stats.get("elapsed",0.0)))
	var minutes := floori(seconds/60.0)
	return "%02d:%02d" % [minutes,seconds%60]

func _summary() -> void:
	var won := mode == "victory"
	var accent := GOLD if won else RUBY
	_frame(mode,389,-269,272,accent)
	_letter(Vector2(0,-192),Localization.get_text(mode),35,601,GOLD if won else Color("ffa190"),true)
	if stats.get("new_best",false):
		_record_badge(accent)
	else:
		_divider(-124,304,15,accent)
	var labels := ["waves_cleared","final_score","best_chain","perfects","backstabs","elapsed"]
	var values := [str(stats.get("waves_cleared",0)),"%06d" % stats.get("score",0),
		"×%d" % stats.get("peak_chain",1),str(stats.get("perfects",0)),
		str(stats.get("backstabs",0)),_time_label()]
	for side in [-1,1]:
		var point := Vector2(side*110,-17)
		draw_line(point-Vector2(0,67),point+Vector2(0,80),Color(BRASS,0.43),1,true)
		_inlay(point,5,accent)
	for i in labels.size():
		var p := Vector2((i%3-1)*220,-75 if i<3 else 11)
		_letter(p,Localization.get_text(labels[i]),16,196,TEAL)
		if i==1:
			_glow(p+Vector2(0,37),243,121,GOLD,0.15)
		_letter(p+Vector2(0,36),values[i],32 if i==1 else 27,195,GOLD if i==1 else IVORY,true)
	_divider(96,316,54,accent)
	_letter(Vector2(0,96),Localization.get_text("owned"),16,95,PALE,true)
	var ids: Array = stats.get("relics",[])
	if ids.is_empty():
		_letter(Vector2(0,148),"—",22,100,IVORY,true)
	for i in ids.size():
		var point := Vector2((i-(ids.size()-1)*0.5)*68,148)
		_glow(point,90,90,Glass.GLASS[ids[i]],0.33)
		draw_texture_rect(Glass.ICONS[ids[i]],Rect2(point-Vector2(28,28),Vector2(56,56)),false)

func _draw() -> void:
	if mode.is_empty():
		return
	draw_rect(Rect2(Vector2.ZERO,size),Color("070b18bc"))
	draw_set_transform(_center())
	if mode in ["pause","settings"]:
		_settings()
	else:
		_summary()
	var primary := "resume"
	match mode:
		"victory": primary = "continue"
		"defeat": primary = "retry"
		"settings": primary = "close"
	for id in _items:
		if id in VOLUMES:
			continue
		var key: String = LABELS.get(id,id)
		if id == "shake":
			key = "shake_on" if GameState.profile.screen_shake else "shake_off"
		_button(_items[id],Localization.get_text(key),selected==id,primary==id,id in TOGGLES)
	draw_set_transform(Vector2.ZERO)

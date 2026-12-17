extends Control
## The midpoint is opaque while the SceneTree replaces its current scene.
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("090d1c"))
	var center := size * 0.5
	for side in [-1,1]:
		var axis: Vector2 = Vector2.RIGHT * side
		draw_line(center + axis * 22,center + axis * 122,Color("af8149"),1.0,true)
		draw_circle(center + axis*22,2.5,Color("efc678"))
	for i in 8:
		var ray := Vector2.from_angle(i*TAU/8)
		draw_line(center+ray*7,center+ray*(17 if i%2 == 0 else 12),Color("f8ce79"),1.5,true)
	draw_circle(center,5.5,Color("ffd889"),false,2,true)

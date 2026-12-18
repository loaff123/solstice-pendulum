extends Node
## Painting, input and activation all use the same platform-specific list.
const BUTTONS := ["start_run", "endless", "language_button", "settings"]
var web_mode := OS.has_feature("web")
var panel = preload("res://scripts/ui/cathedral_panel.gd").new()
var automated := false
var selected := 0
var elapsed := 0.0
var _hover := -1
@onready var face = $Interface/Face

func _ready() -> void:
	Engine.time_scale = 1.0
	AudioManager.start_music()
	AudioManager.set_music_mix(0.0, 0.0)
	AudioManager.set_chrono(0.0)
	$Interface.add_child(panel)
	panel.action.connect(_panel_action)
	Localization.language_changed.connect(face.queue_redraw)
	face.labels = BUTTONS if web_mode else BUTTONS + ["quit_game"]
	advance(0.0)

func button_center(index: int) -> Vector2:
	return face.button_center(index)

func open_settings() -> void:
	panel.open("settings")

func _panel_action(id: String) -> void:
	if id == "close":
		panel.close()
		face.queue_redraw()

func advance(dt: float) -> void:
	elapsed += dt
	$Orrery.advance(elapsed,face.size)
	face.advance(dt,selected,elapsed)

func _process(dt: float) -> void:
	if not automated:
		advance(dt)

func _select(index: int) -> void:
	if selected != index:
		selected = index
		AudioManager.play_sfx("ui_hover")
		face.advance(0.0,selected,elapsed)

func _activate() -> void:
	AudioManager.play_sfx("ui_click")
	match face.labels[selected]:
		"start_run": GameState.go_arena(false)
		"endless": GameState.go_arena(true)
		"language_button": GameState.toggle_language()
		"settings": open_settings()
		"quit_game": GameState.quit_game()

func _unhandled_input(event: InputEvent) -> void:
	if GameState.busy:
		return
	if panel.visible:
		panel.handle(event)
		return
	if event is InputEventMouseMotion:
		var index: int = face.hit(event.position)
		if index != _hover:
			_hover = index
			if index >= 0:
				if index == selected:
					AudioManager.play_sfx("ui_hover")
				_select(index)
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			var index: int = face.hit(event.position)
			if index >= 0:
				selected = index
				_activate()
		return
	if event.is_echo():
		return
	_hover = -1
	if event.is_action_pressed("ui_up") or event.is_action_pressed("move_up") or event.is_action_pressed("ui_focus_prev"):
		_select(posmod(selected - 1, face.labels.size()))
	elif event.is_action_pressed("ui_down") or event.is_action_pressed("move_down") or event.is_action_pressed("ui_focus_next"):
		_select((selected + 1) % face.labels.size())
	elif event.is_action_pressed("language"):
		AudioManager.play_sfx("ui_click")
		GameState.toggle_language()
	elif event.is_action_pressed("ui_accept"):
		_activate()

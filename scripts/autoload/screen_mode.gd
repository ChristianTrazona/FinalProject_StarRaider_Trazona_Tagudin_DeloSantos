extends Node
# Keeps the game full screen on PC (F11 toggles) and in the browser (first tap goes full screen).

var _web_fullscreen_requested: bool = false


func _ready() -> void:
	if OS.has_feature("pc"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and not key_event.echo and key_event.keycode == KEY_F11:
			_toggle_fullscreen()
			return
	# Browsers only allow full screen after a tap or click, so do it on the first one.
	if OS.has_feature("web") and not _web_fullscreen_requested:
		var pressed: bool = (
			(event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed)
			or (event is InputEventMouseButton and (event as InputEventMouseButton).pressed)
		)
		if pressed:
			_web_fullscreen_requested = true
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func _toggle_fullscreen() -> void:
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

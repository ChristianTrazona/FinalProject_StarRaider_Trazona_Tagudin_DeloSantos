extends Control
class_name AudioSettingsPanel

@onready var menu_music_slider: HSlider = %MenuMusicSlider
@onready var menu_music_value: Label = %MenuMusicValue
@onready var game_music_slider: HSlider = %GameMusicSlider
@onready var game_music_value: Label = %GameMusicValue
@onready var effects_slider: HSlider = %EffectsSlider
@onready var effects_value: Label = %EffectsValue
@onready var back_button: Button = %BackButton
func _ready() -> void:
	menu_music_slider.value_changed.connect(_on_menu_music_changed)
	game_music_slider.value_changed.connect(_on_game_music_changed)
	effects_slider.value_changed.connect(_on_effects_changed)
	back_button.pressed.connect(_on_back_pressed)
	_refresh_values()


func show_settings() -> void:
	_refresh_values()
	visible = true


func _refresh_values() -> void:
	menu_music_slider.set_value_no_signal(SaveManager.menu_music_volume)
	game_music_slider.set_value_no_signal(SaveManager.game_music_volume)
	effects_slider.set_value_no_signal(SaveManager.effects_volume)
	_update_value_labels()


func _update_value_labels() -> void:
	menu_music_value.text = "%d%%" % int(menu_music_slider.value)
	game_music_value.text = "%d%%" % int(game_music_slider.value)
	effects_value.text = "%d%%" % int(effects_slider.value)


func _on_menu_music_changed(value: float) -> void:
	SaveManager.set_audio_volume(&"menu_music", value)
	_update_value_labels()


func _on_game_music_changed(value: float) -> void:
	SaveManager.set_audio_volume(&"game_music", value)
	_update_value_labels()


func _on_effects_changed(value: float) -> void:
	SaveManager.set_audio_volume(&"effects", value)
	_update_value_labels()


func _on_back_pressed() -> void:
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey:
		return
	var key_event: InputEventKey = event as InputEventKey
	if key_event.pressed and not key_event.echo and key_event.keycode == KEY_ESCAPE:
		visible = false
		get_viewport().set_input_as_handled()

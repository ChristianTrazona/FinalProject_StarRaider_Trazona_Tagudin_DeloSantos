extends Node

const MENU_MUSIC_BUS: StringName = &"MenuMusic"
const GAME_MUSIC_BUS: StringName = &"GameMusic"
const EFFECTS_BUS: StringName = &"Effects"

@onready var ui_click_player: AudioStreamPlayer = $UIClickPlayer
@onready var menu_music_player: AudioStreamPlayer = $MenuMusicPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	AudioServer.set_output_device("Default")
	_ensure_bus(MENU_MUSIC_BUS)
	_ensure_bus(GAME_MUSIC_BUS)
	_ensure_bus(EFFECTS_BUS)
	ui_click_player.bus = String(EFFECTS_BUS)
	SaveManager.audio_volume_changed.connect(_on_audio_volume_changed)
	_apply_bus_volume(MENU_MUSIC_BUS, SaveManager.menu_music_volume)
	_apply_bus_volume(GAME_MUSIC_BUS, SaveManager.game_music_volume)
	_apply_bus_volume(EFFECTS_BUS, SaveManager.effects_volume)
	get_tree().node_added.connect(_on_node_added)
	_connect_buttons(get_tree().root)


func start_music(player: AudioStreamPlayer, bus_name: StringName) -> void:
	if AudioServer.get_bus_index(bus_name) < 0:
		push_error("Audio bus '%s' was not created." % bus_name)
		return
	if player.stream == null:
		push_error("Music player '%s' has no audio stream." % player.name)
		return
	player.bus = String(bus_name)
	if player.stream is AudioStreamWAV:
		var wav_stream: AudioStreamWAV = player.stream as AudioStreamWAV
		if wav_stream.loop_end <= wav_stream.loop_begin:
			wav_stream.loop_end = roundi(wav_stream.get_length() * wav_stream.mix_rate)
		wav_stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	player.play()


func start_menu_music() -> void:
	if menu_music_player.playing:
		return
	start_music(menu_music_player, MENU_MUSIC_BUS)


func stop_menu_music() -> void:
	menu_music_player.stop()


func play_ui_click() -> void:
	if ui_click_player.stream != null:
		ui_click_player.play()


func _ensure_bus(bus_name: StringName) -> void:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return
	AudioServer.add_bus()
	var bus_index: int = AudioServer.get_bus_count() - 1
	AudioServer.set_bus_name(bus_index, bus_name)
	AudioServer.set_bus_send(bus_index, &"Master")


func _on_audio_volume_changed(category: StringName, volume_percent: float) -> void:
	match category:
		&"menu_music":
			_apply_bus_volume(MENU_MUSIC_BUS, volume_percent)
		&"game_music":
			_apply_bus_volume(GAME_MUSIC_BUS, volume_percent)
		&"effects":
			_apply_bus_volume(EFFECTS_BUS, volume_percent)
		_:
			push_error("Unknown audio volume category '%s'." % category)


func _apply_bus_volume(bus_name: StringName, volume_percent: float) -> void:
	var bus_index: int = AudioServer.get_bus_index(bus_name)
	if bus_index < 0:
		push_error("Audio bus '%s' was not found." % bus_name)
		return
	var clamped_volume: float = clampf(volume_percent, 0.0, 100.0)
	AudioServer.set_bus_volume_db(
		bus_index, linear_to_db(maxf(clamped_volume / 100.0, 0.0001))
	)
	AudioServer.set_bus_mute(bus_index, clamped_volume <= 0.0)


func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		_connect_button(node as BaseButton)


func _connect_buttons(node: Node) -> void:
	if node is BaseButton:
		_connect_button(node as BaseButton)
	for child in node.get_children():
		_connect_buttons(child)


func _connect_button(button: BaseButton) -> void:
	var click_callback: Callable = Callable(self, "play_ui_click")
	if not button.pressed.is_connected(click_callback):
		button.pressed.connect(click_callback)

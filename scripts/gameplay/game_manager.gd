extends Node2D

signal score_changed(score: int, best_score: int)
signal difficulty_changed(difficulty: float, speed_multiplier: float)

enum GameState { START, PLAYING, PAUSED, GAME_OVER, REVIVE_OFFER }

@export var background_scroll_speed: float = 45.0

@onready var player: RocketPlayer = $Player
@onready var obstacle_spawner: ObstacleSpawner = $ObstacleSpawner
@onready var ui: RocketUI = $UI
@onready var space_background: ParallaxBackground = $SpaceBackground
@onready var difficulty_data: RocketDifficultyData = $DifficultyData
@onready var background_music: AudioStreamPlayer = %BackgroundMusic
@onready var jump_audio: AudioStreamPlayer = %JumpAudio
@onready var score_audio: AudioStreamPlayer = %ScoreAudio
@onready var hit_audio: AudioStreamPlayer = %HitAudio

var game_state: int = GameState.START
var score: int = 0
var time_flown: float = 0.0
var difficulty: float = 0.0
var stars_earned_this_run: int = 0
var stars_banked: int = 0
var revive_used: bool = false
# This connects the game signals, loads the saved score, and shows the title.
func _ready() -> void:
	AudioManager.stop_menu_music()
	AudioManager.start_music(background_music, AudioManager.GAME_MUSIC_BUS)
	player.player_died.connect(_on_player_died)
	player.jumped.connect(_on_player_jumped)
	obstacle_spawner.player_hit.connect(player.handle_collision)
	obstacle_spawner.obstacle_passed.connect(_on_obstacle_passed)
	obstacle_spawner.bonus_collected.connect(_on_bonus_collected)
	score_changed.connect(ui.show_playing)
	difficulty_changed.connect(ui.show_difficulty)
	ui.start_requested.connect(start_game)
	ui.play_again_requested.connect(start_game)
	ui.main_menu_requested.connect(_on_main_menu_requested)
	ui.revive_requested.connect(_on_revive_requested)
	ui.revive_declined.connect(_finish_game_over)
	ui.pause_requested.connect(_toggle_pause)
	ui.resume_requested.connect(_resume_game)
	player.is_alive = false
	_apply_saved_cosmetics()
	ui.show_start(SaveManager.best_score)


# This slowly scrolls the layered space background.
func _process(delta: float) -> void:
	var speed: float = background_scroll_speed
	if game_state == GameState.PLAYING:
		time_flown += delta
		difficulty = minf(time_flown / maxf(difficulty_data.ramp_seconds, 0.01), 1.0)
		var settings: Dictionary = difficulty_data.get_settings(difficulty)
		obstacle_spawner.set_difficulty_values(
			difficulty,
			float(settings["scroll_speed"]),
			float(settings["gap_size"]),
			float(settings["obstacle_distance"]),
			float(settings["gap_height_range"])
		)
		var speed_multiplier: float = (
			float(settings["scroll_speed"]) / difficulty_data.start_scroll_speed
		)
		difficulty_changed.emit(difficulty, speed_multiplier)
		speed += obstacle_spawner.current_speed * 0.35
	space_background.scroll_offset.x += speed * delta


# This starts the game from a key press, mouse click, or screen tap.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and not key_event.echo and key_event.keycode == KEY_ESCAPE:
			if game_state == GameState.PLAYING or game_state == GameState.PAUSED:
				_toggle_pause()
			get_viewport().set_input_as_handled()
			return

	if not _is_jump_input(event):
		return

	if game_state == GameState.START:
		start_game()
	elif game_state == GameState.PLAYING:
		player.jump()
	get_viewport().set_input_as_handled()


# This starts a new run and resets the rocket, score, and asteroids.
func start_game() -> void:
	if game_state == GameState.PLAYING:
		return

	get_tree().paused = false
	game_state = GameState.PLAYING
	score = 0
	time_flown = 0.0
	difficulty = 0.0
	stars_earned_this_run = 0
	stars_banked = 0
	revive_used = false
	var settings: Dictionary = difficulty_data.get_settings(difficulty)
	obstacle_spawner.start_spawning(
		float(settings["scroll_speed"]),
		float(settings["gap_size"]),
		float(settings["obstacle_distance"]),
		float(settings["gap_height_range"])
	)
	var use_shield: bool = SaveManager.take_shield_for_run()
	obstacle_spawner.set_reach_physics(player.gravity, player.jump_force)
	player.start_run(use_shield)
	_apply_saved_cosmetics()
	score_changed.emit(score, SaveManager.best_score)
	difficulty_changed.emit(
		difficulty,
		float(settings["scroll_speed"]) / difficulty_data.start_scroll_speed
	)


# This adds one point and gently increases asteroid speed after a gap.
func _on_obstacle_passed() -> void:
	_add_score(ProgressionSettings.obstacle_score)


# This awards the optional star's three bonus points.
func _on_bonus_collected() -> void:
	stars_earned_this_run += ProgressionSettings.bonus_star_reward
	_add_score(ProgressionSettings.bonus_star_score)


# This updates the score and adjusts the asteroid speed.
func _add_score(points_to_add: int) -> void:
	score += points_to_add
	obstacle_spawner.set_score(score)
	score_changed.emit(score, SaveManager.best_score)
	_play_sound(score_audio)


# This offers a one-time revive when the rocket crashes, or ends the run if it can't be used.
func _on_player_died() -> void:
	if game_state != GameState.PLAYING:
		return

	obstacle_spawner.stop_spawning()
	_play_sound(hit_audio)
	var stars_available: int = SaveManager.star_total + stars_earned_this_run - stars_banked
	if not revive_used and stars_available >= ProgressionSettings.revive_cost:
		game_state = GameState.REVIVE_OFFER
		ui.show_revive_offer(score, stars_available, ProgressionSettings.revive_cost)
		return
	_finish_game_over()


# This pays the stars, clears nearby asteroids and puts the rocket back in the air.
func _on_revive_requested() -> void:
	if game_state != GameState.REVIVE_OFFER or revive_used:
		return

	var unsaved_stars: int = stars_earned_this_run - stars_banked
	if not SaveManager.pay_for_revive(unsaved_stars, ProgressionSettings.revive_cost):
		_finish_game_over()
		return
	stars_banked += unsaved_stars
	revive_used = true
	game_state = GameState.PLAYING
	obstacle_spawner.clear_near(player.rocket_start_position.x - 160.0, player.rocket_start_position.x + 320.0)
	obstacle_spawner.resume_spawning()
	player.revive()
	score_changed.emit(score, SaveManager.best_score)


# This saves a new best score and displays the game-over screen once.
func _finish_game_over() -> void:
	if game_state == GameState.GAME_OVER:
		return

	var is_new_best: bool = score > SaveManager.best_score
	var stars_spent_on_revive: int = ProgressionSettings.revive_cost if revive_used else 0
	game_state = GameState.GAME_OVER
	obstacle_spawner.stop_spawning()
	SaveManager.finish_run(score, stars_earned_this_run - stars_banked)
	ui.show_game_over(
		score, SaveManager.best_score, stars_earned_this_run,
		stars_spent_on_revive, is_new_best
	)


# This pauses or resumes the current run from the keyboard or in-game UI.
func _toggle_pause() -> void:
	if game_state == GameState.PLAYING:
		game_state = GameState.PAUSED
		obstacle_spawner.stop_spawning()
		ui.show_pause()
		get_tree().paused = true
		return
	if game_state == GameState.PAUSED:
		_resume_game()


func _resume_game() -> void:
	if game_state != GameState.PAUSED:
		return
	game_state = GameState.PLAYING
	get_tree().paused = false
	obstacle_spawner.resume_spawning()
	ui.show_playing(score, SaveManager.best_score)


# This plays the jump sound after the rocket jumps.
func _on_player_jumped() -> void:
	_play_sound(jump_audio)


# This returns to the menu when the player chooses Main Menu after a run.
func _on_main_menu_requested() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


# This applies the saved rocket model, paint and thruster color to the rocket.
func _apply_saved_cosmetics() -> void:
	var model: Dictionary = ShopCatalog.get_item("model", SaveManager.equipped_model)
	var skin_id: String = SaveManager.equipped_skin
	if skin_id == "":
		skin_id = "default"
	var skin: Dictionary = ShopCatalog.get_item("skin", skin_id)
	if skin.is_empty():
		skin = ShopCatalog.get_item("skin", "default")
	var trail: Dictionary = ShopCatalog.get_item("trail", SaveManager.equipped_trail)
	var trail_color: Color = trail.get("color", Color.WHITE) as Color
	player.apply_loadout(model, skin, trail_color, trail)


# This plays an optional sound only when its audio file was found.
func _play_sound(audio_player: AudioStreamPlayer) -> void:
	if audio_player.stream != null:
		audio_player.play()


# This checks whether an event is Space, a real mouse click, or a screen tap.
func _is_jump_input(event: InputEvent) -> bool:
	if event is InputEventKey:
		var key_event := event as InputEventKey
		return key_event.pressed and not key_event.echo and key_event.keycode == KEY_SPACE
	if event is InputEventScreenTouch:
		return (event as InputEventScreenTouch).pressed
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		# A tap also creates a fake mouse click (device = emulation); skip it so a tap jumps once.
		if mouse_event.device == InputEvent.DEVICE_ID_EMULATION:
			return false
		return mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_LEFT
	return false



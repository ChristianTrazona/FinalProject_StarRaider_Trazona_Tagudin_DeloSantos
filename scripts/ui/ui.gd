extends CanvasLayer
class_name RocketUI

signal start_requested
signal play_again_requested
signal main_menu_requested
signal revive_requested
signal revive_declined
signal pause_requested
signal resume_requested

@onready var score_label: Label = %ScoreLabel
@onready var speed_label: Label = %SpeedLabel
@onready var overlay: ColorRect = %GameOverOverlay
@onready var heading_label: Label = %HeadingLabel
@onready var detail_label: Label = %DetailLabel
@onready var next_goal_label: Label = %NextGoalLabel
@onready var action_button: Button = %ActionButton
@onready var main_menu_button: Button = %MainMenuButton
@onready var pause_button: Button = %PauseButton
@onready var audio_settings_button: Button = %AudioSettingsButton
@onready var audio_settings: AudioSettingsPanel = %AudioSettings


# This connects the authored Game Over controls to their signals.
func _ready() -> void:
	action_button.pressed.connect(_on_action_pressed)
	main_menu_button.pressed.connect(_on_main_menu_pressed)
	pause_button.pressed.connect(_on_pause_pressed)
	audio_settings_button.pressed.connect(_on_audio_settings_pressed)


# This displays the title screen and its Tap to Start button.
func show_start(best_score: int) -> void:
	score_label.text = "Best Score: %d" % best_score
	heading_label.text = "Star Raiders"
	detail_label.text = "Dodge asteroids and collect stars!"
	action_button.text = "Tap to Start"
	_set_action_button_centered(true)
	main_menu_button.visible = false
	pause_button.visible = false
	audio_settings_button.visible = false
	next_goal_label.visible = false
	action_button.set_meta("action", "start")
	main_menu_button.set_meta("mode", "menu")
	_show_overlay()


# This hides the overlay and updates the score during a run.
func show_playing(score: int, best_score: int) -> void:
	score_label.text = "Score: %d     Best: %d" % [score, best_score]
	overlay.visible = false
	pause_button.visible = true


# This displays the optional speed multiplier as the run difficulty rises.
func show_difficulty(_difficulty: float, speed_multiplier: float) -> void:
	speed_label.text = "Speed: x%.1f" % speed_multiplier


# This shows the final score, saved best, and Play Again button.
func show_game_over(
	score: int,
	best_score: int,
	stars_earned: int,
	stars_spent_on_revive: int,
	is_new_best: bool
) -> void:
	score_label.text = "Score: %d     Best: %d" % [score, best_score]
	heading_label.text = "NEW BEST!" if is_new_best else "Game Over"
	var net_stars: int = stars_earned - stars_spent_on_revive
	var net_prefix: String = "+" if net_stars >= 0 else ""
	detail_label.text = (
		"Score: %d   Best: %d\nStars collected: %d   Revive spent: %d\n"
		+ "Net this run: %s%d   Total: %d"
	) % [
		score, best_score, stars_earned, stars_spent_on_revive,
		net_prefix, net_stars, SaveManager.star_total
	]
	action_button.text = "Play Again"
	_set_action_button_centered(false)
	main_menu_button.visible = true
	pause_button.visible = false
	audio_settings_button.visible = false
	next_goal_label.visible = true
	action_button.set_meta("action", "play_again")
	main_menu_button.text = "Main Menu"
	main_menu_button.set_meta("mode", "menu")
	next_goal_label.text = RocketProgressionData.goals_text(
		score, SaveManager.next_cosmetic_goal(), ProgressionSettings.score_goal_step
	)
	_show_overlay()


# This pauses the run and keeps the action buttons visible for resume or menu.
func show_pause() -> void:
	score_label.text = "Paused"
	heading_label.text = "Paused"
	detail_label.text = "Press Esc or tap Resume to continue."
	action_button.text = "Resume"
	_set_action_button_centered(false)
	action_button.set_meta("action", "resume")
	main_menu_button.visible = true
	pause_button.visible = false
	audio_settings_button.visible = true
	next_goal_label.visible = false
	main_menu_button.text = "Main Menu"
	main_menu_button.set_meta("mode", "menu")
	_show_overlay()


# This asks the player whether to spend stars to continue after a crash.
func show_revive_offer(score: int, stars_available: int, cost: int) -> void:
	score_label.text = "Score: %d" % score
	heading_label.text = "Crashed!"
	detail_label.text = "Revive for %d stars?\nYou have %d stars. One revive per game." % [
		cost, stars_available
	]
	action_button.text = "Revive (%d stars)" % cost
	_set_action_button_centered(false)
	action_button.set_meta("action", "revive")
	main_menu_button.text = "No Thanks"
	main_menu_button.visible = true
	pause_button.visible = false
	audio_settings_button.visible = false
	next_goal_label.visible = false
	main_menu_button.set_meta("mode", "decline")
	_show_overlay()


# This shows the start or Game Over controls over the game view.
func _show_overlay() -> void:
	overlay.visible = true


func _set_action_button_centered(centered: bool) -> void:
	if centered:
		action_button.anchor_left = 0.5
		action_button.anchor_right = 0.5
		action_button.offset_left = -action_button.custom_minimum_size.x / 2.0
		action_button.offset_right = action_button.custom_minimum_size.x / 2.0
	else:
		action_button.anchor_left = 0.0
		action_button.anchor_right = 0.5
		action_button.offset_left = 0.0
		action_button.offset_right = -8.0


# This starts the game or plays again based on the current overlay state.
func _on_action_pressed() -> void:
	var action: String = str(action_button.get_meta("action", "start"))
	if action == "start":
		start_requested.emit()
	elif action == "revive":
		revive_requested.emit()
	elif action == "resume":
		resume_requested.emit()
	else:
		play_again_requested.emit()


# This returns the player to the main menu from the Game Over screen.
func _on_main_menu_pressed() -> void:
	if str(main_menu_button.get_meta("mode", "menu")) == "decline":
		revive_declined.emit()
		return
	main_menu_requested.emit()


func _on_pause_pressed() -> void:
	pause_requested.emit()


func _on_audio_settings_pressed() -> void:
	audio_settings.show_settings()


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo or key_event.keycode != KEY_ESCAPE:
		return
	if audio_settings.visible:
		audio_settings.visible = false
		get_viewport().set_input_as_handled()
	elif get_tree().paused:
		resume_requested.emit()
		get_viewport().set_input_as_handled()

extends Control

const GAME_SCENE_PATH: String = "res://scenes/main.tscn"
const SHOP_SCENE_PATH: String = "res://scenes/shop.tscn"

@onready var best_score_label: Label = %BestScoreLabel
@onready var stars_label: Label = %StarsLabel
@onready var status_label: Label = %StatusLabel
@onready var reset_confirmation: ConfirmationDialog = %ResetConfirmation
@onready var audio_settings: AudioSettingsPanel = %AudioSettings
@onready var tutorial_button: Button = %TutorialButton
@onready var tutorial_dialog: AcceptDialog = %TutorialDialog
@onready var audio_settings_button: Button = %AudioSettingsButton
@onready var start_button: Button = %StartButton
@onready var shop_button: Button = %ShopButton
@onready var quit_button: Button = %QuitButton
@onready var reset_button: Button = %ResetProgressButton


# This connects the existing menu controls and fills in the saved totals.
func _ready() -> void:
	start_button.pressed.connect(_on_start_pressed)
	shop_button.pressed.connect(_on_shop_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	reset_button.pressed.connect(_on_reset_pressed)
	reset_confirmation.confirmed.connect(_on_reset_confirmed)
	SaveManager.stars_changed.connect(_on_stars_changed)
	SaveManager.wallet_changed.connect(_on_wallet_changed)
	# Phones and browsers have no window to close, so hide Quit there.
	quit_button.visible = not (OS.has_feature("mobile") or OS.has_feature("web"))
	tutorial_button.pressed.connect(_on_tutorial_pressed)
	audio_settings_button.pressed.connect(_on_audio_settings_pressed)
	AudioManager.start_menu_music()
	_refresh_totals()


# This updates the best score and star total from the shared save manager.
func _refresh_totals() -> void:
	best_score_label.text = "Best Score: %d" % SaveManager.best_score
	stars_label.text = "Stars: %d" % SaveManager.star_total
	status_label.text = "Space / tap: start\n%s" % RocketProgressionData.goals_text(
		SaveManager.best_score, SaveManager.next_cosmetic_goal(),
		ProgressionSettings.score_goal_step
	)


# This starts a new run by opening the existing game scene.
func _on_start_pressed() -> void:
	get_tree().change_scene_to_file(GAME_SCENE_PATH)


# This opens the shop scene.
func _on_shop_pressed() -> void:
	get_tree().change_scene_to_file(SHOP_SCENE_PATH)


# This opens the tutorial dialog.
func _on_tutorial_pressed() -> void:
	if tutorial_dialog != null:
		tutorial_dialog.popup_centered()


func _on_audio_settings_pressed() -> void:
	audio_settings.show_settings()


# This closes the game window.
func _on_quit_pressed() -> void:
	get_tree().quit()


# This opens the saved confirmation window before erasing progress.
func _on_reset_pressed() -> void:
	reset_confirmation.popup_centered()


# This restores saved data and updates the menu after confirmation.
func _on_reset_confirmed() -> void:
	SaveManager.reset_progress()
	_refresh_totals()
	status_label.text = "Progress reset.\n" + RocketProgressionData.goals_text(
		SaveManager.best_score, SaveManager.next_cosmetic_goal(),
		ProgressionSettings.score_goal_step
	)


# This updates the menu when stars change while the scene is open.
func _on_stars_changed(_new_total: int) -> void:
	_refresh_totals()


# This keeps the menu responsive to any saved wallet update.
func _on_wallet_changed(_new_balance: float) -> void:
	_refresh_totals()

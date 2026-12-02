extends Control

const SHOP_SCENE_PATH: String = "res://scenes/shop.tscn"
const PACK_CARD_SCENE: PackedScene = preload("res://scenes/star_pack_card.tscn")

@onready var stars_label: Label = %StarsLabel
@onready var balance_label: Label = %BalanceLabel
@onready var pack_cards: GridContainer = %PackCards
@onready var status_label: Label = %StatusLabel
@onready var add_funds_button: Button = %AddFundsButton
@onready var back_button: Button = %BackButton
@onready var pack_confirmation: ConfirmationDialog = %PackConfirmation

var pending_pack_id: String = ""
var pending_stars: int = 0


# This connects store controls, fills in the pack cards, and displays totals.
func _ready() -> void:
	add_funds_button.pressed.connect(_on_add_funds_pressed)
	back_button.pressed.connect(_on_back_pressed)
	pack_confirmation.confirmed.connect(_on_purchase_confirmed)
	SaveManager.stars_changed.connect(_on_stars_changed)
	SaveManager.wallet_changed.connect(_on_wallet_changed)
	AudioManager.start_menu_music()
	_create_pack_cards()
	get_viewport().size_changed.connect(_apply_responsive_layout)
	_apply_responsive_layout()
	_refresh_totals()


func _apply_responsive_layout() -> void:
	var screen_size: Vector2 = get_viewport().get_visible_rect().size
	pack_cards.columns = 1 if screen_size.x < 760.0 else 3


# This creates one editor-authored reusable card for each star pack.
func _create_pack_cards() -> void:
	for pack in ShopCatalog.items_for("star_pack"):
		var card := PACK_CARD_SCENE.instantiate() as StarPackCard
		if card == null:
			push_error("Could not create a star pack card from star_pack_card.tscn.")
			continue
		card.set_pack(
			str(pack["id"]),
			str(pack["name"]),
			int(pack["stars"]),
			float(pack["price"])
		)
		card.pack_pressed.connect(_on_pack_pressed)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pack_cards.add_child(card)


# This records the selected pack and opens the authored confirmation dialog.
func _on_pack_pressed(pack_id: String, pack_name: String, stars: int, price: float) -> void:
	pending_pack_id = pack_id
	pending_stars = stars
	pack_confirmation.dialog_text = "Buy %s (%d stars) for $%.2f?" % [
		pack_name, stars, price
	]
	pack_confirmation.ok_button_text = "Pay $%.2f" % price
	pack_confirmation.popup_centered()


# This buys the selected pack or offers a simulated wallet top-up.
func _on_purchase_confirmed() -> void:
	if SaveManager.purchase_star_pack(pending_pack_id):
		status_label.text = "Purchase complete! +%d stars" % pending_stars
		add_funds_button.visible = false
	else:
		status_label.text = "Insufficient balance"
		add_funds_button.visible = true
	_refresh_totals()


# This adds the simulated ten-dollar top-up to the player's wallet.
func _on_add_funds_pressed() -> void:
	SaveManager.add_funds()
	status_label.text = "Funds added. Balance: $%.2f" % SaveManager.wallet_balance
	add_funds_button.visible = false
	_refresh_totals()


# This updates the displayed star total and wallet balance.
func _refresh_totals() -> void:
	stars_label.text = "Stars: %d" % SaveManager.star_total
	balance_label.text = "Balance: $%.2f" % SaveManager.wallet_balance


# This refreshes the store after the star total changes.
func _on_stars_changed(_new_total: int) -> void:
	_refresh_totals()


# This refreshes the store after the wallet balance changes.
func _on_wallet_changed(_new_balance: float) -> void:
	_refresh_totals()


# This returns to the shop.
func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(SHOP_SCENE_PATH)

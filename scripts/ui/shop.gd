extends Control

@export_category("Item Card Rarity")
@export_range(0, 10000, 1) var common_price_limit: int = 20
@export_range(0, 10000, 1) var rare_price_limit: int = 45
@export_range(0, 10000, 1) var epic_price_limit: int = 80
@export var common_rarity_color: Color = Color(0.55, 0.66, 0.82)
@export var rare_rarity_color: Color = Color(0.27, 0.62, 1.0)
@export var epic_rarity_color: Color = Color(0.66, 0.4, 1.0)
@export var legendary_rarity_color: Color = Color(1.0, 0.78, 0.25)
@export_range(0, 10000, 1) var quick_buy_limit: int = 20

const MENU_SCENE_PATH: String = "res://scenes/main_menu.tscn"
const STORE_SCENE_PATH: String = "res://scenes/star_store.tscn"
const ITEM_CARD_SCENE: PackedScene = preload("res://scenes/shop_item_card.tscn")
const PURCHASE_CELEBRATION_SCENE: PackedScene = preload(
	"res://scenes/ui/purchase_celebration.tscn"
)

@onready var stars_label: Label = %StarsLabel
@onready var balance_label: Label = %BalanceLabel
@onready var shield_toggle: CheckButton = %UseShieldToggle
@onready var model_cards: VBoxContainer = %ModelCards
@onready var trail_cards: VBoxContainer = %TrailCards
@onready var shield_cards: VBoxContainer = %ShieldCards
@onready var purchase_confirmation: ConfirmationDialog = %PurchaseConfirmation
@onready var store_button: Button = %GetMoreStarsButton
@onready var back_button: Button = %BackButton
@onready var item_scroll: ScrollContainer = %ItemScroll
@onready var preview_viewport: SubViewport = %PreviewViewport
@onready var preview_title: Label = %PreviewTitle
@onready var preview_stage: Control = %PreviewStage
@onready var preview_world: ShopPreview = %PreviewWorld
@onready var preview_info: Label = %PreviewInfo
@onready var ships_tab: Button = %ShipsTab
@onready var trails_tab: Button = %TrailsTab
@onready var shields_tab: Button = %ShieldsTab
@onready var buy_player: AudioStreamPlayer = %PurchaseAudio

var pending_item_id: String = ""
var pending_category: String = ""
var current_tab: String = "model"
var tab_buttons: Dictionary = {}
var selected_category: String = ""
var selected_id: String = ""


# This connects the shop controls, builds the tabs, and fills in the saved data.
func _ready() -> void:
	shield_toggle.toggled.connect(_on_shield_toggled)
	store_button.pressed.connect(_on_store_pressed)
	back_button.pressed.connect(_on_back_pressed)
	purchase_confirmation.confirmed.connect(_on_purchase_confirmed)
	SaveManager.stars_changed.connect(_on_stars_changed)
	SaveManager.wallet_changed.connect(_on_wallet_changed)
	AudioManager.start_menu_music()
	_connect_tabs()
	preview_stage.resized.connect(_sync_preview_viewport_size)
	call_deferred("_sync_preview_viewport_size")
	_refresh_shop()


func _sync_preview_viewport_size() -> void:
	var target_size := Vector2i(
		maxi(roundi(preview_stage.size.x), 1),
		maxi(roundi(preview_stage.size.y), 1)
	)
	if preview_viewport.size != target_size:
		preview_viewport.size = target_size


# This lets a finger drag scroll the item list, even when the drag starts on a button.
func _input(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if item_scroll.get_global_rect().has_point(drag.position):
			item_scroll.scroll_vertical -= int(drag.relative.y)
			get_viewport().set_input_as_handled()


# This connects the scene-authored Ships / Trails / Shields tabs.
func _connect_tabs() -> void:
	tab_buttons = {"model": ships_tab, "trail": trails_tab, "shield": shields_tab}
	ships_tab.pressed.connect(_on_tab_pressed.bind("model"))
	trails_tab.pressed.connect(_on_tab_pressed.bind("trail"))
	shields_tab.pressed.connect(_on_tab_pressed.bind("shield"))
	ships_tab.set_pressed_no_signal(current_tab == "model")


# This switches which group of cards is visible.
func _on_tab_pressed(tab_id: String) -> void:
	current_tab = tab_id
	_apply_tab_visibility()
	item_scroll.scroll_vertical = 0


# This shows only the cards (and shield toggle) that belong to the active tab.
func _apply_tab_visibility() -> void:
	model_cards.visible = current_tab == "model"
	trail_cards.visible = current_tab == "trail"
	shield_cards.visible = current_tab == "shield"
	shield_toggle.visible = current_tab == "shield"


# This refreshes currency pills, tabs, cards, and the preview.
func _refresh_shop() -> void:
	var scroll_position: int = item_scroll.scroll_vertical
	stars_label.text = "%d" % SaveManager.star_total
	balance_label.text = "$%.2f" % SaveManager.wallet_balance
	shield_toggle.text = "Use a shield next run (owned: %d)" % SaveManager.shield_count
	shield_toggle.set_pressed_no_signal(SaveManager.use_shield_next_run)
	shield_toggle.disabled = SaveManager.shield_count <= 0
	_clear_dynamic_cards()
	_add_catalog_cards(ShopCatalog.items_for("model"), "model", model_cards)
	_add_catalog_cards(ShopCatalog.items_for("trail"), "trail", trail_cards)
	_add_shield_card()
	_update_tab_badges()
	_apply_tab_visibility()
	_update_preview()
	item_scroll.set_deferred("scroll_vertical", scroll_position)


# This removes only previously instanced catalog cards.
func _clear_dynamic_cards() -> void:
	for cards in [model_cards, trail_cards, shield_cards]:
		for child in cards.get_children():
			cards.remove_child(child)
			child.queue_free()


# This marks a tab with a dot when it holds something the player can buy right now.
func _update_tab_badges() -> void:
	var names: Dictionary = {
		"model": "Ships", "trail": "Trails", "shield": "Shields"
	}
	for tab_id in tab_buttons.keys():
		var button: Button = tab_buttons[tab_id]
		button.text = str(names[tab_id]) + ("  •" if _has_affordable_new_item(str(tab_id)) else "")


# This checks a tab for an unowned item the player has enough stars for.
func _has_affordable_new_item(category: String) -> bool:
	if category == "shield":
		var shield_items: Array[Dictionary] = ShopCatalog.items_for("shield")
		return not shield_items.is_empty() and SaveManager.star_total >= int(shield_items[0]["price"])
	var owned_items: Array[String] = SaveManager.owned_for(category)
	for item in SaveManager.catalog_for(category):
		if str(item["id"]) in owned_items:
			continue
		if SaveManager.star_total >= int(item["price"]):
			return true
	return false


# This instances one reusable card for each catalog entry in a category.
func _add_catalog_cards(
	items: Array[Dictionary],
	category: String,
	card_container: VBoxContainer
) -> void:
	for item in items:
		var item_id: String = str(item["id"])
		var owned_items: Array[String] = SaveManager.owned_for(category)
		var equipped_id: String = _equipped_id_for(category)
		var price: int = int(item["price"])
		var action_text: String
		var is_disabled: bool = false
		var state: String = "available"
		var progress: float = -1.0
		var price_text: String = "%d stars" % price
		if item_id == equipped_id:
			action_text = "Equipped"
			is_disabled = true
			state = "equipped"
			price_text = "In use"
		elif item_id in owned_items:
			action_text = "Equip"
			state = "owned"
			price_text = "Owned"
		elif SaveManager.star_total < price:
			action_text = "Need %d more" % (price - SaveManager.star_total)
			is_disabled = true
			state = "locked"
			progress = float(SaveManager.star_total) / float(maxi(price, 1))
			price_text = "%d / %d stars" % [SaveManager.star_total, price]
		else:
			action_text = "Buy"

		var card := _create_item_card(
			str(item["name"]), price_text, item["color"] as Color, action_text, is_disabled
		)
		if card == null:
			continue
		var rarity: Dictionary = _rarity_for(price)
		card.set_details(
			"%s  %s" % [str(rarity["name"]), str(item["description"])],
			rarity["color"] as Color
		)
		card.set_state(state, progress)
		card.set_selected(category == selected_category and item_id == selected_id)
		card.selected.connect(_on_card_selected.bind(category, item_id))
		if category == "model":
			var paint: Dictionary = ShopCatalog.get_item("skin", SaveManager.equipped_skin)
			card.set_icon_texture(
				item["texture"] as Texture2D,
				RocketShopData.make_paint_material(paint, item)
			)
		if item_id in owned_items:
			card.action_pressed.connect(_on_equip_pressed.bind(item_id, category))
		elif not is_disabled:
			card.action_pressed.connect(
				_on_buy_pressed.bind(item_id, category, str(item["name"]), price)
			)
		card_container.add_child(card)


# This returns the id of the equipped item in one shop section.
func _equipped_id_for(category: String) -> String:
	match category:
		"model":
			return SaveManager.equipped_model
		"skin":
			return SaveManager.equipped_skin
		_:
			return SaveManager.equipped_trail


# This adds the reusable shield card and connects it to the purchase flow.
func _add_shield_card() -> void:
	var shield_items: Array[Dictionary] = ShopCatalog.items_for("shield")
	if shield_items.is_empty():
		return
	var item: Dictionary = shield_items[0]
	var item_id: String = str(item["id"])
	var item_name: String = str(item["name"])
	var price: int = int(item["price"])
	var can_buy: bool = SaveManager.star_total >= price
	var card := _create_item_card(
		item_name,
		"%d stars each" % price if can_buy else "%d / %d stars" % [SaveManager.star_total, price],
		item["color"] as Color,
		"Buy" if can_buy else "Need %d more" % (price - SaveManager.star_total),
		not can_buy
	)
	if card == null:
		return
	var rarity: Dictionary = _rarity_for(price)
	card.set_details(
		"%s  %s" % [str(rarity["name"]), str(item["description"])],
		rarity["color"] as Color
	)
	card.set_state(
		"available" if can_buy else "locked",
		-1.0 if can_buy else float(SaveManager.star_total) / float(price)
	)
	card.set_selected(selected_category == "shield")
	card.selected.connect(_on_card_selected.bind("shield", item_id))
	if can_buy:
		card.action_pressed.connect(_on_buy_pressed.bind(
			item_id, "shield", item_name, price
		))
	shield_cards.add_child(card)


# This creates one reusable card scene and fills its display and action text.
func _create_item_card(
	item_name: String,
	price_text: String,
	icon_color: Color,
	action_text: String,
	action_disabled: bool
) -> ShopItemCard:
	var card := ITEM_CARD_SCENE.instantiate() as ShopItemCard
	if card == null:
		push_error("Could not create a shop card from shop_item_card.tscn.")
		return null
	card.set_item(item_name, price_text, icon_color, action_text, action_disabled)
	return card


# This maps item prices to the Inspector-configured card rarity style.
func _rarity_for(price: int) -> Dictionary:
	if price <= common_price_limit:
		return {"name": "Common", "color": common_rarity_color}
	if price <= rare_price_limit:
		return {"name": "Rare", "color": rare_rarity_color}
	if price <= epic_price_limit:
		return {"name": "Epic", "color": epic_rarity_color}
	return {"name": "Legendary", "color": legendary_rarity_color}


# This remembers the tapped card and shows it on the preview panel.
func _on_card_selected(category: String, item_id: String) -> void:
	selected_category = category
	selected_id = item_id
	_refresh_shop()


# This updates the animated preview for the selected item and equipped loadout.
func _update_preview() -> void:
	var model_id: String = SaveManager.equipped_model
	var skin_id: String = SaveManager.equipped_skin
	var trail_id: String = SaveManager.equipped_trail
	var show_shield: bool = false
	var title: String = "Your ship"
	var info: String = "Tap an item to preview it on your ship."
	match selected_category:
		"model":
			model_id = selected_id
		"trail":
			trail_id = selected_id
		"shield":
			show_shield = true
	preview_world.set_loadout(model_id, skin_id, trail_id, show_shield)
	if selected_category != "":
		var catalog: Array[Dictionary] = []
		if selected_category == "shield":
			catalog = ShopCatalog.items_for("shield")
		else:
			catalog = SaveManager.catalog_for(selected_category)
		var item: Dictionary = RocketShopData.find_item(catalog, selected_id)
		if not item.is_empty():
			var rarity: Dictionary = _rarity_for(int(item["price"]))
			title = str(item["name"])
			info = "%s\n%s" % [
				str(rarity["name"]), str(item["description"])
			]
	preview_title.text = title
	preview_info.text = info


# This buys cheap items right away and asks to confirm the expensive ones.
func _on_buy_pressed(item_id: String, category: String, item_name: String, price: int) -> void:
	pending_item_id = item_id
	pending_category = category
	if price <= quick_buy_limit:
		_do_purchase(item_name)
		return
	purchase_confirmation.dialog_text = "Buy %s for %d stars?" % [item_name, price]
	purchase_confirmation.popup_centered()


# This buys the confirmed item.
func _on_purchase_confirmed() -> void:
	_do_purchase(_name_for_pending())


# This finds the display name of the item waiting for confirmation.
func _name_for_pending() -> String:
	if pending_category == "shield":
		return str(ShopCatalog.get_item("shield", pending_item_id).get("name", "Shield"))
	var item: Dictionary = RocketShopData.find_item(
		SaveManager.catalog_for(pending_category), pending_item_id
	)
	return str(item.get("name", "Item"))


# This completes a purchase, then plays the sparkle, sound, and "Purchased!" pop-up.
func _do_purchase(item_name: String) -> void:
	var category: String = pending_category
	if not SaveManager.purchase_shop_item(pending_item_id, category):
		push_warning("The selected shop item could not be purchased.")
		_refresh_shop()
		return
	selected_category = category
	selected_id = pending_item_id
	_refresh_shop()
	_celebrate(item_name)


# This equips an owned cosmetic and redraws the selected item state.
func _on_equip_pressed(item_id: String, category: String) -> void:
	SaveManager.equip_item(item_id, category)
	selected_category = category
	selected_id = item_id
	_refresh_shop()


# This plays a sound, a gold sparkle burst, and a rising "Purchased!" message.
func _celebrate(item_name: String) -> void:
	if buy_player.stream != null:
		buy_player.play()
	var celebration := PURCHASE_CELEBRATION_SCENE.instantiate() as Control
	if celebration == null:
		push_error("Could not create purchase_celebration.tscn.")
		return
	add_child(celebration)
	var burst := celebration.get_node("PurchaseBurst") as CPUParticles2D
	burst.position = preview_stage.get_global_rect().get_center()
	burst.emitting = true

	var popup := celebration.get_node("PurchasePopup") as Label
	popup.text = "Purchased! %s" % item_name
	popup.size = Vector2(size.x, 44.0)
	popup.position = Vector2(0.0, size.y * 0.42)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(popup, "position:y", popup.position.y - 70.0, 1.1)
	tween.tween_property(popup, "modulate:a", 0.0, 1.1).set_delay(0.5)
	tween.chain().tween_callback(celebration.queue_free)


# This saves the player's choice to use a shield on their next run.
func _on_shield_toggled(enabled: bool) -> void:
	SaveManager.set_use_shield_next_run(enabled)
	_refresh_shop()


# This opens the simulated star store.
func _on_store_pressed() -> void:
	get_tree().change_scene_to_file(STORE_SCENE_PATH)


# This returns to the main menu.
func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(MENU_SCENE_PATH)


# This updates the shop when the saved star total changes.
func _on_stars_changed(_new_total: int) -> void:
	_refresh_shop()


# This updates the displayed wallet balance when it changes.
func _on_wallet_changed(_new_balance: float) -> void:
	_refresh_shop()

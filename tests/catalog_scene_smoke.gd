extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var catalog: Node = root.get_node_or_null("ShopCatalog")
	if catalog == null:
		_fail("The ShopCatalog autoload is unavailable.")
		return
	var progression_settings: Node = root.get_node_or_null("ProgressionSettings")
	if progression_settings == null or progression_settings.get("score_goal_step") != 25:
		_fail("The scene-based progression settings autoload is unavailable or invalid.")
		return
	if progression_settings.get("bonus_star_reward") != 1 or progression_settings.get("revive_cost") != 3:
		_fail("Default progression rewards changed.")
		return
	var audio_manager: Node = root.get_node_or_null("AudioManager")
	var click_player: AudioStreamPlayer
	var menu_player: AudioStreamPlayer
	if audio_manager != null:
		click_player = audio_manager.get_node_or_null("UIClickPlayer") as AudioStreamPlayer
		menu_player = audio_manager.get_node_or_null("MenuMusicPlayer") as AudioStreamPlayer
	if click_player == null or click_player.stream == null or click_player.bus != "Effects":
		_fail("The scene-based AudioManager click player is not configured.")
		return
	if menu_player == null or menu_player.stream == null or menu_player.bus != "MenuMusic":
		_fail("The persistent scene-based menu music player is not configured.")
		return
	audio_manager.call("start_menu_music")
	if not menu_player.playing:
		_fail("The persistent menu music did not start.")
		return
	audio_manager.call("start_menu_music")
	if not menu_player.playing:
		_fail("A repeated menu music request stopped playback.")
		return
	audio_manager.call("stop_menu_music")

	var gameplay_scene := load("res://scenes/main.tscn") as PackedScene
	if gameplay_scene == null:
		_fail("Could not load the gameplay scene.")
		return
	var gameplay_root := gameplay_scene.instantiate()
	var hud_layout := gameplay_root.get_node("UI/Screen/HudMargin/HudLayout") as Control
	var top_bar := gameplay_root.get_node("UI/Screen/HudMargin/HudLayout/TopBar") as Control
	var score_label := gameplay_root.get_node(
		"UI/Screen/HudMargin/HudLayout/TopBar/ScoreLabel"
	) as Control
	var speed_label := gameplay_root.get_node(
		"UI/Screen/HudMargin/HudLayout/TopBar/SpeedLabel"
	) as Control
	for control in [hud_layout, top_bar]:
		if control.layout_mode != 1 or not is_equal_approx(control.anchor_right, 1.0) \
				or not is_equal_approx(control.anchor_bottom, 1.0):
			gameplay_root.free()
			_fail("HUD layout parents must fill the screen with anchors.")
			return
	var viewport_width: float = float(
		ProjectSettings.get_setting("display/window/size/viewport_width")
	)
	var score_right: float = viewport_width * score_label.anchor_right + score_label.offset_right
	var speed_left: float = viewport_width * speed_label.anchor_left + speed_label.offset_left
	if score_right >= speed_left:
		gameplay_root.free()
		_fail("Speed and score labels overlap at the project viewport width.")
		return

	root.add_child(gameplay_root)
	await process_frame
	var gameplay_ui: Node = gameplay_root.get_node("UI")
	var overlay_panel := gameplay_root.get_node(
		"UI/Screen/GameOverOverlay/OverlayCenter/OverlayPanel"
	) as Control
	var action_button := gameplay_root.get_node(
		"UI/Screen/GameOverOverlay/OverlayCenter/OverlayPanel/OverlayLayout/ActionButtons/ActionButton"
	) as Control
	gameplay_ui.call("show_start", 0)
	await process_frame
	if not is_equal_approx(
		action_button.get_global_rect().get_center().x,
		overlay_panel.get_global_rect().get_center().x
	):
		gameplay_root.queue_free()
		await process_frame
		_fail("Start button is not centered in its overlay panel.")
		return
	gameplay_ui.call("show_game_over", 0, 0, 0, 0, false)
	await process_frame
	var main_menu_button := gameplay_root.get_node(
		"UI/Screen/GameOverOverlay/OverlayCenter/OverlayPanel/OverlayLayout/ActionButtons/MainMenuButton"
	) as Control
	if action_button.get_global_rect().end.x >= main_menu_button.get_global_rect().position.x:
		gameplay_root.queue_free()
		await process_frame
		_fail("Game-over action buttons overlap.")
		return
	gameplay_root.free()

	var expected: Dictionary = {
		"model": ["cruiser", "striker", "azure", "neon", "violet", "royal"],
		"skin": ["default", "ocean", "gold", "violet", "neon"],
		"trail": ["orange", "blue", "green", "legendary"],
		"shield": ["shield"],
		"star_pack": ["starter", "value", "mega"]
	}
	var expected_prices: Dictionary = {
		"model": [0, 30, 45, 65, 80, 100],
		"skin": [0, 20, 35, 40, 50],
		"trail": [0, 15, 25, 100],
		"shield": [10],
		"star_pack": [0.99, 2.99, 4.99]
	}
	for category in expected:
		var items: Array = catalog.call("items_for", category)
		var actual_ids: Array[String] = []
		for index in items.size():
			var item: Dictionary = items[index]
			actual_ids.append(str(item["id"]))
			if not is_equal_approx(float(item["price"]), float(expected_prices[category][index])):
				_fail("Price changed for %s/%s." % [category, item["id"]])
				return
		if actual_ids != expected[category]:
			_fail("Unexpected ordered items for %s: %s" % [category, actual_ids])
			return

	var cruiser: Dictionary = catalog.call("get_item", "model", "cruiser")
	if cruiser.get("name") != "Battlecruiser" or cruiser.get("texture") is not Texture2D:
		_fail("Cruiser catalog values or visual reference are missing.")
		return
	var legendary: Dictionary = catalog.call("get_item", "trail", "legendary")
	if not legendary.get("style", {}).has("second"):
		_fail("Legendary trail's second flame layer is missing.")
		return
	var starter: Dictionary = catalog.call("get_item", "star_pack", "starter")
	if int(starter.get("stars", 0)) != 20 or not is_equal_approx(float(starter.get("price", 0.0)), 0.99):
		_fail("Starter pack values changed.")
		return
	var model_violet: Dictionary = catalog.call("get_item", "model", "violet")
	var skin_violet: Dictionary = catalog.call("get_item", "skin", "violet")
	if model_violet.is_empty() or skin_violet.is_empty():
		_fail("Category-scoped duplicate item ids were not preserved.")
		return

	var save_manager: Node = root.get_node_or_null("SaveManager")
	if save_manager == null:
		_fail("SaveManager autoload is unavailable.")
		return
	for category in ["model", "skin", "trail"]:
		var saved_catalog: Array = save_manager.call("catalog_for", category)
		var registry_catalog: Array = catalog.call("items_for", category)
		if saved_catalog != registry_catalog:
			_fail("SaveManager is not using the shared %s catalog." % category)
			return
	var old_model_ownership: Array = save_manager.call(
		"_read_owned_items", ["violet", "neon", "removed-item"], catalog.call("items_for", "model")
	)
	var old_skin_ownership: Array = save_manager.call(
		"_read_owned_items", ["violet", "neon", "removed-item"], catalog.call("items_for", "skin")
	)
	if old_model_ownership != ["violet", "neon", "cruiser"] or old_skin_ownership != ["violet", "neon", "default"]:
		_fail("Saved category-scoped ownership validation changed.")
		return

	var card_scene := load("res://scenes/shop_item_card.tscn") as PackedScene
	if card_scene == null:
		_fail("Could not load the reusable shop card scene.")
		return
	var card := card_scene.instantiate()
	var item_icon := card.get_node("Row/ItemIcon") as Control
	var item_text := card.get_node("Row/ItemText") as Control
	if item_text.offset_left < item_icon.offset_right + 8.0:
		card.free()
		_fail("Shop card text overlaps the item icon.")
		return
	root.add_child(card)
	card.call("set_icon_texture", cruiser["texture"], null)
	await process_frame
	var ship_icon := card.get_node_or_null("Row/ItemIcon/ShipIcon") as TextureRect
	if ship_icon == null or not ship_icon.visible or ship_icon.texture != cruiser["texture"]:
		card.queue_free()
		await process_frame
		_fail("Shop card did not use its authored ship-icon scene.")
		return

	card.queue_free()
	await process_frame
	print("Catalog scene smoke test passed.")
	quit(0)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)

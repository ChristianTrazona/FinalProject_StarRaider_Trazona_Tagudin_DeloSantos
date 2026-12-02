extends Node

signal stars_changed(star_total: int)
signal wallet_changed(wallet_balance: float)
signal item_purchased(item_id: String)
signal cosmetics_changed(skin_id: String, trail_id: String)
signal audio_volume_changed(category: StringName, volume_percent: float)

const SAVE_PATH: String = "user://savegame.json"
const LEGACY_BEST_SCORE_PATH: String = "user://rocket_run_best.save"
var best_score: int = 0
var best_scores: Dictionary = {"Continuous": 0}
var star_total: int = 0
var wallet_balance: float = 0.0
var owned_models: Array[String] = ["cruiser"]
var owned_skins: Array[String] = ["default"]
var owned_trails: Array[String] = ["orange"]
var equipped_model: String = "cruiser"
var equipped_skin: String = "default"
var equipped_trail: String = "orange"
var shield_count: int = 0
var use_shield_next_run: bool = false
var menu_music_volume: float = 100.0
var game_music_volume: float = 100.0
var effects_volume: float = 100.0


# This loads saved values or keeps the default values for a new save.
func _ready() -> void:
	wallet_balance = ProgressionSettings.starting_wallet_balance
	load_data()


# This reads and checks saved data without stopping the game on a bad file.
func load_data() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		_load_legacy_best_score()
		save_data()
		_announce_saved_values()
		return

	var save_file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if save_file == null:
		push_warning("Save data could not be opened. Starting with default values.")
		save_data()
		_announce_saved_values()
		return

	var parser := JSON.new()
	var parse_result: int = parser.parse(save_file.get_as_text())
	if parse_result != OK or not parser.data is Dictionary:
		push_warning("Save data is invalid. Starting with default values.")
		save_data()
		_announce_saved_values()
		return

	var data: Dictionary = parser.data
	best_scores = _read_best_scores(data.get("best_scores", {}), data.get("best_score", 0))
	best_score = int(best_scores.get("Continuous", data.get("best_score", 0)))
	star_total = _read_nonnegative_int(data.get("star_total", 0), 0)
	wallet_balance = maxf(
		_read_number(
			data.get("wallet_balance", ProgressionSettings.starting_wallet_balance),
			ProgressionSettings.starting_wallet_balance
		),
		0.0
	)
	owned_models = _read_owned_items(data.get("owned_models", ["cruiser"]), ShopCatalog.items_for("model"))
	owned_skins = _read_owned_items(data.get("owned_skins", ["default"]), ShopCatalog.items_for("skin"))
	owned_trails = _read_owned_items(data.get("owned_trails", ["orange"]), ShopCatalog.items_for("trail"))
	equipped_model = _read_equipped(data.get("equipped_model", "cruiser"), owned_models, "cruiser")
	equipped_skin = _read_equipped(data.get("equipped_skin", "default"), owned_skins, "default")
	equipped_trail = _read_equipped(data.get("equipped_trail", "orange"), owned_trails, "orange")
	shield_count = _read_nonnegative_int(data.get("shield_count", 0), 0)
	var saved_shield_setting: Variant = data.get("use_shield_next_run", false)
	use_shield_next_run = saved_shield_setting if saved_shield_setting is bool else false
	use_shield_next_run = use_shield_next_run and shield_count > 0
	menu_music_volume = _read_volume(data, "menu_music_volume")
	game_music_volume = _read_volume(data, "game_music_volume")
	effects_volume = _read_volume(data, "effects_volume")
	save_data()
	_announce_saved_values()


# This adds a completed run's score and stars, then writes the save file.
func finish_run(run_score: int, stars_earned: int) -> void:
	best_score = maxi(int(best_scores.get("Continuous", best_score)), run_score)
	best_scores["Continuous"] = best_score
	star_total += maxi(stars_earned, 0)
	stars_changed.emit(star_total)
	save_data()

# This pays for a revive. Stars already collected this run (not saved yet) count toward the cost.
func pay_for_revive(unsaved_run_stars: int, cost: int) -> bool:
	var available: int = star_total + maxi(unsaved_run_stars, 0)
	if available < cost:
		return false
	star_total = available - cost
	stars_changed.emit(star_total)
	save_data()
	return true


# This restores every saved value to its starting state and saves the changes.
func reset_progress() -> void:
	best_score = 0
	best_scores = {"Continuous": 0}
	star_total = 0
	wallet_balance = ProgressionSettings.starting_wallet_balance
	owned_models = ["cruiser"]
	owned_skins = ["default"]
	owned_trails = ["orange"]
	equipped_model = "cruiser"
	equipped_skin = "default"
	equipped_trail = "orange"
	shield_count = 0
	use_shield_next_run = false
	save_data()
	stars_changed.emit(star_total)
	wallet_changed.emit(wallet_balance)
	cosmetics_changed.emit(equipped_skin, equipped_trail)


# This checks an item's price and purchases or equips it when affordable.
# The shop passes the category because some ids (violet, neon) exist in two sections.
func purchase_shop_item(item_id: String, category_hint: String = "") -> bool:
	var shield_item: Dictionary = ShopCatalog.get_item("shield", item_id)
	if not shield_item.is_empty() and (category_hint == "shield" or category_hint == ""):
		var shield_price: int = int(shield_item["price"])
		if star_total < shield_price:
			return false
		star_total -= shield_price
		shield_count += 1
		use_shield_next_run = true
		item_purchased.emit(item_id)
		stars_changed.emit(star_total)
		save_data()
		return true

	var category: String = category_hint
	if category == "":
		category = category_of(item_id)
	if category == "":
		push_error("Shop item '%s' is not in the item catalog." % item_id)
		return false

	var item: Dictionary = ShopCatalog.get_item(category, item_id)
	if item.is_empty():
		push_error("Shop item '%s' is not in the %s catalog." % [item_id, category])
		return false
	var owned_items: Array[String] = owned_for(category)
	if item_id in owned_items:
		equip_item(item_id, category)
		return true

	var price: int = int(item["price"])
	if star_total < price:
		return false

	star_total -= price
	owned_items.append(item_id)
	equip_item(item_id, category)
	item_purchased.emit(item_id)
	stars_changed.emit(star_total)
	save_data()
	return true


# This equips an item already owned by the player and saves the choice.
# The category is "model", "skin" (paint) or "trail".
func equip_item(item_id: String, category: String) -> bool:
	if not item_id in owned_for(category):
		return false

	match category:
		"model":
			equipped_model = item_id
		"skin":
			equipped_skin = item_id
		_:
			equipped_trail = item_id
	cosmetics_changed.emit(equipped_skin, equipped_trail)
	save_data()
	return true


# This returns which shop section an item id belongs to ("" when unknown).
func category_of(item_id: String) -> String:
	for category in ["model", "skin", "trail"]:
		if not ShopCatalog.get_item(category, item_id).is_empty():
			return category
	return ""


# This returns the catalog for one shop section.
func catalog_for(category: String) -> Array[Dictionary]:
	return ShopCatalog.items_for(category)


# This returns the owned-items list for one shop section.
func owned_for(category: String) -> Array[String]:
	match category:
		"model":
			return owned_models
		"skin":
			return owned_skins
		_:
			return owned_trails


# This finds the unowned ship or trail closest to the current star total.
func next_cosmetic_goal() -> Dictionary:
	var best_goal: Dictionary = {}
	var fewest_stars_needed: int = 2147483647
	var lowest_price: int = 2147483647
	for category in ["model", "trail"]:
		var owned_items: Array[String] = owned_for(category)
		for item in catalog_for(category):
			var item_id: String = str(item["id"])
			if item_id in owned_items:
				continue
			var price: int = int(item["price"])
			var stars_needed: int = maxi(price - star_total, 0)
			if stars_needed < fewest_stars_needed or (
				stars_needed == fewest_stars_needed and price < lowest_price
			):
				fewest_stars_needed = stars_needed
				lowest_price = price
				best_goal = {
					"name": str(item["name"]),
					"category": category,
					"stars_needed": stars_needed
				}
	return best_goal


# This lets the player enable a shield for the next run when one is owned.
func set_use_shield_next_run(use_shield: bool) -> void:
	use_shield_next_run = use_shield and shield_count > 0
	save_data()


# This changes and saves one independent audio category volume.
func set_audio_volume(category: StringName, volume_percent: float) -> void:
	var clamped_volume: float = clampf(volume_percent, 0.0, 100.0)
	match category:
		&"menu_music":
			menu_music_volume = clamped_volume
		&"game_music":
			game_music_volume = clamped_volume
		&"effects":
			effects_volume = clamped_volume
		_:
			push_error("Unknown audio volume category '%s'." % category)
			return
	audio_volume_changed.emit(category, clamped_volume)
	save_data()


# This uses one owned shield and remembers whether it protects the next run.
func take_shield_for_run() -> bool:
	if not use_shield_next_run or shield_count <= 0:
		return false

	shield_count -= 1
	use_shield_next_run = false
	save_data()
	return true


# This checks wallet balance and adds a bought star pack to the total.
func purchase_star_pack(pack_id: String) -> bool:
	var pack: Dictionary = ShopCatalog.get_item("star_pack", pack_id)
	if pack.is_empty():
		push_error("Star pack '%s' is not in the store catalog." % pack_id)
		return false

	var price: float = float(pack["price"])
	if wallet_balance + 0.0001 < price:
		return false

	wallet_balance = snappedf(wallet_balance - price, 0.01)
	star_total += int(pack["stars"])
	wallet_changed.emit(wallet_balance)
	stars_changed.emit(star_total)
	item_purchased.emit(pack_id)
	save_data()
	return true


# This adds ten simulated dollars and saves the updated wallet.
func add_funds() -> void:
	wallet_balance = snappedf(wallet_balance + ProgressionSettings.simulated_funds_award, 0.01)
	wallet_changed.emit(wallet_balance)
	save_data()


# This writes every saved game and shop value as JSON.
func save_data() -> void:
	var data: Dictionary = {
		"best_score": best_score,
		"best_scores": best_scores,
		"star_total": star_total,
		"wallet_balance": wallet_balance,
		"owned_models": owned_models,
		"owned_skins": owned_skins,
		"owned_trails": owned_trails,
		"equipped_model": equipped_model,
		"equipped_skin": equipped_skin,
		"equipped_trail": equipped_trail,
		"shield_count": shield_count,
		"use_shield_next_run": use_shield_next_run,
		"menu_music_volume": menu_music_volume,
		"game_music_volume": game_music_volume,
		"effects_volume": effects_volume
	}
	var save_file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if save_file == null:
		push_error("Save data could not be written.")
		return
	save_file.store_string(JSON.stringify(data, "\t"))


# This announces the loaded currency and wallet values to open screens.
func _announce_saved_values() -> void:
	stars_changed.emit(star_total)
	wallet_changed.emit(wallet_balance)
	cosmetics_changed.emit(equipped_skin, equipped_trail)


# This keeps only known shop items in an owned-items list.
func _read_owned_items(value: Variant, catalog: Array[Dictionary]) -> Array[String]:
	var owned: Array[String] = []
	if catalog.is_empty():
		push_error("Cannot validate saved ownership because the item catalog is empty.")
		return owned
	if value is Array:
		for item_id in value:
			if RocketShopData.find_item(catalog, str(item_id)).is_empty():
				continue
			if not str(item_id) in owned:
				owned.append(str(item_id))

	var free_item: String = str(catalog[0]["id"])
	if not free_item in owned:
		owned.append(free_item)
	return owned


# This uses the saved equipped item only when it is actually owned.
func _read_equipped(value: Variant, owned_items: Array[String], default_id: String) -> String:
	var saved_id: String = str(value)
	if saved_id in owned_items:
		return saved_id
	return default_id


# This safely reads a saved whole number and rejects malformed values.
func _read_nonnegative_int(value: Variant, default_value: int) -> int:
	if value is int:
		return maxi(value, 0)
	if value is float:
		return maxi(int(value), 0)
	if value is String and value.is_valid_int():
		return maxi(int(value), 0)
	return default_value


# This safely reads a saved number such as a wallet balance.
func _read_number(value: Variant, default_value: float) -> float:
	if value is int or value is float:
		return maxf(float(value), 0.0)
	if value is String and value.is_valid_float():
		return maxf(float(value), 0.0)
	return default_value


# This reads a saved percentage and clamps it to the slider's range.
func _read_volume(data: Dictionary, key: String) -> float:
	return clampf(_read_number(data.get(key, 100.0), 100.0), 0.0, 100.0)


# This keeps the best score when reading saves from the old mode selector.
func _read_best_scores(value: Variant, old_best_score: Variant) -> Dictionary:
	var scores: Dictionary = {"Continuous": 0}
	if value is Dictionary:
		scores["Continuous"] = _read_nonnegative_int(
			value.get("Continuous", value.get("Normal", old_best_score)), 0
		)
	else:
		scores["Continuous"] = _read_nonnegative_int(old_best_score, 0)
	return scores


# This carries forward a best score from the earlier Rocket Run save file.
func _load_legacy_best_score() -> bool:
	if not FileAccess.file_exists(LEGACY_BEST_SCORE_PATH):
		return false

	var legacy_file := FileAccess.open(LEGACY_BEST_SCORE_PATH, FileAccess.READ)
	if legacy_file == null:
		push_warning("The earlier best score could not be opened.")
		return false
	var legacy_text: String = legacy_file.get_as_text().strip_edges()
	if not legacy_text.is_valid_int():
		push_warning("The earlier best score was invalid and was not imported.")
		return false
	best_score = maxi(int(legacy_text), 0)
	best_scores["Continuous"] = best_score
	return true

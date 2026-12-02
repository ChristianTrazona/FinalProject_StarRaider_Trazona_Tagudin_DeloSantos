extends Node

@export var models: Array[PackedScene] = []
@export var skins: Array[PackedScene] = []
@export var trails: Array[PackedScene] = []
@export var shields: Array[PackedScene] = []
@export var star_packs: Array[PackedScene] = []

var _models: Array[Dictionary] = []
var _skins: Array[Dictionary] = []
var _trails: Array[Dictionary] = []
var _shields: Array[Dictionary] = []
var _star_packs: Array[Dictionary] = []


func _ready() -> void:
	_load_category(models, "model", _models)
	_load_category(skins, "skin", _skins)
	_load_category(trails, "trail", _trails)
	_load_category(shields, "shield", _shields)
	_load_category(star_packs, "star_pack", _star_packs)


func items_for(category: String) -> Array[Dictionary]:
	match category:
		"model":
			return _models
		"skin":
			return _skins
		"trail":
			return _trails
		"shield":
			return _shields
		"star_pack":
			return _star_packs
		_:
			return []


func get_item(category: String, item_id: String) -> Dictionary:
	return RocketShopData.find_item(items_for(category), item_id)


func _load_category(scenes: Array[PackedScene], category: String, destination: Array[Dictionary]) -> void:
	var seen_ids: Dictionary = {}
	for item_scene in scenes:
		if item_scene == null:
			push_error("The %s catalog contains a missing item scene." % category)
			continue
		var item := item_scene.instantiate() as Node2D
		if item == null or not item.has_method("to_catalog_entry"):
			push_error("A %s catalog scene is missing its item data script." % category)
			if item != null:
				item.free()
			continue
		var item_data: Dictionary = item.call("to_catalog_entry")
		if str(item.get("category")) != category:
			push_error("Catalog item '%s' is in the wrong category list." % item_data.get("id", ""))
			item.free()
			continue
		var item_id: String = str(item_data.get("id", ""))
		if item_id.is_empty():
			push_error("A %s catalog item has an empty id." % category)
		elif seen_ids.has(item_id):
			push_error("Duplicate %s catalog id '%s'." % [category, item_id])
		else:
			seen_ids[item_id] = true
			destination.append(item_data)
		item.free()

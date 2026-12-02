extends Node2D

@export_enum("model", "skin", "trail", "shield", "star_pack") var category: String = "model"
@export var item_id: String = ""
@export var item_name: String = ""
@export var price: int = 0
@export var item_color: Color = Color.WHITE
@export_multiline var description: String = ""

@export var width: float = 62.0
@export var thruster_y: float = 8.0
@export var paint_hue: float = 0.0
@export var recolor: bool = false

@export var trail_flame: Array[Color] = []
@export var trail_spark: Array[Color] = []
@export var trail_second: Array[Color] = []

@export var star_count: int = 0
@export var pack_price: float = 0.0


func to_catalog_entry() -> Dictionary:
	var entry: Dictionary = {
		"id": item_id,
		"name": item_name,
		"price": pack_price if category == "star_pack" else price,
		"color": item_color,
		"description": description
	}
	match category:
		"model":
			var visual := get_node_or_null("Visual") as Sprite2D
			entry["texture"] = visual.texture if visual != null else null
			entry["width"] = width
			entry["thruster_y"] = thruster_y
			entry["paint_hue"] = paint_hue
		"skin":
			entry["recolor"] = recolor
		"trail":
			entry["style"] = {
				"flame": trail_flame,
				"spark": trail_spark
			}
			if not trail_second.is_empty():
				entry["style"]["second"] = trail_second
		"star_pack":
			entry["stars"] = star_count
	return entry

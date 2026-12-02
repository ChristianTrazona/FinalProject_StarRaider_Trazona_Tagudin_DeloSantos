extends RefCounted
class_name RocketShopData

# This finds one item in a category list populated from the catalog scene.
static func find_item(items: Array[Dictionary], item_id: String) -> Dictionary:
	for item in items:
		if str(item["id"]) == item_id:
			return item
	return {}


# This builds the paint material for one rocket paint (the shop and the player share it).
static func make_paint_material(skin: Dictionary, model: Dictionary = {}) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/ship_paint.gdshader") as Shader
	material.set_shader_parameter("recolor", bool(skin.get("recolor", false)))
	material.set_shader_parameter("accent_color", skin.get("color", Color.WHITE))
	material.set_shader_parameter("source_hue", float(model.get("paint_hue", 0.0)))
	return material

@tool
extends Control

@onready var star_polygon: Polygon2D = $Star


func _ready() -> void:
	_update_star_size()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and is_node_ready():
		_update_star_size()


func _update_star_size() -> void:
	star_polygon.position = size / 2.0
	var star_scale: float = minf(size.x, size.y) / 24.0
	star_polygon.scale = Vector2(star_scale, star_scale)

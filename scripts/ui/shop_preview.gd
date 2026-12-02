extends Node2D
class_name ShopPreview

@export var ship_bob_amount: float = 4.0
@export var ship_bob_speed: float = 2.2
@export var ship_rotation_amount: float = 0.035
@export var ship_rotation_speed: float = 1.6
@export_range(0.0, 1.0) var ship_position_x_ratio: float = 0.3
@export var asteroid_speed: float = 72.0
@export var pillar_width: float = 44.0
@export var pillar_overscan: float = 10.0
@export_range(0.0, 1.0) var asteroid_start_x_ratio: float = 0.72
@export var star_speed: float = 12.0
@export var star_speed_step: float = 5.0
@export var star_wrap_margin: float = 4.0
@export var upper_gap_center_ratio: float = 0.45
@export var lower_gap_center_ratio: float = 0.55
@export var gap_size_ratio: float = 0.42
@export var asteroid_drift_amplitude: float = 5.0
@export var asteroid_drift_frequency: float = 0.75
@export var shield_ring_radius: float = 43.0
@export_range(3, 128, 1) var shield_ring_segments: int = 48
@export var reference_viewport_size: Vector2 = Vector2(320.0, 180.0)

@onready var background: Sprite2D = %Background
@onready var stars_root: Node2D = %Stars
@onready var ship_root: Node2D = %ShipRoot
@onready var ship_sprite: Sprite2D = %ShipSprite
@onready var shield_ring: Line2D = %ShieldRing
@onready var top_asteroid: Sprite2D = %TopAsteroid
@onready var bottom_asteroid: Sprite2D = %BottomAsteroid

var trail_effect: TrailEffect
var viewport_size: Vector2
var elapsed: float = 0.0
var stars: Array[Polygon2D] = []
var star_ratios: Array[Vector2] = []
var star_speeds: Array[float] = []
var obstacle_x: float = 0.0
var obstacle_top_y: float = 0.0
var obstacle_bottom_y: float = 0.0
var gap_index: int = 0
var ship_base_y: float = 0.0
var current_model_id: String = ""
var current_skin_id: String = ""
var current_trail_id: String = ""


func _ready() -> void:
	viewport_size = get_viewport_rect().size
	for child in stars_root.get_children():
		var star := child as Polygon2D
		stars.append(star)
		star_ratios.append(star.position / reference_viewport_size)
	for index in stars.size():
		star_speeds.append(star_speed + float(index % 3) * star_speed_step)
	_create_trail_effect()
	_configure_shield_ring()
	_resize_preview()
	get_viewport().size_changed.connect(_resize_preview)


func _create_trail_effect() -> void:
	trail_effect = TrailEffect.new()
	trail_effect.world_space = false
	trail_effect.scale = Vector2(0.62, 0.62)
	trail_effect.z_index = -1
	ship_root.add_child(trail_effect)


func _resize_preview() -> void:
	var new_size: Vector2 = get_viewport_rect().size
	viewport_size = new_size
	var background_texture: Texture2D = background.texture
	background.scale = viewport_size / Vector2(
		float(background_texture.get_width()), float(background_texture.get_height())
	)
	for index in stars.size():
		stars[index].position = star_ratios[index] * viewport_size
	ship_base_y = viewport_size.y * 0.5
	ship_root.position = Vector2(viewport_size.x * ship_position_x_ratio, ship_base_y)
	obstacle_x = viewport_size.x * asteroid_start_x_ratio
	_set_obstacle_gap()


func set_loadout(model_id: String, skin_id: String, trail_id: String, show_shield: bool) -> void:
	var model: Dictionary = ShopCatalog.get_item("model", model_id)
	var skin: Dictionary = ShopCatalog.get_item("skin", skin_id)
	var trail: Dictionary = ShopCatalog.get_item("trail", trail_id)
	if model.is_empty():
		push_error("Shop preview model '%s' is not in the item catalog." % model_id)
		return
	if skin.is_empty():
		push_error("Shop preview skin '%s' is not in the item catalog." % skin_id)
		return
	if trail.is_empty():
		push_error("Shop preview trail '%s' is not in the item catalog." % trail_id)
		return

	var model_changed: bool = model_id != current_model_id or skin_id != current_skin_id
	var trail_changed: bool = trail_id != current_trail_id
	if model_changed:
		var texture := model["texture"] as Texture2D
		if texture == null:
			push_error("Could not load the shop preview ship texture for '%s'." % model_id)
			return
		ship_sprite.texture = texture
		var display_width: float = float(model.get("width", 62.0))
		var sprite_scale: float = display_width / maxf(float(texture.get_width()), 1.0)
		ship_sprite.scale = Vector2(sprite_scale, sprite_scale)
		ship_sprite.material = RocketShopData.make_paint_material(skin, model)
		current_model_id = model_id
		current_skin_id = skin_id

	if model_changed or trail_changed:
		var display_width: float = float(model.get("width", 62.0))
		trail_effect.position = Vector2(-display_width / 2.0 + 6.0, 0.0)
		trail_effect.setup(trail.get("style", {}) as Dictionary, float(model.get("thruster_y", 8.0)))
		trail_effect.set_active(true)
		current_trail_id = trail_id

	shield_ring.visible = show_shield


func _process(delta: float) -> void:
	elapsed += delta
	ship_root.position.y = ship_base_y + sin(elapsed * ship_bob_speed) * ship_bob_amount
	ship_root.rotation = sin(elapsed * ship_rotation_speed) * ship_rotation_amount

	for index in stars.size():
		stars[index].position.x -= star_speeds[index] * delta
		if stars[index].position.x < -star_wrap_margin:
			stars[index].position.x = viewport_size.x + star_wrap_margin

	obstacle_x -= asteroid_speed * delta
	if obstacle_x < -pillar_width:
		obstacle_x = viewport_size.x + pillar_width
		gap_index = 1 - gap_index
		_set_obstacle_gap()
	var drift: float = sin(elapsed * asteroid_drift_frequency) * asteroid_drift_amplitude
	top_asteroid.position = Vector2(obstacle_x, obstacle_top_y + drift)
	bottom_asteroid.position = Vector2(obstacle_x, obstacle_bottom_y + drift)


func _set_obstacle_gap() -> void:
	var gap_ratio: float = upper_gap_center_ratio if gap_index == 0 else lower_gap_center_ratio
	var gap_size: float = viewport_size.y * gap_size_ratio
	var gap_top: float = viewport_size.y * gap_ratio - gap_size / 2.0
	var gap_bottom: float = viewport_size.y * gap_ratio + gap_size / 2.0
	obstacle_top_y = _configure_asteroid(
		top_asteroid, gap_top, true, gap_top + pillar_overscan
	)
	obstacle_bottom_y = _configure_asteroid(
		bottom_asteroid, gap_bottom, false,
		viewport_size.y - gap_bottom + pillar_overscan
	)


func _configure_shield_ring() -> void:
	var points := PackedVector2Array()
	for index in shield_ring_segments + 1:
		var angle: float = TAU * float(index) / float(shield_ring_segments)
		points.append(Vector2(cos(angle), sin(angle)) * shield_ring_radius)
	shield_ring.points = points
	shield_ring.closed = true


func _configure_asteroid(
	asteroid: Sprite2D,
	gap_edge_y: float,
	is_top: bool,
	needed_height: float
) -> float:
	var texture: Texture2D = asteroid.texture
	var texture_width: float = maxf(float(texture.get_width()), 1.0)
	var texture_height: float = float(texture.get_height())
	var pixel_scale: float = pillar_width / texture_width
	var rows: float = minf(maxf(needed_height, 1.0) / pixel_scale, texture_height)
	var shown_height: float = rows * pixel_scale
	asteroid.region_enabled = true
	asteroid.region_rect = Rect2(0.0, texture_height - rows, texture_width, rows)
	asteroid.flip_v = not is_top
	asteroid.scale = Vector2(pixel_scale, pixel_scale)
	var base_y: float
	if is_top:
		base_y = gap_edge_y - shown_height / 2.0
	else:
		base_y = gap_edge_y + shown_height / 2.0
	asteroid.position = Vector2(obstacle_x, base_y)
	return base_y

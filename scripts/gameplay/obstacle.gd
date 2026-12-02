extends Area2D
class_name AsteroidObstacle

signal hit_player
signal passed_player
signal collected_star

@export var asteroid_width: float = 76.0
# How far the asteroid images stretch past the screen edge so their rounded ends stay off-screen.
@export var sprite_edge_overscan: float = 40.0

@onready var top_visual: Polygon2D = $TopVisual
@onready var bottom_visual: Polygon2D = $BottomVisual
@onready var top_collision: CollisionShape2D = $TopCollision
@onready var bottom_collision: CollisionShape2D = $BottomCollision
@onready var top_sprite: Sprite2D = $TopSprite
@onready var bottom_sprite: Sprite2D = $BottomSprite
@onready var star_area: Area2D = $StarArea
@onready var star_visual: Polygon2D = $StarArea/StarVisual
@onready var star_picture: Sprite2D = $StarArea/StarVisual/StarPicture

@export var scroll_speed: float = 240.0
@export var player_x: float = 170.0
@export var asteroid_height: float = 540.0
@export var gap_size: float = 190.0
@export var vertical_motion_amplitude: float = 0.0
@export var motion_frequency: float = 0.0
@export var initial_motion_time: float = 0.0

var motion_time: float = 0.0
var has_passed_player: bool = false
var star_was_collected: bool = false
var is_active: bool = true


# This connects the asteroid and bonus-star collision signals.
func _ready() -> void:
	body_entered.connect(_on_body_entered)
	star_area.body_entered.connect(_on_star_body_entered)
	_fit_star_picture()


# This builds asteroid shapes and positions a star inside the safe gap.
func setup(
	screen_height: float,
	gap_center_y: float,
	new_gap_size: float,
	include_star: bool,
	speed: float,
	rocket_x: float,
	motion_amplitude: float,
	motion_speed: float
) -> void:
	asteroid_height = screen_height
	gap_size = new_gap_size
	scroll_speed = speed
	player_x = rocket_x
	vertical_motion_amplitude = motion_amplitude
	motion_frequency = motion_speed
	var time_to_player: float = maxf(
		(get_viewport_rect().size.x - player_x) / maxf(speed, 0.01), 0.0
	)
	motion_time = initial_motion_time - time_to_player
	var gap_top: float = gap_center_y - gap_size / 2.0
	var gap_bottom: float = gap_center_y + gap_size / 2.0

	var top_shape := top_collision.shape as RectangleShape2D
	var bottom_shape := bottom_collision.shape as RectangleShape2D
	top_shape.size = Vector2(asteroid_width, maxf(gap_top, 1.0))
	top_collision.position = Vector2(0, gap_top / 2.0)
	bottom_shape.size = Vector2(asteroid_width, maxf(screen_height - gap_bottom, 1.0))
	bottom_collision.position = Vector2(0, (gap_bottom + screen_height) / 2.0)
	top_visual.polygon = PackedVector2Array([
		Vector2(-38, 0), Vector2(38, 0), Vector2(38, gap_top - 20),
		Vector2(24, gap_top - 13), Vector2(12, gap_top - 19),
		Vector2(0, gap_top - 5), Vector2(-16, gap_top - 16),
		Vector2(-27, gap_top - 8), Vector2(-38, gap_top - 18)
	])
	bottom_visual.polygon = PackedVector2Array([
		Vector2(-38, gap_bottom + 18), Vector2(-26, gap_bottom + 9),
		Vector2(-12, gap_bottom + 17), Vector2(3, gap_bottom + 5),
		Vector2(18, gap_bottom + 15), Vector2(28, gap_bottom + 8),
		Vector2(38, gap_bottom + 18), Vector2(38, screen_height),
		Vector2(-38, screen_height)
	])
	star_area.position = Vector2(0, gap_center_y)
	star_area.visible = include_star
	star_area.monitoring = include_star
	_apply_asteroid_texture(gap_top, gap_bottom)


# This scrolls the obstacle, awards one pass, and removes it off-screen.
func _process(delta: float) -> void:
	if not is_active:
		return

	motion_time += delta
	position.y = sin(motion_time * motion_frequency) * vertical_motion_amplitude
	position.x -= scroll_speed * delta
	if not has_passed_player and position.x < player_x - asteroid_width / 2.0 - 24.0:
		has_passed_player = true
		passed_player.emit()
	if position.x < -asteroid_width:
		queue_free()


# This pauses or resumes movement when a game begins or ends.
func set_active(active: bool) -> void:
	is_active = active


# This reports a collision with the rocket.
func _on_body_entered(body: Node2D) -> void:
	if body is RocketPlayer:
		hit_player.emit()


# This hides the collectible and awards its bonus only once.
func _on_star_body_entered(body: Node2D) -> void:
	if body is RocketPlayer and not star_was_collected:
		star_was_collected = true
		star_area.set_deferred("monitoring", false)
		star_visual.visible = false
		collected_star.emit()


# This swaps the placeholder polygons for the asteroid pillar picture.
func _apply_asteroid_texture(gap_top: float, gap_bottom: float) -> void:
	var texture: Texture2D = top_sprite.texture
	if texture == null:
		return
	top_visual.visible = false
	bottom_visual.visible = false
	_configure_asteroid_sprite(
		top_sprite, texture, gap_top, true, gap_top + sprite_edge_overscan
	)
	_configure_asteroid_sprite(
		bottom_sprite, texture, gap_bottom, false,
		asteroid_height - gap_bottom + sprite_edge_overscan
	)


# This shows the right amount of the pillar picture (without stretching it) so the
# jagged rocky end always touches the gap and the other end runs off the screen.
func _configure_asteroid_sprite(
	asteroid_sprite: Sprite2D,
	texture: Texture2D,
	gap_edge_y: float,
	is_top_pillar: bool,
	needed_height: float
) -> void:
	var texture_width: float = maxf(float(texture.get_width()), 1.0)
	var texture_height: float = float(texture.get_height())
	var pixel_scale: float = asteroid_width / texture_width
	var rows: float = minf(maxf(needed_height, 1.0) / pixel_scale, texture_height)
	var shown_height: float = rows * pixel_scale

	asteroid_sprite.texture = texture
	asteroid_sprite.region_enabled = true
	# The jagged end is at the bottom of the picture: the top pillar uses it as is,
	# and the bottom pillar flips it so the jagged end faces up toward the gap.
	asteroid_sprite.region_rect = Rect2(0.0, texture_height - rows, texture_width, rows)
	asteroid_sprite.flip_v = not is_top_pillar
	asteroid_sprite.scale = Vector2(pixel_scale, pixel_scale)
	if is_top_pillar:
		asteroid_sprite.position = Vector2(0.0, gap_edge_y - shown_height / 2.0)
	else:
		asteroid_sprite.position = Vector2(0.0, gap_edge_y + shown_height / 2.0)
	asteroid_sprite.visible = true


# This sizes the scene-assigned star picture to the existing collectible width.
func _fit_star_picture() -> void:
	if star_picture.texture == null:
		return
	var fit_scale: float = 46.0 / maxf(float(star_picture.texture.get_width()), 1.0)
	star_picture.scale = Vector2(fit_scale, fit_scale)

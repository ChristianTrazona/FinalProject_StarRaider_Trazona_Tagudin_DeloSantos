extends CharacterBody2D
class_name RocketPlayer

signal player_died
signal jumped

@export var gravity: float = 900.0
@export var jump_force: float = -360.0
@export var shield_collision_grace_seconds: float = 0.75
@export var rocket_start_position: Vector2 = Vector2(170, 270)
@export var revive_grace_seconds: float = 2.0
@export var boundary_margin: float = 18.0
@export var rotation_response: float = 5.0
@export var rocket_texture_path: String = "res://assets/rocket.png"

@onready var rocket_body: Polygon2D = $RocketBody
@onready var rocket_sprite: Sprite2D = $RocketSprite
@onready var thruster: CPUParticles2D = $Thruster
@onready var shield_glow: Polygon2D = $ShieldGlow

var trail_effect: TrailEffect = null

var is_alive: bool = false
var shield_active: bool = false
var collision_grace_remaining: float = 0.0


# This prepares the optional rocket sprite and configures its flame trail.
func _ready() -> void:
	_make_trail_effect()
	_set_thrusters(false)
	shield_glow.visible = false
	_apply_rocket_texture()


# This resets the rocket and turns it on for a new run.
func start_run(use_shield: bool) -> void:
	global_position = rocket_start_position
	velocity = Vector2.ZERO
	rotation = 0.0
	is_alive = true
	shield_active = use_shield
	collision_grace_remaining = 0.0
	shield_glow.visible = shield_active
	_set_thrusters(true)


# This applies gravity, moves the rocket, and tilts it with its motion.
func _physics_process(delta: float) -> void:
	if not is_alive:
		return

	collision_grace_remaining = maxf(collision_grace_remaining - delta, 0.0)
	if shield_glow.visible and not shield_active and collision_grace_remaining <= 0.0:
		shield_glow.visible = false
	velocity.y += gravity * delta
	velocity.x = 0.0
	move_and_slide()
	var target_tilt: float = clampf(velocity.y / 650.0, -0.45, 0.65)
	rotation = lerp_angle(rotation, target_tilt, delta * rotation_response)

	var screen_height: float = get_viewport_rect().size.y
	if global_position.y < boundary_margin:
		global_position.y = boundary_margin
		handle_collision()
		if is_alive:
			velocity.y = absf(jump_force)
	elif global_position.y > screen_height - boundary_margin:
		global_position.y = clampf(
			global_position.y, boundary_margin, screen_height - boundary_margin
		)
		handle_collision()
		if is_alive:
			velocity.y = jump_force


# This brings the rocket back after a crash, safe from hits for a couple of seconds.
func revive() -> void:
	var screen_height: float = get_viewport_rect().size.y
	global_position = Vector2(rocket_start_position.x, screen_height / 2.0)
	velocity = Vector2(0.0, jump_force)
	rotation = 0.0
	is_alive = true
	shield_active = false
	collision_grace_remaining = revive_grace_seconds
	shield_glow.visible = true
	_set_thrusters(true)


# This gives the rocket an upward push when the player jumps.
func jump() -> void:
	if not is_alive:
		return

	velocity.y = jump_force
	jumped.emit()


# This stops the rocket and reports that it hit something.
func die() -> void:
	if not is_alive:
		return

	is_alive = false
	velocity = Vector2.ZERO
	_set_thrusters(false)
	player_died.emit()


# This lets an active shield absorb one collision before the rocket can die.
func handle_collision() -> void:
	if not is_alive or collision_grace_remaining > 0.0:
		return
	if shield_active:
		shield_active = false
		collision_grace_remaining = shield_collision_grace_seconds
		shield_glow.visible = false
		return
	die()


# This shows the chosen rocket model with its paint and thruster trail color.
func apply_loadout(
	model: Dictionary, skin: Dictionary, trail_color: Color, trail: Dictionary = {}
) -> void:
	var texture: Texture2D = model.get("texture") as Texture2D
	if texture != null:
		rocket_sprite.texture = texture
		var display_width: float = float(model.get("width", 60.0))
		var sprite_scale: float = display_width / float(texture.get_width())
		rocket_sprite.scale = Vector2(sprite_scale, sprite_scale)
		rocket_sprite.modulate = Color.WHITE
		rocket_sprite.material = RocketShopData.make_paint_material(skin, model)
		rocket_sprite.visible = true
		rocket_body.visible = false
		var window := get_node_or_null("RocketWindow") as Node2D
		if window != null:
			window.visible = false
		# The flame comes out of the back of this model's engines.
		thruster.position = Vector2(-display_width / 2.0 + 2.0, 0.0)
		thruster.emission_rect_extents = Vector2(2.0, float(model.get("thruster_y", 7.0)))
		_apply_trail_effect(trail, -display_width / 2.0 + 6.0, float(model.get("thruster_y", 7.0)))
	thruster.color = trail_color


# This uses an optional sprite from assets or keeps the colored placeholder.
func _apply_rocket_texture() -> void:
	if not ResourceLoader.exists(rocket_texture_path):
		return

	var texture_resource: Resource = load(rocket_texture_path)
	if texture_resource is Texture2D:
		rocket_sprite.texture = texture_resource
		rocket_sprite.visible = true
		rocket_body.visible = false
	else:
		push_error("The rocket asset at %s is not a Texture2D." % rocket_texture_path)


# This creates the particle flame that comes out of the engines.
func _make_trail_effect() -> void:
	trail_effect = TrailEffect.new()
	trail_effect.name = "TrailEffect"
	trail_effect.z_index = -1
	add_child(trail_effect)


# This builds the equipped trail at the back of the ship (its engines).
func _apply_trail_effect(trail: Dictionary, engine_x: float, engine_spread: float) -> void:
	if trail_effect == null:
		return
	trail_effect.position = Vector2(engine_x, 0.0)
	trail_effect.setup(trail.get("style", {}) as Dictionary, engine_spread)
	trail_effect.set_active(is_alive)


# This turns the particle flame (or the old simple spark trail) on or off.
func _set_thrusters(active: bool) -> void:
	if trail_effect != null and trail_effect.has_effect:
		thruster.emitting = false
		trail_effect.set_active(active)
	else:
		thruster.emitting = active

extends Node2D
class_name TrailEffect

# A thruster flame made only from Godot particles (no pictures): glowing, additive
# layers colored by a gradient, plus a few sparks. Used by the rocket and the shop preview.

static var _soft_texture: Texture2D = null

# true in the game (the flame stays in the world, so it bends when the rocket moves);
# false in the shop preview (the flame stays attached to the ship picture).
var world_space: bool = true

var particle_layers: Array[CPUParticles2D] = []
var glow: Sprite2D = null
var glow_time: float = 0.0
var has_effect: bool = false


# This makes (once) a soft round blob that every particle uses.
static func soft_texture() -> Texture2D:
	if _soft_texture == null:
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		gradient.colors = PackedColorArray([
			Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)
		])
		var texture := GradientTexture2D.new()
		texture.gradient = gradient
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(0.5, 0.5)
		texture.fill_to = Vector2(1.0, 0.5)
		texture.width = 64
		texture.height = 64
		_soft_texture = texture
	return _soft_texture


# This builds the flame for one trail style. "spread" is how tall the engine area is.
func setup(style: Dictionary, spread: float = 8.0) -> void:
	for child in get_children():
		child.queue_free()
	particle_layers.clear()
	glow = null
	has_effect = false
	if style.is_empty():
		return

	var flame: Array = style.get("flame", [])
	if flame.size() < 2:
		return

	# Big soft flame body.
	particle_layers.append(
		_make_layer(flame, 34, 0.5, 150.0, 230.0, 0.28, 0.48, 7.0, spread)
	)
	# Hot, short bright core near the engines.
	var core: Array = [
		Color(1, 1, 1, 1), flame[1],
		Color(flame[1].r, flame[1].g, flame[1].b, 0.0)
	]
	particle_layers.append(
		_make_layer(core, 16, 0.22, 60.0, 110.0, 0.2, 0.32, 4.0, spread * 0.6)
	)
	# A second, wider flame for the legendary trail.
	var second: Array = style.get("second", [])
	if second.size() >= 2:
		particle_layers.append(
			_make_layer(second, 26, 0.6, 110.0, 190.0, 0.2, 0.36, 16.0, spread * 1.3)
		)
	# Small sparks flying away.
	var sparks: Array = style.get("spark", [])
	if sparks.size() >= 2:
		particle_layers.append(
			_make_layer(sparks, 12, 0.7, 170.0, 300.0, 0.06, 0.12, 22.0, spread * 1.2)
		)

	for layer in particle_layers:
		add_child(layer)

	glow = Sprite2D.new()
	glow.texture = soft_texture()
	glow.modulate = Color(flame[1].r, flame[1].g, flame[1].b, 0.85)
	glow.scale = Vector2(0.5, 0.42)
	glow.material = _additive_material()
	add_child(glow)
	has_effect = true


# This starts or stops the flame (the sparks already in the air fade out by themselves).
func set_active(active: bool) -> void:
	for layer in particle_layers:
		layer.emitting = active
	if glow != null:
		glow.visible = active


# This makes the glow at the engines pulse.
func _process(delta: float) -> void:
	if glow == null or not glow.visible:
		return
	glow_time += delta
	var pulse: float = (
		1.0 + 0.12 * sin(glow_time * 26.0)
		+ 0.06 * sin(glow_time * 41.0 + 1.1)
	)
	glow.scale = Vector2(0.5, 0.42) * pulse


# This creates one layer of particles that fly backward and fade through a color gradient.
func _make_layer(
	colors: Array, amount: int, lifetime: float, speed_min: float, speed_max: float,
	scale_min: float, scale_max: float, spread_degrees: float, extent_y: float
) -> CPUParticles2D:
	var particles := CPUParticles2D.new()
	particles.amount = amount
	particles.lifetime = lifetime
	particles.preprocess = lifetime
	particles.emitting = false
	particles.local_coords = not world_space
	particles.texture = soft_texture()
	particles.material = _additive_material()
	particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	particles.emission_rect_extents = Vector2(1.0, maxf(extent_y, 1.0))
	particles.direction = Vector2(-1, 0)
	particles.spread = spread_degrees
	particles.gravity = Vector2.ZERO
	particles.initial_velocity_min = speed_min
	particles.initial_velocity_max = speed_max
	particles.scale_amount_min = scale_min
	particles.scale_amount_max = scale_max
	particles.scale_amount_curve = _shrink_curve()
	particles.color_ramp = _make_ramp(colors)
	return particles


# This turns a list of colors into an even gradient (first color = newest, last = oldest).
func _make_ramp(colors: Array) -> Gradient:
	var gradient := Gradient.new()
	var offsets := PackedFloat32Array()
	var packed := PackedColorArray()
	for i in colors.size():
		offsets.append(float(i) / float(colors.size() - 1))
		packed.append(colors[i] as Color)
	gradient.offsets = offsets
	gradient.colors = packed
	return gradient


# This makes particles start big and shrink to nothing.
func _shrink_curve() -> Curve:
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 1.0))
	curve.add_point(Vector2(0.35, 0.85))
	curve.add_point(Vector2(1.0, 0.0))
	return curve


# This makes the "add light" blend mode so the flame glows on dark space.
func _additive_material() -> CanvasItemMaterial:
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return additive

extends Node2D
class_name ObstacleSpawner

signal obstacle_passed
signal bonus_collected
signal player_hit

const OBSTACLE_SCENE: PackedScene = preload("res://scenes/obstacle.tscn")
@export var rocket_x: float = 170.0
@export var safe_gap_edge_margin: float = 48.0
@export_range(0.0, 1.0) var safe_reach_fraction: float = 0.78
@export var moving_pair_score_start: int = 25
@export var moving_pair_score_max: int = 100
@export var moving_pair_frequency_start: float = 0.8
@export var moving_pair_frequency_max: float = 1.35
@export var moving_pair_amplitude_start: float = 16.0
@export var moving_pair_amplitude_max: float = 32.0
@export var moving_pair_every: int = 3
@export var wave_score_start: int = 30
@export var wave_score_max: int = 100
@export var wave_length: int = 3
@export var wave_interval_start: float = 10.0
@export var wave_interval_max: float = 4.0
@export_range(0.0, 0.5) var wave_spacing_reduction: float = 0.15
@export_range(0.0, 1.0) var wave_gap_shift_fraction: float = 0.7
# Seconds between taps that a normal player can keep up. Set to 0 to allow only one jump per gap.
@export var comfortable_tap_interval: float = 0.4

var distance_until_next_obstacle: float = 0.0
var score: int = 0
var obstacles_created: int = 0
var is_spawning: bool = false
var difficulty: float = 0.0
var current_speed: float = 0.0
var current_gap_size: float = 0.0
var current_obstacle_distance: float = 0.0
var current_gap_height_range: float = 0.0
var last_gap_center: float = -1.0
var last_gap_motion_amplitude: float = 0.0
var wave_pairs_remaining: int = 0
var wave_cooldown_pairs: int = 0
var wave_direction: int = 1
var rocket_gravity: float = 900.0
var rocket_jump_force: float = -360.0


# This seeds random gaps and prepares the spawner when the scene opens.
func _ready() -> void:
	randomize()


# This moves the obstacle schedule forward at the current scrolling speed.
func _process(delta: float) -> void:
	if not is_spawning:
		return

	distance_until_next_obstacle -= current_speed * delta
	if distance_until_next_obstacle <= 0.0:
		_spawn_obstacle()


# This clears old asteroids and starts a run with its easy starting values.
func start_spawning(
	starting_speed: float,
	starting_gap: float,
	starting_distance: float,
	starting_gap_range: float
) -> void:
	for obstacle in get_children():
		obstacle.queue_free()
	score = 0
	obstacles_created = 0
	difficulty = 0.0
	last_gap_center = -1.0
	wave_pairs_remaining = 0
	wave_cooldown_pairs = 0
	wave_direction = 1
	current_speed = starting_speed
	current_gap_size = starting_gap
	current_obstacle_distance = starting_distance
	current_gap_height_range = starting_gap_range
	last_gap_motion_amplitude = 0.0
	distance_until_next_obstacle = current_speed * 0.7
	is_spawning = true


# This stops new pairs and freezes any pair still on screen.
func stop_spawning() -> void:
	is_spawning = false
	for obstacle in get_children():
		if obstacle is AsteroidObstacle:
			obstacle.set_active(false)


# This continues the run after a revive.
func resume_spawning() -> void:
	is_spawning = true
	for obstacle in get_children():
		if obstacle is AsteroidObstacle:
			obstacle.set_active(true)


# This removes asteroids around the rocket so a revive never starts inside one.
func clear_near(min_x: float, max_x: float) -> void:
	for obstacle in get_children():
		if obstacle is AsteroidObstacle and obstacle.position.x > min_x and obstacle.position.x < max_x:
			obstacle.queue_free()


# This updates the live run values and speeds up obstacles already on screen.
func set_difficulty_values(
	new_difficulty: float,
	new_speed: float,
	new_gap_size: float,
	new_obstacle_distance: float,
	new_gap_height_range: float
) -> void:
	difficulty = clampf(new_difficulty, 0.0, 1.0)
	current_speed = new_speed
	current_gap_size = new_gap_size
	current_obstacle_distance = new_obstacle_distance
	current_gap_height_range = new_gap_height_range
	for obstacle in get_children():
		if obstacle is AsteroidObstacle:
			obstacle.scroll_speed = current_speed
			if obstacle.vertical_motion_amplitude > 0.0:
				obstacle.motion_frequency = _get_motion_frequency()


# This shares the player's Inspector physics values with the fair-gap calculation.
func set_reach_physics(gravity_value: float, jump_force_value: float) -> void:
	rocket_gravity = gravity_value
	rocket_jump_force = jump_force_value


# This updates the score used for score-scaled asteroid movement.
func set_score(new_score: int) -> void:
	score = new_score
	for obstacle in get_children():
		if obstacle is AsteroidObstacle and obstacle.vertical_motion_amplitude > 0.0:
			obstacle.motion_frequency = _get_motion_frequency()


# This makes one safe pair and adds it to a score-scaled wave when due.
func _spawn_obstacle() -> void:
	var obstacle := OBSTACLE_SCENE.instantiate() as AsteroidObstacle
	if obstacle == null:
		push_error("Could not create an asteroid pair from obstacle.tscn.")
		return

	var in_wave: bool = _prepare_wave_pair()
	var screen_height: float = get_viewport_rect().size.y
	var half_gap: float = current_gap_size / 2.0
	var pair_moves: bool = obstacles_created % maxi(moving_pair_every, 1) == 0
	var vertical_motion: float = _get_motion_amplitude() if pair_moves else 0.0
	var vertical_frequency: float = _get_motion_frequency()
	var pair_distance: float = current_obstacle_distance
	if in_wave:
		pair_distance *= 1.0 - wave_spacing_reduction
	var safe_shift: float = _get_safe_gap_shift(pair_distance, vertical_motion)
	if in_wave and safe_shift <= 0.0 and pair_distance < current_obstacle_distance:
		pair_distance = current_obstacle_distance
		safe_shift = _get_safe_gap_shift(pair_distance, vertical_motion)
	var low_center: float = half_gap + safe_gap_edge_margin + vertical_motion
	var high_center: float = screen_height - half_gap - safe_gap_edge_margin - vertical_motion
	var gap_center: float
	if last_gap_center < 0.0:
		var initial_range: float = minf(current_gap_height_range, (high_center - low_center) / 2.0)
		gap_center = randf_range(
			screen_height / 2.0 - initial_range,
			screen_height / 2.0 + initial_range
		)
	else:
		var previous_center: float = clampf(last_gap_center, low_center, high_center)
		var allowed_shift: float = minf(current_gap_height_range, safe_shift)
		var safe_low: float = maxf(low_center, previous_center - allowed_shift)
		var safe_high: float = minf(high_center, previous_center + allowed_shift)
		if in_wave:
			var target_shift: float = allowed_shift * wave_gap_shift_fraction
			gap_center = clampf(
				previous_center + wave_direction * target_shift, safe_low, safe_high
			)
		else:
			gap_center = randf_range(safe_low, maxf(safe_low, safe_high))
	last_gap_center = gap_center
	last_gap_motion_amplitude = vertical_motion
	var include_star: bool = obstacles_created % 3 == 1
	obstacles_created += 1
	add_child(obstacle)
	var screen_width: float = get_viewport_rect().size.x
	obstacle.position = Vector2(screen_width + 100.0, 0)
	obstacle.hit_player.connect(_on_obstacle_hit)
	obstacle.passed_player.connect(_on_obstacle_passed)
	obstacle.collected_star.connect(_on_star_collected)
	obstacle.setup(
		screen_height,
		gap_center,
		current_gap_size,
		include_star,
		current_speed,
		rocket_x,
		vertical_motion,
		vertical_frequency
	)
	distance_until_next_obstacle = pair_distance
	if in_wave:
		wave_direction *= -1
		wave_pairs_remaining -= 1
		if wave_pairs_remaining == 0:
			var mean_interval: int = roundi(lerp(
				wave_interval_start,
				wave_interval_max,
				_get_score_progress(wave_score_start, wave_score_max)
			))
			wave_cooldown_pairs = maxi(mean_interval - maxi(wave_length, 1), 0)


# This starts a wave when its score-scaled pair interval has elapsed.
func _prepare_wave_pair() -> bool:
	if wave_pairs_remaining > 0:
		return true
	if score < wave_score_start:
		return false
	if wave_cooldown_pairs > 0:
		wave_cooldown_pairs -= 1
		return false

	wave_pairs_remaining = maxi(wave_length, 1)
	wave_direction = -1 if randf() < 0.5 else 1
	return true


# This estimates a safe center shift using the actual spacing to the next pair.
func _get_safe_gap_shift(pair_distance: float, vertical_motion: float) -> float:
	var time_between_pairs: float = pair_distance / maxf(current_speed, 0.01)
	var single_jump_climb: float = (
		rocket_jump_force * rocket_jump_force
		/ (2.0 * maxf(rocket_gravity, 0.01))
	)
	var maximum_climb: float = maxf(
		single_jump_climb, _get_sustained_climb(time_between_pairs)
	)
	var maximum_fall: float = (
		0.5 * rocket_gravity * time_between_pairs * time_between_pairs
	)
	var physics_reach: float = minf(maximum_climb, maximum_fall) * safe_reach_fraction
	var motion_reserve: float = vertical_motion + last_gap_motion_amplitude
	return minf(
		current_gap_height_range,
		maxf(physics_reach - motion_reserve, 0.0)
	)


# This estimates how far the rocket can climb when the player keeps tapping at a steady rhythm.
func _get_sustained_climb(travel_time: float) -> float:
	if comfortable_tap_interval <= 0.0:
		return 0.0
	var average_climb_speed: float = (
		absf(rocket_jump_force) - 0.5 * rocket_gravity * comfortable_tap_interval
	)
	return maxf(average_climb_speed, 0.0) * travel_time


# This returns the score-scaled movement height for selected asteroid pairs.
func _get_motion_amplitude() -> float:
	if score >= moving_pair_score_start:
		return lerpf(
			moving_pair_amplitude_start,
			moving_pair_amplitude_max,
			_get_score_progress(moving_pair_score_start, moving_pair_score_max)
		)
	return 0.0


# This returns the score-scaled movement rate for selected asteroid pairs.
func _get_motion_frequency() -> float:
	return lerpf(
		moving_pair_frequency_start,
		moving_pair_frequency_max,
		_get_score_progress(moving_pair_score_start, moving_pair_score_max)
	)


func _get_score_progress(start_score: int, max_score: int) -> float:
	var score_range: float = maxf(float(max_score - start_score), 1.0)
	return clampf((float(score) - start_score) / score_range, 0.0, 1.0)


# This forwards an asteroid collision to the game manager.
func _on_obstacle_hit() -> void:
	player_hit.emit()


# This forwards a successful gap pass to the game manager.
func _on_obstacle_passed() -> void:
	obstacle_passed.emit()


# This forwards a star pickup to the game manager.
func _on_star_collected() -> void:
	bonus_collected.emit()

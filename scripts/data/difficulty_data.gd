extends Node
class_name RocketDifficultyData

@export var ramp_seconds: float = 90.0

@export var start_scroll_speed: float = 250.0
@export var end_scroll_speed: float = 440.0
@export var start_gap_size: float = 205.0
@export var end_gap_size: float = 122.0
@export var start_obstacle_distance: float = 560.0
@export var end_obstacle_distance: float = 400.0
@export var start_gap_height_range: float = 24.0
@export var end_gap_height_range: float = 145.0


# This smoothly blends all run settings from their start values to their hard values.
func get_settings(difficulty: float) -> Dictionary:
	var amount: float = clampf(difficulty, 0.0, 1.0)
	return {
		"scroll_speed": lerp(start_scroll_speed, end_scroll_speed, amount),
		"gap_size": lerp(start_gap_size, end_gap_size, amount),
		"obstacle_distance": lerp(
			start_obstacle_distance, end_obstacle_distance, amount
		),
		"gap_height_range": lerp(
			start_gap_height_range, end_gap_height_range, amount
		)
	}

extends Node

@export_range(1, 1000, 1) var score_goal_step: int = 25
@export_range(0, 100, 1) var obstacle_score: int = 1
@export_range(0, 100, 1) var bonus_star_score: int = 3
@export_range(0, 100, 1) var bonus_star_reward: int = 1
@export_range(0, 100, 1) var revive_cost: int = 3
@export_range(0.0, 100000.0, 0.01) var starting_wallet_balance: float = 10.0
@export_range(0.0, 100000.0, 0.01) var simulated_funds_award: float = 10.0

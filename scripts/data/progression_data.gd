extends RefCounted
class_name RocketProgressionData

static func goals_text(
	current_score: int, cosmetic_goal: Dictionary, score_goal_step: int
) -> String:
	var goal_step: int = maxi(score_goal_step, 1)
	var next_score_goal: int = goal_step
	while next_score_goal <= current_score:
		next_score_goal += goal_step
	if cosmetic_goal.is_empty():
		return "Next score goal: %d  |  All ships and trails unlocked" % next_score_goal
	var stars_needed: int = int(cosmetic_goal["stars_needed"])
	var cosmetic_text: String
	if stars_needed == 0:
		cosmetic_text = "%s is ready in the Shop" % str(cosmetic_goal["name"])
	else:
		cosmetic_text = "%d more stars to %s" % [
			stars_needed, str(cosmetic_goal["name"])
		]
	return "Next score goal: %d  |  %s" % [next_score_goal, cosmetic_text]

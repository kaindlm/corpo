class_name SimPlayer
extends RefCounted
## Plays whole games by simple habits, for balance checks.

## "adjusts" plays like the rival. The next three do the same but fix the tier they charge, and the
## last two never start a war or start one whenever they can.
const HABITS: Array[String] = ["adjusts", "gentle", "steady", "hardest", "peaceful", "warlike"]

const FIXED_TIERS := {"gentle": 0, "steady": 1, "hardest": 3}
const WAR_CHANCES := {"peaceful": 0.0, "warlike": 1.0}


static func play_game(corp: String, habit: String, game_seed: int) -> Dictionary:
	var state := GameState.start(corp, game_seed)
	var alerts := 0
	while not state.is_over():
		while not state.alerts.is_empty() and not state.is_over():
			alerts += 1
			_answer(state)
		if state.is_over():
			break
		var war_chance: float = WAR_CHANCES.get(habit, Rival.WAR_CHANCE)
		Rival.play(state, state.player(), 1.0, war_chance)
		var tier: int = FIXED_TIERS.get(habit, -1)
		if tier >= 0:
			for district in state.owned_by(state.player()):
				Actions.set_tier(state.player(), district, mini(tier, district.harshest_tier()))
		TurnRunner.end_turn(state)
	return {"state": state, "alerts": alerts}


static func _answer(state: GameState) -> void:
	var options: Array = state.alerts[0].get("options", [])
	if options.is_empty():
		TurnRunner.clear_alert(state)
		return
	var best := -1
	var best_score := -INF
	for i in options.size():
		var score: float = _score(state, options[i])
		if Events.can_choose(state, state.alerts[0], i) and score > best_score:
			best = i
			best_score = score
	TurnRunner.clear_alert(state, best)


## Weighs money against anger, and never sells a district.
static func _score(state: GameState, option: Dictionary) -> float:
	if option.get("sell", false):
		return -1000.0
	var districts := state.owned_by(state.player()).size()
	var score: float = option.get("cash", 0) + 40.0 * option.get("level", 0)
	score -= 1.2 * (option.get("anger", 0) + districts * option.get("anger_all", 0))
	return score + 2.0 * option.get("rival_anger", 0)

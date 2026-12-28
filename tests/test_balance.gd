extends GutTest
## Whole games played by simple habits. tools/simulate.gd prints the full picture.

const GAMES := 25


func _wins(corp: String, habit: String) -> int:
	var wins := 0
	for i in GAMES:
		var state: GameState = SimPlayer.play_game(corp, habit, i + 1).state
		assert_true(state.is_over())
		wins += int(state.result.won)
	return wins


func test_adjusting_tiers_beats_both_extremes() -> void:
	for corp: String in Rules.CORPS:
		var adjusts := _wins(corp, "adjusts")
		assert_gt(adjusts, _wins(corp, "gentle"), corp)
		assert_gt(adjusts, _wins(corp, "hardest"), corp)


func test_the_rival_does_everything_the_player_can() -> void:
	var seen := {}
	for i in 10:
		var state := GameState.start("lagoon", i + 1)
		while not state.is_over():
			state.alerts.clear()
			for district in state.owned_by(state.player()):
				district.anger = 40
			for move in Rival.play(state, state.rival(), 1.0):
				seen[" ".join(move.split(" ").slice(0, 2))] = true
			for district in state.owned_by(state.rival()):
				if district.tier > 0:
					seen["raised tier"] = true
			TurnRunner.end_turn(state)
	for move: String in ["It bought", "It upgraded", "It is", "Its agents", "raised tier"]:
		assert_has(seen, move)

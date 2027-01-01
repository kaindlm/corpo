extends GutTest

var _state: GameState


func before_each() -> void:
	_state = GameState.start("lagoon", 1)
	_state.alerts.clear()
	_state.turn = Rules.ELECTION_TURNS[0]
	for district in _state.districts:
		district.population = 10000


func _has_alert(words: String) -> bool:
	return _state.recap.recap.any(
		func(l: Dictionary) -> bool: return words in l.name + " " + l.result
	)


func test_media_makes_influence() -> void:
	var player := _state.player()
	var media := _state.districts[Rules.PLAYER_START[0]]
	assert_eq(media.industry, "media")
	var made: int = Economy.production(_state, player).influence
	media.level = 3
	assert_eq(Economy.production(_state, player).influence, made + 2 * Rules.MEDIA_INFLUENCE)


func test_the_poll_counts_people_and_mood() -> void:
	var votes := Elections.poll(_state)
	assert_almost_eq(votes[GameState.PLAYER], 200.0 / 9.0, 0.01)
	assert_almost_eq(votes.undecided, 500.0 / 9.0, 0.01)
	_state.districts[8].anger = Rules.PROTEST
	assert_almost_eq(Elections.poll(_state)[GameState.PLAYER], 100.0 / 9.0, 0.01)
	_state.districts[7].population = 100000
	assert_gt(Elections.poll(_state)[GameState.PLAYER], 50.0, "one crowded district wins")


func test_influence_splits_the_undecided() -> void:
	_state.player().influence = 30
	_state.rival().influence = 10
	assert_false(Elections.pledge(_state, _state.player(), 101))
	assert_true(Elections.pledge(_state, _state.player(), 100))
	assert_true(Elections.pledge(_state, _state.rival(), 100))
	var result := Elections.hold(_state)
	assert_eq(result.votes, roundi(200.0 / 9.0 + 500.0 / 9.0 * 0.75))
	assert_eq(result.winner, GameState.PLAYER)
	assert_eq(_state.player().influence, 0)
	assert_eq(_state.city_hall, GameState.PLAYER)


func test_nobody_votes_in_other_quarters() -> void:
	_state.turn += 1
	assert_eq(Elections.hold(_state), {})
	assert_eq(_state.city_hall, District.NOBODY)


func test_city_hall_raises_income() -> void:
	var before := Economy.corp_income(_state, _state.player())
	_state.city_hall = GameState.PLAYER
	assert_gt(Economy.corp_income(_state, _state.player()), before)


func test_three_landslides_win_the_game() -> void:
	for turn in Rules.ELECTION_TURNS:
		assert_false(_state.is_over())
		_state.turn = turn
		_state.vote_shift = 100
		_state.alerts.clear()
		TurnRunner.end_turn(_state)
	assert_true(_state.is_over())
	assert_true(_state.result.won)


func test_an_even_vote_is_not_a_landslide() -> void:
	var result := Elections.hold(_state)
	assert_eq(result.votes, 50)
	assert_eq(_state.landslides, [0, 0])


func test_the_player_is_told_before_and_after() -> void:
	_state.turn -= 1
	TurnRunner.end_turn(_state)
	assert_true(_has_alert("Election"))
	_state.alerts.clear()
	TurnRunner.end_turn(_state)
	assert_true(_has_alert("City hall"))


func test_the_rival_pledges_influence() -> void:
	_state.rival().pledge = 0
	Rival.play(_state, _state.rival())
	assert_between(_state.rival().pledge, 50, 100)


func test_only_a_clean_run_of_landslides_can_still_rule() -> void:
	assert_true(Elections.can_rule(_state, _state.player()))
	_state.turn = Rules.ELECTION_TURNS[0] + 1
	assert_false(Elections.can_rule(_state, _state.player()))
	_state.landslides[GameState.PLAYER] = 1
	assert_true(Elections.can_rule(_state, _state.player()))

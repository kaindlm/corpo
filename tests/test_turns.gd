extends GutTest

var _state: GameState


func before_each() -> void:
	_state = GameState.start("lagoon", 1)


func _clear() -> void:
	while not _state.alerts.is_empty():
		for option in range(-1, 3):
			if TurnRunner.clear_alert(_state, option):
				break


func test_a_turn_ends_only_when_the_alerts_are_done() -> void:
	assert_false(TurnRunner.end_turn(_state))
	_clear()
	assert_true(TurnRunner.end_turn(_state))
	assert_eq(_state.turn, 2)
	assert_false(_state.alerts.is_empty())


func test_income_arrives_at_the_end_of_the_turn() -> void:
	_clear()
	var due := Economy.corp_income(_state, _state.player())
	var before := _state.player().cash
	_state.rival().cash = 0
	TurnRunner.end_turn(_state)
	assert_eq(_state.player().cash, before + due)


func test_a_revolt_frees_the_district_and_holds_a_grudge() -> void:
	_clear()
	_state.player().cash = 1000
	_state.rival().cash = 0
	var lost := _state.districts[8]
	lost.anger = 99
	lost.tier = 3
	TurnRunner.end_turn(_state)
	assert_eq(lost.owner, District.NOBODY)
	assert_false(Actions.can_buy(_state, _state.player(), lost))
	_state.turn = lost.grudge_until
	assert_true(Actions.can_buy(_state, _state.player(), lost))


func test_the_board_pays_for_results_and_fires_for_misses() -> void:
	for turn: int in [4, 8, 12]:
		_clear()
		_state.turn = turn
		for district in _state.districts:
			district.anger = 20
		TurnRunner.end_turn(_state)
	assert_eq(_state.player().strikes, 3)
	assert_true(_state.is_over())
	assert_false(_state.result.won)


func test_owning_enough_districts_wins() -> void:
	_clear()
	for i in range(Rules.DISTRICTS - Rules.DISTRICTS_TO_WIN, Rules.DISTRICTS):
		_state.districts[i].owner = GameState.PLAYER
	TurnRunner.end_turn(_state)
	assert_true(_state.result.won)


func test_the_last_turn_compares_values() -> void:
	_clear()
	_state.turn = Rules.LAST_TURN
	_state.player().cash = 100000
	TurnRunner.end_turn(_state)
	assert_true(_state.is_over())
	assert_true(_state.result.won)


func test_a_decision_needs_a_choice_the_player_can_afford() -> void:
	_state.alerts.clear()
	_state.player().cash = 5
	(
		_state
		. alerts
		. append(
			{
				"title": "",
				"text": "",
				"goto": 8,
				"options": [{"label": "", "cash": -10}, {"label": "", "cash": 3, "anger": 4}],
			}
		)
	)
	assert_false(TurnRunner.clear_alert(_state))
	assert_false(TurnRunner.clear_alert(_state, 0))
	assert_true(TurnRunner.clear_alert(_state, 1))
	assert_eq(_state.player().cash, 8)
	assert_eq(_state.districts[8].anger, Rules.START_ANGER + 4)


func test_every_event_has_a_choice_without_a_price() -> void:
	for event in Events.DECK:
		var free: bool = event.options.any(
			func(o: Dictionary) -> bool: return o.get("cash", 0) >= 0
		)
		assert_true(free, event.id)


func test_every_event_can_be_written_and_described() -> void:
	for event in Events.DECK:
		var alert := Events.write(_state, event, _state.districts[8])
		assert_false("%" in alert.title + alert.text, event.id)
		for i in alert.options.size():
			assert_ne(Events.describe(_state, alert, i), "", event.id)


func test_a_saved_game_continues_exactly_the_same() -> void:
	for i in 6:
		_clear()
		TurnRunner.end_turn(_state)
	var bytes := var_to_bytes(_state.to_data())
	var copy := GameState.from_data(bytes_to_var(bytes))
	assert_eq(copy.to_data(), _state.to_data())
	for state: GameState in [_state, copy]:
		state.alerts.clear()
		TurnRunner.end_turn(state)
	assert_eq(copy.to_data(), _state.to_data())


func test_a_save_from_another_version_is_refused() -> void:
	var data := _state.to_data()
	data.version = 0
	assert_null(GameState.from_data(data))

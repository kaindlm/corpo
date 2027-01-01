extends GutTest

var _state: GameState


func before_each() -> void:
	_state = GameState.start("lagoon", 1)
	_state.alerts.clear()
	_state.player().cash = 500
	_state.player().influence = 50
	_state.player().science = 50
	_mine().anger = 80


func _mine() -> District:
	return _state.districts[8]


func _run(program: String) -> String:
	return Relations.run(_state, _state.player(), _mine(), program)


func test_each_program_costs_more_than_the_one_before() -> void:
	var last := 0
	for program: String in Rules.PROGRAMS:
		var cost := Relations.cost(_state.player(), _mine(), program)
		assert_gt(cost, last, program)
		last = cost


func test_a_program_takes_its_price_and_resource() -> void:
	var cost := Relations.cost(_state.player(), _mine(), "wellness")
	var units := Relations.units(_mine(), "wellness")
	assert_eq(_run("wellness"), "calmed")
	assert_eq(_state.player().cash, 500 - cost)
	assert_eq(_state.player().science, 50 - units)


func test_programs_need_their_resource() -> void:
	_state.player().science = 0
	assert_eq(_run("wellness"), "")
	_state.player().influence = 0
	assert_eq(_run("donation"), "")
	assert_eq(_mine().anger, 80)


func test_part_of_a_donation_comes_back_once() -> void:
	var back := Relations.money_back(_state.player(), _mine(), "donation")
	assert_gt(back, 0)
	assert_eq(_run("donation"), "calmed")
	assert_eq(_mine().anger, 80 - Rules.PROGRAMS.donation.calm)
	var cash := _state.player().cash
	assert_eq(Relations.end_turn(_state), back)
	assert_eq(_state.player().cash, cash + back)
	assert_eq(Relations.end_turn(_state), 0)


func test_wellness_calms_for_a_few_quarters() -> void:
	var before := Economy.anger_change(_state, _mine())
	_run("wellness")
	assert_eq(Economy.anger_change(_state, _mine()), before - Rules.WELLNESS_CALM)
	_mine().campaigned = false
	assert_eq(_run("wellness"), "", "it already runs")
	for i: int in Rules.PROGRAMS.wellness.quarters:
		Relations.end_turn(_state)
	assert_eq(Economy.anger_change(_state, _mine()), before)


func test_relocation_calms_most_or_backfires_everywhere() -> void:
	var other := _state.districts[7]
	var results := {}
	for i in 60:
		_mine().anger = 60
		_mine().campaigned = false
		_mine().population = 60000
		other.anger = 10
		_state.player().cash = 500
		_state.player().influence = 50
		var result := _run("relocation")
		results[result] = results.get(result, 0) + 1
		if result == "backfired":
			assert_eq(_mine().anger, 60 + Rules.BACKFIRE_ANGER)
			assert_eq(other.anger, 10 + Rules.BACKFIRE_ELSEWHERE)
			assert_eq(_mine().population, 60000)
		else:
			assert_eq(_mine().anger, 60 - Rules.PROGRAMS.relocation.calm)
			assert_eq(other.anger, 10)
			assert_lt(_mine().population, 60000)
	assert_between(results.get("backfired", 0), 5, 40)
	assert_gt(results.get("calmed", 0), 0)


func test_security_lowers_the_risk() -> void:
	var before := Relations.risk(_state, _mine())
	_mine().industry = "security"
	assert_lt(Relations.risk(_state, _mine()), before)
	assert_gte(Relations.risk(_state, _mine()), Rules.LEAST_BACKFIRE)


func test_the_rival_runs_programs_too() -> void:
	var theirs := _state.districts[0]
	_state.rival().cash = 400
	_state.rival().influence = 30
	_state.rival().science = 30
	theirs.anger = 70
	Rival._calm(_state.rival(), _state)
	assert_eq(theirs.anger, 70 - Rules.PROGRAMS.donation.calm)
	assert_true(theirs.campaigned)


func test_programs_are_saved() -> void:
	_run("donation")
	_state.districts[7].wellness = 2
	var loaded := GameState.from_data(_state.to_data())
	assert_eq(loaded.player().refund, _state.player().refund)
	assert_eq(loaded.districts[7].wellness, 2)


func test_games_saved_before_the_programs_still_open() -> void:
	var data := _state.to_data()
	for corp: Dictionary in data.corps:
		corp.erase("refund")
	for district: Dictionary in data.districts:
		district.erase("wellness")
	assert_eq(GameState.from_data(data).districts[8].wellness, 0)

extends AppTest
## Mercs and wars, through the buttons.


func test_hire_a_team_and_fight_a_war() -> void:
	_start()
	var state := _main.state
	state.player().cash = 500
	state.turn = Rules.FIRST_WAR_TURN
	_main.open_district(0)
	_main.open_details()
	assert_true(_find("Fight for it").disabled)
	assert_string_contains(_fact("Fight for it").note, "need a merc team")
	_main.open_mercs()
	_press("Hire a team")
	assert_not_null(_fact("Training"))
	Works.advance(state)
	state.player().materials = 50
	_main.refresh()
	_main.open_mercs()
	_press("Raid")
	_press("Train")
	assert_eq(state.player().training_left, Rules.TRAIN_TIME)
	assert_eq(state.player().plan, "raid")
	_main.open_district(0)
	_take("Fight for it")
	assert_eq(state.war.target, 0)
	_main.open_mercs()
	assert_eq(_fact("War aim").text, state.districts[0].title())
	assert_null(_find("Fight for cash"))


func test_every_fact_in_a_war_has_something_to_say() -> void:
	_start()
	_main.state.player().team_level = 1
	_main.state.war = {
		"attacker": GameState.RIVAL, "aim": "money", "target": -1, "score": 20.0, "turns": 2
	}
	_main.open_mercs()
	await wait_process_frames(4)
	for fact: Fact in _facts():
		assert_ne(fact.note, "", fact.title)
		assert_gte(fact.size.y, float(Look.TOUCH), fact.title)
		assert_lte(fact.get_global_rect().end.x, _main._ui.size.x, fact.title)


func test_war_news_opens_the_mercs() -> void:
	_start()
	_main.state.war = {
		"attacker": GameState.RIVAL, "aim": "district", "target": 8, "score": 0.0, "turns": 0
	}
	var line := Recap.war_declared(_main.state)
	assert_string_contains(line.result, _main.state.districts[8].title())
	_main._follow(line.goto)
	assert_not_null(_fact("War score"))


func test_fight_for_votes() -> void:
	_start()
	var state := _main.state
	state.player().team_level = 1
	state.turn = Rules.FIRST_WAR_TURN
	_main.open_mercs()
	_press("Fight for votes")
	assert_eq(state.war.aim, "votes")
	assert_string_contains(_fact("War aim").text, "vote")

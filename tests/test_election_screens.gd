extends AppTest
## The election, through the buttons.


func test_choose_how_much_to_spend() -> void:
	_start()
	_main.open_election()
	_press("Spend it all")
	assert_eq(_main.state.player().pledge, 100)
	assert_eq(_fact("City hall").text, "Nobody")
	assert_eq(_fact("Landslides").text, "0/3")


func test_the_recap_opens_the_election() -> void:
	_start()
	var state := _main.state
	state.turn = Rules.ELECTION_TURNS[0]
	_main._follow(Recap.election_due(state).goto)
	assert_not_null(_find("Spend half"))
	assert_string_contains(Recap.election(Elections.hold(state)).result, "%")


func test_nothing_to_spend_on_after_the_last_election() -> void:
	_start()
	_main.state.turn = Rules.LAST_TURN
	_main.state.city_hall = GameState.RIVAL
	_main.open_election()
	assert_null(_find("Spend half"))
	assert_eq(_fact("City hall").text, _main.state.rival().title())

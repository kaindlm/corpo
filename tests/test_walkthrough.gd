extends AppTest
## The advisor shows a new player around, one step at a time.

const PLANNED: Array[String] = ["goal", "own", "price", "for_sale", "lab", "end"]


func before_each() -> void:
	super()
	SaveFile.set_walkthrough_on(true)


func _begin(corp := "Lagoon Network") -> void:
	_press(corp)
	_press("Start")


func _line() -> String:
	return _main._advisor.line


func _skip() -> void:
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.pressed = pressed
		_main._advisor._gui_input(event)


## Leaves only these steps, in this quarter, with nothing open.
func _jump(turn: int, steps: Array[String]) -> void:
	var state := _main.state
	state.turn = turn
	state.alerts.clear()
	state.lessons.assign(steps)
	state.player().cash = 0
	_main._advisor.leave()
	_main.refresh()
	_main.close_sheet()


func _seen() -> Array[Rect2]:
	await wait_until(func() -> bool: return _main._advisor.visible, 5)
	await wait_seconds(CityView.LOOK_TIME + 0.3)
	return _main._lit()


func test_the_first_quarter_can_be_done_step_by_step() -> void:
	_begin()
	assert_eq(_main.state.alerts.size(), 1)
	assert_eq(_line(), "goal")
	_press("Done")
	assert_eq(_line(), "own")
	_main.open_district(8)
	assert_eq(_line(), "price")
	_press("Mute costs extra")
	assert_eq(_line(), "for_sale")
	_main.open_district(4)
	assert_eq(_line(), "lab")
	_main.open_research()
	assert_eq(_line(), "", "full screens are free of her")
	_main.close_sheet()
	assert_eq(_line(), "lab", "the lab still has nothing to do")
	Actions.research(_main.state.player(), "concrete")
	_main.close_sheet()
	assert_eq(_line(), "end")
	_main._turn_ready_at = 0
	_main.press_turn()
	assert_eq(_main.state.turn, 2)
	for step in PLANNED:
		assert_does_not_have(_main.state.lessons, step)


func test_every_step_can_be_skipped_with_a_tap() -> void:
	for corp: String in ["Lagoon Network", "Ninth Bridge"]:
		SaveFile.delete_game(SAVE)
		_main = _open_app()
		_begin(corp)
		_skip()
		_press("Done")
		for step: String in ["own", "for_sale", "lab", "end"]:
			assert_eq(_line(), step, corp)
			_skip()
		assert_eq(_line(), "", corp)
		_main.open_district(8)
		assert_eq(_line(), "price", "it waited for a district to be open")
		_skip()
		assert_eq(_line(), "")


func test_each_later_step_comes_up_in_its_quarter() -> void:
	_begin()
	for corp: String in ["lagoon", "bridge"]:
		_main.play(GameState.start(corp, 1))
		for step: Array in [["rival", 3], ["mercs", 4], ["election", 5]]:
			var only: Array[String] = [step[0]]
			_jump(step[1] - 1, only)
			assert_eq(_line(), "", "%s is early" % step[0])
			_jump(step[1], only)
			assert_eq(_line(), step[0])
		_jump(7, ["election"] as Array[String])
		assert_eq(_line(), "", "no election is near")
		_jump(1, ["upgrade"] as Array[String])
		_main.state.player().cash = 5000
		_main.state.player().materials = 500
		_main.close_sheet()
		assert_eq(_line(), "")
		_main.state.turn = 2
		_main.close_sheet()
		assert_eq(_line(), "upgrade")


func test_opening_the_panel_ends_the_step() -> void:
	_begin()
	_jump(5, ["rival", "mercs", "election", "war"] as Array[String])
	_main.open_rival()
	_main.open_mercs()
	_main.open_election()
	assert_eq(_main.state.lessons, ["war"] as Array[String])


func test_a_protest_and_a_war_bring_up_their_steps() -> void:
	_begin()
	var state := _main.state
	_jump(6, ["war", "protest"] as Array[String])
	assert_eq(_line(), "")
	state.player().cash = 5000
	state.districts[8].anger = Rules.PROTEST
	_main.close_sheet()
	assert_eq(_line(), "protest")
	_main.open_district(8)
	_main.act(Actions.campaign.bind(state.player(), state.districts[8]), false)
	assert_eq(state.lessons, ["war"] as Array[String])
	state.war = {"attacker": 1, "aim": "district", "target": 8, "score": 0.0, "turns": 1}
	_main.close_sheet()
	assert_eq(_line(), "", "there are no mercs to give a plan")
	state.player().team_level = 1
	_main.close_sheet()
	assert_eq(_line(), "war")
	_main.open_mercs()
	assert_true(state.lessons.is_empty())
	assert_false(SaveFile.is_walkthrough_on(), "the next game starts without it")


func test_what_is_missing_comes_before_a_step() -> void:
	_begin()
	_jump(3, ["rival"] as Array[String])
	_main._advisor.say("cash")
	_main.open_district(8)
	assert_eq(_line(), "cash")
	_skip()
	assert_eq(_line(), "rival")
	assert_eq(_main.state.lessons.size(), 1)


func test_she_stays_and_never_covers_what_she_lights_up() -> void:
	var window := get_tree().root
	var before := window.size
	window.size = Vector2i(1280, 720)
	await wait_process_frames(2)
	_begin()
	var steps := {"own": 1, "for_sale": 5, "lab": 1, "end": 1}
	_press("Done")
	for step: String in steps:
		assert_eq(_line(), step)
		var lit: Array[Rect2] = await _seen()
		assert_eq(lit.size(), steps[step], step)
		for box in lit:
			assert_false(box.intersects(_main._advisor.get_global_rect()), step)
		_main._advisor._seconds = 60.0
		await wait_process_frames(2)
		assert_true(_main._advisor.visible, step)
		_skip()
	_main.open_district(8)
	var prices: Array[Rect2] = await _seen()
	assert_eq(prices.size(), 1)
	assert_false(prices[0].intersects(_main._advisor.get_global_rect()))
	window.size = before


func test_an_upgrade_lights_up_on_the_map_and_then_on_the_strip() -> void:
	_begin()
	_jump(2, ["upgrade"] as Array[String])
	_main.state.player().cash = 5000
	_main.state.player().materials = 500
	_main.close_sheet()
	var lit: Array[Rect2] = await _seen()
	assert_eq(lit.size(), 1)
	_main.open_district(8)
	lit = await _seen()
	assert_true(_find("Upgrade").get_global_rect().encloses(lit[0]))


func test_a_power_shortage_lights_up_the_figure() -> void:
	_begin()
	_jump(3, [] as Array[String])
	_main._advisor.say("power")
	await wait_until(func() -> bool: return _main._advisor.visible, 5)
	assert_eq(_main._lit(), [_fact("Power").get_global_rect()] as Array[Rect2])


func test_done_steps_stay_done_after_reopening() -> void:
	_begin()
	_press("Done")
	_skip()
	assert_eq(_line(), "for_sale")
	var left := _main.state.lessons.duplicate()
	_main = _open_app()
	_press("Continue")
	assert_eq(_main.state.lessons, left)
	assert_eq(_line(), "for_sale")


func test_the_menu_turns_it_off_and_on() -> void:
	_begin()
	_main.open_menu()
	_press("Walkthrough")
	assert_true(_main.state.lessons.is_empty())
	_main.close_sheet()
	assert_eq(_line(), "")
	_main.start_game("lagoon")
	assert_true(_main.state.lessons.is_empty())
	_main.open_menu()
	_press("Walkthrough")
	assert_true(_main.state.lessons.is_empty(), "it waits for the next new game")
	_main.start_game("lagoon")
	assert_eq(_line(), "goal")


func test_only_the_first_game_has_it() -> void:
	_begin()
	_main.start_game("lagoon")
	assert_eq(_line(), "goal", "a game left early doesn't count")
	_jump(8, Walkthrough.CHANCE)
	_main.start_game("lagoon")
	assert_eq(_line(), "")


func test_a_game_saved_without_it_still_loads() -> void:
	var data := GameState.start("lagoon", 1).to_data()
	data.erase("lessons")
	assert_true(GameState.from_data(data).lessons.is_empty())

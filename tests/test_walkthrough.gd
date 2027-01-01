extends AppTest
## The advisor shows a new player around, one step at a time.

const PLANNED: Array[String] = Walkthrough.FIRST


func before_each() -> void:
	super()
	SaveFile.set_walkthrough_on(true)


func _begin(corp := "Lagoon Network") -> void:
	_press(corp)
	_press("Start")


func _line() -> String:
	return _main._advisor.line


func _tap() -> void:
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.pressed = pressed
		_main._advisor._gui_input(event)


## Taps through the pages that are left.
func _skip() -> void:
	for i in Advisor.pages(_line()).size() - _main._advisor._page:
		_tap()


func _read_alert() -> void:
	for step in Walkthrough.ON_ALERT:
		for page in Advisor.pages(step):
			_press("Done")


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


func test_the_first_quarter_is_done_step_by_step() -> void:
	for corp: String in ["Lagoon Network", "Ninth Bridge"]:
		SaveFile.delete_game(SAVE)
		SaveFile.set_walkthrough_on(true)
		_main = _open_app()
		_begin(corp)
		var mine: int = _main.state.owned_by(_main.state.player())[0].index
		assert_eq(_line(), "goal", corp)
		_skip()
		assert_eq(_line(), "target")
		_skip()
		assert_eq(_line(), "")
		_press("Done")
		assert_eq(_line(), "own")
		_main.open_district(mine)
		for step: String in ["anger", "price"]:
			assert_eq(_line(), step)
			_skip()
		assert_eq(_line(), "pick")
		var tier := (_main.state.districts[mine].tier + 1) % 2
		_main.act(
			Actions.set_tier.bind(_main.state.player(), _main.state.districts[mine], tier), false
		)
		assert_eq(_line(), "for_sale")
		_main.open_district(_for_sale())
		assert_eq(_line(), "buy")
		_skip()
		assert_eq(_line(), "figures")
		_skip()
		assert_eq(_line(), "lab")
		_main.open_research()
		assert_eq(_line(), "", "full screens are free of her")
		_main.close_sheet()
		assert_eq(_line(), "lab", "the lab still has nothing to do")
		Actions.research(_main.state.player(), "concrete")
		_main.close_sheet()
		assert_eq(_line(), "end")
		_end_turn()
		assert_eq(_main.state.turn, 2)
		assert_eq(_line(), "recap")
		_main.press_turn()
		assert_does_not_have(_main.state.lessons, "recap")
		for step in PLANNED:
			assert_does_not_have(_main.state.lessons, step)


func _for_sale() -> int:
	for district in _main.state.districts:
		if district.owner == District.NOBODY:
			return district.index
	return -1


func _end_turn() -> void:
	_main._turn_ready_at = 0
	_main.press_turn()


func test_the_first_quarter_cannot_end_before_its_steps() -> void:
	_begin()
	for page in Advisor.pages("goal"):
		assert_eq(_line(), "goal", "the button reads on before it answers the alert")
		_press("Done")
	assert_eq(_line(), "target")
	for page in Advisor.pages("target"):
		_press("Done")
	_press("Done")
	assert_eq(_line(), "own")
	for i in 20:
		_end_turn()
	assert_eq(_main.state.turn, 1)
	assert_eq(_line(), "own", "she says again what comes first")
	_skip()
	assert_eq(_line(), "own", "a tap doesn't skip what the player has to do")
	_main._advisor.say("cash")
	_end_turn()
	assert_eq(_line(), "own")
	_main.open_menu()
	_press("Walkthrough")
	_main.close_sheet()
	_end_turn()
	assert_eq(_main.state.turn, 2, "without the walkthrough nothing waits")


func test_a_step_goes_on_page_by_page_and_then_repeats_its_last_one() -> void:
	_begin()
	var pages := Advisor.pages("goal")
	assert_gt(pages.size(), 1)
	assert_string_contains(pages[0], Advisor.SCRIPT.data.name)
	for page in pages:
		assert_eq(_main._advisor._words.text, page)
		assert_true(_main._advisor._next.visible)
		_tap()
	_jump(1, ["own"] as Array[String])
	pages = Advisor.pages("own")
	_skip()
	assert_eq(_main._advisor._words.text, pages[-1])
	assert_false(_main._advisor._next.visible, "the district has to be opened")
	_main.open_menu()
	_main.close_sheet()
	assert_eq(_main._advisor._words.text, pages[-1], "she doesn't start over")


func test_her_pages_fit_beside_the_map() -> void:
	_begin()
	var advisor := Advisor.new()
	_main._ui.add_child(advisor)
	for step in Walkthrough.STEPS:
		advisor.teach(step, true)
		await wait_process_frames(2)
		assert_lt(advisor.get_combined_minimum_size().y, 440.0, step)


func test_she_asks_for_the_district_again_when_it_is_closed() -> void:
	_begin()
	_jump(1, ["anger", "buy"] as Array[String])
	assert_eq(_line(), "own")
	_main.open_district(8)
	assert_eq(_line(), "anger")
	_main.close_sheet()
	assert_eq(_line(), "own")
	_main.open_district(8)
	_skip()
	assert_eq(_line(), "for_sale")
	_main.open_district(_for_sale())
	assert_eq(_line(), "buy")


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
	_main.act(Relations.run.bind(state, state.player(), state.districts[8]), false)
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
	var steps := {
		"goal": 1,
		"target": 1,
		"own": 1,
		"anger": 1,
		"price": 1,
		"pick": 1,
		"for_sale": 5,
		"buy": 1,
		"figures": 1,
		"lab": 1,
		"end": 1,
	}
	for step: String in steps:
		_main._advisor.leave()
		var only: Array[String] = [step]
		_main.state.lessons = only
		if step == "own":
			_press("Done")
		elif step in ["anger", "price", "pick"]:
			_main.open_district(8)
		elif step == "buy":
			_main.open_district(_for_sale())
		elif step in ["for_sale", "figures"]:
			_main.close_sheet()
		else:
			_main._teach()
		assert_eq(_line(), step)
		var lit: Array[Rect2] = await _seen()
		assert_eq(lit.size(), steps[step], step)
		for box in lit:
			assert_false(box.intersects(_main._advisor.get_global_rect()), step)
		_main._advisor._seconds = 60.0
		await wait_process_frames(2)
		assert_true(_main._advisor.visible, step)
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
	_read_alert()
	_press("Done")
	_main.open_district(8)
	_skip()
	assert_eq(_line(), "price")
	var left := _main.state.lessons.duplicate()
	_main = _open_app()
	_press("Continue")
	assert_eq(_main.state.lessons, left)
	assert_eq(_line(), "own", "the district has to be open first")
	_main.open_district(8)
	assert_eq(_line(), "price")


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


func test_an_upgrade_is_explained_from_start_to_end() -> void:
	_begin()
	_jump(2, ["upgrade", "branch", "wait", "level"] as Array[String])
	var player := _main.state.player()
	var home := _main.state.districts[8]
	player.cash = 5000
	player.materials = 500
	player.influence = 500
	player.science = 500
	_main.close_sheet()
	assert_eq(_line(), "upgrade")
	_main.open_district(8)
	_skip()
	assert_eq(_line(), "branch")
	assert_eq(_main._lit().size(), 1)
	_main.close_sheet()
	assert_eq(_line(), "", "it waits for a district to be open")
	home.building = 2
	_main.close_sheet()
	assert_eq(_line(), "wait")
	_skip()
	assert_eq(_line(), "")
	home.building = 0
	home.level = 2
	_main.close_sheet()
	assert_eq(_line(), "level")
	_skip()
	assert_true(_main.state.lessons.is_empty())


func test_a_skill_to_spend_comes_up_until_it_is_looked_at() -> void:
	_begin()
	_jump(9, ["leader", "captain"] as Array[String])
	assert_eq(_line(), "")
	var home := _main.state.districts[8]
	home.leader.experience = Leader.needed(2)
	_main.close_sheet()
	assert_eq(_line(), "leader")
	_main.open_district(8)
	_main.open_leader()
	var captain := Leader.appoint("captain", 0)
	captain.experience = Leader.needed(2)
	_main.state.player().captain = captain
	_main.close_sheet()
	assert_eq(_line(), "captain")
	_main.open_captain()
	assert_true(_main.state.lessons.is_empty())


func test_looking_at_the_upgrade_tree_moves_the_steps_on() -> void:
	_begin()
	_jump(2, ["upgrade", "branch"] as Array[String])
	var player := _main.state.player()
	for resource: String in ["cash", "materials", "influence", "science"]:
		player.set(resource, 5000)
	_main.open_district(8)
	assert_eq(_line(), "upgrade")
	_main.open_tree()
	assert_eq(_line(), "", "full screens are free of her")
	_main._go_back()
	assert_eq(_line(), "branch")
	_main.open_tree()
	assert_true(_main.state.lessons.is_empty())

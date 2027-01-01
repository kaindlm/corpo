extends AppTest
## Plays with finger taps that go through Godot's own input, as on a phone. Tests that call a
## button directly can't notice a tap that also reaches the map behind it.


func before_all() -> void:
	_show_test_window(false)


func after_all() -> void:
	super()
	_show_test_window(true)


## The test tool draws its own window over the game, which would catch some of the taps.
func _show_test_window(on: bool) -> void:
	for layer: CanvasLayer in get_tree().root.find_children("*", "CanvasLayer", true, false):
		layer.visible = on


func _tap(at: Vector2) -> void:
	var window := get_tree().root
	for pressed: bool in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.pressed = pressed
		touch.position = at * Vector2(window.size) / window.get_visible_rect().size
		Input.parse_input_event(touch)
		await wait_process_frames(3)


func _tap_on(control: Control) -> void:
	await _tap(control.get_global_rect().get_center())


func _start_by_touch() -> void:
	await wait_process_frames(3)
	await _tap_on(_find("Start"))
	assert_not_null(_main.state, "the game started")


func test_the_main_button_goes_through_the_alerts_and_ends_the_quarter() -> void:
	await _start_by_touch()
	assert_true(_main._strip.visible, "the first alert is open")
	for i in 12:
		if _main.state.turn == 2:
			break
		_main._turn_ready_at = 0
		await _tap_on(_main._hud._turn)
	assert_eq(_main.state.turn, 2)


func test_a_waiting_alert_opens() -> void:
	await _start_by_touch()
	_main.close_sheet()
	await wait_process_frames(2)
	await _tap_on(_main._hud._turn)
	assert_eq(_main._showing, Main.Showing.ALERT)
	assert_true(_main._strip.visible)


func test_every_button_on_the_left_opens_its_panel() -> void:
	await _start_by_touch()
	var panels := [
		Main.Showing.RESEARCH, Main.Showing.RIVAL, Main.Showing.MERCS, Main.Showing.ELECTION
	]
	for i in panels.size():
		_main.close_sheet()
		await wait_process_frames(2)
		await _tap_on(_main._hud._tabs.get_child(i))
		assert_eq(_main._showing, panels[i])
		assert_true(_main._sheet.visible)


func test_the_menu_and_the_close_button_work() -> void:
	await _start_by_touch()
	_main.close_sheet()
	await wait_process_frames(2)
	await _tap_on(_main._hud._figures.get_child(-1))
	assert_eq(_main._showing, Main.Showing.MENU)
	await _tap_on(_main._sheet._bar_row.get_child(-1))
	assert_false(_main._sheet.visible)


func test_a_grayed_out_action_brings_up_the_advisor() -> void:
	await _start_by_touch()
	_main.state.player().cash = 0
	_main.open_mercs()
	await wait_process_frames(4)
	var row: ActionRow = _main._sheet.find_children("*", "ActionRow", true, false)[0]
	# Beside the facts on it, which explain themselves.
	await _tap(row.about.get_global_rect().end - Vector2(-20, 30))
	assert_eq(_main._advisor.line, "cash")
	assert_true(_main._sheet.visible, "the panel stays open")
	await wait_until(func() -> bool: return _main._advisor.visible, 5)
	await wait_process_frames(2)
	await _tap_on(_main._advisor)
	assert_false(_main._advisor.visible)
	assert_true(_main._sheet.visible, "the panel stays open")


func test_the_map_opens_a_district_and_closes_a_panel() -> void:
	await _start_by_touch()
	_main.close_sheet()
	await wait_process_frames(40)
	await _tap(_main.city.camera.unproject_position(_main.city.place(4)))
	assert_eq(_main._showing, Main.Showing.DISTRICT)
	assert_eq(_main._district, 4)
	# The map is still sliding to the district, which would undo the move below.
	await wait_seconds(CityView.LOOK_TIME + 0.2)
	_main.city.camera.position += Vector3(500, 0, 500)
	await _tap(Vector2(_main._ui.size.x - 150, 200))
	assert_false(_main._strip.visible)


func test_a_move_on_the_strip_asks_first() -> void:
	await _start_by_touch()
	_main.state.player().cash = 500
	_main.open_district(4)
	await wait_process_frames(40)
	await _tap_on(_find("Buy the district"))
	assert_true(_main._notes.is_open())
	assert_eq(_main.state.districts[4].owner, District.NOBODY)
	await _tap(Vector2(_main._ui.size.x - 150, 200))
	assert_false(_main._notes.is_open(), "a tap beside it changes nothing")
	assert_eq(_main._showing, Main.Showing.DISTRICT)
	await _tap_on(_find("Buy the district"))
	await _tap_on(_main._notes._row.button)
	assert_eq(_main.state.districts[4].owner, GameState.PLAYER)
	assert_false(_main._notes.is_open())
	assert_true(_main._strip.visible, "the strip stays open")


func test_a_program_calms_a_district() -> void:
	await _start_by_touch()
	_main.state.player().cash = 500
	_main.state.player().influence = 50
	_main.open_district(8)
	await wait_process_frames(40)
	var anger := _main.state.districts[8].anger
	await _tap_on(_find("Community"))
	assert_eq(_main._showing, Main.Showing.COMMUNITY)
	await _tap_on(_find("Charitable donation"))
	assert_eq(_main.state.districts[8].anger, maxi(anger - Rules.PROGRAMS.donation.calm, 0))
	assert_true(_find("Apology pop-ups").disabled, "one program a quarter")


func test_an_upgrade_picks_a_branch_on_the_tree() -> void:
	await _start_by_touch()
	_main.state.player().cash = 500
	_main.state.player().influence = 50
	_main.open_district(8)
	await wait_process_frames(40)
	await _tap_on(_find("Upgrade"))
	assert_eq(_main._showing, Main.Showing.TREE)
	assert_null(_find("Upgrade"), "nothing is picked for the player")
	await _tap_on(_node("campaigns 2"))
	assert_eq(_main.state.districts[8].level, 1, "a tap only tells about it")
	await _tap_on(_find("Upgrade"))
	assert_gt(_main.state.districts[8].building, 0)
	assert_eq(_main.state.districts[8].next_branch, "campaigns")
	assert_eq(_main._showing, Main.Showing.TREE)
	await _tap_on(_main._sheet._bar_row.get_child(-1))
	assert_eq(_main._showing, Main.Showing.DISTRICT)


func test_research_starts_from_its_tree() -> void:
	await _start_by_touch()
	_main.open_research()
	await wait_process_frames(4)
	await _tap_on(_find("Control 0/5"))
	await _tap_on(_node("walls"))
	assert_null(_find("Start research"), "it needs another project first")
	await _tap_on(_node("apologies"))
	await _tap_on(_find("Start research"))
	assert_eq(_main.state.player().researching, "apologies")


func test_a_service_changes_with_one_tap() -> void:
	await _start_by_touch()
	_main.open_district(8)
	await wait_process_frames(40)
	await _tap_on(_find("Enriched feed"))
	assert_eq(_main.state.districts[8].tier, 1)
	assert_eq(_main._showing, Main.Showing.DISTRICT)


func test_figures_at_the_top_explain_themselves() -> void:
	await _start_by_touch()
	_main.close_sheet()
	await wait_process_frames(2)
	await _tap_on(_fact("Science"))
	assert_true(_main._notes.is_open())
	assert_eq(_main._showing, Main.Showing.NOTHING, "the map did not get the tap")


func test_the_walkthrough_works_by_touch() -> void:
	SaveFile.set_walkthrough_on(true)
	await _start_by_touch()
	for line: String in ["goal", "target"]:
		assert_eq(_main._advisor.line, line)
		for page in Advisor.pages(line):
			await wait_process_frames(4)
			await _tap_on(_main._advisor)
	await _tap_on(_main._hud._turn)
	assert_eq(_main._advisor.line, "own")
	await wait_seconds(CityView.LOOK_TIME + 0.2)
	await _tap(_main._lit()[0].get_center())
	assert_eq(_main._district, 8)
	for line: String in ["anger", "price"]:
		assert_eq(_main._advisor.line, line)
		for page in Advisor.pages(line):
			await wait_process_frames(4)
			await _tap_on(_main._advisor)
			assert_eq(_main._showing, Main.Showing.DISTRICT, "the map did not get the tap")
	assert_eq(_main._advisor.line, "pick")

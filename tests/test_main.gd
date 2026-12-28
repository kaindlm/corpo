extends GutTest
## Plays the real game scene through its buttons.

const SAVE := "user://test_main.save"

var _main: Main


func before_each() -> void:
	SaveFile.delete_game(SAVE)
	_main = _open_app()


func after_all() -> void:
	SaveFile.delete_game(SAVE)


func _open_app() -> Main:
	var main: Main = load("res://game/main.tscn").instantiate()
	main.save_path = SAVE
	add_child_autofree(main)
	return main


func _buttons() -> Array:
	return _main.find_children("*", "Button", true, false).filter(
		func(b: Button) -> bool: return b.is_visible_in_tree() and not b.is_queued_for_deletion()
	)


## A button by its words, or the row that has them as its name.
func _find(words: String) -> Button:
	for button: Button in _buttons():
		if button.get_parent() is ActionRow and words in button.get_parent().title:
			return button
		var labels := button.find_children("*", "Label", true, false)
		if labels and words.to_upper() in labels[0].text:
			return button
	return null


func _facts() -> Array:
	return _buttons().filter(func(b: Button) -> bool: return b is Fact)


func _fact(title: String) -> Fact:
	for fact: Fact in _facts():
		if fact.title == title:
			return fact
	return null


func _press(words: String) -> void:
	var button := _find(words)
	assert_not_null(button, words)
	if button:
		assert_false(button.disabled, words)
		button.pressed.emit()


func _touch(at: Vector2) -> void:
	for pressed: bool in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.position = at
		touch.pressed = pressed
		get_viewport().push_input(touch, true)


func _start() -> void:
	_press("Lagoon Network")
	_press("Start")
	_press("Next")
	_press("Done")
	assert_true(_main.state.alerts.is_empty())


func test_pick_a_corp_and_buy_a_lot() -> void:
	_start()
	_main.city.district_tapped.emit(6)
	_press("Clinic")
	assert_eq(_main.state.districts[6].owner, GameState.PLAYER)
	assert_eq(_main.state.districts[6].industry, "clinic")


func test_change_a_tier() -> void:
	_start()
	_main.city.district_tapped.emit(8)
	_press("Ads in dreams")
	assert_eq(_main.state.districts[8].tier, 3)


func test_a_quick_second_tap_does_not_end_the_turn() -> void:
	_start()
	_main.press_turn()
	assert_eq(_main.state.turn, 1)
	# The frame that loaded the game counts as part of a wait that starts in it.
	await wait_process_frames(2)
	await wait_seconds(Main.TURN_PAUSE / 1000.0 + 0.1)
	_press("End Q1")
	assert_eq(_main.state.turn, 2)


func test_a_whole_game_can_be_played_with_the_buttons() -> void:
	_start()
	for i in 400:
		if _main.state == null or _main.state.is_over():
			break
		_main._turn_ready_at = 0
		var alerts := _main.state.alerts
		if not alerts.is_empty() and alerts[0].has("options"):
			var choices := _buttons().filter(
				func(b: Button) -> bool: return b.get_parent() is ActionRow and not b.disabled
			)
			choices[0].pressed.emit()
		else:
			_main.press_turn()
	assert_true(_main.state.is_over())
	assert_not_null(_find("Play again"))
	assert_null(SaveFile.load_game(SAVE), "a finished game can't be continued")


func test_a_closed_game_can_be_continued() -> void:
	_start()
	_main.city.district_tapped.emit(8)
	_press("Mute costs extra")
	var before := _main.state.to_data()
	_main = _open_app()
	_press("Continue")
	assert_eq(_main.state.to_data(), before)


func test_a_broken_save_is_ignored() -> void:
	var file := FileAccess.open(SAVE, FileAccess.WRITE)
	file.store_string("not a game")
	file.close()
	assert_null(SaveFile.load_game(SAVE))
	assert_engine_error_count(1, "Godot reports the bad data and the game carries on")


func test_touching_the_sheet_does_not_reach_the_map() -> void:
	_start()
	await wait_process_frames(3)
	_main.city.district_tapped.emit(8)
	await wait_process_frames(40)
	watch_signals(_main.city)
	var sheet: Sheet = _main._sheet
	_touch(sheet.global_position + Vector2(20, 90))
	assert_signal_not_emitted(_main.city, "district_tapped")
	assert_signal_not_emitted(_main.city, "ground_tapped")
	_main.open_menu()
	await wait_process_frames(4)
	# Below the menu, where GUT's own window doesn't cover the map.
	_touch(Vector2(sheet.position.x + 100, sheet.position.y + sheet.size.y + 60))
	assert_eq(
		(
			get_signal_emit_count(_main.city, "district_tapped")
			+ get_signal_emit_count(_main.city, "ground_tapped")
		),
		1
	)


func test_the_map_slides_back_unless_the_player_moved_it() -> void:
	_start()
	await wait_process_frames(40)
	var camera := _main.city.camera
	var home := camera.position
	_main.city.district_tapped.emit(2)
	await wait_seconds(CityView.LOOK_TIME + 0.2)
	assert_gt(camera.position.distance_to(home), 1.0)
	_main.close_sheet()
	await wait_seconds(CityView.LOOK_TIME + 0.2)
	assert_almost_eq(camera.position, home, Vector3.ONE * 0.01)
	_main.city.district_tapped.emit(2)
	await wait_seconds(CityView.LOOK_TIME + 0.2)
	_main.city._on_panned(Vector2(300, 300), Vector2(320, 300))
	var moved := camera.position
	_main.close_sheet()
	await wait_seconds(CityView.LOOK_TIME + 0.2)
	assert_almost_eq(camera.position, moved, Vector3.ONE * 0.01)


func test_tapping_each_district_finds_it() -> void:
	for i in Rules.DISTRICTS:
		assert_eq(CityView.district_at(CityView.place(i)), i)
	assert_eq(CityView.district_at(Vector3(20, 0, 0)), -1)


func test_every_district_has_models_and_ads() -> void:
	for industry: String in Rules.INDUSTRIES:
		for level in range(1, Rules.MAX_LEVEL + 1):
			assert_true(ResourceLoader.exists(DistrictView.MODELS % ("%s_%d" % [industry, level])))
		for corp: String in ["nobody"] + Rules.CORPS.keys():
			assert_true(ResourceLoader.exists(DistrictView.ADS % [corp, industry]))


func test_a_fact_explains_itself_without_doing_anything() -> void:
	_start()
	_main.city.district_tapped.emit(8)
	await wait_process_frames(4)
	var before := _main.state.to_data()
	# These sit left of the middle. GUT's own window covers the rest and takes the touches there.
	for title: String in ["Upgrade", "Income", "Low income", "Protest at 50"]:
		_main._sheet._scroll.ensure_control_visible(_fact(title))
		await wait_process_frames(2)
		_touch(_fact(title).get_global_rect().get_center())
		await wait_process_frames(2)
		assert_true(_main._notes.is_open(), title)
		assert_eq(_main._notes._title.text, title)
		_touch(Vector2(360, 5))
		await wait_process_frames(2)
		assert_false(_main._notes.is_open(), title)
	_fact("Apologize").pressed.emit()
	assert_eq(_main._notes._title.text, "Apologize")
	assert_eq(_main.state.to_data(), before)


func test_every_fact_has_something_to_say() -> void:
	_start()
	var openers: Array[Callable] = [_main.open_research, _main.open_rival, _main.open_menu]
	for i in Rules.DISTRICTS:
		openers.append(_main.open_district.bind(i))
	for opener in openers:
		opener.call()
		for fact: Fact in _facts():
			assert_ne(fact.title, "")
			assert_ne(fact.note, "", fact.title)


func test_a_move_that_is_not_possible_says_why() -> void:
	_start()
	_main.state.player().cash = 0
	_main.city.district_tapped.emit(8)
	assert_true(_find("Upgrade").disabled)
	assert_string_contains(_fact("Upgrade").note, "can't afford")
	_main.state.player().schemed = true
	_main.open_rival()
	assert_true(_find("Steal research").disabled)
	assert_string_contains(_fact("Steal research").note, "already schemed")


func test_the_anger_shown_for_next_quarter_is_what_happens() -> void:
	_start()
	_main.state.rival().cash = 0
	for anger: int in [0, 44, 90]:
		for tier in Rules.TIER_ANGER.size():
			var copy := GameState.from_data(_main.state.to_data())
			copy.districts[8].anger = anger
			copy.districts[8].tier = tier
			var shown := DistrictSheet.next_anger(copy, copy.districts[8])
			TurnRunner.end_turn(copy)
			if shown < Rules.REVOLT:
				assert_eq(copy.districts[8].anger, shown)
			else:
				assert_eq(copy.districts[8].owner, District.NOBODY)


func test_the_interface_takes_the_color_of_the_corp() -> void:
	for id: String in Rules.CORPS:
		_main.play(GameState.start(id, 1))
		assert_eq(Look.me, Look.CORP_COLORS[id])
		assert_eq(_fact("Cash").get_theme_color("font_color"), Look.CORP_COLORS[id])
		assert_ne(Look.them, Look.me)


func test_buttons_are_big_enough_and_text_is_readable() -> void:
	_start()
	var openers: Array[Callable] = [_main.open_research, _main.open_rival, _main.open_menu]
	for i in [0, 4, 6, 8]:
		openers.append(_main.open_district.bind(i))
	for opener in openers:
		opener.call()
		await wait_process_frames(4)
		for button: Button in _buttons():
			var what := button.text
			if button is Fact:
				what = button.title
			elif button.get_parent() is ActionRow:
				what = button.get_parent().title
			assert_gte(button.size.y, float(Look.TOUCH), what)
			assert_gte(button.size.x, 72.0, what)
			assert_gte(button.get_theme_font_size("font_size"), Look.SMALL, what)
			assert_lte(button.get_global_rect().end.x, _main._ui.size.x, what)
		for label: Label in _main.find_children("*", "Label", true, false):
			assert_gte(label.get_theme_font_size("font_size"), Look.SMALL, label.text)
	assert_eq(Look.TOUCH, 88)


func test_the_quarter_report_lists_what_each_district_earned() -> void:
	_start()
	var earns := Economy.income(_main.state, _main.state.districts[8])
	TurnRunner.end_turn(_main.state)
	assert_eq(_main.state.alerts[0].earned.districts[8], earns)
	_main.open_next_alert()
	assert_not_null(_fact("Earned"))


func test_the_top_bar_warns_about_a_power_shortage() -> void:
	_start()
	assert_eq(_fact("Power").get_theme_color("font_color"), Look.text)
	_main.state.districts[8].level = 3
	_main.state.districts[7].level = 3
	_main.refresh()
	assert_eq(_fact("Power").text, "6/4")
	assert_eq(_fact("Power").get_theme_color("font_color"), Look.WARNING)
	assert_string_contains(_fact("Power").note, "33%")

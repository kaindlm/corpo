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


func _find(words: String) -> Button:
	for button: Button in _buttons():
		var labels := button.find_children("*", "Label", true, false)
		if words in button.text or (labels and words in labels[0].text):
			return button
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
				func(b: Button) -> bool: return b.text.is_empty() and not b.disabled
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
	_press("Continue your game")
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
	_touch(Vector2(sheet.global_position.x + 360, sheet.global_position.y - 60))
	assert_signal_emitted(_main.city, "district_tapped")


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

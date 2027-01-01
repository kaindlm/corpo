extends AppTest
## Checks where things sit on a phone held sideways.

## The game window is taller here than on a phone, which has this much.
const PHONE_HEIGHT := 720.0


func _hud_buttons() -> Array:
	return _main._hud._tabs.get_children() + [_main._hud._turn]


func test_the_strip_leaves_most_of_the_map_free() -> void:
	_start()
	_main.state.districts[4].level = 1
	for notch: float in [0.0, 60.0]:
		_main.notch = notch
		for i in Rules.DISTRICTS:
			_main.open_district(i)
			await wait_process_frames(4)
			var strip := _main._strip.get_global_rect()
			var what: String = _main.state.districts[i].title()
			var screen := Rect2(Vector2.ZERO, _main._ui.size).grow_individual(-notch, 0, -notch, 0)
			assert_true(screen.encloses(strip), what)
			assert_lte(strip.size.y, Strip.HEIGHT + 1, what)
			for button: Button in _hud_buttons():
				assert_false(strip.intersects(button.get_global_rect()), what)
				assert_true(screen.encloses(button.get_global_rect()), what)


func test_every_event_fits_on_the_strip() -> void:
	_start()
	for event: Dictionary in Events.DECK:
		_main.state.alerts = [Events.write(_main.state, event, _main.state.districts[8])]
		_main.open_next_alert()
		await wait_process_frames(4)
		var strip := _main._strip.get_global_rect()
		var screen := Rect2(Vector2.ZERO, _main._ui.size)
		assert_true(screen.encloses(strip), event.title)
		var top := strip.position.y - screen.size.y + PHONE_HEIGHT
		assert_gt(top, _main._hud._tabs.get_global_rect().end.y, event.title)


func test_menus_fill_the_screen_and_need_no_scrolling() -> void:
	_start()
	_main.state.player().team_level = 2
	var openers: Array[Callable] = [
		_main.open_research,
		_main.open_rival,
		_main.open_mercs,
		_main.open_election,
		_main.open_menu
	]
	for i in Rules.DISTRICTS:
		openers.append(
			func() -> void:
				_main.open_district(i)
				_main.open_details()
		)
	for industry: String in Rules.INDUSTRIES:
		openers.append(
			func() -> void:
				_main.state.districts[8].industry = industry
				_main.open_district(8)
				_main.open_tree()
		)
	for notch: float in [0.0, 60.0]:
		_main.notch = notch
		for opener in openers:
			opener.call()
			await wait_process_frames(4)
			var sheet := _main._sheet
			var what: String = sheet._bar_row.get_child(0).text
			assert_eq(sheet.get_global_rect().size, _main._ui.size, what)
			var room := sheet._scroll.size.y - _main._ui.size.y + PHONE_HEIGHT
			assert_lte(sheet._content.get_combined_minimum_size().y, room, what)
			assert_lte(
				sheet._scroll.get_global_rect().end.x,
				_main._ui.size.x - notch - Look.EDGE + 1,
				what
			)


func test_results_bring_every_district_into_view() -> void:
	# Without a window the screen is square, which no phone is.
	var window := get_tree().root
	var before := window.size
	window.size = Vector2i(1560, 720)
	_start()
	for index: int in [0, 2, 6]:
		_main.state.districts[index].owner = GameState.PLAYER
		_main.state.districts[index].industry = "housing"
	_main.city.camera.size = 60
	TurnRunner.end_turn(_main.state)
	_main.refresh()
	_main.open_next_alert()
	await wait_seconds(CityView.LOOK_TIME + 0.4)
	var free := _main._hud.free_area()
	free.size.x = free.end.x - _main._recap.get_rect().end.x
	free.position.x = _main._recap.get_rect().end.x
	free = free.grow(2 - MapLabel.RING)
	for index: int in [0, 2, 6, 8]:
		assert_true(free.has_point(_main.city.middle(index)), str(index))
	_main.close_sheet()
	await wait_seconds(CityView.LOOK_TIME + 0.4)
	assert_almost_eq(_main.city.camera.size, 60.0, 0.01, "it zooms back in")
	window.size = before

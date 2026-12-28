extends AppTest
## Checks where things sit on a phone held sideways.


func test_panels_stay_on_screen_and_clear_of_the_main_button() -> void:
	_start()
	var openers: Array[Callable] = [
		_main.open_research,
		_main.open_rival,
		_main.open_mercs,
		_main.open_election,
		_main.open_menu
	]
	_main.state.player().team_level = 2
	for i in Rules.DISTRICTS:
		openers.append(_main.open_district.bind(i))
	for notch: float in [0.0, 60.0]:
		_main.notch = notch
		for opener in openers:
			opener.call()
			await wait_process_frames(4)
			var panel := _main._sheet.get_global_rect()
			var screen := Rect2(Vector2.ZERO, _main._ui.size)
			assert_true(screen.encloses(panel), _main._sheet._bar_row.get_child(0).text)
			for button: Button in _main._hud._tabs.get_children() + [_main._hud._turn]:
				assert_false(panel.intersects(button.get_global_rect()), "covers a button")
				assert_true(
					screen.grow_individual(-notch, 0, -notch, 0).encloses(button.get_global_rect())
				)

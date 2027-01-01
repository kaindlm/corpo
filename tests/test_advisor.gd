extends AppTest
## The advisor says what is missing, and nothing else.


func _open_details() -> void:
	var mine: District = _main.state.owned_by(_main.state.player())[0]
	_main.open_district(mine.index)
	_main.open_details()


func _open_upgrade() -> void:
	var mine: District = _main.state.owned_by(_main.state.player())[0]
	_main.open_district(mine.index)
	_main.open_tree()
	_node("%s 2" % Trees.BRANCHES[mine.industry].keys()[0]).pressed.emit()
	await wait_process_frames(1)


func _row(title: String) -> ActionRow:
	for row: ActionRow in _main._sheet.find_children("*", "ActionRow", true, false):
		if row.title == title:
			return row
	return null


func _say(row: ActionRow) -> String:
	row.explain()
	return _main._advisor.line


func _tap(row: ActionRow, drift := 0.0) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.global_position = Vector2(0.0 if pressed else drift, 0)
		row.button.gui_input.emit(event)


func test_every_page_has_a_voice() -> void:
	for line: String in Advisor.SCRIPT.data.lines:
		for page in Advisor.pages(line).size():
			var recording := Advisor.recording(line, page)
			var voice: AudioStream = load(Advisor.VOICE % recording)
			# The voice rings on for a moment after the lips have closed.
			var rest := voice.get_length() - Hologram.seconds_of(recording)
			assert_between(rest, 0.0, 0.4, recording)
	for step in Walkthrough.STEPS:
		assert_has(Advisor.SCRIPT.data.lines, step)


func test_her_mouth_opens_with_the_voice_and_closes_after_it() -> void:
	var face := Hologram.new()
	autofree(face)
	face.start("price_1", "calm")
	var widest := 0.0
	for i in 60:
		face.show_at(i / 30.0, 1 / 30.0)
		widest = maxf(widest, face._mouth.x)
	assert_gt(widest, 5.0)
	for i in 15:
		face.show_at(60.0, 1 / 30.0)
	assert_almost_eq(face._mouth.x, 0.0, 0.05)


func test_the_menu_turns_her_voice_off() -> void:
	_start()
	_main.open_menu()
	_press("Voice")
	assert_false(SaveFile.is_voice_on())
	_main.close_sheet()
	_main._advisor.say("power")
	await wait_seconds(0.6)
	assert_true(_main._advisor.visible)
	assert_false(_main._advisor._voice.playing)
	_main.open_menu()
	_press("Voice")
	_main._advisor.say("power")
	await wait_seconds(0.6)
	assert_true(_main._advisor._voice.playing)
	_main._advisor.leave()
	assert_false(_main._advisor._voice.playing)


func test_an_upgrade_names_the_cash_before_the_materials() -> void:
	_start()
	var player := _main.state.player()
	player.cash = 0
	player.materials = 0
	await _open_upgrade()
	assert_eq(_row("Upgrade").refusals, ["cash", "materials"] as Array[String])
	assert_eq(_say(_row("Upgrade")), "cash")
	player.cash = 5000
	await _open_upgrade()
	assert_eq(_say(_row("Upgrade")), "materials")
	player.materials = 500
	await _open_upgrade()
	assert_eq(_row("Upgrade").refusals.size(), 0)


func test_tapping_a_grayed_out_row_speaks_but_scrolling_does_not() -> void:
	_start()
	_main.state.player().cash = 0
	_main.open_mercs()
	var row: ActionRow = _main._sheet.find_children("*", "ActionRow", true, false)[0]
	_tap(row, 60.0)
	assert_eq(_main._advisor.line, "")
	_tap(row)
	assert_eq(_main._advisor.line, "cash")


func test_each_blocked_move_has_its_reason() -> void:
	var state := GameState.start("lagoon", 1)
	var me := state.player()
	var theirs: District = state.owned_by(state.rival())[0]
	me.cash = 5000
	theirs.anger = 0
	assert_eq(Refusals.force_sale(state, me, theirs), ["no_strike"] as Array[String])
	assert_eq(Refusals.war(state, me), ["no_team"] as Array[String])
	me.schemes = 1
	assert_eq(Refusals.stir(state, me), ["schemed"] as Array[String])
	state.truce_until = state.turn + 3
	assert_eq(Refusals.stir(state, me), ["truce"] as Array[String])
	theirs.grudge_against = me.index
	theirs.grudge_until = state.turn + 3
	assert_eq(Refusals.buy(state, me, theirs), ["grudge"] as Array[String])
	me.researching = "billing"
	assert_eq(Refusals.research(me, "scabs"), ["lab_busy"] as Array[String])


func test_an_idle_lab_comes_up_once() -> void:
	_start()
	var player := _main.state.player()
	player.researching = ""
	_main._known_wrongs = Refusals.at_quarter_start(_main.state, player)
	_main._point_out_wrongs()
	assert_eq(_main._advisor.line, "")
	player.researching = "billing"
	_main._point_out_wrongs()
	player.researching = ""
	_main._point_out_wrongs()
	assert_eq(_main._advisor.line, "lab_idle")


func test_the_advisor_leaves_by_itself_and_stays_clear_of_the_panel() -> void:
	_start()
	_main.open_district(8)
	_main._advisor.say("power")
	await wait_until(func() -> bool: return _main._advisor.visible, 5)
	await wait_process_frames(3)
	var card := _main._advisor.get_global_rect()
	assert_false(card.intersects(_main._strip.get_global_rect()))
	assert_false(card.intersects(_main._hud._turn.get_global_rect()))
	assert_lt(card.size.y, Advisor.FACE.y + Advisor.WORDS_HEIGHT + 20)
	assert_true(Rect2(Vector2.ZERO, _main._ui.size).encloses(card))
	_main._advisor._seconds = 10.0
	await wait_process_frames(2)
	assert_false(_main._advisor.visible)

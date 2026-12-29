class_name Main
extends Node
## Connects the rules, the city and the interface, and saves after every move.

enum Showing { NOTHING, ALERT, DISTRICT, RESEARCH, RIVAL, MERCS, ELECTION, MENU, DETAILS }

const NOTICE_TIME := 3.0
const NOTICE_WIDTH := 560.0
## Tapping quickly through the alerts must not also end the turn.
const TURN_PAUSE := 500

## Tests and screenshots point this at another file, so they never touch a real game.
var save_path := SaveFile.GAME
var state: GameState
## Room that tests and screenshots keep free at both sides, like a phone's camera hole.
var notch := 0.0

var _showing := Showing.NOTHING
var _district := -1
var _turn_ready_at := 0
var _screen: FullScreen
var _hud: Hud
var _strip := Strip.new()
var _sheet := Sheet.new()
var _notes: Notes
var _advisor := Advisor.new()
## What was already wrong when the last quarter started, so the advisor says it only once.
var _known_wrongs: Array[String] = []
var _notice_box := PanelContainer.new()
var _notice_timer := Timer.new()

@onready var city: CityView = $City
@onready var _ui: Control = $Interface/Root
@onready var _music: AudioStreamPlayer = $Music
@onready var _place_sound: AudioStreamPlayer = $PlaceSound


func _ready() -> void:
	Look.use_corp("lagoon")
	_dress()
	_ui.add_child(_strip)
	_ui.add_child(_sheet)
	_ui.add_child(_advisor)
	_build_notice()
	_sheet.closed.connect(_go_back)
	city.district_tapped.connect(open_district)
	city.ground_tapped.connect(close_sheet)
	get_viewport().size_changed.connect(_fit)
	_music.playing = SaveFile.is_music_on()
	show_start()


func _process(_delta: float) -> void:
	if state:
		_hud.place_labels(city)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _notes.is_open():
			_notes.close()
		elif _showing == Showing.NOTHING:
			get_tree().quit()
		else:
			_go_back()


## Closes what is open. The details of a district lie over its strip.
func _go_back() -> void:
	if _showing == Showing.DETAILS:
		open_district(_district)
	else:
		close_sheet()


func show_start() -> void:
	state = null
	_advisor.leave()
	_hud.hide()
	close_sheet()
	city.show_state(GameState.start("lagoon", 1))
	var saved := SaveFile.load_game(save_path)
	_new_screen().show_start(saved != null, start_game, func() -> void: play(saved))


func start_game(corp: String) -> void:
	play(GameState.start(corp, randi()))


func play(new_state: GameState) -> void:
	state = new_state
	_remove_screen()
	Look.use_corp(state.player().id)
	_dress()
	_advisor.use_corp(state.player().id)
	_known_wrongs = Refusals.at_quarter_start(state, state.player())
	if state.turn == 1:
		_known_wrongs.erase("lab_idle")
	refresh()
	_fit()
	open_next_alert()


## The main button goes through the alerts first and then ends the turn.
func press_turn() -> void:
	if _showing == Showing.ALERT:
		answer_alert(-1)
	elif not state.alerts.is_empty():
		open_next_alert()
	elif Time.get_ticks_msec() >= _turn_ready_at:
		TurnRunner.end_turn(state)
		refresh()
		_point_out_wrongs()
		open_next_alert()


## The advisor brings up a problem unasked in the quarter when it begins.
func _point_out_wrongs() -> void:
	var wrongs := Refusals.at_quarter_start(state, state.player())
	if not state.is_over():
		for wrong in wrongs:
			if wrong not in _known_wrongs:
				_advisor.say(wrong)
				break
	_known_wrongs = wrongs


func open_next_alert() -> void:
	if _finish_if_over():
		return
	if state.alerts.is_empty():
		_turn_ready_at = Time.get_ticks_msec() + TURN_PAUSE
		close_sheet()
		return
	_open(Showing.ALERT)
	var about: Variant = state.alerts[0].get("goto")
	if about is int:
		_look_at(about)
	elif state.alerts[0].has("earned"):
		_look_over(state.alerts[0].earned.districts.keys())
	else:
		_select(-1)


func open_district(index: int) -> void:
	if state == null:
		return
	_district = index
	_open(Showing.DISTRICT)
	_look_at(index)


func open_details() -> void:
	_open(Showing.DETAILS)


func open_research() -> void:
	_open(Showing.RESEARCH)


func open_rival() -> void:
	_open(Showing.RIVAL)


func open_mercs() -> void:
	_open(Showing.MERCS)


func open_election() -> void:
	_open(Showing.ELECTION)


func open_menu() -> void:
	_open(Showing.MENU)


func close_sheet() -> void:
	_showing = Showing.NOTHING
	_strip.hide()
	_sheet.hide()
	_select(-1)
	city.look_back()
	if state:
		_hud.show()
		_hud.show_turn(state, false)


## Runs a move from Actions, then shows what changed.
func act(move: Callable, builds: bool) -> void:
	var result: Variant = move.call()
	if result is String:
		_report_scheme(result)
	elif result and builds:
		_place_sound.play()
	refresh()
	if not _finish_if_over():
		_open(_showing, true)


func refresh() -> void:
	city.show_state(state)
	_hud.show_state(state)
	if state.is_over():
		SaveFile.delete_game(save_path)
	else:
		SaveFile.save_game(state, save_path)


func answer_alert(option: int) -> void:
	TurnRunner.clear_alert(state, option)
	refresh()
	open_next_alert()


func _open_alert_subject() -> void:
	var about: Variant = state.alerts[0].goto
	TurnRunner.clear_alert(state)
	refresh()
	if about is int:
		open_district(about)
	elif about == "mercs":
		open_mercs()
	elif about == "election":
		open_election()
	else:
		open_research()


func _open(what: Showing, keep_scroll := false) -> void:
	_showing = what
	if what not in [Showing.DISTRICT, Showing.DETAILS]:
		_select(-1)
	_fill(keep_scroll)
	var on_map := what in [Showing.ALERT, Showing.DISTRICT]
	_strip.visible = on_map
	_sheet.visible = not on_map
	_hud.visible = on_map
	_hud.show_turn(state, what == Showing.ALERT)
	_fit.call_deferred()


func _select(index: int) -> void:
	city.select(index)
	_hud.select(index)


func _fill(keep_scroll := false) -> void:
	_strip.clear()
	_sheet.clear(keep_scroll)
	match _showing:
		Showing.ALERT:
			AlertStrip.fill(_strip, state, answer_alert, _open_alert_subject)
		Showing.DISTRICT:
			DistrictStrip.fill(_strip, state, state.districts[_district], act, open_details)
		Showing.DETAILS:
			DistrictSheet.fill(_sheet, state, state.districts[_district], act)
		Showing.RESEARCH:
			CorpSheets.research(_sheet, state, act)
		Showing.RIVAL:
			CorpSheets.rival(_sheet, state, act)
		Showing.MERCS:
			MercSheet.fill(_sheet, state, act)
		Showing.ELECTION:
			ElectionSheet.fill(_sheet, state, act)
		Showing.MENU:
			CorpSheets.menu(_sheet, _toggle_music, show_start)


## Centers a district in the part of the map that the strip leaves free.
func _look_at(index: int) -> void:
	_select(index)
	var free := await _open_map()
	if free.has_area():
		city.look_at_district(index, free.get_center())


## Makes sure that these districts are all in view.
func _look_over(districts: Array) -> void:
	_select(-1)
	var free := await _open_map()
	if free.has_area():
		city.look_over(districts, free.grow(-MapLabel.ROOM))


## Where the map is free of the interface. Empty if the strip has closed.
func _open_map() -> Rect2:
	# The strip knows its height once its text has wrapped.
	for i in 3:
		await get_tree().process_frame
	if state == null or not _strip.visible:
		return Rect2()
	var free := _hud.free_area()
	free.end.y = _strip.position.y
	return free


func _toggle_music() -> void:
	SaveFile.set_music_on(not SaveFile.is_music_on())
	_music.playing = SaveFile.is_music_on()
	_fill()


func _finish_if_over() -> bool:
	if not state.is_over():
		return false
	close_sheet()
	_advisor.leave()
	_hud.hide()
	_new_screen().show_end(state, show_start)
	return true


func _new_screen() -> FullScreen:
	_remove_screen()
	_screen = FullScreen.new()
	_ui.add_child(_screen)
	_notes.move_to_front()
	_fit.call_deferred()
	return _screen


func _remove_screen() -> void:
	if _screen:
		_screen.queue_free()
		_screen = null


func _report_scheme(result: String) -> void:
	if result == "caught":
		var note := "Added in every district you own."
		var anger := Fact.new("anger", Look.change(Rules.CAUGHT_ANGER), "Anger", note, Look.WARNING)
		_show_notice("Your agents were caught.", anger)
	elif result == "worked":
		var anger := Fact.new("anger", Look.change(Rules.STIR_ANGER), "Anger", "Added there.")
		_show_notice("It worked.", anger)
	elif Rules.TECHS.has(result):
		var stolen: String = Rules.TECHS[result].name.to_lower()
		_show_notice("You stole %s." % stolen, CorpSheets.tech_fact(result))


func _show_notice(words: String, fact: Fact) -> void:
	for child in _notice_box.get_children():
		child.queue_free()
	var row := Look.row(0)
	row.add_child(Look.paragraph(words))
	row.add_child(fact)
	_notice_box.add_child(row)
	var frame := Frame.new(Look.me, Color(Look.selected, 0.97))
	frame.content_margin_left = Look.MARGIN
	_notice_box.add_theme_stylebox_override("panel", frame)
	_notice_box.show()
	_notice_timer.start(NOTICE_TIME)


func _build_notice() -> void:
	_notice_box.hide()
	_ui.add_child(_notice_box)
	_notice_timer.one_shot = true
	_notice_timer.timeout.connect(_notice_box.hide)
	add_child(_notice_timer)


## Rebuilds what stays on screen, in the colors of the corp being played.
func _dress() -> void:
	_ui.theme = Look.theme()
	if _hud:
		_hud.queue_free()
		# Until it is gone, it would still answer to taps.
		_notes.remove_from_group(Fact.NOTES)
		_notes.queue_free()
	_hud = Hud.new()
	_hud.menu_pressed.connect(open_menu)
	_hud.research_pressed.connect(open_research)
	_hud.rival_pressed.connect(open_rival)
	_hud.mercs_pressed.connect(open_mercs)
	_hud.election_pressed.connect(open_election)
	_hud.turn_pressed.connect(press_turn)
	_ui.add_child(_hud)
	_ui.move_child(_hud, 0)
	_notes = Notes.new()
	_ui.add_child(_notes)
	_advisor.move_to_front()


## Places everything inside the safe area. Both sides keep the same distance, so nothing moves when
## the phone is turned the other way around.
func _fit() -> void:
	var screen := _ui.size
	var window := Vector2(DisplayServer.window_get_size())
	var safe := Rect2(notch, 0, screen.x - notch * 2, screen.y)
	if OS.has_feature("mobile") and window.x > 0:
		var part := Rect2(DisplayServer.get_display_safe_area())
		safe = Rect2(part.position * screen / window, part.size * screen / window)
		var side := maxf(safe.position.x, screen.x - safe.end.x)
		safe.position.x = side
		safe.size.x = screen.x - side * 2
	_hud.fit_screen(safe)
	if _screen:
		_screen.fit_screen(safe, screen)
	_sheet.fit_screen(safe, screen)
	var free := _hud.free_area()
	var beside_turn := free
	beside_turn.size.x -= Hud.TURN_SIZE.x + Look.GAP
	_strip.fit(free if _strip.is_wide else beside_turn)
	_advisor.size = Vector2(Advisor.FACE.x, 0)
	var floor_of_it := _hud.turn_top()
	if _strip.visible:
		floor_of_it = minf(floor_of_it, _strip.position.y)
	_advisor.position = (
		Vector2(free.end.x, floor_of_it - Look.GAP) - _advisor.get_combined_minimum_size()
	)
	_notes.right_edge = _advisor.position.x - Look.GAP
	_notice_box.size.x = minf(NOTICE_WIDTH, free.size.x)
	_notice_box.position = Vector2(free.end.x - _notice_box.size.x, free.position.y)

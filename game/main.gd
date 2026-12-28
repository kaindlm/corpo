class_name Main
extends Node
## Connects the rules, the city and the interface, and saves after every move.

enum Showing { NOTHING, ALERT, DISTRICT, RESEARCH, RIVAL, MENU }

## Moves districts down a little on the screen, because their towers reach up.
const LABEL_ROOM := 40.0
const NOTICE_TIME := 3.0
## Tapping quickly through the alerts must not also end the turn.
const TURN_PAUSE := 500

## Tests and screenshots point this at another file, so they never touch a real game.
var save_path := SaveFile.GAME
var state: GameState

var _showing := Showing.NOTHING
var _district := -1
var _turn_ready_at := 0
var _screen: FullScreen
var _hud := Hud.new()
var _sheet := Sheet.new()
var _notice := Look.paragraph("", Look.BODY)
var _notice_box := PanelContainer.new()
var _notice_timer := Timer.new()

@onready var city: CityView = $City
@onready var _ui: Control = $Interface/Root
@onready var _music: AudioStreamPlayer = $Music
@onready var _place_sound: AudioStreamPlayer = $PlaceSound


func _ready() -> void:
	_ui.theme = Look.theme()
	_ui.add_child(_hud)
	_ui.add_child(_sheet)
	_build_notice()
	_sheet.closed.connect(close_sheet)
	_sheet.resized.connect(_fit)
	_hud.menu_pressed.connect(open_menu)
	_hud.research_pressed.connect(open_research)
	_hud.rival_pressed.connect(open_rival)
	_hud.turn_pressed.connect(press_turn)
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
		if _showing == Showing.NOTHING:
			get_tree().quit()
		else:
			close_sheet()


func show_start() -> void:
	state = null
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
	_hud.show()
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
		open_next_alert()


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
	else:
		city.select(-1)


func open_district(index: int) -> void:
	if state == null:
		return
	_district = index
	_open(Showing.DISTRICT)
	_look_at(index)


func open_research() -> void:
	_open(Showing.RESEARCH)


func open_rival() -> void:
	_open(Showing.RIVAL)


func open_menu() -> void:
	_open(Showing.MENU)


func close_sheet() -> void:
	_showing = Showing.NOTHING
	_sheet.hide()
	city.select(-1)
	city.look_back()
	if state:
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
		_fill_sheet(true)


func refresh() -> void:
	city.show_state(state)
	_hud.show_state(state)
	_hud.show_turn(state, false)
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
	else:
		open_research()


func _open(what: Showing) -> void:
	_showing = what
	if what != Showing.DISTRICT:
		city.select(-1)
	_fill_sheet()
	_sheet.show()
	_hud.show_turn(state, what == Showing.ALERT)
	_fit.call_deferred()


func _fill_sheet(keep_scroll := false) -> void:
	_sheet.clear(keep_scroll)
	match _showing:
		Showing.ALERT:
			AlertSheet.fill(_sheet, state, answer_alert, _open_alert_subject)
		Showing.DISTRICT:
			DistrictSheet.fill(_sheet, state, state.districts[_district], act)
		Showing.RESEARCH:
			CorpSheets.research(_sheet, state, act)
		Showing.RIVAL:
			CorpSheets.rival(_sheet, state, act)
		Showing.MENU:
			CorpSheets.menu(_sheet, _toggle_music, show_start)


## Centers a district in the part of the map that the sheet leaves free.
func _look_at(index: int) -> void:
	city.select(index)
	# The sheet knows its height once its text has wrapped.
	await get_tree().process_frame
	await get_tree().process_frame
	if state == null or not _sheet.visible:
		return
	var top := _hud.top_height()
	var middle := (top + _ui.size.y - _hud.bottom_height() - _sheet.size.y) / 2
	city.look_at_district(index, Vector2(_ui.size.x / 2, middle + LABEL_ROOM))


func _toggle_music() -> void:
	SaveFile.set_music_on(not SaveFile.is_music_on())
	_music.playing = SaveFile.is_music_on()
	_fill_sheet()


func _finish_if_over() -> bool:
	if not state.is_over():
		return false
	close_sheet()
	_hud.hide()
	_new_screen().show_end(state, show_start)
	return true


func _new_screen() -> FullScreen:
	_remove_screen()
	_screen = FullScreen.new()
	_ui.add_child(_screen)
	return _screen


func _remove_screen() -> void:
	if _screen:
		_screen.queue_free()
		_screen = null


func _report_scheme(result: String) -> void:
	if result == "caught":
		_show_notice("Your agents were caught. +%d anger at home." % Rules.CAUGHT_ANGER)
	elif result == "worked":
		_show_notice("It worked. +%d anger there." % Rules.STIR_ANGER)
	elif Rules.TECHS.has(result):
		_show_notice("You stole %s." % Rules.TECHS[result].name.to_lower())


func _show_notice(words: String) -> void:
	_notice.text = words
	_notice_box.show()
	_notice_timer.start(NOTICE_TIME)


func _build_notice() -> void:
	_notice_box.add_theme_stylebox_override("panel", Look.box(Look.RAISED, 20))
	_notice_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice_box.add_child(_notice)
	_notice_box.hide()
	_ui.add_child(_notice_box)
	_notice_timer.one_shot = true
	_notice_timer.timeout.connect(_notice_box.hide)
	add_child(_notice_timer)


## Places the sheet above the bottom bar, and everything inside the safe area.
func _fit() -> void:
	var screen := _ui.size
	var window := Vector2(DisplayServer.window_get_size())
	var safe := Rect2(DisplayServer.get_display_safe_area())
	if OS.has_feature("mobile") and window.x > 0:
		_hud.fit_screen(Rect2(safe.position * screen / window, safe.size * screen / window))
	else:
		_hud.fit_screen(Rect2(Vector2.ZERO, screen))
	var width := minf(screen.x, Sheet.WIDEST)
	_sheet.size.x = width
	_sheet.position = Vector2(
		(screen.x - width) / 2, screen.y - _hud.bottom_height() - _sheet.size.y
	)
	_notice_box.position = Vector2(Look.MARGIN, _hud.top_height() + Look.GAP)
	_notice_box.size.x = screen.x - Look.MARGIN * 2

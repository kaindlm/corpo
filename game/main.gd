# gdlint: disable=max-public-methods
class_name Main
extends Node
## Connects the rules, the city and the interface, and saves after every move.

enum Showing {
	NOTHING,
	ALERT,
	DISTRICT,
	RESEARCH,
	RIVAL,
	MERCS,
	ELECTION,
	MENU,
	DETAILS,
	RECAP,
	LEADER,
	CAPTAIN,
	COMMUNITY,
	TREE
}

## The full screens about the district that is open. They lie over its strip.
const ON_DISTRICT: Array[Showing] = [
	Showing.DETAILS, Showing.LEADER, Showing.TREE, Showing.COMMUNITY
]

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
## The research project to show, or empty for the one that fits best.
var _project := ""
var _turn_ready_at := 0
var _screen: FullScreen
var _hud: Hud
var _strip := Strip.new()
var _sheet := Sheet.new()
var _recap := RecapPanel.new()
var _notes: Notes
var _advisor := Advisor.new()
var _spotlight := Spotlight.new()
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
	_ui.add_child(_recap)
	_recap.line_pressed.connect(_follow)
	_ui.add_child(_sheet)
	_spotlight.find_targets = _lit
	_ui.add_child(_spotlight)
	_ui.add_child(_advisor)
	_build_notice()
	_advisor.dismissed.connect(_on_advisor_dismissed)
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


## Closes what is open. The screens of a district lie over its strip.
func _go_back() -> void:
	if _showing in ON_DISTRICT:
		open_district(_district)
	elif _showing == Showing.CAPTAIN:
		open_mercs()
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
	var last := SaveFile.load_game(save_path)
	if last:
		Walkthrough.retire(last)
	var fresh := GameState.start(corp, randi())
	if SaveFile.is_walkthrough_on():
		Walkthrough.begin(fresh)
	play(fresh)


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
		if _advisor.line in Walkthrough.ON_ALERT:
			if _advisor.turn_page():
				return
			_finish_step(_advisor.line)
			_teach()
			return
		if _is_recap():
			_finish_step("recap")
		answer_alert(-1)
	elif _showing == Showing.RECAP:
		close_sheet()
	elif not state.alerts.is_empty():
		open_next_alert()
	elif Walkthrough.holds_turn(state):
		# She goes on, or says again what comes first.
		if not _advisor.turn_page():
			_advisor.leave()
			_teach()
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
			# The walkthrough has its own words for the lab.
			var is_taught: bool = wrong == "lab_idle" and "lab" in state.lessons
			if wrong not in _known_wrongs and not is_taught:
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
	elif state.alerts[0].has("recap"):
		_look_over(state.recap.earned.districts.keys())
	else:
		_select(-1)


func open_district(index: int) -> void:
	if state == null:
		return
	_district = index
	var owner := state.districts[index].owner
	if owner != GameState.RIVAL:
		_finish_step("own" if owner == GameState.PLAYER else "for_sale")
	_open(Showing.DISTRICT)
	_look_at(index)


func open_details() -> void:
	_open(Showing.DETAILS)


func open_leader() -> void:
	_finish_step("leader")
	_open(Showing.LEADER)


func open_captain() -> void:
	_finish_step("captain")
	_open(Showing.CAPTAIN)


## Brings last quarter's news up again.
func open_recap() -> void:
	_open(Showing.RECAP)
	_look_over(state.recap.earned.districts.keys())


## Goes to what a line of the recap is about. The map is beside it, and everything else closes it.
func _follow(goto: Variant) -> void:
	if goto is int:
		_look_at(goto)
		return
	if _showing == Showing.ALERT:
		TurnRunner.clear_alert(state)
		refresh()
	var openers := {
		"research": open_research,
		"rival": open_rival,
		"mercs": open_mercs,
		"election": open_election,
	}
	openers[goto].call()


## The upgrades of the district that is open.
func open_tree() -> void:
	# Whoever has seen that an upgrade can be paid for still hears about the branches.
	_finish_step("upgrade" if "upgrade" in state.lessons else "branch")
	_open(Showing.TREE)


## The ways to calm the district that is open.
func open_community() -> void:
	_open(Showing.COMMUNITY)


## "project" is the one to show first, if it matters.
func open_research(project := "") -> void:
	_project = project
	_open(Showing.RESEARCH)


func open_rival() -> void:
	_finish_step("rival")
	_open(Showing.RIVAL)


func open_mercs() -> void:
	_finish_step("mercs")
	if state.is_at_war():
		_finish_step("war")
	_open(Showing.MERCS)


func open_election() -> void:
	_finish_step("election")
	_open(Showing.ELECTION)


func open_menu() -> void:
	_open(Showing.MENU)


func close_sheet() -> void:
	_showing = Showing.NOTHING
	_strip.hide()
	_sheet.hide()
	_recap.hide()
	_select(-1)
	if state == null:
		city.look_back()
		return
	_hud.show()
	_hud.show_turn(state, false)
	_teach()


## Runs a move from Actions, then shows what changed.
func act(move: Callable, builds: bool) -> void:
	var before := Walkthrough.snapshot(state)
	var result: Variant = move.call()
	Walkthrough.finish_moves(state, before)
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
	_save()


func _save() -> void:
	if state.is_over():
		SaveFile.delete_game(save_path)
	else:
		SaveFile.save_game(state, save_path)


func answer_alert(option: int) -> void:
	TurnRunner.clear_alert(state, option)
	refresh()
	open_next_alert()


func _open(what: Showing, keep_scroll := false) -> void:
	_showing = what
	if what not in [Showing.DISTRICT] + ON_DISTRICT:
		_select(-1)
	_fill(keep_scroll)
	var news := _is_recap()
	var on_map := news or what in [Showing.ALERT, Showing.DISTRICT]
	_recap.visible = news
	_strip.visible = on_map and not news
	_sheet.visible = not on_map
	_hud.visible = on_map
	_hud.show_turn(state, what == Showing.ALERT, news)
	_fit.call_deferred()
	_teach()


func _is_recap() -> bool:
	return _showing == Showing.RECAP or (_showing == Showing.ALERT and state.alerts[0].has("recap"))


## Brings up the step of the walkthrough that fits what is open, or sends the last one away.
func _teach() -> void:
	if Walkthrough.settle(state):
		_save()
	var said := _advisor.line
	var step := ""
	if said and said not in Walkthrough.STEPS:
		# What the player is short of comes first.
		step = said
	elif _strip.visible or _showing in [Showing.ALERT, Showing.NOTHING]:
		step = Walkthrough.next(state, _showing == Showing.ALERT, _open_district())
	if step != said:
		_advisor.leave()
		if step:
			_advisor.teach(step, step in Walkthrough.READ)
			_fit.call_deferred()
	if _showing == Showing.NOTHING:
		var places := Walkthrough.places(step, state, -1)
		if places:
			_look_over(places)
		else:
			city.look_back()


func _finish_step(step: String) -> void:
	if Walkthrough.finish(state, step):
		_save()


func _on_advisor_dismissed(line: String, tapped: bool) -> void:
	if state == null or state.is_over():
		return
	if tapped and line in Walkthrough.READ:
		_finish_step(line)
	_teach()


## The district on the strip, or -1.
func _open_district() -> int:
	return _district if _showing == Showing.DISTRICT else -1


## Where on the screen the things are that the advisor is talking about.
func _lit() -> Array[Rect2]:
	if state == null or not _advisor.visible or not _hud.visible:
		return []
	var controls: Array[Control] = []
	match _advisor.line:
		"goal":
			controls = _on_strip(["Districts to win"])
		"target":
			controls = _on_strip(["Board target"])
		"anger":
			controls = _on_strip([state.districts[_district].title()])
		"buy":
			controls = _on_strip(["Buy the district"])
			if controls.is_empty():
				# An empty lot has its price under its name.
				controls = _on_strip([state.districts[_district].title()])
		"figures":
			for figure: String in ["Science", "Materials", "Influence", "Power", "Population"]:
				controls.append(_hud.find(figure))
		"price", "pick":
			var district := state.districts[_district]
			for tier in Rules.TIER_INCOME.size():
				controls.append_array(_on_strip([district.tier_name(tier)]))
		"end":
			controls = [_hud.turn_button()]
		"lab":
			controls = [_hud.find("Research")]
		"rival":
			controls = [_hud.find("Rival")]
		"mercs", "war", "captain":
			controls = [_hud.find("Mercs")]
		"election":
			controls = [_hud.find("Election")]
		"power":
			controls = [_hud.find("Power")]
		"recap":
			controls = [_recap]
		_:
			return _lit_places()
	# What lies side by side gets one outline.
	var all := controls[0].get_global_rect()
	for control in controls:
		all = all.merge(control.get_global_rect())
	return [all.grow(-Spotlight.ROOM) if controls[0] is ActionRow else all]


## A step about a district lights it up on the map, and once it is open, the move on the strip.
func _lit_places() -> Array[Rect2]:
	var found: Array[Rect2] = []
	var moves := {"upgrade": "Upgrade", "branch": "Upgrade", "protest": "Community"}
	var free := _hud.free_area()
	if _strip.visible:
		free.end.y = _strip.position.y
	for index in Walkthrough.places(_advisor.line, state, _open_district()):
		if index == _open_district() and moves.has(_advisor.line):
			for cell in _on_strip([moves[_advisor.line]]):
				found.append(cell.get_global_rect().grow(-Spotlight.ROOM))
		elif free.has_point(city.middle(index)):
			var side := Vector2.ONE * MapLabel.RING
			found.append(Rect2(city.middle(index) - side, side * 2))
	return found


## The rows and facts on the strip that have one of these names.
func _on_strip(names: Array) -> Array[Control]:
	var found: Array[Control] = []
	for control: Control in _strip.find_children("*", "Control", true, false):
		if (control is ActionRow or control is Fact) and control.title in names:
			found.append(control)
	return found


func _select(index: int) -> void:
	city.select(index)
	_hud.select(index)


func _fill(keep_scroll := false) -> void:
	_strip.clear()
	_sheet.clear(keep_scroll)
	match _showing:
		Showing.ALERT:
			if _is_recap():
				_recap.fill(state, state.recap)
			else:
				AlertStrip.fill(_strip, state, answer_alert)
		Showing.RECAP:
			_recap.fill(state, state.recap)
		Showing.LEADER:
			var place := state.districts[_district]
			SkillSheet.fill(_sheet, state, place.leader, place, act)
		Showing.CAPTAIN:
			SkillSheet.fill(_sheet, state, state.player().captain, null, act)
		Showing.DISTRICT:
			DistrictStrip.fill(
				_strip,
				state,
				state.districts[_district],
				act,
				open_details,
				open_leader,
				open_tree,
				open_community
			)
		Showing.DETAILS:
			var mine := state.districts[_district]
			DistrictSheet.fill(_sheet, state, mine, act, open_leader, open_tree, open_community)
		Showing.TREE:
			DistrictTree.fill(_sheet, state, state.districts[_district], act, open_research)
		Showing.COMMUNITY:
			CommunitySheet.fill(_sheet, state, state.districts[_district], act)
		Showing.RESEARCH:
			ResearchSheet.fill(_sheet, state, act, _project)
		Showing.RIVAL:
			CorpSheets.rival(_sheet, state, act)
		Showing.MERCS:
			MercSheet.fill(_sheet, state, act, open_captain)
		Showing.ELECTION:
			ElectionSheet.fill(_sheet, state, act)
		Showing.MENU:
			CorpSheets.menu(_sheet, _toggle_music, _toggle_voice, _toggle_walkthrough, show_start)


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
	# A district under the buttons on the left couldn't be tapped.
	var buttons := _hud.find("Research").get_global_rect().end.x
	free = free.grow_side(SIDE_LEFT, minf(0.0, free.position.x - buttons))
	if free.has_area():
		city.look_over(districts, free.grow(-MapLabel.ROOM))


## Where the map is free of the interface. Empty if something else has opened.
func _open_map() -> Rect2:
	var before := _showing
	# The strip knows its height once its text has wrapped.
	for i in 3:
		await get_tree().process_frame
	if state == null or state.is_over() or _showing != before:
		return Rect2()
	var free := _hud.free_area()
	if _strip.visible:
		free.end.y = _strip.position.y
	if _recap.visible:
		var edge := _recap.get_rect().end.x + Look.GAP
		free.size.x = free.end.x - edge
		free.position.x = edge
	if _advisor.line in Walkthrough.STEPS:
		free.end.x = _advisor.position.x - Look.GAP
	return free


func _toggle_music() -> void:
	SaveFile.set_music_on(not SaveFile.is_music_on())
	_music.playing = SaveFile.is_music_on()
	_fill()


func _toggle_voice() -> void:
	SaveFile.set_voice_on(not SaveFile.is_voice_on())
	_fill()


## Turning it off ends it in this game too. Turning it on is for the next new game.
func _toggle_walkthrough() -> void:
	SaveFile.set_walkthrough_on(not SaveFile.is_walkthrough_on())
	if not SaveFile.is_walkthrough_on():
		state.lessons.clear()
		_save()
	_fill()


func _finish_if_over() -> bool:
	if not state.is_over():
		return false
	Walkthrough.retire(state)
	state.lessons.clear()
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
	if result == "backfired":
		var said := "Added here, and %d in your other districts." % Rules.BACKFIRE_ELSEWHERE
		var more := Look.change(Rules.BACKFIRE_ANGER)
		var fact := Fact.new("anger", more, "Anger", said, Look.WARNING)
		_show_notice("A resident filmed the van.", fact)
	elif result == "caught":
		var note := "Added in every district you own."
		var anger := Fact.new("anger", Look.change(Rules.CAUGHT_ANGER), "Anger", note, Look.WARNING)
		_show_notice("Our involvement became public.", anger)
	elif result == "worked":
		var anger := Fact.new("anger", Look.change(Rules.STIR_ANGER), "Anger", "Added there.")
		_show_notice("It worked.", anger)
	elif Rules.TECHS.has(result):
		var stolen: String = Rules.TECHS[result].name.to_lower()
		_show_notice("We borrowed %s." % stolen, CorpSheets.tech_fact(result))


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
	_hud.recap_pressed.connect(open_recap)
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
	_recap.fit(free, _hud.top_height())
	_strip.fit(free if _strip.is_wide else beside_turn)
	_advisor.size = Vector2.ZERO
	var floor_of_it := _hud.turn_top()
	if _strip.visible:
		floor_of_it = minf(floor_of_it, _strip.position.y)
	_advisor.position = (
		Vector2(free.end.x, floor_of_it - Look.GAP) - _advisor.get_combined_minimum_size()
	)
	_notes.right_edge = _advisor.position.x - Look.GAP
	_notice_box.size.x = minf(NOTICE_WIDTH, free.size.x)
	_notice_box.position = Vector2(free.end.x - _notice_box.size.x, free.position.y)

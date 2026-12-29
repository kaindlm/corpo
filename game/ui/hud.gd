class_name Hud
extends Control
## What stays on screen: the bar at the top, the buttons on the left, the main button at the bottom
## right, and the labels on the map.

signal menu_pressed
signal research_pressed
signal rival_pressed
signal mercs_pressed
signal election_pressed
signal turn_pressed

enum Tab { NONE, RESEARCH, RIVAL, MERCS, ELECTION }

const TARGET_CELLS := 15
const NARROWEST_BAR := 60.0
const SPACE := 10.0
const TURN_SIZE := Vector2(280, 100)

var _figures := Look.row(0)
var _tabs := Look.column(SPACE)
var _turn: Button
var _top := PanelContainer.new()
var _safe := Rect2()
var _labels: Array[MapLabel] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in Rules.DISTRICTS:
		var label := MapLabel.new()
		_labels.append(label)
		add_child(label)
	_top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_top.add_child(_figures)
	add_child(_top)
	add_child(_tabs)


func show_state(state: GameState) -> void:
	_empty(_figures)
	var cash := Look.money(state.player().cash)
	var money := Fact.new("coin", cash, "Cash", "What you can spend this quarter.", Look.me)
	_figures.add_child(money.resize(40, 44, Look.DISPLAY_BOLD))
	for fact in _stocks(state):
		_figures.add_child(Look.space())
		_figures.add_child(fact)
	_figures.add_child(Look.space())
	_show_board(state)
	var quarter := "%d/%d" % [state.turn, Rules.LAST_TURN]
	var ending := "After Q%d, the corp with the higher value wins." % Rules.LAST_TURN
	var clock := Fact.new(
		"clock", quarter, "Quarter %d of %d" % [state.turn, Rules.LAST_TURN], ending
	)
	_figures.add_child(clock.resize(34, Look.BODY, Look.DISPLAY))
	var menu := Button.new()
	menu.icon = Look.icon("menu")
	menu.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu.custom_minimum_size = Vector2(Look.TOUCH, Look.TOUCH)
	menu.add_theme_constant_override("icon_max_width", 40)
	Look.color_button(menu, Look.text)
	menu.pressed.connect(func() -> void: menu_pressed.emit())
	_figures.add_child(menu)
	for i in _labels.size():
		_labels[i].show_district(state, state.districts[i])


## The main button works through the alerts and then ends the turn. It is away while a decision
## is open.
func show_turn(state: GameState, reading_alert: bool, tab := Tab.NONE) -> void:
	_empty(_tabs)
	var tabs: Array[Array] = [
		[research_pressed, "flask", "Research", Tab.RESEARCH],
		[rival_pressed, "eye", "Rival", Tab.RIVAL],
		[mercs_pressed, "swords", "Mercs", Tab.MERCS],
		[election_pressed, "ballot", "Election", Tab.ELECTION],
	]
	for made: Array in tabs:
		var opened: Signal = made[0]
		var button := Look.button("", func() -> void: opened.emit(), false, made[1], tab == made[3])
		button.tooltip_text = made[2]
		button.custom_minimum_size.x = Look.TOUCH
		button.mouse_filter = Control.MOUSE_FILTER_STOP
		_tabs.add_child(button)
	if _turn:
		_turn.queue_free()
	_turn = Look.button(turn_words(state, reading_alert), _press_turn, true)
	# These buttons lie on the map, and a tap that also reached it would close the panel again.
	_turn.mouse_filter = Control.MOUSE_FILTER_STOP
	_turn.visible = not (reading_alert and state.alerts[0].has("options"))
	add_child(_turn)
	_place_turn()


static func turn_words(state: GameState, reading_alert: bool) -> String:
	var waiting := state.alerts.size()
	if reading_alert:
		return "Next" if waiting > 1 else "Done"
	if waiting:
		return "1 alert" if waiting == 1 else "%d alerts" % waiting
	return "End Q%d" % state.turn


func place_labels(city: CityView) -> void:
	for i in _labels.size():
		_labels[i].place_at(city.front_corner(i))


## Keeps clear of notches and rounded corners.
func fit_screen(safe: Rect2) -> void:
	_safe = safe
	var style := StyleBoxFlat.new()
	style.bg_color = Look.panel
	style.border_color = Look.line
	style.set_border_width(SIDE_BOTTOM, 2)
	style.content_margin_left = safe.position.x + Look.EDGE - 6
	style.content_margin_right = size.x - safe.end.x + 4
	style.content_margin_top = safe.position.y
	_top.add_theme_stylebox_override("panel", style)
	_tabs.position = Vector2(safe.position.x + Look.EDGE, free_area().position.y)
	_place_turn()


func top_height() -> float:
	return _safe.position.y + Look.TOUCH


## The part of the screen that panels and the map share, right of the buttons.
func free_area() -> Rect2:
	var from := Vector2(_safe.position.x + Look.EDGE + Look.TOUCH + SPACE, top_height() + SPACE)
	return Rect2(from, _safe.end - Vector2(Look.EDGE, SPACE) - from)


func _place_turn() -> void:
	if _turn:
		_turn.size = TURN_SIZE
		_turn.position = free_area().end - TURN_SIZE


func _stocks(state: GameState) -> Array[Fact]:
	var player := state.player()
	var made := Economy.production(state, player)
	var science := "Finishes projects. You make %d a quarter, and clinics make more." % made.science
	var materials := (
		"Pay for upgrades and new buildings. You make %d a quarter, and factories make more."
		% made.materials
	)
	var influence := (
		"Wins undecided votes in elections. You make %d a quarter, and media makes more."
		% made.influence
	)
	var use := Economy.power_use(state, player)
	var supply := Economy.power_supply(state, player)
	var power := "What you use, out of what you have. Power districts add more."
	if use > supply:
		var cut := roundi((1.0 - Economy.power_share(state, player)) * 100)
		power = "You use more than you have, which cuts your income by %d%%." % cut
	return [
		Fact.new("flask", str(player.science), "Science", science),
		Fact.new("box", str(player.materials), "Materials", materials),
		Fact.new("star", str(player.influence), "Influence", influence),
		Fact.new(
			"power",
			"%d/%d" % [use, supply],
			"Power",
			power,
			Look.WARNING if use > supply else Look.text
		),
		Fact.new("people", people_words(state, player), "Population", "People in your districts."),
	]


## Counts people in thousands.
static func people_words(state: GameState, corp: Corp) -> String:
	var total := 0
	for district in state.owned_by(corp):
		total += district.population
	return "%dk" % roundi(total / 1000.0)


## Income against the board's next target. There are no targets in the last few quarters.
func _show_board(state: GameState) -> void:
	var due := Economy.next_board_turn(state.turn)
	if due == 0:
		return
	var target: int = Rules.BOARD_TARGETS[due]
	var income := Economy.corp_income(state, state.player())
	var color := Look.WARNING if income < target else Look.me
	var note := (
		"The board wants %s a quarter by Q%d. You earn %s. Miss %d targets and you are fired."
		% [Look.money(target), due, Look.money(income), Rules.BOARD_PATIENCE]
	)
	if state.player().strikes:
		note += " You have missed %d." % state.player().strikes
	_figures.add_child(Fact.new("target", "", "Board target", note, color).flush())
	var share := minf(1, float(income) / target)
	var bar := CellBar.new(TARGET_CELLS, 15).show_parts([[0.0, share, color]])
	bar.size_flags_stretch_ratio = 4
	# On a narrow screen a sliver of a bar would say nothing. The numbers next to it stay.
	bar.resized.connect(func() -> void: bar.modulate.a = float(bar.size.x >= NARROWEST_BAR))
	_figures.add_child(bar)
	var words := Look.row(0)
	words.add_child(Look.gap(12))
	words.add_child(Look.label(Look.money(income), Look.BODY, color, Look.TEXT_BOLD))
	words.add_child(Look.label(" / " + Look.money(target)))
	_figures.add_child(words)
	_figures.add_child(Look.space())


func _press_turn() -> void:
	turn_pressed.emit()


func _empty(box: Control) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()

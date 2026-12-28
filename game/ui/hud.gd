class_name Hud
extends Control
## The bars at the top and bottom of the screen, and the labels on the map.

signal menu_pressed
signal research_pressed
signal rival_pressed
signal mercs_pressed
signal election_pressed
signal turn_pressed

enum Tab { NONE, RESEARCH, RIVAL, MERCS, ELECTION }

## How much wider the main button is than the others.
const TURN_SHARE := 2.4
const TARGET_CELLS := 25

var _figures := Look.row(0)
var _stocks := Look.row(0)
var _board := Look.row(10)
var _buttons := Look.row(12)
var _turn: Button
var _top := PanelContainer.new()
var _bottom := PanelContainer.new()
var _labels: Array[MapLabel] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in Rules.DISTRICTS:
		var label := MapLabel.new()
		_labels.append(label)
		add_child(label)
	_top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	var column := Look.column(-18)
	column.add_child(_figures)
	column.add_child(_stocks)
	column.add_child(_board)
	_top.add_child(column)
	add_child(_top)
	_bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_bottom.add_child(_buttons)
	add_child(_bottom)


func show_state(state: GameState) -> void:
	_empty(_figures)
	var cash := Look.money(state.player().cash)
	var money := Fact.new("coin", cash, "Cash", "What you can spend this quarter.", Look.me)
	_figures.add_child(money.resize(44, 52, Look.DISPLAY_BOLD))
	_figures.add_child(Look.space())
	var quarter := "%d/%d" % [state.turn, Rules.LAST_TURN]
	var ending := "After Q%d, the corp with the higher value wins." % Rules.LAST_TURN
	var clock := Fact.new(
		"clock", quarter, "Quarter %d of %d" % [state.turn, Rules.LAST_TURN], ending
	)
	_figures.add_child(clock.resize(34, 30, Look.DISPLAY))
	var menu := Button.new()
	menu.icon = Look.icon("menu")
	menu.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu.custom_minimum_size = Vector2(Look.TOUCH, Look.TOUCH)
	menu.add_theme_constant_override("icon_max_width", 40)
	Look.color_button(menu, Look.text)
	menu.pressed.connect(func() -> void: menu_pressed.emit())
	_figures.add_child(menu)
	_show_stocks(state)
	_show_board(state)
	for i in _labels.size():
		_labels[i].show_district(state, state.districts[i])


## The main button works through the alerts and then ends the turn. It is away while a decision
## is open.
func show_turn(state: GameState, reading_alert: bool, tab := Tab.NONE) -> void:
	_empty(_buttons)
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
		_buttons.add_child(button)
	_turn = Look.button(turn_words(state, reading_alert), _press_turn, true)
	_turn.size_flags_stretch_ratio = TURN_SHARE
	_turn.visible = not (reading_alert and state.alerts[0].has("options"))
	_buttons.add_child(_turn)
	for button: Button in _buttons.get_children():
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL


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
	var right := size.x - safe.end.x
	_set_padding(_top, safe.position.x, right, maxf(safe.position.y, 6), 0, false)
	_set_padding(_bottom, safe.position.x, right, 20, maxf(size.y - safe.end.y, 22), true)


func bottom_height() -> float:
	return _bottom.size.y


func top_height() -> float:
	return _top.size.y


func _show_stocks(state: GameState) -> void:
	_empty(_stocks)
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
	var facts: Array[Fact] = [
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
	for i in facts.size():
		if i:
			_stocks.add_child(Look.space())
		_stocks.add_child(facts[i].flush() if i == 0 else facts[i])


## Counts people in thousands.
static func people_words(state: GameState, corp: Corp) -> String:
	var total := 0
	for district in state.owned_by(corp):
		total += district.population
	return "%dk" % roundi(total / 1000.0)


## Income against the board's next target. There are no targets in the last few quarters.
func _show_board(state: GameState) -> void:
	_empty(_board)
	var due := Economy.next_board_turn(state.turn)
	_board.visible = due > 0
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
	_board.add_child(Fact.new("target", "", "Board target", note, color).flush())
	var share := minf(1, float(income) / target)
	_board.add_child(CellBar.new(TARGET_CELLS, 15).show_parts([[0.0, share, color]]))
	var words := Look.row(0)
	words.add_child(Look.label(Look.money(income), Look.BODY, color, Look.TEXT_BOLD))
	words.add_child(Look.label(" / " + Look.money(target)))
	_board.add_child(words)


func _press_turn() -> void:
	turn_pressed.emit()


func _empty(box: Control) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()


func _set_padding(
	bar: PanelContainer, left: float, right: float, top: float, low: float, at_bottom: bool
) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Look.panel
	style.border_color = Look.line
	style.set_border_width(SIDE_TOP if at_bottom else SIDE_BOTTOM, 2)
	style.content_margin_left = Look.MARGIN - (0 if at_bottom else 20) + left
	style.content_margin_right = Look.MARGIN - (0 if at_bottom else 4) + right
	style.content_margin_top = top
	style.content_margin_bottom = low
	bar.add_theme_stylebox_override("panel", style)

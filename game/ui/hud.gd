class_name Hud
extends Control
## What stays on screen: a row of figures at the top, the buttons on the left, the main button at
## the bottom right, and the labels on the map. None of it has a panel, so the map stays in view.

signal menu_pressed
signal research_pressed
signal rival_pressed
signal mercs_pressed
signal election_pressed
signal turn_pressed
signal recap_pressed

const SPACE := 10.0
const TURN_SIZE := Vector2(224, 92)
## How far the dark fade behind the figures reaches.
const FADE := 130.0
const TAB_WIDTH := 106.0
const TAB_ICON := 42

var _figures := Look.row(0)
var _tabs := Look.column(0)
var _tabs_plate := Panel.new()
var _turn: Button
var _safe := Rect2()
var _labels: Array[MapLabel] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in Rules.DISTRICTS:
		var label := MapLabel.new()
		_labels.append(label)
		add_child(label)
	add_child(_fade())
	add_child(_figures)
	var frame := Frame.new(Look.line, Color(Look.panel, 0.85))
	_tabs_plate.add_theme_stylebox_override("panel", frame)
	_tabs_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tabs_plate)
	add_child(_tabs)
	_build_tabs()


func show_state(state: GameState) -> void:
	_empty(_figures)
	var cash := Look.money(state.player().cash)
	var money := Fact.new("", cash, "Cash", "What you can spend this quarter.", Look.me)
	_figures.add_child(money.resize(0, Look.STRIP_FIGURE, Look.DISPLAY_BOLD).flush())
	for fact in _stocks(state):
		_figures.add_child(fact)
	_figures.add_child(Look.space())
	_show_board(state)
	var quarter := "%d/%d" % [state.turn, Rules.LAST_TURN]
	var ending := "After Q%d, the corp with the higher value wins." % Rules.LAST_TURN
	var clock := Fact.new(
		"calendar", quarter, "Quarter %d of %d" % [state.turn, Rules.LAST_TURN], ending
	)
	if state.recap:
		clock.pressed.connect(func() -> void: recap_pressed.emit())
	_figures.add_child(clock)
	var menu := Button.new()
	menu.icon = Look.icon("menu")
	menu.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	menu.custom_minimum_size = Vector2(Look.TOUCH, Look.TOUCH)
	menu.add_theme_constant_override("icon_max_width", 40)
	Look.color_button(menu, Look.text)
	menu.pressed.connect(func() -> void: menu_pressed.emit())
	_figures.add_child(menu)
	# They lie straight on the map, which must not get the same tap.
	for button: Button in _figures.find_children("*", "Button", true, false):
		button.mouse_filter = Control.MOUSE_FILTER_STOP
		button.add_theme_constant_override("outline_size", 8)
		button.add_theme_color_override("font_outline_color", Color(Look.BASE, 0.7))
	for i in _labels.size():
		_labels[i].show_district(state.districts[i])


## The main button works through the alerts and then ends the turn. It is away while a decision
## is open.
func show_turn(state: GameState, reading_alert: bool, reading_recap := false) -> void:
	if _turn:
		_turn.queue_free()
	_turn = Look.button(
		"Done" if reading_recap and not reading_alert else turn_words(state, reading_alert),
		_press_turn,
		true
	)
	# These buttons lie on the map, and a tap that also reached it would close the panel again.
	_turn.mouse_filter = Control.MOUSE_FILTER_STOP
	# The recap lies over them.
	_tabs.visible = not reading_recap
	_tabs_plate.visible = not reading_recap
	_turn.visible = not (reading_alert and state.alerts[0].has("options"))
	add_child(_turn)
	_place_turn()
	var results: Dictionary = {}
	if reading_recap:
		results = state.recap.earned.districts
	for i in _labels.size():
		var district := state.districts[i]
		if results.has(i):
			var kept := district.owner == GameState.PLAYER
			_labels[i].show_result(results[i], Economy.anger_change(state, district) if kept else 0)
		else:
			_labels[i].hide_result()


func select(index: int) -> void:
	for i in _labels.size():
		_labels[i].set_selected(i == index)


static func turn_words(state: GameState, reading_alert: bool) -> String:
	var waiting := state.alerts.size()
	if reading_alert:
		return "Next" if waiting > 1 else "Done"
	if waiting:
		return "1 alert" if waiting == 1 else "%d alerts" % waiting
	return "End Q%d" % state.turn


func place_labels(city: CityView) -> void:
	for i in _labels.size():
		_labels[i].place_at(city.middle(i), top_height())


## Keeps clear of notches and rounded corners.
func fit_screen(safe: Rect2) -> void:
	_safe = safe
	_figures.position = Vector2(safe.position.x + Look.EDGE - 6, safe.position.y)
	_figures.size = Vector2(safe.size.x - Look.EDGE * 2 + 6, Look.TOUCH)
	_tabs.position = Vector2(safe.position.x + Look.EDGE, top_height())
	_tabs_plate.position = _tabs.position
	_tabs_plate.size = Vector2(TAB_WIDTH, Look.TOUCH * _tabs.get_child_count())
	_place_turn()


func top_height() -> float:
	return _safe.position.y + Look.TOUCH


## The part of the screen below the figures.
func free_area() -> Rect2:
	var from := Vector2(_safe.position.x + Look.EDGE, top_height())
	return Rect2(from, _safe.end - Vector2(Look.EDGE, SPACE * 1.5) - from)


## What the advisor can point at: a button on the left or a figure at the top, by its name.
func find(name_of_it: String) -> Control:
	for button: Button in _tabs.get_children():
		if button.name == name_of_it:
			return button
	for figure in _figures.get_children():
		if figure is Fact and figure.title == name_of_it:
			return figure
	return null


func turn_button() -> Button:
	return _turn


func turn_top() -> float:
	return free_area().end.y - TURN_SIZE.y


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
		Fact.new("science", str(player.science), "Science", science),
		Fact.new("materials", str(player.materials), "Materials", materials),
		Fact.new("influence", str(player.influence), "Influence", influence),
		Fact.new(
			"bolt",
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
	_figures.add_child(Fact.new("target", Look.money(income), "Board target", note, color))
	_figures.add_child(Look.label("/ " + Look.money(target), Look.BODY, Look.text, Look.TEXT_BOLD))
	_figures.add_child(Look.gap(14))


func _build_tabs() -> void:
	var tabs: Array[Array] = [
		[research_pressed, "science", "Research"],
		[rival_pressed, "rival", "Rival"],
		[mercs_pressed, "mercs", "Mercs"],
		[election_pressed, "ballot", "Election"],
	]
	for made: Array in tabs:
		var opened: Signal = made[0]
		var button := Button.new()
		button.name = made[2]
		button.custom_minimum_size = Vector2(TAB_WIDTH, Look.TOUCH)
		for state: String in ["normal", "hover", "focus", "pressed"]:
			button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		var content := Look.column(-2)
		content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		content.alignment = BoxContainer.ALIGNMENT_CENTER
		content.add_child(Look.picture(made[1], Look.text, TAB_ICON))
		var title := Look.label(made[2], Look.SMALL, Look.text, Look.TEXT_BOLD)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_theme_constant_override("outline_size", 10)
		title.add_theme_color_override("font_outline_color", Color(Look.BASE, 0.8))
		content.add_child(title)
		button.add_child(content)
		button.button_down.connect(func() -> void: content.modulate = Look.me)
		button.button_up.connect(func() -> void: content.modulate = Color.WHITE)
		button.pressed.connect(func() -> void: opened.emit())
		_tabs.add_child(button)


func _fade() -> TextureRect:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(Look.BASE, 0.9))
	gradient.set_color(1, Color(Look.BASE, 0.0))
	var picture := GradientTexture2D.new()
	picture.gradient = gradient
	picture.fill_to = Vector2(0, 1)
	var made := TextureRect.new()
	made.texture = picture
	made.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	made.offset_bottom = FADE
	return made


func _press_turn() -> void:
	turn_pressed.emit()


func _empty(box: Control) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()

class_name Hud
extends Control
## The bars at the top and bottom of the screen, and the labels on the map.

signal menu_pressed
signal research_pressed
signal rival_pressed
signal turn_pressed

var _cash := Look.label("", Look.TITLE, Look.TEXT, true)
var _income := Look.label("", Look.BODY, Look.QUIET)
var _board := Look.label("", Look.SMALL, Look.QUIET)
var _quarter := Look.label("", Look.BODY, Look.TEXT, true)
var _research := Look.button("Research", func() -> void: research_pressed.emit())
var _rival := Look.button("Rival", func() -> void: rival_pressed.emit())
var _turn := Look.primary(Look.button("", func() -> void: turn_pressed.emit()))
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
	_build_top()
	_build_bottom()


func show_state(state: GameState) -> void:
	var player := state.player()
	var income := Economy.corp_income(state, player)
	_cash.text = Look.money(player.cash)
	_income.text = "+%s a quarter" % Look.money(income)
	_quarter.text = "Q%d of %d" % [state.turn, Rules.LAST_TURN]
	var due := Economy.next_board_turn(state.turn)
	_board.visible = due > 0
	if due:
		var target: int = Rules.BOARD_TARGETS[due]
		_board.text = "Board wants %s a quarter by Q%d" % [Look.money(target), due]
		var behind := income < target
		_board.add_theme_color_override("font_color", Look.WARNING if behind else Look.GOOD)
	for i in _labels.size():
		_labels[i].show_district(state, state.districts[i])


## The main button works through the alerts and then ends the turn.
func show_turn(state: GameState, reading_alert: bool) -> void:
	var waiting := state.alerts.size()
	_turn.disabled = reading_alert and state.alerts[0].has("options")
	if _turn.disabled:
		_turn.text = "Choose above"
	elif reading_alert:
		_turn.text = "Next, %d left" % (waiting - 1) if waiting > 1 else "Done"
	elif waiting:
		_turn.text = "1 alert" if waiting == 1 else "%d alerts" % waiting
	else:
		_turn.text = "End Q%d" % state.turn


func place_labels(city: CityView) -> void:
	for i in _labels.size():
		_labels[i].place_at(city.front_corner(i))


## Keeps clear of notches and rounded corners.
func fit_screen(safe: Rect2) -> void:
	var right := size.x - safe.end.x
	_set_padding(_top, safe.position.x, right, maxf(safe.position.y, 12), 10)
	_set_padding(_bottom, safe.position.x, right, 12, maxf(size.y - safe.end.y, 16))


func bottom_height() -> float:
	return _bottom.size.y


func top_height() -> float:
	return _top.size.y


func _build_top() -> void:
	_top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	add_child(_top)
	var row := HBoxContainer.new()
	var money := VBoxContainer.new()
	money.add_theme_constant_override("separation", 0)
	money.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var figures := HBoxContainer.new()
	figures.add_child(_cash)
	figures.add_child(_income)
	money.add_child(figures)
	money.add_child(_board)
	row.add_child(money)
	row.add_child(_quarter)
	var menu := Look.button("Menu", func() -> void: menu_pressed.emit())
	menu.custom_minimum_size = Vector2(104, 64)
	menu.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(menu)
	_top.add_child(row)


func _build_bottom() -> void:
	_bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_bottom)
	var row := HBoxContainer.new()
	for made: Button in [_research, _rival, _turn]:
		made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(made)
	_turn.size_flags_stretch_ratio = 1.5
	_bottom.add_child(row)


func _set_padding(bar: PanelContainer, left: float, right: float, top: float, low: float) -> void:
	var style := Look.box(Look.SURFACE, Look.MARGIN, 0)
	style.content_margin_left = Look.MARGIN + left
	style.content_margin_right = Look.MARGIN + right
	style.content_margin_top = top
	style.content_margin_bottom = low
	bar.add_theme_stylebox_override("panel", style)

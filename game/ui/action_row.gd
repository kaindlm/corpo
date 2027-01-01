class_name ActionRow
extends PanelContainer
## A framed row that does one thing when tapped. The facts on it stay separate, so tapping one
## explains it without doing anything.

const SIDE := 14
const CELL_SIDE := 10

var title: String
var button := Button.new()
var content: BoxContainer
## Its explanation and its price, if "listed" made it.
var about: Fact
var price_words := ""
## The advisor's lines about why the row is grayed out, the most important first.
var refusals: Array[String] = []

var _padding := MarginContainer.new()
var _price: Label
var _pressed_at := Vector2.INF


func _init(
	name_of_it: String, action: Callable, disabled := false, chosen := false, stacked := false
) -> void:
	title = name_of_it
	custom_minimum_size.y = Look.TOUCH
	mouse_filter = Control.MOUSE_FILTER_PASS
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var empty := StyleBoxEmpty.new()
	add_theme_stylebox_override("panel", empty)
	var line := Look.track if disabled else Look.line
	var frame := Frame.new(line, Look.me if chosen else Look.fill)
	if disabled:
		frame.fill = Color.TRANSPARENT
	var held := frame.copy()
	held.fill = Look.me.darkened(0.2) if chosen else Look.track
	for state: String in ["normal", "hover", "disabled"]:
		button.add_theme_stylebox_override(state, frame)
	button.add_theme_stylebox_override("pressed", held)
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	button.disabled = disabled
	if action.is_valid():
		button.pressed.connect(action)
	add_child(button)
	content = Look.column(0) if stacked else Look.row(6)
	_padding.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_padding.add_theme_constant_override("margin_right", SIDE)
	if stacked:
		_padding.add_theme_constant_override("margin_left", SIDE)
		_padding.add_theme_constant_override("margin_top", SIDE)
		_padding.add_theme_constant_override("margin_bottom", SIDE)
	_padding.add_child(content)
	add_child(_padding)


## An icon that explains the row, its name, some facts and what it costs.
static func listed(
	explains: Fact, action: Callable, facts: Array, figure: String, disabled := false
) -> ActionRow:
	var made := ActionRow.new(explains.title, action, disabled)
	made.about = explains
	made.price_words = figure
	Look.color_button(explains, Look.quiet if disabled else Look.me)
	made.content.add_child(explains)
	made.content.add_child(made._name_label())
	for fact: Fact in facts:
		made.content.add_child(fact)
	if figure:
		var color := Look.quiet if disabled else Look.me
		var price := Look.label(figure, Look.BODY, color, Look.DISPLAY)
		price.custom_minimum_size.x = 92
		price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		made.content.add_child(price)
		made._price = price
	return made


## Lets the advisor say why the row is grayed out when it is tapped.
func refuse(reasons: Array[String]) -> ActionRow:
	if button.disabled and not reasons.is_empty():
		refusals = reasons
		button.gui_input.connect(_on_refused_input)
	return self


## Says the first reason, and marks every cost that is missing.
func explain() -> void:
	if "cash" in refusals and _price:
		_price.add_theme_color_override("font_color", Look.WARNING)
	for fact in content.get_children():
		if fact is Fact and fact.title.to_lower() in refusals:
			Look.color_button(fact, Look.WARNING)
	get_tree().call_group(Advisor.GROUP, "say", refusals[0])


## Turns it into a cell of the strip, which has a line on its left instead of a frame.
func as_cell(first := false) -> ActionRow:
	var frame: Frame = button.get_theme_stylebox("normal")
	var chosen := frame.fill == Look.me
	for state: String in ["normal", "hover", "disabled", "pressed"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Look.me if chosen else Color.TRANSPARENT
		if state == "pressed":
			box.bg_color = Look.me.darkened(0.2) if chosen else Look.track
		box.border_color = Look.line
		box.set_border_width(SIDE_LEFT, 0 if first else 2)
		button.add_theme_stylebox_override(state, box)
	for edge: String in ["left", "right", "top", "bottom"]:
		_padding.add_theme_constant_override("margin_" + edge, CELL_SIDE)
	return self


## Shows that what it offers has been taken.
func keep_lit() -> ActionRow:
	var frame := Frame.new(Look.me, Look.selected)
	button.add_theme_stylebox_override("disabled", frame)
	Look.color_button(about, Look.me)
	for label in content.get_children():
		if label is Label:
			label.add_theme_color_override("font_color", Look.text)
	return self


## Makes all of it one button. Only for a place that already shows what the facts explain.
func join() -> ActionRow:
	for fact in content.get_children():
		if fact is Fact:
			fact.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return self


func add_name() -> ActionRow:
	content.add_child(_name_label())
	return self


## A finger that moves is scrolling, not tapping.
func _on_refused_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT:
		return
	if event.pressed:
		_pressed_at = event.global_position
	elif _pressed_at.distance_to(event.global_position) <= GestureReader.TAP_SLOP:
		explain()


func _name_label() -> Label:
	var color := Look.quiet if button.disabled else Look.text
	return Look.name_label(title, color)

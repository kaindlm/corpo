class_name ActionRow
extends PanelContainer
## A framed row that does one thing when tapped. The facts on it stay separate, so tapping one
## explains it without doing anything.

const SIDE := 14

var title: String
var button := Button.new()
var content: BoxContainer


func _init(
	name_of_it: String, action: Callable, disabled := false, chosen := false, stacked := false
) -> void:
	title = name_of_it
	custom_minimum_size.y = Look.ROW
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
	button.pressed.connect(action)
	add_child(button)
	content = Look.column(0) if stacked else Look.row(6)
	var padding := MarginContainer.new()
	padding.mouse_filter = Control.MOUSE_FILTER_IGNORE
	padding.add_theme_constant_override("margin_right", SIDE)
	if stacked:
		padding.add_theme_constant_override("margin_left", SIDE)
		padding.add_theme_constant_override("margin_top", SIDE)
		padding.add_theme_constant_override("margin_bottom", SIDE)
	padding.add_child(content)
	add_child(padding)


## An icon that explains the row, its name, some facts and what it costs.
static func listed(
	about: Fact, action: Callable, facts: Array, figure: String, disabled := false
) -> ActionRow:
	var made := ActionRow.new(about.title, action, disabled)
	Look.color_button(about, Look.quiet if disabled else Look.me)
	made.content.add_child(about)
	made.content.add_child(made._name_label())
	for fact: Fact in facts:
		made.content.add_child(fact)
	if figure:
		var color := Look.quiet if disabled else Look.me
		var price := Look.label(figure, Look.BODY, color, Look.DISPLAY)
		price.custom_minimum_size.x = 92
		price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		made.content.add_child(price)
	return made


func add_name() -> ActionRow:
	content.add_child(_name_label())
	return self


func _name_label() -> Label:
	var color := Look.quiet if button.disabled else Look.text
	return Look.paragraph(title, Look.BODY, color, Look.DISPLAY)

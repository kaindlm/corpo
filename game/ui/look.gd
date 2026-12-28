class_name Look
extends RefCounted
## Colors, sizes and the shared theme. The screen is 720 units wide on a phone.

const TEXT := Color(0.95, 0.94, 0.98)
const QUIET := Color(0.71, 0.69, 0.8)
const ACCENT := Color(1.0, 0.88, 0.32)
const ON_ACCENT := Color(0.09, 0.06, 0.15)
const SURFACE := Color(0.075, 0.06, 0.13, 0.97)
const RAISED := Color(0.16, 0.135, 0.245)
const PRESSED := Color(0.24, 0.2, 0.36)
const GOOD := Color(0.45, 0.9, 0.65)
const WARNING := Color(1.0, 0.68, 0.25)
const DANGER := Color(1.0, 0.36, 0.36)

const SMALL := 22
const BODY := 26
const TITLE := 36
const TOUCH := 76
const GAP := 12
const MARGIN := 24

const REGULAR := preload("res://assets/fonts/barlow_semi_condensed_regular.ttf")
const BOLD := preload("res://assets/fonts/barlow_semi_condensed_semibold.ttf")


static func theme() -> Theme:
	var made := Theme.new()
	made.default_font = REGULAR
	made.default_font_size = BODY
	made.set_color("font_color", "Label", TEXT)
	made.set_font("font", "Button", BOLD)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		made.set_color(state, "Button", TEXT)
	made.set_color("font_focus_color", "Button", TEXT)
	made.set_color("font_hover_pressed_color", "Button", TEXT)
	made.set_color("font_disabled_color", "Button", Color(QUIET, 0.6))
	made.set_stylebox("normal", "Button", box(RAISED))
	made.set_stylebox("hover", "Button", box(RAISED))
	made.set_stylebox("pressed", "Button", box(PRESSED))
	made.set_stylebox("disabled", "Button", box(Color(RAISED, 0.45)))
	made.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	made.set_constant("separation", "VBoxContainer", GAP)
	made.set_constant("separation", "HBoxContainer", GAP)
	return made


static func box(color: Color, padding := 16, corner := 8) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(corner)
	style.content_margin_left = padding
	style.content_margin_right = padding
	style.content_margin_top = padding * 0.6
	style.content_margin_bottom = padding * 0.6
	return style


static func label(text: String, size := BODY, color := TEXT, bold := false) -> Label:
	var made := Label.new()
	made.text = text
	made.add_theme_font_size_override("font_size", size)
	made.add_theme_color_override("font_color", color)
	if bold:
		made.add_theme_font_override("font", BOLD)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made


static func paragraph(text: String, size := BODY, color := TEXT) -> Label:
	var made := label(text, size, color)
	made.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return made


static func button(text: String, action: Callable) -> Button:
	var made := Button.new()
	made.text = text
	made.custom_minimum_size.y = TOUCH
	# Lets a drag that starts on a button still scroll the list behind it.
	made.mouse_filter = Control.MOUSE_FILTER_PASS
	made.pressed.connect(action)
	return made


static func primary(made: Button) -> Button:
	made.add_theme_stylebox_override("normal", box(ACCENT))
	made.add_theme_stylebox_override("hover", box(ACCENT))
	made.add_theme_stylebox_override("pressed", box(ACCENT.darkened(0.2)))
	for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		made.add_theme_color_override(state, ON_ACCENT)
	made.add_theme_color_override("font_focus_color", ON_ACCENT)
	return made


## A button with a name on the left, a figure on the right and a line of detail below.
static func choice(title: String, figure: String, detail: String, action: Callable) -> Button:
	var made := button("", action)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.offset_left = 16
	column.offset_right = -16
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var name_label := label(title, BODY, TEXT, true)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top.add_child(name_label)
	if figure:
		top.add_child(label(figure, BODY, TEXT, true))
	column.add_child(top)
	if detail:
		column.add_child(paragraph(detail, SMALL, QUIET))
	made.add_child(column)
	# Buttons ignore their children's size, so follow it by hand once the text has wrapped.
	column.minimum_size_changed.connect(_fit.bind(made, column))
	_fit(made, column)
	return made


static func money(amount: int) -> String:
	if amount == 0:
		return "$0"
	return "-$%dM" % -amount if amount < 0 else "$%dM" % amount


static func anger_color(anger: int) -> Color:
	if anger >= Rules.STRIKE:
		return DANGER
	return WARNING if anger >= Rules.PROTEST else GOOD


static func _fit(made: Button, column: VBoxContainer) -> void:
	made.custom_minimum_size.y = maxf(TOUCH, column.get_combined_minimum_size().y + 20)

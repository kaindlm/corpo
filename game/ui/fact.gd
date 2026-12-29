class_name Fact
extends Button
## An icon, with a figure beside it if there is one, that explains itself. Tap it to open the
## explanation. With a mouse, pointing at it is enough.

const NOTES := "notes"

var title: String
var note: String


## "size" is the icon's size, and the figure follows it.
func _init(
	icon_name: String, figure: String, name_of_it: String, explanation: String, color := Look.text
) -> void:
	title = name_of_it
	note = explanation
	if icon_name:
		icon = Look.icon(icon_name)
	text = figure
	custom_minimum_size = Vector2(Look.TOUCH, Look.TOUCH)
	mouse_filter = Control.MOUSE_FILTER_PASS
	add_theme_font_override("font", Look.TEXT_BOLD)
	add_theme_constant_override("h_separation", 8)
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	resize(Look.ICON, Look.BODY)
	Look.color_button(self, color)
	pressed.connect(func() -> void: get_tree().call_group(NOTES, "open", self, true))
	mouse_entered.connect(_point)
	mouse_exited.connect(func() -> void: get_tree().call_group(NOTES, "leave"))


## Makes a fact from one of the lists in an alert. See Alerts.
static func from_list(parts: Array, color := Look.text) -> Fact:
	return Fact.new(parts[0], parts[1], parts[2], parts[3], color)


func resize(icon_size: int, text_size: int, font: Font = Look.TEXT_BOLD) -> Fact:
	add_theme_constant_override("icon_max_width", icon_size)
	add_theme_font_size_override("font_size", text_size)
	add_theme_font_override("font", font)
	# A button only centers its icon and its text apart, so the margins center them together.
	var width := float(icon_size)
	if text:
		width += (8 if icon else 0) + font.get_string_size(text, 0, -1, text_size).x
	var side := maxf(6, (Look.TOUCH - width) / 2)
	var margins := StyleBoxEmpty.new()
	margins.content_margin_left = side
	margins.content_margin_right = side
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, margins)
	return self


## Puts the icon at the left edge instead of the middle.
func flush() -> Fact:
	get_theme_stylebox("normal").content_margin_left = 6
	return self


func _point() -> void:
	if not DisplayServer.is_touchscreen_available():
		get_tree().call_group(NOTES, "open", self, false)

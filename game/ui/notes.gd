class_name Notes
extends Control
## Shows the explanation of the fact that was tapped, over a dimmed screen. A tap anywhere closes
## it.

const WIDTH := 480.0
const SPACE := 8.0
const PADDING := 20

var _box := PanelContainer.new()
var _title := Look.label("", Look.BODY, Look.text, Look.DISPLAY)
var _text := Look.paragraph("", Look.BODY)
var _shade := ColorRect.new()
var _fact: Fact
var _pressed := false


func _init() -> void:
	add_to_group(Fact.NOTES)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.color = Color(0.016, 0.02, 0.027, 0.5)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.gui_input.connect(_on_shade_input)
	add_child(_shade)
	# The box is sized from the text itself, because a wrapped label only knows its height later.
	_text.clip_text = true
	var column := Look.column(4)
	column.add_child(_title)
	column.add_child(_text)
	_box.add_child(column)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.custom_minimum_size.x = WIDTH
	add_child(_box)
	hide()


func open(fact: Fact, pinned: bool) -> void:
	if visible and _shade.visible and not pinned:
		return
	_fact = fact
	_pressed = false
	_title.text = fact.title
	_title.add_theme_color_override("font_color", Look.me)
	_text.text = fact.note
	_text.add_theme_color_override("font_color", Look.text)
	_box.add_theme_stylebox_override("panel", Frame.new(Look.me, Color("0b0e12"), PADDING))
	var width := WIDTH - PADDING * 2
	var lines := Look.TEXT_FONT.get_multiline_string_size(fact.note, 0, width, Look.BODY)
	_text.custom_minimum_size = Vector2(width, lines.y + 4)
	_shade.visible = pinned
	show()
	_place.call_deferred()


## Closes an explanation that was only pointed at.
func leave() -> void:
	if not _shade.visible:
		hide()


func close() -> void:
	hide()


func is_open() -> bool:
	return visible


func _process(_delta: float) -> void:
	# The panel behind may have been filled again, which removes the fact.
	if visible and not (is_instance_valid(_fact) and _fact.is_visible_in_tree()):
		hide()


func _on_shade_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton or event is InputEventScreenTouch):
		return
	_shade.accept_event()
	# Closing on the way up keeps the rest of the tap from reaching what is underneath.
	if event.pressed:
		_pressed = true
	elif _pressed:
		close.call_deferred()


## Below the fact, or above it in the lower half of the screen.
func _place() -> void:
	if not visible or not is_instance_valid(_fact):
		return
	_box.reset_size()
	var about := _fact.get_global_rect()
	var origin := get_global_rect().position
	var x := about.get_center().x - origin.x - WIDTH / 2
	var y := about.end.y - origin.y + SPACE
	if about.get_center().y - origin.y > size.y / 2:
		y = about.position.y - origin.y - _box.size.y - SPACE
	_box.position = Vector2(clampf(x, Look.EDGE, size.x - WIDTH - Look.EDGE), y)

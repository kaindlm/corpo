class_name Notes
extends Control
## Shows the explanation of what was tapped, over a dimmed screen. A move on the strip also gets its
## button here. A tap anywhere else closes it.

const WIDTH := 480.0
const SPACE := 8.0
const PADDING := 20
const OFFER_WIDTH := 700.0

## Offers stay left of this, because the advisor may answer to the right of it.
var right_edge := INF

var _box := PanelContainer.new()
var _title := Look.label("", Look.BODY, Look.text, Look.DISPLAY)
var _text := Look.paragraph("", Look.BODY)
var _column := Look.column(4)
var _shade := ColorRect.new()
var _row: ActionRow
var _about: Control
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
	_column.add_child(_title)
	_column.add_child(_text)
	_box.add_child(_column)
	_box.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_box)
	hide()


func open(fact: Fact, pinned: bool) -> void:
	if visible and _shade.visible and not pinned:
		return
	_show(fact, fact.title, fact.note, WIDTH, pinned)


## Explains a move on the strip. "row" is the button that makes it.
func offer(cell: ActionRow, row: ActionRow) -> void:
	_show(cell, row.title, row.about.note, OFFER_WIDTH, true)
	_row = row.join()
	_column.add_child(row)


func _show(about: Control, title: String, words: String, box_width: float, pinned: bool) -> void:
	if _row:
		_row.queue_free()
		_row = null
	_about = about
	_pressed = false
	_title.text = title
	_title.add_theme_color_override("font_color", Look.me)
	_text.text = words
	_text.add_theme_color_override("font_color", Look.text)
	_box.add_theme_stylebox_override("panel", Frame.new(Look.me, Color("0b0e12"), PADDING))
	_box.custom_minimum_size.x = box_width
	var width := box_width - PADDING * 2
	var lines := Look.TEXT_FONT.get_multiline_string_size(words, 0, width, Look.BODY)
	# A label leaves a little more room between lines than the font asks for.
	_text.custom_minimum_size = Vector2(width, lines.y * 1.1 + 4)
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
	if visible and not (is_instance_valid(_about) and _about.is_visible_in_tree()):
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
	if not visible or not is_instance_valid(_about):
		return
	_box.reset_size()
	var about := _about.get_global_rect()
	var origin := get_global_rect().position
	var x := about.get_center().x - origin.x - _box.size.x / 2
	var y := about.end.y - origin.y + SPACE
	if about.get_center().y - origin.y > size.y / 2:
		y = about.position.y - origin.y - _box.size.y - SPACE
	var right := size.x - Look.EDGE
	if _row:
		right = minf(right, right_edge)
	_box.position = Vector2(clampf(x, Look.EDGE, right - _box.size.x), y)

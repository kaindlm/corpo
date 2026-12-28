class_name Sheet
extends VBoxContainer
## The panel beside the column of buttons: a title bar with a framed body below it. Each kind of
## sheet fills it in. The city stays visible to the right.

signal closed

const NARROW := 660.0
const WIDE := 1040.0
const PADDING := 18
const ROW_GAP := 8
const COLUMN_GAP := 26

## The most room it can take. Whatever doesn't fit scrolls.
var tallest := 500.0
var is_wide := false
## Small screens keep one column, which scrolls.
var has_room_for_two := true

var _bar := PanelContainer.new()
var _bar_row := Look.row(0)
var _body := PanelContainer.new()
var _scroll := ScrollContainer.new()
var _content := Look.column(ROW_GAP)
## Where add puts things: the whole body, or one of two columns.
var _target: BoxContainer = _content


func _init() -> void:
	# Taps between the title and the body must not reach the map.
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_constant_override("separation", 8)
	_bar.add_child(_bar_row)
	add_child(_bar)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_content)
	_body.add_child(_scroll)
	add_child(_body)
	_content.minimum_size_changed.connect(_fit)


func clear(keep_scroll := false) -> void:
	for box: Control in [_bar_row, _content]:
		for child in box.get_children():
			box.remove_child(child)
			child.queue_free()
	_target = _content
	is_wide = false
	if not keep_scroll:
		_scroll.scroll_vertical = 0


func add(control: Control) -> Control:
	_target.add_child(control)
	return control


## Makes the sheet wide and starts the first of two columns, if there is room for them.
func split() -> void:
	if not has_room_for_two:
		return
	is_wide = true
	var both := Look.row(COLUMN_GAP)
	_content.add_child(both)
	for i in 2:
		var column := Look.column(ROW_GAP)
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		both.add_child(column)
	_target = both.get_child(0)


## Goes on in the second column, or below if there is only one.
func next_column() -> void:
	if _target != _content:
		_target = _target.get_parent().get_child(1)


func fit(width: float, height: float) -> void:
	tallest = height
	custom_minimum_size.x = width
	_fit()


## The title bar. "color" is the color of the corp that the sheet is about.
func heading(text: String, facts: Array = [], can_close := true, color := Look.me) -> void:
	var bar := Frame.new(color, Look.tint(color, 0.24))
	bar.cut_top = true
	bar.cut = 26
	bar.content_margin_left = PADDING + 4
	bar.content_margin_right = 8 if can_close or facts else PADDING
	_bar.add_theme_stylebox_override("panel", bar)
	var body := Frame.new(Look.tint(color, 0.6), Look.panel, PADDING)
	body.cut = 28
	_body.add_theme_stylebox_override("panel", body)
	var ink := Color.WHITE.lerp(color, 0.75)
	var title := Look.paragraph(text.to_upper(), Look.TITLE, ink, Look.DISPLAY_BOLD)
	title.custom_minimum_size.y = Look.TOUCH
	title.add_theme_constant_override("line_spacing", -4)
	_bar_row.add_child(title)
	for fact: Fact in facts:
		_bar_row.add_child(fact)
	if can_close:
		_bar_row.add_child(_close_button())


func text(words: String) -> void:
	if words:
		add(Look.paragraph(words, 34))


func facts(all: Array) -> void:
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 0)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for fact: Fact in all:
		row.add_child(fact)
	add(row)


func _close_button() -> Button:
	var made := Button.new()
	made.icon = Look.icon("close")
	made.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	made.add_theme_constant_override("icon_max_width", 32)
	made.custom_minimum_size = Vector2(Look.TOUCH, Look.TOUCH)
	Look.color_button(made, Look.text)
	made.pressed.connect(func() -> void: closed.emit())
	return made


func _fit() -> void:
	var room := tallest - _bar.get_combined_minimum_size().y - 8 - PADDING * 2
	_scroll.custom_minimum_size.y = minf(_content.get_combined_minimum_size().y, room)
	reset_size.call_deferred()

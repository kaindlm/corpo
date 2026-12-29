class_name Sheet
extends PanelContainer
## A menu that takes the whole screen: a title with a close button, and rows in two columns below
## it. Each kind of sheet fills it in.

signal closed

const ROW_GAP := 8
const COLUMN_GAP := 32

var _bar_row := Look.row(0)
var _scroll := ScrollContainer.new()
var _content := Look.column(ROW_GAP)
## Where add puts things: the whole body, or one of two columns.
var _target: BoxContainer = _content


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var both := Look.column(ROW_GAP)
	_bar_row.custom_minimum_size.y = Look.TOUCH
	both.add_child(_bar_row)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_content)
	both.add_child(_scroll)
	add_child(both)
	hide()


func clear(keep_scroll := false) -> void:
	for box: Control in [_bar_row, _content]:
		for child in box.get_children():
			box.remove_child(child)
			child.queue_free()
	_target = _content
	if not keep_scroll:
		_scroll.scroll_vertical = 0


func add(control: Control) -> Control:
	_target.add_child(control)
	return control


## Starts the first of two columns.
func split() -> void:
	var both := Look.row(COLUMN_GAP)
	_content.add_child(both)
	for i in 2:
		var column := Look.column(ROW_GAP)
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		both.add_child(column)
	_target = both.get_child(0)


## Goes on in the second column.
func next_column() -> void:
	_target = _target.get_parent().get_child(1)


## Keeps clear of the camera hole and rounded corners.
func fit_screen(safe: Rect2, screen: Vector2) -> void:
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(Look.tint(Look.me, 0.03), 0.95)
	plate.content_margin_left = safe.position.x + Look.EDGE
	plate.content_margin_right = screen.x - safe.end.x + Look.EDGE
	plate.content_margin_top = safe.position.y + 8
	plate.content_margin_bottom = screen.y - safe.end.y + 12
	add_theme_stylebox_override("panel", plate)


## The title. "color" is the color of the corp that the sheet is about.
func heading(text: String, facts: Array = [], color := Look.text) -> void:
	_bar_row.add_child(Look.paragraph(text, Look.HEADING, color, Look.DISPLAY_BOLD))
	for fact: Fact in facts:
		_bar_row.add_child(fact)
	_bar_row.add_child(_close_button())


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
	made.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	made.add_theme_constant_override("icon_max_width", 40)
	made.custom_minimum_size = Vector2(Look.TOUCH, Look.TOUCH)
	Look.color_button(made, Look.text)
	made.pressed.connect(func() -> void: closed.emit())
	return made

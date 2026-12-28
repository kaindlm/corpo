class_name Sheet
extends VBoxContainer
## The panel that rises from the bottom of the screen: a title bar with a framed body below it.
## Each kind of sheet fills it in.

signal closed

## The city stays visible above the sheet.
const TALLEST := 0.68
const WIDEST := 760.0
const PADDING := 22

var _bar := PanelContainer.new()
var _bar_row := Look.row(0)
var _body := PanelContainer.new()
var _scroll := ScrollContainer.new()
var _content := Look.column()


func _init() -> void:
	add_theme_constant_override("separation", 8)
	_bar.add_child(_bar_row)
	add_child(_bar)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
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
	if not keep_scroll:
		_scroll.scroll_vertical = 0


func add(control: Control) -> Control:
	_content.add_child(control)
	return control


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
	row.add_theme_constant_override("h_separation", 20)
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
	var room := 700.0
	if is_inside_tree():
		room = get_viewport_rect().size.y * TALLEST - Look.TOUCH - PADDING * 2
	_scroll.custom_minimum_size.y = minf(_content.get_combined_minimum_size().y, room)
	reset_size.call_deferred()

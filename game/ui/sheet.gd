class_name Sheet
extends PanelContainer
## The panel that rises from the bottom of the screen. Each kind of sheet fills it in.

signal closed

## The city stays visible above the sheet.
const TALLEST := 0.56
const WIDEST := 760.0

var _scroll := ScrollContainer.new()
var _content := VBoxContainer.new()


func _init() -> void:
	var style := Look.box(Look.SURFACE, Look.MARGIN, 0)
	style.corner_radius_top_left = 16
	style.corner_radius_top_right = 16
	style.content_margin_top = 18
	style.content_margin_bottom = 18
	add_theme_stylebox_override("panel", style)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_content)
	add_child(_scroll)
	_content.minimum_size_changed.connect(_fit)


func clear(keep_scroll := false) -> void:
	for child in _content.get_children():
		_content.remove_child(child)
		child.queue_free()
	if not keep_scroll:
		_scroll.scroll_vertical = 0


func add(control: Control) -> Control:
	_content.add_child(control)
	return control


func heading(text: String, can_close := true) -> void:
	var row := HBoxContainer.new()
	var title := Look.paragraph(text, Look.TITLE)
	title.add_theme_font_override("font", Look.BOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	if can_close:
		var close := Look.button("Close", func() -> void: closed.emit())
		close.custom_minimum_size = Vector2(120, 64)
		close.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(close)
	add(row)


func text(words: String, color := Look.TEXT, size_of_text := Look.BODY) -> void:
	add(Look.paragraph(words, size_of_text, color))


## A name on the left and any number of figures on the right, lined up in columns.
func table(rows: Array) -> void:
	var grid := GridContainer.new()
	grid.columns = rows[0].size()
	grid.add_theme_constant_override("h_separation", 28)
	for row: Array in rows:
		for i in row.size():
			var cell := Look.label(str(row[i]), Look.BODY, Look.QUIET if i == 0 else Look.TEXT)
			if i == 0:
				cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			else:
				cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			grid.add_child(cell)
	add(grid)


func _fit() -> void:
	var room := get_viewport_rect().size.y * TALLEST if is_inside_tree() else 700.0
	_scroll.custom_minimum_size.y = minf(_content.get_combined_minimum_size().y, room)
	reset_size.call_deferred()

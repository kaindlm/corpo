class_name TreeView
extends Control
## A tree that grows from left to right, for anything that is unlocked step by step. It only draws
## what it is given: show_nodes takes the nodes, and "chosen" says which one was tapped.
##
## A node is a Dictionary with:
## "id", "name", "icon", "state", and "column" and "row", counted from 0. Rows can be halves.
## "from", the ids of the nodes that lead to it, if any.
## "figure" and "mark", a few characters and an icon at its right end, if any.
## "share", how far a RUNNING node is, from 0 to 1.

signal chosen(id: String)

## CLOSED is for what can never be unlocked any more.
enum State { LOCKED, OPEN, RUNNING, OWNED, CLOSED }

const NODE_HEIGHT := 94.0
const ROW_GAP := 10.0
const LINK := 44.0
const HEADER := 66.0
const NODE_ICON := 42
const MARK := 30
const CLOSED_FADE := 0.45
const BAR := 6.0

var selected := ""
## Room for at least this many columns and rows, so that trees of different sizes sit alike.
var least := Vector2i.ONE

var _nodes := {}
var _buttons := {}
var _headers: Array[Control] = []
var _columns := 1


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	resized.connect(_place)


## "headers" has a title and a line under it for each column, or is empty.
func show_nodes(nodes: Array, selected_id := "", headers: Array = []) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_nodes.clear()
	_buttons.clear()
	_headers.clear()
	_columns = maxi(least.x, headers.size())
	var rows := float(least.y)
	for node: Dictionary in nodes:
		_nodes[node.id] = node
		_columns = maxi(_columns, node.column + 1)
		rows = maxf(rows, node.row + 1)
	selected = selected_id
	for header: Array in headers:
		_headers.append(_header(header))
		add_child(_headers[-1])
	for id: String in _nodes:
		_build(id)
	custom_minimum_size.y = _top() + rows * (NODE_HEIGHT + ROW_GAP) - ROW_GAP
	_place()


func select(id: String) -> void:
	var before := selected
	selected = id
	for changed: String in [before, id]:
		if _buttons.has(changed):
			_build(changed)
	_place()


func button(id: String) -> Button:
	return _buttons.get(id)


func _draw() -> void:
	# Lit links come last, because links from one node share a part of their way.
	for lit: bool in [false, true]:
		for id: String in _nodes:
			for source: String in _nodes[id].get("from", []):
				if _is_lit(source, id) == lit:
					_link(source, id, Look.me if lit else Look.track)


func _is_lit(source: String, id: String) -> bool:
	return (
		_nodes[source].state == State.OWNED and _nodes[id].state not in [State.LOCKED, State.CLOSED]
	)


func _link(source: String, id: String, color: Color) -> void:
	var start := _area(source)
	var end := _area(id)
	var from := Vector2(start.end.x, start.get_center().y)
	var to := Vector2(end.position.x, end.get_center().y)
	var middle := (from.x + to.x) / 2
	var points := [from, Vector2(middle, from.y), Vector2(middle, to.y), to]
	draw_polyline(PackedVector2Array(points), color, 3.0)


func _top() -> float:
	return HEADER if _headers else 0.0


func _area(id: String) -> Rect2:
	var step := (size.x + LINK) / _columns
	var node: Dictionary = _nodes[id]
	var y: float = _top() + node.row * (NODE_HEIGHT + ROW_GAP)
	return Rect2(node.column * step, y, step - LINK, NODE_HEIGHT)


func _place() -> void:
	var step := (size.x + LINK) / _columns
	for column in _headers.size():
		_headers[column].position = Vector2(column * step, 0)
		_headers[column].size = Vector2(step - LINK, HEADER)
	for id: String in _buttons:
		var area := _area(id)
		_buttons[id].position = area.position
		_buttons[id].size = area.size
	queue_redraw()


func _header(words: Array) -> Control:
	var made := Look.column(-4)
	made.add_child(Look.label(words[0], Look.SMALL, Look.quiet, Look.DISPLAY))
	var under := Look.label(words[1], Look.SMALL, Look.text)
	under.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	made.add_child(under)
	return made


func _build(id: String) -> void:
	if _buttons.has(id):
		remove_child(_buttons[id])
		_buttons[id].queue_free()
	var node: Dictionary = _nodes[id]
	var state: State = node.state
	var is_dim := state in [State.LOCKED, State.CLOSED]
	var made := Button.new()
	made.mouse_filter = Control.MOUSE_FILTER_PASS
	made.add_child(_content(node, Look.quiet if is_dim else Look.text))
	var frame := Frame.new(Look.track if is_dim else Look.me, Look.BASE)
	if state == State.OWNED:
		frame.fill = Look.selected
	elif not is_dim:
		frame.fill = Look.fill
	if id == selected:
		frame.line = Look.text
		frame.fill = Look.track
		frame.mark = Look.me
	var held := frame.copy()
	held.fill = Look.track
	for look: String in ["normal", "hover", "disabled"]:
		made.add_theme_stylebox_override(look, frame)
	made.add_theme_stylebox_override("pressed", held)
	if state == State.CLOSED and id != selected:
		made.modulate.a = CLOSED_FADE
	if state == State.RUNNING:
		made.add_child(_bar(node.get("share", 0.0)))
	# Waits until the tap is over, because choosing builds the button again.
	made.pressed.connect(func() -> void: chosen.emit(id), CONNECT_DEFERRED)
	_buttons[id] = made
	add_child(made)


func _content(node: Dictionary, ink: Color) -> Control:
	var content := Look.row(10)
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.offset_left = 14
	content.offset_right = -14
	content.add_child(Look.picture(node.icon, ink, NODE_ICON))
	var title := Look.paragraph(node.name, Look.SMALL, ink, Look.DISPLAY)
	title.add_theme_constant_override("line_spacing", -4)
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	content.add_child(title)
	if node.get("figure"):
		content.add_child(Look.label(node.figure, Look.SMALL, ink, Look.TEXT_BOLD))
	if node.get("mark"):
		var color := Look.me if node.state == State.OWNED else ink
		content.add_child(Look.picture(node.mark, color, MARK))
	return content


## How far a running node is, along its bottom edge.
func _bar(share: float) -> Control:
	var bar := ColorRect.new()
	bar.color = Look.me
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.anchor_top = 1
	bar.anchor_bottom = 1
	bar.anchor_right = clampf(share, 0, 1) * 0.93
	bar.offset_top = -BAR - 1
	bar.offset_bottom = -1
	return bar

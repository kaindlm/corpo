class_name RecapPanel
extends PanelContainer
## What happened last quarter, along the left of the map. Each line goes to what it is about. What
## every district earned shows on the map itself.

signal line_pressed(goto: Variant)

const WIDTH := 620.0
const ROW := 66
const LINE_ICON := 38
const NAME_SHARE := 0.8

var _lines := Look.column(0)
var _totals := Look.row(0)
var _scroll := ScrollContainer.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var both := Look.column(0)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_lines)
	both.add_child(_scroll)
	both.add_child(_rule())
	both.add_child(_totals)
	add_child(both)
	hide()


func fill(state: GameState, recap: Dictionary) -> void:
	add_theme_stylebox_override("panel", Frame.new(Look.line, Color(Look.fill, 0.94), 2))
	for box: Control in [_lines, _totals]:
		for child in box.get_children():
			box.remove_child(child)
			child.queue_free()
	_scroll.scroll_vertical = 0
	var all: Array = recap.recap + Works.under_way(state, state.player())
	var part := -1
	for line: Dictionary in all:
		if part >= 0 and line.part != part:
			_lines.add_child(_rule())
		part = line.part
		_lines.add_child(_row(line))
	_fill_totals(state, recap)


func fit(free: Rect2, top: float) -> void:
	position = Vector2(free.position.x, top)
	size = Vector2(WIDTH, free.end.y - top)


func _row(line: Dictionary) -> Button:
	var made := Button.new()
	made.custom_minimum_size.y = ROW
	made.mouse_filter = Control.MOUSE_FILTER_PASS
	var held := StyleBoxFlat.new()
	held.bg_color = Look.track
	made.add_theme_stylebox_override("pressed", held)
	var inside := Look.row(12)
	inside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inside.offset_left = Look.GAP
	inside.offset_right = -Look.GAP
	var ink := Look.text
	if line.part == Recap.RIVAL:
		ink = Look.them
	elif line.part == Recap.WORK:
		ink = Look.quiet
	inside.add_child(Look.picture(line.icon, ink, LINE_ICON))
	var title := Look.name_label(line.name, ink)
	title.size_flags_stretch_ratio = NAME_SHARE
	inside.add_child(title)
	var color: Color = {"good": Look.GOOD, "bad": Look.WARNING}.get(line.tone, Look.text)
	var result := Look.name_label(line.result, color)
	result.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	inside.add_child(result)
	made.add_child(inside)
	if line.has("goto"):
		made.pressed.connect(func() -> void: line_pressed.emit(line.goto))
	return made


## Both corps' income, and what else came in.
func _fill_totals(state: GameState, recap: Dictionary) -> void:
	var mine: Dictionary = recap.earned.districts
	var total: int = mine.values().reduce(func(a: int, b: int) -> int: return a + b, 0)
	var ours := "What your districts earned last quarter."
	var theirs := "What %s earned last quarter." % state.rival().title()
	for fact: Fact in [
		Fact.new("coin", Look.money(total), "Your income", ours, Look.me),
		Fact.new("", Look.money(recap.earned.rival), "Their income", theirs, Look.them)
	]:
		_totals.add_child(fact)
	_totals.add_child(Look.space())
	for parts: Array in recap.facts:
		_totals.add_child(Fact.from_list(parts))


func _rule() -> ColorRect:
	var made := ColorRect.new()
	made.color = Look.track
	made.custom_minimum_size.y = 2
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made

class_name TreeNote
extends PanelContainer
## The panel under a tree, about the node that is selected: what it does, and the move to get it.

const HEIGHT := 184.0

var _row := Look.row(28)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.y = HEIGHT
	add_theme_stylebox_override("panel", Frame.new(Look.line, Look.panel, 16))
	add_child(_row)


## "moves" are rows, and each is one button.
## "facts" are icons beside the name that explain themselves.
func show_node(title: String, words: String, moves: Array = [], facts: Array = []) -> void:
	for child in _row.get_children():
		_row.remove_child(child)
		child.queue_free()
	var left := Look.column(0)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.15
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_child(Look.label(title, Look.TITLE, Look.me, Look.DISPLAY_BOLD))
	left.add_child(Look.paragraph(words, Look.BODY))
	_row.add_child(left)
	if facts:
		var middle := Look.row(0)
		for fact: Fact in facts:
			middle.add_child(fact)
		_row.add_child(middle)
	if moves:
		var right := Look.column(8)
		right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		right.alignment = BoxContainer.ALIGNMENT_CENTER
		for move: ActionRow in moves:
			right.add_child(move.join())
		_row.add_child(right)

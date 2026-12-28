class_name CellBar
extends Control
## A bar made of small cells.

const GAP_SHARE := 0.3

var cells: int
## Each part is [from, to, color], with from and to between 0 and 1.
var parts: Array = []


func _init(cell_count: int, height := 14.0) -> void:
	cells = cell_count
	custom_minimum_size.y = height
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_parts(new_parts: Array) -> CellBar:
	parts = new_parts
	queue_redraw()
	return self


## Shows anger now and next quarter. Growth is the part that stands out.
func show_anger(now: int, next: int) -> CellBar:
	var low := minf(now, next) / Rules.REVOLT
	var high := maxf(now, next) / Rules.REVOLT
	var growth := Look.anger_color(next) if next >= Rules.PROTEST else Look.quiet.darkened(0.45)
	return show_parts([[0.0, low, Look.anger_color(now)], [low, high, growth]])


func _draw() -> void:
	var step := size.x / cells
	for i in cells:
		var middle := (i + 0.5) / cells
		var color := Look.track
		for part: Array in parts:
			if middle >= part[0] and middle < part[1]:
				color = part[2]
		draw_rect(Rect2(i * step, 0, step * (1 - GAP_SHARE), size.y), color)

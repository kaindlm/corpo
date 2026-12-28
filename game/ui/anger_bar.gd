class_name AngerBar
extends Control
## A bar from 0 to 100 with marks where protests and strikes begin.

var _anger := 0


func _init(height := 14.0) -> void:
	custom_minimum_size.y = height
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_anger(anger: int) -> void:
	_anger = anger
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Look.PRESSED)
	var width := size.x * _anger / float(Rules.REVOLT)
	draw_rect(Rect2(0, 0, width, size.y), Look.anger_color(_anger))
	for mark: int in [Rules.PROTEST, Rules.STRIKE]:
		draw_rect(Rect2(size.x * mark / Rules.REVOLT - 1, 0, 2, size.y), Look.ON_ACCENT)

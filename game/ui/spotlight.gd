class_name Spotlight
extends Control
## Draws a white outline around what the advisor is talking about.

const LINE := 5
const ROOM := 6.0
const CORNER := 10

## Returns an Array[Rect2]. The map moves, so it is asked in every frame.
var find_targets := Callable()
var targets: Array[Rect2] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(_delta: float) -> void:
	var found: Array[Rect2] = find_targets.call()
	if found != targets:
		targets = found
		queue_redraw()


func _draw() -> void:
	for target in targets:
		var frame := StyleBoxFlat.new()
		frame.draw_center = false
		frame.border_color = Color.WHITE
		frame.set_border_width_all(LINE)
		var is_round := absf(target.size.x - target.size.y) < 4
		frame.set_corner_radius_all(roundi(target.size.x / 2 + ROOM) if is_round else CORNER)
		draw_style_box(frame, target.grow(ROOM))

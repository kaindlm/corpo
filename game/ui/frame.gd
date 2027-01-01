class_name Frame
extends StyleBox
## A thin outline with one corner cut off.

var line: Color
var fill: Color
var cut := 18.0
## Cuts the top right corner instead of the bottom right one.
var cut_top := false
## Fills the top left corner. Transparent leaves it out.
var mark := Color.TRANSPARENT


func _init(line_color := Color.WHITE, fill_color := Color.TRANSPARENT, padding := 0) -> void:
	line = line_color
	fill = fill_color
	set_content_margin_all(padding)


func copy() -> Frame:
	var made := Frame.new(line, fill)
	made.cut = cut
	made.cut_top = cut_top
	made.mark = mark
	for side in 4:
		made.set_content_margin(side, get_content_margin(side))
	return made


func _draw(item: RID, area: Rect2) -> void:
	var box := area.grow(-1)
	# Before its first layout a box has no room for the corner.
	if box.size.x <= cut or box.size.y <= cut:
		return
	var from := box.position
	var to := box.end
	var points := PackedVector2Array([from])
	if cut_top:
		points.append_array([Vector2(to.x - cut, from.y), Vector2(to.x, from.y + cut), to])
	else:
		points.append_array(
			[Vector2(to.x, from.y), Vector2(to.x, to.y - cut), Vector2(to.x - cut, to.y)]
		)
	points.append(Vector2(from.x, to.y))
	RenderingServer.canvas_item_add_polygon(item, points, PackedColorArray([fill]))
	if mark.a > 0:
		var corner := PackedVector2Array([from, from + Vector2(18, 0), from + Vector2(0, 18)])
		RenderingServer.canvas_item_add_polygon(item, corner, PackedColorArray([mark]))
	points.append(from)
	RenderingServer.canvas_item_add_polyline(item, points, PackedColorArray([line]), 2.0, true)

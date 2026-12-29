class_name Disc
extends StyleBox
## A round, dark plate in the middle of a button that lies on the map.

const RADIUS := 34.0

var fill: Color


func _init(color: Color) -> void:
	fill = color


func _draw(item: RID, area: Rect2) -> void:
	RenderingServer.canvas_item_add_circle(item, area.get_center(), RADIUS, fill, true)

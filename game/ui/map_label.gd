class_name MapLabel
extends Control
## One district on the map: a ring in its owner's color around the icon of its industry. A dashed
## ring means it is for sale. A flame appears once people protest, and a bigger one once they
## strike.

const RING := 30.0
## From the middle of a marker to its edge, with some space.
const ROOM := 38.0
const RING_FOR_SALE := 27.0
const DASHES := 12
const ICON := 40.0
const BADGE := 19.0
const FLAME := 29.0
const PLATE := Color(Look.BASE, 0.82)
const RESULT_HEIGHT := 44.0
const WORK_HEIGHT := 36.0

var _color := Look.NOBODY
var _anger := 0
var _for_sale := true
var _selected := false
var _icon: Texture2D
## Money and anger that the last quarter brought, or nothing.
## Quarters until work here is done, or 0.
var _building := 0
var _result: Array[String] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_district(district: District) -> void:
	_color = Look.owner_color(district.owner)
	_anger = district.anger
	_for_sale = district.owner == District.NOBODY
	_building = district.building
	_icon = Look.icon("lot" if district.is_vacant() else district.industry)
	queue_redraw()


func set_selected(selected: bool) -> void:
	_selected = selected
	queue_redraw()


func show_result(earned: int, anger_change: int) -> void:
	_result = [Look.money_change(earned), Look.change(anger_change)]
	queue_redraw()


func hide_result() -> void:
	_result = []
	queue_redraw()


## Whether the flame shows.
func is_loud() -> bool:
	return not _for_sale and _anger >= Rules.PROTEST


## Fades out toward the figures at the top of the screen, which end at "top".
func place_at(point: Vector2, top: float) -> void:
	position = point.round()
	modulate.a = clampf((point.y - top + RING) / RING, 0, 1)


func _draw() -> void:
	if _result:
		_draw_result()
	var radius := RING_FOR_SALE if _for_sale else RING
	draw_circle(Vector2.ZERO, radius + 4, PLATE)
	if _selected:
		draw_circle(Vector2.ZERO, radius, _color)
	elif _for_sale:
		for i in DASHES:
			var from := TAU * i / DASHES
			draw_arc(Vector2.ZERO, radius, from, from + TAU / DASHES * 0.6, 6, _color, 2.5, true)
	else:
		draw_arc(Vector2.ZERO, radius, 0, TAU, 48, _color, 3, true)
	var ink := Look.ON_ACCENT if _selected else _color
	var side := Vector2.ONE * (ICON if not _for_sale else ICON - 4)
	draw_texture_rect(_icon, Rect2(-side / 2, side), false, ink)
	if _building:
		_draw_work()
	if is_loud():
		var flame := Vector2.ONE * FLAME
		var middle := Vector2(RING, -RING) * 0.9
		var heat := Icons.anger_tint(_anger)
		draw_circle(middle, BADGE, Look.BASE)
		draw_arc(middle, BADGE, 0, TAU, 32, heat, 2, true)
		var place := Rect2(middle - flame / 2, flame)
		draw_texture_rect(Look.icon(Icons.anger(_anger)), place, false, heat)


## Below the ring: work under way and the quarters it still takes.
func _draw_work() -> void:
	var words := str(_building)
	var width := Look.TEXT_BOLD.get_string_size(words, 0, -1, Look.BODY).x
	var box := Rect2(-(width + 46) / 2, RING + 4, width + 46, WORK_HEIGHT)
	draw_rect(box, PLATE)
	draw_rect(box, _color, false, 2)
	var side := Vector2.ONE * 26
	var place := Rect2(box.position + Vector2(7, 5), side)
	draw_texture_rect(Look.icon("build"), place, false, _color)
	var at := box.position + Vector2(38, 27)
	draw_string(Look.TEXT_BOLD, at, words, 0, -1, Look.BODY, Look.text)


## To the right of the ring.
func _draw_result() -> void:
	var font := Look.TEXT_BOLD
	var money := font.get_string_size(_result[0], 0, -1, Look.BODY).x
	var change := font.get_string_size(_result[1], 0, -1, Look.BODY).x
	var x := RING + 26
	var top := -RESULT_HEIGHT / 2 + 6
	draw_rect(Rect2(RING, top, money + change + 86, RESULT_HEIGHT), PLATE)
	draw_string(font, Vector2(x, top + 32), _result[0], 0, -1, Look.BODY, Look.me)
	x += money + 14
	var place := Rect2(x - 2, top + 7, 30, 30)
	draw_texture_rect(Look.icon(Icons.anger(_anger)), place, false, Icons.anger_tint(_anger))
	draw_string(font, Vector2(x + 32, top + 32), _result[1], 0, -1, Look.BODY, Look.text)

class_name MapLabel
extends Control
## One district on the map: a ring that fills as anger rises, around the icon of its industry,
## with its name and money beside it. A dashed ring means it is for sale.

const RING := 28.0
const RING_WIDTH := 7.0
const DASHES := 14
const HIGH := 62.0
const TAG := 20.0

var _name := ""
var _figure := ""
var _color := Look.NOBODY
var _anger := 0
var _for_sale := true
var _icon: Texture2D


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_district(state: GameState, district: District) -> void:
	_name = district.title()
	_color = Look.owner_color(district.owner)
	_anger = district.anger
	_for_sale = district.owner == District.NOBODY
	_icon = Look.icon("lot" if district.is_vacant() else district.industry)
	if _for_sale:
		_figure = Look.money(Economy.price(state, state.player(), district))
	else:
		_figure = Look.money(Economy.income(state, district))
	var name_width := Look.DISPLAY.get_string_size(_name, 0, -1, Look.SMALL).x
	size = Vector2(RING * 2 + 24 + name_width, HIGH)
	queue_redraw()


func place_at(point: Vector2) -> void:
	position = (point - Vector2(size.x / 2, size.y * 0.7)).round()


func _draw() -> void:
	var left := RING * 2 + 2
	var plate := Rect2(left - 8, 0, size.x - left + 8, HIGH)
	draw_rect(plate, Color(Look.BASE, 0.88))
	draw_line(Vector2(left, 31), Vector2(size.x, 31), _color, 2)
	draw_string(Look.DISPLAY, Vector2(left + 10, 23), _name, 0, -1, Look.SMALL, _color)
	var x := left + 10
	if _for_sale:
		draw_texture_rect(Look.icon("tag"), Rect2(x, 37, TAG, TAG), false, Look.text)
		x += TAG + 6
	draw_string(Look.TEXT_FONT, Vector2(x, 56), _figure, 0, -1, Look.SMALL, Look.text)
	var center := Vector2(RING + 3, HIGH / 2)
	draw_circle(center, RING + RING_WIDTH / 2, Look.BASE)
	if _for_sale:
		for i in DASHES:
			var from := TAU * i / DASHES
			draw_arc(center, RING, from, from + TAU / DASHES * 0.55, 6, _color, 3, true)
	else:
		draw_arc(center, RING, 0, TAU, 48, Color("46525b"), RING_WIDTH, true)
		var full := TAU * _anger / Rules.REVOLT
		if _anger:
			var color := Look.anger_color(_anger)
			draw_arc(center, RING, -PI / 2, full - PI / 2, 48, color, RING_WIDTH, true)
	draw_texture_rect(_icon, Rect2(center - Vector2(15, 15), Vector2(30, 30)), false, _color)

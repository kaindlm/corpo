class_name MapLabel
extends PanelContainer
## The name, money and anger of one district, shown on the map.

var _name := Look.label("", Look.SMALL, Look.TEXT, true)
var _figure := Look.label("", Look.SMALL)
var _bar := AngerBar.new(6)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", Look.box(Color(Look.SURFACE, 0.82), 10, 6))
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 3)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	row.add_child(_name)
	row.add_child(_figure)
	column.add_child(row)
	column.add_child(_bar)
	add_child(column)


func show_district(state: GameState, district: District) -> void:
	_name.text = district.title()
	_name.add_theme_color_override("font_color", DistrictView.color_of(state, district.owner))
	_bar.visible = district.owner != District.NOBODY
	_bar.show_anger(district.anger)
	if district.owner == District.NOBODY:
		_figure.text = "for " + Look.money(Economy.price(state, state.player(), district))
	else:
		_figure.text = "+" + Look.money(Economy.income(state, district))
	reset_size()


func place_at(point: Vector2) -> void:
	position = (point - Vector2(size.x / 2, size.y * 0.7)).round()

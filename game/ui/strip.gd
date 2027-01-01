class_name Strip
extends PanelContainer
## The one thin panel over the map, along the bottom of the screen. DistrictStrip and AlertStrip
## fill it in.

const HEIGHT := 184.0
const PADDING := 18
## Names under the icons at its end only show from this width. Matt's phone has it, a 16:9 one
## doesn't.
const WIDE := 1100.0
const WIDE_ONLY := "WideOnly"
## Below this, only the full screen of a district has its leader.
const ROOMY := 950.0
const ROOMY_ONLY := "RoomyOnly"

## Whether it takes the whole width. The main button is away then.
var is_wide := false

var _row := Look.row(0)
var _area := Rect2()


func _init() -> void:
	# Taps on it must not reach the map.
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_row)
	# Text and icons that wrap only know their height after a moment.
	minimum_size_changed.connect(func() -> void: _refit.call_deferred())
	hide()


func clear() -> void:
	for child in _row.get_children():
		_row.remove_child(child)
		child.queue_free()
	is_wide = false
	custom_minimum_size.y = HEIGHT
	var frame := Frame.new(Look.line, Look.panel, 2)
	frame.cut = 20
	add_theme_stylebox_override("panel", frame)


## A lower strip, for a single line of figures.
func slim() -> void:
	custom_minimum_size.y = Hud.TURN_SIZE.y


func add(control: Control) -> void:
	_row.add_child(control)


## Puts it at the bottom of this area, as high as what is in it needs.
func fit(area: Rect2) -> void:
	_area = area
	for part: Control in find_children(WIDE_ONLY, "", true, false):
		part.visible = area.size.x >= WIDE
	for part: Control in find_children(ROOMY_ONLY, "", true, false):
		part.visible = area.size.x >= ROOMY
	_refit()


func _refit() -> void:
	size = Vector2(_area.size.x, 0)
	position = Vector2(_area.position.x, _area.end.y - size.y)


## Something to add with room around it.
static func padded(content: Control, side := PADDING, top := 14) -> MarginContainer:
	var made := MarginContainer.new()
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for edge: String in ["left", "right"]:
		made.add_theme_constant_override("margin_" + edge, side)
	for edge: String in ["top", "bottom"]:
		made.add_theme_constant_override("margin_" + edge, top)
	made.add_child(content)
	return made


## Anger now and next.
static func mood(now: int, next: int) -> HBoxContainer:
	var made := Look.row(8)
	var color := loud(now)
	made.add_child(Look.picture(Icons.anger(now), color, 32))
	made.add_child(Look.label(str(now), Look.BODY, color, Look.DISPLAY_BOLD))
	made.add_child(Look.label("→", Look.BODY, Look.quiet, Look.DISPLAY))
	made.add_child(Look.label(str(next), Look.BODY, loud(next), Look.DISPLAY_BOLD))
	return made


## For a figure of anger, which only stands out once people protest.
static func loud(anger: int) -> Color:
	return Look.anger_color(anger) if anger >= Rules.PROTEST else Look.text

class_name TouchTest
extends Node3D
## Test app for touch controls: a blank grid to pan, pinch and tap.

const CELLS := 20
const NOTHING := Vector2i(-1, -1)

var selected := NOTHING
var _gestures := GestureReader.new()

@onready var _camera: MapCamera = $Camera
@onready var _marker: MeshInstance3D = $Marker
@onready var _status: Label = $Status


func _ready() -> void:
	_gestures.tapped.connect(_on_tapped)
	_gestures.panned.connect(_camera.pan)
	_gestures.pinched.connect(_camera.pinch)


func _unhandled_input(event: InputEvent) -> void:
	_gestures.read(event)


func _notification(what: int) -> void:
	# Android can swallow the finger-up event when the app loses focus.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_gestures.reset()


func select(cell: Vector2i) -> void:
	selected = cell
	_marker.visible = cell != NOTHING
	if cell == NOTHING:
		_status.text = "Nothing selected"
		return
	_marker.position = cell_center(cell) + Vector3.UP * 0.01
	_status.text = "Column %d, row %d" % [cell.x + 1, cell.y + 1]


static func cell_at(ground: Vector3) -> Vector2i:
	var cell := Vector2i(floori(ground.x + CELLS / 2.0), floori(ground.z + CELLS / 2.0))
	return cell if Rect2i(0, 0, CELLS, CELLS).has_point(cell) else NOTHING


static func cell_center(cell: Vector2i) -> Vector3:
	return Vector3(cell.x + 0.5 - CELLS / 2.0, 0.0, cell.y + 0.5 - CELLS / 2.0)


func _on_tapped(screen: Vector2) -> void:
	var cell := cell_at(_camera.ground_at(screen))
	select(NOTHING if cell == selected else cell)

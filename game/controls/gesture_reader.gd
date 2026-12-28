class_name GestureReader
extends RefCounted
## Turns raw touches into taps, pans and pinches. Positions are in screen units.

signal tapped(position: Vector2)
signal panned(from: Vector2, to: Vector2)
## Two fingers moved: the point between them went from one place to another, and
## their distance changed by this factor.
signal pinched(from: Vector2, to: Vector2, factor: float)

## A finger that moves less than this is still tapping. The short side of the screen is 720 units.
const TAP_SLOP := 16.0
const MIN_PINCH_DISTANCE := 20.0

var _fingers := {}
var _start := Vector2.ZERO
var _could_be_tap := false


func read(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_read_touch(event)
	elif event is InputEventScreenDrag and _fingers.has(event.index):
		_read_drag(event)


func reset() -> void:
	_fingers.clear()
	_could_be_tap = false


func _read_touch(touch: InputEventScreenTouch) -> void:
	if touch.pressed:
		_could_be_tap = _fingers.is_empty()
		_start = touch.position
		_fingers[touch.index] = touch.position
		return
	if not _fingers.erase(touch.index):
		return
	if _could_be_tap and not touch.canceled:
		tapped.emit(touch.position)
	_could_be_tap = false


func _read_drag(drag: InputEventScreenDrag) -> void:
	var previous: Vector2 = _fingers[drag.index]
	if _could_be_tap:
		if drag.position.distance_to(_start) < TAP_SLOP:
			return
		# Start the pan here, so the map doesn't jump by the slop distance.
		_could_be_tap = false
		_fingers[drag.index] = drag.position
		return
	if _fingers.size() == 1:
		_fingers[drag.index] = drag.position
		panned.emit(previous, drag.position)
		return
	var before := _first_two()
	_fingers[drag.index] = drag.position
	var after := _first_two()
	if before == after:
		return
	var old_distance := maxf(before[0].distance_to(before[1]), MIN_PINCH_DISTANCE)
	var new_distance := maxf(after[0].distance_to(after[1]), MIN_PINCH_DISTANCE)
	pinched.emit(
		(before[0] + before[1]) / 2, (after[0] + after[1]) / 2, new_distance / old_distance
	)


func _first_two() -> Array[Vector2]:
	var positions := _fingers.values()
	return [positions[0], positions[1]]

extends GutTest

var _app: TouchTest
var _camera: MapCamera


func before_each() -> void:
	_app = load("res://game/prototypes/touch/touch_test.tscn").instantiate()
	add_child_autofree(_app)
	_camera = _app.get_node("Camera")


func _touch(finger: int, at: Vector2, pressed: bool, canceled := false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = at
	event.pressed = pressed
	event.canceled = canceled
	_app._unhandled_input(event)


func _drag(finger: int, to: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = finger
	event.position = to
	_app._unhandled_input(event)


func _screen_of(cell: Vector2i) -> Vector2:
	return _camera.unproject_position(TouchTest.cell_center(cell))


func _tap(at: Vector2) -> void:
	_touch(0, at, true)
	_touch(0, at, false)


func test_tap_selects_the_cell_under_the_finger() -> void:
	_tap(_screen_of(Vector2i(8, 11)))
	assert_eq(_app.selected, Vector2i(8, 11))


func test_second_tap_clears_the_selection() -> void:
	_tap(_screen_of(Vector2i(8, 11)))
	_tap(_screen_of(Vector2i(8, 11)))
	assert_eq(_app.selected, TouchTest.NOTHING)


func test_tap_with_a_shaky_finger_still_selects() -> void:
	var at := _screen_of(Vector2i(10, 10))
	_touch(0, at, true)
	_drag(0, at + Vector2(6, 4))
	_touch(0, at, false)
	assert_eq(_app.selected, Vector2i(10, 10))


func test_canceled_touch_does_not_select() -> void:
	var at := _screen_of(Vector2i(10, 10))
	_touch(0, at, true)
	_touch(0, at, false, true)
	assert_eq(_app.selected, TouchTest.NOTHING)


func test_pan_keeps_the_ground_under_the_finger() -> void:
	var start := Vector2(300, 500)
	_touch(0, start, true)
	_drag(0, start + Vector2(20, 0))
	var held := _camera.ground_at(start + Vector2(20, 0))
	_drag(0, start + Vector2(90, 60))
	assert_almost_eq(_camera.ground_at(start + Vector2(90, 60)), held, Vector3.ONE * 0.001)
	_touch(0, start + Vector2(90, 60), false)
	assert_eq(_app.selected, TouchTest.NOTHING, "A pan must not select")


func test_pinch_zooms_around_the_fingers() -> void:
	_touch(0, Vector2(300, 500), true)
	_touch(1, Vector2(400, 500), true)
	var held := _camera.ground_at(Vector2(350, 500))
	var size := _camera.size
	_drag(0, Vector2(250, 500))
	_drag(1, Vector2(450, 500))
	assert_almost_eq(_camera.size, size / 2, 0.001)
	assert_almost_eq(_camera.ground_at(Vector2(350, 500)), held, Vector3.ONE * 0.001)
	_touch(0, Vector2(250, 500), false)
	_touch(1, Vector2(450, 500), false)
	assert_eq(_app.selected, TouchTest.NOTHING, "A pinch must not select")


func test_lifting_one_finger_continues_as_a_pan() -> void:
	_touch(0, Vector2(300, 500), true)
	_touch(1, Vector2(400, 500), true)
	_touch(0, Vector2(300, 500), false)
	var held := _camera.ground_at(Vector2(400, 500))
	_drag(1, Vector2(420, 540))
	assert_almost_eq(_camera.ground_at(Vector2(420, 540)), held, Vector3.ONE * 0.001)


func test_zoom_stops_at_both_limits() -> void:
	_camera.pinch(Vector2(360, 640), Vector2(360, 640), 100.0)
	assert_eq(_camera.size, MapCamera.CLOSEST)
	_camera.pinch(Vector2(360, 640), Vector2(360, 640), 0.001)
	assert_eq(_camera.size, MapCamera.FARTHEST)


func test_the_grid_cannot_be_lost_off_screen() -> void:
	for i in 40:
		_camera.pan(Vector2(100, 200), Vector2(600, 1000))
	var middle := _camera.ground_at(_camera.get_viewport().get_visible_rect().get_center())
	assert_true(_camera.limits.grow(0.01).has_point(Vector2(middle.x, middle.z)))


func test_ground_outside_the_grid_is_no_cell() -> void:
	assert_eq(TouchTest.cell_at(Vector3(10.1, 0, 0)), TouchTest.NOTHING)
	assert_eq(TouchTest.cell_at(Vector3(-10, 0, 9.9)), Vector2i(0, 19))

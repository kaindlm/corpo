extends GutTest

var _city: City


func before_each() -> void:
	_city = load("res://game/main.tscn").instantiate()
	add_child_autofree(_city)


func test_starts_empty() -> void:
	assert_eq(_city.building_count(), 0)


func test_touch_adds_one_building() -> void:
	var touch := InputEventScreenTouch.new()
	touch.pressed = true
	_city._unhandled_input(touch)
	touch = InputEventScreenTouch.new()
	touch.pressed = false
	_city._unhandled_input(touch)
	assert_eq(_city.building_count(), 1)


func test_stops_when_grid_is_full() -> void:
	for i in City.MAX_BUILDINGS:
		assert_true(_city.add_building())
	assert_false(_city.add_building())
	assert_eq(_city.building_count(), City.MAX_BUILDINGS)


func test_buildings_do_not_share_a_position() -> void:
	var seen := {}
	for i in City.MAX_BUILDINGS:
		seen[City.grid_position(i)] = true
	assert_eq(seen.size(), City.MAX_BUILDINGS)

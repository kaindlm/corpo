extends GutTest


func _run(speed: Callable) -> DrawLimitMeter:
	var meter := DrawLimitMeter.new()
	var count := 20
	for i in 200:
		if meter.finished:
			break
		count += meter.read(speed.call(count), count)
	return meter


func test_finds_both_limits() -> void:
	var meter := _run(func(count: int) -> float: return minf(60.0, 60000.0 / count))
	assert_true(meter.finished)
	assert_between(meter.smooth_count, 900, 1091)
	assert_between(meter.playable_count, 1700, 2000)


func test_one_slow_reading_is_ignored() -> void:
	var meter := DrawLimitMeter.new()
	assert_gt(meter.read(60, 100), 0)
	assert_eq(meter.read(40, 120), 0, "Measures the same count again")
	assert_gt(meter.read(60, 120), 0)
	assert_eq(meter.smooth_count, -1)


func test_a_very_slow_phone_still_finishes() -> void:
	var meter := _run(func(_count: int) -> float: return 5.0)
	assert_true(meter.finished)
	assert_eq(meter.smooth_count, 0)
	assert_eq(meter.playable_count, 0)


func test_a_very_fast_phone_stops_at_the_most_buildings() -> void:
	var meter := _run(func(_count: int) -> float: return 60.0)
	assert_true(meter.finished)
	assert_eq(meter.playable_count, DrawLimitMeter.MOST_BUILDINGS)


func test_buildings_never_share_a_place() -> void:
	var seen := {}
	for i in 2000:
		seen[DrawTest.spiral_position(i)] = true
	assert_eq(seen.size(), 2000)


func test_the_city_fills_a_square() -> void:
	for i in 49:
		var place := DrawTest.spiral_position(i)
		assert_true(absf(place.x) <= 3 and absf(place.z) <= 3)


func test_app_adds_buildings_and_restarts() -> void:
	var app: DrawTest = load("res://game/prototypes/draw_limit/draw_test.tscn").instantiate()
	add_child_autofree(app)
	assert_eq(app.building_count(), 20)
	app.add_buildings(30)
	assert_eq(app.building_count(), 50)
	app.restart()
	assert_eq(app.building_count(), 20)

extends GutTest
## The traffic on the avenues: nobody drives through anybody, and everybody gets somewhere.

const STEP := 0.05


func _flow(anger := {}) -> TrafficFlow:
	var flow := TrafficFlow.new(Rules.COLUMNS)
	flow.show_state(_busy_state(anger), true)
	return flow


## Every district is busy, so the streets are as full as they get.
func _busy_state(anger := {}) -> GameState:
	var state := GameState.start("lagoon", 1)
	for district in state.districts:
		district.owner = district.index % 2
		district.industry = "factory" if district.index in [0, 1] else "media"
		district.level = 3
		district.anger = anger.get(district.index, 20)
	return state


## How far the two cars that overlap most reach into each other, in metres.
func _worst_overlap(sim: TrafficSim) -> float:
	var boxes: Array = []
	for car in sim.cars:
		var spot := sim.spot(car)
		var ahead := Vector2(spot.basis.z.x, spot.basis.z.z)
		# Those at the edge of the map are still growing or already shrinking.
		if ahead.length() < 0.9:
			continue
		var half := Vector2(1.2 if car.kind == "truck" else 0.95, car.long / 2)
		boxes.append([Vector2(spot.origin.x, spot.origin.z), ahead.normalized(), half])
	var worst := 0.0
	for i in boxes.size():
		for j in i:
			if boxes[i][0].distance_to(boxes[j][0]) < 12.0:
				worst = maxf(worst, _overlap(boxes[i], boxes[j]))
	return worst


func _overlap(one: Array, other: Array) -> float:
	var least := INF
	for axis: Vector2 in [one[1], one[1].orthogonal(), other[1], other[1].orthogonal()]:
		var reach := 0.0
		for box: Array in [one, other]:
			reach += absf(axis.dot(box[1])) * box[2].y
			reach += absf(axis.dot(box[1].orthogonal())) * box[2].x
		least = minf(least, reach - absf(axis.dot(one[0] - other[0])))
	return least


func test_two_cars_in_one_place_count_as_overlapping() -> void:
	var box := [Vector2.ZERO, Vector2.UP, Vector2(0.95, 2.25)]
	assert_almost_eq(_overlap(box, [Vector2(1, 0), Vector2.UP, Vector2(0.95, 2.25)]), 0.9, 0.01)
	assert_lt(_overlap(box, [Vector2(4, 0), Vector2.UP, Vector2(0.95, 2.25)]), 0.0)


func test_no_car_ever_drives_through_another_even_in_a_chase() -> void:
	var flow := _flow({4: Rules.STRIKE, 7: Rules.PROTEST})
	for side in StreetCrowds.SIDES:
		flow.sim.close(flow.sim.net.beside(4, side), true)
	flow.replan()
	var worst := 0.0
	var chases := 0
	for i in int(120 / STEP):
		if i % int(30 / STEP) == 0:
			chases += int(flow.start_chase())
		flow.step(STEP)
		if i % 4 == 0:
			worst = maxf(worst, _worst_overlap(flow.sim))
	assert_gt(chases, 2)
	assert_gt(flow.sim.cars.size(), 100)
	assert_lt(worst, 0.3, "metres")


func _is_before_line(sim: TrafficSim, car: TrafficCar) -> bool:
	var line := sim.net.roads[car.road].long - RoadNetwork.STOP
	return car.place == TrafficCar.ROAD and car.far + car.long / 2 <= line + 0.1


func test_no_car_drives_on_when_its_light_is_red() -> void:
	var flow := _flow()
	var sim := flow.sim
	var shown := {}
	var crossed := 0
	var on_red := 0
	for i in int(120 / STEP):
		var waiting := sim.cars.filter(
			func(car: TrafficCar) -> bool: return _is_before_line(sim, car)
		)
		flow.step(STEP)
		for car: TrafficCar in waiting:
			if car.is_urgent or car.place == TrafficCar.GONE or _is_before_line(sim, car):
				continue
			if car.entering or sim.net.roads[car.road].to < 0:
				continue
			var road := sim.net.roads[car.road]
			crossed += 1
			var light := sim.light(road.to, road.way, car.turn == RoadNetwork.LEFT)
			on_red += int(light == TrafficSim.RED_LIGHT)
		for crossing in sim.crossings.size():
			var lights := []
			for way in 4:
				for for_left: bool in [false, true]:
					var light := sim.light(crossing, way, for_left)
					var before: int = shown.get([crossing, way, for_left], light)
					if light != before:
						var next := [TrafficSim.GREEN_LIGHT, TrafficSim.RED_LIGHT]
						assert_eq(light, next[before] if before < 2 else TrafficSim.YELLOW_LIGHT)
					shown[[crossing, way, for_left]] = light
					if light != TrafficSim.RED_LIGHT:
						lights.append([way % 2, for_left])
			assert_true(lights.all(func(one: Array) -> bool: return one == lights[0]))
	assert_gt(crossed, 200)
	assert_eq(on_red, 0)


func test_traffic_keeps_moving_and_cars_arrive() -> void:
	var flow := _flow()
	var first := flow.sim.cars.duplicate()
	for i in int(240 / STEP):
		flow.step(STEP)
	var stuck := first.filter(func(car: TrafficCar) -> bool: return car.place != TrafficCar.GONE)
	assert_lt(stuck.size(), first.size() / 10, "nearly all have reached their garage or the edge")


func test_cars_appear_and_vanish_only_in_garages_and_at_the_edge() -> void:
	var flow := _flow()
	var seen := {}
	for car in flow.sim.cars:
		seen[car] = flow.sim.spot(car)
	for i in int(60 / STEP):
		flow.step(STEP)
		var now := {}
		for car in flow.sim.cars:
			now[car] = flow.sim.spot(car)
			if car not in seen:
				assert_true(_is_hidden(now[car]), "%s appears in the open" % car.kind)
			else:
				var moved: float = now[car].origin.distance_to(seen[car].origin)
				assert_lt(moved, 1.6, "no %s jumps" % car.kind)
		for car: TrafficCar in seen:
			if car not in now:
				assert_true(_is_hidden(seen[car]), "%s vanishes in the open" % car.kind)
		seen = now


## Inside a garage, or too small to see.
func _is_hidden(spot: Transform3D) -> bool:
	if spot.basis.get_scale().x < 0.35:
		return true
	var inside := spot.origin.abs() - Vector3.ONE * CityLayout.DISTRICT
	var district := CityLayout.district_at(spot.origin)
	if district < 0:
		return inside.x > CityLayout.DISTRICT
	var from := (spot.origin - CityLayout.middle(district)).abs()
	return maxf(from.x, from.z) < 31.0


func test_nobody_drives_into_a_closed_road_and_those_on_it_leave() -> void:
	var flow := _flow()
	var road := flow.sim.net.beside(4, 2)
	flow.sim.close(road, true)
	flow.replan()
	for i in int(60 / STEP):
		flow.step(STEP)
	assert_true(flow.sim.is_empty(road))
	for i in int(60 / STEP):
		flow.step(STEP)
		if not flow.sim.is_empty(road):
			fail_test("a car drove in")
			return


func test_the_chase_leaves_the_map() -> void:
	var flow := _flow()
	assert_true(flow.start_chase())
	for i in int(10 / STEP):
		flow.step(STEP)
	assert_eq(flow.urgent_cars().size(), 3, "one car and the police behind it")
	var chased := flow.urgent_cars()[0]
	var seconds := 0.0
	while chased.place != TrafficCar.GONE and seconds < 120.0:
		flow.step(STEP)
		seconds += STEP
	assert_eq(chased.place, TrafficCar.GONE)


func test_roads_connect_in_a_city_of_any_size() -> void:
	for columns: int in [1, 3, 5]:
		var net := RoadNetwork.new(columns)
		var out := net.ways_out()
		assert_eq(out.size(), (columns + 1) * 4)
		for from in net.ways_in():
			for goal in out:
				# A road that leads straight back is the only one without a way.
				var is_back := net.roads[from].to == net.roads[goal].from
				assert_true(is_back or net.distance(from, goal) < RoadNetwork.NOWHERE)
		for district in columns * columns:
			for side in 4:
				assert_eq(net.roads[net.beside(district, side)].district, district)


func test_drones_fly_smoothly_and_keep_apart() -> void:
	var state := _busy_state()
	for index: int in [2, 4, 6]:
		state.districts[index].industry = "clinic"
	state.districts[3].industry = "security"
	var flock := DroneFlock.new()
	flock.assign(AirTraffic.jobs_for(state))
	assert_gt(flock.count(), 8)
	for i in int(10 / STEP):
		flock.step(STEP)
	var crashes := 0
	for i in int(60 / STEP):
		var before := flock.drones.map(func(one: DroneFlock.Drone) -> Vector3: return one.speed)
		flock.step(STEP)
		for a in flock.drones.size():
			var push: float = flock.drones[a].speed.distance_to(before[a]) / STEP
			assert_lt(push, DroneFlock.PUSH + DroneFlock.CLIMB, "no sudden turns")
			for b in a:
				var apart := flock.drones[a].at - flock.drones[b].at
				crashes += int(absf(apart.y) < 1.8 and Vector2(apart.x, apart.z).length() < 4.6)
	assert_eq(crashes, 0, "a drone is about 4 metres wide and 2 high")
	flock.assign({})
	for i in int(5 / STEP):
		flock.step(STEP)
	assert_eq(flock.drones.size(), 0)

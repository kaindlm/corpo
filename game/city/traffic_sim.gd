class_name TrafficSim
extends RefCounted
## Drives every car in the city. Each keeps its distance, waits at the lights, changes lanes when
## there is room, and comes from and goes to a garage or the edge of the map. It draws nothing
## and changes nothing in the game.

enum { RED_LIGHT, YELLOW_LIGHT, GREEN_LIGHT }

const GAP := 1.9
const ACCELERATION := 3.2
const BRAKES := 5.0
const TURN_SPEED: Array[float] = [5.0, 30.0, 7.5]
const GARAGE_SPEED := 4.5
## Seconds of green while others wait.
const GREEN := 12.0
const LEAST_GREEN := 3.0
## Seconds of yellow, and of red for everybody before the next ones get green.
const YELLOW := 1.8
const ALL_RED := 0.3
## How near to a crossing a car asks for green. Sirens ask from further away.
const ASKS_FROM := 34.0
const URGENT_FROM := 75.0
## Metres that it takes to change lanes.
const LANE_CHANGE := 12.0
## It thinks this often, however many frames are drawn. In between, cars roll on.
const STEP := 1 / 30.0
const MOST_STEPS := 4
## How far the axles are from the middle, as a share of the length.
const AXLE := 0.3


class Crossing:
	## 0 and 2 let both directions of one avenue go ahead and turn right. 1 and 3 let them turn
	## left.
	var phase := 0
	var since := 0.0
	## The green has ended, and the last cars drive out of the crossing.
	var clearing := false
	var inside: Array[TrafficCar] = []


var net: RoadNetwork
var cars: Array[TrafficCar] = []
var crossings: Array[Crossing] = []

## Seconds since the last step.
var _late := 0.0
## The cars on each road.
var _on: Array[Array] = []


func _init(columns: int) -> void:
	net = RoadNetwork.new(columns)
	for i in net.across * net.across:
		crossings.append(Crossing.new())
		crossings[-1].phase = (i * 2) % 4
	for road in net.roads:
		_on.append([])


func step(seconds: float) -> void:
	_late = minf(_late + seconds, STEP * MOST_STEPS)
	while _late >= STEP:
		_late -= STEP
		_step(STEP)


func clear() -> void:
	cars.clear()
	for list in _on:
		list.clear()
	for crossing in crossings:
		crossing.inside.clear()


func on_road(road: int) -> Array:
	return _on[road]


## Stops cars from driving into a road. Those on it leave.
func close(road: int, on: bool) -> void:
	net.set_closed(road, on)


func is_empty(road: int) -> bool:
	if _on[road]:
		return false
	var from := net.roads[road].from
	if from < 0:
		return true
	for car in crossings[from].inside:
		if car.place == TrafficCar.CROSSING and net.after(car.road, car.turn) == road:
			return false
	return true


## Puts a car on the road at once. Returns false when there is no room.
func place(car: TrafficCar, road: int, lane: int, far: float) -> bool:
	if net.roads[road].closed or not _has_room(car, road, lane, far, 4.0):
		return false
	car.road = road
	car.lane = lane
	car.old_lane = lane
	car.far = far
	car.speed = car.top * 0.6
	_join(car)
	return true


## Lets a car come out of the garage beside a road, if the curb lane is free.
func leave_garage(car: TrafficCar, road: int) -> bool:
	var curb := RoadNetwork.LANES.size() - 1
	var merge := RoadNetwork.GARAGE_OUT
	var start := merge - net.out_of_garage.long
	if net.roads[road].closed:
		return false
	for other: TrafficCar in _on[road]:
		if not other.is_in(curb) or other.entering:
			continue
		var clear_from := start - 9.0 - other.long / 2
		if other.far > clear_from and other.far < merge + car.long / 2 + other.long / 2 + GAP:
			return false
	car.road = road
	car.lane = curb
	car.old_lane = curb
	car.far = start
	car.speed = GARAGE_SPEED
	car.leaving = true
	_join(car)
	return true


## Lets a car drive in from the edge of the map.
func enter(car: TrafficCar, road: int, lane: int) -> bool:
	return place(car, road, lane, 1.0)


## Where a car is and which way it faces, with its size as the scale: it shrinks at the edges.
func spot(car: TrafficCar) -> Transform3D:
	var road := net.roads[car.road]
	var size := 1.0
	if car.place == TrafficCar.ROAD and road.from < 0:
		size = clampf(car.far / 10.0, 0.01, 1.0)
	elif road.to < 0:
		size = clampf((road.long - car.far) / 10.0, 0.01, 1.0)
	# The axles follow the line, so a truck swings round a corner as it should.
	var front := _on_line(car, car.long * AXLE)
	var back := _on_line(car, -car.long * AXLE)
	var facing := atan2(front.x - back.x, front.z - back.z)
	return Transform3D(Basis(Vector3.UP, facing).scaled(Vector3.ONE * size), (front + back) / 2)


## The place this many metres ahead of the middle of a car, along the way it drives.
func _on_line(car: TrafficCar, ahead: float) -> Vector3:
	var road := net.roads[car.road]
	var far := car.far + car.speed * _late + ahead
	if car.place == TrafficCar.CROSSING:
		return _on_turn(road, car.turn, car.lane, far)
	if car.entering:
		var into := net.into_garage.at(far - RoadNetwork.GARAGE_IN)
		return road.at(RoadNetwork.GARAGE_IN + into.x, into.y)
	if car.leaving:
		var out := net.out_of_garage.at(far - RoadNetwork.GARAGE_OUT + net.out_of_garage.long)
		return road.at(RoadNetwork.LONG / 2 + RoadNetwork.SIDE + out.x, out.y)
	if far > road.long and car.granted:
		return _on_turn(road, car.turn, car.lane, far - road.long)
	if far < 0.0 and car.last_turn >= 0 and car.shift >= 1.0:
		var path := net.turn_path(car.last_turn, car.lane)
		return _on_turn(net.roads[car.last_road], car.last_turn, car.lane, path.long + far)
	var side := RoadNetwork.LANES[car.lane]
	if car.shift < 1.0:
		var moved := clampf(car.shift + ahead / LANE_CHANGE, 0.0, 1.0)
		side = lerpf(RoadNetwork.LANES[car.old_lane], side, smoothstep(0.0, 1.0, moved))
	return road.at(far, side)


func _on_turn(road: RoadNetwork.Road, turn: int, lane: int, far: float) -> Vector3:
	var at := net.turn_path(turn, lane).at(far)
	return road.at(road.long + at.x, at.y)


## What the light shows to cars that drive this way, which has one for turning left and one for
## the other lanes.
func light(crossing: int, way: int, for_left: bool) -> int:
	var at := crossings[crossing]
	if at.phase != way % 2 * 2 + int(for_left):
		return RED_LIGHT
	if not at.clearing:
		return GREEN_LIGHT
	return YELLOW_LIGHT if at.since < YELLOW else RED_LIGHT


func _join(car: TrafficCar) -> void:
	car.place = TrafficCar.ROAD
	car.granted = false
	_on[car.road].append(car)
	if car not in cars:
		cars.append(car)
	plan(car)


func _step(seconds: float) -> void:
	for i in crossings.size():
		_change_lights(i, seconds)
	for car in cars:
		_drive(car, seconds)
	for i in range(cars.size() - 1, -1, -1):
		if cars[i].place == TrafficCar.GONE:
			cars.remove_at(i)


func _change_lights(index: int, seconds: float) -> void:
	var at := crossings[index]
	at.since += seconds
	for i in range(at.inside.size() - 1, -1, -1):
		var car := at.inside[i]
		var is_past := car.place == TrafficCar.ROAD and net.roads[car.road].from == index
		if car.place == TrafficCar.GONE or (is_past and car.far > car.long / 2 + 1.0):
			at.inside.remove_at(i)
	var asked: Array[bool] = [false, false, false, false]
	var urgent := -1
	for way in 4:
		var road := net.arriving(index, way)
		for car: TrafficCar in _on[road]:
			var left := net.roads[road].long - car.far
			if car.granted or car.entering or left > (URGENT_FROM if car.is_urgent else ASKS_FROM):
				continue
			if car.parks and car.goal == road and car.far < RoadNetwork.GARAGE_IN:
				continue
			var phase := _phase(car)
			asked[phase] = true
			if car.is_urgent:
				urgent = _phase(_first_in_lane(car))
	if at.clearing:
		if at.since > YELLOW + ALL_RED and at.inside.all(_is_nearly_out):
			at.clearing = false
			at.since = 0.0
			for i in range(1, 5):
				var next := (at.phase + i) % 4
				if urgent == next or (urgent < 0 and asked[next]):
					at.phase = next
					break
		return
	if urgent >= 0:
		at.clearing = urgent != at.phase
	else:
		var others := false
		for phase in 4:
			others = others or (asked[phase] and phase != at.phase)
		at.clearing = (
			others and (at.since > GREEN or (at.since > LEAST_GREEN and not asked[at.phase]))
		)
	if at.clearing:
		at.since = 0.0
		_stop_at_yellow(at)


## Cars that can still stop in front of the line do so. The others drive on.
func _stop_at_yellow(at: Crossing) -> void:
	for i in range(at.inside.size() - 1, -1, -1):
		var car := at.inside[i]
		if car.place != TrafficCar.ROAD or not car.granted or car.is_urgent:
			continue
		if _to_line(car) > car.speed * car.speed / (2 * BRAKES * 0.7):
			car.granted = false
			at.inside.remove_at(i)


## Whether a car will be out of everybody's way before the next ones can get there.
func _is_nearly_out(car: TrafficCar) -> bool:
	if car.place == TrafficCar.ROAD:
		return not car.granted
	var left := net.turn_path(car.turn, car.lane).long - car.far + car.long / 2 - 3.0
	return left < car.speed * 0.7


## Metres between the front of a car and the line at the lights.
func _to_line(car: TrafficCar) -> float:
	return net.roads[car.road].long - RoadNetwork.STOP - car.long / 2 - car.far


## Who waits at the lights in front of a car, or the car itself. They have to go first.
func _first_in_lane(car: TrafficCar) -> TrafficCar:
	var first := car
	for other: TrafficCar in _on[car.road]:
		if other.is_in(car.lane) and other.far > first.far:
			if not other.granted and not other.entering:
				first = other
	return first


func _phase(car: TrafficCar) -> int:
	var axis := net.roads[car.road].way % 2
	return axis * 2 + (1 if car.turn == RoadNetwork.LEFT else 0)


## Picks the turn at the end of the road, and with it the lane to be in.
func plan(car: TrafficCar) -> void:
	if net.roads[car.road].to < 0:
		return
	var all: Array = [RoadNetwork.STRAIGHT, RoadNetwork.RIGHT, RoadNetwork.LEFT]
	var best := net.best_turn(car.road, car.goal, all)
	car.turn = best if best >= 0 else RoadNetwork.STRAIGHT


func _wanted_lane(car: TrafficCar) -> int:
	var curb := RoadNetwork.LANES.size() - 1
	if car.parks and car.goal == car.road and car.far < RoadNetwork.GARAGE_IN:
		return curb
	if net.roads[car.road].to < 0:
		return car.lane
	if car.turn == RoadNetwork.RIGHT:
		return curb
	if car.turn == RoadNetwork.LEFT:
		return 0
	# The inner lane is for those who turn left, unless a siren needs it.
	return car.lane if car.is_urgent else maxi(car.lane, 1)


func _drive(car: TrafficCar, seconds: float) -> void:
	if car.place == TrafficCar.CROSSING:
		_cross(car, seconds)
	elif car.place == TrafficCar.ROAD:
		_follow_road(car, seconds)


func _follow_road(car: TrafficCar, seconds: float) -> void:
	var road := net.roads[car.road]
	var room := INF
	var top := car.top
	var slow := INF
	for other: TrafficCar in _on[car.road]:
		if other == car or other.far < car.far or not _in_the_way(car, other):
			continue
		if other.far == car.far and other.get_instance_id() < car.get_instance_id():
			continue
		var gap := other.far - car.far - (other.long + car.long) / 2
		if gap < room:
			room = gap
			slow = other.speed
	if car.entering or car.leaving:
		top = GARAGE_SPEED
	elif car.parks and car.goal == car.road and car.lane == RoadNetwork.LANES.size() - 1:
		var to_turn := RoadNetwork.GARAGE_IN - car.far
		if to_turn > 0:
			top = minf(top, sqrt(GARAGE_SPEED * GARAGE_SPEED + 2 * 3.0 * to_turn))
	if road.to >= 0 and not car.entering:
		_ask_to_cross(car, road)
		if car.granted:
			var to_bend := maxf(road.long - car.far, 0.0)
			top = minf(top, sqrt(TURN_SPEED[car.turn] ** 2 + 2 * 3.0 * to_bend))
			room = minf(room, road.long - car.far + _room_beyond(car))
		else:
			room = minf(room, road.long - RoadNetwork.STOP - car.long / 2 - car.far + GAP)
	_change_lane(car, road, room, slow, seconds)
	_move(car, room, top, seconds)
	if car.leaving and car.far >= RoadNetwork.GARAGE_OUT:
		car.leaving = false
	if not car.entering and car.parks and car.goal == car.road and car.shift >= 1.0:
		if car.lane == RoadNetwork.LANES.size() - 1 and not road.closed and not car.leaving:
			var past := car.far - RoadNetwork.GARAGE_IN
			if past >= 0.0 and past < 1.0:
				car.entering = true
	if car.entering:
		if car.far >= RoadNetwork.GARAGE_IN + net.into_garage.long:
			_go(car)
	elif car.far >= road.long:
		if road.to < 0:
			_go(car)
		elif car.granted:
			_on[car.road].erase(car)
			car.place = TrafficCar.CROSSING
			car.far -= road.long
			car.shift = 1.0


## Cars on their way into a garage are only in the way until they have left the curb lane.
func _in_the_way(car: TrafficCar, other: TrafficCar) -> bool:
	if other.entering and not car.entering:
		var past := other.far - RoadNetwork.GARAGE_IN
		return past < 11.0 + other.long / 2 and car.is_in(RoadNetwork.LANES.size() - 1)
	if car.entering and not other.entering:
		return (
			other.is_in(RoadNetwork.LANES.size() - 1)
			and not other.leaving
			and other.far < RoadNetwork.GARAGE_IN + 9.0 + other.long / 2
		)
	return car.is_in(other.lane) or (other.shift < 1.0 and car.is_in(other.old_lane))


func _move(car: TrafficCar, room: float, top: float, seconds: float) -> void:
	var brakes := BRAKES * (2.0 if car.is_urgent else 1.0)
	var wanted := minf(top, sqrt(2 * brakes * 0.7 * maxf(room - GAP, 0.0)))
	car.braking = wanted < car.speed - 0.3 or car.speed < 0.2
	var faster := ACCELERATION * (2.2 if car.is_urgent else 1.0)
	car.speed = clampf(wanted, car.speed - brakes * 2 * seconds, car.speed + faster * seconds)
	var moved := minf(car.speed * seconds, maxf(room - 0.9, 0.0))
	if moved < car.speed * seconds:
		car.speed = moved / seconds
	car.far += moved
	if car.shift < 1.0:
		car.shift = minf(car.shift + moved / LANE_CHANGE, 1.0)


## Takes the green light if it is this car's turn and there is room behind the crossing.
func _ask_to_cross(car: TrafficCar, road: RoadNetwork.Road) -> void:
	if car.granted or not _is_first_at_lights(car, road):
		return
	var at := crossings[road.to]
	if not _pick_turn(car, at) or at.clearing or at.phase != _phase(car):
		return
	if at.inside.any(_cuts_across):
		return
	if _free_beyond(car, at) >= car.long + GAP * 2:
		car.granted = true
		at.inside.append(car)


func _is_first_at_lights(car: TrafficCar, road: RoadNetwork.Road) -> bool:
	if car.shift < 1.0 or car.leaving:
		return false
	var left := road.long - car.far - car.long / 2
	if left > RoadNetwork.STOP + car.speed * car.speed / (2 * BRAKES * 0.7) + 2.0:
		return false
	for other: TrafficCar in _on[car.road]:
		if other.far > car.far and not other.granted and not other.entering:
			if other.is_in(car.lane):
				return false
	return true


## Whether a car turns from a lane that isn't meant for it, across the way of the others.
static func _cuts_across(car: TrafficCar) -> bool:
	if car.place == TrafficCar.ROAD and not car.granted:
		return false
	if car.turn == RoadNetwork.LEFT:
		return car.lane != 0
	return car.turn == RoadNetwork.RIGHT and car.lane != RoadNetwork.LANES.size() - 1


## Settles which way the car turns from the lane it is in. Returns false when it has to wait.
func _pick_turn(car: TrafficCar, at: Crossing) -> bool:
	var allowed: Array = [RoadNetwork.STRAIGHT]
	if car.lane == RoadNetwork.LANES.size() - 1:
		allowed.append(RoadNetwork.RIGHT)
	if car.lane == 0:
		allowed.append(RoadNetwork.LEFT)
	var best := net.best_turn(car.road, car.goal, allowed)
	if best < 0:
		# The way ahead is closed, so any lane may turn while nobody else crosses.
		best = net.best_turn(car.road, car.goal, [RoadNetwork.RIGHT, RoadNetwork.LEFT])
		if best < 0 or not at.inside.is_empty():
			return false
	car.turn = best
	return true


## Metres of the next road that nobody stands on or is about to drive onto.
func _free_beyond(car: TrafficCar, at: Crossing) -> float:
	var next := net.after(car.road, car.turn)
	var free: float = net.roads[next].long
	for other: TrafficCar in _on[next]:
		if other.is_in(car.lane) and not other.entering:
			free = minf(free, other.far - other.long / 2)
	for other in at.inside:
		if other.place == TrafficCar.CROSSING or other.granted:
			if other.lane == car.lane and net.after(other.road, other.turn) == next:
				free -= other.long + GAP
	return free


## Free metres from the edge of the crossing on, for a car that may cross.
func _room_beyond(car: TrafficCar) -> float:
	var at := crossings[net.roads[car.road].to]
	var path := net.turn_path(car.turn, car.lane)
	var far := car.far if car.place == TrafficCar.CROSSING else -INF
	var room := INF
	for other in at.inside:
		if other == car or other.lane != car.lane or other.place != TrafficCar.CROSSING:
			continue
		if other.road == car.road and other.far > far:
			room = minf(room, other.far - (other.long + car.long) / 2)
	var next := net.after(car.road, car.turn)
	for other: TrafficCar in _on[next]:
		if other.is_in(car.lane) and not other.entering:
			room = minf(room, path.long + other.far - (other.long + car.long) / 2)
	# One that turned off another way may still have its tail in this lane.
	for other in at.inside:
		if other.place == TrafficCar.ROAD and not other.granted and other.last_turn != car.turn:
			if other.is_in(car.lane) and other.last_road == car.road:
				var gone := net.turn_path(other.last_turn, car.lane).long + other.far
				room = minf(room, gone - (other.long + car.long) / 2)
	return room


func _cross(car: TrafficCar, seconds: float) -> void:
	var path := net.turn_path(car.turn, car.lane)
	var room := _room_beyond(car) - car.far
	_move(car, room, minf(car.top, TURN_SPEED[car.turn]), seconds)
	if car.far >= path.long:
		car.last_road = car.road
		car.last_turn = car.turn
		car.road = net.after(car.road, car.turn)
		car.far -= path.long
		_join(car)


func _change_lane(
	car: TrafficCar, road: RoadNetwork.Road, room: float, slow: float, seconds: float
) -> void:
	car.rest = maxf(car.rest - seconds, 0.0)
	if car.shift < 1.0 or car.entering or car.leaving or car.granted or car.speed < 1.5:
		return
	var last := road.long if road.to < 0 else road.long - RoadNetwork.STOP - car.long / 2
	if car.far < car.long / 2 + 2.0 or car.far + LANE_CHANGE + 2.0 > last:
		return
	var wanted := _wanted_lane(car)
	if wanted == car.lane and car.rest <= 0.0 and room < 16.0 and slow < car.top * 0.8:
		if car.turn == RoadNetwork.STRAIGHT and not (car.parks and car.goal == car.road):
			wanted = car.lane + (1 if car.lane == 1 or car.lane == 0 else -1)
			car.rest = 1.0 if car.is_urgent else 5.0
	if wanted == car.lane:
		return
	var next := car.lane + signi(wanted - car.lane)
	# Nobody may step in front of a car that the crossing is waiting for.
	for other: TrafficCar in _on[car.road]:
		if other.granted and other.lane == next and other.far < car.far:
			return
	if _has_room(car, car.road, next, car.far, 2.5):
		car.old_lane = car.lane
		car.lane = next
		car.shift = 0.0


func _has_room(car: TrafficCar, road: int, lane: int, far: float, extra: float) -> bool:
	for other: TrafficCar in _on[road]:
		if other == car or not other.is_in(lane):
			continue
		var apart := (other.long + car.long) / 2 + extra
		if other.far < far:
			apart += maxf(other.speed - car.speed, 0.0) * 1.2
		if absf(other.far - far) < apart:
			return false
	return true


func _go(car: TrafficCar) -> void:
	_on[car.road].erase(car)
	car.place = TrafficCar.GONE

class_name TrafficFlow
extends RefCounted
## Decides who drives: more cars where a district earns more, trucks from factories, and now and
## then a car chase or an ambulance. Everyone comes from a garage or the edge of the map.

const MOST_CARS := 36
## Cars of a district that earns nothing, and how many more for each million it earns.
const FEWEST_CARS := 5
const CARS_PER_MILLION := 3.0
## All the cars of a city together, however big it is, so that a phone can move them.
const MOST_IN_ALL := 190
const MOST_TRUCKS := 24
const TAXI := Color(0.85, 0.5, 0.06)
const CAR_COLORS: Array[Color] = [
	Color(0.62, 0.62, 0.62),
	Color(0.16, 0.17, 0.2),
	Color(0.55, 0.09, 0.06),
	Color(0.1, 0.22, 0.45),
	Color(0.6, 0.56, 0.46),
	Color(0.12, 0.34, 0.33),
]
const VAN_COLORS: Array[Color] = [Color(0.66, 0.65, 0.6), Color(0.3, 0.4, 0.34)]
const WEDGE_COLORS: Array[Color] = [
	Color(0.2, 0.6, 0.75), Color(0.65, 0.16, 0.45), Color(0.5, 0.5, 0.54)
]
const KINDS: Array[String] = ["sedan", "taxi", "wedge", "sedan", "van", "sedan"]
const GOODS := Color(1.0, 0.42, 0.08)
const POLICE := Color(0.72, 0.74, 0.78)
const AMBULANCE := Color(0.75, 0.78, 0.76)
const TRUCK_SPEED := 9.0
## Seconds between two cars that set off.
const SETS_OFF := 0.3
## Seconds of calm between two urgent drives.
const CALM := Vector2(45.0, 110.0)
## The chased car gets this many metres of a head start.
const HEAD_START := 22.0

var sim: TrafficSim

var _dice := RandomNumberGenerator.new()
## How many cars belong to each district, and each pair of districts that a truck drives between.
var _wanted: Array[int] = []
var _orders: Array[Vector2i] = []
## Which districts have people, and so garages that are in use.
var _settled: Array[bool] = []
var _wait := 0.0
var _until_urgent := 20.0
var _police: Array[TrafficCar] = []
var _chased: TrafficCar
var _chased_from := -1
var _ways_in: Array[int]
var _ways_out: Array[int]


func _init(columns: int) -> void:
	sim = TrafficSim.new(columns)
	_dice.seed = 5
	_ways_in = sim.net.ways_in()
	_ways_out = sim.net.ways_out()


## is_new says that this is another game than before, which starts with cars all over the city.
func show_state(state: GameState, is_new: bool) -> void:
	if is_new:
		_police.clear()
		sim.clear()
	_wanted.clear()
	_orders.clear()
	_settled.clear()
	for district in state.districts:
		_settled.append(not district.is_vacant())
		_wanted.append(cars_for(state, district))
		if district.industry != "factory" or district.owner == District.NOBODY:
			continue
		if district.anger >= Rules.STRIKE:
			continue
		for other in state.districts:
			if other.owner == district.owner and other != district:
				for i in district.level:
					_orders.append(Vector2i(district.index, other.index))
	_orders.resize(mini(_orders.size(), MOST_TRUCKS))
	var all := 0
	for count in _wanted:
		all += count
	if all > MOST_IN_ALL:
		for i in _wanted.size():
			_wanted[i] = maxi(1, _wanted[i] * MOST_IN_ALL / all)
	if is_new:
		_fill()


static func cars_for(state: GameState, district: District) -> int:
	if district.is_vacant() or district.anger >= Rules.STRIKE:
		return FEWEST_CARS
	var earned := Economy.income(state, district)
	return clampi(FEWEST_CARS + roundi(earned * CARS_PER_MILLION), FEWEST_CARS, MOST_CARS)


func step(seconds: float) -> void:
	sim.step(seconds)
	_wait -= seconds
	if _wait <= 0.0:
		_wait = SETS_OFF
		_send_truck()
		_send_car()
	_urge(seconds)


## The trucks that the factories want on the road now.
func orders() -> Array[Vector2i]:
	return _orders


func is_settled(district: int) -> bool:
	return _settled[district]


func wanted(district: int) -> int:
	return _wanted[district]


## Sends a fast car across the city with the police behind it.
func start_chase() -> bool:
	var from := _ways_in[_dice.randi() % _ways_in.size()]
	var goal := _far_exit(from)
	var chased := TrafficCar.new("wedge", Color(0.75, 0.05, 0.04), 16.0)
	chased.goal = goal
	chased.is_urgent = true
	if goal < 0 or not sim.enter(chased, from, 0):
		return false
	_chased = chased
	_chased_from = from
	for i in 2:
		var car := TrafficCar.new("police", POLICE, 17.0)
		car.goal = goal
		car.is_urgent = true
		_police.append(car)
	return true


func start_ambulance() -> bool:
	var car := TrafficCar.new("ambulance", AMBULANCE, 14.0)
	car.is_urgent = true
	car.goal = _garage(_dice.randi() % _wanted.size())
	car.parks = true
	return car.goal >= 0 and sim.enter(car, _ways_in[_dice.randi() % _ways_in.size()], 0)


func urgent_cars() -> Array[TrafficCar]:
	return sim.cars.filter(func(car: TrafficCar) -> bool: return car.is_urgent)


func _urge(seconds: float) -> void:
	if _police:
		var is_away := _chased.place != TrafficCar.ROAD or _chased.road != _chased_from
		if is_away or _chased.far > HEAD_START * (3 - _police.size()):
			if sim.enter(_police[0], _chased_from, 0):
				_police.pop_front()
		return
	_until_urgent -= seconds
	if _until_urgent > 0.0 or urgent_cars():
		return
	_until_urgent = _dice.randf_range(CALM.x, CALM.y)
	if _dice.randf() < 0.6:
		start_chase()
	else:
		start_ambulance()


## Puts cars all over the city, so that it isn't empty to begin with.
func _fill() -> void:
	for order in _orders.size():
		_drop(_truck(order), _orders[order].x)
	for district in _wanted.size():
		for i in _wanted[district]:
			_drop(_car(district), district)


func _drop(car: TrafficCar, district: int) -> void:
	_send_home_or_away(car)
	if car.goal < 0:
		return
	for i in 12:
		var road := sim.net.beside(district, _dice.randi() % 4)
		if _dice.randf() < 0.3:
			road = _dice.randi() % sim.net.roads.size()
		var far := _dice.randf_range(8.0, RoadNetwork.LONG - 12.0)
		if sim.place(car, road, _dice.randi() % RoadNetwork.LANES.size(), far):
			return


func _send_car() -> void:
	var driving: Array[int] = []
	driving.resize(_wanted.size())
	driving.fill(0)
	for car in sim.cars:
		if car.home >= 0 and car.order < 0:
			driving[car.home] += 1
	# Starts at another district each time, so that they all get their turn.
	var first := _dice.randi() % _wanted.size()
	for i in _wanted.size():
		var district := (first + i) % _wanted.size()
		if driving[district] >= _wanted[district]:
			continue
		var car := _car(district)
		_send_home_or_away(car)
		if car.goal < 0:
			return
		var road := _garage(district)
		if road >= 0 and (not car.parks or _dice.randf() < 0.65):
			sim.leave_garage(car, road)
		else:
			sim.enter(car, _ways_in[_dice.randi() % _ways_in.size()], _dice.randi() % 3)
		return


func _send_truck() -> void:
	var missing := range(_orders.size())
	for car in sim.cars:
		missing.erase(car.order)
	if missing.is_empty():
		return
	var order: int = missing[_dice.randi() % missing.size()]
	var car := _truck(order)
	_send_home_or_away(car)
	var road := _garage(_orders[order].x)
	if car.goal >= 0 and road >= 0:
		sim.leave_garage(car, road)


func _car(district: int) -> TrafficCar:
	var kind := KINDS[_dice.randi() % KINDS.size()]
	var color := TAXI
	if kind != "taxi":
		var colors: Array[Color] = {"van": VAN_COLORS, "wedge": WEDGE_COLORS}.get(kind, CAR_COLORS)
		color = colors[_dice.randi() % colors.size()]
	var car := TrafficCar.new(kind, color, _dice.randf_range(8.0, 11.5))
	car.home = district
	return car


func _truck(order: int) -> TrafficCar:
	var car := TrafficCar.new("truck", GOODS, TRUCK_SPEED)
	car.home = _orders[order].x
	car.order = order
	return car


## Trucks drive to their customer. Cars visit another district, go home or leave the city.
func _send_home_or_away(car: TrafficCar) -> void:
	var pick := _dice.randf()
	car.parks = car.order >= 0 or pick > 0.3
	if car.order >= 0:
		car.goal = _garage(_orders[car.order].y)
	elif pick > 0.65:
		car.goal = _garage(car.home)
	elif pick > 0.3:
		car.goal = _garage(_dice.randi() % _wanted.size())
	if not car.parks or (car.goal < 0 and car.order < 0):
		car.parks = false
		car.goal = _ways_out[_dice.randi() % _ways_out.size()]


## A road beside this district with its garage open, or -1.
func _garage(district: int) -> int:
	if not _settled[district]:
		return -1
	var first := _dice.randi() % 4
	for i in 4:
		var road := sim.net.beside(district, (first + i) % 4)
		if not sim.net.roads[road].closed:
			return road
	return -1


## Changes the plans of everybody whose garage has just closed.
func replan() -> void:
	for car in sim.cars:
		if car.parks and sim.net.roads[car.goal].closed:
			var district := sim.net.roads[car.goal].district
			car.goal = _garage(district)
			if car.goal < 0:
				car.goal = _ways_out[0]
				car.parks = false
		sim.plan(car)


func _far_exit(from: int) -> int:
	var best := -1
	for i in 6:
		var exit := _ways_out[_dice.randi() % _ways_out.size()]
		var away := sim.net.distance(from, exit)
		if away < RoadNetwork.NOWHERE and (best < 0 or away > sim.net.distance(from, best)):
			best = exit
	return best

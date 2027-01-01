class_name DroneFlock
extends RefCounted
## Flies every drone. Each steers toward where it wants to be, slows down before it arrives,
## hovers there for a while and keeps clear of the others, so that its path is always a curve.

const TOP := 8.0
const PATROL_TOP := 5.5
## The most that a drone changes its speed, in metres a second each second.
const PUSH := 4.5
const CLIMB := 3.0
## Drones nearer than this to each other drift apart.
const CLEAR := 17.0
const ARRIVED := 6.0
## Couriers fly in layers above the roofs, and patrols below them.
const LOWEST := 60.0
const PATROL_LOWEST := 46.0
const LAYERS := 5
const PATROL_LAYERS := 4
const LAYER := 3.2
const PATROL_REACH := 38.0


class Drone:
	var at := Vector3.ZERO
	var speed := Vector3.ZERO
	var facing := 0.0
	var color: Color
	## Couriers go back and forth between two districts. Patrols stay over one.
	var from: int
	var to: int
	var is_patrol := false
	var high := 0.0
	var target := Vector3.ZERO
	var hover := 0.0
	## Kept from one turn to the next, so that a drone that is still needed flies on.
	var job := ""
	var size := 1.0
	var is_leaving := false


var drones: Array[Drone] = []

var _dice := RandomNumberGenerator.new()


func _init() -> void:
	_dice.seed = 11


## jobs holds the color, the districts and the number of each drone: one job for each.
func assign(jobs: Dictionary) -> void:
	for drone in drones:
		drone.is_leaving = drone.job not in jobs
	var flying := drones.map(func(drone: Drone) -> String: return drone.job)
	for job: String in jobs:
		if job not in flying:
			_add(job, jobs[job])


func clear() -> void:
	drones.clear()


func step(seconds: float) -> void:
	for drone in drones:
		_fly(drone, seconds)
	drones = drones.filter(
		func(drone: Drone) -> bool: return not drone.is_leaving or drone.size > 0.02
	)


func count() -> int:
	return drones.reduce(
		func(sum: int, drone: Drone) -> int: return sum + int(not drone.is_leaving), 0
	)


func _add(job: String, plan: Dictionary) -> void:
	var drone := Drone.new()
	drone.job = job
	drone.color = plan.color
	drone.from = plan.from
	drone.to = plan.to
	drone.is_patrol = plan.from == plan.to
	var lowest := PATROL_LOWEST if drone.is_patrol else LOWEST
	drone.high = lowest + _emptiest_layer(drone.is_patrol) * LAYER
	_choose(drone)
	# They start somewhere on their way, each on its own.
	for i in 10:
		var start := CityLayout.middle(drone.from) + _around(30.0)
		drone.at = start.lerp(drone.target, _dice.randf())
		drone.at.y = drone.high
		if drones.all(func(other: Drone) -> bool: return other.at.distance_to(drone.at) > CLEAR):
			break
	drone.size = 0.03
	drones.append(drone)


func _fly(drone: Drone, seconds: float) -> void:
	drone.size = move_toward(drone.size, 0.0 if drone.is_leaving else 1.0, seconds * 0.7)
	var way := drone.target - drone.at
	var flat := Vector3(way.x, 0, way.z)
	var top := PATROL_TOP if drone.is_patrol else TOP
	if flat.length() < ARRIVED:
		drone.hover -= seconds
		if drone.hover <= 0.0:
			_choose(drone)
	var wanted := flat.limit_length(1.0) * minf(top, flat.length() * 0.45)
	var high := drone.high
	for other in drones:
		if other == drone or other.high != drone.high:
			continue
		var apart := drone.at - other.at
		apart.y = 0.0
		var near := apart.length()
		if near < CLEAR and near > 0.01:
			# Each steps to its own right, and one climbs while the other sinks.
			var aside := Vector3(-drone.speed.z, 0, drone.speed.x).limit_length(1.0)
			wanted += (apart / near * 1.3 + aside * 0.6) * (CLEAR - near)
			high += minf(2.0 * (1.0 - near / CLEAR), 1.0) * (1.1 if drone.job < other.job else -1.1)
	var climb := move_toward(drone.speed.y, (high - drone.at.y) * 1.2, CLIMB * seconds)
	drone.speed.y = 0.0
	drone.speed = drone.speed.move_toward(wanted, PUSH * seconds)
	drone.speed.y = climb
	drone.at += drone.speed * seconds
	if Vector2(drone.speed.x, drone.speed.z).length() > 0.8:
		var heading := atan2(drone.speed.x, drone.speed.z)
		drone.facing = rotate_toward(drone.facing, heading, 1.1 * seconds)


func _choose(drone: Drone) -> void:
	drone.hover = _dice.randf_range(1.0, 4.0)
	if drone.is_patrol:
		drone.target = CityLayout.middle(drone.from) + _around(PATROL_REACH)
		return
	var next := drone.to
	drone.to = drone.from
	drone.from = next
	drone.target = CityLayout.middle(next) + _around(24.0)


func _emptiest_layer(is_patrol: bool) -> int:
	var used: Array[int] = []
	used.resize(PATROL_LAYERS if is_patrol else LAYERS)
	used.fill(0)
	for other in drones:
		if other.is_patrol == is_patrol:
			used[roundi((other.high - (PATROL_LOWEST if is_patrol else LOWEST)) / LAYER)] += 1
	return used.find(used.min())


func _around(reach: float) -> Vector3:
	var turn := _dice.randf() * TAU
	return Vector3(cos(turn), 0, sin(turn)) * reach * sqrt(_dice.randf())

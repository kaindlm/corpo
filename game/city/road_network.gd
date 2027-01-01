class_name RoadNetwork
extends RefCounted
## The avenues as a graph that traffic can find its way through, for a city of any size.
## A road is one side of an avenue between two crossings, with three lanes. Roads also lead in
## from the edge of the map and out to it. Traffic keeps to the right.
## Distances along a road are metres from its start, and sideways ones are metres to the right of
## the middle of the avenue.

enum { RIGHT, STRAIGHT, LEFT }

## Half the width of an avenue, which is also from the middle of a crossing to its edge.
const HALF := 17.0
const LANES: Array[float] = [3.5, 7.5, 11.5]
const LONG := CityLayout.DISTRICT - 2 * HALF
## How far the avenues go on past the last crossing, into the smog.
const TO_EDGE := 110.0
## Where the front of a waiting car stands, before the end of its road.
const STOP := 5.4
## Each road beside a district has a garage in the side street halfway along. Cars leave their
## lane at GARAGE_IN and come back to it at GARAGE_OUT.
const GARAGE_IN := LONG / 2 - 13.2
const GARAGE_OUT := LONG / 2 + 13.2
## How far each half of the side street is from its middle, and where cars vanish inside.
const SIDE := 3.2
const INSIDE := 31.0
const FORWARD: Array[Vector3] = [Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD]
const NOWHERE := 1 << 20


class Road:
	var from := -1
	var to := -1
	## Which of FORWARD it runs along.
	var way := 0
	var start := Vector3.ZERO
	var long := LONG
	## The district on its right, if any.
	var district := -1
	var closed := false

	func at(far: float, right: float) -> Vector3:
		return start + FORWARD[way] * far + FORWARD[(way + 1) % 4] * right


## A line that a car follows, as spots forward and to the right of where it begins.
class Path:
	var long := 0.0
	var _spots: PackedVector2Array
	var _far := PackedFloat32Array([0.0])

	func _init(spots: PackedVector2Array) -> void:
		_spots = spots
		for i in spots.size() - 1:
			long += spots[i].distance_to(spots[i + 1])
			_far.append(long)

	## Where the path is after this many metres. It goes straight on beyond its ends.
	func at(far: float) -> Vector2:
		var i := clampi(_far.bsearch(far) - 1, 0, _spots.size() - 2)
		var step := (_spots[i + 1] - _spots[i]).normalized()
		return _spots[i] + step * (far - _far[i])


var roads: Array[Road] = []
## Crossings along each side of the city.
var across: int
var into_garage := Path.new(_garage_way(true))
var out_of_garage := Path.new(_garage_way(false))

var _columns: int
## The roads that arrive at each crossing, by way.
var _arriving: Array[int] = []
## For each goal, how many roads away it is from every road.
var _away := {}
var _turns: Array[Path] = []


func _init(columns: int) -> void:
	_columns = columns
	across = columns + 1
	for crossing in across * across:
		for way in 4:
			_add_road(crossing, _next(crossing, way), way)
	_arriving.resize(across * across * 4)
	_arriving.fill(-1)
	for i in roads.size():
		if roads[i].to >= 0:
			_arriving[roads[i].to * 4 + roads[i].way] = i
	for i in _arriving.size():
		if _arriving[i] < 0:
			_arriving[i] = roads.size()
			_add_road(-1, i >> 2, i & 3)
	for turn: int in [RIGHT, STRAIGHT, LEFT]:
		for lane in LANES:
			_turns.append(Path.new(_turn_way(turn, lane)))


func middle(crossing: int) -> Vector3:
	var half := (across - 1) / 2.0
	return Vector3(crossing % across - half, 0, crossing / across - half) * CityLayout.DISTRICT


## The roads that come in to a crossing, by way.
func arriving(crossing: int, way: int) -> int:
	return _arriving[crossing * 4 + way]


## The road that a turn leads to.
func after(road: int, turn: int) -> int:
	var on := roads[road]
	return on.to * 4 + way_after(on.way, turn)


static func way_after(way: int, turn: int) -> int:
	return (way + [1, 0, 3][turn]) % 4


## The path across a crossing for a turn from a lane into the same lane.
func turn_path(turn: int, lane: int) -> Path:
	return _turns[turn * LANES.size() + lane]


## The road along one side of a district. Side 1 and 2 are the ones that face the camera.
func beside(district: int, side: int) -> int:
	var row := district / _columns
	var column := district % _columns
	var corner: Vector2i = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)][side]
	return ((row + corner.y) * across + column + corner.x) * 4 + side


func set_closed(road: int, on: bool) -> void:
	if roads[road].closed != on:
		roads[road].closed = on
		_away.clear()


## The turn at the end of a road that leads to the goal soonest, or -1 when all are closed.
## allowed holds the turns to choose from.
func best_turn(road: int, goal: int, allowed: Array) -> int:
	var away: PackedInt32Array = _distances(goal)
	var best := -1
	var least := NOWHERE + 1
	for turn: int in allowed:
		var next := after(road, turn)
		if not roads[next].closed and away[next] < least:
			least = away[next]
			best = turn
	return best


func distance(road: int, goal: int) -> int:
	return _distances(goal)[road]


## Roads that lead off the map, and those that lead in.
func ways_out() -> Array[int]:
	var found: Array[int] = []
	for i in roads.size():
		if roads[i].to < 0:
			found.append(i)
	return found


func ways_in() -> Array[int]:
	var found: Array[int] = []
	for i in roads.size():
		if roads[i].from < 0:
			found.append(i)
	return found


func _distances(goal: int) -> PackedInt32Array:
	if goal in _away:
		return _away[goal]
	var away := PackedInt32Array()
	away.resize(roads.size())
	away.fill(NOWHERE)
	away[goal] = 0
	var open: Array[int] = [goal]
	while open:
		var road: int = open.pop_front()
		var crossing := roads[road].from
		if crossing < 0:
			continue
		for way in 4:
			# Nobody turns round on the spot.
			if way == (roads[road].way + 2) % 4:
				continue
			var before := arriving(crossing, way)
			if away[before] == NOWHERE and not roads[before].closed:
				away[before] = away[road] + 1
				open.append(before)
	_away[goal] = away
	return away


func _next(crossing: int, way: int) -> int:
	var spot := Vector2i(crossing % across, crossing / across)
	spot += Vector2i(roundi(FORWARD[way].x), roundi(FORWARD[way].z))
	if not Rect2i(0, 0, across, across).has_point(spot):
		return -1
	return spot.y * across + spot.x


func _add_road(from: int, to: int, way: int) -> void:
	var road := Road.new()
	road.from = from
	road.to = to
	road.way = way
	if from >= 0:
		road.start = middle(from) + FORWARD[way] * HALF
	else:
		road.start = middle(to) - FORWARD[way] * (HALF + TO_EDGE)
	if from < 0 or to < 0:
		road.long = TO_EDGE
	else:
		for district in _columns * _columns:
			if beside(district, way) == roads.size():
				road.district = district
	roads.append(road)


static func _turn_way(turn: int, lane: float) -> PackedVector2Array:
	var from := Vector2(0, lane)
	if turn == STRAIGHT:
		return PackedVector2Array([from, Vector2(2 * HALF, lane)])
	if turn == RIGHT:
		return _bend(from, Vector2(HALF - lane, lane), Vector2(HALF - lane, HALF))
	return _bend(from, Vector2(HALF + lane, lane), Vector2(HALF + lane, -HALF))


## From the lane beside the curb to inside the garage, or back out. Both are measured from where
## the path begins on the road.
static func _garage_way(is_in: bool) -> PackedVector2Array:
	var lane := LANES[-1]
	if is_in:
		var in_at := LONG / 2 - SIDE - GARAGE_IN
		var way := _bend(Vector2(0, lane), Vector2(in_at, lane), Vector2(in_at, lane + 10.0))
		way.append(Vector2(in_at, INSIDE))
		return way
	var back := GARAGE_OUT - LONG / 2 - SIDE
	var out := _bend(Vector2(0, lane + 10.0), Vector2(0, lane), Vector2(back, lane))
	out.insert(0, Vector2(0, INSIDE))
	return out


static func _bend(from: Vector2, corner: Vector2, to: Vector2) -> PackedVector2Array:
	var spots := PackedVector2Array()
	for i in 13:
		spots.append(
			from.bezier_interpolate(from.lerp(corner, 0.6), to.lerp(corner, 0.6), to, i / 12.0)
		)
	return spots

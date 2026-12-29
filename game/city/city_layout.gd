class_name CityLayout
extends RefCounted
## Where everything stands. The city is a grid of blocks. Each district is two by two of them,
## with an avenue on every side.

## Metres from one street to the next inside a district.
const BLOCK := 46.0
## Blocks along each side of a district.
const ACROSS := 2
## Extra metres between districts, which turn the street there into an avenue.
const GAP := 21.0
## From the middle of one district to the next.
const DISTRICT := BLOCK * ACROSS + GAP
## From the middle of a district to its curb, and to the middle of the avenue around it.
const CURB := 41.6
const AVENUE := DISTRICT / 2


## The middle of a district on the ground.
static func middle(index: int) -> Vector3:
	var row := floori(float(index) / Rules.COLUMNS)
	return Vector3((index % Rules.COLUMNS - 1) * DISTRICT, 0, (row - 1) * DISTRICT)


## The corner of one of a district's blocks, from its middle. The last block is the one nearest
## to the camera.
static func block_corner(part: int) -> Vector3:
	return Vector3(part % ACROSS - 1, 0, floori(float(part) / ACROSS) - 1) * BLOCK


static func district_at(ground: Vector3) -> int:
	var spot := Vector2(ground.x, ground.z) / DISTRICT + Vector2.ONE * 1.5
	var cell := Vector2i(floori(spot.x), floori(spot.y))
	if not Rect2i(0, 0, Rules.COLUMNS, Rules.COLUMNS).has_point(cell):
		return -1
	return cell.y * Rules.COLUMNS + cell.x


## The way along the avenues from in front of one district to beside another. It keeps to the
## sides that face the camera.
static func route(from: int, to: int, aside: float) -> PackedVector3Array:
	var start := middle(from)
	var end := middle(to)
	var row := start.z + aside
	var column := end.x + aside
	return PackedVector3Array(
		[
			Vector3(start.x + BLOCK / 2, 0, row),
			Vector3(column, 0, row),
			Vector3(column, 0, end.z + (aside if end.z > start.z else BLOCK / 2)),
		]
	)

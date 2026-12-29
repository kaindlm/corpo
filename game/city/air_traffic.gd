class_name AirTraffic
extends Node3D
## Each corp's advertising blimp, drones that carry samples from its clinics to its other
## districts, and patrol drones from its security districts.

const Shaders := preload("gritty_shaders.gd")
const SAMPLES := Color(0.1, 1.0, 0.7)
const PATROL := Color(0.15, 0.4, 1.0)
const DRONE_SPEED := 14.0
const DRONE_HEIGHT := 62.0
const PATROL_HEIGHT := 46.0
const MOST_DRONES := 40
## Metres between drones on one path, from a district of level 1.
const DRONE_GAP := 75.0
const DRONE_SIZE := 1.5

var materials: Array[ShaderMaterial] = []
var blimps: Array[Blimp] = []

var _drones := Convoys.new(Vehicles.drone(), MOST_DRONES, DRONE_SPEED)


func _init(surfaces: CitySurfaces) -> void:
	materials.append_array(_drones.materials)
	_drones.scale = Vector3.ONE
	add_child(_drones)
	for i in 2:
		blimps.append(Blimp.new(surfaces, i))
		add_child(blimps[-1])


func show_state(state: GameState) -> void:
	for blimp in blimps:
		blimp.show_state(state)
	_drones.clear()
	for district in state.districts:
		if district.owner == District.NOBODY or district.anger >= Rules.STRIKE:
			continue
		if district.industry == "clinic":
			for other in state.districts:
				if other.owner == district.owner and other != district:
					var path := _flight(district.index, other.index)
					_drones.add(path, DRONE_GAP / district.level, SAMPLES)
		elif district.industry == "security":
			_add_patrol(state, district)


func drones() -> int:
	return _drones.count()


## Patrols circle the district itself and those next door that it protects.
func _add_patrol(state: GameState, district: District) -> void:
	for index: int in [district.index] + Rules.neighbors(district.index):
		if state.districts[index].owner != district.owner:
			continue
		var path := PackedVector3Array()
		for i in 13:
			var turn := TAU * i / 12.0
			var around := Vector3(cos(turn), 0, sin(turn)) * 34.0
			path.append(CityLayout.middle(index) + around + Vector3.UP * PATROL_HEIGHT)
		_drones.add(path, DRONE_GAP * 3.0 / district.level, PATROL)


static func _flight(from: int, to: int) -> PackedVector3Array:
	var start := CityLayout.middle(from) + Vector3(CityLayout.BLOCK, 0, CityLayout.BLOCK) / 2
	var end := CityLayout.middle(to)
	var path := PackedVector3Array()
	for i in 9:
		var share := i / 8.0
		var high := lerpf(30.0, DRONE_HEIGHT, sin(share * PI))
		path.append(start.lerp(end, share) + Vector3.UP * high)
	return path

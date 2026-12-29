class_name StreetTraffic
extends Node3D
## Cars around every district, more of them where it earns more, and trucks that carry
## materials from a corp's factories to its other districts.

const Shaders := preload("gritty_shaders.gd")
const MOST_CARS := 44
## Cars around a district that earns nothing, and how many more for each million it earns.
const FEWEST_CARS := 6
const CARS_PER_MILLION := 1.1
## How far the two lanes are from the middle of a district.
const LANES: Array[float] = [45.0, 49.0]
const TRUCK_LANE := 53.0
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
## Which kind of car comes after which, over and over.
const ORDER: Array[String] = ["sedan", "taxi", "wedge", "sedan", "van", "sedan", "taxi", "wedge"]
const GOODS := Color(1.0, 0.42, 0.08)
const TRUCK_SPEED := 9.0
## Metres between trucks from a factory of level 1. A bigger one sends them closer together.
const TRUCK_GAP := 60.0
const MOST_TRUCKS := 60

var materials: Array[ShaderMaterial] = []

var _near := {
	"sedan": Vehicles.sedan(),
	"taxi": Vehicles.taxi(),
	"wedge": Vehicles.wedge(),
	"van": Vehicles.van(),
}
var _far := Vehicles.far_car()
var _cars := {}
var _under := MultiMesh.new()
var _trucks := Convoys.new(Vehicles.truck(), MOST_TRUCKS, TRUCK_SPEED)


func _init() -> void:
	var paint := Shaders.make(Vehicles.SHADER)
	var on_road := Shaders.make(Vehicles.ON_ROAD)
	for material: ShaderMaterial in [paint, on_road]:
		material.set_shader_parameter("circles", 1.0)
		materials.append(material)
	for kind: String in _near:
		_cars[kind] = MultiMesh.new()
		_add_shown(_cars[kind], _far, paint)
	_add_shown(_under, Vehicles.on_road(Vehicles.CAR, 1.95), on_road)
	_trucks.add_shade(Vehicles.on_road(Vehicles.TRUCK, 2.6))
	materials.append_array(_trucks.materials)
	add_child(_trucks)


func show_state(state: GameState) -> void:
	for cars: MultiMesh in _cars.values() + [_under]:
		cars.visible_instance_count = 0
	for district in state.districts:
		for i in cars_for(state, district):
			_add_car(district.index, i)
	_trucks.clear()
	for factory in state.districts:
		if factory.industry != "factory" or factory.owner == District.NOBODY:
			continue
		if factory.anger >= Rules.STRIKE:
			continue
		for other in state.districts:
			if other.owner == factory.owner and other != factory:
				var path := CityLayout.route(factory.index, other.index, TRUCK_LANE)
				_trucks.add(path, TRUCK_GAP / factory.level, GOODS)


## Swaps the cars for simpler ones, for when the camera is far away.
func show_far(on: bool) -> void:
	for kind: String in _cars:
		var wanted: ArrayMesh = _far if on else _near[kind]
		if _cars[kind].mesh != wanted:
			_cars[kind].mesh = wanted


func trucks() -> int:
	return _trucks.count()


## How many cars drive now, all kinds together.
func cars() -> int:
	return _under.visible_instance_count


static func cars_for(state: GameState, district: District) -> int:
	if district.is_vacant() or district.anger >= Rules.STRIKE:
		return FEWEST_CARS
	var earned := Economy.income(state, district)
	return clampi(FEWEST_CARS + roundi(earned * CARS_PER_MILLION), FEWEST_CARS, MOST_CARS)


## Every car keeps its place, kind and color when others join or leave.
func _add_car(district: int, number: int) -> void:
	var pick := number + district * 3
	var kind := ORDER[pick % ORDER.size()]
	var color := TAXI
	if kind == "van":
		color = VAN_COLORS[district % VAN_COLORS.size()]
	elif kind == "wedge":
		color = WEDGE_COLORS[(pick / ORDER.size() + district) % WEDGE_COLORS.size()]
	elif kind == "sedan":
		color = CAR_COLORS[(number * 5 + district) % CAR_COLORS.size()]
	# Cars in one lane keep one speed, so they never drive through each other. The steps
	# spread them out however few of them show.
	var lane := number % LANES.size()
	var start := fposmod(number * 0.381966 + district * 0.17, 1.0)
	var custom := Color(start, 7.0 + 2.5 * lane, LANES[lane], 0)
	for list: MultiMesh in [_cars[kind], _under]:
		var at := list.visible_instance_count
		list.set_instance_transform(at, Transform3D(Basis(), CityLayout.middle(district)))
		list.set_instance_color(at, color)
		list.set_instance_custom_data(at, custom)
		list.visible_instance_count = at + 1


func _add_shown(cars: MultiMesh, mesh: ArrayMesh, material: ShaderMaterial) -> void:
	cars.transform_format = MultiMesh.TRANSFORM_3D
	cars.use_colors = true
	cars.use_custom_data = true
	cars.mesh = mesh
	cars.instance_count = MOST_CARS * Rules.DISTRICTS
	cars.visible_instance_count = 0
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = cars
	shown.material_override = material
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shown.custom_aabb = AABB(Vector3(-180, 0, -180), Vector3(360, 5, 360))
	add_child(shown)

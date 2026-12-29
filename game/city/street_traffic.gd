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
const CAR_COLORS: Array[Color] = [
	Color(0.35, 0.35, 0.37),
	Color(0.12, 0.12, 0.14),
	Color(0.4, 0.07, 0.05),
	Color(0.08, 0.15, 0.28),
	Color(0.42, 0.4, 0.34),
]
const GOODS := Color(1.0, 0.42, 0.08)
const TRUCK_SPEED := 9.0
## Metres between trucks from a factory of level 1. A bigger one sends them closer together.
const TRUCK_GAP := 60.0
const MOST_TRUCKS := 60

var materials: Array[ShaderMaterial] = []

var _cars: Array[MultiMesh] = []
var _trucks := Convoys.new(Vehicles.truck(), MOST_TRUCKS, TRUCK_SPEED)


func _init() -> void:
	var paint := Shaders.make(Vehicles.SHADER)
	paint.set_shader_parameter("circles", 1.0)
	materials.append(paint)
	var dice := RandomNumberGenerator.new()
	dice.seed = 4
	var car := Vehicles.car()
	for i in Rules.DISTRICTS:
		_cars.append(_add_cars(car, paint, dice))
		get_child(-1).position = CityLayout.middle(i)
	materials.append(_trucks.material)
	add_child(_trucks)


func show_state(state: GameState) -> void:
	for district in state.districts:
		_cars[district.index].visible_instance_count = cars_for(state, district)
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


func trucks() -> int:
	return _trucks.count()


static func cars_for(state: GameState, district: District) -> int:
	if district.is_vacant() or district.anger >= Rules.STRIKE:
		return FEWEST_CARS
	var earned := Economy.income(state, district)
	return clampi(FEWEST_CARS + roundi(earned * CARS_PER_MILLION), FEWEST_CARS, MOST_CARS)


func _add_cars(car: ArrayMesh, paint: ShaderMaterial, dice: RandomNumberGenerator) -> MultiMesh:
	var cars := MultiMesh.new()
	cars.transform_format = MultiMesh.TRANSFORM_3D
	cars.use_colors = true
	cars.use_custom_data = true
	cars.mesh = car
	cars.instance_count = MOST_CARS
	for i in MOST_CARS:
		# Cars in one lane keep one speed, so they never drive through each other. The steps
		# spread them out however few of them show.
		var lane := i % LANES.size()
		var start := fposmod(i * 0.381966 + dice.randf() * 0.01, 1.0)
		cars.set_instance_transform(i, Transform3D())
		cars.set_instance_color(i, CAR_COLORS[dice.randi() % CAR_COLORS.size()])
		cars.set_instance_custom_data(i, Color(start, 7.0 + 2.5 * lane, LANES[lane], 0))
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = cars
	shown.material_override = paint
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shown.custom_aabb = AABB(Vector3(-56, 0, -56), Vector3(112, 5, 112))
	add_child(shown)
	return cars

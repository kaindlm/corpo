class_name StreetTraffic
extends Node3D
## Draws the traffic that TrafficFlow moves, with the traffic lights and the garages it uses.

const Shaders := preload("gritty_shaders.gd")
const LifeShaders := preload("street_life_shaders.gd")
const MOST := TrafficFlow.MOST_IN_ALL + TrafficFlow.MOST_TRUCKS + 8
const GO := Color(0.1, 1.0, 0.35)
const WAIT := Color(1.0, 0.1, 0.06)
const CONCRETE := Color(0.4, 0.39, 0.37)
## How far the masts stand from the middle of the avenue.
const MAST_AT := 16.4
## Flashing cars at once.
const SIRENS := 3
## Everything in the city, so that no part disappears while the camera moves.
const REACH := AABB(Vector3(-320, 0, -320), Vector3(640, 20, 640))

var materials: Array[ShaderMaterial] = []
var flow := TrafficFlow.new(Rules.COLUMNS)

var _paint := Shaders.make(Vehicles.SHADER)
var _near := {
	"sedan": Vehicles.sedan(),
	"taxi": Vehicles.taxi(),
	"wedge": Vehicles.wedge(),
	"van": Vehicles.van(),
	"truck": Vehicles.truck(),
	"police": Vehicles.police(),
	"ambulance": Vehicles.ambulance(),
}
var _far := Vehicles.far_car()
var _cars := {}
var _under: MultiMesh
var _under_trucks: MultiMesh
var _lights: MultiMesh
var _garages: MultiMesh
var _sirens: Array[MeshInstance3D] = []


func _init() -> void:
	var on_road := Shaders.make(Vehicles.ON_ROAD)
	materials = [_paint, on_road]
	for kind: String in _near:
		_cars[kind] = add_many(_near[kind], _paint, MOST)
	_under = add_many(Vehicles.on_road(4.6, 1.95), on_road, MOST)
	_under_trucks = add_many(Vehicles.on_road(11.4, 2.6), on_road, TrafficFlow.MOST_TRUCKS)
	_garages = add_many(Vehicles.garage(), _paint, Rules.DISTRICTS * 4)
	_add_lights()
	for i in SIRENS:
		var flash := Shaders.make(LifeShaders.FLASH)
		flash.set_shader_parameter("seed", i * 0.3)
		materials.append(flash)
		_sirens.append(BlockView.make_sprite(Vector3.ZERO, Vector2(13, 12), flash))
		add_child(_sirens[-1])


func _process(delta: float) -> void:
	flow.step(delta)
	_draw()


func show_state(state: GameState, is_new := true) -> void:
	flow.show_state(state, is_new)
	_show_garages()
	_draw()


## Swaps the cars for simpler ones, for when the camera is far away.
func show_far(on: bool) -> void:
	for kind: String in _cars:
		var wanted: ArrayMesh = _far if on and kind != "truck" else _near[kind]
		if _cars[kind].mesh != wanted:
			_cars[kind].mesh = wanted


func trucks() -> int:
	return _cars["truck"].visible_instance_count


## How many vehicles drive now, trucks included.
func cars() -> int:
	return flow.sim.cars.size()


## Many copies of one model, which all_at then places.
func add_many(mesh: Mesh, material: ShaderMaterial, most: int) -> MultiMesh:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = mesh
	many.instance_count = most
	many.visible_instance_count = 0
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = many
	shown.material_override = material
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shown.custom_aabb = REACH
	add_child(shown)
	return many


static func put(many: MultiMesh, at: Transform3D, color := Color.WHITE) -> void:
	var i := many.visible_instance_count
	many.set_instance_transform(i, at)
	many.set_instance_color(i, color)
	many.visible_instance_count = i + 1


func _draw() -> void:
	for many: MultiMesh in _cars.values() + [_under, _under_trucks]:
		many.visible_instance_count = 0
	var flashing := 0
	for car in flow.sim.cars:
		var spot := flow.sim.spot(car)
		var color := car.color
		# The shader shows brake lights when the alpha is 2.
		color.a = 2.0 if car.braking else 1.0
		put(_cars[car.kind], spot, color)
		put(_under_trucks if car.kind == "truck" else _under, spot)
		if car.is_urgent and car.kind != "wedge" and flashing < SIRENS:
			_sirens[flashing].position = spot.origin + Vector3.UP * 1.8
			flashing += 1
	for i in SIRENS:
		_sirens[i].visible = i < flashing
	var at := 0
	for crossing in flow.sim.crossings.size():
		for way in 4:
			var is_green := flow.sim.is_green(crossing, way)
			_lights.set_instance_color(at, GO if is_green else WAIT)
			at += 1


func _show_garages() -> void:
	var net := flow.sim.net
	_garages.visible_instance_count = 0
	for district in Rules.DISTRICTS:
		if not flow.is_settled(district):
			continue
		for side in 4:
			var road := net.roads[net.beside(district, side)]
			var out := RoadNetwork.FORWARD[(side + 3) % 4]
			var turned := Basis(Vector3.UP, atan2(out.x, out.z))
			put(_garages, Transform3D(turned, road.at(RoadNetwork.LONG / 2, 30.5)), CONCRETE)


func _add_lights() -> void:
	var net := flow.sim.net
	_lights = add_many(Vehicles.signal_mast(), _paint, flow.sim.crossings.size() * 4)
	for crossing in flow.sim.crossings.size():
		for way in 4:
			var road := net.roads[net.arriving(crossing, way)]
			var ahead := RoadNetwork.FORWARD[way]
			var turned := Basis(Vector3.UP, atan2(ahead.x, ahead.z))
			put(_lights, Transform3D(turned, road.at(road.long - 5.0, MAST_AT)), WAIT)

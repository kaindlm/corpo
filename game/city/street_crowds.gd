class_name StreetCrowds
extends Node3D
## What the mood of a district looks like in its streets. Angry people close an avenue with
## barriers, signs and banners while the police watch, and on strike they close two and light
## fires. Where people are calm, they hold a street market. The traffic finds another way.

const Shaders := preload("gritty_shaders.gd")
const Life := preload("street_life_shaders.gd")
const Crowd := preload("crowd_shader.gd")
const SIGNS := "res://assets/city/street/protest_signs.jpg"
## The sides of a district that face the camera. Strikes need both.
const SIDES: Array[int] = [2, 1]
## People are at ease from this much anger down.
const CALM := 15
const ARRIVE_SECONDS := 6.0
const SIGN_COUNT := 12
const BANNER_COUNT := 3
const PROTESTERS := 90
const GUESTS := 34
const STALLS := 5
const COATS: Array[Color] = [
	Color(0.16, 0.16, 0.18),
	Color(0.3, 0.22, 0.15),
	Color(0.18, 0.24, 0.34),
	Color(0.4, 0.36, 0.3),
	Color(0.5, 0.14, 0.1),
	Color(0.5, 0.42, 0.14),
	Color(0.2, 0.34, 0.24),
]
const AWNINGS: Array[Color] = [
	Color(0.75, 0.2, 0.12), Color(0.12, 0.45, 0.42), Color(0.8, 0.55, 0.12)
]
const CONCRETE := Color(0.5, 0.48, 0.44)


## One gathering on one road. It waits for the road to empty before it takes it.
class Gathering:
	var road: int
	var is_protest: bool
	var group: Node3D
	var people: MultiMeshInstance3D
	var wanted := true
	var arrived := 0.0


var _surfaces: CitySurfaces
var _flow: TrafficFlow
var _gatherings: Array[Gathering] = []
var _people := Shaders.make(Crowd.CODE)
var _banner := Shaders.make(Crowd.BANNER)
var _paint := Shaders.make(Vehicles.SHADER)
var _protester := _make_person(false)
var _guest := _make_person(true)


func _init(flow: TrafficFlow, surfaces: CitySurfaces) -> void:
	_surfaces = surfaces
	_flow = flow
	for material: ShaderMaterial in [_people, _banner]:
		material.set_shader_parameter("signs", load(SIGNS))
	for material: ShaderMaterial in [_people, _banner, _paint]:
		_surfaces.adopt(material)


## Which sides of a district are closed by a protest.
static func closed_sides(district: District) -> Array[int]:
	if district.is_vacant() or district.anger < Rules.PROTEST:
		return []
	return SIDES if district.anger >= Rules.STRIKE else SIDES.slice(0, 1)


static func has_market(district: District) -> bool:
	return not district.is_vacant() and district.anger <= CALM


## is_new says that this is another game than before, which opens with its crowds in place.
func show_state(state: GameState, is_new: bool) -> void:
	if is_new:
		for gathering in _gatherings:
			gathering.group.queue_free()
		_gatherings.clear()
	for gathering in _gatherings:
		gathering.wanted = false
	for district in state.districts:
		for side in closed_sides(district):
			_want(_flow.sim.net.beside(district.index, side), true)
		if has_market(district):
			_want(_flow.sim.net.beside(district.index, SIDES[0]), false)
	_update_roads()
	if is_new:
		for gathering in _gatherings:
			gathering.arrived = 1.0
	_process(0.0)


func _process(delta: float) -> void:
	for i in range(_gatherings.size() - 1, -1, -1):
		var gathering := _gatherings[i]
		var may_come := not gathering.is_protest or _flow.sim.is_empty(gathering.road)
		if gathering.wanted and (gathering.arrived > 0.0 or may_come):
			gathering.arrived = minf(gathering.arrived + delta / ARRIVE_SECONDS, 1.0)
		elif not gathering.wanted:
			gathering.arrived -= delta / ARRIVE_SECONDS
			if gathering.arrived <= 0.0:
				gathering.group.queue_free()
				_gatherings.remove_at(i)
				_update_roads()
				continue
		gathering.group.visible = gathering.arrived > 0.0
		gathering.people.set_instance_shader_parameter("arrived", gathering.arrived)


## How many protests or markets there are, counting those still on their way.
func count(is_protest: bool) -> int:
	return _gatherings.reduce(
		func(sum: int, one: Gathering) -> int:
			return sum + int(one.wanted and one.is_protest == is_protest),
		0
	)


func _want(road: int, is_protest: bool) -> void:
	for gathering in _gatherings:
		if gathering.road == road and gathering.is_protest == is_protest:
			gathering.wanted = true
			return
	var made := Gathering.new()
	made.road = road
	made.is_protest = is_protest
	made.group = Node3D.new()
	# In here, X runs along the road the way traffic drives, and Z to the right, to the curb.
	var ahead := RoadNetwork.FORWARD[_flow.sim.net.roads[road].way]
	made.group.transform = Transform3D(
		Basis(ahead, Vector3.UP, ahead.cross(Vector3.UP)), _flow.sim.net.roads[road].start
	)
	add_child(made.group)
	made.people = _add_protest(made.group, road) if is_protest else _add_market(made.group, road)
	_gatherings.append(made)


func _update_roads() -> void:
	var closed := {}
	for gathering in _gatherings:
		if gathering.is_protest:
			closed[gathering.road] = true
	for road in _flow.sim.net.roads.size():
		_flow.sim.close(road, road in closed)
	_flow.replan()


func _add_protest(group: Node3D, road: int) -> MultiMeshInstance3D:
	var dice := RandomNumberGenerator.new()
	dice.seed = road
	_add_mesh(group, _make_barriers(dice), _paint, CONCRETE)
	_add_mesh(group, _make_banner(road % BANNER_COUNT), _banner)
	for i in 2:
		var turned := Basis(Vector3.UP, PI / 2 + [0.5, -0.45][i])
		var at := Vector3(75.0 + i * 0.6, 0, [5.6, 11.2][i])
		_add_mesh(group, Vehicles.police(), _paint, TrafficFlow.POLICE, Transform3D(turned, at))
	_add_flash(group, Vector3(75.3, 2.0, 8.4), 0.1)
	for i in 2:
		_add_fire(group, Vector3([17.0, 64.0][i], 0, [5.0, 12.0][i]), i)
	var spots: Array[Transform3D] = []
	var numbers: Array[Color] = []
	for i in PROTESTERS:
		# They stand closest together behind their banner.
		var along := clampf(dice.randfn(39.5, 11.0), 12.0, 66.0)
		var at := Vector3(along, 0, dice.randf_range(3.4, 14.6))
		if Vector2(at.x - 17, at.z - 5).length() < 2 or Vector2(at.x - 64, at.z - 12).length() < 2:
			at.x = 39.5
		spots.append(_facing_camera(group, at, dice.randf_range(-0.55, 0.55)))
		var which := i % SIGN_COUNT if dice.randf() < 0.5 else -1
		numbers.append(_number(group, dice, which, 16.0))
	# A line of officers between them and the cars.
	var officers := spots.size()
	for i in 7:
		var turned := Basis(Vector3.UP, -PI / 2)
		spots.append(Transform3D(turned, Vector3(70.5, 0, 3.6 + i * 1.7)))
		numbers.append(Color(0.9 + i * 0.001, -2, 0, 0))
	var people := _add_people(group, _protester, spots, numbers, dice)
	for i in range(officers, spots.size()):
		people.multimesh.set_instance_color(i, Color(0.05, 0.08, 0.2))
	return people


## Stalls along the curb, in the strip where nobody drives, with lamps strung over them.
func _add_market(group: Node3D, road: int) -> MultiMeshInstance3D:
	var dice := RandomNumberGenerator.new()
	dice.seed = road
	var spots: Array[Transform3D] = []
	var numbers: Array[Color] = []
	for i in STALLS:
		var along := 8.0 + i * 5.2 + (28.0 if i > 2 else 0.0)
		var stall := Transform3D(Basis(Vector3.UP, PI), Vector3(along, 0, 15.9))
		_add_mesh(group, _make_stall(), _paint, AWNINGS[(i + road) % AWNINGS.size()], stall)
		var glow := Vector3(along, 2.4, 15.0)
		group.add_child(BlockView.make_halo(glow, Vector2(9, 7), Color(0.16, 0.1, 0.04)))
	for i in GUESTS:
		var along := 6.0 + dice.randf() * 14.5 + (39.0 if dice.randf() < 0.45 else 0.0)
		var at := Vector3(along, 0, dice.randf_range(17.6, 19.6))
		if i % 4 == 0:
			at.z = 14.5
		spots.append(_facing_camera(group, at, dice.randf_range(-2.5, 2.5)))
		numbers.append(_number(group, dice, 0 if i % 5 == 1 else -1, 4.0))
	var people := _add_people(group, _guest, spots, numbers, dice)
	people.set_instance_shader_parameter("mood", 0.45)
	return people


func _add_people(
	group: Node3D,
	mesh: ArrayMesh,
	spots: Array[Transform3D],
	numbers: Array[Color],
	dice: RandomNumberGenerator
) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = mesh
	many.instance_count = spots.size()
	for i in spots.size():
		many.set_instance_transform(i, spots[i])
		many.set_instance_color(i, COATS[dice.randi() % COATS.size()])
		many.set_instance_custom_data(i, numbers[i])
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = many
	shown.material_override = _people
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	group.add_child(shown)
	return shown


## What sets a person apart, with the way to where they come from: the pavement.
static func _number(group: Node3D, dice: RandomNumberGenerator, which: int, far: float) -> Color:
	var from := group.basis.z * far
	return Color(dice.randf(), which, from.x, from.z)


## Turned to the camera, so that the signs can be read.
static func _facing_camera(group: Node3D, at: Vector3, off: float) -> Transform3D:
	var wanted := Basis(Vector3.UP, PI / 4 + off)
	return Transform3D(group.basis.inverse() * wanted, at)


func _add_mesh(
	group: Node3D,
	mesh: Mesh,
	material: ShaderMaterial,
	color := Color.WHITE,
	at := Transform3D.IDENTITY
) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = mesh
	many.instance_count = 1
	many.set_instance_transform(0, at)
	many.set_instance_color(0, color)
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = many
	shown.material_override = material
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	group.add_child(shown)


func _add_flash(group: Node3D, at: Vector3, number: float) -> void:
	var flash := Shaders.make(Life.FLASH)
	flash.set_shader_parameter("seed", number)
	group.add_child(BlockView.make_sprite(at, Vector2(13, 12), flash))
	_surfaces.adopt(flash)


func _add_fire(group: Node3D, at: Vector3, number: int) -> void:
	for kind: Array in [[Life.FLAME, Vector2(1.5, 2.4), 1.9], [Life.FIRELIGHT, Vector2(9, 8), 1.4]]:
		var material := Shaders.make(kind[0])
		material.set_shader_parameter("seed", number * 0.4)
		group.add_child(BlockView.make_sprite(at + Vector3.UP * kind[2], kind[1], material))
		_surfaces.adopt(material)


## Rows of barriers across both ends, with tires, pallets and two oil drums between them.
static func _make_barriers(dice: RandomNumberGenerator) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for along: float in [8.0, 72.3]:
		for i in 5:
			var at := Vector3(along + dice.randf_range(-0.3, 0.3), 0, 3.3 + i * 2.5)
			Vehicles.add_box(tool, Vector3(0.7, 0.3, 2.2), at + Vector3.UP * 0.15, Vehicles.PAINT)
			Vehicles.add_box(tool, Vector3(0.34, 0.95, 2.2), at + Vector3.UP * 0.6, Vehicles.PAINT)
			Vehicles.add_box(tool, Vector3(0.38, 0.2, 2.0), at + Vector3.UP * 0.8, Vehicles.TAIL)
			Vehicles.add_box(tool, Vector3(0.18, 0.2, 0.18), at + Vector3.UP * 1.2, Vehicles.LAMP)
	for i in 16:
		var at := Vector3(10.2 + dice.randf() * 2.4, 0.2 + (i % 3) * 0.3, 3.0 + dice.randf() * 11.5)
		var size := Vector3(0.9, 0.28, 0.9) if i % 2 else Vector3(1.3, 0.16, 1.0)
		Vehicles.add_box(tool, size, at, Vehicles.DARK if i % 2 else Vehicles.PAINT)
	for at: Vector3 in [Vector3(17, 0.5, 5), Vector3(64, 0.5, 12)]:
		Vehicles.add_box(tool, Vector3(0.8, 1.0, 0.8), at, Vehicles.METAL)
	tool.index()
	return tool.commit()


## Held up by two poles over the middle of the crowd, leaning back for those who look down.
static func _make_banner(which: int) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const PIECES := 12
	# The crowd stands on the side of the district that the camera sees from outside.
	for i in PIECES:
		for spot: Vector2i in [
			Vector2i(0, 0),
			Vector2i(1, 0),
			Vector2i(1, 1),
			Vector2i(0, 0),
			Vector2i(1, 1),
			Vector2i(0, 1)
		]:
			var share := (i + spot.x) / float(PIECES)
			tool.set_uv(Vector2(1.0 - share, (3.0 + which + spot.y) / 6.0))
			tool.set_normal(Vector3.FORWARD)
			var high := 5.0 - spot.y * 2.6
			tool.add_vertex(Vector3(33.0 + share * 13.0, high, 3.0 + (high - 2.4) * 0.45))
	return tool.commit()


static func _make_stall() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	Vehicles.add_box(tool, Vector3(3.2, 0.9, 1.0), Vector3(0, 0.45, 0.3), Vehicles.METAL)
	for i in 6:
		var part := Vehicles.LAMP if i % 3 == 1 else Vehicles.PAINT
		Vehicles.add_box(tool, Vector3(0.36, 0.2, 0.5), Vector3(-1.25 + i * 0.5, 1.0, 0.3), part)
	for x: float in [-1.6, 1.6]:
		for z: float in [-0.8, 0.9]:
			Vehicles.add_box(tool, Vector3(0.09, 2.4, 0.09), Vector3(x, 1.2, z), Vehicles.METAL)
	for i in 7:
		var part := Vehicles.PAINT if i % 2 == 0 else Vehicles.METAL
		var at := Vector3(-1.56 + i * 0.52, 2.45, 0.1)
		Vehicles.add_box(tool, Vector3(0.52, 0.12, 2.3), at, part)
	for i in 9:
		var at := Vector3(-2.6 + i * 0.65, 3.0 - 0.25 * sin(i * PI / 8.0), 1.4)
		Vehicles.add_box(tool, Vector3(0.16, 0.16, 0.16), at, Vehicles.LAMP)
	tool.index()
	return tool.commit()


## A person holding up a sign on a stick, or a balloon on a string.
static func _make_person(with_balloon: bool) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_uv2(Vector2.ZERO)
	for side: float in [-1.0, 1.0]:
		StreetLife.add_tube(
			tool, 3.0 if side < 0 else 4.0, side * 0.1, [[0.08, 0.0], [0.1, 0.85]], 4
		)
	StreetLife.add_tube(tool, 1.0, 0.0, [[0.25, 0.6], [0.2, 0.95], [0.26, 1.35], [0.08, 1.5]], 6)
	StreetLife.add_tube(tool, 0.0, 0.0, [[0.06, 1.46], [0.13, 1.62], [0.0, 1.8]], 6)
	if with_balloon:
		StreetLife.add_tube(tool, 2.0, 0.3, [[0.02, 1.1], [0.02, 2.5]], 3)
		StreetLife.add_tube(
			tool, 6.0, 0.3, [[0.02, 2.5], [0.3, 2.8], [0.36, 3.1], [0.2, 3.4], [0.0, 3.46]], 8
		)
	else:
		StreetLife.add_tube(tool, 7.0, 0.3, [[0.07, 1.2], [0.05, 1.75]], 4)
		StreetLife.add_tube(tool, 2.0, 0.3, [[0.035, 1.3], [0.035, 2.9]], 3)
		# The sign leans back a little, because the map is seen from above.
		for spot: Vector2 in [
			Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)
		]:
			tool.set_normal(Vector3.BACK)
			tool.set_uv(Vector2(5, 0))
			tool.set_uv2(spot)
			var high := (0.5 - spot.y) * 1.25
			tool.add_vertex(Vector3(0.3 + (spot.x - 0.5) * 1.25, 2.95 + high, 0.06 - high * 0.5))
	tool.index()
	return tool.commit()

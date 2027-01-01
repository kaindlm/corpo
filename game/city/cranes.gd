class_name Cranes
extends MultiMeshInstance3D
## A tower crane over every district where something is being built. It swings slowly.

const Shaders := preload("gritty_shaders.gd")
const YELLOW := Color(0.9, 0.58, 0.08)
## On the corner nearest to the camera, from the middle of the district.
const AT := Vector3(35.5, 0, 35.5)
const HIGH := 40.0

var material := Shaders.make(Vehicles.SHADER)

var _districts: Array[int] = []
var _clock := 0.0


func _init() -> void:
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = _make_crane()
	multimesh.instance_count = Rules.DISTRICTS
	multimesh.visible_instance_count = 0
	custom_aabb = StreetTraffic.REACH.expand(Vector3(0, 60, 0))


func _process(delta: float) -> void:
	_clock += delta
	for i in _districts.size():
		# It rests at either end of its swing.
		var swing := clampf(1.6 * sin(_clock * 0.16 + _districts[i] * 1.7), -1.0, 1.0)
		var turned := Basis(Vector3.UP, PI * 1.25 + swing * 0.8)
		multimesh.set_instance_transform(
			i, Transform3D(turned, CityLayout.middle(_districts[i]) + AT)
		)


func show_state(state: GameState) -> void:
	_districts.clear()
	for district in state.districts:
		if district.building > 0:
			_districts.append(district.index)
	multimesh.visible_instance_count = _districts.size()
	for i in _districts.size():
		multimesh.set_instance_color(i, YELLOW)
	_process(0.0)


func count() -> int:
	return _districts.size()


## The arm points along +Z.
static func _make_crane() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	Vehicles.add_box(tool, Vector3(3.4, 0.8, 3.4), Vector3(0, 0.4, 0), Vehicles.METAL)
	for x: float in [-0.7, 0.7]:
		for z: float in [-0.7, 0.7]:
			var leg := Vector3(0.22, HIGH, 0.22)
			Vehicles.add_box(tool, leg, Vector3(x, HIGH / 2, z), Vehicles.PAINT)
	for i in 20:
		var ring := Vector3(1.6, 0.16, 1.6)
		Vehicles.add_box(tool, ring, Vector3(0, 1.0 + i * 2.0, 0), Vehicles.PAINT)
	Vehicles.add_box(tool, Vector3(1.8, 2.0, 2.0), Vector3(1.2, HIGH - 1.4, 0.8), Vehicles.GLASS)
	Vehicles.add_box(tool, Vector3(0.4, 6.0, 0.4), Vector3(0, HIGH + 3.0, 0), Vehicles.PAINT)
	for x: float in [-0.6, 0.6]:
		var rail := Vector3(0.2, 0.2, 42.0)
		Vehicles.add_box(tool, rail, Vector3(x, HIGH + 0.2, 10.0), Vehicles.PAINT)
	Vehicles.add_box(tool, Vector3(0.2, 0.2, 40.0), Vector3(0, HIGH + 1.5, 10.0), Vehicles.PAINT)
	for i in 14:
		var strut := Vector3(1.4, 0.14, 0.14)
		Vehicles.add_box(tool, strut, Vector3(0, HIGH + 0.2, -9.5 + i * 3.0), Vehicles.PAINT)
		var post := Vector3(0.12, 1.3, 0.12)
		Vehicles.add_box(tool, post, Vector3(0, HIGH + 0.85, -9.5 + i * 3.0), Vehicles.PAINT)
	Vehicles.add_box(tool, Vector3(2.2, 2.6, 3.0), Vector3(0, HIGH - 0.8, -9.0), Vehicles.METAL)
	Vehicles.add_box(tool, Vector3(0.1, 22.0, 0.1), Vector3(0, HIGH - 11.0, 22.0), Vehicles.DARK)
	Vehicles.add_box(tool, Vector3(3.0, 0.5, 1.4), Vector3(0, HIGH - 22.0, 22.0), Vehicles.METAL)
	for z: float in [0.0, 31.0]:
		var lamp := Vector3(0.5, 0.5, 0.5)
		var high := HIGH + (6.2 if z == 0.0 else 1.8)
		Vehicles.add_box(tool, lamp, Vector3(0, high, z), Vehicles.TAIL)
	tool.index()
	return tool.commit()

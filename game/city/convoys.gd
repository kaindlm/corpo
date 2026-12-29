class_name Convoys
extends MultiMeshInstance3D
## Vehicles that follow each other along a few paths, all drawn together. They grow out of the
## start of their path and shrink into its end.

const Shaders := preload("gritty_shaders.gd")
const FADE := 8.0

var materials: Array[ShaderMaterial] = [Shaders.make(Vehicles.SHADER)]

var _speed: float
var _shade: MultiMesh
var _paths: Array[PackedVector3Array] = []
## For each vehicle: its path, how far along it is, and how long the path is.
var _riders: Array[Array] = []


func _init(model: ArrayMesh, most: int, speed: float) -> void:
	_speed = speed
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = model
	multimesh.instance_count = most
	multimesh.visible_instance_count = 0
	material_override = materials[0]
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-200, 0, -200), Vector3(400, 150, 400))


func _process(delta: float) -> void:
	for i in _riders.size():
		var rider := _riders[i]
		rider[1] = fposmod(rider[1] + _speed * delta, rider[2])
		var spot := spot_on(_paths[rider[0]], rider[1], rider[2])
		multimesh.set_instance_transform(i, spot)
		if _shade:
			_shade.set_instance_transform(i, spot)


## Draws this mesh flat on the road under each vehicle.
func add_shade(mesh: ArrayMesh) -> void:
	_shade = MultiMesh.new()
	_shade.transform_format = MultiMesh.TRANSFORM_3D
	_shade.mesh = mesh
	_shade.instance_count = multimesh.instance_count
	_shade.visible_instance_count = 0
	materials.append(Shaders.make(Vehicles.ON_ROAD))
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = _shade
	shown.material_override = materials[-1]
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shown.custom_aabb = custom_aabb
	add_child(shown)


func clear() -> void:
	_paths.clear()
	_riders.clear()
	_show_count()


## Fills a path with vehicles, this many metres apart.
func add(path: PackedVector3Array, gap: float, color: Color) -> void:
	var long := 0.0
	for i in path.size() - 1:
		long += path[i].distance_to(path[i + 1])
	_paths.append(path)
	for i in maxi(roundi(long / gap), 1):
		if _riders.size() == multimesh.instance_count:
			break
		multimesh.set_instance_color(_riders.size(), color)
		_riders.append([_paths.size() - 1, fmod((i + 0.5) * gap, long), long])
	_show_count()
	_process(0.0)


func _show_count() -> void:
	multimesh.visible_instance_count = _riders.size()
	if _shade:
		_shade.visible_instance_count = _riders.size()


func count() -> int:
	return _riders.size()


static func spot_on(path: PackedVector3Array, far: float, long: float) -> Transform3D:
	var size := clampf(minf(far, long - far) / FADE, 0.01, 1.0)
	for i in path.size() - 1:
		var step := path[i + 1] - path[i]
		if far <= step.length() or i == path.size() - 2:
			var turn := Basis(Vector3.UP, atan2(step.x, step.z)).scaled(Vector3.ONE * size)
			return Transform3D(turn, path[i] + step.normalized() * far)
		far -= step.length()
	return Transform3D()

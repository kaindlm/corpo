class_name MainBuilding
extends Node3D
## The building that shows the industry of a district. It stands on one of the district's blocks
## and grows with each level.

const FOLDER := "res://assets/city/buildings/"
const MODELS := {
	"power": "power_plant",
	"factory": "factory",
	"clinic": "tolerable",
	"media": "autoplay",
	"security": "softglove",
}
const WITHOUT_ADS: Array[String] = ["power_plant", "factory"]
## The models stand on a lot of 21 metres. At this scale the lot fills a whole block.
const LOT_SCALE := 1.75
## The size of the building at each level of the district.
const SIZES: Array[float] = [0.0, 1.15, 1.35, 1.55, 1.75]
const MIDDLE := Vector3(CityLayout.BLOCK / 2, 0, CityLayout.BLOCK / 2)
const GROW_TIME := 0.8

var _surfaces: CitySurfaces
var _model := ""
var _level := 0
var _building := Node3D.new()
var _halos := Node3D.new()
var _paving: MeshInstance3D
var _near: MeshInstance3D
var _far: MeshInstance3D
var _is_far := true


func _init(surfaces: CitySurfaces) -> void:
	_surfaces = surfaces
	_building.position = MIDDLE
	add_child(_building)
	_building.add_child(_halos)


## An industry without a building of its own hides this one.
func show_industry(industry: String, level: int) -> void:
	var model: String = MODELS.get(industry, "")
	visible = model != ""
	if model == _model and level == _level:
		return
	var is_new := model != _model
	var is_change := _level > 0 and is_inside_tree()
	_level = level
	if is_new:
		_build(model)
	if model.is_empty():
		return
	var size := Vector3.ONE * SIZES[level]
	if is_change:
		if is_new:
			_building.scale = Vector3(size.x, 0.05, size.z)
		var tween := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween.tween_property(_building, "scale", size, GROW_TIME)
	else:
		_building.scale = size


## The middle of the block it stands on, for a district of the map.
static func middle_in(district: int) -> Vector3:
	return CityLayout.middle(district) + CityLayout.block_corner(DistrictView.FRONT) + MIDDLE


func show_far(on: bool) -> void:
	_is_far = on
	if _near:
		_near.visible = not on
		_far.visible = on


func set_lit(share: float) -> void:
	_halos.visible = share > 0.5
	for shown: MeshInstance3D in _building.find_children("*", "MeshInstance3D", false, false):
		shown.set_instance_shader_parameter("lit", share)


func model() -> String:
	return _model


## How high the building is now.
func height() -> float:
	return _near.mesh.get_aabb().end.y * SIZES[_level] if _near else 0.0


func _build(which: String) -> void:
	_model = which
	for old in _building.get_children():
		if old != _halos:
			old.free()
	for old in _halos.get_children():
		old.free()
	if _paving:
		_paving.free()
		_paving = null
	_near = null
	_far = null
	if which.is_empty():
		return
	_paving = _shown("paving")
	_paving.position = MIDDLE * (1.0 - LOT_SCALE)
	_paving.scale = Vector3(LOT_SCALE, 1.0, LOT_SCALE)
	add_child(_paving)
	_near = _shown("solid")
	_far = _shown("far")
	var below := _shown("far")
	below.scale.y = -1
	below.layers = BlockView.MIRROR_LAYER
	for shown: MeshInstance3D in [_near, _far, below]:
		shown.position = -MIDDLE
		_building.add_child(shown)
	for spot: Array in _near.mesh.get_meta("halos", []):
		var at := Vector3(spot[0], spot[1], spot[2]) - MIDDLE
		var tint := Color(spot[5], spot[6], spot[7])
		_halos.add_child(BlockView.make_halo(at, Vector2(spot[3], spot[4]), tint))
	show_far(_is_far)


func _shown(part: String) -> MeshInstance3D:
	var mesh: ArrayMesh = load("%s%s_%s.res" % [FOLDER, _model, part])
	var shown := MeshInstance3D.new()
	shown.mesh = mesh
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var materials := _surfaces.dress(mesh, "middle", _model)
	for i in materials.size():
		shown.set_surface_override_material(i, materials[i])
	return shown

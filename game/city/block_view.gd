class_name BlockView
extends Node3D
## One city block: its buildings, their simpler version for the zoomed-out view, the pavement and
## the glow around its lights.

const Shaders := preload("gritty_shaders.gd")
const Mood := preload("gritty_mood.gd")
const MIRROR_LAYER := 2
const RISE_TIME := 0.5
## Every look has a flat pavement around it. This one has nothing else, so it stands in for a lot.
const EMPTY_LOT := "slums"

var _surfaces: CitySurfaces
var _is_mirrored: bool
var _look := ""
var _corp := ""
var _page := 0
var _buildings := Node3D.new()
var _halos := Node3D.new()
var _near: MeshInstance3D
var _far: MeshInstance3D
var _below: MeshInstance3D
var _paving: MeshInstance3D
var _is_far := true
var _lit := 1.0


func _init(surfaces: CitySurfaces, is_mirrored := true) -> void:
	_surfaces = surfaces
	_is_mirrored = is_mirrored
	add_child(_buildings)
	_buildings.add_child(_halos)


## An empty look is a lot without buildings. page picks which ads hang there.
func show_look(level: String, look: String, corp := "", page := 0) -> void:
	if look == _look and corp == _corp and page == _page and _paving:
		return
	var is_change := _paving != null and look != _look
	_look = look
	_corp = corp
	_page = page
	for old: Node in [_near, _far, _paving]:
		if old:
			old.free()
	_near = null
	_far = null
	_below = null
	for old in _buildings.get_children():
		if old != _halos:
			old.free()
	var ground := look if look else EMPTY_LOT
	_paving = _shown(ground, "paving", level)
	add_child(_paving)
	if look:
		_near = _shown(look, "solid", level)
		_far = _shown(look, "far", level)
		_buildings.add_child(_near)
		_buildings.add_child(_far)
		if _is_mirrored:
			# A wet street hides small details, so its reflection always uses the simpler version.
			_below = _shown(look, "far", level)
			_below.scale.y = -1
			_below.layers = MIRROR_LAYER
			_buildings.add_child(_below)
	_show_halos(level)
	show_far(_is_far)
	set_lit(_lit)
	if is_change and is_inside_tree():
		_buildings.scale.y = 0.05
		var tween := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween.tween_property(_buildings, "scale:y", 1.0, RISE_TIME)


## Swaps the buildings for their simpler version, for when the camera is far away.
func show_far(on: bool) -> void:
	_is_far = on
	if _near:
		_near.visible = not on
		_far.visible = on
	if _below:
		# From far away, only the reflections of the main buildings can be made out.
		_below.visible = not on


## From 0, a blackout, to 1.
func set_lit(share: float) -> void:
	_lit = share
	_halos.visible = share > 0.5
	for shown in find_children("*", "MeshInstance3D", true, false):
		if shown.get_parent() != _halos:
			shown.set_instance_shader_parameter("lit", share)


func look() -> String:
	return _look


func _shown(which: String, part: String, level: String) -> MeshInstance3D:
	var mesh: ArrayMesh = load("%s%s_%s.res" % [BlockLooks.FOLDER, which, part])
	var shown := MeshInstance3D.new()
	shown.mesh = mesh
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var materials := _surfaces.dress(mesh, level, _corp, _page)
	for i in materials.size():
		shown.set_surface_override_material(i, materials[i])
	return shown


func _show_halos(level: String) -> void:
	for old in _halos.get_children():
		old.free()
	if _look.is_empty() or not _is_mirrored:
		return
	if _look == level:
		for spot: Array in Mood.HALOS[level]:
			_add_halo(spot[0], spot[1], spot[2])
		return
	for spot: Array in _near.mesh.get_meta("halos"):
		var at := Vector3(spot[0], spot[1], spot[2])
		_add_halo(at, Vector2(spot[3], spot[4]), Color(spot[5], spot[6], spot[7]))


func _add_halo(at: Vector3, size: Vector2, tint: Color) -> void:
	_halos.add_child(make_halo(at, size, tint))


## A soft glow that always faces the camera.
static func make_halo(at: Vector3, size: Vector2, tint: Color) -> MeshInstance3D:
	var material := Shaders.make(Shaders.GLOW)
	material.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
	return make_sprite(at, size, material)


static func make_sprite(at: Vector3, size: Vector2, material: ShaderMaterial) -> MeshInstance3D:
	var sprite := MeshInstance3D.new()
	sprite.mesh = QuadMesh.new()
	sprite.scale = Vector3(size.x, size.y, 1)
	sprite.position = at
	sprite.material_override = material
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.custom_aabb = AABB(-Vector3.ONE, Vector3.ONE * 2)
	return sprite

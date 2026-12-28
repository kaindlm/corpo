class_name DistrictView
extends Node3D
## Shows one district: its buildings, the owner's color and the owner's ads.

const MODELS := "res://assets/models/districts/%s.glb"
const ADS := "res://assets/ads/%s_%s.png"
const NOBODY_COLOR := Color(0.62, 0.6, 0.72)
const CORP_COLORS := {"lagoon": Color(1.0, 0.25, 0.75), "bridge": Color(0.1, 0.8, 1.0)}
const FACADE_GLOW := 1.5
const LAMP_GLOW := 1.6
const RISE_TIME := 0.5

static var _shared := {}

var _model_name := ""
var _buildings: MeshInstance3D
var _plot := MeshInstance3D.new()
var _facade: StandardMaterial3D
var _lamp := StandardMaterial3D.new()
var _neon := StandardMaterial3D.new()
var _ad := ShaderMaterial.new()
var _outline := ShaderMaterial.new()


func _init() -> void:
	_facade = _facade_material()
	_lamp.albedo_color = Color(0.5, 0.3, 0.15)
	_lamp.emission_enabled = true
	_lamp.emission = Color(1.0, 0.68, 0.36)
	_neon.emission_enabled = true
	_neon.emission_energy_multiplier = 2.2
	_ad.shader = preload("res://game/city/ad.gdshader")
	_outline.shader = preload("res://game/city/plot.gdshader")
	var plane := PlaneMesh.new()
	plane.size = Vector2(6, 6)
	_plot.mesh = plane
	_plot.material_override = _outline
	_plot.position.y = 0.02
	add_child(_plot)


func show_district(state: GameState, district: District) -> void:
	var corp := "nobody" if district.owner < 0 else state.corps[district.owner].id
	var color := color_of(state, district.owner)
	_show_model("lot" if district.is_vacant() else "%s_%d" % [district.industry, district.level])
	# Strikes turn the lights off.
	var working := district.anger < Rules.STRIKE
	_facade.emission_energy_multiplier = FACADE_GLOW if working else 0.1
	_lamp.emission_energy_multiplier = LAMP_GLOW if working else 0.1
	_neon.albedo_color = color
	_neon.emission = color
	_neon.emission_energy_multiplier = 0.5 if district.owner < 0 else 2.2
	_outline.set_shader_parameter("owner", color)
	_outline.set_shader_parameter("strength", 0.3 if district.owner < 0 else 0.9)
	var product := "lot" if district.is_vacant() else district.industry
	_ad.set_shader_parameter("ad", load(ADS % [corp, product]))
	_ad.set_shader_parameter("brightness", 0.8 if district.owner < 0 else 1.25)


func set_selected(selected: bool) -> void:
	_outline.set_shader_parameter("selected", 1.0 if selected else 0.0)


static func color_of(state: GameState, owner_index: int) -> Color:
	return NOBODY_COLOR if owner_index < 0 else CORP_COLORS[state.corps[owner_index].id]


func _show_model(model_name: String) -> void:
	if model_name == _model_name:
		return
	var is_change := not _model_name.is_empty()
	_model_name = model_name
	if _buildings:
		_buildings.queue_free()
	var scene: Node3D = load(MODELS % model_name).instantiate()
	_buildings = scene.find_children("*", "MeshInstance3D", true, false)[0]
	_buildings.owner = null
	_buildings.get_parent().remove_child(_buildings)
	scene.free()
	add_child(_buildings)
	for i in _buildings.mesh.get_surface_count():
		var slot := _buildings.mesh.surface_get_material(i).resource_name
		_buildings.set_surface_override_material(i, _material(slot))
	if is_change and is_inside_tree():
		_buildings.scale.y = 0.05
		var tween := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween.tween_property(_buildings, "scale:y", 1.0, RISE_TIME)


func _material(slot: String) -> Material:
	match slot:
		"Facade":
			return _facade
		"Lamp":
			return _lamp
		"Neon":
			return _neon
		"Ad":
			return _ad
	return _plain(slot)


## Unlit materials are the same everywhere, so every district shares them.
static func _plain(slot: String) -> Material:
	if not _shared.has(slot):
		var looks := {
			"Concrete": [Color(0.33, 0.31, 0.36), 0.85, 0.0],
			"Steel": [Color(0.36, 0.38, 0.45), 0.45, 0.4],
			"Rust": [Color(0.5, 0.27, 0.18), 0.9, 0.0],
		}
		var material := StandardMaterial3D.new()
		material.albedo_color = looks[slot][0]
		material.roughness = looks[slot][1]
		material.metallic = looks[slot][2]
		_shared[slot] = material
	return _shared[slot]


static func _facade_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_texture = preload("res://assets/textures/facade_color.png")
	material.emission_enabled = true
	material.emission_texture = preload("res://assets/textures/facade_glow.png")
	material.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	material.emission = Color.WHITE
	material.roughness_texture = preload("res://assets/textures/facade_rough.png")
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return material

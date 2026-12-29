class_name DistrictView
extends Node3D
## Shows one district: buildings for its income level, the owner's ads and color, and the police
## when people protest. Its corner is at the origin.

const NOBODY_COLOR := Color(0.62, 0.6, 0.72)
const CORP_COLORS := {"lagoon": Color(1.0, 0.25, 0.75), "bridge": Color(0.1, 0.8, 1.0)}
## How bright a district on strike is.
const STRIKE_LIGHT := 0.12
const OUTLINE_SIZE := 55.0

var block: BlockView

var _surfaces: CitySurfaces
var _outline := ShaderMaterial.new()
var _police: StreetLife


func _init(surfaces: CitySurfaces) -> void:
	_surfaces = surfaces
	block = BlockView.new(surfaces)
	add_child(block)
	_outline.shader = preload("res://game/city/plot.gdshader")
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * OUTLINE_SIZE
	var plot := MeshInstance3D.new()
	plot.mesh = plane
	plot.material_override = _outline
	plot.position = Vector3(CityView.BLOCK / 2, 0.3, CityView.BLOCK / 2)
	plot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plot)


func show_district(state: GameState, district: District) -> void:
	var corp := "" if district.owner < 0 else state.corps[district.owner].id
	var look := "" if district.is_vacant() else BlockLooks.look_for(district)
	block.show_look(BlockLooks.level_for(district), look, corp)
	# Strikes turn the lights off.
	block.set_lit(1.0 if district.anger < Rules.STRIKE else STRIKE_LIGHT)
	_show_police(district.anger >= Rules.PROTEST and not district.is_vacant())
	_outline.set_shader_parameter("owner", color_of(state, district.owner))
	_outline.set_shader_parameter("strength", 0.3 if district.owner < 0 else 0.9)


func set_selected(selected: bool) -> void:
	_outline.set_shader_parameter("selected", 1.0 if selected else 0.0)


func has_police() -> bool:
	return _police != null and _police.visible


static func color_of(state: GameState, owner_index: int) -> Color:
	return NOBODY_COLOR if owner_index < 0 else CORP_COLORS[state.corps[owner_index].id]


func _show_police(on: bool) -> void:
	if on and _police == null:
		_police = StreetLife.new()
		_police.add_event("police", _surfaces.dress.bind("middle"))
		for material in _police.materials:
			_surfaces.adopt(material)
		add_child(_police)
	if _police:
		_police.visible = on

class_name DistrictView
extends Node3D
## Shows one district: a main building for its industry, homes for its income level, the owner's
## ads and color, and the police when people protest. Its middle is at the origin.

const NOBODY_COLOR := Color(0.62, 0.6, 0.72)
const CORP_COLORS := {"lagoon": Color(1.0, 0.25, 0.75), "bridge": Color(0.1, 0.8, 1.0)}
## How bright a district on strike is.
const STRIKE_LIGHT := 0.12
const OUTLINE_SIZE := 110.0
const BLOCKS := CityLayout.ACROSS * CityLayout.ACROSS
## The block nearest to the camera, where the main building stands.
const FRONT := BLOCKS - 1

var homes: Array[BlockView] = []
var main_building: MainBuilding

var _surfaces: CitySurfaces
var _outline := ShaderMaterial.new()
var _police: StreetLife
var _lit := 1.0


func _init(surfaces: CitySurfaces) -> void:
	_surfaces = surfaces
	for part in BLOCKS:
		var block := BlockView.new(surfaces)
		block.position = CityLayout.block_corner(part)
		homes.append(block)
		add_child(block)
	main_building = MainBuilding.new(surfaces)
	main_building.position = CityLayout.block_corner(FRONT)
	add_child(main_building)
	_outline.shader = preload("res://game/city/plot.gdshader")
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * OUTLINE_SIZE
	var plot := MeshInstance3D.new()
	plot.mesh = plane
	plot.material_override = _outline
	plot.position = Vector3(0, 0.3, 0)
	plot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plot)


func show_district(state: GameState, district: District) -> void:
	var corp := "" if district.owner < 0 else state.corps[district.owner].id
	main_building.show_industry(district.industry, district.level)
	for part in BLOCKS:
		var is_taken := part == FRONT and main_building.visible
		homes[part].visible = not is_taken
		if not is_taken:
			var look := "" if district.is_vacant() else BlockLooks.look_for(district, part)
			homes[part].show_look(BlockLooks.level_for(district), look, corp)
	# Strikes turn the lights off.
	_set_lit(1.0 if district.anger < Rules.STRIKE else STRIKE_LIGHT)
	_show_police(district.anger >= Rules.PROTEST and not district.is_vacant())
	_outline.set_shader_parameter("owner", color_of(state, district.owner))
	_outline.set_shader_parameter("strength", 0.3 if district.owner < 0 else 0.9)


func set_selected(selected: bool) -> void:
	_outline.set_shader_parameter("selected", 1.0 if selected else 0.0)


## How bright the district is now.
func lit() -> float:
	return _lit


func show_far(on: bool) -> void:
	for block in homes:
		block.show_far(on)
	main_building.show_far(on)


func has_police() -> bool:
	return _police != null and _police.visible


static func color_of(state: GameState, owner_index: int) -> Color:
	return NOBODY_COLOR if owner_index < 0 else CORP_COLORS[state.corps[owner_index].id]


func _set_lit(share: float) -> void:
	_lit = share
	for block in homes:
		block.set_lit(share)
	main_building.set_lit(share)


func _show_police(on: bool) -> void:
	if on and _police == null:
		_police = StreetLife.new()
		_police.add_event("police", _surfaces.dress.bind("middle"))
		for material in _police.materials:
			_surfaces.adopt(material)
		_police.position = CityLayout.block_corner(FRONT)
		add_child(_police)
	if _police:
		_police.visible = on

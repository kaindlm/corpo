class_name Medians
extends MultiMeshInstance3D
## The raised strips along the middle of the avenues, each with a hedge and a street lamp.
## The road's shader draws the light under the lamps, so LAMP_AT has to match it.

const Shaders := preload("gritty_shaders.gd")
const LONG := 23.0
const WIDE := 2.2
## How far the middle of a strip is from the middle of the district beside it.
const LAMP_AT := 23.0
## Districts in each direction from the middle one that have medians around them.
const REACH := 2
const CONCRETE := Color(0.5, 0.49, 0.46)

var material := Shaders.make(Vehicles.SHADER)


func _init() -> void:
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = _make_strip()
	var spots: Array[Transform3D] = []
	for avenue in range(-REACH, REACH):
		var across := (avenue + 0.5) * CityLayout.DISTRICT
		for district in range(-REACH, REACH + 1):
			for side: float in [-LAMP_AT, LAMP_AT]:
				var along := district * CityLayout.DISTRICT + side
				spots.append(Transform3D(Basis(), Vector3(across, 0, along)))
				var turned := Basis(Vector3.UP, PI / 2)
				spots.append(Transform3D(turned, Vector3(along, 0, across)))
	multimesh.instance_count = spots.size()
	for i in spots.size():
		multimesh.set_instance_transform(i, spots[i])
		multimesh.set_instance_color(i, CONCRETE)


## The strip runs along Z.
static func _make_strip() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	Vehicles.add_box(tool, Vector3(WIDE, 0.3, LONG), Vector3(0, 0.15, 0), Vehicles.PAINT)
	for end: float in [-1.0, 1.0]:
		var hedge := Vector3(WIDE - 0.8, 0.8, LONG / 2 - 2.2)
		var at := Vector3(0, 0.6, end * (LONG / 4 + 0.2))
		Vehicles.add_box(tool, hedge, at, Vehicles.LEAF)
		var post := Vector3(0.3, 0.9, 0.3)
		Vehicles.add_box(tool, post, Vector3(0, 0.7, end * (LONG / 2 - 0.5)), Vehicles.PAINT)
		var arm := Vector3(2.6, 0.14, 0.14)
		Vehicles.add_box(tool, arm, Vector3(end * 1.3, 8.9, 0), Vehicles.METAL)
		var head := Vector3(1.1, 0.16, 0.4)
		Vehicles.add_box(tool, head, Vector3(end * 2.6, 8.92, 0), Vehicles.METAL)
		var lamp := Vector3(1.0, 0.1, 0.34)
		Vehicles.add_box(tool, lamp, Vector3(end * 2.6, 8.8, 0), Vehicles.LAMP)
	Vehicles.add_box(tool, Vector3(0.24, 8.7, 0.24), Vector3(0, 4.6, 0), Vehicles.METAL)
	tool.index()
	return tool.commit()

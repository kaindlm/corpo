class_name StandInBuilding
extends RefCounted
## A building about as heavy as a finished low-poly one, for speed tests only.

const FLOORS := 9
const WINDOWS := 4


static func make_mesh() -> ArrayMesh:
	var walls := SurfaceTool.new()
	var lit := SurfaceTool.new()
	var dark := SurfaceTool.new()
	for tool: SurfaceTool in [walls, lit, dark]:
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_box(walls, Vector3(1, 3, 1), Vector3(0, 1.5, 0))
	_box(walls, Vector3(1.1, 0.12, 1.1), Vector3(0, 3, 0))
	_box(walls, Vector3(0.4, 0.4, 0.4), Vector3(0.2, 3.2, 0.1))
	for floor_index in FLOORS:
		for i in WINDOWS:
			var along := (i - (WINDOWS - 1) / 2.0) * 0.22
			var height := 0.25 + floor_index * 0.31
			var tool := lit if (floor_index * 3 + i * 5) % 7 < 3 else dark
			for side: float in [-0.5, 0.5]:
				_box(tool, Vector3(0.14, 0.2, 0.04), Vector3(along, height, side))
				_box(tool, Vector3(0.04, 0.2, 0.14), Vector3(side, height, along))
	var mesh := walls.commit()
	lit.commit(mesh)
	dark.commit(mesh)
	mesh.surface_set_material(0, _material(Color(0.24, 0.2, 0.42), 0.0))
	mesh.surface_set_material(1, _material(Color(1.0, 0.65, 0.3), 1.0))
	mesh.surface_set_material(2, _material(Color(0.04, 0.05, 0.1), 0.0))
	return mesh


static func triangle_count(mesh: ArrayMesh) -> int:
	var total := 0
	for surface in mesh.get_surface_count():
		var indexes := mesh.surface_get_array_index_len(surface)
		total += (indexes if indexes > 0 else mesh.surface_get_array_len(surface)) / 3
	return total


static func _box(tool: SurfaceTool, size: Vector3, centre: Vector3) -> void:
	var box := BoxMesh.new()
	box.size = size
	tool.append_from(box, 0, Transform3D(Basis.IDENTITY, centre))


static func _material(color: Color, glow: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = glow > 0
	material.emission = color
	material.emission_energy_multiplier = glow
	return material

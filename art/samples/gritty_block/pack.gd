extends SceneTree
## Turns the .bin file of an income level or a company into the three meshes the test app loads,
## and its ads into a smaller image. Run after the script that made it: render.sh pack low

const FOLDER := "res://art/samples/gritty_block/"
## Numbers stored for each corner in the .bin files. See write() in block.py.
const STRIDE := 20
## Roofs, paving and the road are never seen in a reflection, so they are kept apart. The road
## is on its own because copies of the block share it.
const MESHES := {
	"roof": "paving",
	"paving": "paving",
	"flagstone": "paving",
	"grass": "paving",
	"asphalt": "road"
}


func _init() -> void:
	var level := OS.get_cmdline_user_args()[0]
	var event := level in StreetLife.FLASHES
	var file := FileAccess.open(FOLDER + level + ".bin", FileAccess.READ)
	var meshes := {}
	for part: String in ["solid", "paving", "road"]:
		meshes[part] = ArrayMesh.new()
	for i in file.get_32():
		var kind := file.get_buffer(16).get_string_from_ascii()
		var count := file.get_32()
		var data := file.get_buffer(count * STRIDE * 4).to_float32_array()
		_add_surface(meshes["solid" if event else MESHES.get(kind, "solid")], kind, data)
	if event:
		var target := StreetLife.EVENT_FOLDER + level + ".res"
		ResourceSaver.save(meshes.solid, target, ResourceSaver.FLAG_COMPRESS)
		quit()
		return
	if FileAccess.file_exists(FOLDER + level + ".json"):
		var halos: Array = JSON.parse_string(
			FileAccess.get_file_as_string(FOLDER + level + ".json")
		)
		meshes.solid.set_meta("halos", halos)
	for part: String in meshes:
		var path := GrittyBlock.path_to(level) + "_" + part + ".res"
		ResourceSaver.save(meshes[part], path, ResourceSaver.FLAG_COMPRESS)
	var ads := Image.load_from_file(
		ProjectSettings.globalize_path(FOLDER + "textures/%s_ads.png" % level)
	)
	ads.convert(Image.FORMAT_RGB8)
	ads.save_jpg(ProjectSettings.globalize_path(GrittyBlock.path_to(level) + "_ads.jpg"), 0.92)
	print("Packed the block")
	quit()


func _add_surface(mesh: ArrayMesh, kind: String, data: PackedFloat32Array) -> void:
	var count := int(data.size() / float(STRIDE))
	var spots := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var light := PackedByteArray()
	var more := PackedFloat32Array()
	var order := PackedInt32Array()
	for list: Variant in [spots, normals, uvs, colors]:
		list.resize(count)
	light.resize(count * 8)
	for i in count:
		var at := i * STRIDE
		spots[i] = Vector3(data[at], data[at + 1], data[at + 2])
		uvs[i] = Vector2(data[at + 3], data[at + 4])
		normals[i] = Vector3(data[at + 5], data[at + 6], data[at + 7])
		colors[i] = Color(data[at + 8], data[at + 9], data[at + 10], data[at + 11])
		more.append_array(data.slice(at + 12, at + 16))
		for part in 4:
			light.encode_half(i * 8 + part * 2, data[at + 16 + part])
	for i in range(0, count, 4):
		order.append_array([i, i + 2, i + 1, i, i + 3, i + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = spots
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_CUSTOM0] = light
	arrays[Mesh.ARRAY_INDEX] = order
	var format := Mesh.ARRAY_CUSTOM_RGBA_HALF << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	if kind in ["glass", "sign"]:
		arrays[Mesh.ARRAY_CUSTOM1] = more
		format |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, format)
	mesh.surface_set_name(mesh.get_surface_count() - 1, kind)

extends SceneTree
## Turns the .bin file of an income level or a company into the three meshes the test app loads,
## and its ads into a smaller image. Run after the script that made it: render.sh pack low

const FOLDER := "res://art/samples/gritty_block/"
## Numbers stored for each corner in the .bin files. See write() in block.py.
const STRIDE := 20
## The simpler version leaves out everything narrower than this many metres. Lights stay longer.
const FAR_LIMIT := 0.2
const FAR_LIGHT_LIMIT := 0.055
## The part of a block that belongs to it. The samples also have a pole, a few cars and pavement
## further out, where the game has avenues with their own traffic.
const OWN_STREET := Rect2(2.7, 2.7, 40.6, 40.6)
const OWN_PAVING := Rect2(5.0, 5.0, 36.0, 36.0)
## Matt doesn't want power lines in the city. They are the long thin pieces of dark metal above
## this height.
const CABLE_HEIGHT := 5.0
const CABLE_LONG := 1.5
const CABLE_THIN := 0.06
const CABLE_SHADE := 0.06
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
	var home := level
	for known: String in GrittyBlock.SKINS:
		if level in GrittyBlock.SKINS[known]:
			home = known
	var event := level in StreetLife.FLASHES
	var file := FileAccess.open(FOLDER + level + ".bin", FileAccess.READ)
	var meshes := {}
	for part: String in ["solid", "far", "paving", "road"]:
		meshes[part] = ArrayMesh.new()
	for i in file.get_32():
		var kind := file.get_buffer(16).get_string_from_ascii()
		var count := file.get_32()
		var data := file.get_buffer(count * STRIDE * 4).to_float32_array()
		var part: String = "solid" if event else MESHES.get(kind, "solid")
		if home in GrittyBlock.LEVELS and part != "road" and not event:
			data = _own_block(kind, data)
		_add_surface(meshes[part], kind, data)
		if (
			part == "solid"
			and (home in GrittyBlock.LEVELS or level in MainBuilding.MODELS.values())
		):
			_add_surface(meshes.far, kind, _simpler(kind, data))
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
		var is_unused: bool = part == "road" and level in MainBuilding.MODELS.values()
		if meshes[part].get_surface_count() == 0 or is_unused:
			continue
		var path := GrittyBlock.path_to(level) + "_" + part + ".res"
		ResourceSaver.save(meshes[part], path, ResourceSaver.FLAG_COMPRESS)
	if home == level and level not in MainBuilding.WITHOUT_ADS:
		# The ads of the levels, the corps and the main buildings come from art/street/ads.py.
		if not (
			level in GrittyBlock.LEVELS
			or level in CitySurfaces.CORP_ADS.values()
			or level in MainBuilding.MODELS.values()
		):
			_save_ads(level)
	print("Packed the block")
	quit()


## Leaves out what stands beyond the streets around the block, and the power lines.
func _own_block(kind: String, data: PackedFloat32Array) -> PackedFloat32Array:
	var kept := PackedFloat32Array()
	var size := STRIDE * 4
	var own := OWN_PAVING if MESHES.get(kind, "") == "paving" else OWN_STREET
	for i in int(data.size() / float(size)):
		var part := data.slice(i * size, (i + 1) * size)
		var spots: Array[Vector3] = []
		for c in 4:
			var at := c * STRIDE
			spots.append(Vector3(part[at], part[at + 1], part[at + 2]))
		var middle := (spots[0] + spots[1] + spots[2] + spots[3]) / 4.0
		var sides := [spots[0].distance_to(spots[1]), spots[1].distance_to(spots[2])]
		var is_cable: bool = (
			kind == "metal"
			and middle.y > CABLE_HEIGHT
			and sides.min() < CABLE_THIN
			and sides.max() > CABLE_LONG
			and part[8] < CABLE_SHADE
		)
		if own.has_point(Vector2(middle.x, middle.z)) and not is_cable:
			# Long pieces, such as pipes and rails, end where the block does.
			for c in 4:
				for axis: int in [0, 2]:
					var at := c * STRIDE + axis
					part[at] = clampf(part[at], OWN_STREET.position.x, OWN_STREET.end.x)
			kept.append_array(part)
	return kept


## Leaves out narrow things, and draws fewer but larger leaves.
func _simpler(kind: String, data: PackedFloat32Array) -> PackedFloat32Array:
	var kept := PackedFloat32Array()
	var size := STRIDE * 4
	var limit := FAR_LIGHT_LIMIT if kind == "light" else FAR_LIMIT
	for i in int(data.size() / float(size)):
		var part := data.slice(i * size, (i + 1) * size)
		var spots: Array[Vector3] = []
		for c in 4:
			var at := c * STRIDE
			spots.append(Vector3(part[at], part[at + 1], part[at + 2]))
		if kind == "leaf" and spots[0].distance_to(spots[1]) < 0.4:
			if i % 3:
				continue
			var middle := (spots[0] + spots[1] + spots[2] + spots[3]) / 4.0
			for c in 4:
				var spot := middle + (spots[c] - middle) * 1.7
				for axis in 3:
					part[c * STRIDE + axis] = spot[axis]
		else:
			var wide := maxf(spots[0].distance_to(spots[1]), spots[2].distance_to(spots[3]))
			var high := maxf(spots[1].distance_to(spots[2]), spots[3].distance_to(spots[0]))
			if minf(wide, high) < limit:
				continue
		kept.append_array(part)
	return kept


func _save_ads(level: String) -> void:
	var ads := Image.load_from_file(
		ProjectSettings.globalize_path(FOLDER + "textures/%s_ads.png" % level)
	)
	ads.convert(Image.FORMAT_RGB8)
	ads.save_jpg(ProjectSettings.globalize_path(GrittyBlock.ads_path(level)), 0.92)


func _add_surface(mesh: ArrayMesh, kind: String, data: PackedFloat32Array) -> void:
	var count := int(data.size() / float(STRIDE))
	if count == 0:
		return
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

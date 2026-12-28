extends Node3D
## The gritty block: loads block.bin and adds the live effects around it.

const Shaders := preload("shaders.gd")
const View := preload("view.gd")
const ADS := "res://art/samples/city_look/ads.png"
## Numbers stored for each corner in block.bin. See write() in block.py.
const STRIDE := 20
const MIRROR_LAYER := 2
## Seconds for a tall ad to scroll through once, as Matt asked.
const SCROLL_SECONDS := 16.0
const MIRRORED: Array[String] = [
	"concrete", "brick", "plaster", "corrugated", "metal", "cloth", "glass", "light", "sign"
]

var triangles := 0
var spotlight := SpotLight3D.new()
var moon := DirectionalLight3D.new()
var mirror_view := SubViewport.new()
var finish := Shaders.make(Shaders.FINISH)

var _materials: Array[ShaderMaterial] = [finish]


func build() -> void:
	var noise := NoiseTexture2D.new()
	noise.seamless = true
	noise.generate_mipmaps = true
	noise.width = 512
	noise.height = 512
	noise.noise = FastNoiseLite.new()
	noise.noise.frequency = 0.012
	noise.noise.fractal_octaves = 6
	var pools := NoiseTexture2D.new()
	pools.seamless = true
	pools.generate_mipmaps = true
	pools.noise = FastNoiseLite.new()
	pools.noise.seed = 3
	pools.noise.frequency = 0.011
	pools.noise.fractal_octaves = 3
	pools.noise.fractal_gain = 0.35
	var parts := _load_block()
	var above := MeshInstance3D.new()
	var below := MeshInstance3D.new()
	above.mesh = ArrayMesh.new()
	below.mesh = ArrayMesh.new()
	for kind: String in parts:
		var material := _material(kind)
		for shown: MeshInstance3D in [above, below]:
			if shown == below and kind not in MIRRORED:
				continue
			_add_surface(shown.mesh, parts[kind], material)
	below.scale.y = -1
	below.layers = MIRROR_LAYER
	below.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(above)
	add_child(below)
	_mirror()
	_lights()
	_halos()
	_steam()
	for material in _materials:
		material.set_shader_parameter("noise", noise)
		material.set_shader_parameter("pools", pools)


## Moves everything that is alive to this many seconds in.
func show_time(seconds: float) -> void:
	set_all("clock", seconds)
	set_all("scroll", seconds / SCROLL_SECONDS)
	var swing := sin(seconds * 0.5)
	spotlight.look_at_from_position(
		Vector3(46, 40, 52), Vector3(24.0 + 6.0 * swing, 6.0 + 3.0 * cos(seconds * 0.35), 30.0)
	)


func set_all(setting: String, value: float) -> void:
	for material in _materials:
		material.set_shader_parameter(setting, value)


func _load_block() -> Dictionary:
	var file := FileAccess.open(View.FOLDER + "/block.bin", FileAccess.READ)
	var parts := {}
	for i in file.get_32():
		var kind := file.get_buffer(16).get_string_from_ascii()
		var count := file.get_32()
		parts[kind] = file.get_buffer(count * STRIDE * 4).to_float32_array()
	return parts


## Turns one effect off or on, to see what it costs.
func set_effect(effect: String, on: bool) -> void:
	match effect:
		"shadows":
			moon.shadow_enabled = on
			spotlight.shadow_enabled = on
		"reflections":
			var mode := SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
			mirror_view.render_target_update_mode = mode
		"steam and glow":
			for child in get_children():
				if child is MeshInstance3D and child.mesh is QuadMesh:
					child.visible = on


func _add_surface(mesh: ArrayMesh, data: PackedFloat32Array, material: Material) -> void:
	var count := int(data.size() / float(STRIDE))
	var spots := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var light := PackedFloat32Array()
	var more := PackedFloat32Array()
	var order := PackedInt32Array()
	for list: Variant in [spots, normals, uvs, colors]:
		list.resize(count)
	for i in count:
		var at := i * STRIDE
		spots[i] = Vector3(data[at], data[at + 1], data[at + 2])
		uvs[i] = Vector2(data[at + 3], data[at + 4])
		normals[i] = Vector3(data[at + 5], data[at + 6], data[at + 7])
		colors[i] = Color(data[at + 8], data[at + 9], data[at + 10], data[at + 11])
		more.append_array(data.slice(at + 12, at + 16))
		light.append_array(data.slice(at + 16, at + 20))
	for i in range(0, count, 4):
		order.append_array([i, i + 2, i + 1, i, i + 3, i + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = spots
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_CUSTOM0] = light
	arrays[Mesh.ARRAY_CUSTOM1] = more
	arrays[Mesh.ARRAY_INDEX] = order
	var format := (
		(Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		| (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, format)
	mesh.surface_set_material(mesh.get_surface_count() - 1, material)
	triangles += int(count / 2.0)


func _material(kind: String) -> ShaderMaterial:
	var code := Shaders.SURFACE
	if kind in ["asphalt", "paving"]:
		code = Shaders.STREET
	elif kind == "glass":
		code = Shaders.GLASS
	elif kind == "light":
		code = Shaders.LIGHT
	elif kind == "sign":
		code = Shaders.SIGN
	var material := Shaders.make(code)
	if code in [Shaders.SURFACE, Shaders.STREET]:
		for part: String in ["color", "detail"]:
			var path := "%s/textures/%s_%s.jpg" % [View.FOLDER, kind, part]
			material.set_shader_parameter(part + "_map", _load_image(path))
	if kind == "roof":
		material.set_shader_parameter("holds_water", 1.0)
	if code == Shaders.STREET:
		material.set_shader_parameter("mirror", mirror_view.get_texture())
		material.set_shader_parameter("is_road", 1.0 if kind == "asphalt" else 0.0)
	if code == Shaders.SIGN:
		material.set_shader_parameter("ads", _load_image(ADS))
	_materials.append(material)
	return material


static func _load_image(path: String) -> ImageTexture:
	var image := Image.load_from_file(ProjectSettings.globalize_path(path))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


## Draws the upside down copy of the block at half size. The wet street reads that picture.
func _mirror() -> void:
	mirror_view.size = Vector2i(540, 720)
	mirror_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var eye := View.camera()
	eye.cull_mask = MIRROR_LAYER
	eye.environment = Environment.new()
	eye.environment.background_mode = Environment.BG_COLOR
	eye.environment.background_color = Color(0.17, 0.165, 0.15)
	mirror_view.add_child(eye)
	add_child(mirror_view)


func _lights() -> void:
	moon.rotation_degrees = Vector3(-52, 118, 0)
	moon.light_color = Color(0.62, 0.74, 0.85)
	moon.light_energy = 0.3
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 220
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(moon)
	# Lifts the walls that face away from the moon. It casts no shadows, so it costs little.
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-25, 8, 0)
	fill.light_color = Color(0.8, 0.78, 0.72)
	fill.light_energy = 0.2
	fill.light_specular = 0.0
	add_child(fill)
	spotlight.light_color = Color(0.95, 0.97, 1.0)
	spotlight.light_energy = 9.0
	spotlight.spot_range = 90.0
	spotlight.spot_angle = 11.0
	spotlight.spot_attenuation = 0.6
	spotlight.spot_angle_attenuation = 0.7
	spotlight.shadow_enabled = true
	add_child(spotlight)


func _halos() -> void:
	var spots := [
		[Vector3(16.5, 33, 15), Vector2(26, 18), Color(0.012, 0.075, 0.058)],
		[Vector3(24.5, 14, 30), Vector2(20, 34), Color(0.085, 0.018, 0.012)],
		[Vector3(13.5, 14, 41), Vector2(18, 32), Color(0.05, 0.016, 0.036)],
		[Vector3(31, 3, 31), Vector2(34, 20), Color(0.075, 0.042, 0.018)],
		[Vector3(23, 9, 24.4), Vector2(9, 12), Color(0.01, 0.05, 0.08)],
		[Vector3(37.6, 10.4, 22), Vector2(9, 14), Color(0.01, 0.05, 0.08)],
		[Vector3(40.8, 6.6, 27), Vector2(11, 11), Color(0.16, 0.08, 0.026)],
		[Vector3(40.8, 6.6, 10), Vector2(11, 11), Color(0.16, 0.08, 0.026)],
		[Vector3(9.5, 6.6, 40.8), Vector2(11, 11), Color(0.16, 0.08, 0.026)],
		[Vector3(25.5, 6.6, 40.8), Vector2(11, 11), Color(0.16, 0.08, 0.026)],
	]
	for spot: Array in spots:
		var material := Shaders.make(Shaders.GLOW)
		material.set_shader_parameter("tint", Vector3(spot[2].r, spot[2].g, spot[2].b))
		_sprite(spot[0], spot[1], material)


func _steam() -> void:
	var spots := [
		[Vector3(9, 4.5, 46), Vector2(9, 10), Color(0.22, 0.17, 0.13), 0.55],
		[Vector3(36, 5, 47.5), Vector2(10, 12), Color(0.19, 0.17, 0.15), 0.55],
		[Vector3(47, 4, 33), Vector2(8, 9), Color(0.2, 0.16, 0.12), 0.5],
		[Vector3(26, 5, 29), Vector2(6, 8), Color(0.36, 0.17, 0.10), 0.5],
		[Vector3(33, 4.5, 34), Vector2(5, 7), Color(0.34, 0.23, 0.13), 0.45],
		[Vector3(17, 31, 29), Vector2(8, 11), Color(0.13, 0.13, 0.12), 0.5],
		[Vector3(32, 22, 14), Vector2(8, 11), Color(0.12, 0.13, 0.13), 0.5],
		[Vector3(22.9, 6, 23), Vector2(6, 11), Color(0.10, 0.17, 0.19), 0.5],
	]
	for i in spots.size():
		var material := Shaders.make(Shaders.STEAM)
		var tint: Color = spots[i][2]
		material.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
		material.set_shader_parameter("strength", spots[i][3])
		material.set_shader_parameter("seed", i * 0.37)
		_sprite(spots[i][0], spots[i][1], material)


func _sprite(at: Vector3, size: Vector2, material: ShaderMaterial) -> void:
	var sprite := MeshInstance3D.new()
	sprite.mesh = QuadMesh.new()
	sprite.scale = Vector3(size.x, size.y, 1)
	sprite.position = at
	sprite.material_override = material
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.custom_aabb = AABB(-Vector3.ONE, Vector3.ONE * 2)
	add_child(sprite)
	_materials.append(material)

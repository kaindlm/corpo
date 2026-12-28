class_name GrittyBlock
extends Node3D
## One city block in the realistic look. Its soft light is stored in the meshes, which
## art/samples/gritty_block makes. The smog, rain, steam, shadows and reflections are live.

const FOLDER := "res://game/prototypes/gritty_block/"
const Shaders := preload("gritty_shaders.gd")
const MIRROR_LAYER := 2
const MAIN_LAYER := 1
const PITCH := 46.0
## Seconds for a tall ad to scroll through once, as Matt asked.
const SCROLL_SECONDS := 16.0
## Soft light around the brightest places: where, how big and what color.
const HALOS := [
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
const UPTOWN_HALOS := [
	[Vector3(31, 2, 31), Vector2(34, 20), Color(0.05, 0.036, 0.02)],
	[Vector3(31, 1, 31), Vector2(12, 8), Color(0.012, 0.06, 0.062)],
	[Vector3(15, 18.5, 15), Vector2(30, 14), Color(0.05, 0.034, 0.018)],
	[Vector3(15, 35, 15), Vector2(26, 14), Color(0.035, 0.025, 0.014)],
	[Vector3(12, 18, 29), Vector2(14, 10), Color(0.008, 0.042, 0.045)],
	[Vector3(30, 14, 17), Vector2(20, 12), Color(0.01, 0.034, 0.03)],
	[Vector3(17, 3, 39), Vector2(26, 11), Color(0.055, 0.036, 0.018)],
	[Vector3(39, 3, 15), Vector2(26, 11), Color(0.055, 0.036, 0.018)],
]
const EFFECTS: Array[String] = ["Shadows", "Reflections", "Steam and glow", "Rain and color"]

## Shows the high-income block in place of the run-down one. Set it before calling build.
var high_income := false

var _camera: Camera3D
var _solid: ArrayMesh
var _paving: ArrayMesh
var _road: ArrayMesh
var _moon := DirectionalLight3D.new()
var _spotlight := SpotLight3D.new()
var _mirror_view := SubViewport.new()
var _mirror_camera := Camera3D.new()
var _finish := Shaders.make(Shaders.FINISH)
var _cover := CanvasLayer.new()
var _sprites := Node3D.new()
var _copies := Node3D.new()
var _seconds := 0.0
var _materials: Array[ShaderMaterial] = [_finish]


## Call once, after adding the block to the scene, with the camera that looks at it.
func build(camera: Camera3D) -> void:
	_camera = camera
	_camera.cull_mask = MAIN_LAYER
	var start := FOLDER + ("uptown_" if high_income else "")
	_solid = load(start + "solid.res")
	_paving = load(start + "paving.res")
	_road = load(start + "road.res")
	_mirror()
	var solid := _dress(_solid)
	var paving := _dress(_paving)
	add_child(_copies)
	for i in 9:
		# The first copy is the block itself. The others fill in the city around it.
		var at := Vector3(int(i / 3.0) - 1, 0, i % 3 - 1)
		_copies.add_child(_copy(solid, paving, at * PITCH + Vector3.DOWN * i * 0.01))
	add_child(_shown(_road, _dress(_road)))
	add_child(_sprites)
	_set_mood()
	_lights()
	_add_halos()
	if not high_income:
		_steam()
	_add_cover()
	var noise := _noise(0.012, 6, 0.5)
	var pools := _noise(0.011, 3, 0.35)
	pools.noise.seed = 3
	for material in _materials:
		material.set_shader_parameter("noise", noise)
		material.set_shader_parameter("pools", pools)
	if high_income:
		set_all("wear", 0.12)
		set_all("smog", 0.6)
		set_all("mirrored", _shine())
	show_blocks(1)
	show_time(0.0)


func _process(_delta: float) -> void:
	if not _camera:
		return
	_mirror_camera.global_transform = _camera.global_transform
	_mirror_camera.size = _camera.size
	var wanted := Vector2i(get_viewport().get_visible_rect().size)
	if get_viewport() is Window:
		wanted = (get_viewport() as Window).size
	if _mirror_view.size != wanted / 2:
		_mirror_view.size = wanted / 2


## Shows this many copies of the block, from 1 to 9, to stand in for a bigger city.
func show_blocks(count: int) -> void:
	var order: Array[int] = [4, 1, 3, 0, 5, 7, 2, 6, 8]
	for i in order.size():
		_copies.get_child(order[i]).visible = i < count
	set_all("clear_radius", 22.0 if count == 1 else 70.0)


func set_effect(effect: String, on: bool) -> void:
	match effect:
		"Shadows":
			_moon.shadow_enabled = on
			_spotlight.shadow_enabled = on
		"Reflections":
			var mode := SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
			_mirror_view.render_target_update_mode = mode
			set_all("mirrored", _shine() if on else 0.0)
		"Steam and glow":
			_sprites.visible = on
		"Rain and color":
			_cover.visible = on


## Bright, clean lobbies would wash the street out, so their reflections are toned down.
func _shine() -> float:
	return 0.5 if high_income else 1.0


func triangles() -> int:
	var total := 0
	for mesh: ArrayMesh in [_solid, _paving, _road]:
		for i in mesh.get_surface_count():
			total += int(mesh.surface_get_array_index_len(i) / 3.0)
	return total


## Moves everything that is alive to this many seconds in.
func show_time(seconds: float) -> void:
	_seconds = seconds
	set_all("clock", seconds)
	set_all("scroll", seconds / SCROLL_SECONDS)
	var swing := sin(seconds * 0.5)
	_spotlight.look_at_from_position(
		Vector3(46, 40, 52), Vector3(24.0 + 6.0 * swing, 6.0 + 3.0 * cos(seconds * 0.35), 30.0)
	)


func set_all(setting: String, value: float) -> void:
	for material in _materials:
		material.set_shader_parameter(setting, value)


static func _noise(frequency: float, octaves: int, gain: float) -> NoiseTexture2D:
	var texture := NoiseTexture2D.new()
	texture.seamless = true
	texture.generate_mipmaps = true
	texture.noise = FastNoiseLite.new()
	texture.noise.frequency = frequency
	texture.noise.fractal_octaves = octaves
	texture.noise.fractal_gain = gain
	return texture


func _dress(mesh: ArrayMesh) -> Array[ShaderMaterial]:
	var list: Array[ShaderMaterial] = []
	for i in mesh.get_surface_count():
		list.append(_material(mesh.surface_get_name(i)))
	return list


func _copy(solid: Array[ShaderMaterial], paving: Array[ShaderMaterial], at: Vector3) -> Node3D:
	var copy := Node3D.new()
	copy.position = at
	copy.add_to_group("block_copy")
	copy.add_child(_shown(_solid, solid))
	copy.add_child(_shown(_paving, paving))
	var below := _shown(_solid, solid)
	below.scale.y = -1
	below.layers = MIRROR_LAYER
	below.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	copy.add_child(below)
	return copy


static func _shown(mesh: ArrayMesh, materials: Array[ShaderMaterial]) -> MeshInstance3D:
	var shown := MeshInstance3D.new()
	shown.mesh = mesh
	for i in materials.size():
		shown.set_surface_override_material(i, materials[i])
	return shown


func _material(kind: String) -> ShaderMaterial:
	var code := Shaders.SURFACE
	if kind in ["asphalt", "paving", "flagstone"]:
		code = Shaders.STREET
	elif kind == "glass":
		code = Shaders.GLASS
	elif kind == "light":
		code = Shaders.LIGHT
	elif kind == "sign":
		code = Shaders.SIGN
	elif kind == "water":
		code = Shaders.WATER
	var material := Shaders.make(code)
	if code in [Shaders.SURFACE, Shaders.STREET]:
		for part: String in ["color", "detail"]:
			var surface := "grass" if kind == "leaf" else kind
			var path := FOLDER + "textures/%s_%s.jpg" % [surface, part]
			material.set_shader_parameter(part + "_map", load(path))
	if kind == "roof":
		material.set_shader_parameter("holds_water", 1.0)
	if kind == "steel":
		material.set_shader_parameter("polish", 0.8)
	if code == Shaders.STREET:
		material.set_shader_parameter("mirror", _mirror_view.get_texture())
		material.set_shader_parameter("is_road", 1.0 if kind == "asphalt" else 0.0)
	if code == Shaders.SIGN:
		material.set_shader_parameter(
			"ads", load(FOLDER + ("textures/%sads.jpg" % ("uptown_" if high_income else "")))
		)
	_materials.append(material)
	return material


## Draws the upside down copy of the block at half size. The wet street reads that picture.
func _mirror() -> void:
	_mirror_view.size = Vector2i(540, 720)
	_mirror_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	GrittyView.set_up(_mirror_camera)
	_mirror_camera.cull_mask = MIRROR_LAYER
	_mirror_camera.environment = Environment.new()
	_mirror_camera.environment.background_mode = Environment.BG_COLOR
	_mirror_camera.environment.background_color = Color(0.17, 0.165, 0.15)
	_mirror_view.add_child(_mirror_camera)
	add_child(_mirror_view)


## The rain and the color grading, drawn over the finished picture.
func _add_cover() -> void:
	var sheet := ColorRect.new()
	sheet.material = _finish
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cover.add_child(sheet)
	add_child(_cover)


func _set_mood() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.145, 0.143, 0.13)
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_white = 4.0
	environment.tonemap_exposure = 5.0
	environment.glow_enabled = true
	environment.glow_intensity = 0.55
	environment.glow_bloom = 0.02
	environment.glow_hdr_threshold = 0.95
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)


func _lights() -> void:
	_moon.rotation_degrees = Vector3(-52, 118, 0)
	_moon.light_color = Color(0.62, 0.74, 0.85)
	_moon.light_energy = 0.3
	_moon.shadow_enabled = true
	_moon.directional_shadow_max_distance = 220
	_moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(_moon)
	# Lifts the walls that face away from the moon. It casts no shadows, so it costs little.
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-25, 8, 0)
	fill.light_color = Color(0.8, 0.78, 0.72)
	fill.light_energy = 0.2
	fill.light_specular = 0.0
	add_child(fill)
	_spotlight.light_color = Color(0.95, 0.97, 1.0)
	_spotlight.light_energy = 9.0
	_spotlight.spot_range = 90.0
	_spotlight.spot_angle = 11.0
	_spotlight.spot_attenuation = 0.6
	_spotlight.spot_angle_attenuation = 0.7
	_spotlight.shadow_enabled = true
	_spotlight.visible = not high_income
	add_child(_spotlight)


func _add_halos() -> void:
	var spots := UPTOWN_HALOS if high_income else HALOS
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
	_sprites.add_child(sprite)
	_materials.append(material)

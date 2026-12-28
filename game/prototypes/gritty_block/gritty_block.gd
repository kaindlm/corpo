class_name GrittyBlock
extends Node3D
## One city block in the realistic look. Its soft light is stored in the meshes, which
## art/samples/gritty_block makes. The smog, rain, steam, shadows and reflections are live.

const FOLDER := "res://game/prototypes/gritty_block/"
const Shaders := preload("gritty_shaders.gd")
const Mood := preload("gritty_mood.gd")
const MIRROR_LAYER := 2
const MAIN_LAYER := 1
const PITCH := 46.0
## Seconds for a tall ad to scroll through once, as Matt asked.
const SCROLL_SECONDS := 16.0
## wear is how dirty and broken things are, shine is how strongly the street reflects.
const LEVELS := {
	"high": {"wear": 0.12, "smog": 0.6, "shine": 0.5, "searchlight": false, "exposure": 5.0},
	"high_middle":
	{"wear": 0.25, "smog": 0.65, "shine": 0.6, "searchlight": false, "exposure": 5.0},
	"middle": {"wear": 0.42, "smog": 0.8, "shine": 0.7, "searchlight": false, "exposure": 5.0},
	"low_middle": {"wear": 0.8, "smog": 0.95, "shine": 0.9, "searchlight": false, "exposure": 5.8},
	"low": {"wear": 1.0, "smog": 1.0, "shine": 1.0, "searchlight": true, "exposure": 5.0},
	"slums": {"wear": 1.1, "smog": 1.25, "shine": 0.9, "searchlight": true, "exposure": 6.6},
}
## The looks of each level. The first one is the block Matt saw first, and shares the level's name.
const SKINS := {
	"high": ["high", "glass_spires", "deck_villas", "marina_club", "park_hotel"],
	"high_middle": ["high_middle", "courtyard_flats", "condo_towers", "design_offices", "school"],
	"middle": ["middle", "midrise_rows", "supermarket_tower", "tram_plaza", "townhouses"],
	"low_middle": ["low_middle", "panel_blocks", "walk_ups", "garage_flats", "bus_depot"],
	"low": ["low", "tenement_yard", "overpass_flats", "arcade_street", "capsule_hotel"],
	"slums": ["slums", "pipeline_shacks", "collapsed_tower", "billboard_camp", "scrap_yard"],
}
## How many metres fit on screen before the simpler version of every block takes over.
const FAR_VIEW := 75.0
## The companies in docs/world.md. Each has one building, on a small lot of its own.
const COMPANIES: Array[String] = [
	"gristwell",
	"vantrel",
	"betterkin",
	"corvane",
	"softglove",
	"everwire",
	"tolerable",
	"unlikely",
	"probable",
	"autoplay",
	"lagoon",
	"ninth_bridge",
	"evernoon",
	"edelmark",
	"goodnight",
	"tres_sombras"
]
const COMPANY_LOOK := {
	"wear": 0.35, "smog": 0.7, "shine": 0.8, "searchlight": false, "exposure": 5.0
}
const EFFECTS: Array[String] = [
	"Shadows", "Reflections", "Steam and glow", "Rain and color", "Street life"
]
## Where copies of the block go, in the order they appear: the middle, the eight around it, then
## the outer ring from the sides of the screen towards its top and bottom.
const PLACES: Array[Vector2i] = [
	Vector2i(0, 0),
	Vector2i(-1, 0),
	Vector2i(0, -1),
	Vector2i(-1, -1),
	Vector2i(0, 1),
	Vector2i(1, 0),
	Vector2i(-1, 1),
	Vector2i(1, -1),
	Vector2i(1, 1),
	Vector2i(-2, 2),
	Vector2i(2, -2),
	Vector2i(-2, 1),
	Vector2i(1, -2),
	Vector2i(-1, 2),
	Vector2i(2, -1),
	Vector2i(-2, 0),
	Vector2i(0, -2),
	Vector2i(0, 2),
	Vector2i(2, 0),
	Vector2i(-2, -1),
	Vector2i(-1, -2),
	Vector2i(1, 2),
	Vector2i(2, 1),
	Vector2i(-2, -2),
	Vector2i(2, 2),
]

## Which income level or company to show, from LEVELS or COMPANIES. Set it before calling build.
var level := "low"
## Which of the SKINS the middle block has. The blocks around it follow on from there.
var skin := 0
## The people and events in the street. Company buildings have none.
var street: StreetLife

var _camera: Camera3D
var _solid: ArrayMesh
var _paving: ArrayMesh
var _road: ArrayMesh
var _near: Array[MeshInstance3D] = []
var _far: Array[MeshInstance3D] = []
var _by_kind := {}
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
	_solid = _part("solid", 0)
	_paving = _part("paving", 0)
	_road = _part("road", 0)
	_mirror()
	add_child(_copies)
	for i in PLACES.size() if level in LEVELS else 1:
		# The first copy is the block itself. The others fill in the city around it.
		var at := Vector3(PLACES[i].x, 0, PLACES[i].y) * PITCH
		# Neighbours overlap at the edges, so each is a little lower or higher than the next.
		var step := posmod(PLACES[i].x + 1, 3) * 3 + posmod(PLACES[i].y + 1, 3)
		_copies.add_child(_copy(i, at + Vector3.DOWN * step * 0.01))
	add_child(_shown(_road, _dress(_road)))
	add_child(_sprites)
	if level in LEVELS:
		_add_street_life()
	_set_mood()
	_lights()
	_add_halos()
	_steam()
	_add_cover()
	var noise := _noise(0.012, 6, 0.5)
	var pools := _noise(0.011, 3, 0.35)
	pools.noise.seed = 3
	for material in _materials:
		material.set_shader_parameter("noise", noise)
		material.set_shader_parameter("pools", pools)
	set_all("wear", _look().wear)
	set_all("smog", _look().smog)
	set_all("mirrored", _look().shine)
	show_blocks(1)
	show_time(0.0)


func _process(_delta: float) -> void:
	if not _camera:
		return
	_mirror_camera.global_transform = _camera.global_transform
	_mirror_camera.size = _camera.size
	_mirror_camera.keep_aspect = _camera.keep_aspect
	show_far(_camera.size > FAR_VIEW)
	var wanted := Vector2i(get_viewport().get_visible_rect().size)
	if get_viewport() is Window:
		wanted = (get_viewport() as Window).size
	if _mirror_view.size != wanted / 2:
		_mirror_view.size = wanted / 2


## Shows this many copies of the block, from 1 to 25, to stand in for a bigger city.
func show_blocks(count: int) -> void:
	if level in COMPANIES:
		set_all("clear_radius", 13.0)
		return
	for i in PLACES.size():
		_copies.get_child(i).visible = i < count
	street.show_blocks(count)
	set_all("clear_radius", 22.0 if count == 1 else 70.0 if count <= 9 else 120.0)


## Swaps every block for its simpler version, for when the camera is far away.
func show_far(on: bool) -> void:
	for shown in _near:
		shown.visible = not on
	for shown in _far:
		shown.visible = on


## The name of the look that a copy of the block has, counting outwards from the middle one.
func look_of(place: int) -> String:
	var looks: Array = SKINS.get(level, [level])
	return looks[(skin + place) % looks.size()]


func set_effect(effect: String, on: bool) -> void:
	match effect:
		"Shadows":
			_moon.shadow_enabled = on
			_spotlight.shadow_enabled = on
		"Reflections":
			var mode := SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
			_mirror_view.render_target_update_mode = mode
			set_all("mirrored", _look().shine if on else 0.0)
		"Steam and glow":
			_sprites.visible = on
		"Rain and color":
			_cover.visible = on
		"Street life":
			if street:
				street.visible = on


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


func _add_street_life() -> void:
	var places: Array[Vector3] = []
	for copy: Node3D in _copies.get_children():
		places.append(copy.position)
	street = StreetLife.new()
	street.build(level, places, _dress, skin == 0)
	_materials.append_array(street.materials)
	add_child(street)


## Where the files for this income level or company start.
static func path_to(which: String) -> String:
	return FOLDER + ("companies/" if which in COMPANIES else "levels/") + which


func _look() -> Dictionary:
	return LEVELS.get(level, COMPANY_LOOK)


## Every other building carries its own glows, which lot.py works out from its signs.
func _halos() -> Array:
	if level in LEVELS and skin == 0:
		return Mood.HALOS[level]
	var halos := []
	for spot: Array in _solid.get_meta("halos"):
		var at := Vector3(spot[0], spot[1], spot[2])
		halos.append([at, Vector2(spot[3], spot[4]), Color(spot[5], spot[6], spot[7])])
	return halos


func _dress(mesh: ArrayMesh) -> Array[ShaderMaterial]:
	var list: Array[ShaderMaterial] = []
	for i in mesh.get_surface_count():
		var kind := mesh.surface_get_name(i)
		if kind not in _by_kind:
			_by_kind[kind] = _material(kind)
		list.append(_by_kind[kind])
	return list


func _part(part: String, place: int) -> ArrayMesh:
	return load("%s_%s.res" % [path_to(look_of(place)), part])


func _copy(place: int, at: Vector3) -> Node3D:
	var solid := _part("solid", place)
	var far := _part("far", place) if level in LEVELS else solid
	var paving := _part("paving", place)
	var copy := Node3D.new()
	copy.position = at
	copy.add_to_group("block_copy")
	_near.append(_shown(solid, _dress(solid)))
	_far.append(_shown(far, _dress(far)))
	copy.add_child(_near[-1])
	copy.add_child(_far[-1])
	copy.add_child(_shown(paving, _dress(paving)))
	# A wet street hides small details, so its reflection always uses the simpler version.
	var below := _shown(far, _dress(far))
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
		material.set_shader_parameter("ads", load(path_to(level) + "_ads.jpg"))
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
	if level in COMPANIES:
		# There are no neighbours to reflect, so keep the open ground around the lot dark.
		_mirror_camera.environment.background_color = Color(0.06, 0.058, 0.053)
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
	environment.tonemap_exposure = _look().exposure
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
	_spotlight.visible = _look().searchlight
	add_child(_spotlight)


func _add_halos() -> void:
	for spot: Array in _halos():
		var material := Shaders.make(Shaders.GLOW)
		material.set_shader_parameter("tint", Vector3(spot[2].r, spot[2].g, spot[2].b))
		_sprite(spot[0], spot[1], material)


func _steam() -> void:
	var spots: Array = Mood.STEAM.get(level, []) if skin == 0 else []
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

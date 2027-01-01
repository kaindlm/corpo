class_name CitySurfaces
extends RefCounted
## Makes the materials of the city. Blocks with the same income level share them.

const Shaders := preload("gritty_shaders.gd")
const Road := preload("road_shader.gd")
const TEXTURES := "res://assets/city/textures/%s_%s.jpg"
const ADS := "res://assets/city/ads/%s_%d.jpg"
## How many images of ads each income level and each corp has.
const AD_PAGES := 3
const CORP_AD_PAGES := 2
const BUILDING_ADS := "res://assets/city/buildings/%s_ads.jpg"
const CORP_ADS := {"lagoon": "lagoon", "bridge": "ninth_bridge"}
const SCROLL_SECONDS := 16.0
## How far from the middle of the city the smog closes in.
const CLEAR_RADIUS := 215.0
## How wet the pavement is, from 0 to 1.
const PUDDLES := 0.35

## Made once, on another thread, and kept when a new city replaces this one.
static var _noise := make_noise(0.012, 6, 0.5, 0)
static var _pools := make_noise(0.011, 3, 0.35, 3)

var _made := {}
var _materials: Array[ShaderMaterial] = []
var _mirror: Texture2D


func _init(mirror: Texture2D) -> void:
	_mirror = mirror


## The materials for each part of a mesh. Signs show the ads of whoever is given: a corp or the
## company in a main building. Otherwise they show those of the area. page picks which ones.
func dress(mesh: ArrayMesh, level: String, corp := "", page := 0) -> Array[ShaderMaterial]:
	var list: Array[ShaderMaterial] = []
	for i in mesh.get_surface_count():
		var kind := mesh.surface_get_name(i)
		var id := "%s %s %s" % [kind, level, "%s %d" % [corp, page] if kind == "sign" else ""]
		if id not in _made:
			_made[id] = _make(kind, level, corp, page)
			adopt(_made[id])
		list.append(_made[id])
	return list


## Gives a material the clock, the noise and the smog that everything in the city shares.
func adopt(material: ShaderMaterial) -> void:
	material.set_shader_parameter("noise", _noise)
	material.set_shader_parameter("pools", _pools)
	material.set_shader_parameter("clear_radius", CLEAR_RADIUS)
	_materials.append(material)


## The ground of the whole city.
func make_road() -> ShaderMaterial:
	var road := Shaders.make(Road.CODE)
	road.set_shader_parameter("color_map", load(TEXTURES % ["asphalt", "color"]))
	road.set_shader_parameter("mirror", _mirror)
	road.set_shader_parameter("district", CityLayout.DISTRICT)
	road.set_shader_parameter("lamp_at", Medians.LAMP_AT)
	adopt(road)
	return road


func show_time(seconds: float) -> void:
	set_all("clock", seconds)
	set_all("scroll", seconds / SCROLL_SECONDS)


func set_all(setting: String, value: float) -> void:
	for material in _materials:
		material.set_shader_parameter(setting, value)


## Until then, the smog and the puddles are missing.
static func is_ready() -> bool:
	return _noise.get_image() != null and _pools.get_image() != null


## The image with the ads of a level or a corp, by the name it has in CORP_ADS.
static func ads_path(which: String, page: int) -> String:
	return ADS % [which, page % (CORP_AD_PAGES if which in CORP_ADS.values() else AD_PAGES)]


static func make_noise(frequency: float, octaves: int, gain: float, number: int) -> Texture2D:
	var texture := NoiseTexture2D.new()
	texture.seamless = true
	texture.generate_mipmaps = true
	var noise := FastNoiseLite.new()
	noise.frequency = frequency
	noise.fractal_octaves = octaves
	noise.fractal_gain = gain
	noise.seed = number
	texture.noise = noise
	return texture


func _make(kind: String, level: String, corp: String, page: int) -> ShaderMaterial:
	var code := Shaders.code_for(kind)
	var material := Shaders.make(code)
	if code in [Shaders.SURFACE, Shaders.STREET]:
		for part: String in ["color", "detail"]:
			var surface := "grass" if kind == "leaf" else kind
			material.set_shader_parameter(part + "_map", load(TEXTURES % [surface, part]))
	if kind == "roof":
		material.set_shader_parameter("holds_water", 1.0)
	if kind == "steel":
		material.set_shader_parameter("polish", 0.8)
	if code == Shaders.STREET:
		material.set_shader_parameter("mirror", _mirror)
		material.set_shader_parameter("is_road", 0.0)
		material.set_shader_parameter("own_block_only", 1.0)
		material.set_shader_parameter("puddles", PUDDLES)
	if code == Shaders.SIGN:
		var ads := ads_path(level, page)
		if corp in CORP_ADS:
			ads = ads_path(CORP_ADS[corp], page)
		if corp in MainBuilding.MODELS.values():
			ads = BUILDING_ADS % corp
		material.set_shader_parameter("ads", load(ads))
	var look: Dictionary = BlockLooks.LEVELS[level]
	material.set_shader_parameter("wear", look.wear)
	material.set_shader_parameter("smog", look.smog)
	material.set_shader_parameter("mirrored", look.shine)
	return material

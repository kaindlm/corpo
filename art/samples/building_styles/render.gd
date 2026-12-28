extends SceneTree
## Renders each style in the same scene with the game's engine.
## Run through render.sh. Pass a frame count to also save frames of the scrolling ad.

const STYLES: Array[String] = ["low_poly", "detailed", "neon_line"]
const SCROLL_SHADER := "
shader_type spatial;
render_mode unshaded;
uniform sampler2D ad : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float offset;
void fragment() {
	ALBEDO = texture(ad, vec2(UV.x, UV.y + offset)).rgb * 1.35;
}
"
const CITY_SHADER := "
shader_type spatial;
render_mode unshaded;
varying vec3 place;
varying vec3 side;
void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	side = NORMAL;
}
void fragment() {
	vec2 wall = vec2(abs(side.x) > 0.5 ? place.z : place.x, place.y);
	vec2 cell = floor(wall / vec2(1.8, 2.4));
	vec2 within = fract(wall / vec2(1.8, 2.4));
	float chance = fract(sin(dot(cell, vec2(12.99, 78.23))) * 43758.5);
	float lit = step(0.8, chance) * step(0.25, within.x) * step(0.4, within.y);
	lit *= 1.0 - step(0.5, abs(side.y));
	vec3 tint = mix(vec3(0.9, 0.3, 0.5), vec3(0.2, 0.55, 0.8), step(0.9, chance));
	float haze = clamp(-place.z / 150.0, 0.0, 1.0);
	vec3 wall_color = mix(vec3(0.018, 0.016, 0.05), vec3(0.14, 0.055, 0.2), haze);
	ALBEDO = wall_color + tint * lit * mix(0.35, 0.12, haze);
}
"

var _ad := ShaderMaterial.new()
var _folder: String = (get_script() as Script).resource_path.get_base_dir()


func _init() -> void:
	_run()


func _run() -> void:
	await process_frame
	var out := ProjectSettings.globalize_path("res://build/styles/")
	var frames := int(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args() else 0
	root.msaa_3d = Viewport.MSAA_4X
	_ad.shader = Shader.new()
	_ad.shader.code = SCROLL_SHADER
	var ad_image := Image.load_from_file(ProjectSettings.globalize_path(_folder + "/ad.png"))
	ad_image.generate_mipmaps()
	_ad.set_shader_parameter("ad", ImageTexture.create_from_image(ad_image))
	root.add_child(_stage())
	for style in STYLES:
		var building := _load_model(style)
		root.add_child(building)
		_ad.set_shader_parameter("offset", 0.0)
		await _draw()
		root.get_texture().get_image().save_png(out + style + ".png")
		for i in frames:
			_ad.set_shader_parameter("offset", float(i) / frames)
			await _draw(1)
			root.get_texture().get_image().save_jpg(out + "%s_%03d.jpg" % [style, i], 0.92)
		building.free()
	quit()


func _draw(count := 4) -> void:
	for i in count:
		await process_frame
	await RenderingServer.frame_post_draw


func _load_model(style: String) -> Node3D:
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	document.append_from_file(ProjectSettings.globalize_path(_folder + "/%s.glb" % style), state)
	var model: Node3D = document.generate_scene(state)
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mesh.name == "Ad":
			mesh.material_override = _ad
	return model


func _stage() -> Node3D:
	var stage := Node3D.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color(0.02, 0.02, 0.09)
	sky.sky_horizon_color = Color(0.36, 0.11, 0.34)
	sky.ground_horizon_color = Color(0.36, 0.11, 0.34)
	sky.ground_bottom_color = Color(0.03, 0.02, 0.06)
	sky.sun_angle_max = 0
	environment.sky = Sky.new()
	environment.sky.sky_material = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.55, 0.45, 0.85)
	environment.ambient_light_energy = 0.5
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.glow_enabled = true
	environment.glow_intensity = 0.7
	environment.glow_bloom = 0.04
	environment.glow_hdr_threshold = 1.0
	var world := WorldEnvironment.new()
	world.environment = environment
	stage.add_child(world)

	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-40, 60, 0)
	moon.light_color = Color(0.6, 0.72, 1.0)
	moon.light_energy = 0.7
	moon.shadow_enabled = true
	stage.add_child(moon)
	_lamp(stage, Vector3(-2, 24, 12), Color(1.0, 0.2, 0.5), 5.0, 22.0)
	_lamp(stage, Vector3(2, 3, 11), Color(1.0, 0.6, 0.3), 6.0, 15.0)
	_lamp(stage, Vector3(15, 12, 4), Color(0.2, 0.7, 1.0), 5.0, 20.0)

	var street := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(400, 400)
	street.mesh = plane
	var asphalt := StandardMaterial3D.new()
	asphalt.albedo_color = Color(0.09, 0.085, 0.13)
	asphalt.roughness = 0.35
	street.material_override = asphalt
	stage.add_child(street)
	_skyline(stage)

	var camera := Camera3D.new()
	camera.fov = 38
	camera.far = 500
	camera.position = Vector3(31, 13, 59)
	stage.add_child(camera)
	camera.look_at_from_position(camera.position, Vector3(0.3, 19.0, 0))
	return stage


func _lamp(stage: Node3D, at: Vector3, color: Color, energy: float, reach: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.omni_range = reach
	stage.add_child(lamp)


func _skyline(stage: Node3D) -> void:
	seed(5)
	var material := ShaderMaterial.new()
	material.shader = Shader.new()
	material.shader.code = CITY_SHADER
	for i in 90:
		var tower := MeshInstance3D.new()
		var shape := BoxMesh.new()
		shape.size = Vector3(randf_range(9, 18), randf_range(15, 62), randf_range(9, 18))
		tower.mesh = shape
		tower.material_override = material
		var depth := randf_range(30, 170)
		tower.position = Vector3(randf_range(-1.1, 0.5) * (depth + 50), shape.size.y / 2, -depth)
		stage.add_child(tower)

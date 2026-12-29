extends SceneTree
## Renders the city look sample from the game's camera angle, zoomed out and zoomed in.
## Run through render.sh.

const City := preload("city.gd")

var _folder: String = (get_script() as Script).resource_path.get_base_dir()


func _init() -> void:
	_run()


func _run() -> void:
	await process_frame
	root.msaa_3d = Viewport.MSAA_4X
	var city := City.new()
	root.add_child(city)
	city.build(_folder)
	_light()
	var camera := Camera3D.new()
	camera.far = 900
	root.add_child(camera)

	# The same tilt and turn as the touch controls Matt approved.
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.rotation_degrees = Vector3(-37.9, 45, 0)
	for shot: Array in [["map", 78.0, Vector3(6, 0, 6)], ["district", 40.0, Vector3(4, 6, 4)]]:
		camera.size = shot[1]
		camera.position = shot[2] + camera.basis.z * 260
		await _save(shot[0])

	quit()


func _save(shot: String) -> void:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var out := ProjectSettings.globalize_path("res://build/city_look/%s.png" % shot)
	root.get_texture().get_image().save_png(out)
	var drawn := RenderingServer.get_rendering_info(
		RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME
	)
	print("%s: %d triangles drawn" % [shot, drawn])


func _light() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.13, 0.05, 0.14)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.42, 0.45, 0.95)
	environment.ambient_light_energy = 0.75
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_white = 3.0
	environment.glow_enabled = true
	environment.glow_intensity = 0.7
	environment.glow_bloom = 0.03
	environment.glow_hdr_threshold = 1.0
	var world := WorldEnvironment.new()
	world.environment = environment
	root.add_child(world)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-48, 100, 0)
	moon.light_color = Color(0.55, 0.7, 1.0)
	moon.light_energy = 1.6
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 420
	root.add_child(moon)

extends SceneTree
## Renders one block of the city look sample, for comparison, and saves what stands on it in
## plan.json so that block.py can rebuild the same block. Run through render.sh.

const City := preload("../city_look/city.gd")
const FOLDER := "res://art/samples/gritty_block"


func _init() -> void:
	_run()


func _run() -> void:
	await process_frame
	root.msaa_3d = Viewport.MSAA_4X
	var city := City.new()
	city.only = Rect2(-7, -7, 60, 60)
	root.add_child(city)
	city.build("res://art/samples/city_look")
	var file := FileAccess.open(FOLDER + "/plan.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(city.plan, "\t"))
	file.close()
	_light()
	var camera := Camera3D.new()
	GrittyView.set_up(camera)
	root.add_child(camera)
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/gritty/current.png")
	quit()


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

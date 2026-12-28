extends SceneTree
## Renders the gritty block. Run through render.sh.
## Pass a number of frames to also save that many, 24 for each second, or "cost" to time each
## effect. There is no graphics chip in the workspace, so those times only compare effects.

const Block := preload("scene.gd")
const View := preload("view.gd")


func _init() -> void:
	_run()


func _run() -> void:
	await process_frame
	root.msaa_3d = Viewport.MSAA_4X
	var block := Block.new()
	root.add_child(block)
	block.build()
	_environment()
	root.add_child(View.camera())
	var layer := CanvasLayer.new()
	var cover := ColorRect.new()
	cover.material = block.finish
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(cover)
	root.add_child(layer)
	block.show_time(2.0)
	await _save("res://build/gritty/gritty.png", 4)
	print("%d triangles with the reflected copy" % block.triangles)
	var drawn := RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME
	print("%d triangles drawn" % RenderingServer.get_rendering_info(drawn))
	var request := OS.get_cmdline_user_args()
	if "cost" in request:
		await _compare_costs(block, cover)
	var frames := int(request[0]) if request else 0
	for i in frames:
		block.show_time(2.0 + i / 24.0)
		await _save("res://build/gritty/frame_%03d.jpg" % i, 1)
	quit()


func _compare_costs(block: Block, cover: ColorRect) -> void:
	print("everything on: %d ms" % await _time())
	for effect: String in ["shadows", "reflections", "steam and glow"]:
		block.set_effect(effect, false)
		print("without %s: %d ms" % [effect, await _time()])
		block.set_effect(effect, true)
	cover.hide()
	print("without rain and color grading: %d ms" % await _time())
	cover.show()


func _time() -> float:
	await RenderingServer.frame_post_draw
	var start := Time.get_ticks_msec()
	for i in 6:
		await RenderingServer.frame_post_draw
	return (Time.get_ticks_msec() - start) / 6.0


func _save(path: String, wait: int) -> void:
	for i in wait:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if path.ends_with("png"):
		image.save_png(path)
	else:
		image.save_jpg(path, 0.93)


func _environment() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_white = 4.0
	environment.tonemap_exposure = 5.0
	environment.glow_enabled = true
	environment.glow_intensity = 0.55
	environment.glow_bloom = 0.02
	environment.glow_hdr_threshold = 0.95
	var world := WorldEnvironment.new()
	world.environment = environment
	root.add_child(world)

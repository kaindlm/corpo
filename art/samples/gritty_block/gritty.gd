extends SceneTree
## Renders one block. Run through render.sh with the income level first, such as "low".
## Add a number of frames to also save that many, 24 for each second, or "cost" to time each
## effect. There is no graphics chip in the workspace, so those times only compare effects.


func _init() -> void:
	_run()


func _run() -> void:
	await process_frame
	root.msaa_3d = Viewport.MSAA_4X
	var camera := Camera3D.new()
	GrittyView.set_up(camera)
	root.add_child(camera)
	var block := GrittyBlock.new()
	root.add_child(block)
	var request := OS.get_cmdline_user_args()
	block.level = request[0] if request else "low"
	for level: String in GrittyBlock.SKINS:
		if block.level in GrittyBlock.SKINS[level]:
			block.skin = GrittyBlock.SKINS[level].find(block.level)
			block.level = level
	block.build(camera)
	if block.level in GrittyBlock.COMPANIES:
		camera.size = GrittyView.LOT_SIZE
		camera.position += Vector3.UP * 5
	if block.street and len(request) > 1 and request[1] in StreetLife.FLASHES:
		block.street.show_event(request[1])
	if "quiet" in request:
		block.set_effect("Street life", false)
	block.show_time(2.0)
	await _save("res://build/gritty/%s.png" % block.look_of(0), 4)
	if "far" in request:
		camera.size = GrittyView.size_for(9)
		block.show_blocks(9)
		await _save("res://build/gritty/%s_far.png" % block.look_of(0), 4)
	print("%d triangles in the block" % block.triangles())
	var drawn := RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME
	print("%d triangles drawn" % RenderingServer.get_rendering_info(drawn))
	if "cost" in request:
		await _compare_costs(block)
	var frames := int(request[-1]) if len(request) > 1 and request[-1].is_valid_int() else 0
	for i in frames:
		block.show_time(2.0 + i / 24.0)
		await _save("res://build/gritty/frame_%03d.jpg" % i, 1)
	quit()


func _compare_costs(block: GrittyBlock) -> void:
	print("everything on: %d ms" % await _time())
	for effect in GrittyBlock.EFFECTS:
		block.set_effect(effect, false)
		print("without %s: %d ms" % [effect.to_lower(), await _time()])
		block.set_effect(effect, true)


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

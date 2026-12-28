extends SceneTree


func _init() -> void:
	_capture()


func _capture() -> void:
	await process_frame
	var city: Node = load("res://game/main.tscn").instantiate()
	root.add_child(city)
	for i in 6:
		city.add_building()
	for i in 10:
		await process_frame
	root.get_texture().get_image().save_png("res://build/screenshot.png")
	quit()

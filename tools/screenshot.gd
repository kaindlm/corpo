extends SceneTree
## Renders every screen in _screens to build/screens/<name>.png.

const OUTPUT := "res://build/screens/"

## The scene for each screen and the function that sets it up. Add new screens here.
var _screens := {
	"main_empty": ["res://game/main.tscn", _leave_as_is],
	"main_buildings": ["res://game/main.tscn", _add_buildings],
}


func _init() -> void:
	_capture_all()


func _capture_all() -> void:
	await process_frame
	for screen_name: String in _screens:
		var scene: Node = load(_screens[screen_name][0]).instantiate()
		root.add_child(scene)
		_screens[screen_name][1].call(scene)
		for i in 10:
			await process_frame
		var path := OUTPUT + screen_name + ".png"
		if root.get_texture().get_image().save_png(path) != OK:
			printerr("Could not save " + path)
			quit(1)
			return
		scene.free()
	quit()


func _leave_as_is(_scene: Node) -> void:
	pass


func _add_buildings(scene: Node) -> void:
	for i in 6:
		scene.add_building()

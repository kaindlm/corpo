extends RefCounted
## The camera both pictures share: the game's angle, centred on the block.

const FOLDER := "res://art/samples/gritty_block"
const MIDDLE := Vector3(23, 9, 23)


static func camera() -> Camera3D:
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.size = 46.0
	camera.rotation_degrees = Vector3(-37.9, 45, 0)
	camera.position = MIDDLE + camera.basis.z * 120
	camera.far = 260
	return camera

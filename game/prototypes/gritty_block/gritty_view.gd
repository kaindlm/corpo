class_name GrittyView
extends RefCounted
## The camera angle for the gritty block: the game's angle, centred on the block.

const MIDDLE := Vector3(23, 9, 23)
## How much to show for one company building.
const LOT_SIZE := 33.0


static func set_up(camera: Camera3D) -> void:
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.size = 46.0
	camera.rotation_degrees = Vector3(-37.9, 45, 0)
	camera.position = MIDDLE + camera.basis.z * 120
	camera.far = 400


## How much to show so that this many blocks fit. show_blocks adds them around the first.
## The same for a phone held sideways, where the size is the height of the view.
static func set_up_sideways(camera: Camera3D, blocks: int) -> void:
	set_up(camera)
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.size = 56.0 if blocks == 1 else 98.0


static func size_for(blocks: int) -> float:
	return 46.0 if blocks == 1 else 98.0

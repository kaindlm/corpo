class_name MapCamera
extends Camera3D
## An angled camera that keeps the ground under the player's fingers.

const GROUND := Plane(Vector3.UP, 0.0)
const CLOSEST := 5.0
const FARTHEST := 32.0

var closest := CLOSEST
var farthest := FARTHEST
## The middle of the screen can't leave this area of the ground (x and z).
var limits := Rect2(-10, -10, 20, 20)


func ground_at(screen: Vector2) -> Vector3:
	return GROUND.intersects_ray(project_ray_origin(screen), project_ray_normal(screen))


func pan(from: Vector2, to: Vector2) -> void:
	position += ground_at(from) - ground_at(to)
	_stay_inside()


func pinch(from: Vector2, to: Vector2, factor: float) -> void:
	var held := ground_at(from)
	size = clampf(size / factor, closest, farthest)
	position += held - ground_at(to)
	_stay_inside()


func _stay_inside() -> void:
	var middle := ground_at(get_viewport().get_visible_rect().get_center())
	var allowed := Vector2(middle.x, middle.z).clamp(limits.position, limits.end)
	position += Vector3(allowed.x - middle.x, 0, allowed.y - middle.z)

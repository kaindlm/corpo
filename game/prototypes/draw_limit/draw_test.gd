class_name DrawTest
extends Node3D
## Test app that adds buildings until the frame rate drops, then shows how many fit.

const SPACING := 1.6
## Seconds to let the frame rate settle after adding buildings, then to measure it.
const SETTLE := 0.3
const MEASURE := 1.0

var _meter := DrawLimitMeter.new()
var _mesh: ArrayMesh
var _time := 0.0
var _frames := 0
var _fps := 0.0

@onready var _buildings: Node3D = $Buildings
@onready var _camera: Camera3D = $Camera
@onready var _status: Label = $Status
@onready var _again: Button = $Again


func _ready() -> void:
	# Phones with faster screens are measured against the same 60 frames a second.
	Engine.max_fps = 60
	_mesh = StandInBuilding.make_mesh()
	_again.pressed.connect(restart)
	restart()


func _exit_tree() -> void:
	Engine.max_fps = 0


func restart() -> void:
	_meter = DrawLimitMeter.new()
	for building in _buildings.get_children():
		building.free()
	_again.hide()
	_time = 0.0
	_frames = 0
	add_buildings(20)


func _process(delta: float) -> void:
	if _meter.finished:
		return
	_time += delta
	if _time <= SETTLE:
		return
	_frames += 1
	if _time < SETTLE + MEASURE:
		return
	_fps = _frames / (_time - SETTLE)
	_time = 0.0
	_frames = 0
	add_buildings(_meter.read(_fps, building_count()))
	_show_status()


func add_buildings(count: int) -> void:
	var first := building_count()
	for i in range(first, first + count):
		var building := MeshInstance3D.new()
		building.mesh = _mesh
		building.position = spiral_position(i) * SPACING
		_buildings.add_child(building)
	# Zoom out so that every building stays on screen.
	_camera.size = maxf(8.0, (sqrt(building_count()) + 2.0) * SPACING * 1.45)
	_show_status()


func building_count() -> int:
	return _buildings.get_child_count()


## Places on a square spiral, so the city grows evenly from the middle.
static func spiral_position(index: int) -> Vector3:
	if index == 0:
		return Vector3.ZERO
	var ring := ceili((sqrt(index + 1.0) - 1.0) / 2.0)
	var side := ring * 2
	var step := index - (side - 1) * (side - 1)
	var along := step % side + 1 - ring
	match floori(float(step) / side):
		0:
			return Vector3(ring, 0, along)
		1:
			return Vector3(-along, 0, ring)
		2:
			return Vector3(-ring, 0, -along)
	return Vector3(along, 0, -ring)


func _show_status() -> void:
	if not _meter.finished:
		_status.text = "%d buildings\n%d frames a second" % [building_count(), roundi(_fps)]
		return
	var lines := [
		(
			"Smooth, %d or more frames a second: %d buildings"
			% [DrawLimitMeter.SMOOTH_FPS, _meter.smooth_count]
		),
		"Playable, %d or more: %d buildings" % [DrawLimitMeter.PLAYABLE_FPS, _meter.playable_count],
		"%d triangles in each building" % StandInBuilding.triangle_count(_mesh),
		"%s, %s" % [OS.get_model_name(), RenderingServer.get_video_adapter_name()],
	]
	_status.text = "\n".join(lines)
	_again.show()

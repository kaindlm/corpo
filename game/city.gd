class_name City
extends Node3D
## Placeholder scene logic: each tap adds a building to a small grid.

const BUILDING: PackedScene = preload("res://assets/models/placeholder_building.glb")
const COLUMNS := 4
const MAX_BUILDINGS := 16
const SPACING := 1.6

@onready var _buildings: Node3D = $Buildings
@onready var _place_sound: AudioStreamPlayer = $PlaceSound


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		add_building()


func add_building() -> bool:
	var index := building_count()
	if index >= MAX_BUILDINGS:
		return false
	var building: Node3D = BUILDING.instantiate()
	_buildings.add_child(building)
	building.position = grid_position(index)
	_place_sound.play()
	return true


func building_count() -> int:
	return _buildings.get_child_count()


static func grid_position(index: int) -> Vector3:
	var offset := (COLUMNS - 1) / 2.0
	var row := floori(float(index) / COLUMNS)
	return Vector3((index % COLUMNS - offset) * SPACING, 0.0, (row - offset) * SPACING)

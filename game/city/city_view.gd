class_name CityView
extends Node3D
## The city map: nine districts, the streets and the towers around them.

signal district_tapped(index: int)
signal ground_tapped

const BLOCK := 5.0
const SKYLINE_BLOCKS := 6
const LOOK_TIME := 0.45

var _districts: Array[DistrictView] = []
var _gestures := GestureReader.new()
var _look: Tween
## Where the player left the map before it slid to a district.
var _left_at := Vector3.INF

@onready var camera: MapCamera = $Camera


func _ready() -> void:
	_gestures.tapped.connect(_on_tapped)
	_gestures.panned.connect(_on_panned)
	_gestures.pinched.connect(_on_pinched)
	for i in Rules.DISTRICTS:
		var view := DistrictView.new()
		view.position = place(i)
		_districts.append(view)
		add_child(view)
	_build_skyline()


func _unhandled_input(event: InputEvent) -> void:
	_gestures.read(event)


func _notification(what: int) -> void:
	# Android can swallow the finger-up event when the app loses focus.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_gestures.reset()


func show_state(state: GameState) -> void:
	for i in _districts.size():
		_districts[i].show_district(state, state.districts[i])


func select(index: int) -> void:
	for i in _districts.size():
		_districts[i].set_selected(i == index)


## Slides the map until the district sits at this point of the screen.
func look_at_district(index: int, screen: Vector2) -> void:
	if _left_at == Vector3.INF:
		_left_at = camera.position
	_slide_to(camera.position + place(index) - camera.ground_at(screen))


## Slides back after look_at_district, unless the player has moved the map since.
func look_back() -> void:
	if _left_at != Vector3.INF:
		_slide_to(_left_at)
		_left_at = Vector3.INF


## Where the front corner of a district is on the screen.
func front_corner(index: int) -> Vector2:
	return camera.unproject_position(place(index) + Vector3(1.9, 0, 1.9))


## Where the middle of a district is on the screen.
func middle(index: int) -> Vector2:
	return camera.unproject_position(place(index))


static func place(index: int) -> Vector3:
	var middle := (Rules.COLUMNS - 1) / 2.0
	var row := floori(float(index) / Rules.COLUMNS)
	return Vector3((index % Rules.COLUMNS - middle) * BLOCK, 0, (row - middle) * BLOCK)


static func district_at(ground: Vector3) -> int:
	var half := Rules.COLUMNS * BLOCK / 2
	var cell := Vector2i(floori((ground.x + half) / BLOCK), floori((ground.z + half) / BLOCK))
	if not Rect2i(0, 0, Rules.COLUMNS, Rules.COLUMNS).has_point(cell):
		return -1
	return cell.y * Rules.COLUMNS + cell.x


func _on_tapped(screen: Vector2) -> void:
	var index := district_at(camera.ground_at(screen))
	if index < 0:
		ground_tapped.emit()
	else:
		district_tapped.emit(index)


func _on_panned(from: Vector2, to: Vector2) -> void:
	_take_over()
	camera.pan(from, to)


func _on_pinched(from: Vector2, to: Vector2, factor: float) -> void:
	_take_over()
	camera.pinch(from, to, factor)


func _take_over() -> void:
	_left_at = Vector3.INF
	if _look:
		_look.kill()


func _slide_to(target: Vector3) -> void:
	if _look:
		_look.kill()
	_look = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_look.tween_property(camera, "position", target, LOOK_TIME)


## Fills the blocks around the city. Towers in front stay low so they don't hide it.
func _build_skyline() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 5
	var boxes: Array[Transform3D] = []
	for x in range(-SKYLINE_BLOCKS, SKYLINE_BLOCKS + 1):
		for z in range(-SKYLINE_BLOCKS, SKYLINE_BLOCKS + 1):
			if maxi(absi(x), absi(z)) <= 1:
				continue
			var tallest := 1.0 if maxi(x, z) > 1 else 5.0
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				var size := Vector3(
					random.randf_range(1.2, 1.9),
					random.randf_range(0.4, 1.0) * tallest,
					random.randf_range(1.2, 1.9)
				)
				var middle := Vector3(x * BLOCK + corner.x, size.y / 2, z * BLOCK + corner.y)
				boxes.append(Transform3D(Basis.from_scale(size), middle))
	var towers := MultiMesh.new()
	towers.transform_format = MultiMesh.TRANSFORM_3D
	towers.mesh = BoxMesh.new()
	towers.instance_count = boxes.size()
	for i in boxes.size():
		towers.set_instance_transform(i, boxes[i])
	$Skyline.multimesh = towers

class_name CityView
extends Node3D
## The city map: nine districts, what moves between them, and the blocks around them, in smog,
## rain and reflections.

signal district_tapped(index: int)
signal ground_tapped

const Shaders := preload("gritty_shaders.gd")
## Moves the city down a little on the screen, below the top bar.
const UP_SHIFT := Vector3(-2, 0, -2)
const LOOK_TIME := 0.45
const CAMERA_DISTANCE := 250.0
## How many metres fit on screen before the simpler version of every block takes over.
const FAR_VIEW := 75.0
const CLOSEST := 42.0
const FARTHEST := 345.0
## The looks around the districts, from the ones that are quickest to draw.
const AROUND: Array[Array] = [
	["middle", "supermarket_tower"],
	["low_middle", "bus_depot"],
	["middle", "midrise_rows"],
	["low_middle", "panel_blocks"],
	["middle", "middle"],
	["low", "arcade_street"],
	["low_middle", "low_middle"],
]
## Dimmer than the districts, so that those stand out.
const AROUND_LIGHT := 0.3
const LIMITS := Rect2(-165, -165, 330, 330)

var _districts: Array[DistrictView] = []
var _around: Array[BlockView] = []
var _surfaces: CitySurfaces
var _crowd := StreetLife.new()
var _street := StreetTraffic.new()
var _gatherings: StreetCrowds
var _shown: GameState
var _air: AirTraffic
var _smoke := Smoke.new()
var _cranes := Cranes.new()
var _mirror_view := SubViewport.new()
var _mirror_camera := Camera3D.new()
var _guard := DetailGuard.new()
var _clock := 0.0
var _gestures := GestureReader.new()
var _look: Tween
## Where the player left the map before it slid to a district, and how much of it was in view.
var _left_at := Vector3.INF
var _left_size := 0.0

@onready var camera: MapCamera = $Camera


func _ready() -> void:
	_gestures.tapped.connect(_on_tapped)
	_gestures.panned.connect(_on_panned)
	_gestures.pinched.connect(_on_pinched)
	get_viewport().msaa_3d = Viewport.MSAA_2X
	camera.position = UP_SHIFT + camera.basis.z * CAMERA_DISTANCE
	camera.closest = CLOSEST
	camera.farthest = FARTHEST
	camera.limits = LIMITS
	camera.cull_mask = 1
	_add_mirror()
	_surfaces = CitySurfaces.new(_mirror_view.get_texture())
	for i in Rules.DISTRICTS:
		var view := DistrictView.new(_surfaces)
		view.position = CityLayout.middle(i)
		_districts.append(view)
		add_child(view)
	_add_streets()
	_add_traffic()
	_add_blocks_around()
	_add_rain()


func _process(delta: float) -> void:
	_clock += delta
	_surfaces.show_time(_clock)
	_mirror_camera.global_transform = camera.global_transform
	_mirror_camera.size = camera.size
	var wanted := get_window().size / 2
	if _mirror_view.size != wanted:
		_mirror_view.size = wanted
	var is_far := camera.size > FAR_VIEW or _guard.step >= 3
	for view in _districts:
		view.show_far(is_far)
	_street.show_far(is_far)
	if OS.has_feature("mobile") and _guard.read(delta):
		drop_detail(_guard.step)


## Makes the city cheaper to draw: first the reflections go, then what surrounds the districts.
func drop_detail(step: int) -> void:
	if step >= 1:
		_mirror_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_surfaces.set_all("mirrored", 0.0)
	if step >= 2:
		_crowd.hide()
		_smoke.hide()
		for block in _around:
			block.hide()


func _unhandled_input(event: InputEvent) -> void:
	_gestures.read(event)


func _notification(what: int) -> void:
	# Android can swallow the finger-up event when the app loses focus.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_gestures.reset()


func show_state(state: GameState) -> void:
	for i in _districts.size():
		_districts[i].show_district(state, state.districts[i])
	var is_new := state != _shown
	_shown = state
	_gatherings.show_state(state, is_new)
	_street.show_state(state, is_new)
	_air.show_state(state)
	_smoke.show_state(state)
	_cranes.show_state(state)


func select(index: int) -> void:
	for i in _districts.size():
		_districts[i].set_selected(i == index)


## Slides the map until the district sits at this point of the screen.
func look_at_district(index: int, screen: Vector2) -> void:
	_remember()
	_slide_to(camera.position + place(index) - camera.ground_at(screen))


## Slides and zooms out until all of these districts sit in this area, unless they already do.
func look_over(districts: Array, area: Rect2) -> void:
	var box := Rect2(middle(districts[0]), Vector2.ZERO)
	for index: int in districts:
		box = box.expand(middle(index))
	if area.encloses(box):
		return
	_remember()
	var wanted := camera.size * maxf(1, maxf(box.size.x / area.size.x, box.size.y / area.size.y))
	wanted = minf(wanted, FARTHEST)
	# Zooming keeps the middle of the screen where it is and stretches everything around it.
	var center := camera.ground_at(get_viewport().get_visible_rect().get_center())
	var there := center + (camera.ground_at(area.get_center()) - center) * wanted / camera.size
	_slide_to(camera.position + camera.ground_at(box.get_center()) - there, wanted)


## Slides back after look_at_district, unless the player has moved the map since.
func look_back() -> void:
	if _left_at != Vector3.INF:
		_slide_to(_left_at, _left_size)
		_left_at = Vector3.INF


## Where the middle of a district is on the screen.
func middle(index: int) -> Vector2:
	return camera.unproject_position(place(index))


## The middle of a district on the ground.
static func place(index: int) -> Vector3:
	return CityLayout.middle(index)


static func district_at(ground: Vector3) -> int:
	return CityLayout.district_at(ground)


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


func _remember() -> void:
	if _left_at == Vector3.INF:
		_left_at = camera.position
		_left_size = camera.size


func _slide_to(target: Vector3, view := camera.size) -> void:
	if _look:
		_look.kill()
	_look = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_look.tween_property(camera, "position", target, LOOK_TIME)
	_look.parallel().tween_property(camera, "size", view, LOOK_TIME)


## Draws the city upside down at half size. The wet streets read that picture.
func _add_mirror() -> void:
	_mirror_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_mirror_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_mirror_camera.far = camera.far
	_mirror_camera.cull_mask = BlockView.MIRROR_LAYER
	_mirror_camera.environment = Environment.new()
	_mirror_camera.environment.background_mode = Environment.BG_COLOR
	_mirror_camera.environment.background_color = Color(0.05, 0.05, 0.047)
	_mirror_view.add_child(_mirror_camera)
	add_child(_mirror_view)


func _add_streets() -> void:
	# Reaches far enough that the smog has ground to cover all the way out.
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 1200.0
	ground.mesh = plane
	ground.material_override = _surfaces.make_road()
	add_child(ground)
	var medians := Medians.new()
	_surfaces.adopt(medians.material)
	add_child(medians)
	var corners: Array[Vector3] = []
	for i in Rules.DISTRICTS:
		for part in DistrictView.BLOCKS:
			corners.append(CityLayout.middle(i) + CityLayout.block_corner(part))
	_crowd.add_crowd("middle", corners)
	for material in _crowd.materials:
		_surfaces.adopt(material)
	add_child(_crowd)


func _add_traffic() -> void:
	_air = AirTraffic.new(_surfaces)
	for material in _street.materials + _air.materials + _smoke.materials:
		_surfaces.adopt(material)
	add_child(_street)
	_gatherings = StreetCrowds.new(_street.flow, _surfaces)
	add_child(_gatherings)
	add_child(_air)
	add_child(_smoke)
	_surfaces.adopt(_cranes.material)
	add_child(_cranes)


## The rest of the city, which the smog swallows further out. These blocks belong to nobody.
func _add_blocks_around() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 3
	for x in range(-2, 3):
		for z in range(-2, 3):
			# The far corner is behind the top bar.
			if maxi(absi(x), absi(z)) <= 1 or x + z < -2 or x + z > 3:
				continue
			for part in DistrictView.BLOCKS:
				var at := Vector3(x, 0, z) * CityLayout.DISTRICT + CityLayout.block_corner(part)
				_add_block_around(at, AROUND[dice.randi() % AROUND.size()])


func _add_block_around(at: Vector3, kind: Array) -> void:
	var block := BlockView.new(_surfaces, false)
	block.position = at
	block.show_look(kind[0], kind[1], "", _around.size())
	block.set_lit(AROUND_LIGHT)
	_around.append(block)
	add_child(block)


## The rain and the color grading, over the city but under the interface.
func _add_rain() -> void:
	var sheet := ColorRect.new()
	sheet.material = Shaders.make(Shaders.FINISH)
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_surfaces.adopt(sheet.material)
	var layer := CanvasLayer.new()
	layer.layer = -1
	layer.add_child(sheet)
	add_child(layer)

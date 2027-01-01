class_name Blimp
extends Node3D
## A corp's blimp. It drifts around one of the corp's districts with the corp's ads on its sides:
## the one with an ad campaign, or else the one that earns the most.

const Shaders := preload("gritty_shaders.gd")
const LONG := 38.0
const WIDE := 6.2
const HEIGHT := 88.0
const SIZE := 1.3
## Beside the middle of the district, so that it doesn't hide the main building.
const ASIDE := Vector3(24.0, 0.0, -48.0)
## How far it wanders from there along its way and to the sides.
const WANDER := Vector3(22.0, 0.0, 10.0)
## Metres a second while it wanders and while it moves to another district.
const DRIFT_SPEED := 1.6
const MOVE_SPEED := 9.0
## How gently it speeds up and slows down.
const PUSH := 0.6
## The second blimp flies higher, so that they can pass each other.
const APART := 16.0
const SCREEN := Vector2(25.0, 6.25)
## The screens lean back, because the map is seen from above.
const LEAN := 0.7

var target := -1

var _owner: int
var _surfaces: CitySurfaces
var _hull := Shaders.make(Vehicles.SHADER)
var _screens := MeshInstance3D.new()
var _dice := RandomNumberGenerator.new()
var _at := Vector3.ZERO
var _speed := Vector3.ZERO
## Where it drifts to next, from its place beside the middle of the district.
var _spot := Vector3.ZERO


func _init(surfaces: CitySurfaces, owner_index: int) -> void:
	_surfaces = surfaces
	_owner = owner_index
	_dice.seed = owner_index + 3
	_surfaces.adopt(_hull)
	var hull := MeshInstance3D.new()
	hull.material_override = _hull
	hull.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hull.name = "Hull"
	add_child(hull)
	_screens.mesh = _make_screens()
	_screens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_screens)
	scale = Vector3.ONE * SIZE
	hide()


func _process(delta: float) -> void:
	if target < 0:
		return
	var goal := CityLayout.middle(target) + ASIDE + _spot
	var way := goal - _at
	if way.length() < 4.0:
		_spot = Vector3(_dice.randf_range(-1, 1), 0, _dice.randf_range(-1, 1)) * WANDER
		_spot = _spot.rotated(Vector3.UP, PI / 4)
	var top := MOVE_SPEED if way.length() > 60.0 else DRIFT_SPEED
	var wanted := way.limit_length(1.0) * minf(top, 0.3 + way.length() * 0.12)
	_speed = _speed.move_toward(wanted, PUSH * delta)
	_at += _speed * delta
	_place()


func show_state(state: GameState) -> void:
	var best := target_for(state, state.corps[_owner])
	visible = best >= 0
	if best < 0:
		target = -1
		return
	if target < 0:
		_at = CityLayout.middle(best) + ASIDE
	target = best
	var corp := state.corps[_owner].id
	var hull: MeshInstance3D = get_node("Hull")
	hull.mesh = _make_hull(DistrictView.color_of(state, _owner))
	var materials := _surfaces.dress(_screens.mesh, "high", corp)
	_screens.set_surface_override_material(0, materials[0])
	_place()


## Which district a corp's blimp belongs over, or -1 when the corp has none.
static func target_for(state: GameState, corp: Corp) -> int:
	var best := -1
	var most := -1
	for district in state.owned_by(corp):
		var worth := Economy.income(state, district) + (10000 if district.campaigned else 0)
		if worth > most:
			most = worth
			best = district.index
	return best


## It stays side on to the player, so that the ads can be read, and turns a little as it goes.
func _place() -> void:
	position = _at + Vector3.UP * (HEIGHT + _owner * APART)
	var along := _speed.dot(Vector3(1, 0, -1).normalized())
	rotation = Vector3(0, PI * 0.75 + 0.05 * clampf(along, -3.0, 3.0), 0)


## The hull points along Z. A line of light in the corp's color runs along each side.
static func _make_hull(color: Color) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_color(Color(0.55, 0.55, 0.58))
	const RINGS := 14
	const SIDES := 16
	for r in RINGS:
		for i in SIDES:
			var corners: Array[Vector3] = []
			for spot: Array in [[r, i], [r, i + 1], [r + 1, i + 1], [r + 1, i]]:
				corners.append(_on_hull(spot[0] / float(RINGS), TAU * spot[1] / SIDES))
			for corner: int in [0, 2, 1, 0, 3, 2]:
				var at := corners[corner]
				tool.set_normal(Vector3(at.x, at.y, at.z * 0.05).normalized())
				tool.set_uv(Vector2(Vehicles.PAINT, 0))
				tool.add_vertex(at)
	for side: float in [-1.0, 1.0]:
		var fin := Vector3(0.4, 5.0, 6.0)
		Vehicles.add_box(tool, fin, Vector3(0, side * 4.2, -LONG * 0.4), Vehicles.PAINT)
		var wing := Vector3(5.0, 0.4, 6.0)
		Vehicles.add_box(tool, wing, Vector3(side * 4.2, 0, -LONG * 0.4), Vehicles.PAINT)
	Vehicles.add_box(tool, Vector3(2.4, 2.0, 8.0), Vector3(0, -WIDE - 0.4, 2), Vehicles.DARK)
	Vehicles.add_box(tool, Vector3(2.5, 0.5, 6.0), Vector3(0, -WIDE - 0.2, 2), Vehicles.LAMP)
	tool.set_color(color)
	for side: float in [-1.0, 1.0]:
		var strip := Vector3(0.4, 0.4, LONG * 0.7)
		Vehicles.add_box(tool, strip, Vector3(side * WIDE, -0.6, 0), Vehicles.GLOW)
	tool.index()
	return tool.commit()


static func _on_hull(along: float, turn: float) -> Vector3:
	var radius := WIDE * pow(sin(along * PI), 0.6)
	return Vector3(cos(turn) * radius, sin(turn) * radius, (along - 0.5) * LONG)


## Both sides use the wide ad of the corp. The numbers in CUSTOM1 are for the sign shader.
static func _make_screens() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_custom_format(1, SurfaceTool.CUSTOM_RGBA_FLOAT)
	for side: float in [-1.0, 1.0]:
		for corner: Vector2 in [
			Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)
		]:
			tool.set_custom(1, Color(0, 0, 0, SCREEN.x / SCREEN.y))
			tool.set_normal(Vector3(side, 0, 0))
			tool.set_uv(corner)
			var along := (0.5 - corner.x) * SCREEN.x * side
			var up := Vector3(-sin(LEAN) * side, cos(LEAN), 0) * (0.5 - corner.y) * SCREEN.y
			var out := Vector3(cos(LEAN) * side, sin(LEAN), 0) * (WIDE + 0.5)
			tool.add_vertex(out + up + Vector3(0, 0, along))
	var mesh := tool.commit()
	mesh.surface_set_name(0, "sign")
	return mesh

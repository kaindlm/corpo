class_name StreetLife
extends Node3D
## People walking round the block, and one street event at a time. None of it affects the game.
## The walking happens on the graphics chip, so a crowd costs the processor nothing.

const Shaders := preload("street_life_shaders.gd")
const Look := preload("gritty_shaders.gd")
const MIRROR_LAYER := 2
const EVENT_FOLDER := "res://assets/city/events/"
## How many people walk round each block, how far their path is from the curb, and which events
## can happen there. The first event is the one shown to begin with.
const LEVELS := {
	"high": {"people": 14, "from_curb": 0.2, "events": ["police"]},
	"high_middle": {"people": 22, "from_curb": 0.6, "events": ["police"]},
	"middle": {"people": 26, "from_curb": 0.6, "events": ["ambulance", "police"]},
	"low_middle": {"people": 30, "from_curb": 0.6, "events": ["ambulance", "police"]},
	"low": {"people": 34, "from_curb": 0.6, "events": ["fire", "ambulance", "police"]},
	"slums": {"people": 40, "from_curb": 0.6, "events": ["police", "ambulance"]},
}
const COATS: Array[Color] = [
	Color(0.1, 0.1, 0.11),
	Color(0.2, 0.17, 0.13),
	Color(0.13, 0.15, 0.18),
	Color(0.24, 0.22, 0.2),
	Color(0.28, 0.1, 0.08),
	Color(0.3, 0.27, 0.12),
]
## Where each event's red and blue lights flash.
const FLASHES := {
	"police": [Vector3(48.8, 1.7, 44.2), Vector3(43.0, 1.7, 47.4)],
	"ambulance": [Vector3(43.2, 2.8, 44.6)],
	"fire": [Vector3(40.7, 2.7, 44.0)],
}
## The burning windows in the Low block: where, and how wide and high the flames are.
const FLAMES: Array[Array] = [
	[Vector3(27.5, 12.9, 21.6), Vector2(2.6, 3.8)],
	[Vector3(29.8, 13.1, 21.6), Vector2(2.8, 4.4)],
	[Vector3(29.8, 16.2, 21.6), Vector2(2.2, 3.2)],
]
const SMOKE: Array[Array] = [
	[Vector3(28.4, 22.5, 21.8), Vector2(9, 18)],
	[Vector3(30.4, 25.0, 21.6), Vector2(11, 21)],
]
## The fire truck's water, which spreads across the view of the camera.
const NOZZLE := Vector3(42.4, 3.2, 44.0)
const TARGET := Vector3(28.7, 12.4, 21.6)
const ACROSS := Vector3(0.707, 0.0, -0.707)

var materials: Array[ShaderMaterial] = []
var event := ""

var _crowd := MultiMesh.new()
var _each := 0
var _events := {}


## places holds the corner of each copy of the block, in the order the copies appear.
## first_look says if the middle block has the first look of its level.
## dress turns a mesh into its materials, so that events share the block's surfaces.
func build(level: String, places: Array[Vector3], dress: Callable, first_look: bool) -> void:
	add_crowd(level, places)
	for title: String in LEVELS[level].events:
		# The burning windows are in the first look of the Low level.
		if title != "fire" or first_look:
			add_event(title, dress)
	show_event(_events.keys()[0])


func show_blocks(count: int) -> void:
	_crowd.visible_instance_count = count * _each


## How many people are walking now.
func people() -> int:
	return _crowd.visible_instance_count


func show_event(title: String) -> void:
	event = title
	for other: String in _events:
		_events[other].visible = other == title


## Moves on to the next event that can happen here.
func next_event() -> void:
	var titles := _events.keys()
	show_event(titles[(titles.find(event) + 1) % titles.size()])


## People who walk round each of these blocks. places holds the corner of each.
func add_crowd(level: String, places: Array[Vector3]) -> void:
	_each = LEVELS[level].people
	var dice := RandomNumberGenerator.new()
	dice.seed = 8
	_crowd.transform_format = MultiMesh.TRANSFORM_3D
	_crowd.use_colors = true
	_crowd.use_custom_data = true
	_crowd.mesh = _person()
	_crowd.instance_count = places.size() * _each
	for i in _crowd.instance_count:
		_crowd.set_instance_transform(i, Transform3D(Basis(), places[int(i / float(_each))]))
		_crowd.set_instance_color(i, COATS[dice.randi() % COATS.size()])
		var way := 1.0 if dice.randf() < 0.5 else -1.0
		var chance := Color(
			dice.randf(), way * dice.randf_range(1.0, 1.7), dice.randf(), dice.randf()
		)
		_crowd.set_instance_custom_data(i, chance)
	var material := Look.make(Shaders.WALKER)
	material.set_shader_parameter("from_curb", LEVELS[level].from_curb)
	materials.append(material)
	for mirrored: bool in [false, true]:
		var shown := MultiMeshInstance3D.new()
		shown.multimesh = _crowd
		shown.material_override = material
		shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shown.custom_aabb = AABB(Vector3(-100, -5, -100), Vector3(250, 10, 250))
		if mirrored:
			shown.scale.y = -1
			shown.layers = MIRROR_LAYER
		add_child(shown)


func add_event(title: String, dress: Callable) -> void:
	var group := Node3D.new()
	var mesh: ArrayMesh = load(EVENT_FOLDER + title + ".res")
	var surfaces: Array[ShaderMaterial] = dress.call(mesh)
	for mirrored: bool in [false, true]:
		var shown := MeshInstance3D.new()
		shown.mesh = mesh
		for i in surfaces.size():
			shown.set_surface_override_material(i, surfaces[i])
		if mirrored:
			shown.scale.y = -1
			shown.layers = MIRROR_LAYER
			shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		group.add_child(shown)
	for at: Vector3 in FLASHES[title]:
		_sprite(group, at, Vector2(9, 8), Look.make(Shaders.FLASH), at.x)
	if title == "fire":
		_add_water(group)
		_sprite(group, Vector3(29, 13.5, 22), Vector2(20, 18), Look.make(Shaders.FIRELIGHT), 0.0)
		for spot in SMOKE:
			var smoke := Look.make(Look.STEAM)
			smoke.set_shader_parameter("tint", Vector3(0.05, 0.045, 0.04))
			smoke.set_shader_parameter("strength", 0.95)
			_sprite(group, spot[0], spot[1], smoke, spot[0].x)
		for spot in FLAMES:
			_sprite(group, spot[0], spot[1], Look.make(Shaders.FLAME), spot[0].x + spot[0].y)
	_events[title] = group
	add_child(group)


func _add_water(group: Node3D) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 25:
		var along := i / 24.0
		var spot := NOZZLE.lerp(TARGET, along) + Vector3.UP * 14.0 * along * (1.0 - along)
		for side: float in [0.0, 1.0]:
			tool.set_uv(Vector2(along, side))
			tool.add_vertex(spot + ACROSS * (side - 0.5) * lerpf(0.2, 2.0, along))
	var water := MeshInstance3D.new()
	water.mesh = tool.commit()
	water.material_override = Look.make(Shaders.JET)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	materials.append(water.material_override)
	group.add_child(water)


func _sprite(
	group: Node3D, at: Vector3, size: Vector2, material: ShaderMaterial, number: float
) -> void:
	var sprite := MeshInstance3D.new()
	sprite.mesh = QuadMesh.new()
	sprite.scale = Vector3(size.x, size.y, 1)
	sprite.position = at
	sprite.material_override = material
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.custom_aabb = AABB(-Vector3.ONE, Vector3.ONE * 2)
	material.set_shader_parameter("seed", fmod(number * 0.37, 1.0))
	group.add_child(sprite)
	materials.append(material)


## One low detail person with an umbrella. UV.x says which part a corner belongs to: 0 skin,
## 1 coat, 2 umbrella, 3 left leg, 4 right leg.
static func _person() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.0, 1.0]:
		add_tube(tool, 3.0 if side < 0 else 4.0, side * 0.1, [[0.07, 0.0], [0.1, 0.85]], 4)
	add_tube(tool, 1.0, 0.0, [[0.25, 0.6], [0.2, 0.95], [0.25, 1.35], [0.08, 1.5]], 6)
	add_tube(tool, 0.0, 0.0, [[0.06, 1.46], [0.12, 1.62], [0.0, 1.78]], 6)
	add_tube(tool, 2.0, 0.0, [[0.75, 1.98], [0.42, 2.17], [0.0, 2.25]], 8)
	tool.index()
	return tool.commit()


static func add_tube(tool: SurfaceTool, part: float, x: float, rings: Array, sides: int) -> void:
	for r in rings.size() - 1:
		for i in sides:
			var corners: Array[Vector3] = []
			for spot: Array in [[r, i], [r, i + 1], [r + 1, i + 1], [r + 1, i]]:
				var turn: float = TAU * spot[1] / sides
				var radius: float = rings[spot[0]][0]
				corners.append(
					Vector3(x + cos(turn) * radius, rings[spot[0]][1], sin(turn) * radius)
				)
			var middle := TAU * (i + 0.5) / sides
			var rise: float = rings[r][0] - rings[r + 1][0]
			var tall: float = rings[r + 1][1] - rings[r][1]
			var normal := Vector3(cos(middle) * tall, rise, sin(middle) * tall).normalized()
			for corner: int in [0, 1, 2, 0, 2, 3]:
				tool.set_normal(normal)
				tool.set_uv(Vector2(part, 0))
				tool.add_vertex(corners[corner])

class_name Vehicles
extends RefCounted
## Models of what moves through the city, and the shaders that light and move them.
## The corners of a model say which part they belong to in UV.x. See the constants.

## Painted in the color of the vehicle.
const PAINT := 0.0
const DARK := 1.0
const LAMP := 2.0
const TAIL := 3.0
## Glows in the color of the vehicle.
const GLOW := 4.0
const GLASS := 5.0
const METAL := 6.0
const LEAF := 7.0
const RED_BEACON := 8.0
const BLUE_BEACON := 9.0
## The lamps of a traffic light: red, yellow and green for most lanes, then the same for turning
## left. Each instance says in its color what it shows: red holds the first light and green the
## second, as 0, 0.5 or 1.
const SIGNAL := 10.0

const SHADER := "
shader_type spatial;
render_mode unshaded;
#include_shared
varying vec3 place;
varying vec3 color;
void vertex() {
	vec3 normal = normalize(mat3(MODEL_MATRIX) * NORMAL);
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float part = UV.x;
	float light = 0.25 + 0.6 * max(normal.y, 0.0) + 0.42 * max(normal.x, 0.0);
	light += 0.16 * max(normal.z, 0.0);
	// Wet paint and glass catch the sky where they lean toward it.
	float shine = pow(max(dot(normal, normalize(vec3(0.35, 0.8, 0.1))), 0.0), 6.0);
	color = COLOR.rgb * light + vec3(0.10, 0.11, 0.12) * shine;
	color = part > 0.5 ? vec3(0.035, 0.037, 0.042) * light : color;
	color = part > 1.5 ? vec3(1.6, 1.4, 1.05) : color;
	color = part > 2.5 ? vec3(0.9, 0.04, 0.025) * (COLOR.a > 1.5 ? 2.2 : 1.0) : color;
	color = part > 3.5 ? COLOR.rgb * 1.7 : color;
	color = part > 4.5 ? vec3(0.03, 0.045, 0.055) + vec3(0.14, 0.19, 0.22) * shine : color;
	color = part > 5.5 ? vec3(0.34, 0.34, 0.33) * light : color;
	color = part > 6.5 ? vec3(0.13, 0.22, 0.08) * light : color;
	/* Red and blue beacons take turns. */
	float beat = fract(clock * 1.6 + place.x * 0.01);
	color = part > 7.5 ? vec3(2.6, 0.06, 0.05) * (beat < 0.5 ? 1.0 : 0.12) : color;
	color = part > 8.5 ? vec3(0.08, 0.3, 2.8) * (beat < 0.5 ? 0.12 : 1.0) : color;
	if (part > 9.5) {
		float lamp = part - 10.0;
		float shown = (lamp > 2.5 ? COLOR.g : COLOR.r) * 2.0;
		lamp = mod(lamp + 0.01, 3.0);
		vec3 hue = lamp < 0.5 ? vec3(2.3, 0.1, 0.05) : vec3(2.2, 1.15, 0.05);
		hue = lamp > 1.5 ? vec3(0.08, 2.1, 0.6) : hue;
		color = hue * (abs(floor(lamp) - shown) < 0.25 ? 1.0 : 0.07);
	}
}
void fragment() {
	float away = smoothstep(clear_radius, clear_radius + 24.0, length(place.xz - vec2(24.0)));
	ALBEDO = mix(color * 0.45, SMOG, smog_at(place) * mix(0.6, 1.0, away));
}
"
## The shade under a vehicle and the beam in front of it, both flat on the road. UV runs across
## each of them, and UV2.x is 1 for the beam.
const ON_ROAD := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, shadows_disabled;
#include_shared
varying float beam;
void vertex() {
	beam = UV2.x;
}
void fragment() {
	vec2 at = abs(UV - 0.5) * 2.0;
	float shade = smoothstep(1.0, 0.55, at.x) * smoothstep(1.0, 0.7, at.y) * 0.75;
	float light = smoothstep(1.0, 0.1, at.x) * pow(1.0 - UV.y, 1.6) * smoothstep(0.0, 0.06, UV.y);
	ALBEDO = vec3(1.0, 0.86, 0.62) * light * 0.16 * beam;
	ALPHA = shade * (1.0 - beam);
}
"

const CAR := 4.5
const TRUCK := 11.4


## The outline of each kind of car from the side, as distance forward and height.
static func sedan() -> ArrayMesh:
	var tool := _start()
	_add_sedan(tool)
	return _finish(tool)


static func taxi() -> ArrayMesh:
	var tool := _start()
	_add_sedan(tool)
	add_box(tool, Vector3(0.95, 0.24, 0.34), Vector3(0, 1.62, -0.2), LAMP)
	for side: float in [-1.0, 1.0]:
		for i in 6:
			var at := Vector3(side * 0.97, 0.66 + 0.09 * (i % 2), -1.05 + 0.4 * i)
			add_box(tool, Vector3(0.03, 0.09, 0.4), at, DARK)
	return _finish(tool)


## A low car with a single bar of light across each end.
static func wedge() -> ArrayMesh:
	var tool := _start()
	var outline: Array[Vector2] = [
		Vector2(-2.25, 0.32),
		Vector2(2.2, 0.32),
		Vector2(2.3, 0.55),
		Vector2(0.6, 1.22),
		Vector2(-0.7, 1.28),
		Vector2(-2.1, 1.0),
		Vector2(-2.3, 0.75),
	]
	_add_body(tool, outline, 0.98, 0.42)
	_add_screen(tool, Vector2(1.75, 0.77), Vector2(0.62, 1.21), 0.98)
	_add_screen(tool, Vector2(-0.75, 1.28), Vector2(-1.75, 1.07), 0.98)
	_add_side_windows(tool, [[Vector2(-1.5, 0.9), Vector2(1.0, 0.9), 1.18]], 0.98)
	_add_wheels(tool, 1.42, 0.36, 0.9)
	add_box(tool, Vector3(1.8, 0.09, 0.08), Vector3(0, 0.6, 2.27), LAMP)
	add_box(tool, Vector3(1.8, 0.1, 0.08), Vector3(0, 0.82, -2.28), TAIL)
	for side: float in [-1.0, 1.0]:
		add_box(tool, Vector3(0.05, 0.06, 2.2), Vector3(side * 0.99, 0.36, 0), GLOW)
	return _finish(tool)


static func van() -> ArrayMesh:
	var tool := _start()
	var outline: Array[Vector2] = [
		Vector2(-2.5, 0.35),
		Vector2(2.5, 0.35),
		Vector2(2.55, 1.0),
		Vector2(2.1, 1.25),
		Vector2(1.6, 2.15),
		Vector2(-2.4, 2.25),
		Vector2(-2.5, 1.2),
	]
	_add_body(tool, outline, 0.98, 0.1)
	_add_screen(tool, Vector2(2.08, 1.3), Vector2(1.63, 2.08), 0.98)
	_add_side_windows(tool, [[Vector2(0.55, 1.3), Vector2(1.75, 1.3), 1.95]], 0.98)
	_add_wheels(tool, 1.6, 0.38, 0.92)
	_add_lights(tool, 2.55, 0.8)
	_add_bumpers(tool, 2.55)
	# A rack with crates on the roof, and the seams of the back doors.
	for z: float in [-1.8, -0.6, 0.6]:
		add_box(tool, Vector3(1.7, 0.07, 0.07), Vector3(0, 2.36, z), METAL)
	add_box(tool, Vector3(1.0, 0.4, 1.1), Vector3(0.2, 2.58, -1.2), DARK)
	add_box(tool, Vector3(0.7, 0.3, 0.7), Vector3(-0.3, 2.53, 0.2), METAL)
	add_box(tool, Vector3(0.05, 1.5, 0.05), Vector3(0, 1.3, -2.47), DARK)
	return _finish(tool)


## White with dark ends, and a bar of beacons on the roof.
static func police() -> ArrayMesh:
	var tool := _start()
	_add_sedan(tool)
	add_box(tool, Vector3(1.5, 0.05, 1.0), Vector3(0, 0.86, 1.62), DARK)
	add_box(tool, Vector3(1.5, 0.05, 0.42), Vector3(0, 0.99, -1.98), DARK)
	for side: float in [-1.0, 1.0]:
		add_box(tool, Vector3(0.03, 0.14, 3.6), Vector3(side * 0.97, 0.72, 0), GLOW)
	_add_beacons(tool, Vector3(0, 1.57, -0.25))
	return _finish(tool)


static func ambulance() -> ArrayMesh:
	var tool := _start()
	var outline: Array[Vector2] = [
		Vector2(-2.5, 0.35),
		Vector2(2.5, 0.35),
		Vector2(2.55, 1.0),
		Vector2(1.9, 1.3),
		Vector2(1.5, 2.1),
		Vector2(1.1, 2.6),
		Vector2(-2.5, 2.6),
	]
	_add_body(tool, outline, 1.02, 0.03)
	_add_screen(tool, Vector2(1.88, 1.34), Vector2(1.53, 2.04), 1.0)
	_add_side_windows(tool, [[Vector2(0.75, 1.35), Vector2(1.7, 1.35), 2.0]], 1.0)
	_add_wheels(tool, 1.6, 0.4, 0.94)
	_add_lights(tool, 2.55, 0.8)
	_add_bumpers(tool, 2.55)
	# A cross on the roof, for those who look down on it.
	add_box(tool, Vector3(0.36, 0.06, 1.5), Vector3(0, 2.62, -1.0), TAIL)
	add_box(tool, Vector3(1.3, 0.06, 0.4), Vector3(0, 2.62, -1.0), TAIL)
	for side: float in [-1.0, 1.0]:
		add_box(tool, Vector3(0.05, 0.28, 4.4), Vector3(side * 1.03, 1.05, -0.2), TAIL)
	_add_beacons(tool, Vector3(0, 2.68, 0.75))
	return _finish(tool)


static func _add_beacons(tool: SurfaceTool, at: Vector3) -> void:
	add_box(tool, Vector3(0.66, 0.2, 0.36), at + Vector3.LEFT * 0.36, RED_BEACON)
	add_box(tool, Vector3(0.66, 0.2, 0.36), at + Vector3.RIGHT * 0.36, BLUE_BEACON)


## The way down to the parking under a district. It fills its side street and opens along +Z:
## cars come out on its left and drive in on its right, as seen from the avenue.
static func garage() -> ArrayMesh:
	var tool := _start()
	const DEEP := 13.0
	const HIGH := 4.7
	add_box(tool, Vector3(12.4, 0.5, DEEP), Vector3(0, HIGH, 0), PAINT)
	add_box(tool, Vector3(12.4, HIGH, 0.4), Vector3(0, HIGH / 2, -DEEP / 2 + 0.2), DARK)
	for x: float in [-6.0, 0.0, 6.0]:
		add_box(tool, Vector3(0.5, HIGH, DEEP), Vector3(x, HIGH / 2, 0), PAINT)
	add_box(tool, Vector3(11.4, 0.06, DEEP - 0.4), Vector3(0, 0.06, 0), DARK)
	# What can be seen from above: a garden with a skylight, and the lamps over both lanes.
	for side: float in [-1.0, 1.0]:
		add_box(tool, Vector3(4.6, 0.6, DEEP - 3.2), Vector3(side * 3.2, HIGH + 0.5, -0.9), LEAF)
		add_box(tool, Vector3(3.6, 0.16, 0.3), Vector3(side * 3.0, HIGH - 0.4, DEEP / 2), LAMP)
	add_box(tool, Vector3(0.9, 0.2, DEEP - 4.0), Vector3(0, HIGH + 0.35, -0.9), LAMP)
	add_box(tool, Vector3(12.4, 1.1, 0.3), Vector3(0, HIGH + 0.3, DEEP / 2 + 0.1), DARK)
	for i in 3:
		var at := Vector3(-3.0 + (i - 1) * 1.1, HIGH + 0.3, DEEP / 2 + 0.28)
		add_box(tool, Vector3(0.7, 0.4, 0.06), at, GLOW)
	return _finish(tool)


## A mast at the curb with its light over the lanes. The light takes the color of the instance.
## Cars come from behind it, and the curb is on their right.
static func signal_mast() -> ArrayMesh:
	var tool := _start()
	add_box(tool, Vector3(0.26, 6.9, 0.26), Vector3(0, 3.45, 0), METAL)
	add_box(tool, Vector3(13.2, 0.2, 0.2), Vector3(6.6, 6.9, 0), METAL)
	# One for each lane. The lane next to the median turns left.
	for lane in RoadNetwork.LANES.size():
		var x := StreetTraffic.MAST_AT - RoadNetwork.LANES[lane]
		var first := SIGNAL + (3.0 if lane == 0 else 0.0)
		add_box(tool, Vector3(1.15, 3.1, 0.36), Vector3(x, 6.2, 0), DARK)
		for lamp in 3:
			# They shine to both sides, so that the camera sees every light in the city.
			var at := Vector3(x, 7.15 - lamp * 0.95, 0)
			add_box(tool, Vector3(0.74, 0.74, 0.52), at, first + lamp)
			add_box(tool, Vector3(0.9, 0.08, 0.95), at + Vector3.UP * 0.43, DARK)
	return _finish(tool)


## What a car looks like from far away.
static func far_car() -> ArrayMesh:
	var tool := _start()
	add_box(tool, Vector3(1.95, 0.7, 4.5), Vector3(0, 0.7, 0), PAINT)
	add_box(tool, Vector3(1.6, 0.6, 2.2), Vector3(0, 1.3, -0.3), GLASS)
	add_box(tool, Vector3(1.4, 0.1, 1.5), Vector3(0, 1.62, -0.3), PAINT)
	add_box(tool, Vector3(1.8, 0.3, 0.2), Vector3(0, 0.75, 2.25), LAMP)
	add_box(tool, Vector3(1.8, 0.3, 0.2), Vector3(0, 0.75, -2.25), TAIL)
	return _finish(tool)


static func truck() -> ArrayMesh:
	var tool := _start()
	# The container, with ribs along its sides and roof, and doors at the back.
	add_box(tool, Vector3(2.4, 2.6, 8.2), Vector3(0, 2.45, -1.7), PAINT)
	for i in 10:
		var z := -5.5 + i * 0.85
		for side: float in [-1.0, 1.0]:
			add_box(tool, Vector3(0.1, 2.4, 0.3), Vector3(side * 1.23, 2.45, z), PAINT)
		add_box(tool, Vector3(2.3, 0.08, 0.3), Vector3(0, 3.78, z), PAINT)
	for y: float in [1.2, 3.7]:
		for side: float in [-1.0, 1.0]:
			add_box(tool, Vector3(0.18, 0.18, 8.3), Vector3(side * 1.22, y, -1.7), METAL)
	for x: float in [-0.8, -0.3, 0.3, 0.8]:
		add_box(tool, Vector3(0.06, 2.3, 0.06), Vector3(x, 2.45, -5.84), METAL)
	add_box(tool, Vector3(1.6, 0.3, 11.0), Vector3(0, 0.85, -0.3), DARK)
	# The cab.
	var outline: Array[Vector2] = [
		Vector2(2.75, 0.55),
		Vector2(5.55, 0.55),
		Vector2(5.6, 1.7),
		Vector2(5.2, 3.0),
		Vector2(2.95, 3.15),
		Vector2(2.75, 2.8),
	]
	_add_body(tool, outline, 1.22, 0.06, METAL)
	_add_screen(tool, Vector2(5.58, 1.8), Vector2(5.22, 2.9), 1.2)
	_add_side_windows(tool, [[Vector2(3.9, 1.85), Vector2(5.2, 1.85), 2.7]], 1.22)
	add_box(tool, Vector3(2.0, 0.35, 1.0), Vector3(0, 3.3, 3.6), METAL)
	add_box(tool, Vector3(2.3, 0.3, 0.2), Vector3(0, 0.6, 5.62), DARK)
	for side: float in [-1.0, 1.0]:
		add_box(tool, Vector3(0.5, 0.24, 0.12), Vector3(side * 0.85, 0.95, 5.62), LAMP)
		add_box(tool, Vector3(0.4, 0.2, 0.1), Vector3(side * 0.95, 1.0, -5.86), TAIL)
		add_box(tool, Vector3(0.12, 0.5, 0.25), Vector3(side * 1.42, 2.2, 5.1), DARK)
		add_box(tool, Vector3(0.16, 1.9, 0.16), Vector3(side * 1.05, 2.7, 2.68), METAL)
		add_box(tool, Vector3(0.05, 0.1, 7.6), Vector3(side * 1.3, 1.35, -1.7), GLOW)
		for z: float in [-5.0, -3.9, 1.9, 4.5]:
			_add_wheel(tool, Vector3(side * 1.05, 0.5, z), 0.5, 0.36)
	return _finish(tool)


static func drone() -> ArrayMesh:
	var tool := _start()
	add_box(tool, Vector3(1.3, 0.5, 2.3), Vector3(0, 0.1, 0), METAL)
	add_box(tool, Vector3(0.9, 0.3, 1.3), Vector3(0, 0.45, 0.1), DARK)
	add_box(tool, Vector3(1.1, 0.95, 1.4), Vector3(0, -0.75, 0), PAINT)
	add_box(tool, Vector3(1.16, 0.14, 1.46), Vector3(0, -0.6, 0), GLOW)
	add_box(tool, Vector3(0.7, 0.2, 0.1), Vector3(0, 0.1, 1.17), LAMP)
	for side: float in [-1.0, 1.0]:
		add_box(tool, Vector3(0.1, 0.8, 1.9), Vector3(side * 0.85, -0.9, 0), DARK)
		for z: float in [-1.25, 1.25]:
			var hub := Vector3(side * 2.2, 0.35, z)
			add_box(tool, Vector3(1.9, 0.16, 0.24), Vector3(side * 1.3, 0.22, z), DARK)
			_add_ring(tool, hub, 1.02, 0.86, GLOW)
			_add_ring(tool, hub + Vector3.DOWN * 0.03, 0.86, 0.0, DARK)
	return _finish(tool)


## The shade and the beam of a vehicle this long and wide.
static func on_road(long: float, wide: float) -> ArrayMesh:
	var tool := _start()
	var front := long / 2
	_add_flat(tool, [-front - 0.5, front + 0.5], [wide * 0.75, wide * 0.75], 0.0)
	_add_flat(tool, [front - 0.2, front + 8.5], [wide * 0.5, wide * 1.3], 1.0)
	return _finish(tool)


static func add_box(tool: SurfaceTool, size: Vector3, middle: Vector3, part: float) -> void:
	for axis in 3:
		for side: float in [-1.0, 1.0]:
			var out := Vector3.ZERO
			out[axis] = side
			var across := Vector3.ZERO
			across[(axis + 1) % 3] = side
			var up := Vector3.ZERO
			up[(axis + 2) % 3] = 1.0
			var corners: Array[Vector3] = []
			for spot: Array in [[-1, -1], [-1, 1], [1, 1], [1, -1]]:
				corners.append(middle + (out + across * spot[0] + up * spot[1]) * size / 2)
			_add_quad(tool, corners, out, part)


static func _start() -> SurfaceTool:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	return tool


static func _finish(tool: SurfaceTool) -> ArrayMesh:
	tool.index()
	return tool.commit()


## Turns the corners round if they face away from the normal.
static func _add_quad(
	tool: SurfaceTool, corners: Array[Vector3], normal: Vector3, part: float
) -> void:
	# Godot draws the side on which the corners run clockwise.
	var front := (corners[2] - corners[0]).cross(corners[1] - corners[0])
	var order := [0, 1, 2, 0, 2, 3] if front.dot(normal) > 0 else [0, 2, 1, 0, 3, 2]
	for corner: int in order:
		tool.set_normal(normal)
		tool.set_uv(Vector2(part, 0))
		tool.add_vertex(corners[corner])


static func _add_sedan(tool: SurfaceTool) -> void:
	var outline: Array[Vector2] = [
		Vector2(-2.2, 0.35),
		Vector2(2.2, 0.35),
		Vector2(2.25, 0.72),
		Vector2(1.15, 0.92),
		Vector2(0.45, 1.44),
		Vector2(-1.0, 1.48),
		Vector2(-1.75, 1.0),
		Vector2(-2.25, 0.92),
	]
	_add_body(tool, outline, 0.95, 0.34)
	_add_screen(tool, Vector2(1.12, 0.95), Vector2(0.48, 1.42), 0.95)
	_add_screen(tool, Vector2(-1.04, 1.46), Vector2(-1.72, 1.03), 0.95)
	var windows := [
		[Vector2(-0.2, 0.98), Vector2(0.85, 0.98), 1.38],
		[Vector2(-1.35, 0.98), Vector2(-0.3, 0.98), 1.38],
	]
	_add_side_windows(tool, windows, 0.95)
	_add_wheels(tool, 1.4, 0.35, 0.88)
	_add_lights(tool, 2.25, 0.68)
	_add_bumpers(tool, 2.25)
	# Mirrors, and the seam round the hood.
	for side: float in [-1.0, 1.0]:
		add_box(tool, Vector3(0.16, 0.13, 0.12), Vector3(side * 1.0, 1.02, 0.85), DARK)
	add_box(tool, Vector3(1.5, 0.02, 0.05), Vector3(0, 0.95, 1.1), DARK)


## Pushes a side outline across the width of a vehicle. It narrows by lean for each metre above
## the belt line, as cabins do.
static func _add_body(
	tool: SurfaceTool, outline: Array[Vector2], half: float, lean: float, part := PAINT
) -> void:
	var middle := Vector2.ZERO
	for corner in outline:
		middle += corner / outline.size()
	for i in outline.size():
		var from := outline[i]
		var to := outline[(i + 1) % outline.size()]
		var out := Vector3(0, -(to.x - from.x), to.y - from.y).normalized()
		var strip: Array[Vector3] = [
			_spot(from, half, lean),
			_spot(to, half, lean),
			_spot(to, -half, lean),
			_spot(from, -half, lean),
		]
		_add_quad(tool, strip, out, part)
		for side: float in [-1.0, 1.0]:
			var fan: Array[Vector3] = [
				_spot(middle, half * side, lean),
				_spot(from, half * side, lean),
				_spot(to, half * side, lean),
				_spot(middle, half * side, lean),
			]
			_add_quad(tool, fan, Vector3(side, lean * 0.5, 0).normalized(), part)


static func _spot(at: Vector2, half: float, lean: float) -> Vector3:
	return Vector3(signf(half) * (absf(half) - maxf(0.0, at.y - 0.95) * lean), at.y, at.x)


## A windshield or rear window between two points of the outline.
static func _add_screen(tool: SurfaceTool, low: Vector2, high: Vector2, half: float) -> void:
	var out := Vector3(0, absf(low.x - high.x), signf(low.x - high.x) * absf(high.y - low.y))
	if low.y > high.y:
		out.z = -absf(out.z)
	out = out.normalized()
	var corners: Array[Vector3] = []
	for spot: Array in [[low, -1.0], [low, 1.0], [high, 1.0], [high, -1.0]]:
		var narrow := half - 0.12 - maxf(0.0, spot[0].y - 0.95) * 0.3
		corners.append(Vector3(spot[1] * narrow, spot[0].y, spot[0].x) + out * 0.03)
	_add_quad(tool, corners, out, GLASS)


## Each window is its two lower corners and the height of its top.
static func _add_side_windows(tool: SurfaceTool, windows: Array, half: float) -> void:
	for window: Array in windows:
		var back: Vector2 = window[0]
		var front: Vector2 = window[1]
		for side: float in [-1.0, 1.0]:
			var corners: Array[Vector3] = [
				Vector3(side * (half + 0.02), back.y, back.x),
				Vector3(side * (half + 0.02), front.y, front.x),
				Vector3(side * (half - 0.09), window[2], front.x - 0.4),
				Vector3(side * (half - 0.09), window[2], back.x + 0.12),
			]
			_add_quad(tool, corners, Vector3(side, 0.35, 0).normalized(), GLASS)


static func _add_lights(tool: SurfaceTool, front: float, high: float) -> void:
	for side: float in [-1.0, 1.0]:
		add_box(tool, Vector3(0.46, 0.16, 0.08), Vector3(side * 0.64, high, front), LAMP)
		add_box(tool, Vector3(0.46, 0.15, 0.08), Vector3(side * 0.64, high + 0.08, -front), TAIL)


static func _add_bumpers(tool: SurfaceTool, front: float) -> void:
	for end: float in [-1.0, 1.0]:
		add_box(tool, Vector3(1.9, 0.18, 0.16), Vector3(0, 0.44, end * front), DARK)
		add_box(tool, Vector3(0.5, 0.12, 0.04), Vector3(0, 0.6, end * (front + 0.04)), METAL)


static func _add_wheels(tool: SurfaceTool, apart: float, radius: float, half: float) -> void:
	for side: float in [-1.0, 1.0]:
		for end: float in [-1.0, 1.0]:
			_add_wheel(tool, Vector3(side * half, radius, end * apart), radius, 0.22)


## A tire with a metal hub on its outer side.
static func _add_wheel(tool: SurfaceTool, at: Vector3, radius: float, wide: float) -> void:
	const SIDES := 8
	var out := Vector3(signf(at.x), 0, 0)
	for i in SIDES:
		var from := _on_wheel(TAU * i / SIDES)
		var to := _on_wheel(TAU * (i + 1) / SIDES)
		var tread: Array[Vector3] = [
			at + from * radius + out * wide / 2,
			at + to * radius + out * wide / 2,
			at + to * radius - out * wide / 2,
			at + from * radius - out * wide / 2,
		]
		_add_quad(tool, tread, (from + to).normalized(), DARK)
		for face: Array in [[radius, wide / 2, DARK], [radius * 0.55, wide / 2 + 0.02, METAL]]:
			var middle: Vector3 = at + out * face[1]
			var fan: Array[Vector3] = [
				middle, middle + from * face[0], middle + to * face[0], middle
			]
			_add_quad(tool, fan, out, face[2])


static func _on_wheel(turn: float) -> Vector3:
	return Vector3(0, sin(turn), cos(turn))


## A flat ring that faces up, or a disc when the inner radius is 0.
static func _add_ring(
	tool: SurfaceTool, at: Vector3, outer: float, inner: float, part: float
) -> void:
	const SIDES := 12
	for i in SIDES:
		var from := Vector3(cos(TAU * i / SIDES), 0, sin(TAU * i / SIDES))
		var to := Vector3(cos(TAU * (i + 1) / SIDES), 0, sin(TAU * (i + 1) / SIDES))
		var corners: Array[Vector3] = [
			at + from * outer, at + to * outer, at + to * inner, at + from * inner
		]
		_add_quad(tool, corners, Vector3.UP, part)


## A flat piece on the road from one distance forward to another, with a width at each end.
static func _add_flat(tool: SurfaceTool, ends: Array, wide: Array, beam: float) -> void:
	var high := 0.05 + 0.02 * beam
	for spot: Array in [[0, -1], [1, 1], [1, -1], [0, -1], [0, 1], [1, 1]]:
		var end: int = spot[0]
		tool.set_normal(Vector3.UP)
		tool.set_uv(Vector2(spot[1] * 0.5 + 0.5, end))
		tool.set_uv2(Vector2(beam, 0))
		tool.add_vertex(Vector3(spot[1] * wide[end], high, ends[end]))

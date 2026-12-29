class_name Vehicles
extends RefCounted
## Models of what moves through the city, made from boxes, and the shader that moves the cars.
## The corners of a model say which part they belong to in UV.x: 0 is painted in the color of
## the vehicle, 1 is dark, 2 is a white lamp, 3 a red lamp, 4 glows in the color of the vehicle.

const PAINT := 0.0
const DARK := 1.0
const LAMP := 2.0
const TAIL := 3.0
const GLOW := 4.0

## With circles on, each car drives round the square whose half side is in INSTANCE_CUSTOM.z,
## so moving them costs the processor nothing. INSTANCE_CUSTOM.x is where it starts, y its speed.
const SHADER := "
shader_type spatial;
render_mode unshaded;
#include_shared
uniform float circles = 0.0;
varying vec3 place;
varying vec3 color;
void vertex() {
	vec3 normal = NORMAL;
	if (circles > 0.5) {
		float side = INSTANCE_CUSTOM.z * 2.0;
		float far = mod(INSTANCE_CUSTOM.x * side * 4.0 + clock * INSTANCE_CUSTOM.y, side * 4.0);
		float leg = floor(far / side);
		float along = far - leg * side - side * 0.5;
		// Clockwise from above, so that the curb is on the right.
		float turn = -leg * 1.5707963;
		vec2 ahead = vec2(cos(turn), -sin(turn));
		vec2 right = vec2(-ahead.y, ahead.x);
		vec2 at = ahead * along - right * side * 0.5;
		vec2 spot = at + ahead * VERTEX.z + right * VERTEX.x;
		VERTEX = vec3(spot.x, VERTEX.y, spot.y);
		vec2 flat_normal = ahead * normal.z + right * normal.x;
		normal = vec3(flat_normal.x, normal.y, flat_normal.y);
	} else {
		normal = normalize(mat3(MODEL_MATRIX) * normal);
	}
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float light = 0.25 + 0.55 * max(normal.y, 0.0) + 0.3 * max(normal.x, 0.0);
	light += 0.15 * max(normal.z, 0.0);
	color = COLOR.rgb * light;
	color = UV.x > 0.5 ? vec3(0.03, 0.032, 0.038) * light : color;
	color = UV.x > 1.5 ? vec3(1.6, 1.4, 1.05) : color;
	color = UV.x > 2.5 ? vec3(0.9, 0.05, 0.03) : color;
	color = UV.x > 3.5 ? COLOR.rgb * 1.7 : color;
}
void fragment() {
	ALBEDO = mix(color * 0.45, SMOG, smog_at(place));
}
"


static func car() -> ArrayMesh:
	return _from_boxes(
		[
			[Vector3(1.9, 0.8, 4.4), Vector3(0, 0.75, 0), PAINT],
			[Vector3(1.6, 0.6, 2.2), Vector3(0, 1.4, -0.2), DARK],
			[Vector3(1.7, 0.3, 0.2), Vector3(0, 0.8, 2.25), LAMP],
			[Vector3(1.7, 0.3, 0.2), Vector3(0, 0.8, -2.25), TAIL],
		]
	)


static func truck() -> ArrayMesh:
	return _from_boxes(
		[
			[Vector3(2.7, 2.9, 8.5), Vector3(0, 2.4, -1.6), PAINT],
			[Vector3(0.35, 0.3, 8.6), Vector3(1.25, 3.8, -1.6), GLOW],
			[Vector3(0.35, 0.3, 8.6), Vector3(-1.25, 3.8, -1.6), GLOW],
			[Vector3(2.5, 0.7, 11.4), Vector3(0, 0.6, 0), DARK],
			[Vector3(2.5, 2.3, 2.3), Vector3(0, 1.9, 4.3), DARK],
			[Vector3(2.3, 0.35, 0.2), Vector3(0, 0.9, 5.6), LAMP],
			[Vector3(2.5, 0.35, 0.2), Vector3(0, 1.0, -6.0), TAIL],
		]
	)


static func drone() -> ArrayMesh:
	var boxes := [
		[Vector3(1.5, 0.7, 2.1), Vector3.ZERO, DARK],
		[Vector3(5.4, 0.25, 0.4), Vector3(0, 0.2, 1.2), DARK],
		[Vector3(5.4, 0.25, 0.4), Vector3(0, 0.2, -1.2), DARK],
		[Vector3(1.2, 1.1, 1.4), Vector3(0, -0.9, 0), PAINT],
		[Vector3(0.7, 0.3, 0.3), Vector3(0, 0.1, 1.1), LAMP],
	]
	for x: float in [-2.7, 2.7]:
		for z: float in [-1.2, 1.2]:
			boxes.append([Vector3(1.7, 0.12, 1.7), Vector3(x, 0.42, z), GLOW])
	return _from_boxes(boxes)


## Each box is its size, its middle and its part.
static func _from_boxes(boxes: Array) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for box: Array in boxes:
		add_box(tool, box[0], box[1], box[2])
	tool.index()
	return tool.commit()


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
			for corner: int in [0, 1, 2, 0, 2, 3]:
				tool.set_normal(out)
				tool.set_uv(Vector2(part, 0))
				tool.add_vertex(corners[corner])

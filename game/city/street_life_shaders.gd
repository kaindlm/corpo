extends RefCounted
## Shaders for the walking people and the street events. See gritty_shaders.gd for the rest.

## INSTANCE_CUSTOM holds where on the path a person starts, their speed and direction, which side
## of the path they keep to, and which umbrella they carry.
const WALKER := "
shader_type spatial;
render_mode unshaded, cull_disabled;
#include_shared
uniform float from_curb = 0.6;
varying vec3 place;
varying vec3 color;
const float LOW = 6.5;
const float HIGH = 39.5;
void vertex() {
	float keep = from_curb + (INSTANCE_CUSTOM.z - 0.5) * min(from_curb, 0.5);
	float side = HIGH - LOW - 2.0 * keep;
	float speed = INSTANCE_CUSTOM.y;
	float far = mod(INSTANCE_CUSTOM.x * side * 4.0 + clock * speed, side * 4.0);
	float leg = floor(far / side);
	float along = far - leg * side;
	vec2 at = vec2(along, side);
	vec2 way = vec2(1.0, 0.0);
	if (leg > 2.5) {
		at = vec2(0.0, along);
		way = vec2(0.0, 1.0);
	} else if (leg > 1.5) {
		at = vec2(side - along, 0.0);
		way = vec2(-1.0, 0.0);
	} else if (leg > 0.5) {
		at = vec2(side, side - along);
		way = vec2(0.0, -1.0);
	}
	way *= sign(speed);
	float stride = far * 4.2;
	float part = UV.x;
	vec3 spot = VERTEX;
	if (part > 2.5) {
		float swing = sin(stride) * (part > 3.5 ? 1.0 : -1.0);
		spot.z += swing * 0.34 * (0.85 - spot.y);
	}
	spot.y += part < 2.5 ? abs(cos(stride)) * 0.04 : 0.0;
	bool covered = INSTANCE_CUSTOM.w > 0.3;
	if (part > 1.5 && part < 2.5 && !covered) {
		spot = vec3(0.0, 1.6, 0.0);
	}
	vec2 right = vec2(way.y, -way.x);
	vec2 flat_spot = right * spot.x + way * spot.z;
	VERTEX = vec3(LOW + keep + at.x + flat_spot.x, 0.17 + spot.y, LOW + keep + at.y + flat_spot.y);
	vec2 flat_normal = right * NORMAL.x + way * NORMAL.z;
	vec3 facing = vec3(flat_normal.x, NORMAL.y, flat_normal.y);
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float pick = fract(INSTANCE_CUSTOM.w * 17.0);
	vec3 cover = pick < 0.5 ? vec3(0.06, 0.06, 0.07) : vec3(0.42, 0.42, 0.4);
	cover = pick < 0.18 ? vec3(0.4, 0.06, 0.05) : cover;
	color = vec3(0.4, 0.26, 0.2);
	color = part > 0.5 ? COLOR.rgb : color;
	color = part > 1.5 ? cover : color;
	color = part > 2.5 ? vec3(0.05, 0.05, 0.06) : color;
	color *= 0.45 + 0.5 * max(facing.y, 0.0) + 0.3 * max(facing.x, 0.0) + 0.2 * max(facing.z, 0.0);
}
void fragment() {
	ALBEDO = mix(color * 0.5, SMOG, smog_at(place));
}
"

## Red and blue take turns, with a quick double blink as real light bars do.
const FLASH := "
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
uniform float clock = 0.0;
uniform float seed = 0.0;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(normalize(INV_VIEW_MATRIX[0].xyz) * length(MODEL_MATRIX[0].xyz), 0.0),
		vec4(normalize(INV_VIEW_MATRIX[1].xyz) * length(MODEL_MATRIX[1].xyz), 0.0),
		vec4(INV_VIEW_MATRIX[2].xyz, 0.0), MODEL_MATRIX[3]);
	// Closer to the camera, so the glow covers its own vehicle but not what stands in front.
	MODELVIEW_MATRIX[3].z += 4.0;
}
void fragment() {
	float beat = fract(clock * 1.3 + seed);
	float half_beat = fract(beat * 2.0);
	float on = step(half_beat, 0.7) * (0.55 + 0.45 * step(0.5, fract(half_beat * 4.0)));
	vec3 tint = beat < 0.5 ? vec3(0.42, 0.012, 0.01) : vec3(0.015, 0.05, 0.5);
	float far = length(UV - 0.5) * 2.0;
	ALBEDO = tint * on * pow(clamp(1.0 - far, 0.0, 1.0), 2.4);
}
"

const FLAME := "
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float clock = 0.0;
uniform float seed = 0.0;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(normalize(INV_VIEW_MATRIX[0].xyz) * length(MODEL_MATRIX[0].xyz), 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
		vec4(INV_VIEW_MATRIX[2].xyz, 0.0), MODEL_MATRIX[3]);
}
void fragment() {
	float up = 1.0 - UV.y;
	float bend = texture(noise, vec2(seed, up * 0.25 - clock * 0.22)).r - 0.5;
	float x = UV.x - 0.5 + bend * 0.7 * up;
	float wide = 0.34 * (1.0 - up) + 0.05;
	float body = smoothstep(wide, wide * 0.25, abs(x));
	float tongues = texture(noise, vec2(x * 0.5 + seed, up * 0.3 - clock * 0.4)).r;
	float heat = body * smoothstep(0.25 + 0.4 * up, 0.75 + 0.2 * up, tongues + 0.42 * (1.0 - up));
	heat *= smoothstep(0.0, 0.08, up) * smoothstep(1.0, 0.7, up);
	ALBEDO = vec3(1.5, 0.42, 0.06) * heat + vec3(0.9, 0.6, 0.2) * heat * heat * heat;
}
"

const FIRELIGHT := "
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float clock = 0.0;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(normalize(INV_VIEW_MATRIX[0].xyz) * length(MODEL_MATRIX[0].xyz), 0.0),
		vec4(normalize(INV_VIEW_MATRIX[1].xyz) * length(MODEL_MATRIX[1].xyz), 0.0),
		vec4(INV_VIEW_MATRIX[2].xyz, 0.0), MODEL_MATRIX[3]);
	// Closer to the camera, so the glow covers its own vehicle but not what stands in front.
	MODELVIEW_MATRIX[3].z += 4.0;
}
void fragment() {
	float flicker = 0.6 + 0.8 * texture(noise, vec2(clock * 0.35, 0.5)).r;
	float far = length(UV - 0.5) * 2.0;
	ALBEDO = vec3(0.17, 0.062, 0.014) * flicker * pow(clamp(1.0 - far, 0.0, 1.0), 2.0);
}
"

const JET := "
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float clock = 0.0;
void fragment() {
	float edge = 1.0 - abs(UV.y - 0.5) * 2.0;
	float drops = texture(noise, vec2(UV.x * 2.0 - clock * 1.1, UV.y * 0.12 * (1.0 + UV.x))).r;
	float body = smoothstep(0.0, 0.9, edge) * mix(1.0, smoothstep(0.35, 0.75, drops), UV.x);
	ALBEDO = vec3(0.3, 0.35, 0.38) * body * (1.0 - 0.6 * UV.x);
}
"

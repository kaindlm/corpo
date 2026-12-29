extends RefCounted
## Shaders for the city look sample. Light from signs is painted into two small maps, one for
## street level and one for higher up, so the city needs one real light however many signs it has.

const SHARED := "
uniform sampler2D street_light : filter_linear, repeat_disable;
uniform sampler2D high_light : filter_linear, repeat_disable;
uniform float half_width = 184.0;
uniform vec3 haze_color = vec3(0.16, 0.06, 0.17);

vec3 sign_light(vec3 at) {
	vec2 spot = at.xz / (half_width * 2.0) + 0.5;
	float up = abs(at.y);
	vec3 low = texture(street_light, spot).rgb * exp(-up / 7.0);
	vec3 high = texture(high_light, spot).rgb * smoothstep(0.0, 14.0, up) * exp(-up / 60.0);
	return low * 2.6 + high * 0.95;
}

vec3 hazed(vec3 color, vec3 at) {
	vec2 spot = at.xz / (half_width * 2.0) + 0.5;
	float up = abs(at.y);
	float low = 0.16 * exp(-up / 9.0);
	vec3 mist = haze_color + textureLod(street_light, spot, 0.0).rgb * 0.22 * exp(-up / 22.0);
	return mix(color, mist, low);
}
"

const WALL := "
shader_type spatial;
render_mode specular_schlick_ggx;
#include_shared
uniform sampler2D wall_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wall_glow : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wall_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 place;
varying vec3 facing;
varying vec4 own;
varying vec3 tint;
void vertex() {
	vec3 size = vec3(
		length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = NORMAL;
	own = INSTANCE_CUSTOM;
	tint = COLOR.rgb;
	vec3 corner = (VERTEX + 0.5) * size;
	bool side = abs(NORMAL.x) > 0.5;
	float along = side ? -corner.z * sign(NORMAL.x) : corner.x * sign(NORMAL.z);
	along += floor(own.x * 12.0) * 4.0 + (side ? 8.0 : 0.0);
	UV = vec2(along, corner.y + floor(own.y * 8.0) * 3.0) / 24.0;
	UV.y = -UV.y;
	TANGENT = side ? vec3(0.0, 0.0, -sign(NORMAL.x)) : vec3(sign(NORMAL.z), 0.0, 0.0);
	BINORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() {
	vec3 color = texture(wall_color, UV).rgb * tint;
	vec3 glow = texture(wall_glow, UV).rgb;
	float grime = mix(0.55, 1.0, smoothstep(0.0, 26.0, abs(place.y)));
	if (abs(facing.y) > 0.5) {
		vec2 sheet = place.xz / vec2(3.0, 4.0);
		vec2 edge = abs(fract(sheet) - 0.5);
		float shade = fract(sin(dot(floor(sheet), vec2(12.99, 78.23))) * 43758.5);
		color = vec3(0.17, 0.155, 0.16) * tint * (0.7 + 0.6 * shade);
		color *= 1.0 - 0.45 * smoothstep(0.46, 0.49, max(edge.x, edge.y));
		glow = vec3(0.0);
	} else {
		NORMAL_MAP = texture(wall_normal, UV).rgb;
	}
	color *= grime;
	vec3 lit = color * sign_light(place + facing * 2.0);
	ALBEDO = color;
	ROUGHNESS = 0.6;
	SPECULAR = 0.3;
	EMISSION = hazed(lit + glow * own.z * 1.5, place);
}
"

const PLAIN := "
shader_type spatial;
#include_shared
varying vec3 place;
varying vec3 facing;
void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = NORMAL;
}
void fragment() {
	vec3 color = COLOR.rgb;
	ALBEDO = color * 0.9;
	ROUGHNESS = 0.55;
	SPECULAR = 0.35;
	EMISSION = hazed(color * sign_light(place + facing), place);
}
"

const LIGHT := "
shader_type spatial;
render_mode unshaded;
#include_shared
varying vec3 place;
void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	ALBEDO = mix(hazed(COLOR.rgb, place), COLOR.rgb, 0.6);
}
"

const SIGN := "
shader_type spatial;
render_mode unshaded;
#include_shared
uniform sampler2D ads : source_color, filter_linear_mipmap_anisotropic;
uniform float scroll;
varying vec3 place;
varying vec4 own;
void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	own = INSTANCE_CUSTOM;
}
void fragment() {
	vec2 at = UV;
	if (own.x < 0.5) {
		at.y = fract(at.y + scroll + own.w);
	}
	vec2 whole = own.x < 0.5 ? vec2(0.125, 1.0) : vec2(0.5, 0.25);
	vec2 start = own.x < 0.5 ? vec2(own.y * 0.125, 0.0) : vec2(0.5, own.y * 0.25);
	vec2 spot = start + clamp(at, 0.004, 0.996) * whole;
	vec3 color = textureGrad(ads, spot, dFdx(UV) * whole, dFdy(UV) * whole).rgb;
	ALBEDO = mix(hazed(color * own.z, place), color * own.z, 0.7);
}
"

const STREET := "
shader_type spatial;
render_mode blend_mix, depth_draw_always, specular_disabled;
#include_shared
uniform float pitch = 46.0;
uniform float road = 13.0;
uniform sampler2D puddles : repeat_enable, filter_linear_mipmap;
varying vec3 place;
void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
float line(float at, float middle, float width) {
	float soft = fwidth(at);
	return 1.0 - smoothstep(width * 0.5 - soft, width * 0.5 + soft, abs(at - middle));
}
void fragment() {
	vec2 at = abs(fract(place.xz / pitch) - 0.5) * pitch;
	vec2 middle = vec2(pitch * 0.5) - at;
	bool on_x = middle.y < road * 0.5;
	bool on_z = middle.x < road * 0.5;
	float grain = texture(puddles, place.xz / 9.0).r;
	float pool = smoothstep(0.42, 0.62, texture(puddles, place.xz / 47.0).r * 0.75 + grain * 0.25);
	vec3 color = vec3(0.085, 0.085, 0.1) * (0.6 + 0.6 * grain);
	float shine = 0.14 + 0.5 * pool;
	if (on_x != on_z) {
		float across = on_x ? middle.y : middle.x;
		float along = on_x ? place.x : place.z;
		float gap = on_x ? middle.x : middle.y;
		float dash = step(0.45, fract(along / 5.0));
		float paint = line(across, 0.35, 0.16) + line(across, 3.3, 0.14) * dash;
		float crossing = step(road * 0.5 + 0.6, gap) * step(gap, road * 0.5 + 3.6);
		paint = mix(paint, step(0.5, fract(across / 1.3)), crossing);
		color = mix(color, vec3(0.42, 0.38, 0.33), clamp(paint, 0.0, 1.0) * (0.35 + 0.5 * grain));
	} else if (!on_x) {
		vec2 slab = abs(fract(place.xz / 1.6) - 0.5);
		float seam = smoothstep(0.46, 0.49, max(slab.x, slab.y));
		color = vec3(0.17, 0.16, 0.175) * (0.6 + 0.7 * grain) * (1.0 - 0.5 * seam);
		shine = 0.12 + 0.35 * pool;
	}
	float eye = dot(normalize(VIEW), NORMAL);
	shine = clamp(shine + 0.25 * pow(1.0 - eye, 4.0), 0.0, 0.7);
	vec3 lit = color * (sign_light(place) * 1.25);
	ALBEDO = color;
	EMISSION = hazed(lit, place);
	ALPHA = clamp(1.0 - shine, 0.0, 1.0);
}
"

const GLOW := "
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
varying vec4 own;
void vertex() {
	own = INSTANCE_CUSTOM;
	if (own.x > 0.5) {
		vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0);
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
			vec4(normalize(INV_VIEW_MATRIX[0].xyz) * size.x, 0.0),
			vec4(normalize(INV_VIEW_MATRIX[1].xyz) * size.y, 0.0),
			vec4(INV_VIEW_MATRIX[2].xyz, 0.0), MODEL_MATRIX[3]);
	}
}
void fragment() {
	float soft;
	if (own.y > 0.5) {
		float wide = mix(0.12, 1.0, UV.y);
		float across = abs(UV.x - 0.5) * 2.0 / wide;
		soft = smoothstep(1.0, 0.0, across) * pow(1.0 - UV.y, 1.4);
	} else {
		soft = pow(clamp(1.0 - length(UV - 0.5) * 2.0, 0.0, 1.0), 2.0);
	}
	ALBEDO = COLOR.rgb * soft;
}
"


static func make(code: String) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = Shader.new()
	material.shader.code = code.replace("#include_shared", SHARED)
	return material

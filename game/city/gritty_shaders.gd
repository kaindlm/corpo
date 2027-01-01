extends RefCounted
## Shaders for the gritty block. Soft light comes from low.bin, so each surface only reads it.
## CUSTOM0 holds that light and how open the spot is, which also decides where dirt collects.

const SHARED := "
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D pools : repeat_enable, filter_linear_mipmap;
uniform float clock = 0.0;
uniform float baked = 1.0;
uniform float smog = 1.0;
uniform float wet = 1.0;
uniform float clear_radius = 22.0;
uniform float wear = 1.0;
const vec3 SMOG = vec3(0.066, 0.063, 0.055);

float smog_at(vec3 at) {
	float up = abs(at.y);
	float drift = texture(noise, at.xz / 70.0 + vec2(clock * 0.004, up / 60.0)).r;
	float thick = 0.34 * exp(-up / 7.0) + 0.10 + 0.16 * smoothstep(20.0, 40.0, up);
	float away = smoothstep(clear_radius, clear_radius + 24.0, length(at.xz - vec2(24.0)));
	return clamp(smog * thick * (0.35 + 1.3 * drift) + away, 0.0, 1.0);
}
"

const SURFACE := "
shader_type spatial;
render_mode ambient_light_disabled;
#include_shared
uniform sampler2D color_map : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D detail_map : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float holds_water = 0.0;
uniform float polish = 0.0;
instance uniform float lit = 1.0;
varying vec3 place;
varying vec3 facing;
varying vec4 light;
void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = NORMAL;
	light = CUSTOM0;
	vec3 side = abs(NORMAL.x) > abs(NORMAL.z) ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
	vec3 down = vec3(0.0, -1.0, 0.0);
	if (abs(NORMAL.y) > 0.7) {
		side = vec3(1.0, 0.0, 0.0);
		down = vec3(0.0, 0.0, 1.0);
	}
	TANGENT = normalize(side - NORMAL * dot(side, NORMAL));
	BINORMAL = normalize(down - NORMAL * dot(down, NORMAL));
}
void fragment() {
	vec3 color = texture(color_map, UV).rgb * COLOR.rgb;
	vec3 detail = texture(detail_map, UV).rgb;
	vec2 bump = (detail.xy - 0.5) * 2.0;
	float straight = sqrt(max(0.05, 1.0 - dot(bump, bump)));
	NORMAL = normalize(TANGENT * bump.x - BINORMAL * bump.y + NORMAL * straight);
	float flat_top = smoothstep(0.6, 0.9, facing.y);
	float along = place.x + place.z;
	float run = texture(noise, vec2(along / 9.0, abs(place.y) / 90.0)).r;
	run *= texture(noise, vec2(along / 31.0 + 0.3, abs(place.y) / 40.0)).r * 1.9;
	float grime = smoothstep(0.32, 0.72, run) * (1.0 - flat_top) * 0.62;
	grime = max(grime, 0.75 * (1.0 - smoothstep(0.1, 0.6, light.a)));
	grime = max(grime, 0.45 * exp(-abs(place.y) / 1.6) * (1.0 - flat_top));
	grime *= wear;
	color = mix(color, color * vec3(0.24, 0.21, 0.18), clamp(grime, 0.0, 1.0));
	float pool = flat_top * smoothstep(0.52, 0.72, texture(pools, place.xz / 26.0).r) * wet;
	pool *= holds_water;
	color *= mix(1.0, 0.62, max(flat_top * 0.8, 0.35) * wet);
	color *= mix(1.0, 0.55, pool);
	// Soft light hits the bumps from above and to the left, as most of it comes from the sky.
	vec3 bumped = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float relief = clamp(1.0 + dot(bumped - facing, vec3(0.35, 0.9, 0.35)) * 0.9, 0.3, 1.8);
	vec3 soft = mix(vec3(0.16), light.rgb, baked) * relief * mix(0.35, 1.0, lit);
	float haze = smog_at(place);
	ALBEDO = color * (1.0 - haze);
	ROUGHNESS = mix(clamp(detail.b, 0.3, 1.0), 0.16, max(pool, flat_top * wet * 0.45));
	ROUGHNESS = mix(ROUGHNESS, 0.25, polish);
	SPECULAR = 0.5 * (1.0 - haze);
	EMISSION = mix(color * soft, SMOG + light.rgb * 0.03, haze);
}
"

const STREET := "
shader_type spatial;
render_mode ambient_light_disabled;
#include_shared
uniform sampler2D color_map : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D detail_map : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mirror : source_color, repeat_disable, filter_linear;
uniform float mirrored = 1.0;
uniform float is_road = 1.0;
uniform float ripples = 1.0;
uniform float puddles = 1.0;
uniform float own_block_only = 0.0;
varying vec3 place;
varying vec2 from_middle;
varying vec4 light;
void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	light = CUSTOM0;
	from_middle = abs(VERTEX.xz - 23.0);
}
vec2 ring(vec2 at) {
	vec2 cell = floor(at);
	vec2 inside = fract(at) - 0.5;
	float seed = fract(sin(dot(cell, vec2(12.99, 78.23))) * 43758.5);
	float age = fract(clock * 1.4 + seed);
	vec2 away = inside - (vec2(fract(seed * 7.1), fract(seed * 13.7)) - 0.5) * 0.5;
	float far = length(away);
	float wave = smoothstep(0.05, 0.0, abs(far - age * 0.42)) * (1.0 - age);
	return away / max(far, 0.01) * wave;
}
float band(float at, float middle, float width) {
	return 1.0 - smoothstep(width * 0.5 - 0.03, width * 0.5 + 0.03, abs(at - middle));
}
void fragment() {
	// The pavement reaches under the next blocks, which have their own when they are districts.
	if (own_block_only * max(from_middle.x, from_middle.y) > 23.0) {
		discard;
	}
	vec3 color = texture(color_map, UV).rgb * COLOR.rgb;
	vec3 detail = texture(detail_map, UV).rgb;
	float fine = texture(noise, place.xz / 3.1).r;
	float wide = texture(pools, place.xz / 52.0).r;
	float pool = smoothstep(0.50, 0.64, wide + (fine - 0.5) * 0.12);
	if (is_road > 0.5) {
		vec2 middle = abs(place.xz - 46.0 * round(place.xz / 46.0));
		bool on_x = middle.y < 6.5;
		bool on_z = middle.x < 6.5;
		if (on_x != on_z) {
			float across = on_x ? middle.y : middle.x;
			float along = on_x ? place.x : place.z;
			float gap = on_x ? middle.x : middle.y;
			float dash = step(0.5, fract(along / 5.0));
			float paint = band(across, 0.22, 0.13) + band(across, 3.3, 0.12) * dash;
			float cross_walk = step(7.2, gap) * step(gap, 10.2);
			paint = mix(paint, step(0.5, fract(across / 1.25)), cross_walk);
			float worn = smoothstep(0.42, 0.68, texture(noise, place.xz / 5.3).r + (fine - 0.5) * 0.5);
			vec3 white = vec3(0.62, 0.58, 0.50) * (0.6 + 0.6 * fine);
			color = mix(color, white, clamp(paint, 0.0, 1.0) * (1.0 - 0.8 * worn * wear));
			float tyres = band(across, 1.1, 0.5) + band(across, 2.4, 0.5);
			tyres += band(across, 4.2, 0.5) + band(across, 5.5, 0.5);
			color *= 1.0 - 0.25 * clamp(tyres, 0.0, 1.0);
		}
		pool = max(pool, smoothstep(5.4, 6.4, min(middle.x, middle.y)) * smoothstep(0.35, 0.5, wide));
	} else {
		pool *= 0.75;
	}
	pool *= puddles;
	color *= mix(1.0, 0.3, (1.0 - smoothstep(0.1, 0.65, light.a)) * mix(0.4, 1.0, wear));
	color *= mix(1.0, 0.55, wet);
	color = mix(color, color * 0.45, pool * wet);
	vec2 bump = (detail.xy - 0.5) * vec2(2.0, -2.0) * (1.0 - 0.9 * pool);
	vec2 rings = (ring(place.xz * 1.7) + ring(place.xz * 2.3 + 5.5)) * 0.5;
	bump += rings * ripples * (0.25 + 0.75 * pool);
	NORMAL = normalize((VIEW_MATRIX * vec4(bump.x, 1.0, bump.y, 0.0)).xyz);

	// Reflections smear up and down on rough ground and turn sharp in puddles.
	vec3 seen = vec3(0.0);
	float total = 0.0;
	float smear = mix(0.05, 0.006, pool);
	float shake = fract(sin(dot(FRAGCOORD.xy, vec2(12.99, 78.23))) * 43758.5) * 0.5 - 0.25;
	for (int i = 0; i < 9; i++) {
		float t = (float(i) + shake) / 4.0 - 1.0;
		vec2 spot = SCREEN_UV + bump * vec2(0.012, 0.02) + vec2(t * t * t * 0.1, t) * smear;
		float part = exp(-t * t * 1.6);
		seen += texture(mirror, spot).rgb * part;
		total += part;
	}
	float shine = mix(0.5, 1.5, pool) * wet * mirrored * puddles * mix(0.6, 1.0, is_road);
	float haze = smog_at(place);
	vec3 soft = mix(vec3(0.16), light.rgb, baked);
	ALBEDO = color * (1.0 - haze);
	ROUGHNESS = mix(0.5, 0.1, pool * wet);
	SPECULAR = 0.5 * (1.0 - haze);
	EMISSION = mix(color * soft + seen / total * shine, SMOG + light.rgb * 0.02, haze);
}
"

const GLASS := "
shader_type spatial;
render_mode ambient_light_disabled;
#include_shared
instance uniform float lit = 1.0;
varying vec3 place;
varying vec3 facing;
varying vec4 light;
varying vec4 shape;
void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = NORMAL;
	light = CUSTOM0;
	shape = CUSTOM1;
}
float hash(vec2 at) {
	return fract(sin(dot(at, vec2(12.99, 78.23))) * 43758.5);
}
void fragment() {
	// Looks through the pane into a box shaped room, so it has depth without any geometry.
	vec3 eye = -INV_VIEW_MATRIX[2].xyz;
	eye.y *= sign(place.y);
	vec3 along = cross(vec3(0.0, 1.0, 0.0), facing);
	vec3 way = vec3(dot(eye, along), eye.y, -dot(eye, facing));
	vec3 at = vec3(UV.x * shape.x, UV.y * shape.y, 0.0);
	bool shop = shape.w > 0.95;
	float seed = shape.z;
	vec3 low = vec3(-0.5 - seed, shop ? -0.3 : -0.85, 0.0);
	vec3 high = vec3(shape.x + 0.6 + seed, shape.y + 0.4, shop ? 3.5 : 2.6);
	vec3 hits = (mix(low, high, step(0.0, way)) - at) / way;
	float far = min(hits.x, min(hits.y, hits.z));
	vec3 spot = at + way * far;
	vec3 lamp = vec3(mix(low.x, high.x, 0.3 + 0.4 * seed), high.y - 0.15, 1.3);
	float near = 1.0 / (0.35 + 0.45 * dot(spot - lamp, spot - lamp));
	vec3 paint = mix(vec3(0.55, 0.5, 0.42), vec3(0.32, 0.42, 0.4), step(0.6, fract(seed * 5.3)));
	if (far == hits.y) {
		paint = way.y < 0.0 ? vec3(0.16, 0.12, 0.09) : vec3(0.7);
	} else {
		float stain = texture(noise, spot.xy / 3.0 + seed).r;
		paint *= 0.55 + 0.7 * stain;
		vec2 frame = vec2(spot.x + spot.z, spot.y) / vec2(0.9, 0.8);
		float picture = step(0.72, hash(floor(frame) + seed));
		picture *= step(0.2, fract(frame.x)) * step(0.35, fract(frame.y));
		paint = mix(paint, vec3(hash(floor(frame)), 0.3, 0.25) * 0.4, picture * 0.8);
	}
	// Furniture, shelves and people as flat shapes part way into the room.
	float depth = shop ? 0.7 : 0.9;
	vec3 mid = at + way * (depth / max(way.z, 0.01));
	vec2 slot = vec2(mid.x / (shop ? 0.32 : 0.62) + seed * 9.0, 0.0);
	float tall = shop ? 0.0 : hash(floor(slot) + seed) * 1.1 - 0.2;
	if (depth / max(way.z, 0.01) < far) {
		if (shop) {
			vec2 goods = vec2(mid.x / 0.22, mid.y / 0.42);
			float item = step(0.25, hash(floor(goods) + seed)) * step(0.16, fract(goods.x));
			item *= step(fract(goods.y), 0.35 + 0.45 * hash(floor(goods) * 1.7));
			float shelf = step(0.92, fract(goods.y));
			vec3 tone = vec3(hash(floor(goods)), hash(floor(goods) + 3.0), hash(floor(goods) + 7.0));
			paint = mix(paint, mix(vec3(0.45), tone, 0.55) * 0.75, item * step(mid.y, 1.35));
			paint = mix(paint, vec3(0.08), shelf * step(mid.y, 1.35));
		} else if (mid.y < tall) {
			paint = vec3(0.05, 0.04, 0.035);
			near *= 0.7;
		}
	}
	vec3 lamplight = COLOR.rgb * COLOR.a;
	// One lit flat in seven has the television on. Its picture cuts from shot to shot and colors
	// the room.
	bool is_on = !shop && COLOR.a > 0.0 && fract(seed * 37.0) < 0.15;
	vec3 screen = vec3(0.0);
	if (is_on) {
		float shot = floor(clock * (0.35 + 0.4 * fract(seed * 5.0)) + seed * 50.0);
		// Most shots are a cold blue, some are a sunset or a football field.
		float hue = hash(vec2(shot, seed));
		vec3 tone = hue < 0.55 ? vec3(0.35, 0.6, 1.0) : vec3(0.95, 0.5, 0.22);
		tone = hue > 0.8 ? vec3(0.35, 0.8, 0.4) : tone;
		tone *= 0.6 + 0.6 * hash(vec2(seed, shot));
		lamplight = tone * 0.42;
		// It stands right behind the pane, or the camera would look over it.
		vec2 tv = min(shape.xy * vec2(0.36, 0.3), vec2(0.62, 0.36));
		vec2 on = (at.xy - shape.xy * vec2(0.5, 0.46)) / tv;
		if (max(abs(on.x), abs(on.y)) < 1.12) {
			near = 1.0;
			paint = vec3(0.0);
			if (max(abs(on.x), abs(on.y)) < 1.0) {
				vec2 face = on - vec2(hash(vec2(shot, 2.0)) - 0.5, 0.1);
				float person = step(length(face * vec2(1.5, 1.0)), 0.5);
				float land = step(on.y, -0.35 + 0.3 * hash(vec2(shot, 5.0)));
				screen = mix(tone * 1.5, tone * 0.3, land);
				screen = mix(screen, vec3(1.0, 0.62, 0.42) * (0.4 + tone.b), person) * 0.95;
			}
		}
	}
	vec3 room = paint * near * lamplight * (shop ? 3.6 : 7.0) + screen;
	float cloth = 0.0;
	if (is_on) {
		cloth = 0.0;
	} else if (shape.w < 0.32) {
		float open = 0.12 + 0.3 * fract(seed * 11.0);
		cloth = 1.0 - smoothstep(open - 0.02, open, min(UV.x, 1.0 - UV.x + 0.1 * fract(seed * 3.0)));
		vec3 folds = vec3(0.8, 0.6, 0.4) * (0.6 + 0.4 * sin(UV.x * 90.0));
		room = mix(room, lamplight * folds, cloth);
	} else if (shape.w < 0.55) {
		cloth = step(1.0 - 0.9 * fract(seed * 7.0), UV.y);
		float slat = UV.y * shape.y / 0.09;
		slat = mix(step(0.45, fract(slat)), 0.55, smoothstep(0.3, 0.7, fwidth(slat)));
		room = mix(room, mix(room * 0.5, lamplight * vec3(0.9, 0.72, 0.5), slat), cloth);
	}
	float dust = texture(noise, place.xy / 2.7 + place.z / 2.7).r;
	float dirt = 0.25 + 0.75 * smoothstep(0.35, 0.8, dust);
	dirt = clamp(dirt + 0.5 * smoothstep(0.75, 1.0, abs(UV.y - 0.5) * 2.0), 0.0, 1.0);
	dirt *= wear;
	vec3 outside = light.rgb * mix(vec3(0.02), vec3(0.10, 0.092, 0.08), dirt);
	// Clean glass picks up a faint picture of the sky and the lights across the street.
	float sky = texture(noise, vec2((place.x + place.z) / 60.0, place.y / 25.0)).r;
	outside += vec3(0.05, 0.062, 0.07) * (1.0 - wear) * (0.3 + 1.4 * smoothstep(0.35, 0.7, sky));
	room *= (1.0 - 0.55 * dirt) * lit;
	float haze = smog_at(place);
	ALBEDO = vec3(0.02) * (1.0 - haze);
	ROUGHNESS = 0.12 + 0.4 * dirt;
	EMISSION = mix(room + outside, SMOG + light.rgb * 0.03, haze);
}
"

const LIGHT := "
shader_type spatial;
render_mode unshaded;
#include_shared
instance uniform float lit = 1.0;
varying vec3 place;
void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	ALBEDO = mix(COLOR.rgb * COLOR.rgb * 1.6 * lit, SMOG, smog_at(place) * 0.7);
}
"

const SIGN := "
shader_type spatial;
render_mode unshaded;
#include_shared
uniform sampler2D ads : source_color, filter_linear_mipmap_anisotropic;
uniform float scroll = 0.0;
instance uniform float lit = 1.0;
varying vec3 place;
varying vec4 shape;
void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	shape = CUSTOM1;
}
float hash(vec2 at) {
	return fract(sin(dot(at, vec2(12.99, 78.23))) * 43758.5);
}
void fragment() {
	bool tall = shape.x > 0.5;
	vec2 at = UV;
	if (tall) {
		at.y = fract(at.y + scroll + shape.z);
	}
	vec2 whole = tall ? vec2(0.125, 1.0) : vec2(0.5, 0.25);
	vec2 start = tall ? vec2(shape.y * 0.125, 0.0) : vec2(0.5, shape.y * 0.25);
	vec2 spot = start + clamp(at, 0.004, 0.996) * whole;
	vec3 color = textureGrad(ads, spot, dFdx(UV) * whole, dFdy(UV) * whole).rgb;
	float grey = dot(color, vec3(0.3, 0.59, 0.11));
	color = mix(vec3(grey), color, 0.82) * vec3(1.0, 0.93, 0.86);
	// The panel is made of lamps in square modules, and some modules are failing.
	vec2 metres = UV * (tall ? vec2(3.1, 3.1 / shape.w) : vec2(9.0, 9.0 / shape.w));
	vec2 dots = abs(fract(metres / 0.13) - 0.5);
	float lamps = mix(1.15, 0.65, smoothstep(0.22, 0.48, max(dots.x, dots.y)));
	vec2 module = floor(metres / vec2(1.04, 0.78));
	float health = hash(module * vec2(3.17, 7.31) + shape.y * 4.3 + 2.0);
	float level = 0.82 + 0.25 * health;
	level = mix(1.0, level, wear);
	level *= health > 0.992 && wear > 0.5 ? 0.06 : 1.0;
	level *= health < 0.05 && wear > 0.5
		? 0.8 + 0.2 * step(0.4, fract(clock * 3.0 + health * 40.0)) : 1.0;
	vec2 joint = abs(fract(metres / vec2(1.04, 0.78)) - 0.5);
	level *= 1.0 - 0.35 * smoothstep(0.478, 0.49, max(joint.x, joint.y));
	float dirt = texture(noise, vec2((place.x + place.z) / 5.0, place.y / 34.0)).r;
	level *= mix(1.0, 0.5, smoothstep(0.45, 0.75, dirt) * wear);
	ALBEDO = mix(color * lamps * level * lit * 0.62 + 0.002, SMOG, smog_at(place) * 0.75);
}
"

const WATER := "
shader_type spatial;
render_mode unshaded;
#include_shared
varying vec3 place;
void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	// Two sets of ripples cross, and where they meet the light gathers into bright lines.
	float a = texture(noise, place.xz / 7.0 + clock * vec2(0.012, 0.008)).r;
	float b = texture(noise, place.zx / 5.3 - clock * vec2(0.010, 0.013)).r;
	float line = 1.0 - smoothstep(0.0, 0.09, abs(a - b));
	vec3 color = COLOR.rgb * COLOR.rgb * (0.30 + 0.25 * a) + vec3(0.10, 0.20, 0.19) * line;
	ALBEDO = mix(color, SMOG, smog_at(place) * 0.6);
}
"

const GLOW := "
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, depth_test_disabled;
uniform vec3 tint = vec3(1.0);
uniform float smog = 1.0;
void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	float high = length(MODEL_MATRIX[1].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(normalize(INV_VIEW_MATRIX[0].xyz) * size, 0.0),
		vec4(normalize(INV_VIEW_MATRIX[1].xyz) * high, 0.0),
		vec4(INV_VIEW_MATRIX[2].xyz, 0.0), MODEL_MATRIX[3]);
}
void fragment() {
	float far = length(UV - 0.5) * 2.0;
	ALBEDO = tint * smog * pow(clamp(1.0 - far, 0.0, 1.0), 2.2);
}
"

const STEAM := "
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 tint = vec3(0.3);
uniform float clock = 0.0;
uniform float seed = 0.0;
uniform float strength = 0.5;
void vertex() {
	vec2 size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(normalize(INV_VIEW_MATRIX[0].xyz) * size.x, 0.0),
		vec4(normalize(INV_VIEW_MATRIX[1].xyz) * size.y, 0.0),
		vec4(INV_VIEW_MATRIX[2].xyz, 0.0), MODEL_MATRIX[3]);
}
void fragment() {
	float up = 1.0 - UV.y;
	vec2 at = vec2(UV.x - 0.5 - 0.25 * up * up, up);
	float bend = texture(noise, vec2(seed, up * 0.35 - clock * 0.05)).r - 0.5;
	at.x += bend * 0.5 * up;
	float wide = 0.06 + 0.36 * up;
	float body = smoothstep(wide, 0.0, abs(at.x));
	float puff = texture(noise, vec2(at.x * 0.55 + seed, up * 0.5 - clock * 0.09)).r;
	puff = puff * 0.65 + 0.35 * texture(noise, vec2(at.x * 1.5 - seed, up * 1.3 - clock * 0.2)).r;
	float shape = body * smoothstep(0.30, 0.68, puff + 0.22 * (1.0 - up));
	ALBEDO = tint * (0.6 + 0.8 * puff);
	ALPHA = shape * strength * smoothstep(0.0, 0.06, up) * smoothstep(1.0, 0.45, up);
}
"

const FINISH := "
shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform float clock = 0.0;
uniform float rain = 1.0;
uniform float grade = 1.0;
float hash(vec2 at) {
	return fract(sin(dot(at, vec2(12.99, 78.23))) * 43758.5);
}
float drops(vec2 at, float across, float down, float speed, float share) {
	at.x += at.y * 0.10;
	vec2 grid = vec2(at.x * across, 0.0);
	float lane = floor(grid.x);
	float pace = speed * (0.8 + 0.4 * hash(vec2(lane, 3.0)));
	float y = at.y * down - clock * pace + hash(vec2(lane, 1.0)) * 17.0;
	float cell = floor(y);
	float on = step(1.0 - share, hash(vec2(lane, cell)));
	float x = fract(grid.x) - 0.2 - 0.6 * hash(vec2(cell, lane));
	float thin = smoothstep(0.09, 0.0, abs(x));
	float tail = smoothstep(0.0, 0.75, fract(y)) * smoothstep(1.0, 0.92, fract(y));
	return on * thin * tail;
}
void fragment() {
	vec3 color = texture(screen, SCREEN_UV).rgb;
	vec2 at = SCREEN_UV * vec2(0.75, 1.0);
	float grey = dot(color, vec3(0.3, 0.59, 0.11));
	vec3 graded = mix(vec3(grey), color, 0.86);
	graded *= mix(vec3(0.93, 1.0, 0.97), vec3(1.04, 1.0, 0.93), smoothstep(0.1, 0.6, grey));
	graded = mix(graded, graded * graded * (3.0 - 2.0 * graded), 0.22);
	vec2 edge = SCREEN_UV - 0.5;
	graded *= 1.0 - 0.55 * smoothstep(0.35, 0.85, length(edge * vec2(0.95, 1.05)));
	graded += (hash(SCREEN_UV * 911.0 + clock) - 0.5) * 0.022;
	color = mix(color, graded, grade);
	float fall = drops(at, 120.0, 7.0, 13.0, 0.22) * 0.10;
	fall += drops(at + 0.37, 70.0, 4.5, 10.0, 0.16) * 0.13;
	fall += drops(at + 0.71, 34.0, 3.0, 8.0, 0.07) * 0.12;
	color += fall * rain * vec3(0.85, 0.92, 1.0) * (0.45 + 1.3 * grey);
	COLOR = vec4(color, 1.0);
}
"

static var _shaders := {}


## Materials with the same code share one shader, so a phone prepares each only once.
static func make(code: String) -> ShaderMaterial:
	if code not in _shaders:
		_shaders[code] = Shader.new()
		_shaders[code].code = code.replace("#include_shared", SHARED)
	var material := ShaderMaterial.new()
	material.shader = _shaders[code]
	return material


## The shader for a kind of surface, as the meshes name them.
static func code_for(kind: String) -> String:
	match kind:
		"asphalt", "paving", "flagstone":
			return STREET
		"glass":
			return GLASS
		"light":
			return LIGHT
		"sign":
			return SIGN
		"water":
			return WATER
	return SURFACE

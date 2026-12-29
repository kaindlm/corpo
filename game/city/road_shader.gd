extends RefCounted
## The shader of the ground between the blocks: narrow streets inside a district, and avenues
## around it. Lines are never drawn thinner than a pixel, so the lanes stay clear from far away.

const CODE := "
shader_type spatial;
render_mode unshaded, shadows_disabled;
#include_shared
uniform sampler2D color_map : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mirror : source_color, repeat_disable, filter_linear;
uniform float mirrored = 1.0;
/** Metres from one district to the next, and how far the middle of a lamp is from there. */
uniform float district = 113.0;
uniform float lamp_at = 23.0;
const float AVENUE = 17.0;
const float STREET = 6.5;
const float EDGE = 13.7;
const vec3 WHITE = vec3(0.30, 0.29, 0.26);
const vec3 YELLOW = vec3(0.36, 0.23, 0.04);
varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float band(float at, float middle, float width, float pixel) {
	float wide = max(width, pixel * 0.9);
	return clamp((wide * 0.5 - abs(at - middle)) / max(pixel, 0.02) + 0.5, 0.0, 1.0);
}

float between(float at, float from, float to, float pixel) {
	return band(at, (from + to) * 0.5, to - from, pixel);
}

/* The paint on a street. across is signed, and along counts metres from the street it crosses,
   whose half width is crossing. toward is 1 on the side that drives up to that crossing. */
vec3 paint(vec3 color, float across, float along, float half_wide, float crossing, float toward,
		float line, float pixel) {
	float off = abs(across);
	float gap = along - crossing;
	float open_road = step(5.4, gap);
	float dash = between(fract(line / 7.0) * 7.0, 1.5, 4.5, pixel);
	float white = 0.0;
	float yellow = 0.0;
	if (half_wide > 10.0) {
		white = (band(off, 5.5, 0.18, pixel) + band(off, 9.5, 0.18, pixel)) * dash;
		white += band(off, EDGE, 0.16, pixel);
		yellow = band(off, 1.45, 0.16, pixel);
		/* Arrows on the way up to a crossing. */
		vec2 arrow = vec2(abs(mod(off - 1.5, 4.0) - 2.0), gap - 8.5);
		float shape = step(arrow.x, 0.14) * step(1.0, arrow.y) * step(arrow.y, 3.6);
		shape += step(0.0, arrow.y) * step(arrow.y, 1.3) * step(arrow.x, arrow.y * 0.55);
		white += shape * step(off, EDGE) * step(1.5, off) * toward * (1.0 - smoothstep(0.2, 0.5, pixel));
	} else {
		yellow = (band(off, 0.16, 0.12, pixel) * (1.0 - smoothstep(0.1, 0.3, pixel))
			+ band(off, 0.0, 0.3, pixel) * smoothstep(0.1, 0.3, pixel));
		white = band(off, 4.1, 0.12, pixel) * dash;
	}
	white *= open_road;
	yellow *= open_road;
	float inside = step(off, half_wide - 0.5);
	float stripes = mix(step(0.5, fract(across / 1.3)), 0.5, smoothstep(0.25, 0.8, pixel));
	white += stripes * between(gap, 0.7, 3.7, pixel) * inside;
	white += between(gap, 4.4, 4.9, pixel) * toward * step(off, min(half_wide, EDGE));
	/* From far away the paint would drown out the districts. */
	float strength = 0.85 * mix(1.0, 0.4, smoothstep(0.2, 0.5, pixel));
	color = mix(color, YELLOW, clamp(yellow, 0.0, 1.0) * strength);
	return mix(color, WHITE, clamp(white, 0.0, 1.0) * strength);
}

void fragment() {
	vec2 at = place.xz;
	float pixel = max(length(dFdx(at)), length(dFdy(at))) * 0.75;
	/* From the middle of the nearest district, and from the middle of the avenues around it. */
	vec2 inside = at - district * round(at / district);
	vec2 off = abs(inside);
	vec2 avenue = district * 0.5 - off;
	vec2 half_wide = mix(vec2(STREET), vec2(AVENUE), step(avenue, vec2(23.0)));
	/* Signed so that traffic keeps to the right with its district beside it. */
	vec2 across = mix(inside, -avenue * sign(inside), step(avenue, vec2(23.0)));
	vec2 near = abs(across);
	bool on_x = near.y < half_wide.y;
	bool on_z = near.x < half_wide.x;

	float fine = texture(noise, at / 3.1).r;
	float wide = texture(pools, at / 41.0).r;
	float rough = dot(texture(color_map, at / 4.5).rgb, vec3(0.333));
	vec3 color = vec3(0.052, 0.054, 0.058) * (0.75 + rough * 1.1) * (0.92 + 0.16 * fine);
	float edge = min(half_wide.x - near.x, half_wide.y - near.y);
	if (on_x != on_z) {
		float a = on_x ? across.y : across.x;
		float half_width = on_x ? half_wide.y : half_wide.x;
		float along = on_x ? near.x : near.y;
		float crossing = on_x ? half_wide.x : half_wide.y;
		float line = on_x ? place.x : place.z;
		float t = on_x ? across.x : -across.y;
		edge = half_width - abs(a);
		if (half_width > 10.0) {
			/* A paler strip for parking along the curb, and darker tracks where wheels run. */
			float strip = smoothstep(EDGE - 0.1, EDGE + 0.1, abs(a));
			color = mix(color, color * 1.45, strip);
			float lane = abs(mod(abs(a) - 1.5, 4.0) - 2.0);
			color *= 1.0 - 0.14 * (1.0 - strip) * band(lane, 0.85, 0.6, pixel);
		}
		color = paint(color, a, along, half_width, crossing, step(a * t, 0.0), line, pixel);
	}
	/* The curb throws a thin shade on the road. */
	color *= mix(0.55, 1.0, smoothstep(0.0, 0.7, max(edge, on_x && on_z ? 1.0 : 0.0)));

	/* Lamps stand on the medians, halfway between two crossings. */
	vec2 lamp = vec2(length(vec2(avenue.x, off.y - lamp_at)), length(vec2(avenue.y, off.x - lamp_at)));
	float lit = exp(-lamp.x * lamp.x / 150.0) + exp(-lamp.y * lamp.y / 150.0);
	color *= vec3(1.0) + vec3(1.9, 1.35, 0.75) * lit;

	/* Puddles only gather along the curb. The rest of the road has a faint sheen. */
	float puddle = smoothstep(0.60, 0.66, wide + (fine - 0.5) * 0.1);
	puddle *= smoothstep(2.6, 1.2, edge) * wet;
	color *= 1.0 - 0.45 * puddle;
	vec2 bend = vec2(fine - 0.5, texture(noise, at / 2.3 + 0.4).r - 0.5) * 0.006;
	vec3 seen = min(texture(mirror, SCREEN_UV + bend).rgb, vec3(0.2));
	color += seen * mirrored * wet * mix(0.012, 0.4, puddle);

	float away = smoothstep(clear_radius, clear_radius + 24.0, length(at - vec2(24.0)));
	ALBEDO = mix(color, SMOG, clamp(smog_at(place) * mix(0.3, 1.0, away), 0.0, 1.0));
}
"

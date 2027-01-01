extends RefCounted
## The shader of people who stay in one place: protesters with signs, and guests of a street party.

## UV.x is the part: 0 skin, 1 coat, 2 stick, 3 and 4 legs, 5 cardboard sign, 6 balloon and
## 7 raised arm. UV2 is the place on the sign. INSTANCE_CUSTOM holds a number that sets people
## apart, then which sign they hold, with -1 for none and -2 for somebody on duty, and then the
## side they come from, as metres along X and Z.
const CODE := "
shader_type spatial;
render_mode unshaded, cull_disabled;
#include_shared
uniform sampler2D signs : source_color, filter_linear_mipmap_anisotropic;
/** From 0, when nobody is there, to 1, when everybody has arrived. */
instance uniform float arrived = 1.0;
/** How high they jump. */
instance uniform float mood = 1.0;
varying vec3 place;
varying vec3 color;
varying vec2 sign_spot;
varying float part;
void vertex() {
	part = UV.x;
	float chance = INSTANCE_CUSTOM.x;
	float here = smoothstep(0.0, 1.0, clamp(arrived * 1.8 - chance * 0.8, 0.0, 1.0));
	float beat = clock * (4.2 + chance * 2.0) + chance * 40.0;
	float jump = max(sin(beat), 0.0) * 0.28 * mood * step(0.35, fract(chance * 7.3));
	vec3 spot = VERTEX;
	float walks = (1.0 - here) * 6.0;
	if (part > 2.5 && part < 4.5) {
		spot.z += sin(walks * 6.0) * (part > 3.5 ? 0.3 : -0.3) * (0.85 - spot.y) * step(0.01, walks);
	}
	bool held = (part > 4.5) || (part > 1.5 && part < 2.5);
	if (held) {
		float sway = sin(beat * 0.5 + chance * 9.0) * 0.16;
		spot.x += sway * (spot.y - 1.2);
		spot = INSTANCE_CUSTOM.y < -0.5 ? vec3(0.0, 1.2, 0.0) : spot;
	}
	bool on_duty = INSTANCE_CUSTOM.y < -1.5;
	spot = on_duty && part > 6.5 ? vec3(0.0, 1.2, 0.0) : spot;
	spot.y += on_duty ? 0.0 : jump;
	spot *= step(0.02, here);
	VERTEX = spot;
	vec4 at = MODEL_MATRIX * vec4(spot, 1.0);
	at.xz += INSTANCE_CUSTOM.zw * (1.0 - here);
	VERTEX = (inverse(MODEL_MATRIX) * at).xyz;
	place = at.xyz;
	vec3 facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	color = vec3(0.4, 0.26, 0.2);
	color = part > 0.5 ? COLOR.rgb : color;
	color = part > 1.5 ? vec3(0.3, 0.2, 0.1) : color;
	color = part > 2.5 ? vec3(0.05, 0.05, 0.06) : color;
	color = part > 5.5 ? COLOR.rgb * (part > 6.5 ? 1.0 : 2.4) : color;
	color *= 0.5 + 0.55 * max(facing.y, 0.0) + 0.3 * max(facing.x, 0.0) + 0.2 * max(facing.z, 0.0);
	float cell = max(INSTANCE_CUSTOM.y, 0.0);
	sign_spot = (vec2(mod(cell, 4.0), floor(cell / 4.0)) + UV2) / vec2(4.0, 6.0);
}
void fragment() {
	vec3 seen = color * 0.62;
	if (part > 4.5 && part < 5.5) {
		seen = texture(signs, sign_spot).rgb * 0.62;
	}
	ALBEDO = mix(seen, SMOG, smog_at(place) * 0.7);
}
"

## A banner, with UV as the place in the image of signs.
const BANNER := "
shader_type spatial;
render_mode unshaded, cull_disabled;
#include_shared
uniform sampler2D signs : source_color, filter_linear_mipmap_anisotropic;
varying vec3 place;
void vertex() {
	VERTEX.z += sin(VERTEX.x * 0.9 + clock * 2.2) * 0.14;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	ALBEDO = mix(texture(signs, UV).rgb * 0.66, SMOG, smog_at(place) * 0.7);
}
"

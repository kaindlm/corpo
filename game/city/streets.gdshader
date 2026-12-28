shader_type spatial;
render_mode unshaded;

/** Streets run between city blocks on a grid of this size. Cars are painted on, not modeled. */
const float BLOCK = 5.0;

varying vec2 ground;

void vertex() {
	ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.5);
}

vec3 traffic(float along, float across, float street) {
	vec3 light = vec3(0.0);
	for (int i = 0; i < 2; i++) {
		float way = i == 0 ? 1.0 : -1.0;
		float lane = 1.0 - smoothstep(0.02, 0.07, abs(across - 0.17 * way));
		float road = along * way - TIME * (0.45 + 0.25 * hash(vec2(street, way)));
		float slot = floor(road / 1.3);
		float car = step(0.45, hash(vec2(slot, street * 2.0 + way)));
		float place = fract(road / 1.3) * 1.3;
		float beam = smoothstep(0.0, 0.3, place) * (1.0 - smoothstep(0.3, 0.34, place));
		light += lane * car * beam * (i == 0 ? vec3(1.0, 0.85, 0.6) : vec3(1.0, 0.12, 0.2));
	}
	return light;
}

void fragment() {
	vec2 street = floor(ground / BLOCK);
	vec2 from_middle = ground - (street + 0.5) * BLOCK;
	vec2 is_street = 1.0 - smoothstep(vec2(0.42), vec2(0.45), abs(from_middle));
	float road = max(is_street.x, is_street.y);
	vec3 color = mix(vec3(0.03, 0.026, 0.055), vec3(0.055, 0.045, 0.085), road);
	color += traffic(ground.y, from_middle.x, street.x) * is_street.x * (1.0 - is_street.y);
	color += traffic(ground.x, from_middle.y, street.y + 40.0) * is_street.y * (1.0 - is_street.x);
	ALBEDO = color;
}

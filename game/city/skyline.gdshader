shader_type spatial;
render_mode unshaded;

/** Towers outside the playable city, with windows painted on. */
varying vec3 place;
varying vec3 side;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	side = NORMAL;
}

void fragment() {
	vec2 size = vec2(0.24, 0.36);
	vec2 wall = vec2(abs(side.x) > 0.5 ? place.z : place.x, place.y);
	vec2 cell = floor(wall / size);
	vec2 within = fract(wall / size);
	float chance = fract(sin(dot(cell, vec2(12.99, 78.23))) * 43758.5);
	float lit = step(0.8, chance) * step(0.3, within.x) * step(0.45, within.y);
	lit *= 1.0 - step(0.5, abs(side.y));
	vec3 tint = mix(vec3(0.85, 0.5, 0.35), vec3(0.3, 0.45, 0.8), step(0.92, chance));
	float distance_away = max(abs(place.x), abs(place.z));
	float haze = smoothstep(8.0, 30.0, distance_away);
	float shade = abs(side.x) > 0.5 ? 0.7 : (abs(side.y) > 0.5 ? 1.3 : 1.0);
	ALBEDO = mix(vec3(0.045, 0.035, 0.085) * shade + tint * lit * 0.35, vec3(0.05, 0.025, 0.09), haze);
}

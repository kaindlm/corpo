shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;

/** The owner's color along the curb of a district. The plane is 110 metres wide. */
uniform vec3 owner : source_color = vec3(1.0);
uniform float strength = 0.5;
uniform float selected = 0.0;
const float HALF = 41.6;

void fragment() {
	vec2 place = abs(UV - 0.5) * 110.0;
	vec2 outside = max(place - HALF, 0.0);
	float edge = length(outside) + min(max(place.x, place.y) - HALF, 0.0);
	float line = 1.0 - smoothstep(0.7 + 0.6 * selected, 1.1 + 0.6 * selected, abs(edge));
	float glow = exp(-abs(edge) * 0.22) * 0.4;
	vec3 color = mix(owner, vec3(1.0), selected * line * 0.7);
	/* The city is dark and its picture is brightened about five times. */
	ALBEDO = color * (line + glow) * (strength + 0.5 * selected) * 0.34
		* (1.0 - smoothstep(6.0, 11.0, edge));
}

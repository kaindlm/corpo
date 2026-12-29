shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;

/** The owner's color along the curb of a district. The plane is 55 metres wide, the block 37. */
uniform vec3 owner : source_color = vec3(1.0);
uniform float strength = 0.5;
uniform float selected = 0.0;
const float HALF = 18.6;

void fragment() {
	vec2 place = abs(UV - 0.5) * 55.0;
	vec2 outside = max(place - HALF, 0.0);
	float edge = length(outside) + min(max(place.x, place.y) - HALF, 0.0);
	float line = 1.0 - smoothstep(0.3 + 0.5 * selected, 0.6 + 0.5 * selected, abs(edge));
	float glow = exp(-abs(edge) * 0.45) * 0.35;
	vec3 color = mix(owner, vec3(1.0), selected * line * 0.7);
	/* The city is dark and its picture is brightened about five times. */
	ALBEDO = color * (line + glow) * (strength + 0.5 * selected) * 0.2
		* (1.0 - smoothstep(5.0, 8.5, edge));
}

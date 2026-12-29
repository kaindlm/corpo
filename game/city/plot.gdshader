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
	/* Wider when the camera is far away, so that it always stands out from the paint. */
	float wide = 0.7 + 0.6 * selected + 0.9 * length(fwidth(place));
	float line = 1.0 - smoothstep(wide, wide + 0.4, abs(edge));
	float glow = exp(-abs(edge) * 0.9) * 0.3;
	vec3 color = mix(owner, vec3(1.0), selected * line * 0.7);
	/* The city is dark and its picture is brightened about five times. */
	ALBEDO = color * (line + glow) * (strength + 0.5 * selected) * 0.34
		* (1.0 - smoothstep(6.0, 11.0, edge));
}

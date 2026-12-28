shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never;

/** The owner's color along the edge of a district. The plane is 6 units wide, the plot 4.3. */
uniform vec3 owner : source_color = vec3(1.0);
uniform float strength = 0.5;
uniform float selected = 0.0;

void fragment() {
	vec2 place = abs(UV - 0.5) * 6.0;
	vec2 outside = max(place - 2.05, 0.0);
	float edge = length(outside) + min(max(place.x, place.y) - 2.05, 0.0);
	float line = 1.0 - smoothstep(0.03 + 0.05 * selected, 0.06 + 0.05 * selected, abs(edge));
	float glow = exp(-abs(edge) * 3.5) * 0.45 + exp(-max(-edge, 0.0) * 0.8) * step(edge, 0.0) * 0.1;
	vec3 color = mix(owner, vec3(1.0), selected * line);
	ALBEDO = color * (line + glow) * (strength + 0.5 * selected)
		* (1.0 - smoothstep(0.6, 0.95, edge));
}

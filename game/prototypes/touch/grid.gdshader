shader_type spatial;
render_mode unshaded;

uniform vec3 fill : source_color = vec3(0.16, 0.18, 0.22);
uniform vec3 line : source_color = vec3(0.42, 0.47, 0.55);
uniform float line_width = 0.03;

varying vec2 ground;

void vertex() {
	ground = VERTEX.xz;
}

void fragment() {
	vec2 from_line = 0.5 - abs(fract(ground) - 0.5);
	vec2 blur = fwidth(ground);
	vec2 strength = 1.0 - smoothstep(vec2(line_width) - blur * 0.5, vec2(line_width) + blur, from_line);
	ALBEDO = mix(fill, line, max(strength.x, strength.y));
}

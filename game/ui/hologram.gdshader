shader_type canvas_item;

/** Shows one frame from a sheet filmed in shades of grey, in the color of the corp. */
uniform sampler2D sheet : filter_linear;
uniform vec3 tint = vec3(1.0);
uniform vec2 frame = vec2(0.0);
uniform vec2 grid = vec2(8.0, 6.0);
/** What the light was filmed at. */
const float FILMED = 0.45;

void fragment() {
	float light = max(texture(sheet, (frame + clamp(UV, 0.004, 0.996)) / grid).r - 0.02, 0.0);
	vec3 color = tint * light / FILMED + vec3(0.5) * smoothstep(0.25, 0.55, light);
	COLOR = vec4(vec3(0.027, 0.022, 0.032) + color, 1.0);
}

shader_type spatial;
render_mode unshaded;

uniform sampler2D ad : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float brightness = 1.25;
/** Share of a full ad that scrolls past in a second. */
uniform float speed = 0.02;

void fragment() {
	ALBEDO = texture(ad, vec2(UV.x, UV.y + TIME * speed)).rgb * brightness;
}

shader_type spatial;
render_mode unshaded;

uniform sampler2D ad : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float brightness = 1.25;
/** Seconds for one full ad to scroll past. Matt picked this speed. */
uniform float scroll_time = 16.0;

void fragment() {
	ALBEDO = texture(ad, vec2(UV.x, UV.y + TIME / scroll_time)).rgb * brightness;
}

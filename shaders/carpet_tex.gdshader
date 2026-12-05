shader_type spatial;
// Chroma-key серого. ВАЖНО: sampler и key оба source_color —
// иначе пороги в sRGB, а сэмпл в linear → серая плита (баг со скринов).

render_mode unshaded, cull_disabled, depth_draw_opaque;

uniform sampler2D carpet_tex : source_color, filter_linear;
uniform vec3 key_color : source_color = vec3(0.502, 0.502, 0.502); // #808080
uniform float key_tolerance : hint_range(0.01, 0.5) = 0.18;

void fragment() {
	vec3 c = texture(carpet_tex, UV).rgb;
	if (distance(c, key_color) < key_tolerance) {
		discard;
	}
	ALBEDO = c;
}

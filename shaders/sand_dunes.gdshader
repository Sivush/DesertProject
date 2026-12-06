shader_type spatial;
render_mode cull_back;

uniform vec4 sand_color : source_color = vec4(0.898, 0.702, 0.420, 1.0); // #e5b36b
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float dune_height = 0.35;
uniform float dune_scale = 0.08;
uniform float roughness_val : hint_range(0.0, 1.0) = 0.92;

void vertex() {
	float n = texture(noise_tex, UV * 4.0).r;
	VERTEX.y += (n - 0.5) * 2.0 * dune_height;
}

void fragment() {
	float n = texture(noise_tex, UV * 6.0 + vec2(0.17, -0.11)).r;
	vec3 col = sand_color.rgb * (0.82 + n * 0.28);
	ALBEDO = col;
	ROUGHNESS = roughness_val;
}

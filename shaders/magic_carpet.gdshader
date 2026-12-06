shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha, unshaded;

uniform sampler2D carpet_tex : source_color, filter_linear_mipmap;
uniform float alpha_scissor : hint_range(0.0, 1.0) = 0.5;
uniform float wave_speed = 3.5;
uniform float wave_amplitude = 0.04;
uniform float edge_flutter = 0.08;
uniform float roughness_val : hint_range(0.0, 1.0) = 0.85;

void vertex() {
	vec2 centered = (UV - 0.5) * 2.0;
	float edge_x = pow(abs(centered.x), 2.0);
	float edge_y = pow(abs(centered.y), 2.0);

	// Волна вдоль длины ковра (UV.y)
	float main_wave = sin(UV.y * 8.0 - TIME * wave_speed) * wave_amplitude;
	float corner_wave = sin(UV.x * 6.0 + TIME * wave_speed * 1.3) *
			cos(UV.y * 7.0 - TIME * wave_speed * 1.1) * edge_flutter;

	float mask = clamp(edge_x * 0.7 + edge_y * 0.8, 0.12, 1.0);
	// Ближний край (к пилоту / низ экрана, UV.y→1) не задираем
	float near_dampen = mix(1.0, 0.55, smoothstep(0.65, 1.0, UV.y));
	float disp = (main_wave + corner_wave) * mask * near_dampen;
	disp -= (edge_x * 0.05 + edge_y * 0.04);
	// Смещение по нормали: работает и для FACE_Y (лаборатория), и для FACE_Z (FPV)
	VERTEX += NORMAL * disp;
}

void fragment() {
	vec4 tex = texture(carpet_tex, UV);
	if (tex.a < alpha_scissor) {
		discard;
	}
	ALBEDO = tex.rgb;
	ALPHA = 1.0;
	ROUGHNESS = roughness_val;
}

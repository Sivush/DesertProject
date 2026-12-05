shader_type spatial;
// Стеклянный шар: заливка + блики. Лёгкое внутреннее свечение даёт ощущение, что свет проходит сквозь.

render_mode unshaded, cull_back;

uniform vec4 gem_color : source_color = vec4(1.0, 0.2, 0.2, 1.0);
uniform float inner_glow : hint_range(0.0, 1.0) = 0.28;
uniform vec3 light_dir_view = vec3(-0.35, 0.75, 0.55);
uniform float highlight_sharp : hint_range(8.0, 256.0) = 96.0;
uniform float highlight_strength : hint_range(0.0, 2.0) = 1.35;
uniform float highlight_soft : hint_range(0.0, 1.0) = 0.35;

void fragment() {
	vec3 N = normalize(NORMAL);
	vec3 V = normalize(VIEW);
	float ndotv = clamp(dot(N, V), 0.0, 1.0);
	float core = pow(ndotv, 1.25);

	vec3 color = gem_color.rgb;

	vec3 L = normalize(light_dir_view);
	float ndotl = clamp(dot(N, L), 0.0, 1.0);
	vec3 body = color * (0.42 + ndotl * 0.7);
	body = mix(body, color * 1.15, core * 0.45);

	vec3 H = normalize(V + L);
	float spec = pow(clamp(dot(N, H), 0.0, 1.0), highlight_sharp);
	float soft = pow(clamp(dot(N, H), 0.0, 1.0), highlight_sharp * 0.22) * highlight_soft;
	vec3 L2 = normalize(vec3(0.55, 0.25, 0.7));
	float spec2 = pow(clamp(dot(N, normalize(V + L2)), 0.0, 1.0), 48.0) * 0.25;

	vec3 highlight = vec3(1.0) * (spec * highlight_strength + soft + spec2);
	vec3 glow = color * core * inner_glow;

	ALBEDO = body + glow + highlight;
}

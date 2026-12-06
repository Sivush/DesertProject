shader_type spatial;
render_mode unshaded, cull_back;

uniform vec4 core_color : source_color = vec4(0.6, 0.9, 1.0, 1.0);
uniform vec4 edge_color : source_color = vec4(0.1, 0.35, 1.0, 1.0);
uniform float emission_energy : hint_range(1.0, 8.0) = 3.2;
uniform sampler2D noise_tex : repeat_enable;
uniform float speed = 0.25;

void fragment() {
	// Френель: 0 в центре взгляда, 1 по краям сферы
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);

	// Два слоя шума, бегущие навстречу друг другу для эффекта завихрения
	vec2 uv1 = UV * 2.0 + vec2(TIME * speed, TIME * speed * 0.6);
	vec2 uv2 = UV * 3.0 - vec2(TIME * speed * 0.8, -TIME * speed * 0.4);

	float n1 = texture(noise_tex, uv1).r;
	float n2 = texture(noise_tex, uv2).r;
	float swirl = smoothstep(0.25, 0.85, (n1 + n2) * 0.5);

	// Смешиваем яркое ядро, вихри и более насыщенный край
	vec3 base = mix(core_color.rgb, edge_color.rgb, fresnel * 0.75);
	vec3 energy = base * (0.65 + swirl * 0.9);

	ALBEDO = energy * emission_energy;
}

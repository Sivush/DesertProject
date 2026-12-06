shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 sand_light : source_color = vec4(0.96, 0.78, 0.48, 1.0);
uniform vec4 sand_shadow : source_color = vec4(0.82, 0.58, 0.30, 1.0);
uniform vec4 horizon_haze : source_color = vec4(0.98, 0.85, 0.62, 1.0);

uniform sampler2D dune_noise : repeat_enable, filter_linear_mipmap;
uniform float scroll_speed = 0.08;
uniform float dune_scale = 1.6;
uniform float haze_start : hint_range(0.0, 1.0) = 0.45;

void fragment() {
	// Плавный скроллинг песка вниз (полёт вперёд)
	vec2 uv = UV * dune_scale - vec2(0.0, TIME * scroll_speed);

	// Широкие барханы, не мелкая рябь
	vec2 stretched_uv = vec2(uv.x * 0.45, uv.y * 1.35);
	float n1 = texture(dune_noise, stretched_uv).r;
	float n2 = texture(dune_noise, stretched_uv * 2.1 + vec2(0.2, 0.1)).r * 0.35;
	float dunes = smoothstep(0.25, 0.82, n1 * 0.75 + n2);

	vec3 sand_col = mix(sand_shadow.rgb, sand_light.rgb, dunes);

	// Тёплая дымка к горизонту (верх экрана / даль UV)
	float depth_fade = smoothstep(haze_start, 0.0, UV.y);
	sand_col = mix(sand_col, horizon_haze.rgb, depth_fade * 0.45);

	ALBEDO = sand_col;
	ROUGHNESS = 0.92;
	SPECULAR = 0.15;
}

shader_type spatial;
// Орнамент «персидского» ковра: красный / золото / индиго.

render_mode unshaded, cull_disabled, blend_mix, depth_draw_opaque;

uniform vec4 base_color : source_color = vec4(0.55, 0.12, 0.14, 1.0);
uniform vec4 accent_color : source_color = vec4(0.85, 0.68, 0.28, 1.0);
uniform vec4 ink_color : source_color = vec4(0.12, 0.18, 0.42, 1.0);
uniform float fringe_sway : hint_range(0.0, 1.0) = 0.0; // 1 = кисточка, качается

varying vec2 uv_out;

void vertex() {
	uv_out = UV;
	if (fringe_sway > 0.5) {
		// Лёгкое покачивание кончика кисточки
		float tip = UV.y; // 0 у корня, 1 у конца
		float sway = sin(TIME * 2.4 + UV.x * 6.0 + NODE_POSITION_WORLD.x) * 0.04 * tip * tip;
		VERTEX.x += sway;
		VERTEX.z += cos(TIME * 2.1 + UV.x * 4.0) * 0.02 * tip * tip;
	}
}

void fragment() {
	vec2 uv = uv_out;
	// Рамка
	float border = max(smoothstep(0.04, 0.0, uv.x), smoothstep(0.04, 0.0, 1.0 - uv.x));
	border = max(border, max(smoothstep(0.06, 0.0, uv.y), smoothstep(0.06, 0.0, 1.0 - uv.y)));

	// Медальоны / розетки
	vec2 g = abs(fract(uv * vec2(6.0, 4.0)) - 0.5);
	float diam = smoothstep(0.28, 0.12, length(g));
	float lines = abs(sin(uv.x * 40.0)) * abs(sin(uv.y * 28.0));
	lines = smoothstep(0.85, 1.0, lines);

	vec3 col = base_color.rgb;
	col = mix(col, ink_color.rgb, diam * 0.75);
	col = mix(col, accent_color.rgb, lines * 0.55);
	col = mix(col, accent_color.rgb, border * 0.85);

	if (fringe_sway > 0.5) {
		// Кисточка: полоски нитей
		float thread = abs(sin(uv.x * 50.0));
		col = mix(accent_color.rgb * 0.75, accent_color.rgb, thread);
		ALBEDO = col;
		ALPHA = smoothstep(0.0, 0.12, uv.y) * (0.5 + 0.5 * thread);
	} else {
		ALBEDO = col;
		ALPHA = 1.0;
	}
}

shader_type spatial;
// Ближе к orbs-five-sheet: стекло, яркое ядро, нити вихря, искорки.

render_mode unshaded, cull_back;

uniform vec4 gem_color : source_color = vec4(1.0, 0.2, 0.2, 1.0);
uniform float swirl_speed : hint_range(0.0, 4.0) = 1.35;
uniform vec3 light_dir_view = vec3(-0.4, 0.8, 0.45);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(a, b, u.x) + (c - a) * u.y * (1.0 - u.x) + (d - b) * u.x * u.y;
}

void fragment() {
	vec3 N = normalize(NORMAL);
	vec3 V = normalize(VIEW);
	float ndotv = clamp(dot(N, V), 0.0, 1.0);
	float core = pow(ndotv, 1.6);

	vec3 color = gem_color.rgb;
	vec3 hot = min(color * 1.5 + vec3(0.35), vec3(1.0));
	vec3 mid = color * 0.95;
	vec3 deep = color * 0.22;

	vec2 p = UV - vec2(0.5);
	float ang = atan(p.y, p.x);
	float rad = length(p) * 2.0;

	// Спираль / туманность
	float spiral = sin(ang * 4.0 - rad * 16.0 + TIME * swirl_speed);
	float arms = sin(ang * 9.0 + rad * 10.0 - TIME * swirl_speed * 1.3) * 0.5 + 0.5;
	float fog = noise(vec2(ang * 1.5 + TIME * 0.25, rad * 6.0));
	float field = clamp(0.45 + spiral * 0.35 + arms * 0.25 + fog * 0.2, 0.0, 1.0);

	// Яркое ядро в центре
	float nucleus = smoothstep(0.55, 0.0, rad);
	field = max(field, nucleus * 1.2);

	// Мелкие искорки
	float sparks = step(0.92, noise(p * 28.0 + vec2(TIME * 0.4, TIME * 0.2)));
	sparks *= smoothstep(0.85, 0.2, rad);

	vec3 body = mix(deep, mid, field);
	body = mix(body, hot, nucleus * 0.85);
	body += vec3(1.0) * sparks * 0.9;
	body = mix(body, hot, core * 0.35);

	float fresnel = pow(1.0 - ndotv, 3.0);
	body = mix(body, vec3(1.0), fresnel * 0.22);

	vec3 L = normalize(light_dir_view);
	vec3 H = normalize(V + L);
	float spec = pow(max(dot(N, H), 0.0), 120.0);
	float soft = pow(max(dot(N, H), 0.0), 28.0) * 0.25;

	ALBEDO = body + vec3(1.0) * (spec * 1.6 + soft) + hot * nucleus * 0.35;
}

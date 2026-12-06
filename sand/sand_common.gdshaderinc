// Общее для песка (sand.gdshader) и слоя песка над плитками (sand_cover.gdshader).
// Волны считаются по мировым координатам X и Z, поэтому слой над плиткой
// совпадает с песком под ним точь-в-точь, без швов и пятен.

// ---------- НАСТРОЙКИ ВОЛН (стартовый «красивый» пустынный рельеф) ----------
const float RIPPLE_LENGTH = 0.95;
const float RIPPLE_HEIGHT = 0.062;
const float RIPPLE_WARP = 1.55;  // спокойные изгибы гребней
const vec2 WARP_SCALE = vec2(0.032, 0.048);
const float LENGTH_WARP_SCALE = 0.04;
const float AMP_SCALE = 0.025;
const float GRAIN_SCALE = 10.0;
const float GRAIN_STRENGTH = 0.045;
const float DUNE_SCALE = 0.014;
const float DUNE_HEIGHT = 0.022;
const float SECONDARY = 0.1;  // едва заметная вторая рябь — не ломает главный узор
// Тёплая охра, глубже и без «жёлтой засветки»
const vec3 SAND_LOW = vec3(0.58, 0.42, 0.26);
const vec3 SAND_HIGH = vec3(0.78, 0.62, 0.38);

uniform sampler2D warp_texture : filter_linear_mipmap, repeat_enable;

global uniform vec2 sand_offset_old;
global uniform vec2 sand_offset_new;
global uniform vec2 wind_dir;
global uniform float wind_front;

varying vec3 world_pos;

// Профиль настоящей ряби: длинный пологий подъём и короткий более крутой спуск
float ripple_profile(float phase) {
	float s = fract(phase);
	return s < 0.74 ? smoothstep(0.0, 0.74, s) : 1.0 - smoothstep(0.74, 1.0, s);
}

float sand_height(vec2 p) {
	float passed = smoothstep(wind_front + 0.5, wind_front - 0.5, dot(p, wind_dir));
	vec2 q = p + mix(sand_offset_old, sand_offset_new, passed);

	float warp = texture(warp_texture, q * WARP_SCALE).r;
	float length_noise = texture(warp_texture, q * LENGTH_WARP_SCALE + vec2(0.41, 0.17)).r;
	float local_length = RIPPLE_LENGTH * mix(0.9, 1.12, length_noise);

	// Главные гребни почти поперечные, с очень лёгким наклоном
	float phase_main = (q.y * 0.98 + q.x * 0.05) / local_length + warp * RIPPLE_WARP;
	float main_ripples = ripple_profile(phase_main);

	float warp2 = texture(warp_texture, q * WARP_SCALE * 1.5 + vec2(0.2, 0.6)).r;
	float phase_sec = (q.y * 0.75 - q.x * 0.22) / (local_length * 0.7) + warp2 * (RIPPLE_WARP * 0.5);
	float sec_ripples = ripple_profile(phase_sec);

	float amp = mix(0.78, 1.0, texture(warp_texture, q * AMP_SCALE + vec2(0.7, 0.1)).r);
	float ripples = mix(main_ripples, sec_ripples, SECONDARY) * RIPPLE_HEIGHT * amp;

	float dunes = (texture(warp_texture, q * DUNE_SCALE).r - 0.5) * 2.0 * DUNE_HEIGHT;
	return ripples + dunes;
}

float sand_grain(vec2 p) {
	float g1 = texture(warp_texture, p * GRAIN_SCALE).r;
	float g2 = texture(warp_texture, p * (GRAIN_SCALE * 2.3) + vec2(0.17, 0.31)).r;
	return (g1 * 0.65 + g2 * 0.35 - 0.5) * 2.0;
}

vec3 sand_albedo(vec2 p) {
	float h = clamp(sand_height(p) / max(RIPPLE_HEIGHT + DUNE_HEIGHT, 0.001), 0.0, 1.0);
	float shade = pow(h, 0.85);
	vec3 base = mix(SAND_LOW, SAND_HIGH, shade);
	base += vec3(sand_grain(p) * GRAIN_STRENGTH);
	return clamp(base, vec3(0.0), vec3(1.0));
}

vec3 sand_world_normal(vec2 p) {
	float e = 0.035;
	float dx = (sand_height(p + vec2(e, 0.0)) - sand_height(p - vec2(e, 0.0))) / (2.0 * e);
	float dz = (sand_height(p + vec2(0.0, e)) - sand_height(p - vec2(0.0, e))) / (2.0 * e);
	return normalize(vec3(-dx, 1.0, -dz));
}

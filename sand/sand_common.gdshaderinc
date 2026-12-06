// Общее для песка (sand.gdshader) и слоя песка над плитками (sand_cover.gdshader).
// Волны по мировым XZ; узор повёрнут к солнцу — гребни дают объём как на референсе.

const float DUNE_ROT = 0.55;       // ~31° — гребни под углом к камере/солнцу
const float RIPPLE_LENGTH = 2.4;
const float RIPPLE_HEIGHT = 0.11;
const float RIPPLE_WARP = 1.85;
const vec2 WARP_SCALE = vec2(0.018, 0.026);
const float LENGTH_WARP_SCALE = 0.022;
const float AMP_SCALE = 0.014;
const float GRAIN_SCALE = 8.0;
const float GRAIN_STRENGTH = 0.03;
const float DUNE_SCALE = 0.007;
const float DUNE_HEIGHT = 0.085;
const float SECONDARY = 0.18;
const vec3 SAND_LOW = vec3(0.62, 0.40, 0.22);
const vec3 SAND_HIGH = vec3(0.96, 0.78, 0.48);
const vec3 SAND_RIM = vec3(1.0, 0.88, 0.62);

uniform sampler2D warp_texture : filter_linear_mipmap, repeat_enable;

global uniform vec2 sand_offset_old;
global uniform vec2 sand_offset_new;
global uniform vec2 wind_dir;
global uniform float wind_front;

varying vec3 world_pos;

vec2 rot2(vec2 p, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec2(c * p.x - s * p.y, s * p.x + c * p.y);
}

float ripple_profile(float phase) {
	float s = fract(phase);
	return s < 0.78 ? smoothstep(0.0, 0.78, s) : 1.0 - smoothstep(0.78, 1.0, s);
}

float sand_height(vec2 p) {
	float passed = smoothstep(wind_front + 0.5, wind_front - 0.5, dot(p, wind_dir));
	vec2 q = p + mix(sand_offset_old, sand_offset_new, passed);
	q = rot2(q, DUNE_ROT);

	float warp = texture(warp_texture, q * WARP_SCALE).r;
	float length_noise = texture(warp_texture, q * LENGTH_WARP_SCALE + vec2(0.41, 0.17)).r;
	float local_length = RIPPLE_LENGTH * mix(0.85, 1.2, length_noise);

	float phase_main = (q.y * 0.92 + q.x * 0.18) / local_length + warp * RIPPLE_WARP;
	float main_ripples = ripple_profile(phase_main);

	float warp2 = texture(warp_texture, q * WARP_SCALE * 1.4 + vec2(0.2, 0.6)).r;
	float phase_sec = (q.y * 0.7 - q.x * 0.28) / (local_length * 0.65) + warp2 * (RIPPLE_WARP * 0.45);
	float sec_ripples = ripple_profile(phase_sec);

	float amp = mix(0.7, 1.05, texture(warp_texture, q * AMP_SCALE + vec2(0.7, 0.1)).r);
	float ripples = mix(main_ripples, sec_ripples, SECONDARY) * RIPPLE_HEIGHT * amp;

	float d1 = texture(warp_texture, q * DUNE_SCALE).r;
	float d2 = texture(warp_texture, q * DUNE_SCALE * 1.7 + vec2(0.33, 0.11)).r;
	float dunes = (d1 * 0.7 + d2 * 0.3 - 0.5) * 2.0 * DUNE_HEIGHT;
	return ripples + dunes;
}

float sand_grain(vec2 p) {
	float g1 = texture(warp_texture, p * GRAIN_SCALE).r;
	float g2 = texture(warp_texture, p * (GRAIN_SCALE * 2.3) + vec2(0.17, 0.31)).r;
	return (g1 * 0.65 + g2 * 0.35 - 0.5) * 2.0;
}

vec3 sand_world_normal(vec2 p) {
	float e = 0.06;
	float dx = (sand_height(p + vec2(e, 0.0)) - sand_height(p - vec2(e, 0.0))) / (2.0 * e);
	float dz = (sand_height(p + vec2(0.0, e)) - sand_height(p - vec2(0.0, e))) / (2.0 * e);
	return normalize(vec3(-dx, 1.0, -dz));
}

vec3 sand_albedo(vec2 p) {
	float h_span = max(RIPPLE_HEIGHT + DUNE_HEIGHT, 0.001);
	float h = clamp(sand_height(p) / h_span, 0.0, 1.0);
	float shade = pow(h, 0.7);
	vec3 base = mix(SAND_LOW, SAND_HIGH, shade);

	vec3 n = sand_world_normal(p);
	float sun = clamp(dot(n, normalize(vec3(0.55, 0.65, -0.4))), 0.0, 1.0);
	base = mix(base * 0.82, mix(base, SAND_RIM, 0.35), sun);
	base += vec3(sand_grain(p) * GRAIN_STRENGTH);
	return clamp(base, vec3(0.0), vec3(1.0));
}

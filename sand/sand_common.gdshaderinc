// Общее для песка (sand.gdshader) и слоя песка над плитками (sand_cover.gdshader).
// Волны считаются по мировым координатам X и Z, поэтому слой над плиткой
// совпадает с песком под ним точь-в-точь, без швов и пятен.

// ---------- НАСТРОЙКИ ВОЛН ----------
const float RIPPLE_LENGTH = 0.7;  // расстояние между гребнями (для сравнения: плитка = 1.2)
const float RIPPLE_HEIGHT = 0.08;  // высота волн: больше = рельефнее, глубже тени во впадинах
const float RIPPLE_WARP = 6.0;  // насколько сильно гребни изгибаются
const vec2 WARP_SCALE = vec2(0.04, 0.06);  // размер изгибов: меньше = плавнее и шире
const vec3 SAND_LOW = vec3(0.78, 0.62, 0.40);  // цвет песка во впадине
const vec3 SAND_HIGH = vec3(0.92, 0.79, 0.57);  // цвет песка на гребне

uniform sampler2D warp_texture : filter_linear_mipmap, repeat_enable;  // шум, который изгибает гребни

varying vec3 world_pos;

// Форма одной волны от 0 (впадина) до 1 (гребень):
// длинный пологий подъём с наветренной стороны и короткий крутой спуск с подветренной
float ripple_profile(float phase) {
	float s = fract(phase);
	return s < 0.75 ? smoothstep(0.0, 0.75, s) : 1.0 - smoothstep(0.75, 1.0, s);
}

// Высота песка в точке p (p = мировые X и Z)
float sand_height(vec2 p) {
	float warp = texture(warp_texture, p * WARP_SCALE).r;
	return ripple_profile(p.y / RIPPLE_LENGTH + warp * RIPPLE_WARP) * RIPPLE_HEIGHT;
}

// Цвет песка: на гребнях светлее, во впадинах темнее
vec3 sand_albedo(vec2 p) {
	return mix(SAND_LOW, SAND_HIGH, sand_height(p) / RIPPLE_HEIGHT);
}

// Куда смотрит поверхность песка (в мире). Считаем наклон по разнице высот в соседних точках
vec3 sand_world_normal(vec2 p) {
	float e = 0.02;
	float dx = (sand_height(p + vec2(e, 0.0)) - sand_height(p - vec2(e, 0.0))) / (2.0 * e);
	float dz = (sand_height(p + vec2(0.0, e)) - sand_height(p - vec2(0.0, e))) / (2.0 * e);
	return normalize(vec3(-dx, 1.0, -dz));
}

// Песчаная волна ветра: полоса летящего песка, которая проходит над полем по направлению ветра.
// Квадрат повёрнут так, что его локальная ось X идёт по ветру.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

// ---------- НАСТРОЙКИ ----------
const float FRONT_WIDTH = 0.06;  // насколько резко нарастает фронт волны (меньше = резче)
const float TRAIL = 0.35;  // длина песчаного хвоста за фронтом (в долях квадрата)
const float WOBBLE = 0.10;  // насколько волнистый фронт
const float STREAKS = 8.0;  // сколько песчаных струй поперёк ветра
const float MAX_ALPHA = 0.85;  // плотность песка во фронте

uniform sampler2D noise_texture : filter_linear_mipmap, repeat_enable;
uniform vec3 sand_color : source_color = vec3(0.90, 0.74, 0.48);
uniform float progress = 0.0;  // где сейчас фронт: 0 = у начала квадрата, 1 = у конца. Двигает код
uniform vec2 quad_size = vec2(1.0, 1.0);  // размер квадрата: вдоль ветра и поперёк

varying vec2 pos01;  // точка на квадрате от 0 до 1: x = вдоль ветра (0 = откуда дует), y = поперёк

void vertex() {
	pos01 = VERTEX.xz / quad_size + 0.5;
}

void fragment() {
	float u = pos01.x;  // вдоль ветра
	float v = pos01.y;  // поперёк ветра

	// Фронт не прямой: местами вырывается вперёд, местами отстаёт
	float wobble = (texture(noise_texture, vec2(v * 0.7, TIME * 0.15)).r - 0.5) * 2.0 * WOBBLE;
	float behind = progress - (u + wobble);  // > 0 = точка уже позади фронта

	// Плотно у самого фронта, к хвосту тает, впереди фронта песка нет
	float band = smoothstep(-FRONT_WIDTH, 0.0, behind) * (1.0 - smoothstep(0.0, TRAIL, behind));

	// Струи: шум, вытянутый вдоль ветра и бегущий по ветру
	float streak = texture(noise_texture, vec2(u * 0.8 - TIME * 0.7, v * STREAKS)).r;

	ALBEDO = sand_color;
	ALPHA = band * mix(0.35, 1.0, streak) * MAX_ALPHA;
}

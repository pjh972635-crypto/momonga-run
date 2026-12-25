shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/tone.gdshaderinc"
#include "res://shaders/ground.gdshaderinc"
// 깨어난 시너지마다 한 조각씩 밝아지는 발밑의 고리. 신화를 얻으면 안쪽에 별이 돈다.
uniform vec3 colors[9] : source_color;
uniform int lit = 0;
uniform float myth = 0.0;
uniform float surge = 0.0;

float line(float d, float w) { return 1.0 - smoothstep(0.0, w, abs(d)); }

void vertex() {
	VERTEX = drape(MODEL_MATRIX, VERTEX, 0.055);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float turn = TIME * 0.35;
	float a = fract((atan(p.y, p.x) + turn) / TAU);
	float n = float(max(lit, 1));
	int slot = int(floor(a * n));
	vec3 tone = take(colors[min(slot, 8)]);
	float along = fract(a * n);
	float gap = smoothstep(0.02, 0.09, along) * smoothstep(0.02, 0.09, 1.0 - along);
	if (lit == 1) { gap = 1.0; }
	float beat = 0.8 + 0.2 * sin(TIME * 2.6 + float(slot) * 1.7);
	float g = (line(r - 0.8, 0.035) + line(r - 0.7, 0.014) * 0.6) * gap * beat;
	g += smoothstep(0.45, 0.8, r) * (1.0 - smoothstep(0.8, 0.96, r)) * 0.22 * gap;
	float flick = fract(sin(floor(a * n * 6.0) * 91.7) * 437.5);
	g += line(r - 0.88 - 0.03 * flick, 0.02) * step(0.45, flick) * gap * 0.8;
	float s = atan(p.x, p.y) - turn * 2.2;
	float star = cos(floor(0.5 + s / (TAU / 5.0)) * (TAU / 5.0) - s) * r;
	vec3 myth_tone = 0.6 + 0.4 * cos(TIME * 1.4 + vec3(0.0, 2.1, 4.2) + s);
	float m = line(star - 0.44, 0.03) * step(r, 0.68) * myth;
	// 더하기로 섞으면 밝은 바닥에서 하얗게 날아가 색을 알아볼 수 없다.
	vec3 deep = pow(tone, vec3(1.5)) * (1.15 + surge * 1.5);
	ALBEDO = give(mix(deep, myth_tone * 1.2, clamp(m, 0.0, 1.0)));
	ALPHA = clamp(g * (0.95 + surge) + m, 0.0, 1.0) * (1.0 - smoothstep(0.96, 1.0, r));
}

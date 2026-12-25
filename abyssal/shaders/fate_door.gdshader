shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/tone.gdshaderinc"
// 서 있는 카드 모양의 문. 겹친 마름모와 테두리, 그 사이로 번지는 문 너머의 빛.
uniform vec4 tone : source_color = vec4(0.5, 0.76, 1.0, 1.0);
uniform float power = 1.0;
uniform float guard = 0.0;
// 내기가 걸린 문: 테두리가 밝은 금빛으로 흐른다.
uniform float bet = 0.0;
uniform vec2 box = vec2(1.9, 2.8);

float line(float d, float w) {
	float s = fwidth(d) * 1.2;
	return 1.0 - smoothstep(w, w + s, abs(d));
}

void fragment() {
	vec2 p = (UV - 0.5) * box;
	vec2 half_box = box * 0.5;
	vec2 edge = half_box - abs(p);
	float rim = min(edge.x, edge.y);
	// 귀를 접은 모서리
	float cut = (half_box.x + half_box.y - 0.24) - (abs(p.x) + abs(p.y));
	rim = min(rim, cut * 0.7071);
	if (rim < 0.0) {
		discard;
	}
	float d = abs(p.x) / half_box.x + abs(p.y) / half_box.y;
	float a = 0.0;
	for (int i = 0; i < 4; i++) {
		a += line(d - (0.86 - float(i) * 0.15), 0.006) * (0.25 + 0.14 * float(i));
	}
	float mist = 0.5 + 0.5 * sin(p.y * 5.0 + TIME * 1.1 + sin(p.x * 6.0 - TIME * 0.7) * 1.2);
	float core = 1.0 - smoothstep(0.0, 0.75, d);
	vec3 frame = mix(vec3(0.86, 0.69, 0.4), vec3(1.0, 0.24, 0.2), guard);
	frame = mix(frame, vec3(1.0, 0.74, 0.28) * (0.8 + 0.5 * smoothstep(0.55, 1.0, sin((p.x + p.y) * 2.4 - TIME * 2.6))), bet);
	vec3 col = take(tone.rgb) * (0.055 + 0.05 * mist + 0.3 * core * (0.7 + 0.3 * mist)) * (0.6 + 0.6 * power);
	col += take(tone.rgb) * a * (0.6 + 0.5 * power);
	col = mix(col, frame * 0.9, line(rim - 0.05, 0.026));
	col = mix(col, frame * 0.45, line(rim - 0.12, 0.007));
	// 내기가 걸리면 테두리가 두 겹이 된다.
	col = mix(col, frame, bet * line(rim - 0.14, 0.03));
	col = mix(vec3(0.02, 0.016, 0.026), col, smoothstep(0.0, 0.02, rim));
	ALBEDO = give(col);
}

shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/tone.gdshaderinc"
#include "res://shaders/ground.gdshaderinc"
// 바닥에 누운 운명의 바퀴. 여섯 칸과 그 위의 그림, 도는 동안 밝아지는 한 칸.
uniform sampler2D marks : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 tones[6] : source_color;
// 지금 밝은 칸. 없으면 -1.
uniform float lit = -1.0;
// 멈춘 뒤 그 칸만 남기고 어두워지는 몫
uniform float settled = 0.0;
// 위에 서서 채운 몫
uniform float progress = 0.0;
uniform float fade = 1.0;

void vertex() {
	VERTEX = drape(MODEL_MATRIX, VERTEX, 0.06);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	// 위에서부터 시계 방향으로 센다.
	float turn = fract(atan(p.x, -p.y) / TAU + 1.0 / 12.0);
	int slot = int(floor(turn * 6.0)) % 6;
	float to_edge = abs(fract(turn * 6.0) - 0.5) * 2.0;
	float spoke = smoothstep(1.0 - 0.03 / max(r, 0.12), 1.0, to_edge);
	float aa = fwidth(r) * 1.3;
	float disc = 1.0 - smoothstep(0.97 - aa, 0.97, r);
	float hub = 1.0 - smoothstep(0.2, 0.2 + aa, r);
	float on = step(abs(float(slot) - lit), 0.5) * step(-0.5, lit);
	vec3 tone = take(tones[slot].rgb);
	vec3 gold = vec3(0.86, 0.66, 0.34);
	vec3 col = mix(vec3(0.03, 0.024, 0.042), tone, 0.16 + 0.16 * smoothstep(0.2, 0.95, r));
	col = mix(col, tone * 1.15, on * 0.75);
	float mark = texture(marks, UV).a * disc * (1.0 - hub);
	col = mix(col, mix(tone, vec3(1.0), 0.45 + 0.4 * on), mark);
	float dim = settled * (1.0 - on);
	col *= 1.0 - 0.8 * dim;
	float rim = smoothstep(0.88, 0.88 + aa, r) + (1.0 - smoothstep(0.0, 0.02 + aa, abs(r - 0.21)));
	col = mix(col, gold * 0.75, clamp(max(rim, spoke * step(0.2, r)), 0.0, 1.0));
	// 테두리를 따라 차오르는 빛
	float around = fract(atan(p.x, -p.y) / TAU + 1.0);
	col = mix(col, vec3(1.0, 0.93, 0.7), smoothstep(0.88, 0.88 + aa, r) * step(around, progress));
	col = mix(col, gold * (0.35 + 0.5 * progress), hub);
	ALBEDO = give(col);
	ALPHA = disc * fade * (0.94 - 0.45 * dim);
}

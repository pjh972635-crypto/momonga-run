shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/tone.gdshaderinc"
#include "res://shaders/ground.gdshaderinc"
// 초고의 바닥. 0: 바둑판, 1: 틈이 있는 올가미 고리, 2: 발자국, 3: 서야 할 자리
uniform int mode = 0;
uniform float reach = 11.0;
uniform float cell = 2.8;
uniform float parity = 0.0;   // 먼저 베일 칸. 0 또는 1
uniform float heat = 0.0;     // 0에서 1로 달아오른다
uniform float flash = 0.0;
uniform float radius = 8.0;
uniform float gap = 0.0;      // 틈의 방향
uniform float half_gap = 0.6;
uniform vec4 color : source_color = vec4(0.9, 0.22, 0.14, 1.0);
uniform vec4 other : source_color = vec4(0.45, 0.95, 1.0, 1.0);

void vertex() {
	VERTEX = drape(MODEL_MATRIX, VERTEX, 0.075);
}

float line(float d, float w) { return 1.0 - smoothstep(0.0, w, abs(d)); }

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * reach;
	float r = length(p);
	vec3 tint = take(color.rgb);
	float a = 0.0;
	if (mode == 0) {
		vec2 q = p / cell;
		vec2 f = abs(fract(q) - 0.5) * cell;
		float inner = cell * 0.5 - max(f.x, f.y);
		float mine = step(abs(mod(floor(q.x) + floor(q.y), 2.0) - parity), 0.5);
		float hatch = smoothstep(0.36, 0.46, abs(fract((p.x + p.y) * 0.7) - 0.5));
		float fill = step(cell * 0.5 * (1.0 - heat), max(f.x, f.y));
		// 다음에 베일 칸만 붉다. 그다음 칸은 가는 먹선으로만 보인다.
		a = mine * (0.16 + 0.2 * hatch + 0.34 * fill + 0.9 * line(inner - 0.09, 0.08)) + (1.0 - mine) * 0.3 * line(inner - 0.09, 0.05);
		tint = mix(vec3(0.03, 0.03, 0.04), mix(take(color.rgb) * vec3(0.42, 0.3, 0.32), take(color.rgb), max(line(inner - 0.09, 0.1), heat * heat * 0.7)), mine);
		tint = mix(tint, vec3(1.0, 0.95, 0.88), max(flash * mine, 0.6 * mine * line(inner - 0.09, 0.04)));
		a = max(a, flash * mine * 0.8);
		a *= 1.0 - smoothstep(reach - 1.0, reach, r);
	} else if (mode == 1) {
		float turn = atan(p.x, p.y);
		float off = abs(mod(turn - gap + PI, TAU) - PI);
		float open = 1.0 - smoothstep(half_gap - 0.03, half_gap, off);
		float band = line(r - radius, 0.5);
		float core = line(r - radius, 0.14);
		float knot = step(0.35, fract(turn * 14.0 / PI + r * 0.3));
		a = (band * (0.35 + 0.3 * knot) + core) * (1.0 - open);
		tint = mix(take(color.rgb), vec3(1.0, 0.93, 0.85), core);
		// 빠져나갈 틈은 푸른 화살로 알린다.
		float lane = open * step(r, radius + 2.2) * step(max(radius - 1.4, 0.0), r);
		float chevron = step(0.55, fract((r - off * radius * 0.7) * 0.8 - TIME * 1.6));
		float way_out = lane * (0.3 + 0.45 * chevron);
		tint = mix(tint, take(other.rgb), step(a, way_out));
		a = max(a, way_out);
		a *= smoothstep(0.0, 0.2, heat);
	} else if (mode == 2) {
		float d = r / reach;
		float turn = atan(p.x, p.y);
		float wob = 0.06 * sin(turn * 5.0 + gap) + 0.04 * sin(turn * 9.0 - gap * 2.0);
		float body = 1.0 - smoothstep(0.62, 0.7, d + wob);
		float ring = line(d + wob - 0.68, 0.12);
		tint = mix(vec3(0.03, 0.025, 0.035), take(color.rgb), ring);
		tint = mix(tint, take(other.rgb), (1.0 - heat) * 0.8);
		a = max(body * 0.82, ring) * mix(0.3, 1.0, heat);
	} else {
		float ring = line(r - reach * 0.82, 0.09) + 0.5 * line(r - reach * 0.82 * (1.0 - heat), 0.12);
		float fill = (1.0 - smoothstep(reach * 0.8, reach * 0.82, r)) * (0.16 + 0.08 * sin(TIME * 7.0));
		tint = mix(take(other.rgb), take(color.rgb), heat * heat * 0.5);
		a = max(ring, fill);
	}
	ALBEDO = give(tint * 1.45);
	ALPHA = clamp(a, 0.0, 0.9);
}

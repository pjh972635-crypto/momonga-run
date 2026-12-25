shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/tone.gdshaderinc"
#include "res://shaders/ground.gdshaderinc"
// 바닥 공격 예고. 평면 하나로 부채꼴 / 원 / 직선을 그린다.
uniform int shape = 0; // 0 부채꼴, 1 원, 2 직선, 3 소환진, 4 고리(arc가 안쪽 반지름의 비율)
uniform float progress = 0.0;
uniform float arc = 2.0;
uniform vec4 color : source_color = vec4(1.0, 0.2, 0.1, 1.0);
uniform float fade = 1.0;

void vertex() {
	VERTEX = drape(MODEL_MATRIX, VERTEX, 0.05);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = 0.0;
	// 같은 빛깔의 바닥에서도 읽히게, 테두리 안쪽은 희게 달구고 바깥은 먹으로 두른다.
	float hot = 0.0;
	float ink = 0.0;
	if (shape == 2) {
		float edge = smoothstep(0.55, 1.0, abs(p.x));
		float len = 1.0 - UV.y;
		a = (0.14 + 0.4 * edge + 0.35 * step(1.0 - UV.y, progress)) * (1.0 - smoothstep(0.7, 1.0, len)) * step(abs(p.x), 1.0);
		hot = edge * 0.5;
	} else if (shape == 4) {
		float band = step(r, 0.985) * step(arc, r);
		float rim = smoothstep(0.93, 0.98, r) + 1.0 - smoothstep(0.0, 0.035, r - arc);
		float front = mix(arc, 1.0, progress);
		ink = max(smoothstep(0.955, 0.965, r), 1.0 - smoothstep(0.0, 0.012, r - arc)) * band;
		hot = rim * 0.6;
		a = band * (0.14 + 0.6 * rim + 0.24 * step(r, front) + 0.35 * (1.0 - smoothstep(0.0, 0.06, abs(r - front))));
	} else {
		float ang = abs(atan(p.x, p.y));
		float inside = step(r, 0.985);
		float border = smoothstep(0.90, 0.97, r);
		if (shape == 0) {
			inside *= step(ang, arc * 0.5);
			border = max(border, (1.0 - smoothstep(0.0, 0.05, (arc * 0.5 - ang) * r)));
		}
		ink = shape == 3 ? 0.0 : smoothstep(0.955, 0.965, r) * inside;
		hot = shape == 3 ? 0.0 : border * 0.6;
		float fill = step(r, progress);
		float front = (1.0 - smoothstep(0.0, 0.10, abs(r - progress)));
		a = inside * (0.13 + 0.62 * border + 0.24 * fill + 0.35 * front);
		if (shape == 3) {
			float runes = step(0.5, fract(atan(p.x, p.y) * 6.0 / PI + TIME * 0.6)) * (1.0 - smoothstep(0.02, 0.08, abs(r - 0.78)));
			float ring = (1.0 - smoothstep(0.0, 0.03, abs(r - 0.92))) + (1.0 - smoothstep(0.0, 0.03, abs(r - 0.62)));
			a = inside * (ring * 0.8 + runes * 0.9 + 0.35 * (1.0 - smoothstep(0.0, 0.7, r)));
		}
	}
	ALBEDO = give(mix(mix(take(color.rgb), vec3(1.0), hot * 0.55) * 1.7, vec3(0.02, 0.015, 0.03), ink));
	ALPHA = max(clamp(a, 0.0, 1.0), ink * 0.8) * color.a * fade;
}

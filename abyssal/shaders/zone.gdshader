shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/tone.gdshaderinc"
#include "res://shaders/ground.gdshaderinc"
// 바닥의 환경 장치: 0 빙판, 1 흐르는 물, 2 균열 발판, 3 소용돌이, 4 온기, 5 차오른 물, 6 용암, 7 독안개, 8 고리 물결, 9 그늘
uniform int style = 0;
uniform vec3 color : source_color = vec3(0.5, 0.8, 1.0);
uniform vec2 flow = vec2(0.0, 1.0);
uniform float power = 1.0;
// 1이면 네모난 판도 둥글게 잘라 쓴다.
uniform float round = 0.0;
// 땅에서 띄우는 높이. 타일이 울퉁불퉁한 곳에서는 높인다.
uniform float over = 0.045;
varying vec3 world_pos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	// 차오른 물(5)은 땅을 따라 굽지 않고 평평하게 남는다.
	if (style != 5) {
		VERTEX = drape(MODEL_MATRIX, VERTEX, over);
	}
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	vec2 w = world_pos.xz;
	ALBEDO = give(take(color));
	ROUGHNESS = 0.1;
	SPECULAR = 0.7;
	if (style == 0) {
		float wobble = noise(w * 0.9) * 0.3;
		float inside = 1.0 - smoothstep(0.72, 0.86, r + wobble);
		float vein = 1.0 - smoothstep(0.0, 0.05, abs(noise(w * 1.6) - 0.5));
		float rim = smoothstep(0.55, 0.78, r + wobble) * inside;
		ALBEDO = give(mix(take(color) * 0.55, vec3(0.92, 0.98, 1.0), vein * 0.5 + rim * 0.6));
		EMISSION = give(take(color) * (0.05 + 0.16 * vein + 0.12 * rim));
		ALPHA = inside * 0.86;
	} else if (style == 1) {
		vec2 dir = normalize(flow);
		vec2 q = vec2(dot(w, vec2(dir.y, -dir.x)), dot(w, dir));
		float lines = noise(vec2(q.x * 2.4, q.y * 0.45 - TIME * 2.6));
		float foam = smoothstep(0.62, 0.8, lines);
		float lane = abs(fract(q.x * 0.5) * 2.0 - 1.0);
		float chevron = fract(q.y * 0.36 - TIME * 1.1 + lane * 0.36);
		float arrow = smoothstep(0.7, 0.8, chevron) * (1.0 - smoothstep(0.86, 0.96, chevron)) * (1.0 - smoothstep(0.7, 0.8, lane));
		vec2 e = smoothstep(vec2(1.0), vec2(0.86), abs(p));
		ALBEDO = give(mix(take(color) * 0.35, vec3(0.8, 1.0, 0.97), foam * 0.45));
		EMISSION = give(take(color) * (foam * 0.2 + arrow * 0.45) * power);
		ALPHA = e.x * e.y * (0.42 + foam * 0.3 + arrow * 0.2) * mix(0.5, 1.0, power);
	} else if (style == 2) {
		float a = atan(p.y, p.x);
		float swirl = 0.5 + 0.5 * sin(a * 3.0 + r * 9.0 - TIME * 3.5);
		float ring = smoothstep(0.74, 0.82, r) * (1.0 - smoothstep(0.88, 0.96, r));
		float body = 1.0 - smoothstep(0.7, 0.84, r);
		ALBEDO = give(vec3(0.02, 0.0, 0.05));
		EMISSION = give(take(color) * (ring * 2.4 + body * swirl * 0.8) * power);
		ALPHA = max(ring, body * 0.85);
	} else if (style == 3) {
		float a = atan(p.y, p.x);
		float arms = 0.5 + 0.5 * sin(a * 2.0 + log(max(r, 0.02)) * 7.0 + TIME * 5.0);
		float fade = 1.0 - smoothstep(0.55, 1.0, r);
		ALBEDO = give(mix(vec3(0.0), take(color) * 0.4, r));
		EMISSION = give(take(color) * arms * fade * (0.3 + 1.3 * power) * smoothstep(0.03, 0.3, r));
		ALPHA = fade * (0.25 + 0.6 * power) * max(arms, 1.0 - smoothstep(0.0, 0.35, r));
	} else if (style == 4) {
		float ring = smoothstep(0.9, 0.95, r) * (1.0 - smoothstep(0.96, 1.0, r));
		EMISSION = give(take(color) * (ring * 1.6 + 0.12));
		ALPHA = (ring * 0.8 + (1.0 - smoothstep(0.2, 1.0, r)) * 0.22) * power;
	} else if (style == 6) {
		float edge = noise(w * 1.3) * 0.22;
		float inside = 1.0 - smoothstep(0.76, 0.86, r + edge);
		float crust = noise(w * 1.5 + vec2(TIME * 0.12, 0.0)) * 0.6 + noise(w * 3.7 - vec2(0.0, TIME * 0.2)) * 0.4;
		float hot = smoothstep(0.4, 0.62, crust);
		float rim = smoothstep(0.55, 0.76, r + edge) * inside;
		ALBEDO = give(mix(vec3(0.09, 0.03, 0.02), take(color), hot));
		EMISSION = give(mix(take(color) * 0.12, mix(take(color), vec3(1.0, 0.8, 0.35), hot * 0.6) * 2.1, hot) + take(color) * rim * 1.1);
		ROUGHNESS = 0.8;
		ALPHA = inside * power;
	} else if (style == 7) {
		float drift = noise(w * 0.8 + vec2(TIME * 0.25, TIME * 0.1)) * 0.6 + noise(w * 2.1 - TIME * 0.22) * 0.4;
		float fade = 1.0 - smoothstep(0.6, 0.95, r + drift * 0.15);
		float ring = smoothstep(0.8, 0.86, r) * (1.0 - smoothstep(0.88, 0.95, r));
		ALBEDO = give(take(color) * 0.5);
		EMISSION = give(take(color) * (0.12 + smoothstep(0.45, 0.7, drift) * 0.4 + ring * 0.7));
		ALPHA = (fade * (0.3 + 0.4 * drift) + ring * 0.5) * power;
	} else if (style == 8) {
		// power는 고리의 반지름(판 크기에 대한 비율), flow.x는 두께.
		float d = abs(r - power) / max(flow.x, 0.001);
		float band = 1.0 - smoothstep(0.55, 1.0, d);
		float lick = noise(vec2(atan(p.y, p.x) * 9.0, TIME * 3.0));
		EMISSION = give(take(color) * band * (1.2 + lick * 1.4));
		ALBEDO = give(take(color));
		ALPHA = band * (0.65 + 0.35 * lick) * step(r, 1.0);
	} else if (style == 9) {
		float ring = smoothstep(0.88, 0.93, r) * (1.0 - smoothstep(0.95, 1.0, r));
		ALBEDO = give(take(color) * 0.1);
		EMISSION = give(take(color) * ring * 1.5);
		ALPHA = ((1.0 - smoothstep(0.75, 0.96, r)) * 0.55 + ring * 0.8) * power;
	} else {
		float waves = noise(w * 1.1 + vec2(TIME * 0.4, TIME * 0.25)) * 0.6 + noise(w * 2.6 - TIME * 0.5) * 0.4;
		float line = 1.0 - smoothstep(0.0, 0.06, abs(waves - 0.52));
		ALBEDO = give(mix(take(color) * 0.3, take(color), waves * 0.5));
		EMISSION = give(take(color) * line * 0.35);
		ALPHA = (0.45 + line * 0.25) * power * mix(1.0, 1.0 - smoothstep(0.76, 0.88, r + noise(w * 1.4) * 0.2), round);
	}
}

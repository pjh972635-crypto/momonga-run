shader_type spatial;
// 허공이 찢긴 자리. 가장자리는 타들어 가듯 빛나고 속으로는 다른 하늘이 비친다.
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/tone.gdshaderinc"
uniform vec3 tone : source_color = vec3(0.72, 0.5, 1.0);
// 0이면 닫혀 있고 1이면 다 벌어졌다.
uniform float open = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float smoke(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	// 세로축으로만 돌아 늘 나를 마주 본다.
	vec3 eye = INV_VIEW_MATRIX[3].xyz - MODEL_MATRIX[3].xyz;
	float turn = atan(eye.x, eye.z);
	float size = length(MODEL_MATRIX[0].xyz);
	mat4 way = mat4(vec4(cos(turn) * size, 0, -sin(turn) * size, 0), vec4(0, size, 0, 0), vec4(sin(turn) * size, 0, cos(turn) * size, 0), MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * way;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float jag = (smoke(vec2(p.y * 5.0, floor(TIME * 7.0) * 0.37)) - 0.5) * 0.24 + (smoke(vec2(p.y * 13.0 + 7.0, TIME * 1.2)) - 0.5) * 0.12;
	float wide = (1.0 - p.y * p.y) * 0.46 * open;
	float bend = 0.16 * sin(p.y * 4.2 + 0.6);
	float gap = abs(p.x - bend) - wide - jag * smoothstep(1.0, 0.6, abs(p.y)) * open;
	if (gap > 0.09 || abs(p.y) > 0.98) {
		discard;
	}
	// 속: 천천히 흐르는 별
	vec2 deep = p * vec2(3.0, 4.0) + vec2(TIME * 0.05, -TIME * 0.12);
	float cloud = smoke(deep * 1.4) * 0.6 + smoke(deep * 3.1) * 0.4;
	vec2 cell = floor(deep * 5.0);
	vec2 spot = fract(deep * 5.0) - 0.5;
	float star = step(0.86, hash(cell)) * smoothstep(0.24, 0.05, length(spot));
	vec3 inside = mix(vec3(0.02, 0.015, 0.05), take(tone) * 0.42, cloud * cloud) + vec3(0.9, 0.88, 1.0) * star;
	float rim = smoothstep(-0.2, 0.0, gap);
	ALBEDO = give(mix(inside, mix(take(tone), vec3(1.0), 0.55 * smoothstep(-0.06, 0.03, gap)) * 1.25, rim));
}

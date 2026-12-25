shader_type spatial;
#include "res://shaders/tone.gdshaderinc"
// 그리다 만 몸. 색은 종이와 먹 둘뿐이고, 그늘은 빗금으로 긋는다. 지우개가 지나간 자리는 하얗게 비고, 발끝은 아직 그려지지 않았다.
uniform sampler2D skin : source_color, filter_linear_mipmap;
uniform vec4 base : source_color = vec4(1.0);
uniform vec3 seal : source_color = vec3(0.86, 0.2, 0.14);
uniform bool painted = false;
// 이 높이 아래는 그리다 말았다.
uniform float bare = 0.5;
varying vec3 at;
varying vec3 way;
varying float base_y;

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1130, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float cloud(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	base_y = NODE_POSITION_WORLD.y;
}

void fragment() {
	// 몸을 따라다니는 결. 걸어도 빗금이 미끄러지지 않는다.
	vec3 p = at - vec3(NODE_POSITION_WORLD.x, 0.0, NODE_POSITION_WORLD.z);
	float up = at.y - base_y;
	float torn = cloud(p * 6.0);
	if (bare > 0.0 && up < bare && torn > up / bare * 1.1 + 0.12) {
		discard;
	}
	vec4 paint = painted ? COLOR * base : texture(skin, UV) * base;
	float tone = dot(painted ? paint.rgb : take(paint.rgb), vec3(0.3, 0.59, 0.11));
	float lit = clamp(tone * 0.45 + 0.4 * dot(way, normalize(vec3(0.6, 0.65, 0.35))) + 0.22, 0.0, 1.0);
	// 지우개가 비스듬히 훑고 지나간다.
	float rub = abs(fract((p.y + p.x * 0.45) * 0.28 - TIME * 0.07) - 0.5) * 2.0;
	float erased = smoothstep(0.86, 0.92, rub + (torn - 0.5) * 0.2);
	float line_a = smoothstep(0.2, 0.3, abs(fract((p.y * 1.0 + p.x * 0.8 + p.z * 0.3) * 6.5) - 0.5));
	float line_b = smoothstep(0.2, 0.3, abs(fract((p.y * 1.0 - p.x * 0.7 - p.z * 0.5) * 6.5) - 0.5));
	float ink = 0.0;
	ink = max(ink, line_a * (1.0 - smoothstep(0.6, 0.66, lit)) * 0.72);
	ink = max(ink, line_b * (1.0 - smoothstep(0.42, 0.48, lit)) * 0.85);
	ink = max(ink, (1.0 - smoothstep(0.2, 0.26, lit)) * 0.94);
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ink = mix(ink, 0.0, erased);
	ink = max(ink, smoothstep(0.62, 0.78, edge) * mix(0.95, 0.35, erased));
	vec3 paper = mix(vec3(0.8, 0.74, 0.62), vec3(0.95, 0.92, 0.85), erased) * (0.94 + 0.08 * torn);
	// 비례를 잡느라 그어 둔 보조선. 지워도 옅게 남는다.
	float guide = max(1.0 - smoothstep(0.012, 0.024, abs(fract(up * 1.25) - 0.5)), 1.0 - smoothstep(0.012, 0.024, abs(fract((p.x - p.z) * 0.95) - 0.5)));
	// 지우개 자국의 가장자리에는 낙관의 빛깔이 남는다.
	float stain = smoothstep(0.79, 0.86, rub + (torn - 0.5) * 0.2) * (1.0 - erased);
	vec3 color = mix(paper, vec3(0.045, 0.04, 0.045), ink);
	color = mix(color, mix(take(seal), vec3(0.3, 0.25, 0.25), 0.45), guide * 0.6);
	color = mix(color, take(seal), stain * 0.75);
	ALBEDO = give(color * 0.5);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = give(color * (0.13 + 0.12 * erased) + take(seal) * stain * 0.4);
}

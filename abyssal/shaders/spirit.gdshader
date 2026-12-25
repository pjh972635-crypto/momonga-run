shader_type spatial;
#include "res://shaders/tone.gdshaderinc"
// 혼령의 몸. 투명하게 비치지 않고 얼굴과 옷의 명암이 남아, 어두운 바닥에서도 형태가 읽힌다.
// 발치로 갈수록 연기처럼 흩어진다.
uniform sampler2D skin : source_color, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(0.45, 0.8, 1.0);
uniform float glow = 0.5;
// 이 높이 아래가 흩어진다. 손에 든 것은 0으로 둔다.
uniform float fade = 0.8;
// 그림이 없는 것(코드로 만든 무기)은 꼭짓점 색의 명암을 쓴다.
uniform bool painted = false;
// 1에 가까울수록 속은 어둡고 가장자리만 빛난다.
uniform float gloom = 0.0;
// 밝은 천과 얼굴의 빛. 몸 빛과 다른 색을 쓰면 같은 색 바닥에서도 떠오른다.
uniform vec3 accent : source_color = vec3(0.7, 0.9, 1.0);
varying vec3 at;
varying float base_y;

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1130, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float smoke(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	base_y = MODEL_MATRIX[3].y;
}

void fragment() {
	float up = fade > 0.0 ? clamp((at.y - base_y) / fade, 0.0, 1.0) : 1.0;
	float torn = smoke(at * 7.0 - vec3(0.0, TIME * 1.6, 0.0));
	if (up < 1.0 && torn > up * 1.25 + 0.05) {
		discard;
	}
	float light = dot(painted ? COLOR.rgb : take(texture(skin, UV).rgb), vec3(0.3, 0.59, 0.11));
	float shade = smoothstep(0.05, 0.75, light);
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	// 밝은 천일수록, 그리고 위를 보는 면일수록 accent가 돈다. 어깨와 머리가 바닥에서 떠오른다.
	float crown = smoothstep(0.35, 0.95, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y);
	float warm = clamp(smoothstep(0.12, 0.5, light) * 0.75 + crown * 0.8, 0.0, 1.0) * (1.0 - gloom);
	ALBEDO = give(mix(take(tint) * 0.13, mix(take(tint), take(accent), warm), max(shade, crown * 0.75)) * (1.0 - gloom * 0.85));
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
	EMISSION = give(mix(take(tint), take(accent), warm * 0.8) * glow * (0.12 + 0.5 * shade * shade * (1.0 - gloom * 0.7) + edge * (0.9 + gloom * 0.9) + (1.0 - up) * 0.5));
}

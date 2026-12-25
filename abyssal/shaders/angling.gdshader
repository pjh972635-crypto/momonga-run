shader_type canvas_item;
// 심연 낚시 창의 물: 아래로 갈수록 깊어지는 어둠, 느린 소용돌이, 떠오르는 빛.

uniform vec2 box = vec2(420.0, 560.0);
uniform vec4 tone : source_color = vec4(0.6, 0.6, 1.0, 1.0);
// 빛이 얼마나 떠올랐는가: 0은 바닥, 1은 수면
uniform float rise = 0.0;
uniform float power = 0.0;
// 찌의 자리(세로 비율)와 흔들림
uniform float surface = 0.2;
uniform float ripple = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = UV * box / box.x;
	float high = box.y / box.x;
	float line = surface * high + sin(p.x * 9.0 + TIME * 1.4) * 0.006 + sin(p.x * 23.0 - TIME * 2.1) * 0.003;
	float deep = clamp((p.y - line) / (high - line), 0.0, 1.0);
	vec3 air = mix(vec3(0.05, 0.045, 0.09), vec3(0.10, 0.085, 0.15), smoothstep(0.0, line, p.y));
	// 밤하늘의 별
	vec2 cell = floor(p * 34.0);
	float star = step(0.975, hash(cell)) * smoothstep(0.32, 0.0, length(fract(p * 34.0) - 0.5));
	air += star * vec3(0.8, 0.85, 1.0) * (0.45 + 0.4 * sin(TIME * 2.0 + hash(cell + 3.0) * 6.28));
	vec3 water = mix(vec3(0.105, 0.10, 0.23), vec3(0.012, 0.01, 0.03), pow(deep, 0.65));
	// 깊은 곳의 소용돌이
	vec2 eye = vec2(0.5, high * 0.86);
	vec2 d = (p - eye) * vec2(1.0, 1.7);
	float r = length(d);
	float swirl = noise(vec2(atan(d.y, d.x) * 1.9 + r * 9.0 - TIME * 0.5, r * 7.0 - TIME * 0.25));
	water += vec3(0.16, 0.14, 0.42) * swirl * smoothstep(0.62, 0.0, r) * 0.8;
	float drift = noise(p * vec2(5.0, 9.0) + vec2(TIME * 0.1, -TIME * 0.18));
	water += vec3(0.03, 0.035, 0.08) * smoothstep(0.5, 0.9, drift) * (1.0 - deep);
	// 무는 것의 빛
	vec2 at = vec2(0.5 + sin(TIME * 1.7) * 0.03 * (1.0 - rise), mix(high * 0.9, line + 0.07, rise));
	float g = length((p - at) * vec2(1.0, 1.15));
	water += tone.rgb * power * (0.018 / (g * g + 0.016) * 0.75 + smoothstep(0.075, 0.03, g) * 0.8);
	float ray = pow(max(0.0, 1.0 - abs(p.x - at.x) * 7.0), 2.0) * smoothstep(at.y, line, p.y) * step(p.y, at.y);
	water += tone.rgb * ray * power * 0.35;
	vec3 color = p.y < line ? air : water;
	color += vec3(0.42, 0.44, 0.75) * smoothstep(0.008, 0.0, abs(p.y - line)) * 0.8;
	// 찌에서 번지는 물결
	float ring = length((p - vec2(0.5, line)) * vec2(1.0, 4.2));
	color += vec3(0.6, 0.62, 0.95) * ripple * smoothstep(0.02, 0.0, abs(ring - fract(TIME * 0.7) * 0.4)) * (1.0 - fract(TIME * 0.7)) * step(line - 0.03, p.y);
	color *= 0.86 + 0.14 * smoothstep(0.0, 0.12, min(UV.x, 1.0 - UV.x));
	COLOR = vec4(color, 1.0);
}

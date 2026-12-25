shader_type spatial;
render_mode cull_disabled, shadows_disabled;
#include "res://shaders/tone.gdshaderinc"
// 구덩이에 담긴 것. 자리는 세계 좌표로 그리고, 벽에 가까울수록 어둡다.
// 0 무덤, 1 얼음물, 2 깊은 물, 3 공허, 4 용암, 5 늪, 6 별, 7 먹, 8 심연의 입
uniform int look = 0;
uniform vec2 half = vec2(2.0);
varying vec3 at;
varying vec2 local;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// x: 이웃한 두 점의 거리 차이(0이면 금), y: 그 조각의 번호
vec2 shard(vec2 p) {
	vec2 cell = floor(p);
	float first = 9.0;
	float second = 9.0;
	float id = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = cell + vec2(float(x), float(y));
			float d = distance(p, c + vec2(hash(c), hash(c + 17.3)));
			if (d < first) {
				second = first;
				first = d;
				id = hash(c + 41.0);
			} else if (d < second) {
				second = d;
			}
		}
	}
	return vec2(second - first, id);
}

float stars(vec2 p, float size) {
	vec2 c = floor(p);
	float roll = hash(c + 5.0);
	vec2 spot = vec2(hash(c + 1.7), hash(c + 9.1)) * 0.6 + 0.2;
	return smoothstep(size, 0.0, distance(fract(p), spot)) * step(0.6, roll) * (0.6 + 0.4 * sin(TIME * (0.7 + roll) + roll * 40.0));
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	local = VERTEX.xz;
}

void fragment() {
	vec2 gap = half - abs(local);
	float shore = min(gap.x, gap.y);
	vec3 eye = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	vec2 slant = eye.xz / max(eye.y, 0.2);
	vec2 p = at.xz;
	vec3 color = vec3(0.0);
	vec3 shine = vec3(0.0);
	float wall = smoothstep(0.0, 1.1, shore);
	ROUGHNESS = 0.9;
	if (look == 0) {
		// 흐르는 안개 아래로 바닥이 보이지 않는다.
		vec2 low = p - slant * 1.6;
		float mist = noise(low * 0.5 + vec2(TIME * 0.12, -TIME * 0.07)) * 0.6 + noise(low * 1.3 - vec2(TIME * 0.17, 0.0)) * 0.4;
		color = mix(vec3(0.008, 0.008, 0.012), vec3(0.13, 0.14, 0.16), smoothstep(0.42, 0.85, mist) * wall);
		shine = color * 0.35;
	} else if (look == 1) {
		// 떠다니는 얼음 조각 사이로 검은 물.
		vec2 q = p * 0.75 + vec2(noise(p * 0.4 + TIME * 0.05), noise(p * 0.4 + 9.0 - TIME * 0.04)) * 0.5;
		vec2 floe = shard(q);
		float solid = smoothstep(0.1, 0.16, floe.x) * step(0.42, floe.y);
		vec3 water = mix(vec3(0.015, 0.045, 0.08), vec3(0.05, 0.13, 0.19), noise(p * 1.2 + TIME * 0.2));
		color = mix(water, mix(vec3(0.42, 0.56, 0.66), vec3(0.62, 0.72, 0.79), floe.y), solid);
		ROUGHNESS = mix(0.15, 0.7, solid);
	} else if (look == 2) {
		vec2 bed = p - slant * 0.8;
		float net = 1.0 - smoothstep(0.0, 0.14, shard(bed * 0.7 + vec2(noise(bed + TIME * 0.3), noise(bed + 7.0 - TIME * 0.25)) * 1.2).x);
		color = mix(vec3(0.1, 0.3, 0.3), vec3(0.015, 0.075, 0.1), wall) + vec3(0.1, 0.26, 0.24) * net * 0.5;
		float foam = smoothstep(0.16, 0.03, abs(shore - 0.2 - 0.08 * sin(TIME * 1.2 + p.x + p.y)));
		color = mix(color, vec3(0.6, 0.74, 0.7), foam * 0.4);
		shine = vec3(0.03, 0.12, 0.11) * net;
		ROUGHNESS = 0.18;
	} else if (look == 3) {
		// 안으로 감겨 드는 소용돌이.
		vec2 c = local / max(half, vec2(0.01));
		float r = length(c);
		float turn = atan(c.y, c.x) + 2.6 * r - TIME * 0.35;
		float arm = noise(vec2(turn * 1.9, r * 3.0)) * 0.6 + noise(vec2(cos(turn), sin(turn)) * 3.0 + r * 2.0) * 0.4;
		color = mix(vec3(0.012, 0.006, 0.03), vec3(0.2, 0.09, 0.34), smoothstep(0.45, 0.9, arm) * smoothstep(0.1, 0.7, r));
		shine = color * 0.8 + vec3(0.6, 0.5, 0.95) * stars(p * 1.1 - slant * 2.0, 0.09) * 0.8;
	} else if (look == 4) {
		vec2 q = p * 0.6 + vec2(noise(p * 0.5 + TIME * 0.06), noise(p * 0.5 + 5.0 - TIME * 0.05)) * 0.8;
		vec2 crust = shard(q);
		float heat = 1.0 - smoothstep(0.03, 0.26, crust.x);
		float flow = 0.7 + 0.3 * noise(p * 1.7 - vec2(TIME * 0.4, TIME * 0.2));
		color = mix(vec3(0.1, 0.045, 0.03), vec3(0.85, 0.3, 0.07), heat);
		shine = mix(vec3(0.7, 0.16, 0.03), vec3(1.0, 0.62, 0.2), heat * heat) * heat * flow * 0.95;
	} else if (look == 5) {
		float slime = noise(p * 0.8 + vec2(TIME * 0.08, 0.0)) * 0.6 + noise(p * 2.1 - TIME * 0.1) * 0.4;
		color = mix(vec3(0.05, 0.09, 0.025), vec3(0.24, 0.36, 0.09), slime);
		// 부풀었다 터지는 거품
		vec2 c = floor(p * 1.3);
		float beat = fract(TIME * (0.25 + 0.3 * hash(c)) + hash(c + 3.0));
		float ring = distance(fract(p * 1.3), vec2(0.3) + 0.4 * vec2(hash(c + 1.0), hash(c + 2.0)));
		float bubble = smoothstep(0.05, 0.0, abs(ring - beat * 0.26)) * (1.0 - beat) * step(0.45, hash(c + 8.0));
		color += vec3(0.4, 0.55, 0.18) * bubble;
		shine = vec3(0.16, 0.26, 0.04) * (slime * 0.35 + bubble);
		ROUGHNESS = 0.25;
	} else if (look == 6) {
		vec2 low = p - slant * 2.4;
		float cloud = noise(low * 0.45 + TIME * 0.02);
		color = mix(vec3(0.02, 0.018, 0.035), vec3(0.2, 0.14, 0.09), smoothstep(0.4, 0.85, cloud));
		shine = color * 0.6 + vec3(1.0, 0.86, 0.6) * (stars(low * 1.4, 0.1) + stars((p - slant) * 0.8 + 3.0, 0.06));
	} else if (look == 8) {
		// 끝없이 내려가는 목구멍. 깊이마다 바위 테를 하나씩 놓고 눈길이 먼저 닿는 것을 그린다.
		vec2 low = local;
		float reach = min(half.x, half.y);
		float deep = 0.0;
		float found = -1.0;
		float rim = 0.0;
		for (int i = 0; i < 6; i++) {
			deep = float(i * i) * 0.55 + float(i) * 0.9;
			low = local - slant * deep;
			vec2 way = normalize(low + vec2(0.001));
			float ragged = noise(way * 2.6 + float(i) * 7.3) * 0.62 + noise(way * 7.0 + float(i) * 3.1) * 0.3;
			float hole = reach * (0.99 - float(i) * 0.075) - ragged * (1.1 + float(i) * 0.12);
			float gap = length(low) - hole;
			if (gap > 0.0) {
				found = float(i);
				rim = exp(-gap * 2.2);
				break;
			}
		}
		if (found >= 0.0) {
			float fade = found / 6.0;
			float grain = noise(low * 1.5 + found * 11.0) * 0.6 + noise(low * 4.3) * 0.4;
			color = mix(vec3(0.17, 0.15, 0.2), vec3(0.05, 0.045, 0.1), fade) * (0.45 + 0.75 * grain);
			shine = mix(vec3(0.05, 0.045, 0.12), vec3(0.2, 0.18, 0.52), fade) * rim * (0.35 + 0.75 * fade);
		} else {
			// 바닥이 보이지 않는 곳에서 도는 빛
			low = local - slant * 22.0;
			float r = length(low) / reach;
			float turn = atan(low.y, low.x) + 3.0 * r - TIME * 0.28;
			float arm = noise(vec2(cos(turn), sin(turn)) * 2.4 + r * 3.4) * 0.65 + noise(vec2(cos(turn * 2.0), sin(turn * 2.0)) * 2.0 - r * 5.0 + TIME * 0.1) * 0.35;
			float heart = exp(-r * r * 2.4);
			shine = mix(vec3(0.03, 0.025, 0.085), vec3(0.24, 0.24, 0.62), smoothstep(0.35, 0.8, arm)) * (0.25 + 0.85 * heart) + vec3(0.42, 0.44, 0.78) * heart * heart * 0.55;
			shine += vec3(0.7, 0.72, 1.0) * stars((local - slant * 9.0) * 0.9 + vec2(0.0, TIME * 0.12), 0.07) * 0.9;
		}
		wall = 1.0;
	} else {
		// 번들거리는 먹. 종이의 빛이 가장자리에 어린다.
		float swirl = noise(p * 0.5 + vec2(noise(p * 0.7 + TIME * 0.05), noise(p * 0.7 + 4.0)) * 1.8);
		color = mix(vec3(0.012, 0.012, 0.016), vec3(0.07, 0.068, 0.075), smoothstep(0.5, 0.56, swirl) * 0.8);
		float lip = smoothstep(0.1, 0.02, abs(shore - 0.16 - 0.1 * noise(p * 2.0)));
		color = mix(color, vec3(0.42, 0.4, 0.37), lip * 0.5);
		ROUGHNESS = 0.12;
	}
	float shade = mix(0.35, 1.0, wall);
	ALBEDO = give(color * shade);
	EMISSION = give(shine * shade);
	SPECULAR = 0.5;
}

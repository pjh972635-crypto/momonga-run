shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// 구덩이에 담긴 것. 자리는 세계 좌표로 그리고, 벽에 가까울수록 어둡다.
// 0 무덤, 1 얼음물, 2 깊은 물, 3 공허, 4 용암, 5 늪, 6 별, 7 먹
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
	} else {
		// 번들거리는 먹. 종이의 빛이 가장자리에 어린다.
		float swirl = noise(p * 0.5 + vec2(noise(p * 0.7 + TIME * 0.05), noise(p * 0.7 + 4.0)) * 1.8);
		color = mix(vec3(0.012, 0.012, 0.016), vec3(0.07, 0.068, 0.075), smoothstep(0.5, 0.56, swirl) * 0.8);
		float lip = smoothstep(0.1, 0.02, abs(shore - 0.16 - 0.1 * noise(p * 2.0)));
		color = mix(color, vec3(0.42, 0.4, 0.37), lip * 0.5);
		ROUGHNESS = 0.12;
	}
	float shade = mix(0.35, 1.0, wall);
	ALBEDO = color * shade;
	EMISSION = shine * shade;
	SPECULAR = 0.5;
}

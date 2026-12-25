shader_type spatial;
render_mode blend_mix, cull_disabled, shadows_disabled, depth_draw_never;
#include "res://shaders/tone.gdshaderinc"
// 명소의 물. ice가 1이면 얼어붙은 호수로, 얼음 아래 깊은 곳에 다른 하늘이 비친다. 0이면 맑은 샘이다.
uniform float ice = 0.0;
uniform float radius = 5.0;
uniform vec3 deep : source_color = vec3(0.06, 0.24, 0.27);
uniform vec3 pale : source_color = vec3(0.4, 0.68, 0.64);
// xz: 걷는 이의 자리, z: 물결의 세기
uniform vec3 walker = vec3(0.0, 0.0, 0.0);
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
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

// 칸마다 하나씩 있는 점 가운데 가장 가까운 둘의 거리 차이. 0이면 금이다.
float seam(vec2 p) {
	vec2 cell = floor(p);
	float first = 9.0;
	float second = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = cell + vec2(float(x), float(y));
			float d = distance(p, c + vec2(hash(c), hash(c + 17.3)));
			if (d < first) {
				second = first;
				first = d;
			} else if (d < second) {
				second = d;
			}
		}
	}
	return second - first;
}

float stars(vec2 p, float size) {
	vec2 c = floor(p);
	float roll = hash(c + 5.0);
	vec2 spot = vec2(hash(c + 1.7), hash(c + 9.1)) * 0.6 + 0.2;
	return smoothstep(size, 0.0, distance(fract(p), spot)) * step(0.62, roll) * (0.65 + 0.35 * sin(TIME * (0.7 + roll) + roll * 40.0));
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	local = VERTEX.xz;
}

void fragment() {
	float shore = radius - length(local) + (noise(at.xz * 0.7) - 0.5) * radius * 0.34;
	if (shore < 0.0) {
		discard;
	}
	vec3 look = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	vec2 slant = look.xz / max(look.y, 0.2);
	vec3 color;
	vec3 shine = vec3(0.0);
	if (ice > 0.5) {
		// 얼음 아래 두 깊이의 별과 성운. 걸으면 서로 다르게 미끄러진다.
		vec2 low = at.xz - slant * 3.4 + vec2(TIME * 0.02, 0.0);
		vec2 mid = at.xz - slant * 1.6;
		float cloud = noise(low * 0.34) * 0.65 + noise(low * 0.9 + 4.0) * 0.35;
		color = mix(vec3(0.012, 0.022, 0.06), vec3(0.07, 0.1, 0.24), smoothstep(0.35, 0.75, cloud));
		color = mix(color, vec3(0.2, 0.13, 0.28), smoothstep(0.62, 0.85, noise(low * 0.27 + 11.0)) * 0.7);
		float star = stars(low * 1.5, 0.1) + stars(mid * 0.8 + 3.0, 0.055) * 1.3;
		shine = vec3(0.75, 0.86, 1.0) * star + color * 0.55;
		// 얼음에 간 금과 흐린 켜
		float wide = 1.0 - smoothstep(0.0, 0.035, seam(at.xz * 0.36));
		float thin = 1.0 - smoothstep(0.0, 0.03, seam(at.xz * 0.95 + 5.0));
		float haze = smoothstep(0.45, 0.8, noise(at.xz * 0.55 + 20.0));
		float frost = max(max(wide * 0.6, thin * 0.24), haze * 0.3);
		frost = max(frost, smoothstep(1.7, 0.1, shore + (noise(at.xz * 2.6) - 0.5) * 0.8));
		color = mix(color, vec3(0.6, 0.72, 0.84), frost);
		shine *= 1.0 - frost;
		ROUGHNESS = mix(0.12, 0.8, frost);
		ALPHA = smoothstep(0.0, 0.35, shore);
	} else {
		float depth = smoothstep(0.0, 2.4, shore);
		color = mix(take(pale), take(deep), depth);
		// 바닥에 어른거리는 빛그물
		vec2 bed = at.xz - slant * 0.35 * depth;
		float net = 1.0 - smoothstep(0.0, 0.16, seam(bed * 0.8 + vec2(noise(bed * 1.3 + TIME * 0.3), noise(bed * 1.3 + 7.0 - TIME * 0.26)) * 1.3));
		color = mix(color, take(pale) * 1.25, net * 0.26 * (1.0 - depth * 0.45));
		float foam = smoothstep(0.2, 0.05, abs(shore - 0.24 - 0.09 * sin(TIME * 1.1 + at.x)));
		color = mix(color, vec3(0.78, 0.88, 0.85), foam * 0.45);
		shine = color * 0.2;
		ROUGHNESS = 0.18;
		ALPHA = smoothstep(0.0, 0.22, shore) * mix(0.72, 0.94, depth);
	}
	// 걷는 이의 둘레로 번지는 물결. 얼음 위에서는 옅은 빛으로 바뀐다.
	float gap = distance(at.xz, walker.xy);
	float ring = smoothstep(0.82, 1.0, sin(gap * 7.0 - TIME * 7.0)) * smoothstep(2.1, 0.3, gap) * walker.z;
	color = mix(color, vec3(0.86, 0.95, 0.97), ring * (0.55 - 0.35 * ice));
	shine += vec3(0.35, 0.5, 0.75) * ring * ice * 0.5;
	ALBEDO = give(color);
	EMISSION = give(shine);
	SPECULAR = 0.6;
}

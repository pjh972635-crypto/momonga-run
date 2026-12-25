shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/tone.gdshaderinc"
#include "res://shaders/ground.gdshaderinc"
// 보스 시련의 바닥. 0: 안전한 원만 남긴 위험 지대, 1: 해와 달로 갈린 두 땅, 2: 모여드는 문양, 3: 차오르는 먹과 여백
uniform int mode = 0;
uniform float progress = 0.0;
uniform float fade = 1.0;
uniform float reach = 13.0; // 판의 반지름(m)
uniform vec4 color : source_color = vec4(1.0, 0.2, 0.1, 1.0);
uniform vec4 other : source_color = vec4(0.3, 0.5, 1.0, 1.0);
uniform vec3 safe = vec3(0.0, 0.0, 2.3);   // x, z, 반지름
uniform vec3 later = vec3(0.0, 0.0, 0.0);  // 다음 안전한 원
uniform float angle = 0.0;
uniform float doomed = 0.0; // 두 땅 중 무너질 쪽. -1 달, 1 해, 0 아직
varying vec2 at;

void vertex() {
	VERTEX = drape(MODEL_MATRIX, VERTEX, 0.07);
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float line(float d, float w) { return 1.0 - smoothstep(0.0, w, abs(d)); }

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * reach;
	float r = length(p);
	float edge = 1.0 - smoothstep(reach - 0.6, reach - 0.1, r);
	vec3 tint = take(color.rgb);
	float a = 0.0;
	if (mode == 0) {
		float d = distance(at, safe.xy) - safe.z;
		float out_side = smoothstep(-0.05, 0.05, d);
		// 위험이 바깥에서 원 쪽으로 조여든다.
		float front = mix(reach * 1.6, 0.0, progress);
		float hatch = smoothstep(0.42, 0.5, abs(fract((p.x + p.y) * 0.45 - TIME * 0.25) - 0.5));
		a = out_side * (0.12 + 0.14 * hatch + 0.3 * step(front, d) + 0.6 * line(d - front, 0.35));
		float ring = line(d + 0.08, 0.12) + 0.35 * line(d + 0.45, 0.07);
		float glow = (1.0 - out_side) * (0.12 + 0.1 * sin(TIME * 7.0));
		tint = mix(tint, take(other.rgb), 1.0 - out_side);
		a = max(a, (ring + glow) * (1.0 - out_side));
		if (later.z > 0.0) {
			float n = distance(at, later.xy) - later.z;
			float dash = step(0.5, fract(atan(at.x - later.x, at.y - later.y) * 12.0 / PI));
			float mark = line(n, 0.09) * dash * 0.8;
			tint = mix(tint, take(other.rgb), mark);
			a = max(a, mark);
		}
	} else if (mode == 1) {
		vec2 axis = vec2(cos(angle), sin(angle));
		float side = dot(p, axis);
		float sun = step(0.0, side);
		vec2 c = p - axis * reach * 0.42 * (sun * 2.0 - 1.0);
		float far = length(c);
		float turn = atan(c.x, c.y);
		// 색만이 아니라 무늬로도 구별된다: 햇살과 초승달
		float rays = step(0.55, fract(turn * 8.0 / PI + TIME * 0.1)) * step(2.0, far) * (1.0 - smoothstep(3.2, 3.4, far));
		float disc = line(far - 1.6, 0.14);
		float moon = step(far, 2.4) * step(2.1, distance(c, vec2(0.9, -0.5)));
		float sign_mark = mix(moon, max(rays, disc), sun);
		tint = mix(take(other.rgb), take(color.rgb), sun);
		a = 0.07 + 0.42 * sign_mark + 0.7 * line(side, 0.12);
		if (abs(doomed) > 0.5) {
			float hit = step(0.5, abs(sun * 2.0 - 1.0 + doomed) * 0.5);
			float cracks = line(fract(sin(floor(p.x * 1.3) * 12.9 + floor(p.y * 1.3) * 78.2) * 43758.5) - progress, 0.25);
			tint = mix(tint, vec3(1.0, 0.12, 0.06), hit * (0.7 + 0.3 * progress));
			a += hit * (0.12 + 0.35 * progress * cracks + 0.2 * progress);
		}
	} else if (mode == 3) {
		// 먹이 바깥에서 차올라 빈 원 하나만 남는다.
		float d = distance(at, safe.xy) - safe.z;
		float wob = 0.16 * sin(atan(at.x - safe.x, at.y - safe.y) * 7.0 + TIME * 1.7) + 0.1 * sin(atan(at.x - safe.x, at.y - safe.y) * 13.0 - TIME * 2.3);
		float flood = smoothstep(-0.02, 0.1, d + wob * 0.5) * step(mix(reach * 1.5, 0.0, progress), d + wob);
		float swirl = 0.5 + 0.5 * sin(at.x * 0.9 + sin(at.y * 1.1 + TIME * 0.5) * 1.6 + TIME * 0.4);
		tint = mix(take(color.rgb), vec3(0.2, 0.2, 0.23), swirl * 0.35);
		float ring = line(d + wob * 0.5, 0.11);
		tint = mix(tint, vec3(1.0, 0.16, 0.08), ring * 0.85);
		a = max(flood * 0.76, ring);
		float glow = (1.0 - smoothstep(-0.3, 0.0, d)) * 0.3;
		tint = mix(tint, take(other.rgb), step(a, glow));
		a = max(a, glow);
	} else {
		float turn = atan(p.x, p.y);
		float pull = fract(r * 0.35 + TIME * 0.7);
		float spokes = line(fract(turn * 6.0 / PI + r * 0.12) - 0.5, 0.05 + 0.1 * pull);
		a = spokes * 0.35 * smoothstep(1.0, 3.0, r) + 0.6 * line(r - reach * (1.0 - progress), 0.18) + 0.5 * line(r - reach * 0.97, 0.12);
		float runes = step(0.5, fract(turn * 9.0 / PI - TIME * 0.12)) * line(r - reach * 0.8, 0.22);
		a += runes * 0.55;
	}
	ALBEDO = give(tint * 1.5);
	ALPHA = clamp(a, 0.0, 0.85) * edge * fade;
}

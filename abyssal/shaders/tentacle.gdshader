shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/tone.gdshaderinc"
// 곧은 관을 앞(+Z)으로 구부린다. UV.x는 둘레, UV.y는 뿌리에서 끝까지.
uniform vec3 skin : source_color = vec3(0.05, 0.2, 0.26);
uniform vec3 glow : source_color = vec3(0.25, 0.95, 0.85);
uniform float grow = 1.0;
// 음수면 뒤로 젖히고 양수면 앞으로 내리친다.
uniform float curl = 0.4;
uniform float seed = 0.0;
uniform float reach = 2.6;

void vertex() {
	float t = UV.y;
	float ang = 0.0;
	vec2 p = vec2(0.0);
	float side = 0.0;
	for (int i = 0; i < 9; i++) {
		float s = (float(i) + 0.5) / 9.0 * t;
		ang = curl * s * (1.0 + s) + sin(TIME * 2.6 + seed - s * 5.0) * 0.34 * s;
		p += vec2(sin(ang), cos(ang)) * t * reach / 9.0;
		side += sin(TIME * 1.9 + seed * 2.0 - s * 4.0) * 0.4 * s * t * reach / 9.0;
	}
	float a = UV.x * TAU;
	float r = mix(0.27, 0.035, pow(t, 0.8)) * smoothstep(0.0, 0.25, grow);
	float c = cos(a);
	float n = sin(a);
	p *= grow;
	VERTEX = vec3(c * r + side * grow, p.y - sin(ang) * n * r - 0.1, p.x + cos(ang) * n * r);
	NORMAL = normalize(vec3(c, -sin(ang) * n, cos(ang) * n));
}

void fragment() {
	// 안쪽 면의 빨판이 빛난다.
	float inner = smoothstep(0.1, 0.35, sin(UV.x * TAU));
	vec2 cell = vec2((UV.x - 0.25) * 9.0, fract(UV.y * 13.0) - 0.5);
	float ring = smoothstep(0.42, 0.3, length(cell)) * inner;
	float band = 0.5 + 0.5 * sin(UV.y * 34.0);
	ALBEDO = give(mix(take(skin), take(skin) * 1.9, band * 0.35 + UV.y * 0.5));
	ROUGHNESS = 0.32;
	EMISSION = give(take(glow) * (ring * 1.3 + pow(UV.y, 5.0) * 0.7));
	RIM = 0.6;
	RIM_TINT = 0.4;
}

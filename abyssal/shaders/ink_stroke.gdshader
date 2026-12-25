shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/tone.gdshaderinc"
#include "res://shaders/ground.gdshaderinc"
// 붓으로 그은 획. 끝이 갈라지고 가장자리에 붉은 기운이 돈다. UV.y=1이 시작.
uniform float draw = 1.0;   // 어디까지 그었나
uniform float fade = 1.0;
uniform float heat = 0.0;   // 터지기 직전의 붉은빛
uniform float flash = 0.0;  // 베이는 순간
uniform vec3 rim_color = vec3(1.25, 0.16, 0.08); // 적의 획은 붉고 아군의 획은 희다
uniform float seed = 0.0;
uniform float aspect = 6.0;

float hash(float n) { return fract(sin(n * 91.7 + seed * 13.1) * 43758.5); }
float ridge(float x) { float i = floor(x); return mix(hash(i), hash(i + 1.0), smoothstep(0.0, 1.0, fract(x))); }

void vertex() {
	VERTEX = drape(MODEL_MATRIX, VERTEX, 0.075);
}

void fragment() {
	float x = UV.x * 2.0 - 1.0;
	float along = 1.0 - UV.y;
	float hair = ridge(x * 13.0) * 0.6 + ridge(x * 31.0 + 5.0) * 0.4;
	float wob = (ridge(along * aspect * 2.2) - 0.5) * 0.12;
	float side = abs(x + wob);
	float body = 1.0 - smoothstep(0.86, 0.95, side);
	// 끝으로 갈수록 붓털이 갈라진다.
	float dry = smoothstep(0.55, 1.0, along) * 0.75;
	body *= step(dry, hair + 0.12);
	body *= step(along, draw * (0.94 + 0.06 * hair)) * smoothstep(0.0, 0.012, along);
	float rim = smoothstep(0.7, 0.9, side) * (1.0 - smoothstep(0.93, 0.99, side)) * step(along, draw);
	vec3 ink = vec3(0.012, 0.012, 0.018);
	vec3 red = rim_color;
	vec3 c = mix(ink, red, max(rim * (0.45 + 0.55 * heat), heat * 0.55 * (1.0 - side)));
	c = mix(c, vec3(1.7, 1.6, 1.4), flash * (1.0 - smoothstep(0.0, 0.35, side)));
	ALBEDO = give(c);
	ALPHA = clamp(max(body * 0.58, rim * 0.95), 0.0, 1.0) * fade;
}

shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/tone.gdshaderinc"
#include "res://shaders/ground.gdshaderinc"
// 기술을 쓸 때 발밑에 번지는 직업 문양. sides가 별의 꼭짓점 수다.
uniform vec3 color : source_color = vec3(1.0);
uniform float sides = 6.0;
uniform float grow = 0.0;
uniform float fade = 1.0;
uniform float spin = 1.0;

float line(float d, float w) { return 1.0 - smoothstep(0.0, w, abs(d)); }

float poly(vec2 p, float n, float turn) {
	float a = atan(p.x, p.y) + turn;
	float s = TAU / n;
	return cos(floor(0.5 + a / s) * s - a) * length(p);
}

void vertex() {
	VERTEX = drape(MODEL_MATRIX, VERTEX, 0.06);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float size = mix(0.35, 0.92, 1.0 - pow(max(1.0 - grow, 0.0), 3.0));
	p /= size;
	float r = length(p);
	float turn = grow * spin * 1.4;
	float g = line(r - 0.98, 0.035) + line(r - 0.86, 0.018) * 0.7;
	g += line(poly(p, sides, turn) - 0.62 * cos(PI / sides) - 0.12, 0.028);
	g += line(poly(p, sides, turn + PI / sides) - 0.62 * cos(PI / sides) - 0.12, 0.028) * 0.8;
	float a = atan(p.x, p.y) - turn * 0.6;
	float ticks = step(0.55, sin(a * sides * 4.0) * 0.5 + 0.5);
	g += ticks * step(0.88, r) * step(r, 0.95) * 0.7;
	g += (1.0 - smoothstep(0.0, 1.0, r)) * 0.22;
	g *= 1.0 - smoothstep(1.0, 1.04, r);
	ALBEDO = give(take(color) * g * 1.25);
	ALPHA = clamp(g, 0.0, 1.0) * fade;
}

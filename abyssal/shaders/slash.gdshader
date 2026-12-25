shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/tone.gdshaderinc"
// 무기 궤적. +Z(평면의 UV.y = 1)가 정면.
uniform float sweep = 0.0;  // 0..1 궤적 진행
uniform float arc = 2.2;
uniform float inner = 0.45;
uniform float flip = 1.0;
uniform float fade = 1.0;
uniform vec4 color : source_color = vec4(0.8, 0.9, 1.0, 1.0);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float ang = atan(p.x, p.y) * flip;
	float pos = (arc * 0.5 - ang) / arc; // 시작 0 -> 끝 1
	float behind = sweep * 1.15 - pos;
	float trail = step(0.0, behind) * (1.0 - smoothstep(0.0, 0.85, behind)) * step(0.0, pos) * step(pos, 1.0);
	float mid = mix(inner, 1.0, 0.72);
	float body = smoothstep(inner, mid, r) * (1.0 - smoothstep(0.94, 1.0, r));
	float taper = smoothstep(0.0, 0.2, pos) * (1.0 - smoothstep(0.85, 1.0, pos));
	float core = smoothstep(0.80, 0.93, r) * (1.0 - smoothstep(0.95, 1.0, r));
	ALBEDO = give(take(color.rgb) * (0.7 + 2.2 * core));
	ALPHA = trail * body * mix(0.4, 1.0, taper) * fade * color.a;
}

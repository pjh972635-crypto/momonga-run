shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/tone.gdshaderinc"
uniform vec4 color : source_color = vec4(0.35, 0.55, 1.0, 1.0);
uniform float power = 1.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float swirl = 0.5 + 0.5 * sin(a * 3.0 + 9.0 * r - TIME * 2.2);
	float swirl2 = 0.5 + 0.5 * sin(a * 5.0 - 13.0 * r + TIME * 1.6);
	float ring = (1.0 - smoothstep(0.0, 0.12, abs(r - 0.85)));
	ALBEDO = give(take(color.rgb) * (0.6 + 1.8 * ring + swirl * swirl2));
	ALPHA = (1.0 - smoothstep(0.82, 1.0, r)) * (0.25 + 0.5 * swirl * swirl2 + ring) * power;
}

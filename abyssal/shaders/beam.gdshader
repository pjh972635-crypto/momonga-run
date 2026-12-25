shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/tone.gdshaderinc"
// 하늘에서 떨어지는 빛기둥. 원통의 옆면에 그린다.
uniform vec3 color : source_color = vec3(1.0);
uniform float fade = 1.0;

void fragment() {
	float edge = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.6);
	float rise = 1.0 - UV.y;
	float streak = 0.75 + 0.25 * sin(UV.x * 40.0 + TIME * 9.0) * sin(UV.x * 17.0 - TIME * 5.0);
	float g = edge * streak * (1.0 - smoothstep(0.35, 1.0, rise)) * fade;
	ALBEDO = give(mix(take(color), vec3(1.0), 0.45 * edge * fade) * 1.4);
	ALPHA = clamp(g, 0.0, 1.0);
}

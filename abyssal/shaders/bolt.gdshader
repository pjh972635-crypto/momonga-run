shader_type spatial;
// 번개 줄기. 빛을 더하기만 한다.
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/tone.gdshaderinc"

uniform vec4 color = vec4(1.5, 2.1, 2.5, 1.0);

void fragment() {
	ALBEDO = give(color.rgb);
	ALPHA = color.a;
}

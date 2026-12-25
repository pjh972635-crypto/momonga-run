shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/tone.gdshaderinc"
#include "res://shaders/ground.gdshaderinc"
// 발밑의 옅은 그늘. 빛나는 바닥에서도 몸이 땅과 갈라져 보이고, 그림자를 끈 기기에서도 떠 보이지 않는다.
uniform float density = 0.5;

void vertex() {
	VERTEX = drape(MODEL_MATRIX, VERTEX, 0.03);
}

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	ALBEDO = give(vec3(0.012, 0.01, 0.022));
	ALPHA = density * (1.0 - smoothstep(0.25, 1.0, r));
}

shader_type spatial;
#include "res://shaders/tone.gdshaderinc"
// 얼음이나 돌이 깨진 조각. 스스로 조금 빛난다.

uniform vec3 color : source_color = vec3(1.0);

void fragment() {
	ALBEDO = give(take(color));
	EMISSION = give(take(color) * 0.35);
	ROUGHNESS = 0.8;
}

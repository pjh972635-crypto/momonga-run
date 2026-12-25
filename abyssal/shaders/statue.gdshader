shader_type spatial;
#include "res://shaders/tone.gdshaderinc"
// 돌로 깎은 사람. 살과 옷의 빛깔은 버리고 명암만 남기며, 위를 보는 면에는 이끼가 앉는다.
uniform sampler2D skin : source_color, filter_linear_mipmap;
uniform vec3 tone : source_color = vec3(0.56, 0.57, 0.58);
uniform bool painted = false;
varying vec3 at;
varying vec3 way;

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1130, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float light = dot(painted ? COLOR.rgb : take(texture(skin, UV).rgb), vec3(0.3, 0.59, 0.11));
	float grain = hash(floor(at * 26.0));
	vec3 stone = take(tone) * (0.55 + 0.6 * smoothstep(0.02, 0.8, light)) * (0.92 + 0.14 * grain);
	float moss = smoothstep(0.55, 0.95, way.y + (hash(floor(at * 9.0)) - 0.5) * 0.7);
	ALBEDO = give(mix(stone, vec3(0.33, 0.38, 0.25), moss * 0.55));
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}

shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// 바다. 물결 줄기와 뭍 가까이의 흰 띠를 그린다.
#include "res://shaders/ground.gdshaderinc"
uniform vec3 deep : source_color = vec3(0.05, 0.14, 0.18);
uniform vec3 shallow : source_color = vec3(0.16, 0.34, 0.36);
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float floor_y = ground_at(world_pos.xz);
	float depth = clamp((world_pos.y - floor_y) / 3.2, 0.0, 1.0);
	float a = texture(grain, world_pos.xz * 0.05 + vec2(TIME * 0.008, TIME * 0.005)).r;
	float b = texture(grain, world_pos.xz * 0.07 - vec2(TIME * 0.006, TIME * 0.009)).r;
	float ripple = smoothstep(0.03, 0.0, abs(a - b)) * 0.5;
	float shore = smoothstep(0.2, 0.05, depth + (a - 0.5) * 0.16 + sin(TIME * 0.9 + a * 6.0) * 0.02);
	vec3 color = mix(shallow, deep, smoothstep(0.05, 0.8, depth));
	color = mix(color, vec3(0.62, 0.74, 0.74), max(ripple * 0.35, shore * 0.7));
	ALBEDO = color;
	ROUGHNESS = 0.25;
	SPECULAR = 0.6;
	EMISSION = color * 0.12;
}

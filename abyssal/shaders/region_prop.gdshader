shader_type spatial;
render_mode cull_disabled;
// 코드로 만든 지역 소품. 꼭짓점 색을 쓰고, 알파는 빛나는 정도다.
#include "res://shaders/cutaway.gdshaderinc"
#include "res://shaders/tone.gdshaderinc"
// 플레이어의 소환물과 무기는 시야를 가려도 지우지 않는다.
uniform bool whole = false;
uniform float roughness = 0.4;
uniform float sway = 0.0;
// 무기 외형이 입히는 색과 빛.
uniform vec3 enchant = vec3(1.0);
uniform float enchant_glow = 0.0;
// 밤이 되면 창과 등불이 더 밝게 탄다.
uniform float lantern = 1.0;
varying vec3 world_pos;
varying vec4 paint;
varying float front_wall;
varying float base_y;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	paint = COLOR;
	// 해초처럼 UV2.x가 있는 꼭짓점만 흔들린다.
	float bend = UV2.x;
	VERTEX.x += sin(TIME * 1.3 + origin.x * 1.7 + VERTEX.y * 1.4) * bend;
	VERTEX.z += cos(TIME * 1.1 + origin.z * 1.3 + VERTEX.y * 1.2) * bend;
	// UV2.y가 있는 꼭짓점은 위아래로 떠다닌다.
	VERTEX.y += sin(TIME * 0.8 + origin.x + origin.z * 0.7) * UV2.y;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	front_wall = INSTANCE_CUSTOM.x;
	base_y = base_height(INSTANCE_CUSTOM, MODEL_MATRIX);
}

void fragment() {
	bool main_camera = distance(INV_VIEW_MATRIX[3].xyz, cutout_camera) < 0.5;
	if (!whole && main_camera && is_cut(world_pos, base_y, front_wall, FRAGCOORD.xy)) {
		discard;
	}
	// 계단 현상 제거(MSAA)가 가장자리 색을 0 아래로 밀면 pow가 깨져 화면에 흰 점이 번진다.
	vec3 color = pow(max(paint.rgb, vec3(0.0)), vec3(2.2));
	// 쨍한 원색은 선의 분위기를 덮으므로 살짝 누른다.
	color = mix(vec3(dot(color, vec3(0.3, 0.59, 0.11))), color, 0.82);
	color *= enchant;
	float rim = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.0);
	ALBEDO = give(color);
	ROUGHNESS = roughness;
	SPECULAR = 0.55;
	EMISSION = give(color * paint.a * (0.55 + 0.9 * rim) * lantern + enchant * enchant_glow * (0.12 + 0.6 * rim));
}

// 던전 조각이 공유하는 시야 확보 규칙.
// 카메라와 플레이어 사이의 벽을 잘라내고, 카메라 쪽 벽(INSTANCE_CUSTOM.x = 1)은 허리 높이에서 자른다.
global uniform vec3 cutout_player;
global uniform vec3 cutout_camera;
uniform float cut_height = 0.7;
uniform float cutout_radius = 1.9;
// 가려진 적도 드러낸다. xyz = 몸 중심, w = 반경 (0이면 사용 안 함)
uniform vec4 reveal[8];

// 이 조각이 선 바닥의 높이. 던전 묶음은 INSTANCE_CUSTOM.y로 알려 주고(z = 1), 낱개는 발밑의 땅을 읽는다.
#include "res://shaders/ground.gdshaderinc"
float base_height(vec4 custom, mat4 model) {
	return custom.z > 0.5 ? custom.y : ground_at(model[3].xz);
}

// 카메라와 대상 사이의 원통 안쪽이면 1에 가깝다.
float cut_amount(vec3 pos, vec3 origin, float radius) {
	vec3 axis = cutout_camera - origin;
	float t = dot(pos - origin, axis) / dot(axis, axis);
	if (t <= 0.025) {
		return 0.0;
	}
	return 1.0 - smoothstep(radius * 0.6, radius, distance(pos, origin + axis * t));
}

bool is_cut(vec3 pos, float base, float front, vec2 pixel) {
	if (pos.y - base <= 0.3) {
		return false;
	}
	if (front > 0.5 && pos.y - base > cut_height) {
		return true;
	}
	float cut = cut_amount(pos, cutout_player + vec3(0.0, 0.9, 0.0), cutout_radius);
	for (int i = 0; i < 8; i++) {
		if (reveal[i].w > 0.0) {
			// 적은 완전히 뚫지 않고 기둥의 존재가 느껴질 만큼 남긴다.
			cut = max(cut, 0.8 * cut_amount(pos, reveal[i].xyz, reveal[i].w));
		}
	}
	float noise = fract(52.9829189 * fract(dot(pixel, vec2(0.06711056, 0.00583715))));
	return 1.0 - cut < noise;
}

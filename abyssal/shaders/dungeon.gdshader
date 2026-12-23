shader_type spatial;
render_mode cull_disabled;
// 던전 공용 재질. 카메라와 플레이어 사이의 벽을 잘라내고,
// 카메라 쪽 벽(INSTANCE_CUSTOM.x = 1)은 허리 높이에서 단면으로 자른다.
// 잘라내기는 메인 카메라에만 적용되므로 그림자는 온전히 남는다.
global uniform vec3 cutout_player;
global uniform vec3 cutout_camera;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float cut_height = 0.7;
uniform float cutout_radius = 1.9;
// 가려진 적도 드러낸다. xyz = 몸 중심, w = 반경 (0이면 사용 안 함)
uniform vec4 reveal[8];
varying vec3 world_pos;
varying float front_wall;

// 카메라와 대상 사이의 원통 안쪽이면 1에 가깝다.
float cut_amount(vec3 pos, vec3 origin, float radius) {
	vec3 axis = cutout_camera - origin;
	float t = dot(pos - origin, axis) / dot(axis, axis);
	if (t <= 0.025) {
		return 0.0;
	}
	return 1.0 - smoothstep(radius * 0.6, radius, distance(pos, origin + axis * t));
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	front_wall = INSTANCE_CUSTOM.x;
}

void fragment() {
	bool main_camera = distance(INV_VIEW_MATRIX[3].xyz, cutout_camera) < 0.5;
	if (main_camera && world_pos.y > 0.3) {
		if (front_wall > 0.5 && world_pos.y > cut_height) {
			discard;
		}
		float cut = cut_amount(world_pos, cutout_player + vec3(0.0, 0.9, 0.0), cutout_radius);
		for (int i = 0; i < 8; i++) {
			if (reveal[i].w > 0.0) {
				// 적은 완전히 뚫지 않고 기둥의 존재가 느껴질 만큼 남긴다.
				cut = max(cut, 0.8 * cut_amount(world_pos, reveal[i].xyz, reveal[i].w));
			}
		}
		float noise = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		if (1.0 - cut < noise) {
			discard;
		}
	}
	if (FRONT_FACING) {
		ALBEDO = texture(albedo_tex, UV).rgb * tint;
		ROUGHNESS = 0.86;
		SPECULAR = 0.35;
	} else {
		// 벽 단면
		ALBEDO = vec3(0.012, 0.013, 0.02);
		ROUGHNESS = 1.0;
		SPECULAR = 0.0;
	}
}

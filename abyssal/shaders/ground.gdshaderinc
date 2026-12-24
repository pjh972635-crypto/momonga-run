// 지형의 높이. 바닥에 그리는 것은 모델의 y를 버리고 땅에 붙는다.
global uniform sampler2D ground_map : filter_linear, repeat_disable;
global uniform vec4 ground_rect;

float ground_at(vec2 xz) {
	return textureLod(ground_map, (xz - ground_rect.xy) / ground_rect.zw, 0.0).r;
}

// 땅 위 over만큼 띄운 꼭짓점의 모델 좌표.
vec3 drape(mat4 model, vec3 vertex, float over) {
	vec3 world = (model * vec4(vertex, 1.0)).xyz;
	world.y = ground_at(world.xz) + over;
	return (inverse(model) * vec4(world, 1.0)).xyz;
}

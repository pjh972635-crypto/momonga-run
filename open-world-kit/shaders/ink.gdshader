shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// 화면 전체의 먹선. 깊이가 끊기는 곳(실루엣)은 굵게, 꺾이는 곳(모서리, 타일 틈)은 가늘게 긋는다.
// 불투명한 것 바로 뒤에 그려지므로 바닥 예고와 효과는 어두워지지 않는다.
uniform sampler2D depth_map : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 ink_color : source_color = vec3(0.03, 0.028, 0.045);
uniform float strength = 1.0;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

// 1/거리. 평평한 면 위에서는 화면을 따라 곧게 변하므로 두 번 빼면 0이 된다.
float nearness(vec2 uv, mat4 inv) {
	float raw = textureLod(depth_map, uv, 0.0).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	raw = raw * 2.0 - 1.0;
#endif
	return -(inv[2][3] * raw + inv[3][3]) / inv[3][2];
}

void fragment() {
	vec2 px = max(1.0, VIEWPORT_SIZE.y / 760.0) / VIEWPORT_SIZE;
	float c = nearness(SCREEN_UV, INV_PROJECTION_MATRIX);
	float l = nearness(SCREEN_UV - vec2(px.x, 0.0), INV_PROJECTION_MATRIX);
	float r = nearness(SCREEN_UV + vec2(px.x, 0.0), INV_PROJECTION_MATRIX);
	float u = nearness(SCREEN_UV - vec2(0.0, px.y), INV_PROJECTION_MATRIX);
	float d = nearness(SCREEN_UV + vec2(0.0, px.y), INV_PROJECTION_MATRIX);
	// 거리와 해상도에 상관없이 같은 굵기의 선이 되도록, 화소 하나의 크기에 견준 꺾임으로 바꾼다.
	float bend = max(abs(l + r - 2.0 * c), abs(u + d - 2.0 * c)) / max(c, 0.0001) * VIEWPORT_SIZE.y * 1.6 / max(1.0, VIEWPORT_SIZE.y / 760.0);
	float crease = smoothstep(0.9, 3.0, bend) * 0.42;
	float edge = smoothstep(5.0, 16.0, bend) * 0.86;
	ALBEDO = ink_color;
	ALPHA = max(crease, edge) * strength;
}

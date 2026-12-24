shader_type spatial;
// 열린 세계의 땅. 미리 구운 빛깔 위에 붓결 같은 얼룩을 얹는다. 알파는 길이다.
uniform sampler2D color_map : source_color, filter_linear, repeat_disable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec4 rect;
varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 base = texture(color_map, (world_pos.xz - rect.xy) / rect.zw);
	float large = texture(grain, world_pos.xz * 0.045).r;
	float small = texture(grain, world_pos.xz * vec2(0.31, 0.27)).r;
	float path = smoothstep(0.35, 0.65, base.a + (small - 0.5) * 0.5);
	vec3 color = base.rgb * (0.78 + 0.3 * large) * (0.8 + 0.4 * small);
	// 길에는 잔돌을, 풀밭에는 결을 둔다.
	float stones = smoothstep(0.56, 0.66, texture(grain, world_pos.xz * 0.62).r);
	color *= mix(1.0, 0.84 + 0.3 * stones, path);
	// 먹선이 살도록 원색을 누른다.
	ALBEDO = mix(vec3(dot(color, vec3(0.3, 0.59, 0.11))), color, 0.66);
	ROUGHNESS = 0.95;
	SPECULAR = 0.12;
}

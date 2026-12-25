shader_type spatial;
// 열린 세계의 땅. 미리 구운 빛깔 위에 붓결 같은 얼룩을 얹는다. 알파는 길이다.
uniform sampler2D color_map : source_color, filter_linear, repeat_disable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D cobble : filter_linear_mipmap, repeat_enable;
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
	vec3 color = base.rgb * (0.78 + 0.3 * large) * (0.86 + 0.28 * small);
	// 길에는 잔돌을 깐다. 가장자리로 갈수록 흙에 묻힌다.
	vec2 stone = texture(cobble, world_pos.xz * 0.115 + (small - 0.5) * 0.012).rg;
	float laid = smoothstep(0.42, 0.95, base.a + (large - 0.5) * 0.45);
	float top = smoothstep(0.12, 0.34, stone.r);
	float bevel = smoothstep(0.12, 0.8, stone.r);
	color *= mix(1.0, mix(0.7, 0.86 + 0.16 * stone.g + 0.1 * bevel, top), laid * path);
	// 먹선이 살도록 원색을 누르고, 눈밭처럼 밝은 땅은 하얗게 타지 않게 한다.
	color = mix(vec3(dot(color, vec3(0.3, 0.59, 0.11))), color, 0.66);
	float light = max(color.r, max(color.g, color.b));
	ALBEDO = color * (light > 0.42 ? (0.42 + (light - 0.42) * 0.42) / light : 1.0);
	ROUGHNESS = 0.95;
	SPECULAR = 0.12;
}

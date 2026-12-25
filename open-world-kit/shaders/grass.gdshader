shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_always;
// 풀과 꽃. 먹선이 그어진 뒤에 그려 가는 잎이 까맣게 뭉치지 않게 하고, 땅과 같은 빛을 받는다.
global uniform vec3 cutout_player;
varying vec4 paint;

void vertex() {
	paint = COLOR;
	vec3 origin = MODEL_MATRIX[3].xyz;
	VERTEX.x += sin(TIME * 1.3 + origin.x * 1.7 + VERTEX.y * 1.4) * UV2.x;
	VERTEX.z += cos(TIME * 1.1 + origin.z * 1.3 + VERTEX.y * 1.2) * UV2.x;
	// 지나가는 사람 곁에서 눕는다.
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 away = world.xz - cutout_player.xz;
	float near = (1.0 - smoothstep(0.2, 1.1, length(away))) * clamp(VERTEX.y * 1.6, 0.0, 1.0);
	world.xz += normalize(away + vec2(0.001)) * near * 0.35;
	world.y -= near * 0.16;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
	NORMAL = normalize(inverse(mat3(MODEL_MATRIX)) * vec3(0.0, 1.0, 0.0));
}

void fragment() {
	vec3 color = pow(max(paint.rgb, vec3(0.0)), vec3(2.2));
	ALBEDO = mix(vec3(dot(color, vec3(0.3, 0.59, 0.11))), color, 0.85);
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 0.95;
	SPECULAR = 0.05;
	EMISSION = color * paint.a * 0.7;
	ALPHA = 1.0;
}

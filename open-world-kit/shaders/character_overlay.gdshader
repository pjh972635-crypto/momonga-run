shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
// 어두운 던전에서 실루엣을 분리하는 림 라이트 + 피격 섬광.
uniform vec3 rim_color : source_color = vec3(0.3, 0.4, 0.6);
uniform vec3 flash_color : source_color = vec3(1.0);
// 적은 어두운 바닥에서도 한눈에 보이게 윤곽을 더 굵고 밝게 한다.
uniform float rim_power = 3.0;
uniform float rim_strength = 0.55;
uniform float flash = 0.0;
uniform float burn = 0.0;
uniform float frost = 0.0;
uniform float sick = 0.0;

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	float heat = burn * (0.35 + 0.65 * rim) * (0.6 + 0.4 * sin(TIME * 17.0 + VERTEX.y * 9.0));
	float ice = frost * (0.25 + 0.75 * rim);
	float ooze = sick * (0.15 + 0.6 * rim) * (0.7 + 0.3 * sin(TIME * 4.0 + VERTEX.y * 5.0));
	ALBEDO = vec3(0.35, 0.85, 0.15) * ooze + vec3(0.25, 0.6, 1.0) * ice + vec3(1.0, 0.32, 0.05) * heat + rim_color * rim * rim_strength + flash_color * flash * 0.85;
}

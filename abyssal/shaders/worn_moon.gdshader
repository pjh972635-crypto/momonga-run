shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "res://shaders/tone.gdshaderinc"
// 등 뒤에 뜬 달. 어느 쪽에서 보아도 같은 만큼 차 있다.
uniform vec3 tone : source_color = vec3(0.93, 0.89, 0.76);
// 0이면 그믐, 1이면 보름
uniform float phase = 0.3;
varying vec3 spot;

void vertex() {
	spot = NORMAL;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	float edge = cos(phase * PI) * sqrt(max(0.0, 1.0 - n.y * n.y));
	float lit = smoothstep(-0.05, 0.05, n.x - edge);
	// 바다 몇 개
	float sea = 0.0;
	sea += smoothstep(0.34, 0.26, distance(spot, normalize(vec3(0.5, 0.45, 0.75))));
	sea += smoothstep(0.24, 0.17, distance(spot, normalize(vec3(-0.4, 0.1, 0.9))));
	sea += smoothstep(0.3, 0.22, distance(spot, normalize(vec3(0.2, -0.6, -0.8))));
	sea += smoothstep(0.36, 0.27, distance(spot, normalize(vec3(-0.7, 0.3, -0.5))));
	// 가장자리로 갈수록 어두워져 둥글게 보인다.
	float round_off = mix(0.42, 1.0, smoothstep(0.0, 0.85, n.z));
	vec3 bright = take(tone) * (1.05 - 0.5 * clamp(sea, 0.0, 1.0)) * round_off;
	vec3 dark = take(tone) * 0.018 + vec3(0.004, 0.004, 0.012);
	float rim = pow(1.0 - clamp(n.z, 0.0, 1.0), 3.0);
	ALBEDO = give(mix(dark + take(tone) * rim * 0.16, bright, lit));
}

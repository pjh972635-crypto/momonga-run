shader_type spatial;
#include "res://shaders/tone.gdshaderinc"
// 앞(+Z)을 보는 눈알. 눈꺼풀은 blink가 1이면 닫힌다.
uniform vec3 iris : source_color = vec3(0.45, 0.4, 1.0);
uniform vec3 white : source_color = vec3(0.16, 0.13, 0.26);
uniform float blink = 0.0;
varying vec3 at;

void vertex() {
	at = normalize(VERTEX);
}

void fragment() {
	float d = acos(clamp(normalize(at).z, -1.0, 1.0));
	float a = atan(at.y, at.x);
	float fibre = 0.65 + 0.35 * sin(a * 26.0 + sin(d * 12.0));
	float disc = smoothstep(0.62, 0.56, d);
	// 세로로 찢어진 동공
	float slit = smoothstep(0.02, -0.02, length(vec2(at.x * 4.2, at.y)) - 0.42);
	float vein = smoothstep(0.93, 1.0, sin(a * 9.0 + sin(d * 7.0) * 2.0)) * smoothstep(0.6, 1.4, d);
	float lid = smoothstep(0.0, 0.03, abs(at.y) - mix(0.86, 0.02, blink));
	vec3 eye = mix(take(white) + take(iris) * vein * 0.5, take(iris) * fibre, disc);
	eye = mix(eye, vec3(0.01, 0.0, 0.03), slit);
	ALBEDO = give(mix(eye, vec3(0.05, 0.05, 0.12), lid));
	EMISSION = give((take(iris) * fibre * disc * 1.5 * (1.0 - slit) + take(iris) * vein * 0.35) * (1.0 - lid) + take(iris) * smoothstep(0.06, 0.0, abs(abs(at.y) - mix(0.86, 0.02, blink))) * 0.8);
	ROUGHNESS = 0.15;
}

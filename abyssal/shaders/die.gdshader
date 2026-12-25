shader_type spatial;
render_mode shadows_disabled;
#include "res://shaders/tone.gdshaderinc"
// 상아 주사위. 상자의 어느 면인지 보고 눈을 새긴다. +Y=1 -Y=6 +X=2 -X=5 +Z=3 -Z=4
uniform vec3 body : source_color = vec3(0.93, 0.9, 0.82);
uniform vec3 mark : source_color = vec3(0.13, 0.1, 0.16);
uniform vec3 glow : source_color = vec3(1.0, 0.8, 0.4);
uniform float heat = 0.0;
varying vec3 at;
varying vec3 way;

void vertex() {
	at = VERTEX * 2.0;
	way = NORMAL;
}

float pip(vec2 p, vec2 spot) {
	return 1.0 - smoothstep(0.15, 0.19, length(p - spot));
}

void fragment() {
	vec3 side = abs(way);
	int value;
	vec2 p;
	if (side.y > side.x && side.y > side.z) {
		value = way.y > 0.0 ? 1 : 6;
		p = at.xz;
	} else if (side.x > side.z) {
		value = way.x > 0.0 ? 2 : 5;
		p = at.yz;
	} else {
		value = way.z > 0.0 ? 3 : 4;
		p = at.xy;
	}
	float dots = 0.0;
	if (value % 2 == 1) { dots += pip(p, vec2(0.0)); }
	if (value > 1) { dots += pip(p, vec2(0.52, 0.52)) + pip(p, vec2(-0.52, -0.52)); }
	if (value > 3) { dots += pip(p, vec2(-0.52, 0.52)) + pip(p, vec2(0.52, -0.52)); }
	if (value == 6) { dots += pip(p, vec2(0.0, 0.52)) + pip(p, vec2(0.0, -0.52)); }
	float rim = smoothstep(0.84, 0.98, max(abs(p.x), abs(p.y)));
	vec3 color = mix(take(body) * (1.0 - 0.45 * rim), take(mark), clamp(dots, 0.0, 1.0));
	ALBEDO = give(color);
	ROUGHNESS = 0.55;
	EMISSION = give(color * 0.35 + take(glow) * heat * (0.25 + 0.75 * rim));
}

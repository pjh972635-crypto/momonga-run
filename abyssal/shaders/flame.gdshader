shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/tone.gdshaderinc"
uniform vec4 inner_color : source_color = vec4(1.0, 0.85, 0.45, 1.0);
uniform vec4 outer_color : source_color = vec4(1.0, 0.32, 0.05, 1.0);
varying float seed;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	seed = MODEL_MATRIX[3].x * 3.1 + MODEL_MATRIX[3].z * 1.7;
	vec3 up = vec3(0, 1, 0);
	vec3 right = normalize(cross(up, INV_VIEW_MATRIX[2].xyz));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(right, 0), vec4(up, 0), vec4(cross(right, up), 0), MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float n = noise(vec2(p.x * 2.5 + seed, p.y * 3.0 - TIME * 3.2)) - 0.5;
	p.x += n * p.y * 0.9;
	float width = max(mix(0.55, 0.05, p.y) * smoothstep(0.0, 0.15, p.y), 0.002);
	float body = (1.0 - smoothstep(width * 0.25, width, abs(p.x))) * (1.0 - smoothstep(0.55, 1.0, p.y + n * 0.5));
	ALBEDO = give(mix(take(outer_color.rgb), take(inner_color.rgb), body * (1.0 - p.y)) * 2.4);
	ALPHA = body;
}

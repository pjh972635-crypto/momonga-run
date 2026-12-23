shader_type canvas_item;
uniform float danger = 0.0;
void fragment() {
	float d = length((UV - 0.5) * vec2(1.15, 1.0)) * 1.45;
	float edge = smoothstep(0.55, 1.15, d);
	COLOR = vec4(mix(vec3(0.0), vec3(0.45, 0.0, 0.02), danger), edge * mix(0.62, 0.85, danger));
}

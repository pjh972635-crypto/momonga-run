shader_type canvas_item;
// 능력 카드의 바탕. 등급이 높을수록 빛줄기와 별가루가 늘어난다.
uniform vec4 tone : source_color = vec4(1.0);
uniform float tier = 0.0;
uniform float flash = 0.0;
uniform vec2 box = vec2(350.0, 500.0);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }

void fragment() {
	vec2 p = (UV - vec2(0.5, 0.31)) * box / box.x;
	float r = length(p);
	float a = atan(p.y, p.x);
	float power = tier / 4.0;
	float glow = exp(-r * mix(5.5, 3.0, power)) * mix(0.16, 0.5, power);
	float rays = 0.0;
	if (tier > 1.5) {
		float s = sin(a * 9.0 + TIME * 0.35) * sin(a * 5.0 - TIME * 0.22);
		rays = smoothstep(0.15, 0.95, s) * exp(-r * 2.4) * (power - 0.3) * 0.7;
	}
	float dust = 0.0;
	if (tier > 2.5) {
		vec2 q = UV * box / 26.0 + vec2(0.0, TIME * 0.7);
		vec2 c = floor(q);
		float h = hash(c);
		float d = length(fract(q) - vec2(hash(c + 3.1), hash(c + 7.7)) * 0.7 - 0.15);
		dust = step(0.84, h) * smoothstep(0.13, 0.0, d) * (0.5 + 0.5 * sin(TIME * 3.0 + h * 40.0)) * 0.9;
	}
	float sweep = smoothstep(0.06, 0.0, abs(fract((UV.x + UV.y * 0.4) * 0.5 - TIME * 0.16) - 0.5)) * 0.16 * step(1.5, tier);
	vec3 col = tone.rgb;
	if (tier > 3.5) {
		col = mix(col, 0.6 + 0.4 * cos(TIME * 0.9 + a + vec3(0.0, 2.0, 4.0)), 0.35);
	}
	float g = (glow + rays) * mix(0.85, 1.0, step(UV.y, 0.45)) + dust + sweep + flash * exp(-r * 1.8);
	COLOR = vec4(col * (1.0 + flash * 0.6), clamp(g, 0.0, 0.92) * mix(1.0, 0.55, smoothstep(0.34, 0.6, UV.y)));
}

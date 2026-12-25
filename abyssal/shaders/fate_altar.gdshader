shader_type canvas_item;
// 뽑기판 뒤에서 천천히 도는 심연의 원진. 카드보다 어둡게 깔린다.
uniform vec4 tone : source_color = vec4(0.62, 0.5, 0.3, 1.0);
uniform float force = 0.35;
uniform vec2 box = vec2(1920.0, 1080.0);

float line(float r, float at, float wide) { return smoothstep(wide, 0.0, abs(r - at)); }

float marks(float a, float r, float count, float at, float reach, float turn) {
	float s = abs(fract((a + turn) / TAU * count) - 0.5) / count * TAU * r;
	return smoothstep(0.004, 0.0, s) * step(abs(r - at), reach);
}

void fragment() {
	vec2 p = (UV - vec2(0.5, 0.47)) * box / box.y;
	float r = length(p);
	float a = atan(p.y, p.x);
	float art = line(r, 0.43, 0.004) + 0.7 * line(r, 0.445, 0.002) + 0.8 * line(r, 0.36, 0.003) + 0.5 * line(r, 0.62, 0.003);
	art += marks(a, r, 48.0, 0.46, 0.012, TIME * 0.05) + 0.8 * marks(a, r, 12.0, 0.395, 0.034, -TIME * 0.08) + 0.6 * marks(a, r, 90.0, 0.605, 0.012, -TIME * 0.03);
	// 마주 도는 두 마름모.
	for (int i = 0; i < 2; i++) {
		float t = TIME * (i == 0 ? 0.06 : -0.045) + float(i) * 0.785;
		vec2 q = mat2(vec2(cos(t), sin(t)), vec2(-sin(t), cos(t))) * p;
		art += 0.6 * smoothstep(0.003, 0.0, abs(abs(q.x) + abs(q.y) - 0.5));
	}
	float mist = exp(-r * 2.6) * 0.5;
	float beat = 0.88 + 0.12 * sin(TIME * 1.3);
	COLOR = vec4(tone.rgb, clamp((art * 0.5 * smoothstep(0.95, 0.3, r) + mist) * force * beat, 0.0, 0.6));
}

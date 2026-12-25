shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled;
#include "res://shaders/tone.gdshaderinc"
// 야영지의 절벽 아래: 느리게 도는 안개와, 아득한 곳의 등불들.

varying vec2 spot;

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1130));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	spot = VERTEX.xz;
}

void fragment() {
	vec2 p = spot * 0.055;
	float t = TIME * 0.022;
	float turn = 0.5 + 0.35 * noise(p * 0.7 + t);
	vec2 bent = p + vec2(noise(p * 1.3 + t * 2.0), noise(p * 1.3 - t * 1.6 + 7.0)) * turn * 1.6;
	float mist = noise(bent * 1.4) * 0.6 + noise(bent * 3.1 - t) * 0.28 + noise(bent * 7.0 + t * 2.0) * 0.12;
	vec3 deep = vec3(0.012, 0.010, 0.030);
	vec3 haze = vec3(0.095, 0.080, 0.200);
	vec3 color = mix(deep, haze, smoothstep(0.36, 0.82, mist));
	color += vec3(0.05, 0.075, 0.13) * smoothstep(0.62, 0.9, mist);
	// 아득한 등불: 드물게, 따뜻하거나 푸르게
	vec2 cell = floor(spot * 0.42);
	vec2 local = fract(spot * 0.42) - 0.5;
	float seed = hash(cell + 11.0);
	vec2 jitter = (vec2(hash(cell + 3.0), hash(cell + 5.0)) - 0.5) * 0.6;
	float d = length(local - jitter);
	float lit = step(0.86, seed) * (0.55 + 0.45 * sin(TIME * (0.6 + seed) + seed * 40.0));
	vec3 lamp = mix(vec3(0.55, 0.62, 1.0), vec3(1.0, 0.68, 0.35), step(0.93, seed));
	color += lamp * lit * (smoothstep(0.045, 0.0, d) * 0.9 + 0.012 / (d * d * 14.0 + 0.09) * 0.55);
	color *= smoothstep(64.0, 34.0, length(spot));
	ALBEDO = give(color);
}

shader_type spatial;
render_mode cull_disabled;
// 던전 공용 재질. 잘라내기는 메인 카메라에만 적용되므로 그림자는 온전히 남는다.
// 지역마다 색, 덮개(눈/이끼), 바닥 무늬(물결/균열/얼음)를 바꾼다.
#include "res://shaders/cutaway.gdshaderinc"
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float saturation = 1.0;
uniform vec3 cover_color : source_color = vec3(1.0);
uniform float cover_amount = 0.0;
// 0 없음, 1 물결 빛, 2 균열, 3 얼음
uniform int glow_kind = 0;
uniform vec3 glow_color : source_color = vec3(0.0);
uniform float glow_amount = 0.0;
varying vec3 world_pos;
varying vec3 world_normal;
varying float front_wall;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float caustic(vec2 p, float t) {
	vec2 i = p;
	float c = 0.0;
	for (int n = 0; n < 3; n++) {
		float s = t * (1.0 - 0.35 * float(n));
		i = p + vec2(cos(s - i.x) + sin(s + i.y), sin(s - i.y) + cos(s + i.x));
		c += 1.0 / max(length(vec2(sin(i.x + s), cos(i.y + s))), 0.08);
	}
	return pow(clamp(c / 12.0, 0.0, 1.0), 2.2);
}

// 보로노이 경계까지의 거리.
float crack(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	float first = 8.0;
	float second = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			vec2 r = o + vec2(hash(cell + o), hash(cell + o + 71.7)) - f;
			float d = dot(r, r);
			if (d < first) {
				second = first;
				first = d;
			} else if (d < second) {
				second = d;
			}
		}
	}
	return sqrt(second) - sqrt(first);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = MODEL_NORMAL_MATRIX * NORMAL;
	front_wall = INSTANCE_CUSTOM.x;
}

void fragment() {
	bool main_camera = distance(INV_VIEW_MATRIX[3].xyz, cutout_camera) < 0.5;
	if (main_camera && is_cut(world_pos, front_wall, FRAGCOORD.xy)) {
		discard;
	}
	if (FRONT_FACING) {
		vec3 base = texture(albedo_tex, UV).rgb;
		base = mix(vec3(dot(base, vec3(0.3, 0.59, 0.11))), base, saturation) * tint;
		ROUGHNESS = 0.86;
		SPECULAR = 0.35;
		// 법선이 0인 꼭짓점이 있어도 안전하게.
		float up = smoothstep(0.5, 0.85, world_normal.y / max(length(world_normal), 0.001));
		float patches = noise(world_pos.xz * 0.42) * 0.65 + noise(world_pos.xz * 1.7 + world_pos.y) * 0.35;
		if (cover_amount > 0.0) {
			float cover = up * smoothstep(1.0 - cover_amount - 0.16, 1.0 - cover_amount + 0.16, patches);
			base = mix(base, cover_color, cover * 0.92);
			ROUGHNESS = mix(ROUGHNESS, 0.95, cover);
		}
		if (glow_kind == 1) {
			float low = 1.0 - smoothstep(0.0, 4.5, world_pos.y);
			EMISSION = glow_color * glow_amount * 0.6 * caustic(world_pos.xz * 1.15 + world_pos.y * 0.6, TIME * 0.55) * (0.3 + 0.7 * up) * low;
			ROUGHNESS = mix(0.55, 0.3, up);
		} else if (glow_kind == 2) {
			float gap = crack(world_pos.xz * 0.34 + 0.25 * noise(world_pos.xz));
			float line = 1.0 - smoothstep(0.0, 0.045, gap);
			float pulse = 0.55 + 0.45 * sin(TIME * 1.4 + world_pos.x * 0.35 + world_pos.z * 0.22);
			// 바닥 전체가 갈라지면 전투가 읽히지 않으므로 군데군데만 갈라지게 한다.
			float torn = smoothstep(0.44, 0.66, noise(world_pos.xz * 0.16));
			EMISSION = glow_color * glow_amount * up * (line * pulse + (1.0 - smoothstep(0.0, 0.3, gap)) * 0.12) * (0.06 + 0.94 * torn);
		} else if (glow_kind == 3) {
			float ice = up * (1.0 - smoothstep(0.3, 0.42, patches));
			base = mix(base, glow_color, ice * 0.72);
			ROUGHNESS = mix(ROUGHNESS, 0.12, ice);
			SPECULAR = mix(SPECULAR, 0.8, ice);
			float vein = 1.0 - smoothstep(0.0, 0.03, crack(world_pos.xz * 0.55));
			base += glow_color * ice * vein * 0.35;
			EMISSION = glow_color * ice * glow_amount * 0.12;
		}
		ALBEDO = base;
	} else {
		// 벽 단면
		ALBEDO = vec3(0.012, 0.013, 0.02);
		ROUGHNESS = 1.0;
		SPECULAR = 0.0;
	}
}

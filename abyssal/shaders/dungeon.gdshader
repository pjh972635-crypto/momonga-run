shader_type spatial;
render_mode cull_disabled;
// 던전 공용 재질. 잘라내기는 메인 카메라에만 적용되므로 그림자는 온전히 남는다.
// 지역마다 색, 덮개(눈/이끼), 바닥 무늬(물결/균열/얼음)를 바꾼다.
#include "res://shaders/cutaway.gdshaderinc"
#include "res://shaders/tone.gdshaderinc"
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float saturation = 1.0;
uniform vec3 cover_color : source_color = vec3(1.0);
uniform float cover_amount = 0.0;
// 0 없음, 1 물결 빛, 2 균열, 3 얼음, 4 용암 틈, 5 살아 있는 땅, 6 태초의 문양, 7 번진 먹
uniform int glow_kind = 0;
uniform vec3 glow_color : source_color = vec3(0.0);
uniform float glow_amount = 0.0;
varying vec3 world_pos;
varying vec3 world_normal;
varying float front_wall;
varying float base_y;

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
	base_y = base_height(INSTANCE_CUSTOM, MODEL_MATRIX);
}

void fragment() {
	bool main_camera = distance(INV_VIEW_MATRIX[3].xyz, cutout_camera) < 0.5;
	if (main_camera && is_cut(world_pos, base_y, front_wall, FRAGCOORD.xy)) {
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
			float low = 1.0 - smoothstep(0.0, 4.5, world_pos.y - base_y);
			EMISSION = give(take(glow_color) * glow_amount * 0.6 * caustic(world_pos.xz * 1.15 + world_pos.y * 0.6, TIME * 0.55) * (0.3 + 0.7 * up) * low);
			ROUGHNESS = mix(0.55, 0.3, up);
		} else if (glow_kind == 2) {
			float gap = crack(world_pos.xz * 0.34 + 0.25 * noise(world_pos.xz));
			float line = 1.0 - smoothstep(0.0, 0.045, gap);
			float pulse = 0.55 + 0.45 * sin(TIME * 1.4 + world_pos.x * 0.35 + world_pos.z * 0.22);
			// 바닥 전체가 갈라지면 전투가 읽히지 않으므로 군데군데만 갈라지게 한다.
			float torn = smoothstep(0.44, 0.66, noise(world_pos.xz * 0.16));
			EMISSION = give(take(glow_color) * glow_amount * up * (line * pulse + (1.0 - smoothstep(0.0, 0.3, gap)) * 0.12) * (0.06 + 0.94 * torn));
		} else if (glow_kind == 3) {
			float ice = up * (1.0 - smoothstep(0.3, 0.42, patches));
			base = mix(base, glow_color, ice * 0.72);
			ROUGHNESS = mix(ROUGHNESS, 0.12, ice);
			SPECULAR = mix(SPECULAR, 0.8, ice);
			float vein = 1.0 - smoothstep(0.0, 0.03, crack(world_pos.xz * 0.55));
			base += glow_color * ice * vein * 0.35;
			EMISSION = give(take(glow_color) * ice * glow_amount * 0.12);
		} else if (glow_kind == 4) {
			// 식은 껍질 사이로 비치는 용암. 군데군데만 벌어진다.
			float gap = crack(world_pos.xz * 0.42 + 0.35 * noise(world_pos.xz * 0.8));
			float open = smoothstep(0.5, 0.72, noise(world_pos.xz * 0.19 + 7.0));
			float line = 1.0 - smoothstep(0.0, 0.05 + 0.07 * open, gap);
			float flow = 0.6 + 0.4 * noise(world_pos.xz * 1.8 - vec2(TIME * 0.35, TIME * 0.2));
			float soot = 1.0 - smoothstep(0.0, 0.3, gap);
			base = mix(base, vec3(0.05, 0.035, 0.03), soot * open * up * 0.7);
			EMISSION = give(mix(take(glow_color), vec3(1.0, 0.78, 0.3), line * flow * 0.5) * glow_amount * up * open * (line * flow * 1.7 + soot * 0.1));
		} else if (glow_kind == 5) {
			// 핏줄처럼 갈라지는 빛이 맥박에 맞춰 흐른다.
			vec2 q = world_pos.xz * 0.5 + 0.7 * vec2(noise(world_pos.xz * 0.7), noise(world_pos.zx * 0.7 + 3.0));
			float vein = 1.0 - smoothstep(0.0, 0.05, abs(noise(q * 1.3) - 0.5));
			float beat = pow(0.5 + 0.5 * sin(TIME * 2.1 - length(world_pos.xz) * 0.45), 3.0);
			float damp = smoothstep(0.35, 0.65, noise(world_pos.xz * 0.23 + 11.0));
			base = mix(base, base * vec3(0.75, 0.95, 0.7), damp);
			ROUGHNESS = mix(ROUGHNESS, 0.32, damp * up);
			EMISSION = give(take(glow_color) * glow_amount * vein * damp * (0.25 + 0.75 * beat) * mix(0.35, 1.0, up));
		} else if (glow_kind == 6) {
			// 바닥에 새겨진 동심원과 별자리.
			vec2 cell = world_pos.xz / 4.0;
			vec2 f = fract(cell + 0.5) - 0.5;
			vec2 id = floor(cell + 0.5);
			float r = length(f) * 4.0;
			float ring = 1.0 - smoothstep(0.015, 0.05, abs(r - 1.15 - 0.35 * hash(id)));
			float spoke = (1.0 - smoothstep(0.01, 0.04, abs(f.x * f.y) * 14.0)) * step(r, 1.3) * step(0.62, hash(id + 5.0));
			float lit = step(0.35, hash(id + 2.0)) * (0.35 + 0.65 * pow(0.5 + 0.5 * sin(TIME * 0.7 + hash(id) * 6.28), 2.0));
			float star = step(0.985, hash(floor(world_pos.xz * 5.0))) * (0.4 + 0.6 * sin(TIME * 2.0 + hash(floor(world_pos.xz * 5.0) + 1.0) * 40.0));
			EMISSION = give(take(glow_color) * glow_amount * up * (max(ring, spoke) * lit + max(star, 0.0) * 0.8));
			ROUGHNESS = mix(ROUGHNESS, 0.35, up);
		} else if (glow_kind == 7) {
			// 한지 위에 번진 먹. 빛나지 않는다.
			vec2 q = world_pos.xz * 0.27;
			float field = noise(q + 0.55 * noise(world_pos.xz * 0.85)) * 0.8 + noise(world_pos.xz * 1.6) * 0.2;
			float wash = smoothstep(0.5, 0.56, field);
			float pool = 1.0 - smoothstep(0.0, 0.022, abs(field - 0.525));
			vec2 way = vec2(world_pos.x + world_pos.z, world_pos.x - world_pos.z) * 0.7071;
			float dry = smoothstep(0.62, 0.7, noise(vec2(way.x * 0.35, way.y * 7.0))) * smoothstep(0.6, 0.68, noise(way * vec2(0.12, 0.3) + 9.0));
			base *= 1.0 - up * glow_amount * clamp(wash * 0.25 + pool * 0.34 + dry * 0.3, 0.0, 0.6);
			ROUGHNESS = mix(ROUGHNESS, 0.45, wash * up);
		} else if (glow_kind == 8) {
			// 닳은 묘석: 군데군데 누운 관 뚜껑의 테와 문장, 그 사이로 난 실금.
			vec2 cell = floor(world_pos.xz / 4.0);
			vec2 f = world_pos.xz - (cell + 0.5) * 4.0;
			float pick = hash(cell + 3.0);
			f = pick > 0.74 ? f.yx : f;
			float slab = step(0.5, pick);
			vec2 side = abs(f) - vec2(0.86, 1.6);
			float edge = max(side.x, side.y);
			float rim = (1.0 - smoothstep(0.015, 0.045, abs(edge))) + (1.0 - smoothstep(0.01, 0.03, abs(edge + 0.16))) * 0.7;
			float cross_arm = max(abs(f.x) - 0.045, abs(f.y) - 0.8);
			float cross_bar = max(abs(f.x) - 0.36, abs(f.y + 0.34) - 0.045);
			float crest = 1.0 - smoothstep(0.0, 0.03, min(min(cross_arm, cross_bar), abs(length(f + vec2(0.0, 0.34)) - 0.27) - 0.02));
			float worn = smoothstep(0.3, 0.62, noise(world_pos.xz * 1.9 + 4.0));
			float carved = slab * clamp(rim + crest, 0.0, 1.0) * up;
			base *= 1.0 + slab * up * (1.0 - smoothstep(-0.03, 0.03, edge)) * 0.16;
			base = mix(base, base * 0.42, carved);
			base = mix(base, glow_color, carved * worn * glow_amount);
			float torn = smoothstep(0.52, 0.7, noise(world_pos.xz * 0.21 + 2.0));
			float gap = crack(world_pos.xz * 0.5 + 0.3 * noise(world_pos.xz));
			base *= 1.0 - 0.62 * up * torn * (1.0 - smoothstep(0.0, 0.04, gap));
		}
		ALBEDO = base;
	} else {
		// 벽 단면
		ALBEDO = give(vec3(0.012, 0.013, 0.02));
		ROUGHNESS = 1.0;
		SPECULAR = 0.0;
	}
}

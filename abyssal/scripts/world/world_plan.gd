class_name WorldPlan
## 심연 위의 세계: 마을, 던전 입구, 명소와 그 사이의 길.
## x는 동쪽, z는 남쪽이다. 지형과 나무는 tools/bake_world.gd가 이 표로 미리 굽는다.

enum Kind { VILLAGE, DUNGEON, SIGHT, HOME }

const RECT := Rect2(-168, -132, 336, 264)
const SEA := -3.4

## biome은 땅의 빛깔과 나무, 하늘을 정한다. radius 안쪽은 평평하다.
const PLACES: Dictionary[StringName, Dictionary] = {
	&"guild": {"name": "등불마을", "note": "모험가 길드가 등불을 지키는 마을", "kind": Kind.VILLAGE, "pos": Vector2(0, 0), "radius": 21.0, "height": 0.0, "biome": &"meadow", "stone": Vector2(9, 11)},
	&"frost_village": {"name": "서리목", "note": "눈이 그치지 않는 고갯마루 마을", "kind": Kind.VILLAGE, "pos": Vector2(-6, -72), "radius": 14.0, "height": 5.5, "biome": &"snow", "stone": Vector2(6, 7)},
	&"harbour": {"name": "소금나루", "note": "가라앉은 왕국을 마주 보는 나루터", "kind": Kind.VILLAGE, "pos": Vector2(-94, 24), "radius": 15.0, "height": -1.2, "biome": &"coast", "stone": Vector2(8, 6)},
	&"ash_inn": {"name": "재의 여관", "note": "황무지로 드는 길손이 마지막으로 묵는 곳", "kind": Kind.VILLAGE, "pos": Vector2(82, 26), "radius": 13.0, "height": 2.0, "biome": &"dust", "stone": Vector2(-7, 6)},
	&"moss": {"name": "이끼골", "note": "나무뿌리 사이에 집을 지은 약초꾼들의 골짜기", "kind": Kind.VILLAGE, "pos": Vector2(18, 66), "radius": 14.0, "height": 0.6, "biome": &"grove", "stone": Vector2(-7, -5)},
	&"crypt": {"name": "잊힌 지하묘지", "note": "망자의 언덕 아래로 난 계단", "kind": Kind.DUNGEON, "pos": Vector2(-44, -42), "radius": 11.0, "height": -0.8, "biome": &"grave", "region": &"crypt", "stone": Vector2(6, 6)},
	&"frost": {"name": "얼어붙은 망각", "note": "얼음 벼랑이 입을 벌린 곳", "kind": Kind.DUNGEON, "pos": Vector2(26, -106), "radius": 11.0, "height": 8.5, "biome": &"snow", "region": &"frost", "stone": Vector2(-6, 6)},
	&"sunken": {"name": "침몰한 왕국", "note": "썰물에만 드러나는 옛 성문", "kind": Kind.DUNGEON, "pos": Vector2(-140, 2), "radius": 11.0, "height": -2.3, "biome": &"coast", "region": &"sunken", "stone": Vector2(6, 6)},
	&"void": {"name": "공허의 경계", "note": "하늘이 갈라져 땅에 닿은 자리", "kind": Kind.DUNGEON, "pos": Vector2(-112, -84), "radius": 12.0, "height": 4.0, "biome": &"void", "region": &"void", "stone": Vector2(7, 5)},
	&"ash": {"name": "잿빛 태양의 황무지", "note": "식지 않는 태양의 용광로", "kind": Kind.DUNGEON, "pos": Vector2(134, 8), "radius": 12.0, "height": 4.0, "biome": &"ash", "region": &"ash", "stone": Vector2(-7, 6)},
	&"grove": {"name": "심연의 생체수림", "note": "숨 쉬는 뿌리가 길을 삼킨 숲", "kind": Kind.DUNGEON, "pos": Vector2(44, 106), "radius": 11.0, "height": -0.5, "biome": &"grove", "region": &"grove", "stone": Vector2(-6, -5)},
	&"origin": {"name": "태초의 심연", "note": "별이 땅에 떨어져 멈춘 언덕", "kind": Kind.DUNGEON, "pos": Vector2(116, -84), "radius": 13.0, "height": 8.0, "biome": &"star", "region": &"origin", "stone": Vector2(-7, 6)},
	&"ink": {"name": "먹빛 여백", "note": "그림이 끝나고 여백이 시작되는 곳", "kind": Kind.DUNGEON, "pos": Vector2(120, 88), "radius": 12.0, "height": 2.5, "biome": &"ink", "region": &"ink", "stone": Vector2(-7, 5)},
	&"pit": {"name": "끝없는 심연", "note": "바닥에서 바람이 거슬러 부는 구덩이", "kind": Kind.DUNGEON, "pos": Vector2(-52, 66), "radius": 12.0, "height": -1.6, "biome": &"grave", "region": &"endless", "stone": Vector2(7, -6)},
	&"home": {"name": "서쪽 빈터", "note": "주인을 기다리는 집 한 채", "kind": Kind.HOME, "pos": Vector2(-40, 28), "radius": 10.0, "height": 0.6, "biome": &"meadow", "stone": Vector2(6.6, -5.0)},
	&"star_hill": {"name": "별바라기 언덕", "note": "떨어지는 별에 소원을 빌던 언덕", "kind": Kind.SIGHT, "pos": Vector2(52, -40), "radius": 10.0, "height": 6.5, "biome": &"meadow", "stone": Vector2(4, 5)},
	&"heroes": {"name": "이름의 뜰", "note": "지난날을 보낸 이들의 석상이 서는 뜰", "kind": Kind.SIGHT, "pos": Vector2(40, 38), "radius": 10.0, "height": 2.4, "biome": &"meadow", "stone": Vector2(3.4, 7.2)},
	&"three_stones": {"name": "세 문지기의 돌", "note": "옛 문지기들의 이름을 새긴 돌", "kind": Kind.SIGHT, "pos": Vector2(-76, -26), "radius": 9.0, "height": 1.5, "biome": &"grave", "stone": Vector2(4, 5)},
	&"wreck": {"name": "멈춘 수레", "note": "심연으로 가던 순례단의 마지막 야영지", "kind": Kind.SIGHT, "pos": Vector2(72, 66), "radius": 9.0, "height": 1.5, "biome": &"dust", "stone": Vector2(4, 5)},
	&"cape": {"name": "등대 터", "note": "불 꺼진 등대만 남은 곶", "kind": Kind.SIGHT, "pos": Vector2(-116, 72), "radius": 9.0, "height": 1.0, "biome": &"coast", "stone": Vector2(4, 5)},
	&"frozen_lake": {"name": "거울 호수", "note": "얼음 아래로 다른 하늘이 비치는 호수", "kind": Kind.SIGHT, "pos": Vector2(-52, -102), "radius": 10.0, "height": 5.0, "biome": &"snow", "stone": Vector2(5, 5)},
	&"spring": {"name": "꽃샘", "note": "심연이 닿지 못한 마지막 샘", "kind": Kind.SIGHT, "pos": Vector2(-28, 104), "radius": 9.0, "height": 0.0, "biome": &"meadow", "stone": Vector2(4, -4)},
}

## 명소의 물. 한가운데서 비켜난 자리와 크기.
const POOLS: Dictionary[StringName, Dictionary] = {
	&"frozen_lake": {"at": Vector2(-0.6, -0.4), "radius": 6.2, "frozen": true},
	&"spring": {"at": Vector2(0.2, -1.6), "radius": 3.5, "frozen": false},
}

## 길: [어디서, 어디로, 지나는 자리들]
const ROADS: Array[Array] = [
	[&"guild", &"crypt", [Vector2(-20, -16), Vector2(-30, -32)]],
	[&"guild", &"frost_village", [Vector2(8, -22), Vector2(-2, -44)]],
	[&"frost_village", &"frost", [Vector2(8, -88), Vector2(18, -92)]],
	[&"frost_village", &"frozen_lake", [Vector2(-22, -84), Vector2(-36, -88)]],
	[&"crypt", &"frost_village", [Vector2(-34, -56), Vector2(-22, -64)]],
	[&"crypt", &"three_stones", [Vector2(-60, -38)]],
	[&"three_stones", &"void", [Vector2(-88, -44), Vector2(-94, -64)]],
	[&"guild", &"harbour", [Vector2(-28, 10), Vector2(-52, 8), Vector2(-74, 18)]],
	[&"three_stones", &"harbour", [Vector2(-86, -8), Vector2(-90, 6)]],
	[&"harbour", &"sunken", [Vector2(-110, 16), Vector2(-124, 6)]],
	[&"harbour", &"cape", [Vector2(-104, 44), Vector2(-108, 60)]],
	[&"guild", &"pit", [Vector2(-18, 22), Vector2(-36, 46)]],
	[&"pit", &"cape", [Vector2(-76, 70), Vector2(-96, 80)]],
	[&"pit", &"spring", [Vector2(-46, 84), Vector2(-40, 98)]],
	[&"spring", &"moss", [Vector2(-10, 94), Vector2(4, 82)]],
	[&"guild", &"moss", [Vector2(12, 24), Vector2(10, 44)]],
	[&"moss", &"grove", [Vector2(30, 80), Vector2(36, 92)]],
	[&"guild", &"ash_inn", [Vector2(26, 6), Vector2(48, 16), Vector2(66, 18)]],
	[&"guild", &"star_hill", [Vector2(24, -12), Vector2(40, -24)]],
	[&"star_hill", &"origin", [Vector2(68, -54), Vector2(88, -66), Vector2(102, -74)]],
	[&"ash_inn", &"ash", [Vector2(100, 22), Vector2(118, 16)]],
	[&"ash", &"origin", [Vector2(136, -20), Vector2(130, -48), Vector2(120, -64)]],
	[&"ash_inn", &"wreck", [Vector2(80, 46)]],
	[&"moss", &"wreck", [Vector2(40, 62), Vector2(56, 70)]],
	[&"wreck", &"ink", [Vector2(88, 78), Vector2(104, 90)]],
	[&"grove", &"ink", [Vector2(66, 108), Vector2(90, 104), Vector2(106, 96)]],
	[&"star_hill", &"frost", [Vector2(48, -62), Vector2(42, -86)]],
	[&"guild", &"heroes", [Vector2(16, 18), Vector2(24, 36), Vector2(34, 46)]],
	[&"heroes", &"ash_inn", [Vector2(52, 40), Vector2(68, 36)]],
	[&"guild", &"home", [Vector2(-18, 10), Vector2(-28, 19)]],
]

## 땅의 빛깔마다 스며 나오는 것들의 지역.
const SPILL: Dictionary[StringName, StringName] = {&"meadow": &"crypt", &"grave": &"crypt", &"snow": &"frost", &"coast": &"sunken", &"void": &"void", &"dust": &"ash", &"ash": &"ash", &"grove": &"grove", &"star": &"origin", &"ink": &"ink"}

## 명소를 살펴보면 읽히는 것.
const TALES: Dictionary[StringName, Array] = {
	&"star_hill": ["언덕 위의 돌문에 긁힌 글씨가 남아 있다.", "‘별이 하나 떨어질 때마다 소원을 빌었다. 별이 아니라 등불이 꺼지는 것임을 안 뒤로는 빌지 않았다.’"],
	&"heroes": ["뜰 한가운데의 돌에는 이름 대신 문장만 새겨져 있다.", "‘이곳에는 이긴 이가 아니라 보내 준 이가 선다. 칼을 겨눈 상대가 누구였는지는 본인만 안다.’"],
	&"three_stones": ["문지기 셋의 돌이 서로 등을 돌리고 서 있다. 이름은 닳았지만 맹세는 읽힌다.", "‘우리는 문을 지키는 것이 아니다. 문이 우리를 가두게 두는 것이다. 목소리가 밖을 배우지 못하도록.’"],
	&"wreck": ["수레에는 아직 짐이 실려 있다. 물도 식량도 아닌, 빈 액자 수십 개다.", "순례자들은 심연에 무엇을 바치러 간 것이 아니라 무엇을 받아 오려 했던 모양이다."],
	&"cape": ["등대의 일지 마지막 장. ‘오늘 불을 껐다. 불빛을 보고 오는 것이 배만이 아님을 알았다.’", "바다 쪽 벽에만 손자국이 가득하다. 모두 안에서 찍힌 것이다."],
	&"frozen_lake": ["얼음 아래에 하늘이 있다. 구름이 흐르고 새가 난다. 위의 하늘에는 새가 없다.", "가만히 보고 있으면 얼음 아래의 누군가도 이쪽을 들여다본다."],
	&"spring": ["샘물은 달고 따뜻하다. 둘레의 꽃만 유난히 빛깔이 또렷하다. 방금 칠한 것처럼.", "샘 바닥에 붓 한 자루가 가라앉아 있다. 손을 넣으면 닿지 않는다."],
}

## 하늘과 빛. 걷는 자리에 따라 서서히 바뀐다.
const SKIES: Dictionary[StringName, Dictionary] = {
	&"meadow": {"ambient": Color(0.66, 0.68, 0.74), "energy": 0.85, "moon": Color(1.0, 0.94, 0.85), "sun": 1.2, "fog": Color(0.2, 0.22, 0.26), "density": 0.006, "back": Color(0.09, 0.11, 0.14), "weather": RegionData.Weather.SPORES},
	&"grave": {"ambient": Color(0.66, 0.68, 0.74), "energy": 0.78, "moon": Color(0.9, 0.92, 1.0), "sun": 1.15, "fog": Color(0.16, 0.18, 0.22), "density": 0.011, "back": Color(0.07, 0.08, 0.1), "weather": RegionData.Weather.NONE},
	&"snow": {"ambient": Color(0.74, 0.82, 0.94), "energy": 0.6, "moon": Color(0.9, 0.93, 1.0), "sun": 0.78, "fog": Color(0.36, 0.42, 0.5), "density": 0.011, "back": Color(0.18, 0.22, 0.28), "weather": RegionData.Weather.SNOW},
	&"coast": {"ambient": Color(0.6, 0.72, 0.78), "energy": 0.82, "moon": Color(1.0, 0.92, 0.8), "sun": 1.1, "fog": Color(0.2, 0.28, 0.32), "density": 0.008, "back": Color(0.07, 0.12, 0.15), "weather": RegionData.Weather.NONE},
	&"void": {"ambient": Color(0.7, 0.67, 0.78), "energy": 1.0, "moon": Color(0.9, 0.86, 1.0), "sun": 1.1, "fog": Color(0.12, 0.09, 0.18), "density": 0.01, "back": Color(0.05, 0.035, 0.08), "weather": RegionData.Weather.MOTES},
	&"dust": {"ambient": Color(0.7, 0.65, 0.62), "energy": 0.85, "moon": Color(1.0, 0.92, 0.8), "sun": 1.15, "fog": Color(0.27, 0.23, 0.19), "density": 0.008, "back": Color(0.13, 0.1, 0.08), "weather": RegionData.Weather.NONE},
	&"ash": {"ambient": Color(0.72, 0.67, 0.65), "energy": 0.95, "moon": Color(1.0, 0.86, 0.74), "sun": 1.2, "fog": Color(0.2, 0.14, 0.12), "density": 0.011, "back": Color(0.1, 0.06, 0.045), "weather": RegionData.Weather.ASH},
	&"grove": {"ambient": Color(0.64, 0.7, 0.63), "energy": 1.0, "moon": Color(0.97, 0.97, 0.86), "sun": 1.2, "fog": Color(0.1, 0.16, 0.12), "density": 0.012, "back": Color(0.04, 0.07, 0.05), "weather": RegionData.Weather.SPORES},
	&"star": {"ambient": Color(0.68, 0.7, 0.82), "energy": 1.0, "moon": Color(0.92, 0.93, 1.0), "sun": 1.15, "fog": Color(0.1, 0.11, 0.2), "density": 0.008, "back": Color(0.04, 0.045, 0.09), "weather": RegionData.Weather.STARS},
	&"ink": {"ambient": Color(0.72, 0.71, 0.72), "energy": 0.78, "moon": Color(1.0, 0.98, 0.94), "sun": 1.05, "fog": Color(0.3, 0.295, 0.28), "density": 0.011, "back": Color(0.16, 0.155, 0.15), "weather": RegionData.Weather.PETALS},
}


static func flat(pos: Vector2) -> Vector3:
	return Vector3(pos.x, 0, pos.y)


static func center(id: StringName) -> Vector3:
	return flat(PLACES[id].pos)


## 길목석이 선 자리.
static func stone(id: StringName) -> Vector3:
	return flat(PLACES[id].pos + PLACES[id].stone)


## 던전 입구가 있는 자리.
static func gate_of(region: StringName) -> StringName:
	for id in PLACES:
		if PLACES[id].get("region", &"") == region:
			return id
	return &""


## 길 하나를 매끈한 점들로 편다.
static func road_points(road: Array) -> PackedVector2Array:
	var knots := PackedVector2Array([PLACES[road[0]].pos])
	knots.append_array(PackedVector2Array(road[2]))
	knots.append(PLACES[road[1]].pos)
	var out := PackedVector2Array()
	for i in knots.size() - 1:
		var before := knots[maxi(0, i - 1)]
		var after := knots[mini(knots.size() - 1, i + 2)]
		for k in 6:
			out.append(knots[i].cubic_interpolate(knots[i + 1], before, after, k / 6.0))
	out.append(knots[knots.size() - 1])
	return out


## 무리가 사는 공터의 반지름.
const GLADE := 9.5

## 몬스터 무리가 사는 공터들: [자리, 지역]. 길가에 붙은 너른 땅이고, 언제나 같다.
## 지형을 구울 때와 무리를 세울 때 같은 표를 쓴다.
static func wild_spots() -> Array[Array]:
	var out: Array[Array] = []
	var paths: Array[PackedVector2Array] = []
	for road: Array in ROADS:
		paths.append(road_points(road))
	# 먼저 길마다 하나씩, 그다음 무리가 하나뿐인 지역을 채운다.
	for again in 2:
		for path in paths:
			var pick := Vector2.INF
			for share: float in [0.5, 0.4, 0.6, 0.3, 0.7] if again == 0 else [0.6, 0.72, 0.4, 0.28]:
				var index := int(path.size() * share)
				var side := (path[index + 1] - path[index - 1]).normalized().orthogonal()
				for off: float in [8.0, -8.0] if again == 0 else [11.0, -11.0]:
					var pos := path[index] + side * off
					if pick == Vector2.INF and _suits(pos, out, 26.0 if again == 0 else 20.0) and (again == 0 or out.filter(func(o: Array) -> bool: return o[1] == SPILL[biome_at(pos)]).size() < 2):
						pick = pos
			if pick != Vector2.INF:
				out.append([pick, SPILL[biome_at(pick)]])
	return out


## 길 위의 사건이 설 만한 자리: 마을과 무리에게서 떨어진 길 가장자리.
static func road_spots() -> Array[Vector2]:
	var out: Array[Vector2] = []
	var lairs := wild_spots()
	for road: Array in ROADS:
		var path := road_points(road)
		for share: float in [0.3, 0.7, 0.42, 0.58, 0.22, 0.8]:
			var at := int(path.size() * share)
			var side := (path[at + 1] - path[at - 1]).normalized().orthogonal()
			var pos := path[at] + side * 2.4
			var far := not lairs.any(func(o: Array) -> bool: return o[0].distance_to(pos) < 18.0) and not out.any(func(o: Vector2) -> bool: return o.distance_to(pos) < 16.0)
			if far and PLACES.values().all(func(p: Dictionary) -> bool: return p.pos.distance_to(pos) > p.radius + 7.0):
				out.append(pos)
				break
	return out


static func _suits(pos: Vector2, taken: Array[Array], apart: float) -> bool:
	if not RECT.grow(-20.0).has_point(pos) or pos.x < -104.0 and pos.y > -50.0 and pos.y < 50.0:
		return false
	for place: Dictionary in PLACES.values():
		if place.pos.distance_to(pos) < place.radius + (13.0 if place.kind == Kind.VILLAGE else 8.0):
			return false
	return not taken.any(func(o: Array) -> bool: return o[0].distance_to(pos) < apart)


static func biome_at(pos: Vector2) -> StringName:
	var best := INF
	var biome: StringName = &"meadow"
	for id in PLACES:
		var gap: float = PLACES[id].pos.distance_to(pos) - PLACES[id].radius
		if gap < best:
			best = gap
			biome = PLACES[id].biome
	return biome

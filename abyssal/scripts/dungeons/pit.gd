class_name Pit
extends MeshInstance3D
## 방 안에 입을 벌린 구덩이. 걸어서는 들어가지 못하고, 세게 밀린 적은 떨어진다. 화살과 마법은 그 위로 지나간다.
## 지역마다 담긴 것이 다르다. 몸이 있는 큰 적은 기어올라 온다.

## 크게 다치고 기어오르는 적이 잃는 체력.
const HURT := 0.16
## 한 번 기어오른 적은 이만큼 버틴다.
const WARY := 6.0
const SHADER := preload("res://shaders/pit.gdshader")

## look: 셰이더의 무늬, deep: 바닥에서 담긴 것까지의 깊이, light: 둘레에 비치는 빛의 세기
const TABLE := {
	&"crypt": {"look": 0, "deep": 2.7, "name": "무덤 구덩이", "fall": "추락", "splash": Color(0.55, 0.52, 0.46), "light": 0.0},
	&"frost": {"look": 1, "deep": 0.75, "name": "깨진 얼음물", "fall": "빠졌다", "splash": Color(0.6, 0.82, 0.95), "light": 0.0},
	&"sunken": {"look": 2, "deep": 0.8, "name": "깊은 물", "fall": "빠졌다", "splash": Color(0.4, 0.85, 0.8), "light": 0.5},
	&"void": {"look": 3, "deep": 2.8, "name": "공허의 틈", "fall": "추락", "splash": Color(0.62, 0.42, 0.95), "light": 0.7},
	&"ash": {"look": 4, "deep": 0.95, "name": "용암 웅덩이", "fall": "불탔다", "splash": Color(1.0, 0.5, 0.16), "light": 1.5},
	&"grove": {"look": 5, "deep": 0.8, "name": "녹이는 늪", "fall": "삼켜졌다", "splash": Color(0.62, 0.85, 0.3), "light": 0.6},
	&"origin": {"look": 6, "deep": 2.7, "name": "별의 우물", "fall": "추락", "splash": Color(1.0, 0.85, 0.55), "light": 0.8},
	&"camp": {"look": 8, "deep": 1.5, "name": "심연의 입", "fall": "추락", "splash": Color(0.55, 0.5, 0.95), "light": 1.6},
	&"ink": {"look": 7, "deep": 0.6, "name": "먹 웅덩이", "fall": "번졌다", "splash": Color(0.08, 0.08, 0.1), "light": 0.0},
}


static func style(region: StringName) -> Dictionary:
	return TABLE.get(region, TABLE[&"crypt"])


## area는 칸 단위의 네모, level은 그 방 바닥의 높이(m).
static func create(area: Rect2i, level: float, region: StringName) -> Pit:
	var pit := Pit.new()
	var kind := style(region)
	var size := Vector2(area.size) * DungeonLayout.CELL
	var plane := PlaneMesh.new()
	plane.size = size
	pit.mesh = plane
	var paint := ShaderMaterial.new()
	paint.shader = SHADER
	paint.set_shader_parameter(&"look", kind.look)
	paint.set_shader_parameter(&"half", size * 0.5)
	pit.material_override = paint
	pit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pit.set_meta(&"grounded", true)
	var middle := (Vector2(area.position) + Vector2(area.size) * 0.5 - Vector2(0.5, 0.5)) * DungeonLayout.CELL
	pit.position = Vector3(middle.x, level - kind.deep, middle.y)
	return pit


## 떨어진 자리에 이는 것.
static func splash(at: Vector3, region: StringName) -> void:
	var kind := style(region)
	Vfx.dust(at, 16, Color(kind.splash, 0.85))
	Vfx.shatter(at, kind.splash, 12)
	Sfx.play(&"lava" if region == &"ash" else &"water_burst" if region in [&"frost", &"sunken"] else &"splat" if region in [&"grove", &"ink"] else &"hit_heavy", -7.0)

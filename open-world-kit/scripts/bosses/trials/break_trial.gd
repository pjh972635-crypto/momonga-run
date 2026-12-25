extends BossTrial
## 무력화: 힘을 모으는 보스를 시간 안에 두들겨 자세를 무너뜨린다.

const TIME := 8.0
## 보스 최대 체력의 이만큼에 해당하는 타격. 자세를 흔드는 묵직한 공격은 더 크게 쳐 준다.
const NEED := 0.06

var _left := 1.0
var _floor: ShaderMaterial


func _begin() -> void:
	title = "힘을 모은다"
	advice = "두들겨 무너뜨려라. 묵직한 공격이 더 잘 통한다"
	gauge = 1.0
	center = boss.global_position * Vector3(1, 0, 1)
	_floor = floor_mark(2, color, color, 9.0)


func on_boss_hit(info: DamageInfo, dealt: float) -> void:
	_left -= dealt * (1.0 + info.poise_damage / 50.0) / (boss.max_health * NEED)
	gauge = maxf(0.0, _left)
	if _left <= 0.0:
		succeed(4.5)


func _run(_delta: float) -> void:
	_floor.set_shader_parameter(&"progress", age / TIME)
	if age >= TIME:
		fail(0.36)


func task() -> Dictionary:
	return {"hit": boss}

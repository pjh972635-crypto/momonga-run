extends RoomGimmick
## 숨 쉬는 용암: 웅덩이가 주기적으로 부풀었다 가라앉는다. 적을 밀어 넣을 수 있다.

const PERIOD := 9.0
const WARNING := 1.4
const SWELL := 4.0
const SMALL := 1.1
const BIG := 3.0

var pools: Array[LingerZone] = []
var time_left := 5.0
var _swell := 0.0
var _warned := false


func _build() -> void:
	for pos in spots(rng.randi_range(3, 4), 6.0, 0, true):
		var pool := LingerZone.place(self, &"lava", pos, SMALL, INF)
		pool.rest()
		pools.append(pool)
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.4, 0.1)
		light.light_energy = 1.6
		light.omni_range = 4.5
		light.position = pos + Vector3.UP * 0.7
		add_child(light)
	_resize(SMALL)


func _run(delta: float) -> void:
	for pool in pools:
		pool.set_physics_process(true)
	time_left -= delta
	_swell = maxf(0.0, _swell - delta)
	if not _warned and time_left <= WARNING:
		_warned = true
		Sfx.play(&"lava", -6.0)
		for pool in pools:
			Vfx.telegraph(null, pool.global_position, Vfx.GroundShape.CIRCLE, Vector2.ONE * BIG * 2.0, 360, WARNING, Color(1.0, 0.35, 0.05))
	if time_left <= 0.0:
		time_left = PERIOD
		_swell = SWELL
		_warned = false
		Sfx.play(&"lava", -2.0)
	_resize(move_toward(pools[0].radius if pools else SMALL, BIG if _swell > 0.0 else SMALL, delta * 5.0))


func _idle(delta: float) -> void:
	for pool in pools:
		pool.rest()
	_resize(move_toward(pools[0].radius if pools else SMALL, SMALL, delta * 3.0))


func _resize(size: float) -> void:
	for pool in pools:
		pool.resize(size)

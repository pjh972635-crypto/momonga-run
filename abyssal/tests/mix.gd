extends Node
## 봇이 싸우는 동안 마스터에 모인 소리의 크기를 잰다. 제한기를 지나기 전과 뒤를 견준다. 실제 속도로 돌려야 한다.

var _before := AudioEffectCapture.new()
var _after := AudioEffectCapture.new()
var _peak := [0.0, 0.0]
var _over := [0, 0]
var _sum := [0.0, 0.0]
var _count := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	AudioServer.add_bus_effect(0, _before, 0)
	AudioServer.add_bus_effect(0, _after)
	(func() -> void:
		reparent(get_tree().root)
		get_tree().root.add_child(load("res://tests/cycle.tscn").instantiate())).call_deferred()
	get_tree().create_timer(50.0, true, false, true).timeout.connect(func() -> void:
		for i in 2:
			print("MIX %s 최고 %.1f dB  평균 %.1f dB  넘친 표본 %d / %d" % [["제한 전", "제한 뒤"][i], linear_to_db(_peak[i]), 10.0 * log(_sum[i] / maxf(_count, 1.0)) / log(10.0), _over[i], _count])
		get_tree().quit())


func _process(_delta: float) -> void:
	if not Run.active:
		_before.clear_buffer()
		_after.clear_buffer()
		return
	for i in 2:
		var tap: AudioEffectCapture = [_before, _after][i]
		var frames := tap.get_buffer(tap.get_frames_available())
		for frame in frames:
			var top := maxf(absf(frame.x), absf(frame.y))
			_peak[i] = maxf(_peak[i], top)
			_over[i] += int(top > 1.0)
			_sum[i] += frame.x * frame.x
		if i == 0:
			_count += frames.size()

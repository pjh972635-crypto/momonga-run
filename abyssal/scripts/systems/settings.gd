extends Node
## 화면/소리/조작 설정. user://settings.cfg에 보관한다.

signal changed()

const PATH := "user://settings.cfg"
const QUALITY_NAMES: Array[String] = ["낮음", "보통", "높음"]
const DEFAULT := {"master": 0.8, "music": 0.7, "sfx": 0.9, "fullscreen": false, "vsync": true, "quality": 2, "shake": 1.0, "touch_size": 1.0, "vibrate": true, "fps_cap": 60, "auto_scale": true, "show_fps": false,
	"resolution": 1, "ui_scale": 1.0, "effects": 1.0, "ink": 0.8, "numbers": 0, "enemy_bars": 0, "auto_pickup": true, "auto_equip": 1, "auto_dismantle": 0}
const RESOLUTIONS: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440)]
const FPS_CAPS: Array[int] = [30, 60, 120]
## 휴대폰 화면은 작으므로 UI를 이만큼 키운다.
const TOUCH_UI_SCALE := 1.5
const MIN_SCALE := 0.5
## 3D를 이보다 적은 줄로 그리면 얼굴과 글자가 뭉개진다. 품질마다의 바닥과, 느릴 때 물러설 수 있는 끝이다.
const FLOOR_LINES: Array[float] = [600.0, 720.0, 900.0]
const LAST_LINES := 420.0
const EASE := 0.88

var values := DEFAULT.duplicate()
var keys := {}
## 프레임이 모자랄 때 3D 해상도에 곱하는 값. 설정을 바꾸면 1로 돌아간다.
var relief := 1.0

var _slow_time := 0.0
var _fast_time := 0.0
## 되돌렸다가 다시 느려진 횟수. 두 번이면 그 기기의 한계로 여기고 더 올리지 않는다.
var _setbacks := 0
var _raised := false


func _ready() -> void:
	if OS.has_feature("web"):
		values.quality = 1
	if Controls.touch:
		values.quality = 0 if OS.has_feature("web") else 1
	for bus in ["Music", "Sfx"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	var config := ConfigFile.new()
	if config.load(PATH) == OK:
		for key: String in DEFAULT:
			var value: Variant = config.get_value("settings", key, DEFAULT[key])
			if typeof(value) == typeof(DEFAULT[key]):
				values[key] = value
		for action in Controls.REBINDABLE:
			var code: Variant = config.get_value("keys", action, 0)
			if code is int and code > 0:
				keys[action] = code
				Controls.rebind(action, code)
	get_window().size_changed.connect(_apply_scale)
	apply()
	if values.resolution != DEFAULT.resolution:
		_resize_window()


func put(key: String, value: Variant) -> void:
	values[key] = value
	relief = 1.0
	_setbacks = 0
	_raised = false
	apply()
	if key in ["resolution", "fullscreen"]:
		_resize_window()
	save()


func bind_key(action: StringName, code: int) -> void:
	# 같은 키를 쓰던 다른 동작과는 서로 바꾼다.
	var previous := Controls.key_of(action)
	for other in Controls.REBINDABLE:
		if other != action and Controls.key_of(other) == code:
			keys[other] = previous
			Controls.rebind(other, previous)
	keys[action] = code
	Controls.rebind(action, code)
	save()
	changed.emit()


func reset_keys() -> void:
	keys.clear()
	for action in Controls.REBINDABLE:
		Controls.rebind(action, Controls.DEFAULTS[action][0])
	save()
	changed.emit()


func save() -> void:
	var config := ConfigFile.new()
	for key: String in values:
		config.set_value("settings", key, values[key])
	for action: StringName in keys:
		config.set_value("keys", action, keys[action])
	config.save(PATH)


func apply() -> void:
	_volume("Master", values.master)
	_volume("Music", values.music)
	_volume("Sfx", values.sfx)
	if Controls.touch:
		if not OS.has_feature("web"):
			Engine.max_fps = values.fps_cap
	elif DisplayServer.get_name() != "headless":
		var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if values.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if (DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN) != values.fullscreen:
			DisplayServer.window_set_mode(mode)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if values.vsync else DisplayServer.VSYNC_DISABLED)
	get_window().content_scale_factor = (TOUCH_UI_SCALE if Controls.touch else 1.0) * values.ui_scale
	var view := get_viewport()
	view.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][values.quality]
	_apply_scale()
	changed.emit()


func _resize_window() -> void:
	if values.fullscreen or Controls.touch or OS.has_feature("web") or DisplayServer.get_name() == "headless":
		return
	var area := DisplayServer.screen_get_usable_rect()
	var wanted: Vector2i = RESOLUTIONS[clampi(values.resolution, 0, RESOLUTIONS.size() - 1)].min(area.size)
	DisplayServer.window_set_size(wanted)
	DisplayServer.window_set_position(area.position + (area.size - wanted) / 2)


func _apply_scale() -> void:
	# 휴대폰은 화소가 촘촘해 3D를 조금 낮게 그려도 차이가 작다. UI는 항상 원래 해상도다.
	var steps: Array = [0.6, 0.75, 1.0] if Controls.touch else [0.77, 1.0, 1.0]
	get_viewport().scaling_3d_scale = scale_for(steps[values.quality], float(get_window().size.y))


## 화면의 줄 수에 맞춘 3D 배율. 화소가 성긴 화면에서는 덜 낮춘다.
func scale_for(wanted: float, lines: float) -> float:
	var least := minf(1.0, FLOOR_LINES[values.quality] / maxf(lines, 1.0))
	return clampf(maxf(wanted, least) * relief, minf(1.0, maxf(MIN_SCALE * 0.7, LAST_LINES / maxf(lines, 1.0))), 1.0)


## 기기 성능을 미리 알 수 없으므로, 3초 넘게 목표의 80%를 못 내면 3D 해상도를 한 단계 낮춘다.
## 불러오는 동안의 버벅임으로 낮아졌을 수 있으니, 한동안 매끄러우면 한 단계 되돌려 본다.
func _process(delta: float) -> void:
	if not (Controls.touch or OS.has_feature("web")) or not values.auto_scale or get_tree().paused or Router.busy:
		_slow_time = 0.0
		_fast_time = 0.0
		return
	judge(Engine.get_frames_per_second(), delta)


func judge(frames: float, delta: float) -> void:
	_slow_time = _slow_time + delta if frames < values.fps_cap * 0.8 else 0.0
	_fast_time = _fast_time + delta if frames >= values.fps_cap * 0.93 else 0.0
	if _slow_time > 3.0:
		_slow_time = 0.0
		if _raised:
			_setbacks += 1
			_raised = false
		var before := get_viewport().scaling_3d_scale
		relief *= EASE
		_apply_scale()
		if is_equal_approx(before, get_viewport().scaling_3d_scale):
			relief /= EASE
	elif _fast_time > 12.0 and relief < 1.0 and _setbacks < 2:
		_fast_time = 0.0
		_raised = true
		relief = minf(1.0, relief / EASE)
		_apply_scale()


## 모바일 렌더러에는 SSAO가 없다.
func can_ssao() -> bool:
	return RenderingServer.get_current_rendering_method() == "forward_plus"


## 웹의 호환 렌더러는 같은 조명을 더 밝게 그리고, 그림자 조명이 있으면 차이가 커진다. 다른 렌더러와 어둡기를 맞춘다.
func match_brightness(environment: Environment, exposure: float) -> void:
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		environment.tonemap_exposure = exposure


## 호환 렌더러는 그림자 있는 점광원마다 불꽃 같은 가산 효과를 한 번 더 그려 네모난 얼룩이 생긴다.
func can_point_shadow() -> bool:
	return RenderingServer.get_current_rendering_method() != "gl_compatibility"


func vibrate(milliseconds: int) -> void:
	if Controls.touch and values.vibrate:
		Input.vibrate_handheld(milliseconds)


func _volume(bus: String, linear: float) -> void:
	var index := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(linear, 0.0001)))
	AudioServer.set_bus_mute(index, linear <= 0.001)

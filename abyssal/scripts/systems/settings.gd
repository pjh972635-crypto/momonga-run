extends Node
## 화면/소리/조작 설정. user://settings.cfg에 보관한다.

signal changed()

const PATH := "user://settings.cfg"
const QUALITY_NAMES: Array[String] = ["낮음", "보통", "높음"]
const DEFAULT := {"master": 0.8, "music": 0.7, "sfx": 0.9, "fullscreen": false, "vsync": true, "quality": 2, "shake": 1.0}

var values := DEFAULT.duplicate()
var keys := {}


func _ready() -> void:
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
	apply()


func put(key: String, value: Variant) -> void:
	values[key] = value
	apply()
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
	if DisplayServer.get_name() != "headless":
		var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if values.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if (DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN) != values.fullscreen:
			DisplayServer.window_set_mode(mode)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if values.vsync else DisplayServer.VSYNC_DISABLED)
	var view := get_viewport()
	view.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][values.quality]
	view.scaling_3d_scale = 0.77 if values.quality == 0 else 1.0
	changed.emit()


func _volume(bus: String, linear: float) -> void:
	var index := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(linear, 0.0001)))
	AudioServer.set_bus_mute(index, linear <= 0.001)

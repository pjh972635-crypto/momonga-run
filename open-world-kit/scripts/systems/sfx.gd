extends Node
## 효과음 풀과 배경음악 크로스페이드.

const VOICES := 20
const MIN_REPEAT := 0.035

var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _streams: Dictionary[StringName, AudioStream] = {}
var _last_played: Dictionary[StringName, float] = {}
var _music: Dictionary[StringName, AudioStreamPlayer] = {}
var _current_music: StringName = &""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in VOICES:
		var voice := AudioStreamPlayer.new()
		voice.bus = &"Sfx"
		add_child(voice)
		_voices.append(voice)
	# 여러 소리가 한꺼번에 겹쳐도 깨지지 않게 막는다.
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = -0.5
	limiter.release = 0.12
	AudioServer.add_bus_effect(0, limiter)


func play(sound: StringName, volume_db := 0.0, pitch_jitter := 0.08) -> void:
	if sound == &"":
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_played.get(sound, -1.0) < MIN_REPEAT:
		return
	_last_played[sound] = now
	if not _streams.has(sound):
		_streams[sound] = load("res://audio/%s.wav" % sound)
	var voice := _voices[_next]
	_next = (_next + 1) % VOICES
	voice.stream = _streams[sound]
	voice.volume_db = volume_db
	voice.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	voice.play()


func music(track: StringName, fade := 1.5) -> void:
	if track == _current_music:
		return
	if _music.has(_current_music):
		var old := _music[_current_music]
		var out := create_tween()
		out.tween_property(old, "volume_db", -60.0, fade)
		out.tween_callback(old.stop)
	_current_music = track
	if track == &"":
		return
	if not _music.has(track):
		var player := AudioStreamPlayer.new()
		var stream: AudioStreamOggVorbis = load("res://audio/%s.ogg" % track)
		stream.loop = true
		player.stream = stream
		player.bus = &"Music"
		add_child(player)
		_music[track] = player
	var current := _music[track]
	current.volume_db = -40.0
	current.play()
	create_tween().tween_property(current, "volume_db", -6.0 if Controls.touch else -9.0, fade)

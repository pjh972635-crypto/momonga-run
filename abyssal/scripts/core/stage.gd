class_name Stage
extends Node3D
## 던전과 야영지가 공유하는 무대: 플레이어, 카메라, UI, 타격 피드백.

const PLAYER_SCENE := preload("res://scenes/player.tscn")

var layout: DungeonLayout
var player: Player
var weather: RegionWeather
var companion: Companion

@onready var dungeon: DungeonBuilder = $Dungeon
@onready var camera_rig: CameraRig = $CameraRig
@onready var ui: GameUi = $UI


func _ready() -> void:
	_build()
	_bake()
	player = PLAYER_SCENE.instantiate()
	if Run.daily == "" or not Run.active:
		Profile.take_back()
	player.class_data = Database.player_class(Profile.class_id)
	player.position = _start_position()
	add_child(player)
	camera_rig.target = player
	camera_rig.snap()
	ui.bind(player)
	var story := StoryData.of(Profile.class_id)
	if story:
		companion = Companion.create(story, Profile.class_id, player, ui.hud.subtitles)
		add_child(companion)
	Events.hit_landed.connect(_on_hit)
	Settings.changed.connect(_apply_quality)
	_apply_region()
	Settings.match_brightness($Environment.environment, dungeon.region.web_exposure)
	_apply_quality()
	_populate()


# --- 하위 클래스가 재정의 ---

func _build() -> void:
	pass


func _bake() -> void:
	dungeon.bake()


## 던전이 속한 지역의 하늘, 안개, 빛, 날씨.
func _apply_region() -> void:
	var region := dungeon.region
	# 여러 무대가 같은 리소스를 나눠 쓰지 않게 복제한다.
	var environment: Environment = $Environment.environment.duplicate()
	$Environment.environment = environment
	environment.background_color = region.background
	environment.ambient_light_color = region.ambient_color
	environment.ambient_light_energy = region.ambient_energy
	environment.fog_light_color = region.fog_color
	environment.fog_density = region.fog_density
	$Moon.light_color = region.moon_color
	$Moon.light_energy = region.moon_energy
	set_weather(region.weather)


func set_weather(kind: RegionData.Weather) -> void:
	if is_instance_valid(weather):
		weather.queue_free()
	weather = RegionWeather.create(kind, player)
	if weather:
		add_child(weather)


func _start_position() -> Vector3:
	return Vector3.ZERO


func _populate() -> void:
	pass


func _apply_quality() -> void:
	var environment: Environment = $Environment.environment
	environment.ssao_enabled = Settings.values.quality >= 1 and Settings.can_ssao()
	environment.glow_enabled = Settings.values.quality >= 1
	$Moon.shadow_enabled = Settings.values.quality >= 1


func _on_hit(info: DamageInfo, target: Combatant, result: int, _dealt: float) -> void:
	match result:
		DamageInfo.Result.HIT:
			var by_player := info.source == player
			var color := Color(1.0, 0.8, 0.45) if by_player else Color(1.0, 0.25, 0.2)
			Vfx.hit(info.hit_position, info.direction, info.is_crit, color)
			Sfx.play(&"hit_heavy" if info.is_crit or info.poise_damage >= 30.0 else &"hit", -3.0)
			Events.camera_shake.emit(info.shake if by_player else maxf(0.35, info.shake) if target == player else 0.0)
		DamageInfo.Result.BLOCKED:
			Vfx.hit(info.hit_position - info.direction * 0.6, -info.direction, false, Color(0.75, 0.8, 0.9))
			Sfx.play(&"block", -3.0)
			Events.camera_shake.emit(0.15)
		DamageInfo.Result.PARRIED:
			Vfx.hit(target.global_position + Vector3.UP - info.direction * 0.7, -info.direction, true, Color(0.45, 0.8, 1.0))
			Sfx.play(&"parry", 0.0)
			Events.camera_shake.emit(0.35)

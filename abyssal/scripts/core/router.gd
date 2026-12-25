extends CanvasLayer
## 화면 전환. 검은 화면으로 덮은 뒤 씬을 바꾼다.

const MENU := "res://scenes/main_menu.tscn"
const DUNGEON := "res://scenes/dungeon.tscn"
const ENDLESS := "res://scenes/endless.tscn"
const DESCENT := "res://scenes/descent.tscn"
const HUB := "res://scenes/hub.tscn"
const PROLOGUE := "res://scenes/prologue.tscn"

const TIPS: Array[String] = [
	"뽑은 세 장의 색이 모두 같으면 셋을 모두 가진다. 한 장만 다시 굴려 색을 맞출 수도 있다.",
	"두 계열의 능력을 두 개씩 모으면 융합 시너지가 깨어난다.",
	"한 계열을 여섯 개 모으면 극의에 올라 보너스가 두 배가 된다.",
	"주사위가 있으면 한 장을 공짜로 다시 굴린다. 탐험마다 둘이다.",
	"붉은 바닥이 다 차오르는 순간 공격이 닿는다. 그 직전에 구르면 충분하다.",
	"환경의 위험은 적에게도 통한다. 분출구나 용암으로 적을 꾀어 보자.",
	"쓰러져도 장비와 재료는 남는다. 금화만 절반을 잃는다.",
	"같은 갈래의 능력을 모으면 빌드가 완성되어 새 힘이 깨어난다.",
	"벽에 금이 가 있으면 두드려 보자. 숨은 방이 있을지 모른다.",
	"대장간에서 재료로 승급하면 같은 장비의 등급이 오른다.",
	"왕은 체력이 줄어들수록 새로운 기술을 꺼낸다.",
	"얼어붙은 적을 불로 치면 융해가 일어나 크게 다친다.",
	"난이도는 야영지의 옛길에서 언제든 바꿀 수 있다.",
	"문 위에는 다음 싸움의 보상이 적혀 있다. 안개 낀 문은 무엇이 나올지 모르는 대신 두 배로 준다.",
	"떠나기 전에 심연에 낚싯줄을 드리워 보자. 건진 것은 다음 판의 첫머리에 풀린다.",
	"전설이 열 번 내리 나오지 않으면 다음 뽑기에는 반드시 한 장 나온다.",
	"내기에 이긴 카드는 한 등급 오르고, 지면 셋이 모두 부서진다. 확률은 걸기 전에 적혀 있다.",
	"다섯 걸음마다 주인이 지킨다. 그 앞에서는 샘이나 뽑기의 문이 든든하다.",
	"잠근 장비는 한꺼번에 분해해도 사라지지 않는다.",
]

var busy := false

## 불러오는 동안 까만 화면 가운데에 뜨는 글.
var _card := VBoxContainer.new()
var _title: Label
var _tip: Label

var _shade := ColorRect.new()


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_shade.color = Color(0, 0, 0, 0)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card.alignment = BoxContainer.ALIGNMENT_CENTER
	_card.add_theme_constant_override(&"separation", 16)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.modulate.a = 0.0
	add_child(_card)
	_title = UiStyle.label("", UiStyle.HEAD_FONT, 44, UiStyle.GOLD)
	_card.add_child(_title)
	_tip = UiStyle.label("", UiStyle.BODY_FONT, 21, UiStyle.TEXT_DIM.lightened(0.2))
	_card.add_child(_tip)


## 장면은 그대로 두고, 화면을 가린 사이에 무대만 바꾼다.
func veil(title: String, note: String, work: Callable, fade := 0.3) -> void:
	if busy:
		return
	busy = true
	_title.text = title
	_tip.text = note
	var tween := create_tween().set_parallel()
	tween.tween_property(_shade, "color:a", 1.0, fade)
	tween.tween_property(_card, "modulate:a", 1.0, fade)
	await tween.finished
	await get_tree().process_frame
	work.call()
	# 길찾기 지도는 물리 틱이 지나야 바뀐다.
	for i in 3:
		await get_tree().physics_frame
	await get_tree().create_timer(0.35).timeout
	busy = false
	var out := create_tween().set_parallel()
	out.tween_property(_shade, "color:a", 0.0, fade * 1.4)
	out.tween_property(_card, "modulate:a", 0.0, fade)


func go(scene: String, fade := 0.35) -> void:
	if busy:
		return
	busy = true
	_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	var tween := create_tween()
	tween.tween_property(_shade, "color:a", 1.0, fade)
	var place := scene in [DUNGEON, ENDLESS, DESCENT, PROLOGUE]
	if place:
		var tale := scene == PROLOGUE
		_title.text = PrologueStage.SETS[Profile.class_id].name if tale else Run.region().display_name
		_tip.text = "%s   %s" % [StoryData.of(Profile.class_id).hero, StoryData.of(Profile.class_id).epithet] if tale else TIPS.pick_random()
		tween.parallel().tween_property(_card, "modulate:a", 1.0, fade)
	if scene != DUNGEON and not (scene == DESCENT and Coop.wants_run()):
		Coop.went("hub" if scene == HUB else "away")
	await tween.finished
	# 장면을 읽는 동안에는 화면이 멈춘다. 글이 먼저 그려지게 한다.
	await get_tree().process_frame
	await get_tree().process_frame
	Engine.time_scale = 1.0
	get_tree().paused = false
	get_tree().change_scene_to_file(scene)
	await get_tree().scene_changed
	await get_tree().process_frame
	var stage := get_tree().current_scene as Stage
	if stage and stage.player:
		await Vfx.warm_up(stage.player.global_position, stage.player.class_data)
	if Coop.is_on() and not Coop.together:
		_tip.text = "동료가 도착하기를 기다린다"
		await Coop.gather()
	busy = false
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var out := create_tween().set_parallel()
	out.tween_property(_shade, "color:a", 0.0, fade * 1.4)
	out.tween_property(_card, "modulate:a", 0.0, fade)

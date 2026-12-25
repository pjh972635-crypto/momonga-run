extends Node
## 직업마다의 첫 이야기를 처음부터 끝까지 진행한다. CLASSES="knight mage", OUT=사진 폴더

var _passed := 0
var _failed := 0


func check(label: String, ok: bool, detail: Variant = "") -> void:
	if ok:
		_passed += 1
		print("  ok    ", label)
	else:
		_failed += 1
		print("  FAIL  ", label, "  ", detail)


func _ready() -> void:
	Profile.path = "user://test_prologue_%s.json" % OS.get_environment("CLASSES").replace(",", " ").replace(" ", "_")
	(func() -> void:
		get_tree().current_scene = null
		reparent(get_tree().root)
		_run()).call_deferred()


func _talking(stage: Stage) -> bool:
	return stage.ui.is_open() and stage.ui.modal is TalkMenu


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(tag: String) -> void:
	if OS.has_environment("OUT"):
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/pro_%s.jpg" % [OS.get_environment("OUT"), tag], 0.9)


## 대화를 끝까지 넘긴다. 고를 것이 나오면 첫 번째를 고른다. 고른 수를 돌려준다.
func _read(stage: Stage) -> int:
	var menu := stage.ui.modal as TalkMenu
	var chosen := 0
	var limit := 200
	while is_instance_valid(menu) and not menu.is_queued_for_deletion() and limit > 0:
		limit -= 1
		if menu.is_waiting():
			menu.choose(menu.line().options[0])
			chosen += 1
		else:
			menu.next()
		await get_tree().process_frame
	return chosen


func _until(test: Callable, seconds := 12.0) -> bool:
	var left := seconds * 60.0
	while left > 0.0 and not test.call():
		left -= 1.0
		await get_tree().physics_frame
	return test.call()


func _run() -> void:
	for id in OS.get_environment("CLASSES").replace(",", " ").split(" ", false):
		await _play(StringName(id))
	print("TESTS passed=%d failed=%d" % [_passed, _failed])
	get_tree().quit(1 if _failed else 0)


func _play(id: StringName) -> void:
	print("[%s]" % id)
	Profile.reset(id)
	var runs := Profile.runs
	get_tree().change_scene_to_file(Router.PROLOGUE)
	await get_tree().scene_changed
	var stage := get_tree().current_scene as PrologueStage
	check("이야기의 무대가 선다", stage != null and stage.layout.rooms.size() == 3)
	check("첫 대화가 열린다", await _until(func() -> bool: return _talking(stage), 3.0))
	await _wait(0.4)
	for i in 3:
		stage.ui.modal.next()
	await _wait(0.5)
	await _shot("%s_talk" % id)
	stage.ui.modal.next()
	stage.ui.modal.next()
	await _wait(0.9)
	await _shot("%s_talk2" % id)
	await _read(stage)
	check("대화가 끝나면 안내가 붙는다", is_instance_valid(stage.ui.hud.coach) and stage.ui.hud.subtitles.is_talking())
	await _wait(2.6)
	await _shot("%s_start" % id)
	var shards := Profile.shards
	stage.player.global_position = stage.memento + Vector3(1.2, 0, 0)
	check("물건을 살펴보면 추억이 나온다", await _until(func() -> bool: return _talking(stage), 3.0) and Profile.shards > shards)
	await _read(stage)
	for index in [1, 2]:
		var combat := stage.combat_rooms[index]
		stage.player.global_position = combat.room.center()
		check("%d번째 싸움이 시작된다" % index, await _until(func() -> bool: return stage.in_combat))
		if index == 1:
			check("싸움 중에는 자막으로 말한다", stage.ui.hud.subtitles.is_talking() and not stage.ui.is_open())
			var foe := combat.members()[0]
			check("적이 새 모험가에게 알맞다", foe.max_health < 70.0, foe.max_health)
		await _wait(1.2)
		await _shot("%s_fight%d" % [id, index])
		var ended := await _until(func() -> bool:
			stage.player.health = stage.player.max_health
			for enemy: Enemy in combat.members():
				if not enemy.is_dead:
					enemy.collapse()
			return stage.cleared.has(index), 20.0)
		check("%d번째 싸움이 끝난다" % index, ended)
	check("마지막 대화가 열린다", await _until(func() -> bool: return _talking(stage), 5.0))
	check("마음을 고른다", await _read(stage) == 1 and Profile.mind() != 0)
	check("심연의 문이 열린다", stage.way_out != null)
	stage.player.global_position = stage.way_out.global_position
	check("야영지에 닿는다", await _until(func() -> bool: return get_tree().current_scene is CampStage and not Router.busy, 12.0))
	var hub := get_tree().current_scene as CampStage
	check("탐험으로 세지 않는다", Profile.runs == runs and Profile.history.is_empty() and Profile.has_seen("prologue") and not Run.active)
	check("야영지에서 이야기가 이어진다", await _until(func() -> bool: return _talking(hub), 4.0))
	await _wait(0.3)
	await _shot("%s_camp" % id)
	await _read(hub)

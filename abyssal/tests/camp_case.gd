extends Node
## 야영지와 내려가는 길을 보는 시험들의 바탕. 물려받아 _run을 채운다.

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
	process_mode = Node.PROCESS_MODE_ALWAYS
	var mark := (get_script() as Script).resource_path.get_file().get_basename()
	Profile.path = "user://test_%s_%s.json" % [mark, "_".join([OS.get_environment("CLASSES"), OS.get_environment("PART")]).replace(",", "_")]
	for leftover: String in ["", ".bak", ".v1", ".v2"]:
		if FileAccess.file_exists(Profile.path + leftover):
			DirAccess.remove_absolute(Profile.path + leftover)
	Profile.reset(&"knight")
	Settings.values.auto_dismantle = 0
	(func() -> void:
		get_tree().current_scene = null
		reparent(get_tree().root)
		await _run()
		print("TESTS passed=%d failed=%d" % [_passed, _failed])
		get_tree().quit(1 if _failed else 0)).call_deferred()


func _run() -> void:
	pass


func _classes() -> PackedStringArray:
	return OS.get_environment("CLASSES").replace(",", " ").split(" ", false)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _until(test: Callable, limit := 8.0) -> bool:
	var left := limit
	while left > 0.0:
		if test.call():
			return true
		left -= get_process_delta_time()
		await get_tree().process_frame
	return false


func _go(scene: String) -> Stage:
	get_tree().paused = false
	get_tree().change_scene_to_file(scene)
	await get_tree().scene_changed
	await _wait(0.4)
	return get_tree().current_scene


## 첫 이야기를 마친 사람으로 야영지에 선다.
func _camp() -> CampStage:
	for scene in ["prologue", "world"]:
		Profile.see(scene)
	return await _go(Router.HUB) as CampStage


func _descent(step: int, run_seed: int) -> DescentStage:
	Run.region_id = Run.DESCENT
	DungeonStage.forced_seed = run_seed
	DescentStage.first_step = step
	DescentStage.forced_destiny = &"none"
	var stage := await _go(Router.DESCENT) as DescentStage
	# 첫머리의 공짜 뽑기는 접어 둔다.
	await _until(func() -> bool: return stage.ui.is_open(), 1.5)
	if stage.ui.is_open():
		stage.ui.modal.close()
	await _until(func() -> bool: return not Router.busy, 5.0)
	return stage


func _put(stage: Stage, pos: Vector3) -> void:
	stage.player.global_position = pos
	stage.player.reset_physics_interpolation()
	stage.camera_rig.snap()


## 대화를 끝까지 넘긴다. last는 마지막에 고를 답의 차례이고, -1이면 맨 뒤의 것이다.
func _answer_all(stage: Stage, last := -1) -> void:
	var menu := stage.ui.modal as TalkMenu
	for i in 400:
		if not is_instance_valid(menu) or menu.is_queued_for_deletion() or stage.ui.modal != menu:
			return
		if menu.is_waiting():
			var entry := menu.line() if menu._index < menu.lines.size() else {}
			if entry.get("options", []):
				menu.choose(entry.options[0])
			else:
				var buttons := menu._options.get_children()
				(buttons[last if last >= 0 else buttons.size() - 1] as Button).pressed.emit()
		else:
			menu.next()
		await get_tree().process_frame


func _win(count: int, class_id := Profile.class_id) -> void:
	var seen: Dictionary = Profile.story.get_or_add(String(class_id), {})
	var regions := RegionData.ordered()
	for i in regions.size():
		seen["%s.won" % regions[i].id] = 1 if i < count else 0
		seen["%s.after" % regions[i].id] = 1

extends "res://tests/world_tests.gd"
## 던전에 남은 흔적: 지역마다 하나씩, 방을 비운 뒤에 열리고, 고른 답에 따라 돌려받는다. SHOT=폴더 이면 사진도 남긴다.


func _run() -> void:
	var classes := Database.table("classes").keys()
	var shot := OS.get_environment("SHOT")
	var only := OS.get_environment("REGIONS").split(",", false)
	var bad: PackedStringArray = []
	var number := 0
	for region in RegionData.ordered():
		number += 1
		if only and not only.has(String(region.id)):
			continue
		var id: StringName = classes[number % classes.size()]
		Profile.reset(id)
		Profile.coached = true
		Run.region_id = region.id
		get_tree().change_scene_to_file(Router.DUNGEON)
		await get_tree().scene_changed
		await _wait(0.4)
		var stage := get_tree().current_scene as DungeonStage
		var mark := stage.trace
		if mark == null:
			bad.append("%s 없음" % region.id)
			continue
		var combat: CombatRoom = stage.combat_rooms[mark.room.id]
		combat.process_mode = Node.PROCESS_MODE_DISABLED
		stage._enter_chunk(mark.room.id)
		stage.player.global_position = mark.global_position + Vector3(0.9, 0, 0.9)
		await _wait(0.4)
		if stage.ui.is_open():
			bad.append("%s 비우기 전에 열림" % region.id)
		stage.cleared[mark.room.id] = true
		stage.in_combat = false
		stage.player.health = 20.0
		await _wait(0.4)
		if not stage.ui.modal is TalkMenu:
			bad.append("%s 열리지 않음" % region.id)
			continue
		if shot:
			stage.ui.modal.hide()
			stage.camera_rig.snap()
			await _wait(0.5)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/trace_%s.jpg" % [shot, region.id])
			stage.ui.modal.show()
		var menu := stage.ui.modal as TalkMenu
		var dark := number % 2 == 0
		for i in 200:
			if not is_instance_valid(menu) or menu.is_queued_for_deletion():
				break
			if menu.is_waiting() and menu.line().get("options", []):
				menu.choose(menu.line().options[1 if dark else 0])
			elif menu.is_waiting():
				menu._done()
			else:
				menu.next()
			await get_tree().process_frame
		await _wait(0.1)
		if not Profile.has_seen("%s.trace" % region.id) or not mark.used:
			bad.append("%s 끝나지 않음" % region.id)
		elif dark != stage.player.buffs.has(&"trace") or dark == (stage.player.health > 40.0) or Profile.mind() != (-1 if dark else 1):
			bad.append("%s 보답 %s %s %d" % [region.id, stage.player.buffs.keys(), stage.player.health, Profile.mind()])
		# 돌파한 뒤에는 남아 있지 않다.
		if number == 1:
			Profile.see("%s.won" % region.id)
			get_tree().change_scene_to_file(Router.DUNGEON)
			await get_tree().scene_changed
			await _wait(0.3)
			if (get_tree().current_scene as DungeonStage).trace != null:
				bad.append("돌파한 뒤에도 남음")
	check("지역마다의 흔적이 열리고 보답한다", bad.is_empty(), bad)
	print("TESTS passed=%d failed=%d" % [_passed, _failed])
	get_tree().quit(1 if _failed else 0)

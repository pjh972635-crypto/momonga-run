extends "res://tests/camp_case.gd"
## 그늘의 문: 언제 서는가, 문 너머의 만남과 싸움과 마지막 이야기. CLASSES="knight mage"
## 봇이 끝까지 겨루는 것은 descent_run SHADE=1 이 본다.


func _run() -> void:
	_plan()
	for id in _classes():
		await _tale(StringName(id))


func _ripe(id: StringName) -> void:
	Profile.reset(id)
	Profile.coached = true
	for scene in ["prologue", "world", "trail.1", "trail.2", "trail.3"]:
		Profile.see(scene)


func _plan() -> void:
	print("[언제 서는가]")
	Profile.reset(&"knight")
	Profile.coached = true
	var none := 0
	for run_seed in 200:
		for step in range(1, 21):
			none += int(Foil.waits_at(step, run_seed) != &"")
	check("처음 내려가는 이에게는 서지 않는다", none == 0, none)
	Profile.descent["knight"] = {"runs": 6}
	var met := {}
	var steps := {}
	for run_seed in 1000:
		for step in range(1, 21):
			var who := Foil.waits_at(step, run_seed)
			if who:
				met[who] = met.get(who, 0) + 1
				steps[step] = true
	var total: int = met.values().reduce(func(sum: int, n: int) -> int: return sum + n, 0)
	check("익숙해지면 열에 넷은 남의 그늘을 만난다", total > 340 and total < 460 and met.size() == 9 and not met.has(&"knight"), met)
	check("주인이 있는 걸음에는 서지 않는다", not steps.keys().any(func(s: int) -> bool: return DescentPlan.is_lord(s)), steps.keys())
	_ripe(&"knight")
	var twice := range(200).map(func(s: int) -> int: return range(1, 21).filter(func(step: int) -> bool: return Foil.waits_at(step, s) == &"knight").size())
	check("하루 셋을 되짚으면 자기 그늘이 판마다 두 번 기다린다", twice.min() == 2 and twice.max() == 2, [twice.min(), twice.max()])
	Profile.see("foil.won")
	check("보내 주면 다시 오지 않는다", range(100).all(func(s: int) -> bool: return range(1, 21).all(func(step: int) -> bool: return Foil.waits_at(step, s) != &"knight")))
	var door := Doors.offer(8, 5, true).filter(func(d: Dictionary) -> bool: return d.id == &"shade")
	check("문 셋 가운데 하나가 그늘의 문이다", door.size() == 1 and Doors.offer(8, 5, true).size() == Doors.offer(8, 5, false).size())


func _talking(stage: Stage) -> bool:
	return stage.ui.is_open() and stage.ui.modal is TalkMenu


func _tale(id: StringName) -> void:
	print("[%s의 그늘]" % id)
	_ripe(id)
	var run_seed := 5
	var step: int = range(6, 16).filter(func(s: int) -> bool: return Foil.waits_at(s, run_seed) == id)[0]
	var stage := await _descent(step - 1, run_seed)
	# 앞의 싸움을 이긴 것으로 하고, 문 가운데 그늘의 문을 고른다.
	stage.wave = step - 1
	stage._show_doors()
	await get_tree().process_frame
	var door: Array = stage.doors.filter(func(d: FateDoor) -> bool: return d.id == &"shade")
	check("%s: 그늘의 문이 선다" % id, door.size() == 1)
	if door.is_empty():
		return
	stage._choose(door[0])
	await _until(func() -> bool: return is_instance_valid(stage.foil) and stage.ui.is_open(), 8.0)
	var foil := stage.foil
	check("%s: 문 너머에 서서 말을 건다" % id, foil != null and foil.is_mine() and _talking(stage) and (stage.ui.modal as TalkMenu).lines.size() >= 5, [foil, stage.ui.modal.get_script().resource_path if stage.ui.modal else "", stage.wave, stage.door, Router.busy, stage._falling])
	if foil == null:
		return
	if OS.get_environment("SHOT"):
		(stage.ui.modal as TalkMenu).next()
		await _wait(0.5)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/foil_%s.jpg" % [OS.get_environment("SHOT"), id])
	await get_tree().process_frame
	check("%s: 말하는 동안에는 싸우지 않는다" % id, not is_instance_valid(foil.enemy))
	await _answer_all(stage)
	check("%s: 말이 끝나면 겨룬다" % id, await _until(func() -> bool: return is_instance_valid(foil.enemy), 9.0) and Profile.has_seen("foil.meet") and get_tree().get_nodes_in_group(&"enemies").size() == 1, get_tree().get_nodes_in_group(&"enemies").size())
	var enemy := foil.enemy
	stage.player.safe = true
	await _wait(1.0)
	check("%s: 몸을 얻으면 선 그림자는 사라진다" % id, not foil._figure.visible and enemy.max_health > Foil.HEALTH * 0.9, enemy.max_health)
	enemy.health = enemy.max_health * 0.45
	await _wait(0.3)
	check("%s: 반쯤 무너지면 흔들리며 말한다" % id, enemy.phase == 1 and stage.ui.hud.subtitles.is_talking())
	var shards := Profile.shards
	var before := StoryData.resolve()
	var gifts: int = Run.fortune.free
	enemy.collapse()
	# 이긴 자리에서 뽑기판이 먼저 열릴 수 있다. 접으면 이야기가 이어진다.
	await _until(func() -> bool: return stage.ui.is_open(), 6.0)
	if stage.ui.modal is DrawMenu:
		stage.ui.modal.close()
		stage._choose(stage.doors[0])
	check("%s: 이기면 마지막 이야기가 열린다" % id, await _until(func() -> bool: return _talking(stage), 10.0) and Profile.has_seen("foil.won"), [stage.ui.is_open(), stage.in_combat, Router.busy, stage.player.is_dead, stage.doors.size(), foil.is_inside_tree(), get_tree().paused])
	await _answer_all(stage)
	check("%s: 힘과 조각과 뽑기를 얻는다" % id, StoryData.resolve() > before and Profile.shards >= shards + Foil.SHARDS and Run.fortune.free >= gifts + Doors.SHADE and Goals.progress(&"foils") >= 1, [before, StoryData.resolve(), Profile.shards - shards, Run.fortune.free - gifts])
	Run.active = false
	# 남의 그늘은 긴말 없이 바로 싸운다.
	var other: StringName = &"mage" if id != &"mage" else &"rogue"
	stage = await _descent(8, 9)
	stage.door = {"id": &"shade", "elite": false, "who": other}
	stage._prepare()
	stage._haunt()
	await _wait(0.6)
	check("%s: 남의 그늘은 한마디만 하고 덤빈다" % id, not stage.ui.is_open() and stage.foil != null and not stage.foil.is_mine() and stage.foil.title() == StoryData.of(other).foil)
	check("%s: 남의 그늘도 몸을 얻는다" % id, await _until(func() -> bool: return is_instance_valid(stage.foil.enemy), 9.0))
	shards = Profile.shards
	if is_instance_valid(stage.foil.enemy):
		stage.foil.enemy.collapse()
		await _until(func() -> bool: return stage.doors.size() > 0, 8.0)
	check("%s: 조각을 두고 물러난다" % id, Profile.shards >= shards + Foil.OTHER_SHARDS and not _talking(stage), Profile.shards - shards)
	Run.active = false

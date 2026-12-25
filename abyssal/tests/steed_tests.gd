extends "res://tests/home_tests.gd"
## 탈것: 직업마다 다른 짐승을 걸어서 길들이고, 부르고, 타고, 뛰어내린다. SHOT=폴더 이면 사진도 남긴다.


## 시험이 직접 미는 손.
class Hand:
	extends PlayerInput
	var tap := false
	var hop := false

	func poll(player: Player) -> void:
		attack_pressed = tap
		dodge_pressed = hop
		tap = false
		hop = false
		aim_point = player.global_position + player.forward() * 3.0


func _hand(hub: HubStage) -> Hand:
	hub.player.input.queue_free()
	var hand := Hand.new()
	hub.player.input = hand
	hub.player.add_child(hand)
	return hand


func _toward(hub: HubStage, goal: Vector3) -> Vector3:
	return ((goal - hub.player.global_position) * Vector3(1, 0, 1)).normalized()


func _photo(name_: String) -> void:
	if OS.get_environment("SHOT"):
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/steed_%s.jpg" % [OS.get_environment("SHOT"), name_], 0.92)


## 트인 길 위의 긴 자리.
func _road(hub: HubStage) -> Array[Vector3]:
	for spot in WorldPlan.road_spots():
		if spot.length() < 40.0 or hub.packs.any(func(p: WildPack) -> bool: return Vector2(p.position.x, p.position.z).distance_to(spot) < 34.0):
			continue
		for i in 16:
			var way := Vector2.from_angle(TAU * i / 16.0)
			if range(0, 17).all(func(s: int) -> bool: return hub.terrain.data.openness(spot + way * s) > 1.6 and hub.terrain.is_clear(spot + way * s, 1.2)):
				return [WorldPlan.flat(spot), WorldPlan.flat(way)]
	return []


func _run() -> void:
	var some := OS.get_environment("CLASSES").replace(",", " ").split(" ", false)
	if OS.get_environment("PART") == "photo":
		for id in some:
			await _album(StringName(id))
		get_tree().quit()
		return
	for id: StringName in Steed.TABLE if some.is_empty() else some:
		await _one(StringName(id))
	print("TESTS passed=%d failed=%d" % [_passed, _failed])
	get_tree().quit(1 if _failed else 0)


## 사진첩: 길든 짐승이 쉬는 모습과 옆으로, 앞으로 달리는 모습
func _album(id: StringName) -> void:
	Profile.reset(id)
	Profile.coached = true
	Profile.runs = 1
	Profile.hour = float(OS.get_environment("HOUR")) if OS.get_environment("HOUR") else 11.0
	_clear(1)
	for scene in ["meet", "tame", "ride", "pet"]:
		Profile.see("steed." + scene)
	var hub := await _hub()
	var hand := _hand(hub)
	var road := _road(hub)
	var ways: Array[Vector3] = [Vector3(1, 0, -1).normalized(), Vector3(1, 0, 1).normalized(), Vector3(0, 0, 1)]
	for i in 3:
		_put(hub, road[0] if i else road[0] + ways[0] * 0.1)
		if i == 0:
			hub.steed._settle(hub.steed._beside(2.4))
			hub.steed.rotation.y = 0.8
			await _wait(1.5)
			await _photo("%s_0" % id)
			hub.steed.mount()
		hand.move = ways[i]
		await _wait(0.55)
		await _photo("%s_%d" % [id, i + 1])


func _one(id: StringName) -> void:
	print("[%s]" % id)
	Profile.reset(id)
	Profile.coached = true
	Profile.runs = 1
	Profile.hour = 11.0
	_clear(0)
	var hub := await _hub()
	check("돌파하기 전에는 탈것이 없다", hub.steed == null and hub.player.steed == null)
	_clear(1)
	hub = await _hub()
	var steed := hub.steed
	var info := Steed.TABLE[id]
	var home: Dictionary = WorldPlan.PLACES[info.place]
	check("첫 던전을 돌파하면 %s에 나타난다" % home.name, steed != null and steed.state == Steed.State.WILD and Vector2(steed.position.x, steed.position.z).distance_to(home.pos) < home.radius and hub.player.steed == null)
	var gaps: Array = []
	for i in steed._spots.size():
		gaps.append(steed._spots[i].distance_to(steed._spots[(i + 1) % steed._spots.size()]))
	check("달아날 자리가 둘 넘게, 떨어져 있다", gaps.size() >= 2 and gaps.min() >= 4.0, gaps)
	var hand := _hand(hub)
	steed.whistle()
	check("길들이기 전에는 불러도 오지 않는다", steed.state == Steed.State.WILD)

	# 다가간다. 첫 만남의 대사가 먼저 나온다.
	var from := steed.position
	for i in 16:
		var pos := steed._spots[0] + Vector2.from_angle(TAU * i / 16.0) * 8.0
		if hub.terrain.data.openness(pos) > 1.0 and range(1, 8).all(func(s: int) -> bool: return hub.terrain.is_clear(steed._spots[0].lerp(pos, s / 8.0), 0.7)):
			from = WorldPlan.flat(pos)
			break
	_put(hub, from)
	await _wait(1.2)
	print("   · ", [steed.position, from, hub.player.global_position, steed._hello, hub.fighting(), hub.ui.is_open()])
	check("가까이 가면 만남의 장면이 나온다", hub.ui.is_open() and hub.ui.modal.lines == StoryData.of(id).lines("steed.meet"))
	await _photo(id + "_meet")
	await _close(hub)
	await _wait(0.3)
	# 뛰면 놀란다.
	for i in 300:
		hand.move = Vector3(1, 0, 0) if i % 60 < 30 else Vector3(-1, 0, 0)
		await get_tree().physics_frame
		if steed.state == Steed.State.BOLT:
			break
	hand.move = Vector3.ZERO
	check("뛰어다니면 놀라 달아난다", steed.bolts == 1 and steed.state == Steed.State.BOLT, steed.wary)
	await _wait(2.5)
	check("다른 자리에 가서 멈춘다", steed.state == Steed.State.WILD and Vector2(steed.position.x, steed.position.z).distance_to(steed._spots[1]) < 1.0, steed.position)
	# 살금살금 걸으면 닿는다.
	from = WorldPlan.flat(steed._spots[0])
	_put(hub, from)
	hand.walk_held = true
	for i in 700:
		hand.move = _toward(hub, steed.position)
		await get_tree().physics_frame
		if i % 45 == 0:
			print("     ", [i, steed.state, steed.position, hub.player.global_position, hub.player.velocity.length(), steed.wary, steed.bolts, hub._near.get("title"), hub.player.state])
		if hub._near.get("kind") == &"steed":
			break
	print("   · ", [steed.state, steed.position, hub.player.global_position, hub.player.velocity, hub.player.state, hub.ui.is_open()])
	hand.move = Vector3.ZERO
	hand.walk_held = false
	await _wait(0.2)
	check("걸어가면 놀라지 않고 곁에 선다", steed.bolts == 1 and hub._near.get("title") == "손을 내민다", [steed.bolts, steed.wary, hub._near.get("title")])
	if hub._near:
		hub._near.action.call()
	await _wait(0.2)
	check("손을 내밀면 길들이는 장면이 나온다", hub.ui.is_open() and hub.ui.modal.lines == StoryData.of(id).lines("steed.tame"))
	await _close(hub)
	check("길들었다", Steed.is_tame() and hub.player.steed == steed and Goals.progress(&"steeds") == 1)

	# 탄다. 걸을 때와 빠르기를 견준다.
	var road := _road(hub)
	check("달려 볼 길이 있다", not road.is_empty())
	_put(hub, road[0])
	hand.move = road[1]
	await _wait(0.6)
	var on_foot := (hub.player.velocity * Vector3(1, 0, 1)).length()
	hand.move = Vector3.ZERO
	_put(hub, road[0])
	await _wait(0.4)
	var gone := steed.position.distance_to(hub.player.global_position)
	check("멀어지면 보이지 않는 곳으로 간다", (steed.state == Steed.State.AWAY and not steed.visible) == (gone > Steed.LOST), [steed.state, gone, get_tree().paused, hub.ui.is_open()])
	steed.whistle()
	check("부르면 화면 밖에서 달려온다", steed.state == Steed.State.COMING and steed.position.distance_to(hub.player.global_position) > (14.0 if gone > 22.0 else 3.0), [steed.state, steed._wait, hub.fighting(), steed.position, hub.player.global_position])
	await _wait(0.7)
	await _photo(id + "_come")
	await _wait(1.6)
	check("와서 그대로 태운다", steed.is_ridden() and hub.player.is_riding(), steed.state)
	hand.move = road[1]
	await _wait(1.0)
	var riding := (hub.player.velocity * Vector3(1, 0, 1)).length()
	await _photo(id + "_ride")
	check("두 배 가까이 빠르다", riding / on_foot > 1.6 and riding / on_foot < 2.1, "%.1f → %.1f" % [on_foot, riding])
	check("엉덩이가 안장에 있다", absf(hub.player.visual.position.y - hub.player.lift - steed.body.seat().y * Steed.SIZE + Steed._hips(hub.player)) < 0.25 and steed.position.distance_to(Ground.lifted(hub.player.global_position * Vector3(1, 0, 1))) < 0.1)
	check("손에 든 것을 거둔다", hub.player.visual.root.find_children("*", "BoneAttachment3D", true, false).all(func(s: BoneAttachment3D) -> bool: return not String(s.bone_name).begins_with("handslot") or not s.visible))
	hand.move = Vector3.ZERO
	await _wait(0.8)
	steed.whistle()
	await _wait(0.1)
	check("다시 누르면 내린다", not hub.player.is_riding() and steed.state == Steed.State.WAITING and absf(hub.player.visual.position.y - hub.player.lift) < 0.05)
	check("내리면 무기를 다시 쥔다", hub.player.visual.root.find_children("*", "BoneAttachment3D", true, false).all(func(s: BoneAttachment3D) -> bool: return s.visible))
	await _wait(1.4)
	check("곁에 서면 쓰다듬을 수 있다", hub._near.get("kind") == &"steed", hub._near.get("title"))
	if hub._near:
		hub._near.action.call()
	check("쓰다듬는 대사가 흐른다", Profile.has_seen("steed.pet") and hub.ui.hud.subtitles.is_talking())
	steed.mount()
	check("곁에 있으면 바로 탄다", steed.is_ridden())

	# 달리다 공격하면 뛰어내리며 땅을 친다.
	_put(hub, road[0])
	hand.move = road[1]
	await _wait(0.8)
	hand.tap = true
	await _wait(0.12)
	check("공격하면 뛰어내린다", not hub.player.is_riding() and hub.player.state == Player.State.ATTACK and steed.state == Steed.State.WAITING)
	hand.move = Vector3.ZERO
	await _wait(1.6)
	steed.mount()
	var blow := DamageInfo.new()
	blow.amount = 5.0
	blow.poise_damage = 60.0
	blow.knockback = 1.0
	hub.player.receive_hit(blow)
	check("세게 맞으면 떨어진다", not hub.player.is_riding(), hub.player.state)
	await _wait(1.6)
	steed.mount()
	hub.player.set_locked(true)
	check("연출이 시작되면 내린다", not hub.player.is_riding())
	hub.player.set_locked(false)

	# 멀리 달리면 첫 질주의 대사가 흐르고 거리가 쌓인다. 길목석 이동에도 함께 간다.
	await _wait(1.3)
	steed.mount()
	hub.ui.hud.subtitles.stop()
	steed._ridden = 49.5
	hand.move = -road[1]
	await _wait(0.5)
	hand.move = Vector3.ZERO
	check("첫 질주의 대사", Profile.has_seen("steed.ride") and hub.ui.hud.subtitles.is_talking() and Profile.totals.get("ridden", 0) == 50)
	Profile.discover(&"guild")
	hub.travel(&"guild")
	await _wait(2.5)
	check("길목석으로 가도 탄 채다", steed.is_ridden() and steed.position.distance_to(hub.player.global_position) < 6.0)
	hub = await _hub()
	check("돌아오면 곁에서 기다린다", hub.steed.state == Steed.State.WAITING and hub.steed.position.distance_to(hub.player.global_position) < 9.0 and hub.player.steed == hub.steed)
	var bare: PackedStringArray = []
	for entry: Array in Steed.chapter(id):
		if StoryData.of(id).lines(entry[0]).is_empty():
			bare.append(entry[0])
	check("이야기 책에 네 장면이 있다", bare.is_empty() and StoryData.of(id).chapters().any(func(c: Dictionary) -> bool: return c.id == "steed"), bare)

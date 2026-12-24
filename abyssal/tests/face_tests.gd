extends "res://tests/world_tests.gd"
## 눈의 깜박임: 사람 모델에만 있고, 감았다 뜨며, 쓰러지면 감은 채로 남는다. OUT=파일 이면 감은 얼굴을 찍는다.


func _run() -> void:
	var bad: PackedStringArray = []
	for data: ClassData in Database.table("classes").values():
		var visual := CharacterVisual.new()
		add_child(visual)
		visual.dress(data, null)
		visual.loop(data.idle_anim)
		visual._blink = 0.3
		var low := 1.0
		var last := 1.0
		for i in 40:
			await get_tree().physics_frame
			last = visual._skeleton.get_bone_pose_scale(visual._eyes).y if visual._eyes >= 0 else -1.0
			low = minf(low, last)
		if visual._eyes < 0 or low > 0.4 or not is_equal_approx(last, 1.0):
			bad.append("%s 눈 %d 감음 %.2f 뜸 %.2f" % [data.id, visual._eyes, low, last])
		visual.once(&"Death_A")
		await _wait(0.4)
		if visual._skeleton.get_bone_pose_scale(visual._eyes).y > 0.2:
			bad.append("%s 쓰러져도 눈을 뜸" % data.id)
		visual.free()
	var bones := CharacterVisual.new()
	add_child(bones)
	var foe: EnemyData = Database.table("enemies")[&"skeleton_mage"]
	bones.setup(foe.model, [], null, null, Color.WHITE)
	await _wait(0.3)
	if bones._eyes >= 0:
		bad.append("해골에 눈이 있다")
	check("사람의 눈만 깜박인다", bad.is_empty(), bad)
	bones.free()
	await _follow()
	print("TESTS passed=%d failed=%d" % [_passed, _failed])
	get_tree().quit(1 if _failed else 0)


## 짝은 곁을 따라다니고, 말할 때 알아차리며, 주인공이 쓰러지면 사라진다.
func _follow() -> void:
	var bad: PackedStringArray = []
	for id: StringName in Database.table("classes"):
		if Companion.shape(id).get_surface_count() == 0 or Companion.shape(id) == Companion.shape(&"knight") and id != &"knight":
			bad.append("%s 모습 없음" % id)
	Profile.reset(&"knight")
	Profile.coached = true
	Run.region_id = &"crypt"
	get_tree().change_scene_to_file(Router.DUNGEON)
	await get_tree().scene_changed
	await _wait(0.3)
	var stage := get_tree().current_scene as DungeonStage
	var friend := stage.companion
	stage.ui.hud.subtitles.stop()
	stage.player.global_position += Vector3(2.5, 0, 0)
	await _wait(1.6)
	var gap := (friend.global_position - stage.player.global_position) * Vector3(1, 0, 1)
	if gap.length() > 1.4 or gap.length() < 0.3:
		bad.append("따라오지 않음 %.2f" % gap.length())
	var story := StoryData.of(&"knight")
	stage.ui.hud.subtitles.say(story.lines("crypt.arrive").filter(func(l: Dictionary) -> bool: return l.who == story.partner))
	await _wait(0.4)
	if friend._voice < 0.9:
		bad.append("말할 때 밝아지지 않음")
	stage.player.is_dead = true
	await _wait(0.1)
	if friend.visible:
		bad.append("쓰러져도 남음")
	check("이야기의 짝이 곁을 따라다닌다", bad.is_empty(), bad)

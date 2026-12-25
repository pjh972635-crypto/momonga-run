extends "res://tests/camp_case.gd"
## 이야기의 빈틈: 열 직업의 모든 장면이 있고, 이야기 책에 실리며, 야영지 사람들이 제 말을 하는가.


func _run() -> void:
	_stories()
	_people()
	_book()
	_words()


func _stories() -> void:
	var classes := Database.table("classes")
	var regions := RegionData.ordered().map(func(r: RegionData) -> String: return String(r.id))
	var short: PackedStringArray = []
	var choices := 0
	for id: StringName in classes:
		var story := StoryData.of(id)
		if story == null:
			short.append(id)
			continue
		var need := ["prologue.open", "prologue.guide", "prologue.look", "prologue.fight", "prologue.end", "world", "ending.light", "ending.dark", "home.full", "foil.meet", "foil.half", "foil.won"]
		for region: String in regions:
			need.append("home." + region)
			for moment in ["arrive", "rest", "boss", "half", "after"]:
				need.append("%s.%s" % [region, moment])
		need.append_array(["camp.1", "camp.2", "camp.3", "trail.1", "trail.2", "trail.3"])
		for moment in ["won", "fallen", "dawn", "night", "snow", "coast", "dust", "grove", "void"]:
			need.append("walk." + moment)
		for scene: String in need:
			if not story.has_scene(scene) or story.lines(scene).is_empty():
				short.append("%s:%s" % [id, scene])
		for region: String in regions:
			for line in story.lines(region + ".after"):
				if line.kind == StoryData.CHOICE:
					choices += 1
					if line.options.size() < 2 or line.options.any(func(o: Dictionary) -> bool: return o.reply.is_empty()):
						short.append("%s:%s 선택" % [id, region])
		if not PrologueStage.SETS.has(id) or story.hero.is_empty() or story.partner_icon == null or story.foil.is_empty() or story.trail.split(";").size() != 3:
			short.append("%s 무대" % id)
	check("열 직업의 이야기가 빠짐없다", short.is_empty() and classes.size() == 10, short)
	check("지역마다 한 번은 마음을 고른다", choices >= 68, choices)


func _people() -> void:
	var bad: PackedStringArray = []
	for npc: NpcData in Database.table("npcs").values():
		if npc.meetings().is_empty() or npc.spot == Vector2.ZERO:
			bad.append(npc.id)
		for id in npc.to_class:
			if npc.to_lines(npc.to_class[id]).is_empty() or not Database.table("classes").has(id):
				bad.append("%s→%s" % [npc.id, id])
	check("야영지에 여섯 사람이 산다", bad.is_empty() and Database.table("npcs").size() == 6, bad)
	Profile.reset(&"knight")
	var said := func() -> int: return Database.table("npcs").values().reduce(func(sum: int, npc: NpcData) -> int: return sum + npc.meetings().size(), 0)
	var before: int = said.call()
	_win(8)
	for region in RegionData.ordered():
		Profile.region_clears[String(region.id)] = 1
	Profile.descent["knight"] = {"runs": 3, "wins": 1}
	check("깊이 내려갈수록 할 말이 는다", said.call() > before + 8, [before, said.call()])


## 도감의 이야기 책: 모든 장면이 어느 책갈피엔가 실려 있고, 겪은 것만 읽힌다.
func _book() -> void:
	var lost: PackedStringArray = []
	for id: StringName in Database.table("classes"):
		var story := StoryData.of(id)
		var shown := []
		for one in story.chapters():
			for scene: Array in one.scenes:
				shown.append(scene[0])
		for scene: String in story.scene_names():
			if not shown.has(scene):
				lost.append("%s %s" % [id, scene])
		for scene: String in shown:
			if not story.has_scene(scene):
				lost.append("%s 없는 %s" % [id, scene])
	check("모든 장면이 이야기 책에 실린다", lost.is_empty(), [lost.size(), lost.slice(0, 5)])
	Profile.reset(&"knight")
	Profile.see("prologue")
	var story := StoryData.of(&"knight")
	check("겪지 않은 이야기는 가린다", story.is_known("prologue.open") and not story.is_known("crypt.boss") and not story.is_known("ending.light"))
	Profile.see("crypt.won")
	Profile.see("ink.after")
	check("돌파한 지역과 맞은 결말은 열린다", story.is_known("crypt.boss") and not story.is_known("crypt.after") and story.is_known("ending.light") and not story.is_known("ending.dark"))


## 없어진 것을 가리키는 말이 남아 있지 않은가.
func _words() -> void:
	const GONE: PackedStringArray = ["길목석", "등불마을", "탈것", "심연의 지도", "나의 터", "부탁 게시판"]
	var found: PackedStringArray = []
	var look := func(where: String, text: String) -> void:
		for word in GONE:
			if text.contains(word):
				found.append("%s: %s" % [where, word])
	for npc: NpcData in Database.table("npcs").values():
		look.call(npc.id, npc.talk + npc.service_text + "".join(npc.to_class.values()))
	for story: StoryData in Database.table("stories").values():
		for scene: String in story.scene_names():
			for line in story.lines(scene):
				look.call("%s:%s" % [story.id, scene], line.get("text", ""))
	for goal: AchievementData in Database.table("achievements").values():
		look.call(goal.id, goal.display_name)
	for path in DirAccess.get_files_at("res://scripts/ui") + DirAccess.get_files_at("res://scripts/core") + DirAccess.get_files_at("res://scripts/camp"):
		if path.ends_with(".gd"):
			for folder: String in ["ui", "core", "camp"]:
				var file := "res://scripts/%s/%s" % [folder, path]
				if FileAccess.file_exists(file):
					for line in FileAccess.get_file_as_string(file).split("\n"):
						if not line.strip_edges().begins_with("#"):
							look.call(path, line)
	check("사라진 것을 가리키는 말이 없다", found.is_empty(), found)
